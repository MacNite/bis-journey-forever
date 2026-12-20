#!/usr/bin/env python3
"""BiS Journey data generator.

Reads the human-maintained JSON library in ``data/`` and writes the Lua tables
the addon loads at runtime to ``BisJourney/Data/Generated/``.

WoW addons cannot read JSON at runtime, so the generated Lua is committed to the
repository (the release zip must work without running any tool).

Usage (from the repository root)::

    python tools/build_data.py            # validate + (re)generate Lua
    python tools/build_data.py --check    # validate + fail if generated Lua is stale (CI)
    python tools/build_data.py --report   # additionally list pending/unverified entries
    python tools/build_data.py --strict   # treat warnings as errors and require jsonschema

Exit codes: 0 = ok, 1 = validation errors or stale output, 2 = usage/IO error.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Iterable

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
SCHEMA_DIR = DATA / "schema"
OUT_DIR = ROOT / "BisJourney" / "Data" / "Generated"

PAIRED_SLOTS = {"FINGER", "TRINKET"}

# Which Blizzard inventory types may appear in which build slot.
SLOT_EQUIPLOCS: dict[str, set[str]] = {
    "HEAD": {"INVTYPE_HEAD"},
    "NECK": {"INVTYPE_NECK"},
    "SHOULDER": {"INVTYPE_SHOULDER"},
    "BACK": {"INVTYPE_CLOAK"},
    "CHEST": {"INVTYPE_CHEST", "INVTYPE_ROBE"},
    "WRIST": {"INVTYPE_WRIST"},
    "HANDS": {"INVTYPE_HAND"},
    "WAIST": {"INVTYPE_WAIST"},
    "LEGS": {"INVTYPE_LEGS"},
    "FEET": {"INVTYPE_FEET"},
    "FINGER": {"INVTYPE_FINGER"},
    "TRINKET": {"INVTYPE_TRINKET"},
    "MAIN_HAND": {"INVTYPE_WEAPON", "INVTYPE_WEAPONMAINHAND", "INVTYPE_2HWEAPON"},
    "OFF_HAND": {"INVTYPE_WEAPON", "INVTYPE_WEAPONOFFHAND", "INVTYPE_SHIELD", "INVTYPE_HOLDABLE"},
    "RANGED": {"INVTYPE_RANGED", "INVTYPE_RANGEDRIGHT", "INVTYPE_THROWN", "INVTYPE_RELIC"},
}

# file name inside data/ -> schema file
SCHEMA_FOR = {
    "meta/classes.json": "classes.schema.json",
    "meta/phases.json": "phases.schema.json",
    "world/instances.json": "instances.schema.json",
    "world/quests.json": "quests.schema.json",
    "world/npcs.json": "npcs.schema.json",
    "world/factions.json": "factions.schema.json",
    "world/currencies.json": "currencies.schema.json",
    "world/weekly.json": "weekly.schema.json",
    "world/sets.json": "sets.schema.json",
}


# --------------------------------------------------------------------------- #
# Diagnostics
# --------------------------------------------------------------------------- #
@dataclass
class Diagnostics:
    errors: list[str] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)
    info: list[str] = field(default_factory=list)

    def error(self, where: str, msg: str) -> None:
        self.errors.append(f"ERROR   {where}: {msg}")

    def warn(self, where: str, msg: str) -> None:
        self.warnings.append(f"WARNING {where}: {msg}")


# --------------------------------------------------------------------------- #
# Loading
# --------------------------------------------------------------------------- #
def load_json(path: Path, diag: Diagnostics) -> Any:
    try:
        with path.open(encoding="utf-8") as fh:
            return json.load(fh)
    except json.JSONDecodeError as exc:
        diag.error(rel(path), f"invalid JSON: {exc}")
    except OSError as exc:
        diag.error(rel(path), f"cannot read: {exc}")
    return None


def rel(path: Path) -> str:
    try:
        return str(path.relative_to(ROOT)).replace("\\", "/")
    except ValueError:
        return str(path)


@dataclass
class Library:
    files: dict[str, Any] = field(default_factory=dict)  # data-relative path -> parsed JSON
    classes: list[dict] = field(default_factory=list)
    phases: list[dict] = field(default_factory=list)
    instances: dict[str, dict] = field(default_factory=dict)
    quests: dict[str, dict] = field(default_factory=dict)
    npcs: dict[str, dict] = field(default_factory=dict)
    factions: dict[str, dict] = field(default_factory=dict)
    currencies: dict[str, dict] = field(default_factory=dict)
    weekly: dict[str, dict] = field(default_factory=dict)
    items: dict[int, dict] = field(default_factory=dict)
    routes: dict[str, dict] = field(default_factory=dict)
    sets: dict[str, dict] = field(default_factory=dict)
    set_chain: list[dict] = field(default_factory=list)
    builds: dict[str, dict] = field(default_factory=dict)
    build_files: dict[str, str] = field(default_factory=dict)  # build key -> data-relative path


def collect_files(data_dir: Path | None = None) -> list[Path]:
    data_dir = DATA if data_dir is None else data_dir
    patterns = ["meta/*.json", "world/*.json", "items/*.json", "routes/*.json", "builds/*/*.json"]
    out: list[Path] = []
    for pat in patterns:
        out.extend(sorted(data_dir.glob(pat)))
    return out


def load_library(diag: Diagnostics, data_dir: Path | None = None) -> Library:
    """Load every data file. ``data_dir`` defaults to ``DATA`` (used by import_bundle.py for temp copies)."""
    data_dir = DATA if data_dir is None else data_dir
    lib = Library()
    for path in collect_files(data_dir):
        key = str(path.relative_to(data_dir)).replace("\\", "/")
        doc = load_json(path, diag)
        if doc is not None:
            lib.files[key] = doc
    return lib


def index_records(lib: Library, diag: Diagnostics) -> None:
    def add_keyed(target: dict, records: Iterable[dict], where: str, kind: str) -> None:
        for rec in records or []:
            k = rec.get("key")
            if k is None:
                continue
            if k in target:
                diag.error(where, f"duplicate {kind} key {k!r}")
            target[k] = rec

    files = lib.files
    lib.classes = (files.get("meta/classes.json") or {}).get("classes", [])
    lib.phases = sorted((files.get("meta/phases.json") or {}).get("phases", []), key=lambda p: p.get("order", 0))
    add_keyed(lib.instances, (files.get("world/instances.json") or {}).get("instances"), "data/world/instances.json", "instance")
    add_keyed(lib.quests, (files.get("world/quests.json") or {}).get("quests"), "data/world/quests.json", "quest")
    add_keyed(lib.npcs, (files.get("world/npcs.json") or {}).get("npcs"), "data/world/npcs.json", "npc")
    add_keyed(lib.factions, (files.get("world/factions.json") or {}).get("factions"), "data/world/factions.json", "faction")
    add_keyed(lib.currencies, (files.get("world/currencies.json") or {}).get("currencies"), "data/world/currencies.json", "currency")
    add_keyed(lib.weekly, (files.get("world/weekly.json") or {}).get("weekly"), "data/world/weekly.json", "weekly")
    add_keyed(lib.sets, (files.get("world/sets.json") or {}).get("sets"), "data/world/sets.json", "set")
    lib.set_chain = (files.get("world/sets.json") or {}).get("chain", [])

    for name, doc in files.items():
        where = f"data/{name}"
        if name.startswith("items/"):
            for item in doc.get("items", []):
                iid = item.get("id")
                if iid in lib.items:
                    diag.error(where, f"duplicate item id {iid}")
                lib.items[iid] = item
        elif name.startswith("routes/"):
            add_keyed(lib.routes, doc.get("routes"), where, "route")
        elif name.startswith("builds/"):
            bkey = doc.get("key")
            if bkey in lib.builds:
                diag.error(where, f"duplicate build key {bkey!r} (also in data/{lib.build_files[bkey]})")
            lib.builds[bkey] = doc
            lib.build_files[bkey] = name


def validate_sets(lib: Library, diag: Diagnostics) -> None:
    """data/world/sets.json: Tier 0 / Tier 0.5 dungeon sets and the Tier 0.5 questline."""
    class_keys = {c.get("key") for c in lib.classes}
    stages: dict[str, dict] = {}
    for st in lib.set_chain:
        where = f"data/world/sets.json[chain {st.get('stage')}]"
        if st.get("stage") in stages:
            diag.error(where, "duplicate stage")
        stages[st.get("stage")] = st
        turn_ins = 0
        for step in st.get("steps", []):
            if step.get("turnIn"):
                turn_ins += 1
            for q in step.get("quests", []):
                if q not in lib.quests:
                    diag.error(where, f"unknown quest {q!r}")
        if turn_ins != 1:
            diag.error(where, f"needs exactly one turnIn step (found {turn_ins})")
    for skey, s in lib.sets.items():
        where = f"data/world/sets.json[{skey}]"
        if s.get("class") not in class_keys:
            diag.error(where, f"unknown class {s.get('class')!r}")
        width = len(s.get("variants") or []) or 1
        slots_seen: set[str] = set()
        for piece in s.get("pieces", []):
            slot = piece.get("slot")
            if slot in slots_seen:
                diag.error(where, f"slot {slot} listed twice")
            slots_seen.add(slot)
            ids = piece.get("items", [])
            if len(ids) != width:
                diag.error(where, f"slot {slot}: {len(ids)} items, expected {width} (one per variant)")
            for iid in ids:
                item = lib.items.get(iid)
                if item is None:
                    diag.error(where, f"item {iid} not in item catalog (data/items/*.json)")
                    continue
                loc = item.get("equipLoc")
                if loc and loc not in SLOT_EQUIPLOCS.get(slot, set()):
                    diag.error(where, f"item {iid} ({loc}) does not fit slot {slot}")
                if item.get("classes") and s.get("class") not in item["classes"]:
                    diag.error(where, f"item {iid} is restricted to {item['classes']}")
        up = s.get("upgradeOf")
        if up is not None:
            if up not in lib.sets:
                diag.error(where, f"unknown upgradeOf set {up!r}")
            elif lib.sets[up].get("class") != s.get("class"):
                diag.error(where, f"upgradeOf {up!r} belongs to another class")
        covered: set[str] = set()
        for ti in s.get("turnIns", []):
            st = stages.get(ti.get("stage"))
            if st is None:
                diag.error(where, f"turnIn for unknown stage {ti.get('stage')!r}")
                continue
            covered.update(st.get("slots", []))
            for side, q in (ti.get("quests") or {}).items():
                if q is None:
                    diag.warn(where, f"stage {ti['stage']}: no {side} quest known")
                elif q not in lib.quests:
                    diag.error(where, f"stage {ti['stage']}: unknown quest {q!r}")
        if s.get("turnIns") and covered != slots_seen:
            diag.error(where, f"turnIns cover {sorted(covered)}, pieces are {sorted(slots_seen)}")


# --------------------------------------------------------------------------- #
# Schema validation
# --------------------------------------------------------------------------- #
def schema_validate(lib: Library, diag: Diagnostics, strict: bool, schema_dir: Path | None = None) -> None:
    try:
        from jsonschema import Draft202012Validator
        from referencing import Registry, Resource
        from referencing.jsonschema import DRAFT202012
    except ImportError:
        msg = "jsonschema/referencing not installed – schema validation skipped (pip install jsonschema)"
        if strict:
            diag.error("tools/build_data.py", msg)
        else:
            diag.warn("tools/build_data.py", msg)
        return

    resources = []
    schemas: dict[str, Any] = {}
    for path in sorted((SCHEMA_DIR if schema_dir is None else schema_dir).glob("*.schema.json")):
        with path.open(encoding="utf-8") as fh:
            schema = json.load(fh)
        schemas[path.name] = schema
        resources.append((path.name, Resource.from_contents(schema, default_specification=DRAFT202012)))
    registry = Registry().with_resources(resources)

    def validator_for(schema_name: str):
        return Draft202012Validator(schemas[schema_name], registry=registry)

    for name, doc in lib.files.items():
        if name in SCHEMA_FOR:
            schema_name = SCHEMA_FOR[name]
        elif name.startswith("items/"):
            schema_name = "items.schema.json"
        elif name.startswith("routes/"):
            schema_name = "routes.schema.json"
        elif name.startswith("builds/"):
            schema_name = "build.schema.json"
        else:
            diag.warn(f"data/{name}", "no schema mapping – file ignored by validation")
            continue
        validator = validator_for(schema_name)
        for err in sorted(validator.iter_errors(doc), key=lambda e: list(e.absolute_path)):
            loc = "/".join(str(p) for p in err.absolute_path) or "<root>"
            diag.error(f"data/{name}", f"schema ({schema_name}) at {loc}: {short(err.message)}")


def short(text: str, limit: int = 300) -> str:
    return text if len(text) <= limit else text[: limit - 3] + "..."


# --------------------------------------------------------------------------- #
# Cross-reference validation
# --------------------------------------------------------------------------- #
def check_refs(lib: Library, diag: Diagnostics) -> None:
    phase_keys = {p["key"] for p in lib.phases if "key" in p}

    # phases -> instances
    for p in lib.phases:
        for ik in p.get("instances", []):
            if ik not in lib.instances:
                diag.error("data/meta/phases.json", f"phase {p.get('key')}: unknown instance {ik!r}")

    # instances: bosses/wings
    for ikey, inst in lib.instances.items():
        where = f"data/world/instances.json[{ikey}]"
        wings = {w["key"] for w in inst.get("wings", [])}
        seen = set()
        for b in inst.get("bosses", []):
            if b["key"] in seen:
                diag.error(where, f"duplicate boss key {b['key']!r}")
            seen.add(b["key"])
            if b.get("wing") and b["wing"] not in wings:
                diag.error(where, f"boss {b['key']}: unknown wing {b['wing']!r}")
        if inst.get("attunement") and inst["attunement"] not in lib.quests:
            diag.error(where, f"unknown attunement quest {inst['attunement']!r}")
        if inst.get("keyItem") and inst["keyItem"] not in lib.items:
            diag.warn(where, f"key item {inst['keyItem']} not in item catalog")

    # quests
    for qkey, q in lib.quests.items():
        where = f"data/world/quests.json[{qkey}]"
        if q.get("giver") and q["giver"] not in lib.npcs:
            diag.error(where, f"unknown giver npc {q['giver']!r}")
        for pre in q.get("prereqs", []):
            if pre not in lib.quests:
                diag.error(where, f"unknown prerequisite quest {pre!r}")

    # quest IDs must be unique across questId and altQuestIds
    seen_qids: dict[int, str] = {}
    for qkey, q in lib.quests.items():
        for qid in [q.get("questId")] + list(q.get("altQuestIds") or []):
            if not isinstance(qid, int):
                continue
            if qid in seen_qids and seen_qids[qid] != qkey:
                diag.error(f"data/world/quests.json[{qkey}]", f"quest ID {qid} also used by {seen_qids[qid]!r}")
            seen_qids[qid] = qkey

    validate_sets(lib, diag)

    # weekly
    for wkey, w in lib.weekly.items():
        where = f"data/world/weekly.json[{wkey}]"
        if w.get("instance") and w["instance"] not in lib.instances:
            diag.error(where, f"unknown instance {w['instance']!r}")
        if w.get("quest") and w["quest"] not in lib.quests:
            diag.error(where, f"unknown quest {w['quest']!r}")
        if w.get("npc") and w["npc"] not in lib.npcs:
            diag.error(where, f"unknown npc {w['npc']!r}")

    # items
    for iid, item in lib.items.items():
        where = f"item {iid} ({item.get('name', {}).get('enUS', '?')})"
        if not item.get("sources") and not item.get("isReagent"):
            diag.warn(where, "no sources – the addon cannot show how to obtain it")
        for src in item.get("sources", []):
            check_source(lib, diag, where, src)

    # classes <-> builds
    class_keys = set()
    listed_builds: dict[str, str] = {}
    for c in lib.classes:
        class_keys.add(c["key"])
        for b in c.get("builds", []):
            if b in listed_builds:
                diag.error("data/meta/classes.json", f"build {b!r} listed twice")
            listed_builds[b] = c["key"]
            if b not in lib.builds:
                diag.error("data/meta/classes.json", f"build {b!r} has no file in data/builds/{c['key'].lower()}/")

    for bkey, build in lib.builds.items():
        where = f"data/{lib.build_files[bkey]}"
        cls = build.get("class")
        folder = lib.build_files[bkey].split("/")[1]
        if cls and folder != cls.lower():
            diag.error(where, f"class {cls} does not match folder {folder!r}")
        if bkey not in listed_builds:
            diag.error(where, f"build {bkey!r} not listed in data/meta/classes.json")
        elif listed_builds[bkey] != cls:
            diag.error(where, f"listed under class {listed_builds[bkey]} but declares {cls}")
        if cls and not str(bkey).startswith(cls + "_"):
            diag.error(where, f"build key must start with '{cls}_'")
        parent = build.get("extends")
        if parent:
            if parent not in lib.builds:
                diag.error(where, f"extends unknown build {parent!r}")
            elif lib.builds[parent].get("class") != cls:
                diag.error(where, f"extends build of another class ({parent})")
        check_build(lib, diag, where, build, phase_keys)

    # extends cycles
    for bkey in lib.builds:
        seen = []
        cur = bkey
        while cur and cur in lib.builds:
            if cur in seen:
                diag.error(f"data/{lib.build_files[bkey]}", f"extends cycle: {' -> '.join(seen + [cur])}")
                break
            seen.append(cur)
            cur = lib.builds[cur].get("extends")

    # routes
    for rkey, route in lib.routes.items():
        for step in route.get("steps", []):
            check_step(lib, diag, f"route {rkey}", step)
    for rkey in lib.routes:
        detect_route_cycle(lib, diag, rkey)


def check_requirements(lib: Library, diag: Diagnostics, where: str, req: dict | None) -> None:
    if not req:
        return
    rep = req.get("reputation")
    if rep and rep.get("faction") not in lib.factions:
        diag.error(where, f"unknown faction {rep.get('faction')!r} in requirements")
    if req.get("quest") and req["quest"] not in lib.quests:
        diag.error(where, f"unknown quest {req['quest']!r} in requirements")


def check_source(lib: Library, diag: Diagnostics, where: str, src: dict) -> None:
    t = src.get("type")
    check_requirements(lib, diag, where, src.get("requires"))
    if t == "drop":
        inst = lib.instances.get(src.get("instance"))
        if inst is None:
            diag.error(where, f"drop: unknown instance {src.get('instance')!r}")
        elif src.get("boss") is not None and src["boss"] not in {b["key"] for b in inst.get("bosses", [])}:
            diag.error(where, f"drop: unknown boss {src['boss']!r} in {src['instance']}")
    elif t == "quest":
        if src.get("quest") not in lib.quests:
            diag.error(where, f"quest: unknown quest {src.get('quest')!r}")
    elif t == "vendor":
        if src.get("npc") not in lib.npcs:
            diag.error(where, f"vendor: unknown npc {src.get('npc')!r}")
        for c in src.get("cost", []):
            if c.get("currency") not in lib.currencies:
                diag.error(where, f"vendor: unknown currency {c.get('currency')!r}")
    elif t == "craft":
        for r in src.get("reagents", []):
            if r.get("item") not in lib.items:
                diag.error(where, f"craft: reagent {r.get('item')} not in item catalog (add it with isReagent: true)")
        for rs in (src.get("recipe") or {}).get("sources", []):
            check_source(lib, diag, where + " (recipe)", rs)


def check_step(lib: Library, diag: Diagnostics, where: str, step: dict) -> None:
    w = f"{where} step {step.get('key')}"
    refs = [
        ("quest", lib.quests), ("instance", lib.instances), ("faction", lib.factions),
        ("currency", lib.currencies), ("route", lib.routes),
    ]
    for field_name, table in refs:
        if step.get(field_name) is not None and step[field_name] not in table:
            diag.error(w, f"unknown {field_name} {step[field_name]!r}")
    if step.get("item") is not None and step["item"] not in lib.items:
        diag.error(w, f"unknown item {step['item']}")


def detect_route_cycle(lib: Library, diag: Diagnostics, start: str) -> None:
    def visit(key: str, stack: list[str]) -> None:
        if key in stack:
            diag.error(f"route {start}", f"include cycle: {' -> '.join(stack + [key])}")
            return
        route = lib.routes.get(key)
        if not route:
            return
        for step in route.get("steps", []):
            if step.get("type") == "ROUTE" and step.get("route"):
                visit(step["route"], stack + [key])

    visit(start, [])


def check_build(lib: Library, diag: Diagnostics, where: str, build: dict, phase_keys: set[str]) -> None:
    for pkey, phase in (build.get("phases") or {}).items():
        if pkey not in phase_keys:
            diag.error(where, f"unknown phase {pkey!r} (see data/meta/phases.json)")
        for slot, entries in (phase.get("slots") or {}).items():
            w = f"{where} {pkey}/{slot}"
            seen_items = set()
            counts = {"BIS": 0, "ALT": 0, "EASY": 0}
            for e in entries:
                iid = e.get("item")
                counts[e.get("rank", "BIS")] = counts.get(e.get("rank", "BIS"), 0) + 1
                if iid in seen_items:
                    diag.error(w, f"item {iid} listed twice")
                seen_items.add(iid)
                item = lib.items.get(iid)
                if item is None:
                    diag.error(w, f"item {iid} not in item catalog (data/items/*.json)")
                    continue
                loc = item.get("equipLoc")
                if loc and loc not in SLOT_EQUIPLOCS.get(slot, set()):
                    diag.error(w, f"item {iid} has equipLoc {loc}, not valid for slot {slot}")
            mult = 2 if slot in PAIRED_SLOTS else 1
            if counts["BIS"] > mult:
                diag.warn(w, f"{counts['BIS']} BIS entries (expected at most {mult})")
            if counts["BIS"] == 0 and entries:
                diag.warn(w, "no BIS entry")
            if counts["ALT"] > 2 * mult:
                diag.warn(w, f"{counts['ALT']} ALT entries (expected at most {2 * mult})")
            if counts["EASY"] > 2 * mult:
                diag.warn(w, f"{counts['EASY']} EASY entries (expected at most {2 * mult})")
    for step in build.get("route", []):
        check_step(lib, diag, where, step)
    for c in build.get("consumables", []):
        if c.get("item") not in lib.items:
            diag.error(where, f"consumable item {c.get('item')} not in item catalog")


# --------------------------------------------------------------------------- #
# Lua serialisation
# --------------------------------------------------------------------------- #
LUA_KEYWORDS = {
    "and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in",
    "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while", "goto",
}


def lua_string(s: str) -> str:
    out = ['"']
    for ch in s:
        code = ord(ch)
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif code < 32 or code == 127:
            out.append(f"\\{code:03d}")
        else:
            out.append(ch)
    out.append('"')
    return "".join(out)


def lua_key(k: Any) -> str:
    if isinstance(k, bool):
        raise TypeError("boolean table keys are not supported")
    if isinstance(k, int):
        return f"[{k}]"
    k = str(k)
    if k.isidentifier() and k.isascii() and k not in LUA_KEYWORDS:
        return k
    return f"[{lua_string(k)}]"


def sort_key(k: Any) -> tuple:
    return (0, k, "") if isinstance(k, int) else (1, 0, str(k))


def to_lua(value: Any, indent: int = 0) -> str:
    pad = "  " * indent
    pad_in = "  " * (indent + 1)
    if value is None:
        return "nil"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        if value.is_integer():
            return str(int(value))
        return repr(value)
    if isinstance(value, str):
        return lua_string(value)
    if isinstance(value, (list, tuple)):
        if not value:
            return "{}"
        if all(isinstance(v, (int, float, str, bool)) for v in value) and len(value) <= 12:
            return "{ " + ", ".join(to_lua(v) for v in value) + " }"
        parts = [f"{pad_in}{to_lua(v, indent + 1)}," for v in value]
        return "{\n" + "\n".join(parts) + f"\n{pad}}}"
    if isinstance(value, dict):
        items = [(k, v) for k, v in value.items() if v is not None and k not in {"$schema", "refs"}]
        if not items:
            return "{}"
        items.sort(key=lambda kv: sort_key(kv[0]))
        simple = all(isinstance(v, (int, float, str, bool)) for _, v in items)
        if simple and len(items) <= 4 and sum(len(str(v)) for _, v in items) < 80:
            return "{ " + ", ".join(f"{lua_key(k)} = {to_lua(v)}" for k, v in items) + " }"
        parts = [f"{pad_in}{lua_key(k)} = {to_lua(v, indent + 1)}," for k, v in items]
        return "{\n" + "\n".join(parts) + f"\n{pad}}}"
    raise TypeError(f"cannot serialise {type(value).__name__}")


HEADER = """-- GENERATED FILE – DO NOT EDIT.
-- Source: data/{source}
-- Regenerate with: python tools/build_data.py
-- Data version: {version}
local _, ns = ...
ns.Data = ns.Data or {{}}
local D = ns.Data
"""


def keyed(records: dict[str, dict], drop_key: bool = False) -> dict[str, dict]:
    out = {}
    for k, rec in records.items():
        r = {kk: vv for kk, vv in rec.items() if not (drop_key and kk == "key")}
        out[k] = r
    return out


def data_version(lib: Library) -> str:
    h = hashlib.sha1()
    for name in sorted(lib.files):
        h.update(name.encode())
        h.update(json.dumps(lib.files[name], sort_keys=True, ensure_ascii=False).encode())
    return h.hexdigest()[:12]


def render(lib: Library) -> dict[str, str]:
    """Return {relative output path: file content}."""
    version = data_version(lib)
    out: dict[str, str] = {}

    def header(source: str) -> str:
        return HEADER.format(source=source, version=version)

    # Meta
    classes = {}
    class_order = []
    for c in lib.classes:
        class_order.append(c["key"])
        classes[c["key"]] = {k: v for k, v in c.items()}
    phases = {p["key"]: p for p in lib.phases}
    phase_order = [p["key"] for p in lib.phases]
    meta_lines = [
        header("meta/*.json"),
        f"D.version = {lua_string(version)}",
        f"D.Classes = {to_lua(classes)}",
        f"D.ClassOrder = {to_lua(class_order)}",
        f"D.Phases = {to_lua(phases)}",
        f"D.PhaseOrder = {to_lua(phase_order)}",
        "",
    ]
    out["Meta.lua"] = "\n".join(meta_lines)

    # World
    instances = {}
    for k, inst in lib.instances.items():
        inst = dict(inst)
        inst["bosses"] = sorted(inst.get("bosses", []), key=lambda b: (b.get("wing") or "", b.get("order", 0)))
        instances[k] = inst
    world_lines = [
        header("world/*.json, routes/*.json"),
        f"D.Instances = {to_lua(instances)}",
        f"D.Quests = {to_lua(lib.quests)}",
        f"D.Npcs = {to_lua(lib.npcs)}",
        f"D.Factions = {to_lua(lib.factions)}",
        f"D.Currencies = {to_lua(lib.currencies)}",
        f"D.Weekly = {to_lua(lib.weekly)}",
        f"D.WeeklyOrder = {to_lua(list(lib.weekly.keys()))}",
        f"D.Routes = {to_lua(lib.routes)}",
        f"D.Sets = {to_lua(lib.sets)}",
        f"D.SetOrder = {to_lua(list(lib.sets.keys()))}",
        f"D.SetChain = {to_lua(lib.set_chain)}",
        "",
    ]
    out["World.lua"] = "\n".join(world_lines)

    # Items
    items = {iid: {k: v for k, v in item.items() if k != "id"} for iid, item in sorted(lib.items.items())}
    out["Items.lua"] = "\n".join([header("items/*.json"), f"D.Items = {to_lua(items)}", ""])

    # Builds
    build_paths = []
    for bkey in sorted(lib.builds):
        build = lib.builds[bkey]
        path = f"Builds/{bkey}.lua"
        build_paths.append(path)
        out[path] = "\n".join([
            header(lib.build_files[bkey]),
            "D.Builds = D.Builds or {}",
            f"D.Builds[{lua_string(bkey)}] = {to_lua(build)}",
            "",
        ])

    # XML include (load order: Meta, World, Items, Builds)
    files = ["Meta.lua", "World.lua", "Items.lua"] + build_paths
    xml = ['<Ui xmlns="http://www.blizzard.com/wow/ui/">',
           "  <!-- GENERATED FILE – DO NOT EDIT. Regenerate with: python tools/build_data.py -->"]
    xml += [f'  <Script file="{f.replace("/", chr(92))}"/>' for f in files]
    xml.append("</Ui>")
    out["Data.xml"] = "\n".join(xml) + "\n"
    return out


# --------------------------------------------------------------------------- #
# Report
# --------------------------------------------------------------------------- #
def report(lib: Library, diag: Diagnostics, verbose: bool) -> None:
    status_count: dict[str, int] = {}
    pending_total = 0
    entries_total = 0
    for bkey, build in sorted(lib.builds.items()):
        status_count[build.get("status", "?")] = status_count.get(build.get("status", "?"), 0) + 1
        for pkey, phase in (build.get("phases") or {}).items():
            n_entries = sum(len(v) for v in (phase.get("slots") or {}).values())
            n_pending = len(phase.get("pending") or [])
            entries_total += n_entries
            pending_total += n_pending
            if verbose and (n_entries or n_pending):
                diag.info.append(f"  {bkey:<28} {pkey:<10} entries={n_entries:<3} pending={n_pending}")
    unverified = sum(1 for i in lib.items.values() if not i.get("verified"))
    diag.info.insert(0, (
        f"builds={len(lib.builds)} ({', '.join(f'{k}={v}' for k, v in sorted(status_count.items()))}) "
        f"items={len(lib.items)} (unverified={unverified}) entries={entries_total} pending={pending_total} "
        f"instances={len(lib.instances)} quests={len(lib.quests)} factions={len(lib.factions)} routes={len(lib.routes)}"
    ))


# --------------------------------------------------------------------------- #
# Main
# --------------------------------------------------------------------------- #
def write_outputs(rendered: dict[str, str]) -> list[str]:
    changed = []
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    wanted = {OUT_DIR / p for p in rendered}
    for path in OUT_DIR.rglob("*"):
        if path.is_file() and path not in wanted and path.suffix in {".lua", ".xml"}:
            path.unlink()
            changed.append(f"removed {rel(path)}")
    for p, content in rendered.items():
        target = OUT_DIR / p
        target.parent.mkdir(parents=True, exist_ok=True)
        old = target.read_text(encoding="utf-8") if target.exists() else None
        if old != content:
            target.write_text(content, encoding="utf-8", newline="\n")
            changed.append(f"wrote   {rel(target)}")
    return changed


def check_outputs(rendered: dict[str, str]) -> list[str]:
    problems = []
    wanted = {OUT_DIR / p for p in rendered}
    if OUT_DIR.exists():
        for path in OUT_DIR.rglob("*"):
            if path.is_file() and path not in wanted and path.suffix in {".lua", ".xml"}:
                problems.append(f"stale extra file {rel(path)}")
    for p, content in rendered.items():
        target = OUT_DIR / p
        if not target.exists():
            problems.append(f"missing {rel(target)}")
        elif target.read_text(encoding="utf-8") != content:
            problems.append(f"out of date {rel(target)}")
    return problems


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="do not write; fail if generated Lua is stale")
    ap.add_argument("--strict", action="store_true", help="warnings are errors; jsonschema required")
    ap.add_argument("--report", action="store_true", help="list entries/pending per build and phase")
    ap.add_argument("--quiet", action="store_true", help="only print problems")
    args = ap.parse_args(argv)

    diag = Diagnostics()
    lib = load_library(diag)
    index_records(lib, diag)
    schema_validate(lib, diag, args.strict)
    check_refs(lib, diag)
    report(lib, diag, args.report)

    for line in diag.errors + diag.warnings:
        print(line)
    if not args.quiet:
        for line in diag.info:
            print(line)

    if diag.errors or (args.strict and diag.warnings):
        print(f"FAILED: {len(diag.errors)} error(s), {len(diag.warnings)} warning(s)")
        return 1

    rendered = render(lib)
    if args.check:
        problems = check_outputs(rendered)
        for p in problems:
            print(f"STALE   {p}")
        if problems:
            print("Generated Lua is out of date – run: python tools/build_data.py")
            return 1
        if not args.quiet:
            print("OK: generated Lua is up to date")
        return 0

    changed = write_outputs(rendered)
    if not args.quiet:
        for c in changed:
            print(c)
        print(f"OK: {len(rendered)} file(s) in {rel(OUT_DIR)} ({len(changed)} changed)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
