#!/usr/bin/env python3
"""Build per-instance WORLD bundles and record each contested loot decision."""
import argparse
import copy
import json
import re
from collections import defaultdict
from pathlib import Path
from urllib.parse import quote

import prepare_addon_items as metadata
import verify_wowhead as wow
from extract_addon_data import OUT, ROOT, inventory, localized, norm, write_json


def addon_ref(source):
    path, line = source.rsplit(":", 1)
    return f"file:docs/source/{quote(path, safe='/')}#L{line}"


def refs_for_claims(claims):
    return sorted({addon_ref(claim[field]) for claim in claims
                   for field in ("ref", "scopeRef") if claim.get(field)})


def boss_patch(existing, proposed):
    """Emit only missing facts and preserve each existing key and populated field."""
    if existing.get("verified"):
        return None
    if not existing:
        return {**proposed, "refs": [r if r.startswith("https:") else addon_ref(r) for r in proposed["refs"]]}
    patch = {"key": existing["key"], "name": dict(existing["name"]), "order": existing["order"]}
    for key, value in proposed.items():
        if key in {"name", "refs", "verified"}:
            continue
        if key not in patch and existing.get(key) is None and value is not None:
            patch[key] = value
    if "deDE" not in patch["name"] and proposed["name"].get("deDE"):
        patch["name"]["deDE"] = proposed["name"]["deDE"]
    if patch == {k: existing[k] for k in ("key", "name", "order")}:
        return None
    return {**patch, "verified": False, "refs": [r if r.startswith("https:") else addon_ref(r) for r in proposed["refs"]]}


def instance_patch(existing, proposed):
    if existing.get("verified"):
        return None
    patch = {"key": proposed["key"], "type": proposed["type"], "size": proposed["size"],
             "name": proposed["name"], "verified": False,
             "refs": [r if r.startswith("https:") else addon_ref(r) for r in proposed["refs"]]}
    for field in ("instanceId", "minLevel", "maxLevel", "zone", "uiMapIds"):
        if proposed.get(field) and not existing.get(field):
            patch[field] = proposed[field]
        elif field == "zone" and proposed.get(field, {}).get("deDE") and not existing.get("zone", {}).get("deDE"):
            patch[field] = proposed[field]
    by_key = {b["key"]: b for b in existing.get("bosses", [])}
    patch["bosses"] = [change for boss in proposed["bosses"]
                       if (change := boss_patch(by_key.get(boss["key"], {}), boss)) is not None]
    if proposed.get("wings") and proposed["wings"] != existing.get("wings"):
        patch["wings"] = proposed["wings"]
    return patch


def confirmed_boss(boss_names, instance, boss, item_tip):
    dropper = item_tip.get("droppedBy")
    if not dropper or boss is None:
        return False
    return (norm(dropper) == norm(boss_names.get(boss, ""))
            or wow.DROP_ALIASES.get(dropper) == (instance, boss))


def pick_edges(key, boss_names, claims, ranking, existing, tip):
    """Reconcile conflicting addon locations within the same instance and item."""
    by_edge = defaultdict(list)
    by_addon = defaultdict(set)
    for claim in claims:
        boss = claim["boss"]
        if boss is None or boss in boss_names:
            by_edge[boss].append(claim)
            by_addon[claim["addon"]].add(boss)
    previous = {s.get("boss") for s in existing.get("sources", [])
                if s["type"] == "drop" and s["instance"] == key}
    preferred = next((by_addon[a] for a in ranking if a in by_addon), set())
    tooltip_match = any(confirmed_boss(boss_names, key, boss, tip) for boss in by_edge)
    result = []
    skipped = {}
    for boss, rows in sorted(by_edge.items(), key=lambda e: e[0] or ""):
        confirmed = confirmed_boss(boss_names, key, boss, tip)
        support = {r["addon"] for r in rows}
        if boss in previous:
            continue
        if existing.get("verified"):
            skipped[boss] = "Verified catalog item retained"
            continue
        if previous:
            skipped[boss] = "Existing drop locations in this instance retained"
            continue
        if tooltip_match and len(by_addon) > 1 and len(support) < 2 and not confirmed:
            skipped[boss] = "Forever tooltip confirms the competing location"
            continue
        if boss not in preferred and len(support) < 2 and not confirmed:
            skipped[boss] = "Conflicting single-source location lost the measured source tie-break"
            continue
        edge = {"type": "drop", "instance": key, "boss": boss}
        if confirmed and tip.get("dropChance") is not None:
            edge["dropChance"] = tip["dropChance"]
        # Atlas rates ship with the legacy Classic database. Preserve them in the
        # extraction for review; a matching Forever tooltip establishes a rate.
        result.append((edge, rows))
    return result, skipped


