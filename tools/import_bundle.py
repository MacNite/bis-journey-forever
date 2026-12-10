#!/usr/bin/env python3
"""BiS Journey research bundle importer (milestone M1).

Merges a research bundle (format: ``data/schema/bundle.schema.json``) into the JSON
library in ``data/`` and regenerates the Lua in ``BisJourney/Data/Generated/``.

Usage (from the repository root)::

    python tools/import_bundle.py data/inbox/shaman.json
    python tools/import_bundle.py data/inbox/shaman.json --dry-run
    python tools/import_bundle.py data/inbox/shaman.json --prefer-bundle --report /tmp/r.md

Workflow: parse (a single surrounding markdown code fence is stripped) -> validate
against the bundle schema -> merge into a temporary copy of ``data/`` -> run the
generator's validation on that copy -> only then copy the changed files over
``data/`` and regenerate Lua. ``--dry-run`` stops after validation and prints the
report. Conflicting values keep the existing data unless ``--prefer-bundle``.

Exit codes: 0 = ok, 1 = invalid bundle / validation errors (nothing changed),
2 = usage/IO error.
"""
from __future__ import annotations

import argparse
import copy
import json
import re
import shutil
import sys
import tempfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_data as bd  # noqa: E402  (shares module state with tests that monkeypatch it)

FENCE_RE = re.compile(r"\A```[ \t]*(?:json|JSON)?[ \t]*\r?\n(.*?)\r?\n?```\Z", re.DOTALL)

# list key inside the world file, file name, schema file
KEYED_KINDS = {
    "quests": ("world/quests.json", "quests.schema.json"),
    "npcs": ("world/npcs.json", "npcs.schema.json"),
    "factions": ("world/factions.json", "factions.schema.json"),
    "currencies": ("world/currencies.json", "currencies.schema.json"),
    "instances": ("world/instances.json", "instances.schema.json"),
}
BUILD_REPLACE_FIELDS = ("statPriority", "route", "enchants", "consumables")
BUILD_MERGE_FIELDS = ("name", "role", "side", "talentTab", "specId", "extends", "summary")


class BundleError(Exception):
    """Invalid bundle content (exit code 1)."""


class UsageError(Exception):
    """Usage / IO problem (exit code 2)."""


# --------------------------------------------------------------------------- #
# Helpers
# --------------------------------------------------------------------------- #
def canon(value: Any) -> str:
    return json.dumps(value, sort_keys=True, ensure_ascii=False)


def dump_json(doc: Any) -> str:
    """Same formatting as the hand-maintained data files."""
    return json.dumps(doc, indent=2, ensure_ascii=False) + "\n"


def short_json(value: Any, limit: int = 120) -> str:
    return bd.short(canon(value), limit)


def name_of(rec: dict) -> str:
    name = rec.get("name")
    return name.get("enUS", "?") if isinstance(name, dict) else "?"


# --------------------------------------------------------------------------- #
# Parsing + bundle schema validation
# --------------------------------------------------------------------------- #
def parse_bundle_text(text: str) -> dict:
    """Parse bundle JSON; strip one surrounding ```json fence, reject anything else."""
    text = text.lstrip("﻿").strip()
    m = FENCE_RE.match(text)
    if m:
        text = m.group(1).strip()
    if "```" in text:
        raise BundleError("unexpected markdown fence inside the bundle (only one surrounding ```json fence is allowed)")
    try:
        doc = json.loads(text)
    except json.JSONDecodeError as exc:
        raise BundleError(f"not valid JSON (line {exc.lineno}, column {exc.colno}): {exc.msg}") from exc
    if not isinstance(doc, dict):
        raise BundleError("bundle must be a JSON object")
    return doc


def _registry(schema_dir: Path):
    try:
        from jsonschema import Draft202012Validator  # noqa: F401
        from referencing import Registry, Resource
        from referencing.jsonschema import DRAFT202012
    except ImportError as exc:
        raise UsageError("jsonschema/referencing not installed (pip install jsonschema)") from exc
    resources, schemas = [], {}
    for path in sorted(schema_dir.glob("*.schema.json")):
        schema = json.loads(path.read_text(encoding="utf-8"))
        schemas[path.name] = schema
        resources.append((path.name, Resource.from_contents(schema, default_specification=DRAFT202012)))
    return Registry().with_resources(resources), schemas


