#!/usr/bin/env python3
"""List the quests the builds use and what is still missing about where each quest starts.

Input for "Prompt D – Quest givers" in docs/research/CHATGPT_RESEARCH_PROMPTS.md. A quest counts as used
by a build when it is a QUEST step of the build's route (shared routes included), the source of an item on
one of the build's lists (any phase, `extends` resolved like Logic/Builds.lua), the source of the recipe of
such a crafted item, or a `requires.quest` of one of those sources.

    python tools/quest_research_targets.py                      # print the targets with gaps, batches of 12
    python tools/quest_research_targets.py --all --batch 20     # every used quest
    python tools/quest_research_targets.py --out docs/research/quest_targets.md

Nothing here is looked up online: the output only repeats the data library, so ChatGPT knows which keys
to reuse and which fields to research.
"""
from __future__ import annotations

import argparse
import sys
from dataclasses import dataclass, field
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build_data as bd  # noqa: E402

PLACEHOLDER_WORDS = ("TODO", "verify", "prüfen")


@dataclass
class Target:
    key: str
    builds: set[str] = field(default_factory=set)
    route_builds: set[str] = field(default_factory=set)
    list_builds: set[str] = field(default_factory=set)
    reward_items: set[int] = field(default_factory=set)
    needed_by_items: set[int] = field(default_factory=set)


def load(data_dir: Path | None = None) -> bd.Library:
    diag = bd.Diagnostics()
    lib = bd.load_library(diag, data_dir)
    bd.index_records(lib, diag)
    return lib


def resolve_build(lib: bd.Library, key: str, seen: set[str] | None = None) -> dict:
    """Phases (slot lists) and route of a build with `extends` applied: a child slot list replaces the parent's."""
    build = lib.builds.get(key)
    seen = set() if seen is None else seen
    if build is None or key in seen:
        return {"phases": {}, "route": []}
    seen.add(key)
    resolved = resolve_build(lib, build["extends"], seen) if build.get("extends") else {"phases": {}, "route": []}
    for phase_key, phase in (build.get("phases") or {}).items():
        target = resolved["phases"].setdefault(phase_key, {})
        target.update(phase.get("slots") or {})
    if build.get("route") is not None:
        resolved["route"] = build["route"]
    return resolved


def collect_targets(lib: bd.Library) -> dict[str, Target]:
    targets: dict[str, Target] = {}

    def target(key: str) -> Target:
        return targets.setdefault(key, Target(key))

    def walk_route(steps: list[dict], build: str, stack: frozenset[str]) -> None:
        for step in steps or []:
            if step.get("type") == "QUEST" and step.get("quest"):
                t = target(step["quest"])
                t.builds.add(build)
                t.route_builds.add(build)
            elif step.get("type") == "ROUTE" and step.get("route") not in stack:
                route = lib.routes.get(step.get("route"))
                if route:
                    walk_route(route.get("steps"), build, stack | {step["route"]})

    def walk_source(src: dict, build: str, item_id: int) -> None:
        if src.get("type") == "quest" and src.get("quest"):
            t = target(src["quest"])
            t.builds.add(build)
            t.list_builds.add(build)
            t.reward_items.add(item_id)
        required = (src.get("requires") or {}).get("quest")
        if required:
            t = target(required)
            t.builds.add(build)
            t.list_builds.add(build)
            t.needed_by_items.add(item_id)
        if src.get("type") == "craft":
            for recipe_src in (src.get("recipe") or {}).get("sources") or []:
                walk_source(recipe_src, build, item_id)

    for build_key in sorted(lib.builds):
        resolved = resolve_build(lib, build_key)
        walk_route(resolved["route"], build_key, frozenset())
        for slots in resolved["phases"].values():
            for entries in slots.values():
                for entry in entries:
                    item = lib.items.get(entry.get("item"))
                    for src in (item or {}).get("sources") or []:
                        walk_source(src, build_key, entry["item"])
    return targets


def loc(text: dict | None, locale: str = "enUS") -> str | None:
    return (text or {}).get(locale) if isinstance(text, dict) else None


def missing_fields(lib: bd.Library, key: str) -> list[str]:
    quest = lib.quests.get(key)
    if quest is None:
        return ["quest record"]
    out: list[str] = []
    if quest.get("questId") is None:
        out.append("questId")
    name = loc(quest.get("name")) or ""
    if not name or any(w.lower() in name.lower() for w in PLACEHOLDER_WORDS):
        out.append("real quest name")
    if not loc(quest.get("name"), "deDE"):
        out.append("German name")
    giver = lib.npcs.get(quest.get("giver")) if quest.get("giver") else None
    if giver is None:
        out.append("giver / start")
        return out
    if giver.get("npcId") is None:
        out.append("giver npcId")
    point = giver.get("location") or {}
    if point.get("x") is None or point.get("y") is None:
        out.append("giver coordinates")
    if not loc(point.get("zone")) and not loc(quest.get("zone")):
        out.append("giver zone")
    return out