def review_npc_ids(key, row, existing, cache):
    """Reject IDs with a conflicting Forever creature tooltip before writing a new field."""
    previous = {b["key"]: b for b in existing.get("bosses", [])}
    proposed = copy.deepcopy(row["instance"])
    reviewed = []
    for boss in proposed["bosses"]:
        old = previous.get(boss["key"], {})
        current = boss.get("npcId")
        if old.get("npcId") or old.get("verified") or not current:
            continue
        evidence = row["npcCandidates"][boss["key"]]
        labels = {*evidence["names"], boss["name"]["enUS"]}
        names = {norm(n) for n in labels}
        names.update(norm(part) for label in labels
                     for part in re.split(r" and | & | the ", label) if len(part) >= 4)
        matches = []
        mismatches = {}
        for iid in evidence["ids"]:
            tooltip = wow.read_tooltip(cache, "en", iid, "npc") or {}
            name = tooltip.get("name")
            tooltip_names = {norm(wow._clean(v)) for v in re.findall(r"<td>([^<]+)</td>", tooltip.get("tooltip", ""))}
            if name and ({norm(name), norm(name.split(",", 1)[0])} | tooltip_names) & names:
                matches.append(iid)
            elif name:
                mismatches[iid] = name
        selected = current
        if boss["kind"] == "CHEST":
            selected = None
        elif current in mismatches:
            selected = matches[0] if matches else None
        if selected and selected in matches:
            boss["refs"].append(wow.BASE["en"].format("npc", selected))
        if selected != current:
            reviewed.append({"instance": key, "boss": boss["key"], "candidate": current,
                             "wowheadName": mismatches.get(current), "chosen": selected,
                             "refs": boss["refs"]})
            boss["npcId"] = selected

    return proposed, reviewed