def validate_bundle(bundle: dict, schema_dir: Path | None = None) -> list[str]:
    from jsonschema import Draft202012Validator

    registry, schemas = _registry(bd.SCHEMA_DIR if schema_dir is None else schema_dir)
    if "bundle.schema.json" not in schemas:
        raise UsageError("bundle.schema.json not found in the schema directory")
    validator = Draft202012Validator(schemas["bundle.schema.json"], registry=registry)
    errors = []
    for err in sorted(validator.iter_errors(bundle), key=lambda e: [str(p) for p in e.absolute_path]):
        loc = "/".join(str(p) for p in err.absolute_path) or "<root>"
        errors.append(f"ERROR   bundle at {loc}: {bd.short(err.message)}")
    return errors


# --------------------------------------------------------------------------- #
# Merging
# --------------------------------------------------------------------------- #
@dataclass
class MergeLog:
    added: list[str] = field(default_factory=list)
    updated: list[str] = field(default_factory=list)
    conflicts: list[str] = field(default_factory=list)


def union_list(old: list, new: list) -> list:
    out = list(old)
    seen = {canon(v) for v in old}
    for v in new:
        c = canon(v)
        if c not in seen:
            seen.add(c)
            out.append(copy.deepcopy(v))
    return out


def merge_value(old: Any, new: Any, path: str, log: MergeLog, prefer: bool) -> Any:
    """Generic merge: fill nulls/missing, union lists, merge locales, conflicts on differing scalars."""
    if new is None:
        return old
    if old is None:
        return copy.deepcopy(new)
    if isinstance(old, dict) and isinstance(new, dict):
        out = dict(old)
        for k, v in new.items():
            if k == "$schema":
                continue
            if k not in out:
                out[k] = copy.deepcopy(v)
            elif k == "verified" and isinstance(out[k], bool) and isinstance(v, bool):
                out[k] = out[k] or v  # never downgrade verified: true
            else:
                out[k] = merge_value(out[k], v, f"{path}.{k}", log, prefer)
        return out
    if isinstance(old, list) and isinstance(new, list):
        return union_list(old, new)
    if canon(old) == canon(new):
        return old
    kept = "bundle" if prefer else "existing"
    log.conflicts.append(f"{path}: existing {short_json(old)} vs bundle {short_json(new)} -> kept {kept}")
    return copy.deepcopy(new) if prefer else old


def changed_fields(old: dict, new: dict) -> list[str]:
    keys = list(old) + [k for k in new if k not in old]
    return [k for k in keys if canon(old.get(k)) != canon(new.get(k))]


