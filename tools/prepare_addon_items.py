#!/usr/bin/env python3
"""Cache Forever tooltips and classify addon item IDs before bundle creation."""
import argparse
import json
import re
from collections import Counter
from pathlib import Path

import verify_wowhead as wow
from extract_addon_data import OUT, ROOT, inventory, localized, write_json

RECIPE_NAME = re.compile(r"^(?:Pattern|Plans|Recipe|Formula|Schematic|Blueprint|Design|Technique):")
QUEST_TEXT = re.compile(r"\b(?:Quest Item|This Item Begins a Quest|Starts a Quest)\b", re.I)
TOKEN_TEXT = re.compile(r"(?i)\b(?:exchange|turn in|redeem|purchase)\b[^<]{0,160}\b(?:tier|armor|set piece)\b")
METADATA = ("quality", "itemLevel", "requiredLevel", "equipLoc", "armorType", "bind", "unique", "classes")


def item_url(item_id, locale="en"):
    segment = "/de" if locale == "de" else ""
    return f"https://nether.wowhead.com/forever{segment}/tooltip/item/{item_id}"


def item_claims(merged):
    claims = {}
    for entry in merged["instances"].values():
        for claim in entry["claims"]:
            claims.setdefault(claim["id"], []).append(claim)
    return claims


def classify(payload, parsed, claims):
    """Use printed item types and explicit loot annotations without class filters."""
    if parsed["equipLoc"] and parsed.get("quality") not in {"POOR", "COMMON", None}:
        return "equipment"
    text = payload["tooltip"]
    if QUEST_TEXT.search(text) or any(row.get("quest") for row in claims):
        return "quest"
    if RECIPE_NAME.match(parsed["name"]) or (parsed.get("recipeSkill") and parsed.get("recipeSpell")):
        return "recipe"
    if TOKEN_TEXT.search(text) or any(row.get("token") for row in claims):
        return "token"
    return "outside scope"


def read(cache, locale, item_id):
    try:
        return wow.read_tooltip(cache, locale, item_id)
    except (ValueError, KeyError, TypeError):
        return {}


def prepare_metadata(merged, cache, existing):
    records = {}
    for iid, claims in sorted(item_claims(merged).items()):
        en = read(cache, "en", iid)
        de = read(cache, "de", iid)
        name_hint = next((claim["name"] for claim in claims if claim.get("name")), f"Item {iid}")
        if iid in existing:
            records[iid] = {"status": "existing"}
            continue
        if not en or not isinstance(en.get("tooltip"), str) or not en["tooltip"].strip():
            reason = "Forever tooltip was not cached" if en is None else "No usable enUS Forever tooltip"
            records[iid] = {"status": "unresolved", "name": name_hint, "reason": reason}
            continue
        parsed = wow.parse_item_tooltip(en)
        if not parsed["name"] or wow._placeholder(parsed["name"]) or not parsed.get("quality"):
            records[iid] = {"status": "unresolved", "name": name_hint,
                            "reason": "Forever tooltip has no usable item name or quality"}
            continue
        scope = classify(en, parsed, claims)
        if scope == "outside scope":
            records[iid] = {"status": scope, "name": parsed["name"]}
            continue
        german = wow._clean((de or {}).get("name", ""))
        translated = german and not wow._placeholder(german) and (
            german != parsed["name"] or iid < wow.FOREVER_ID_START
        )
        item = {"id": iid, "name": localized(parsed["name"], german if translated else None),
                "verified": False, "refs": [item_url(iid)]}
        if translated:
            item["refs"].append(item_url(iid, "de"))
        for field in METADATA:
            value = parsed.get(field)
            if value is not None and (field not in {"itemLevel", "requiredLevel"} or value > 0):
                item[field] = value
        if scope == "token":
            item["isReagent"] = True
        scope_refs = {claim.get("scopeRef") or claim.get("ref") for claim in claims
                      if (scope == "token" and claim.get("token")) or (scope == "quest" and claim.get("quest"))}
        records[iid] = {"status": scope, "item": item, "scopeRefs": sorted(ref for ref in scope_refs if ref)}
    return records


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--merged", type=Path, default=OUT / "merged.json")
    parser.add_argument("--metadata", type=Path, default=OUT / "item-metadata.json")
    parser.add_argument("--cache", type=Path, default=ROOT / ".wowhead-cache")
    parser.add_argument("--fetch", action="store_true", help="download missing enUS and deDE tooltips")
    parser.add_argument("--delay", default=0.3, type=float, help="seconds between requests, minimum 0.3")
    args = parser.parse_args()
    if args.delay < 0.3:
        parser.error("--delay must be at least 0.3 seconds")
    merged = json.loads(args.merged.read_text(encoding="utf-8"))
    _, items = inventory()
    existing = {r["id"] for r in items}
    if args.fetch:
        ids = sorted(set(item_claims(merged)) - existing)
        for start in range(0, len(ids), 30):
            print(f"{start}/{len(ids)} candidates, fetched "
                  f"{wow.fetch(args.cache, ids[start:start + 30], args.delay)} tooltip(s)", flush=True)
    metadata = prepare_metadata(merged, args.cache, existing)
    write_json(args.metadata, metadata)
    print(dict(sorted(Counter(e["status"] for e in metadata.values()).items())))


if __name__ == "__main__":
    main()
