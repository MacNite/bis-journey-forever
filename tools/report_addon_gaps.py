#!/usr/bin/env python3
"""Compare normalized addon facts to the current data catalog."""
import argparse
import json
from pathlib import Path

from extract_addon_data import OUT, inventory, item_locations, write_json


def compare_drops(merged, items):
    """Report source lists at the instance/encounter edge level."""
    catalog = {}
    for iid, instance, boss in item_locations(items):
        catalog.setdefault((instance, iid), set()).add(boss)
    conflicts = []
    for key, entry in merged["instances"].items():
        by_item = {}
        for claim in entry["claims"]:
            by_item.setdefault(claim["id"], {}).setdefault(claim["addon"], set()).add(claim["boss"])
        for iid, addon_tables in sorted(by_item.items()):
            old = catalog.get((key, iid), set())
            lists = {frozenset(edges) for edges in addon_tables.values()}
            if len(lists) > 1 or (old and any(old != edges for edges in lists)):
                conflicts.append({
                    "instance": key, "id": iid, "catalog": sorted(b or "trash" for b in old),
                    "addons": {a: sorted(b or "trash" for b in edges) for a, edges in addon_tables.items()},
                })
    return conflicts


def gap_report(merged, catalog, items):
    old = {r["key"]: r for r in catalog}
    locations = item_locations(items)
    catalog_ids = {r["id"] for r in items}
    count = len([r for r in items if r.get("verified")])
    lines = [
        "## Baseline gap and source agreement", "",
        f"Compared against {len(catalog)} instances, {len(items)} catalog items and {count} verified items.",
        f"The verified catalog has {len(item_locations([r for r in items if r.get('verified')]))} structured drop edges. "
        "Vendor, craft, quest "
        "and free-text sources are outside the exact instance/boss comparison.", "",
        "| Source (tie-break order) | Verified IDs seen | Exact drop edges | Compared drop edges | Agreement |",
        "| --- | ---: | ---: | ---: | ---: |",
    ]
    for addon in merged["ranking"]:
        stats = merged["agreement"][addon]
        exact = stats["exactDropEdges"]
        count = stats["comparedDropEdges"]
        lines.append(f"| {addon} | {stats['verifiedItemsSeen']} | {exact} | {count} | {exact / max(count, 1):.1%} |")
    lines += [
        "",
        "An exact edge matches item ID, instance key and boss key, including null for trash. "
        "Agreement ranks the sources by exact matches divided by comparable claimed edges. "
        "The denominator includes sourced items with an existing verified structured drop edge.", "",
        "| Instance | Bosses before → candidates | Items before → candidates | New item IDs | Missing map ID filled | Boss encounter IDs proposed | Boss creature IDs proposed |",
        "| --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for key, entry in merged["instances"].items():
        before = old.get(key, {})
        instance = entry["instance"]
        after_bosses = {b["key"]: b for b in instance["bosses"]}
        before_bosses = {b["key"]: b for b in before.get("bosses", [])}
        before_items = {iid for iid, k, _ in locations if k == key}
        claims = {r["id"] for r in entry["claims"]}
        ids = [str(sum(1 for b, r in after_bosses.items() if r.get(field) and not before_bosses.get(b, {}).get(field)))
               for field in ("encounterId", "npcId")]
        new_map = instance.get("instanceId") if not before.get("instanceId") else None
        lines.append(f"| {key} | {len(before_bosses)} → {len(before_bosses.keys() | after_bosses.keys())} "
                     f"| {len(before_items)} → {len(before_items | claims)} | {len(claims - catalog_ids)} "
                     f"| {new_map or '—'} | {' | '.join(ids)} |")
    conflicts = compare_drops(merged, items)
    lines += ["", f"Found {len(conflicts)} item/instance pairs with conflicting source lists and "
              f"{len(merged['conflicts'])} instance or boss field disagreements. Candidate counts precede "
              "quality, scope, tooltip and conflict review.", "",
              "## Instance and encounter disagreements", "",
              "Existing populated fields win. For new fields, source agreement breaks ties. "
              "A runtime encounter ID backed by another addon's variants takes precedence over a single "
              "uncorroborated ID. Multi-ID candidates without a selected value need a live event check.", ""]
    for conflict in merged["conflicts"]:
        choices = ", ".join(f"{addon} {value}" for addon, value in conflict["candidates"])
        previous = conflict["existing"]
        selected = conflict["selected"]
        lines.append(f"- `{conflict['location']}` {conflict['field']} had catalog {previous}; "
                     f"{choices}. Selected {selected}.")
    lines += ["", "## Excluded source tables", ""]
    for record in merged["skipped"]:
        lines.append(f"- {record['label']} — {record['reason']}. `{record['ref']}`")
    return "\n".join(lines).replace("; ", ". ") + "\n"




def gap_details(merged, catalog, items):
    locations = item_locations(items)
    catalog_by_key = {r["key"]: r for r in catalog}
    missing = {}
    for key, entry in merged["instances"].items():
        old = catalog_by_key.get(key, {})
        old_bosses = {b["key"]: b for b in old.get("bosses", [])}
        missing_items = {}
        for claim in entry["claims"]:
            iid, boss = claim["id"], claim["boss"]
            if (iid, key, boss) not in locations:
                missing_items.setdefault(boss or "trash", set()).add(iid)
        missing[key] = {
            "newInstance": not old,
            "newBosses": [b["key"] for b in entry["instance"]["bosses"] if b["key"] not in old_bosses],
            "missingDropEdges": {boss: sorted(ids) for boss, ids in missing_items.items()},
        }
    return missing

def outcome_report(merged, summary, before, previous_items, current, items, item_results, world_results):
    """Render the outcome and review exceptions from the same facts used to import."""
    from collections import Counter

    old = {r["key"]: r for r in before}
    old_drops = item_locations(previous_items)
    current_drops = item_locations(items)
    new_ids = {r["id"] for r in items} - {r["id"] for r in previous_items}
    touched_old = set(summary["updatedItems"])
    new_verified = {r["id"] for r in items if r.get("verified")} & new_ids
    lines = [
        "## Import outcome", "",
        f"{len(before)} → {len(current)} instance records, "
        f"{sum(len(i['bosses']) for i in before)} → {sum(len(i['bosses']) for i in current)} encounters, "
        f"and {len(previous_items)} → {len(items)} catalog items.",
        f"{len(new_ids)} new items, {len(touched_old)} existing unverified items with new sources "
        f"and {len(current_drops - old_drops)} new structured drop edges. "
        f"Wowhead confirmed {len(new_verified)} new items.", "",
        "| Instance | Bosses before → after | Drop items before → after | Map ID filled | Floor IDs filled | Encounter IDs filled | NPC IDs filled |",
        "| --- | ---: | ---: | ---: | --- | ---: | ---: |",
    ]
    open_maps = []
    open_floors = []
    open_zones = []
    event_gaps = []
    npc_gaps = []
    raid_gaps = []
    dungeon_gaps = []
    for instance in sorted(current, key=lambda r: r["key"]):
        key = instance["key"]
        initial = old.get(key, {})
        bs = instance["bosses"]
        initial_bs = {b["key"]: b for b in initial.get("bosses", [])}
        old_items = {iid for iid, k, _ in old_drops if k == key}
        new_items = {iid for iid, k, _ in current_drops if k == key}
        counts = [sum(bool(b.get(f) and not initial_bs.get(b["key"], {}).get(f)) for b in bs)
                  for f in ("encounterId", "npcId")]
        added_map = instance.get("instanceId") if not initial.get("instanceId") else None
        added_floors = sorted(set(instance.get("uiMapIds", [])) - set(initial.get("uiMapIds", [])))
        floors = ", ".join(map(str, added_floors)) or "—"
        lines.append(f"| {key} | {len(initial_bs)} → {len(bs)} | {len(old_items)} → {len(new_items)} "
                     f"| {added_map or '—'} | {floors} | {counts[0]} | {counts[1]} |")
        if added_map:
            open_maps.append(f"`{key}` {added_map}")
        if not instance.get("uiMapIds"):
            open_floors.append(key)
        if not instance.get("zone"):
            open_zones.append(key)
        if missing := [b["key"] for b in bs if not b.get("encounterId")]:
            event_gaps.append((key, missing))
        if missing := [b["key"] for b in bs if not b.get("npcId")]:
            npc_gaps.append((key, missing))
        with_items = {boss for _, k, boss in current_drops if k == key}
        if missing := [b["name"]["enUS"] for b in bs if b["key"] not in with_items]:
            gaps = raid_gaps if instance["type"] == "RAID" else dungeon_gaps
            gaps.append((key, missing))
    lines += [
        "", "### In-game checks and coverage gaps", "",
        "- Read the eighth `GetInstanceInfo()` return in the newly populated maps. "
        + ", ".join(open_maps) + ".",
        "- Read `C_Map.GetBestMapForUnit('player')` on each floor of "
        + ", ".join(f"`{key}`" for key in open_floors) + ".",
        "- Missing entrance zones. " + (", ".join(f"`{key}`" for key in open_zones) or "None") + ".",
        "- Capture the first `ENCOUNTER_START` argument for the unresolved encounters and the "
        "variant IDs listed above. Rare spawns, objects and scripted events may emit no encounter event.",
        "- Recheck branching routes in Maraudon and Hyjal Summit. Maraudon wing assignments cover "
        "the explicit route descriptions in the journal. Hyjal's addon tables do not link bosses "
        "to named wings. Existing stored order values take precedence where source order differs.",
        "- Journal encounter IDs are resolved dynamically at runtime in the supplied addon. The "
        "static extraction has no independent journal-only numeric IDs to list. DungeonEncounter "
        "variants in the disagreement list have live-event consumers.",
    ]
    for key, names in raid_gaps:
        lines.append(f"- `{key}` has no imported loot in scope for "
                     + ", ".join(names) + ".")
    lines += [
        "",
        "Wowhead's raid rewards guide still leaves boss loot tables blank where drops have not been "
        "seen in-game. [Hyjal Summit rewards guide](https://www.wowhead.com/forever/guide/raids/hyjal-summit/rewards-loot-item-levels)",
        "", "#### Dungeon encounters with no in-scope drop edge", "",
    ]
    lines.append("The source may list these encounters without loot, or list only drops outside the item scope. "
                 "The Chest of the Seven loot is grouped under The Seven in the catalog, following "
                 "DungeonMaster's encounter table and DungeonJournal's description of the same reward chest.")
    lines.append("")
    lines.extend(f"- `{key}` · " + ", ".join(names) for key, names in dungeon_gaps)
    lines += ["", "#### Encounters with no runtime ID", ""]
    lines.extend(f"- `{key}` · " + ", ".join(names) for key, names in event_gaps)
    lines += ["", "#### Encounters with no creature ID", ""]
    lines.extend(f"- `{key}` · " + ", ".join(names) for key, names in npc_gaps)

    lines += ["", "## Item scope and verification", ""]
    counts = Counter(r["status"] for r in item_results)
    lines.append("The post-import item report covered the new and changed items. "
                 + ", ".join(f"{k} {v}" for k, v in sorted(counts.items())) + ".")
    lines.append("Previously verified items were immutable. See the [previous verification report]"
                 "(2026-12-09-wowhead-verification.md) for untouched baseline items.")
    lines.append("")
    unverified = {r["id"] for r in items if not r.get("verified")}
    remaining = [r for r in item_results if r["id"] in unverified]
    lines.append(f"{len(remaining)} imported or updated items remain unverified. "
                 f"The entire catalog has {len(unverified)} unverified items.")
    lines.append("")
    reason_groups = {
        "German name absent": [r["id"] for r in remaining if r.get("missingGermanName")],
        "At least one drop or other source unconfirmed": [r["id"] for r in remaining if r.get("unconfirmedSources")],
        "Tooltip and existing fields conflict": [
            r["id"] for r in remaining if r.get("conflicts") or r.get("fixes") or r.get("sourceFixes")],
        "Tooltips missing": [r["id"] for r in remaining if r["status"] in {"NOT_FETCHED", "NOT_ON_WOWHEAD"}],
    }
    for reason, ids in reason_groups.items():
        lines.append(f"- {reason} ({len(ids)}). " + (", ".join(map(str, sorted(ids))) if ids else "None"))
    lines += ["", "#### Unresolved candidate items excluded from the catalog", ""]
    unresolved = summary["unresolved"]
    if not unresolved:
        lines.append("All extracted item IDs had a usable Forever tooltip or were already cataloged.")
    for iid, details in sorted(unresolved.items(), key=lambda row: int(row[0])):
        refs = sorted(set(details["refs"]))
        lines.append(f"- {iid} · {details['name']} · {details['reason']}. "
                     + ", ".join(details["instances"]) + ". " + " ".join(f"`{ref}`" for ref in refs))
    lines += ["", "## Creature verification and conflicting IDs", ""]
    counts = Counter(r["status"] for r in world_results)
    lines.append("Wowhead boss and NPC results. "
                 + ", ".join(f"{k} {v}" for k, v in sorted(counts.items())) + ".")
    lines.append("A creature tooltip can confirm the creature and zone. Encounter order and live event "
                 "IDs still require a client check, so the extraction leaves boss records unverified.")
    lines.append("")
    for r in summary["npcDecisions"]:
        lines.append(f"- `{r['instance']}/{r['boss']}` proposed {r['candidate']}"
                     + (f", which Wowhead names {r['wowheadName']}" if r["wowheadName"] else "")
                     + (f". Selected {r['chosen']}." if r["chosen"] else ". Left empty."))
    for r in world_results:
        if r["status"] != "OK":
            details = ". ".join(r["problems"]) or r["status"]
            lines.append(f"- `{r['ref']}` {r['kind']} {r['id']} · {details}.")
    lines += [
        "", "## Contested item sources", "",
        "Existing drop edges and verified items take precedence. For new conflicting claims, an exact "
        "Forever tooltip source or agreement from two addons can override the single-source tie-break. "
        "A known top dropper does not establish a rate for another boss or for trash.", "",
    ]
    decided = set()
    for r in summary["dropDecisions"]:
        decided.add((r["instance"], r["id"]))
        rejected = ", ".join(f"{boss} ({reason})" for boss, reason in r["rejected"].items())
        selected = ", ".join(r["selected"]) or "no new edge"
        lines.append(f"- `{r['instance']}` {r['id']} · {selected}. Excluded {rejected}.")
    for r in compare_drops(merged, previous_items):
        key, iid = r["instance"], r["id"]
        if (key, iid) in decided:
            continue
        selected = sorted(boss or "trash" for i, k, boss in current_drops if i == iid and k == key)
        sources = ", ".join(f"{addon} {', '.join(bosses)}" for addon, bosses in r["addons"].items())
        decision = ", ".join(selected) or "No catalog edge passed scope or tooltip review"
        lines.append(f"- `{key}` {iid} · {sources}. Final sources {decision}.")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--merged", type=Path, default=OUT / "merged.json")
    parser.add_argument("--report", type=Path, default=OUT / "gap.md")
    parser.add_argument("--outcome", action="store_true", help="report the validated import and verification outcome")
    args = parser.parse_args()
    merged = json.loads(args.merged.read_text(encoding="utf-8"))
    catalog, items = inventory()
    if args.outcome:
        folder = args.merged.parent

        def load(name):
            return json.loads((folder / f"{name}.json").read_text(encoding="utf-8"))

        baseline = load("baseline")
        text = outcome_report(merged, load("bundle-summary"), baseline["instances"], baseline["items"],
                              catalog, items, load("item-verification"), load("world-verification"))
        args.report.write_text(text, encoding="utf-8")
        return
    args.report.write_text(gap_report(merged, catalog, items), encoding="utf-8")
    write_json(args.merged.parent / "drop-conflicts.json", compare_drops(merged, items))
    write_json(args.merged.parent / "gap-details.json", gap_details(merged, catalog, items))


if __name__ == "__main__":
    main()