class Merger:
    """Applies one bundle to a (temporary) data directory held in memory."""

    def __init__(self, data_dir: Path, bundle: dict, prefer: bool, items_file: str | None = None):
        self.data_dir = data_dir
        self.bundle = bundle
        self.prefer = prefer
        self.items_file = items_file
        self.log = MergeLog()
        self.docs: dict[str, Any] = {}
        self.original: dict[str, str | None] = {}
        self.touched_items: list[int] = []
        self.touched_builds: list[str] = []

    # -- document access ---------------------------------------------------- #
    def doc(self, rel: str, default: Any = None) -> Any:
        if rel not in self.docs:
            path = self.data_dir / rel
            if path.exists():
                self.docs[rel] = json.loads(path.read_text(encoding="utf-8"))
                self.original[rel] = canon(self.docs[rel])
            elif default is not None:
                self.docs[rel] = default
                self.original[rel] = None
            else:
                return None
        return self.docs[rel]

    def changed_files(self) -> list[str]:
        return sorted(r for r, d in self.docs.items() if self.original.get(r) != canon(d))

    def write(self) -> list[str]:
        changed = self.changed_files()
        for rel in changed:
            target = self.data_dir / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(dump_json(self.docs[rel]), encoding="utf-8", newline="\n")
        return changed

    def rel_files(self, pattern: str) -> list[str]:
        return [str(p.relative_to(self.data_dir)).replace("\\", "/") for p in sorted(self.data_dir.glob(pattern))]

    # -- entry point -------------------------------------------------------- #
    def run(self) -> MergeLog:
        self.merge_items(self.bundle.get("items") or [])
        for kind in ("currencies", "factions", "npcs", "quests", "instances"):
            self.merge_keyed(kind, self.bundle.get(kind) or [])
        self.merge_builds(self.bundle.get("builds") or [])
        return self.log

    # -- items ---------------------------------------------------------------- #
    def item_index(self) -> dict[int, tuple[str, int]]:
        index = {}
        for rel in self.rel_files("items/*.json"):
            for i, item in enumerate(self.doc(rel).get("items", [])):
                index.setdefault(item.get("id"), (rel, i))
        return index

    def find_item(self, iid: int) -> dict | None:
        loc = self.item_index().get(iid)
        if loc:
            return self.doc(loc[0])["items"][loc[1]]
        return None

    def merge_items(self, items: list[dict]) -> None:
        cls = (self.bundle.get("scope") or {}).get("class")
        new_rel = "items/items.json"
        if cls and (self.data_dir / "items" / f"{cls.lower()}.json").exists():
            new_rel = f"items/{cls.lower()}.json"
        if self.items_file:
            new_rel = f"items/{self.items_file}"
        index = self.item_index()
        touched_files = set()
        for item in items:
            iid = item["id"]
            label = f"item {iid} ({name_of(item)})"
            loc = index.get(iid)
            if loc:
                rel, idx = loc
                old = self.doc(rel)["items"][idx]
                merged = merge_value(old, item, label, self.log, self.prefer)
                fields = changed_fields(old, merged)
                if fields:
                    self.doc(rel)["items"][idx] = merged
                    self.log.updated.append(f"{label} in data/{rel}: {', '.join(fields)}")
            else:
                rel = new_rel
                doc = self.doc(rel, {"$schema": "../schema/items.schema.json", "items": []})
                rows = doc.setdefault("items", [])
                index[iid] = (rel, len(rows))
                rows.append(copy.deepcopy(item))
                touched_files.add(rel)
                self.log.added.append(f"{label} -> data/{rel}")
            if iid not in self.touched_items:
                self.touched_items.append(iid)
        for rel in touched_files:
            self.doc(rel)["items"].sort(key=lambda it: it.get("id", 0))

    # -- keyed world records ------------------------------------------------ #
    def merge_keyed(self, kind: str, records: list[dict]) -> None:
        if not records:
            return
        rel, schema = KEYED_KINDS[kind]
        doc = self.doc(rel, {"$schema": f"../schema/{schema}", kind: []})
        table = doc.setdefault(kind, [])
        singular = {"quests": "quest", "npcs": "npc", "factions": "faction",
                    "currencies": "currency", "instances": "instance"}[kind]
        for rec in records:
            key = rec["key"]
            label = f"{singular} {key}"
            idx = next((i for i, r in enumerate(table) if r.get("key") == key), None)
            if idx is None:
                table.append(copy.deepcopy(rec))
                self.log.added.append(f"{label} ({name_of(rec)}) -> data/{rel}")
                continue
            old = table[idx]
            if kind == "instances":
                merged = self.merge_instance(old, rec, label)
            else:
                merged = merge_value(old, rec, label, self.log, self.prefer)
            fields = changed_fields(old, merged)
            if fields:
                table[idx] = merged
                self.log.updated.append(f"{label}: {', '.join(fields)}")

    def merge_instance(self, old: dict, new: dict, label: str) -> dict:
        base_old = {k: v for k, v in old.items() if k not in ("bosses", "wings")}
        base_new = {k: v for k, v in new.items() if k not in ("bosses", "wings")}
        merged = merge_value(base_old, base_new, label, self.log, self.prefer)
        out = {}
        for k in list(old) + [k for k in new if k not in old]:  # keep the existing key order
            if k in ("bosses", "wings"):
                if k in old or k in new:
                    sub = "boss" if k == "bosses" else "wing"
                    out[k] = self.merge_by_key(old.get(k) or [], new.get(k) or [], f"{label} {sub}")
            elif k in merged:
                out[k] = merged[k]
        return out

    def merge_by_key(self, old: list[dict], new: list[dict], label: str) -> list[dict]:
        out = [copy.deepcopy(r) for r in old]
        for rec in new:
            idx = next((i for i, r in enumerate(out) if r.get("key") == rec.get("key")), None)
            if idx is None:
                out.append(copy.deepcopy(rec))
                self.log.added.append(f"{label} {rec.get('key')} ({name_of(rec)})")
            else:
                out[idx] = merge_value(out[idx], rec, f"{label} {rec.get('key')}", self.log, self.prefer)
        return out

    # -- builds --------------------------------------------------------------- #
    def build_index(self) -> dict[str, str]:
        index = {}
        for rel in self.rel_files("builds/*/*.json"):
            key = self.doc(rel).get("key")
            if key:
                index.setdefault(key, rel)
        for rel, doc in self.docs.items():  # files created during this run
            if rel.startswith("builds/") and isinstance(doc, dict) and doc.get("key"):
                index.setdefault(doc["key"], rel)
        return index

    @staticmethod
    def build_rel(key: str, cls: str) -> str:
        suffix = key[len(cls) + 1:] if key.startswith(cls + "_") else key
        return f"builds/{cls.lower()}/{suffix.lower()}.json"

    def merge_builds(self, builds: list[dict]) -> None:
        for build in builds:
            key, cls = build["key"], build["class"]
            rel = self.build_index().get(key)
            if rel is None:
                rel = self.build_rel(key, cls)
                doc = {"$schema": "../../schema/build.schema.json"}
                doc.update({k: copy.deepcopy(v) for k, v in build.items() if k != "$schema"})
                self.doc(rel, doc)
                self.log.added.append(f"build {key} -> data/{rel}")
            else:
                old = self.doc(rel)
                merged = self.merge_build(old, build, f"build {key}")
                fields = changed_fields(old, merged)
                if fields:
                    self.docs[rel] = merged
                    self.log.updated.append(f"build {key} in data/{rel}: {', '.join(fields)}")
            self.ensure_class_listing(key, cls)
            if key not in self.touched_builds:
                self.touched_builds.append(key)

    def ensure_class_listing(self, key: str, cls: str) -> None:
        doc = self.doc("meta/classes.json")
        if doc is None:
            return
        classes = doc.get("classes", [])
        if any(key in c.get("builds", []) for c in classes):
            return
        for c in classes:
            if c.get("key") == cls:
                c.setdefault("builds", []).append(key)
                self.log.added.append(f"build {key} listed under {cls} in data/meta/classes.json")
                return
        # unknown class: left to the generator's validation (reports an error)

    def item_names(self, iid: int) -> set[str]:
        names = set()
        for rec in [self.find_item(iid)] + [i for i in self.bundle.get("items") or [] if i.get("id") == iid]:
            if rec and isinstance(rec.get("name"), dict):
                names.update(str(v).casefold() for v in rec["name"].values())
        return names

    def merge_build(self, old: dict, new: dict, label: str) -> dict:
        out = copy.deepcopy(old)
        for k in BUILD_MERGE_FIELDS:
            if k in new:
                out[k] = merge_value(out.get(k), new[k], f"{label}.{k}", self.log, self.prefer) if k in out else copy.deepcopy(new[k])
        for k in BUILD_REPLACE_FIELDS:
            if k in new:
                out[k] = copy.deepcopy(new[k])
        status = new.get("status")
        if status and not (status == "STUB" and out.get("status") not in (None, "STUB")):
            out["status"] = status
        if "meta" in new:
            meta = dict(out.get("meta") or {})
            for mk, mv in new["meta"].items():
                if mk in ("sources", "authors"):
                    meta[mk] = union_list(meta.get(mk) or [], mv)
                else:  # updated, notes: the newer research wins
                    meta[mk] = copy.deepcopy(mv)
            out["meta"] = meta
        phases = out.setdefault("phases", {})
        for pkey, nphase in (new.get("phases") or {}).items():
            if pkey not in phases:
                phases[pkey] = copy.deepcopy(nphase)
                continue
            phases[pkey] = self.merge_phase(phases[pkey], nphase)
        return out

    def merge_phase(self, old: dict, new: dict) -> dict:
        out = copy.deepcopy(old)
        if "slots" in new:
            out["slots"] = copy.deepcopy(new["slots"])
        if "note" in new:
            out["note"] = copy.deepcopy(new["note"])
        resolved: dict[tuple[str, str], set[str]] = {}
        for slot, entries in (new.get("slots") or {}).items():
            for e in entries:
                resolved.setdefault((slot, e.get("rank")), set()).update(self.item_names(e.get("item")))
        pending = []
        for p in out.get("pending") or []:
            names = {str(v).casefold() for v in (p.get("name") or {}).values()}
            if names & resolved.get((p.get("slot"), p.get("rank")), set()):
                continue  # resolved by the bundle
            pending.append(p)
        seen = {(p.get("slot"), p.get("rank"), (p.get("name") or {}).get("enUS", "").casefold()) for p in pending}
        for p in new.get("pending") or []:
            sig = (p.get("slot"), p.get("rank"), (p.get("name") or {}).get("enUS", "").casefold())
            if sig not in seen:
                seen.add(sig)
                pending.append(copy.deepcopy(p))
        if pending:
            out["pending"] = pending
        else:
            out.pop("pending", None)
        return out