def _short_list(values: list[str], limit: int) -> str:
    shown = values[:limit]
    rest = len(values) - len(shown)
    return ", ".join(shown) + (f" (+{rest} more)" if rest > 0 else "")


def describe(lib: bd.Library, t: Target) -> str:
    quest = lib.quests.get(t.key) or {}
    name_en = loc(quest.get("name")) or "?"
    name_de = loc(quest.get("name"), "deDE")
    head = f"- {t.key} – \"{name_en}\"" + (f" / \"{name_de}\"" if name_de else "")
    facts = [f"questId: {quest.get('questId') if quest.get('questId') is not None else 'null'}"]
    if loc(quest.get("zone")):
        facts.append(f"zone: {loc(quest.get('zone'))}")
    if quest.get("side") in ("ALLIANCE", "HORDE"):
        facts.append(f"side: {quest['side']}")
    giver = lib.npcs.get(quest.get("giver")) if quest.get("giver") else None
    if giver:
        point = giver.get("location") or {}
        where = loc(point.get("zone")) or "zone ?"
        xy = f"{point['x'] * 100:.1f}, {point['y'] * 100:.1f}" if point.get("x") is not None and point.get("y") is not None else "no coordinates"
        npc_id = giver.get("npcId") if giver.get("npcId") is not None else "null"
        facts.append(f"giver: {giver['key']} (\"{loc(giver.get('name'))}\", npcId {npc_id}, {where}, {xy})")
    else:
        facts.append("giver: none")
    lines = [head, "  " + " | ".join(facts)]
    used = []
    if t.route_builds:
        used.append("route step of " + _short_list(sorted(t.route_builds), 4))
    if t.list_builds:
        used.append(f"item lists of {len(t.list_builds)} build(s): " + _short_list(sorted(t.list_builds), 4))
    lines.append("  used by: " + "; ".join(used))

    def items(ids: set[int]) -> str:
        return _short_list([f"{i} {loc((lib.items.get(i) or {}).get('name')) or '?'}" for i in sorted(ids)], 4)

    if t.reward_items:
        lines.append("  rewards on the lists: " + items(t.reward_items))
    if t.needed_by_items:
        lines.append("  required for: " + items(t.needed_by_items))
    lines.append("  missing: " + (", ".join(missing_fields(lib, t.key)) or "nothing – confirm only"))
    return "\n".join(lines)


def npc_keys_block(lib: bd.Library) -> str:
    lines = []
    for key in sorted(lib.npcs):
        npc = lib.npcs[key]
        npc_id = npc.get("npcId") if npc.get("npcId") is not None else "null"
        lines.append(f"{key} = \"{loc(npc.get('name')) or '?'}\" (npcId {npc_id})")
    return "\n".join(lines)


def select(lib: bd.Library, targets: dict[str, Target], include_all: bool) -> list[Target]:
    chosen = [t for t in targets.values() if include_all or missing_fields(lib, t.key)]
    # route quests first (they block the checklist), then by number of builds, then key
    return sorted(chosen, key=lambda t: (not t.route_builds, -len(t.builds), t.key))


def render(lib: bd.Library, targets: dict[str, Target], include_all: bool = False, batch: int = 12,
           today: str | None = None) -> str:
    chosen = select(lib, targets, include_all)
    batches = [chosen[i:i + batch] for i in range(0, len(chosen), batch)] or [[]]
    stamp = today or date.today().isoformat()
    out = [
        "# Quest research targets (generated)",
        "",
        f"Generated by `python tools/quest_research_targets.py` on {stamp} from `data/` – do not edit by hand,",
        "regenerate after every import. Use with **Prompt D** in `docs/research/CHATGPT_RESEARCH_PROMPTS.md`:",
        "paste one batch for `{{QUESTS}}` and the NPC key list for `{{NPC_KEYS}}`, one batch per chat.",
        "",
        f"{len(targets)} quests are used by the builds; {len(chosen)} listed here "
        f"({'all' if include_all else 'with gaps'}), in {len(batches)} batch(es). Route quests come first.",
        "",
        "## NPC keys (`{{NPC_KEYS}}`)",
        "",
        "```text",
        npc_keys_block(lib),
        "```",
    ]
    for n, part in enumerate(batches, 1):
        out += ["", f"## Batch {n}/{len(batches)} (`{{{{QUESTS}}}}`)", "", "```text"]
        out += [describe(lib, t) for t in part]
        out.append("```")
    return "\n".join(out) + "\n"


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--all", action="store_true", help="list every used quest, not only those with gaps")
    ap.add_argument("--batch", type=int, default=12, help="quests per batch / ChatGPT chat (default 12)")
    ap.add_argument("--out", type=Path, default=None, help="write to this file instead of stdout")
    ap.add_argument("--data", type=Path, default=None, help=argparse.SUPPRESS)
    args = ap.parse_args(argv)
    if args.batch < 1:
        ap.error("--batch must be at least 1")
    lib = load(args.data)
    text = render(lib, collect_targets(lib), include_all=args.all, batch=args.batch)
    if args.out:
        args.out.write_text(text, encoding="utf-8")
        print(f"wrote {args.out}")
    else:
        sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