def prepare_bundles(merged, item_data, previous_instances, previous_items, cache):
    existing_by_id = {r["id"]: r for r in previous_items}
    before = {r["key"]: r for r in previous_instances}
    bundles = {}
    decisions = []
    npc_decisions = []
    unresolved = {}
    applied = defaultdict(set)
    item_ids = set()
    for key, row in sorted(merged["instances"].items()):
        bundle = {"bundleVersion": 1, "scope": {"kind": "WORLD"}, "generator": "extract_addon_data.py",
                  "instances": [], "items": [], "unresolved": []}
        previous = before.get(key, {})
        proposed, id_review = review_npc_ids(key, row, previous, cache)
        npc_decisions.extend(id_review)
        # DungeonMaster stores a separate outdoor entrance area for some maps.
        # Resolve its display name through the zone tooltip only when needed.
        entrance = row["entranceArea"]
        if entrance and not proposed.get("zone"):
            area = entrance["id"]
            tip = wow.read_tooltip(cache, "en", area, "zone") or {}
            de = wow.read_tooltip(cache, "de", area, "zone") or {}
            if tip.get("name"):
                german = de.get("name")
                proposed["zone"] = localized(tip["name"], german if german and not wow._placeholder(german) else None)
                proposed["refs"].extend([entrance["ref"], wow.BASE["en"].format("zone", area)])
                if proposed["zone"].get("deDE"):
                    proposed["refs"].append(wow.BASE["de"].format("zone", area))
        if patch := instance_patch(previous, proposed):
            bundle["instances"].append(patch)
        boss_rows = list(previous.get("bosses", []))
        if not previous.get("verified"):
            boss_rows.extend(proposed["bosses"])
        names = {b["key"]: b["name"]["enUS"] for b in boss_rows}

        claims_by_id = defaultdict(list)
        for claim in row["claims"]:
            claims_by_id[claim["id"]].append(claim)
        for iid, claims in sorted(claims_by_id.items()):
            old = existing_by_id.get(iid, {})
            info = item_data[str(iid)]
            if info["status"] == "outside scope":
                continue
            if info["status"] == "unresolved":
                issue = unresolved.setdefault(iid, {"name": info["name"], "reason": info["reason"],
                                                    "instances": [], "refs": []})
                issue["instances"].append(key)
                refs = refs_for_claims(claims)
                issue["refs"].extend(refs)
                bundle["unresolved"].append({
                    "kind": "ITEM", "name": {"enUS": info["name"]},
                    "context": key, "reason": info["reason"],
                    "candidateUrls": [metadata.item_url(iid), *refs],
                })
                continue
            payload = metadata.read(cache, "en", iid)
            tip = wow.parse_item_tooltip(payload) if payload else {}
            picked, rejected = pick_edges(key, names, claims, merged["ranking"], old, tip)
            if rejected:
                candidates = {c["boss"] or "trash" for c in claims}
                decisions.append({
                    "id": iid, "instance": key, "candidates": sorted(candidates),
                    "selected": [edge["boss"] or "trash" for edge, _ in picked],
                    "rejected": {boss or "trash": reason for boss, reason in rejected.items()},
                })
            if not picked:
                continue
            record = copy.deepcopy(info["item"]) if not old else {
                "id": iid, "name": old["name"], "verified": False,
                "refs": [metadata.item_url(iid)] if payload else [],
            }
            record["sources"] = [edge for edge, _ in picked]
            claimed_refs = refs_for_claims([claim for _, rows in picked for claim in rows])
            claimed_refs.extend(addon_ref(ref) for ref in info.get("scopeRefs", []))
            record["refs"] = list(dict.fromkeys([*record["refs"], *claimed_refs]))
            bundle["items"].append(record)
            item_ids.add(iid)
            applied[key].update((iid, edge["boss"]) for edge, _ in picked)
        bundles[key] = bundle
    return bundles, {"unresolved": unresolved, "dropDecisions": decisions, "npcDecisions": npc_decisions,
                     "updatedItems": sorted(item_ids & existing_by_id.keys()),
                     "newItems": sorted(item_ids - existing_by_id.keys()),
                     "addedEdges": {k: sorted(v, key=lambda e: (e[0], e[1] or "")) for k, v in applied.items()}}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--merged", type=Path, default=OUT / "merged.json")
    parser.add_argument("--metadata", type=Path, default=OUT / "item-metadata.json")
    parser.add_argument("--cache", type=Path, default=ROOT / ".wowhead-cache")
    parser.add_argument("--inbox", type=Path, default=ROOT / "data/inbox")
    parser.add_argument("--fetch-world-evidence", action="store_true",
                        help="fetch proposed creature IDs and missing entrance zone names")
    parser.add_argument("--delay", default=0.3, type=float, help="seconds between requests, minimum 0.3")
    args = parser.parse_args()
    if args.delay < 0.3:
        parser.error("--delay must be at least 0.3 seconds")
    merged = json.loads(args.merged.read_text(encoding="utf-8"))
    if args.fetch_world_evidence:
        candidates = {iid for row in merged["instances"].values()
                      for evidence in row["npcCandidates"].values() for iid in evidence["ids"]}
        areas = {row["entranceArea"]["id"] for row in merged["instances"].values()
                 if row.get("entranceArea") and not row["instance"].get("zone")}
        print("Creature tooltip downloads:", wow.fetch(args.cache, sorted(candidates), args.delay, kind="npc"))
        print("Entrance tooltip downloads:", wow.fetch(args.cache, sorted(areas), args.delay, kind="zone"))
    item_data = json.loads(args.metadata.read_text(encoding="utf-8"))
    before, catalog = inventory()
    bundles, summary = prepare_bundles(merged, item_data, before, catalog, args.cache)
    write_json(args.metadata.parent / "baseline.json", {"instances": before, "items": catalog})
    write_json(args.metadata.parent / "verify-items.json", sorted(summary["newItems"] + summary["updatedItems"]))
    for key, bundle in bundles.items():
        write_json(args.inbox / f"addon_{key.lower()}.json", bundle)
    write_json(args.metadata.parent / "bundle-summary.json", summary)
    print(f"{len(bundles)} bundles, {len(summary['newItems'])} new item IDs, "
          f"{len(summary['updatedItems'])} existing items with additional sources, "
          f"{len(summary['unresolved'])} unresolved IDs")


if __name__ == "__main__":
    main()