# --------------------------------------------------------------------------- #
# Validation of a data directory (reuses the generator)
# --------------------------------------------------------------------------- #
def validate_dir(data_dir: Path) -> tuple[bd.Library, bd.Diagnostics]:
    diag = bd.Diagnostics()
    lib = bd.load_library(diag, data_dir)
    bd.index_records(lib, diag)
    bd.schema_validate(lib, diag, False, data_dir / "schema")
    bd.check_refs(lib, diag)
    return lib, diag


# --------------------------------------------------------------------------- #
# Report
# --------------------------------------------------------------------------- #
def _section(title: str, lines: list[str], empty: str = "none") -> list[str]:
    out = [f"## {title} ({len(lines)})", ""]
    out += [f"- {line}" for line in lines] if lines else [f"_{empty}_"]
    out.append("")
    return out


def build_report(bundle_path: Path, bundle: dict, merger: Merger, changed: list[str],
                 new_warnings: list[str], lib: bd.Library, mode: str, prefer: bool) -> str:
    log = merger.log
    scope = bundle.get("scope") or {}
    lines = [
        f"# Import report: {bundle_path.name}",
        "",
        f"- Mode: {mode}{' (--prefer-bundle)' if prefer else ''}",
        f"- Scope: kind={scope.get('kind')} class={scope.get('class', '-')} phases={', '.join(scope.get('phases', [])) or '-'}",
        f"- Generator: {bundle.get('generator', '-')} / generated at {bundle.get('generatedAt', '-')}",
        f"- Added: {len(log.added)}, updated: {len(log.updated)}, conflicts: {len(log.conflicts)}, files changed: {len(changed)}",
        "",
    ]
    lines += _section("Added", log.added)
    lines += _section("Updated", log.updated)
    lines += _section("Conflicts (merge)", log.conflicts)
    lines += _section("Files changed", [f"data/{c}" for c in changed])
    lines += _section("New generator warnings", new_warnings)

    unresolved = []
    for u in bundle.get("unresolved") or []:
        text = f"**{u.get('kind')}** {name_of(u)}"
        if u.get("context"):
            text += f" ({u['context']})"
        text += f": {u.get('reason')}"
        if u.get("candidateUrls"):
            text += " – " + ", ".join(u["candidateUrls"])
        unresolved.append(text)
    lines += _section("Bundle: unresolved", unresolved)

    bconf = []
    for c in bundle.get("conflicts") or []:
        text = f"{c.get('context')}: chose {c.get('chosen')!r}"
        if c.get("options"):
            text += f" from [{'; '.join(c['options'])}]"
        if c.get("reason"):
            text += f" – {c['reason']}"
        bconf.append(text)
    lines += _section("Bundle: conflicts", bconf)

    unverified = []
    for iid in merger.touched_items:
        item = lib.items.get(iid)
        if item is not None and not item.get("verified"):
            unverified.append(f"{iid} {name_of(item)}")
    lines += _section("Bundle items still verified: false", unverified)
    total_unverified = sum(1 for i in lib.items.values() if not i.get("verified"))
    lines.append(f"Library total: {len(lib.items)} items, {total_unverified} unverified.")
    lines.append("")

    pend = []
    for key in merger.touched_builds:
        build = lib.builds.get(key) or {}
        for pkey, phase in (build.get("phases") or {}).items():
            n = len(phase.get("pending") or [])
            if n:
                pend.append(f"{key} {pkey}: {n} pending")
    lines += _section("Pending entries left in imported builds", pend)
    return "\n".join(lines).rstrip() + "\n"


