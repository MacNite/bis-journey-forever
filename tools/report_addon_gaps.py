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

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--merged", type=Path, default=OUT / "merged.json")
    parser.add_argument("--report", type=Path, default=OUT / "gap.md")
    args = parser.parse_args()
    merged = json.loads(args.merged.read_text(encoding="utf-8"))
    catalog, items = inventory()
    args.report.write_text(gap_report(merged, catalog, items), encoding="utf-8")
    write_json(args.merged.parent / "drop-conflicts.json", compare_drops(merged, items))
    write_json(args.merged.parent / "gap-details.json", gap_details(merged, catalog, items))


if __name__ == "__main__":
    main()