# --------------------------------------------------------------------------- #
# Main
# --------------------------------------------------------------------------- #
def run(bundle_path: Path, dry_run: bool = False, prefer: bool = False, report_path: Path | None = None,
        items_file: str | None = None) -> int:
    if items_file is not None and not re.fullmatch(r"[a-zA-Z0-9_][a-zA-Z0-9_.-]*\.json", items_file):
        print("ERROR   --items-file must be a JSON filename within data/items/")
        return 2
    data_dir = bd.DATA
    try:
        text = bundle_path.read_text(encoding="utf-8")
    except OSError as exc:
        print(f"ERROR   cannot read {bundle_path}: {exc}")
        return 2
    try:
        bundle = parse_bundle_text(text)
        errors = validate_bundle(bundle)
    except BundleError as exc:
        print(f"ERROR   {bundle_path.name}: {exc}")
        return 1
    except UsageError as exc:
        print(f"ERROR   {exc}")
        return 2
    if errors:
        for e in errors:
            print(e)
        print(f"FAILED: bundle does not match bundle.schema.json ({len(errors)} error(s)) – nothing changed")
        return 1

    _, base_diag = validate_dir(data_dir)
    base_warnings = set(base_diag.warnings)

    with tempfile.TemporaryDirectory(prefix="bis_import_") as tmp:
        tmp_data = Path(tmp) / "data"
        shutil.copytree(data_dir, tmp_data, ignore=shutil.ignore_patterns("inbox", "__pycache__"))
        merger = Merger(tmp_data, bundle, prefer, items_file)
        log = merger.run()
        changed = merger.write()
        lib, diag = validate_dir(tmp_data)
        if diag.errors:
            for line in diag.errors:
                print(line)
            print(f"FAILED: merged data has {len(diag.errors)} error(s) – import aborted, nothing changed")
            return 1
        new_warnings = [w for w in diag.warnings if w not in base_warnings]
        report = build_report(bundle_path, bundle, merger, changed, new_warnings, lib,
                              "dry-run" if dry_run else "import", prefer)

        if dry_run:
            print(report, end="")
            if report_path is not None:
                _write_report(report_path, report)
            print(f"DRY RUN: {len(changed)} file(s) would change; nothing written to data/")
            return 0

        backups: dict[Path, bytes | None] = {}
        # Snapshot the generated Lua tree too: write_outputs() removes stale files and writes the new ones
        # one by one, so a failure part-way through must restore both trees (data/ + Generated/).
        out_dir = bd.OUT_DIR
        out_existed = out_dir.exists()
        out_backup = ({p: p.read_bytes() for p in out_dir.rglob("*") if p.is_file()} if out_existed else {})
        try:
            for rel_name in changed:
                target = data_dir / rel_name
                backups[target] = target.read_bytes() if target.exists() else None
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(tmp_data / rel_name, target)
            final_lib, final_diag = validate_dir(data_dir)
            if final_diag.errors:
                raise RuntimeError("; ".join(final_diag.errors[:5]))
            generated = bd.write_outputs(bd.render(final_lib))
        except Exception as exc:  # restore data/ and the generated Lua exactly as they were
            for target, content in backups.items():
                if content is None:
                    target.unlink(missing_ok=True)
                else:
                    target.write_bytes(content)
            _restore_tree(out_dir, out_backup, out_existed)
            print(f"FAILED: could not apply import ({exc}) – data/ and generated Lua restored")
            return 1

    for line in log.conflicts:
        print(f"CONFLICT {line}")
    for w in new_warnings:
        print(w)
    if report_path is None:
        report_path = data_dir / "inbox" / f"{bundle_path.stem}.report.md"
    _write_report(report_path, report)
    print(f"OK: added {len(log.added)}, updated {len(log.updated)}, conflicts {len(log.conflicts)}; "
          f"{len(changed)} data file(s) changed, {len(generated)} generated file(s) written")
    print(f"Report: {report_path}")
    return 0


def _write_report(path: Path, report: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(report, encoding="utf-8", newline="\n")


def _restore_tree(root: Path, backup: dict[Path, bytes], existed: bool) -> None:
    """Put a directory tree back to a snapshot taken with {path: bytes}."""
    if root.exists():
        for path in sorted(root.rglob("*"), reverse=True):
            if path.is_file() and path not in backup:
                path.unlink()
            elif path.is_dir() and not any(path.iterdir()) and not any(p.is_relative_to(path) for p in backup):
                path.rmdir()
    for path, content in backup.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.exists() or path.read_bytes() != content:
            path.write_bytes(content)
    if not existed and root.exists() and not any(root.iterdir()):
        root.rmdir()


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("bundle", type=Path, help="research bundle JSON (e.g. data/inbox/shaman.json)")
    ap.add_argument("--dry-run", action="store_true", help="validate the merge and print the report; write nothing to data/")
    ap.add_argument("--prefer-bundle", action="store_true", help="on conflicting values take the bundle's value")
    ap.add_argument("--report", type=Path, default=None, help="report path (default: data/inbox/<name>.report.md)")
    ap.add_argument("--items-file", help="JSON filename under data/items/ for new item IDs")
    args = ap.parse_args(argv)
    return run(args.bundle, dry_run=args.dry_run, prefer=args.prefer_bundle,
               report_path=args.report, items_file=args.items_file)


if __name__ == "__main__":
    sys.exit(main())
