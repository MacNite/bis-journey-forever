#!/usr/bin/env python3
"""Check the item catalog and the boss/NPC/quest IDs against Wowhead Forever tooltips.

Uses only Wowhead's public tooltip API (the endpoint its tooltip script calls):
    https://nether.wowhead.com/forever/tooltip/<item|npc|quest|zone>/<id>      (enUS)
    https://nether.wowhead.com/forever/de/tooltip/<item|npc|quest|zone>/<id>   (deDE)
plus Wowhead Classic's German item names where Wowhead Forever shows only "[English name]".
Full wowhead.com pages are not fetched.

    python tools/verify_wowhead.py fetch  --cache DIR        # download missing tooltips (cached)
    python tools/verify_wowhead.py report --cache DIR [--json FILE]
    python tools/verify_wowhead.py apply  --cache DIR        # write corrections into data/items
    python tools/verify_wowhead.py world  --cache DIR [--candidates FILE] [--fetch] [--apply]

What a tooltip confirms: enUS/deDE name, quality, item level, required level, slot (equipLoc),
armor type, bind, unique, printed class restriction, the top "Dropped by" NPC with its drop
chance, and - through the recipe item's tooltip - craft profession, skill, spell, reagents.
It cannot confirm quest rewards, vendors or trash drops.

An item is set to ``verified: true`` only when every field above matches (after corrections)
and every source is confirmed. ``verified: true`` is never downgraded.
"""
from __future__ import annotations

import argparse
import html
import json
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"
UA = "bis-journey-data-check/1.0 (+addon data verification)"
BASE = {"en": "https://nether.wowhead.com/forever/tooltip/{}/{}",
        "de": "https://nether.wowhead.com/forever/de/tooltip/{}/{}",
        # Wowhead Classic, only used for German names Wowhead Forever has not localized yet
        "classic-en": "https://nether.wowhead.com/classic/tooltip/{}/{}",
        "classic-de": "https://nether.wowhead.com/classic/de/tooltip/{}/{}"}

QUALITY = ["POOR", "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "ARTIFACT", "HEIRLOOM"]
ARMOR = {1: "CLOTH", 2: "LEATHER", 3: "MAIL", 4: "PLATE"}
SLOT = {
    "Head": "INVTYPE_HEAD", "Neck": "INVTYPE_NECK", "Shoulder": "INVTYPE_SHOULDER",
    "Back": "INVTYPE_CLOAK", "Chest": "INVTYPE_CHEST", "Wrist": "INVTYPE_WRIST",
    "Hands": "INVTYPE_HAND", "Waist": "INVTYPE_WAIST", "Legs": "INVTYPE_LEGS",
    "Feet": "INVTYPE_FEET", "Finger": "INVTYPE_FINGER", "Trinket": "INVTYPE_TRINKET",
    "One-Hand": "INVTYPE_WEAPON", "Two-Hand": "INVTYPE_2HWEAPON",
    "Main Hand": "INVTYPE_WEAPONMAINHAND", "Off Hand": "INVTYPE_WEAPONOFFHAND",
    "Held In Off-hand": "INVTYPE_HOLDABLE", "Thrown": "INVTYPE_THROWN", "Relic": "INVTYPE_RELIC",
    "Ranged": "INVTYPE_RANGEDRIGHT", "Ammo": "INVTYPE_AMMO",
    "Shirt": "INVTYPE_BODY", "Tabard": "INVTYPE_TABARD",
}
# Equivalent inventory types a tooltip cannot tell apart.
SAME_SLOT = {"INVTYPE_ROBE": "INVTYPE_CHEST"}
BIND = [("Binds when picked up", "BOP"), ("Binds when equipped", "BOE"), ("Binds when used", "BOU"),
        ("Quest Item", "QUEST"), ("Binds to Blizzard account", "ACCOUNT"),
        ("Binds to account", "ACCOUNT"), ("Binds to Warband", "ACCOUNT")]
PROFESSION_SKILL = {164: "BLACKSMITHING", 165: "LEATHERWORKING", 171: "ALCHEMY", 197: "TAILORING",
                    202: "ENGINEERING", 333: "ENCHANTING", 755: "JEWELCRAFTING", 773: "INSCRIPTION",
                    185: "COOKING", 129: "FIRST_AID", 186: "MINING"}
FOREVER_ID_START = 200000
# Catalog instance name -> the name Wowhead uses for its zone.
ZONE_ALIASES = {"Sunken Temple": "The Temple of Atal'Hakkar"}
# Tooltip "Dropped by" NPC -> catalog boss key it stands for (same loot, different NPC name).
DROP_ALIASES = {
    "Mizzle the Crafty": ("DIRE_MAUL", "GORDOK_TRIBUTE"),  # hands out the Gordok tribute
    "Grand Crusader Dathrohan": ("STRATHOLME", "BALNAZZAR"),  # Balnazzar's first form
}


# --------------------------------------------------------------------------------------------
# tooltip parsing

def _norm(name: str) -> str:
    return re.sub(r"[^a-z0-9]", "", name.casefold())


def _clean(name: str) -> str:
    """Unescape a Wowhead name and collapse stray whitespace (e.g. "Wache  Mol'dar")."""
    return " ".join(html.unescape(name or "").split())


def _zone_norm(name: str) -> str:
    return _norm(re.sub(r"^the\s+", "", ZONE_ALIASES.get(name, name), flags=re.I))


def parse_item_tooltip(payload: dict[str, Any]) -> dict[str, Any]:
    """Turn a tooltip API payload ({name, quality, tooltip, ...}) into catalog-style fields."""
    tip = payload.get("tooltip", "")
    # The item's own block ends at the sell price; recipes then embed the crafted item.
    head = tip.split('<div class="whtt-sellprice"', 1)[0]
    head = re.split(r'<br /><span class="q\d"><a href="/forever/item=', head, maxsplit=1)[0]
    out: dict[str, Any] = {"name": _clean(payload.get("name", ""))}
    q = payload.get("quality")
    if isinstance(q, int) and 0 <= q < len(QUALITY):
        out["quality"] = QUALITY[q]
    m = re.search(r"<!--ilvl-->(\d+)", head)
    out["itemLevel"] = int(m.group(1)) if m else None
    m = re.search(r"<!--rlvl-->(\d+)", head)
    out["requiredLevel"] = int(m.group(1)) if m else None
    out["bind"] = "NONE"
    for text, key in BIND:
        if text in head:
            out["bind"] = key
            break
    # "Unique", "Unique (2)", "Unique-Equipped", "Unique-Equipped: Artisan's Tier (1)"
    out["unique"] = bool(re.search(r"<br>Unique\b", head))
    out["equipLoc"] = None
    out["armorType"] = "NONE"
    # Slot row; cloaks print "Back" without a subclass cell.
    m = re.search(r'<table width="100%"><tr><td>([^<]+)</td>(?:<th>(?:<!--scstart(\d+):(-?\d+)-->)?)?', head)
    if m:
        slot, cls, sub = m.group(1), m.group(2), m.group(3)
        cls_i = int(cls) if cls else None
        sub_i = int(sub) if sub else None
        loc = SLOT.get(slot)
        if slot == "Off Hand" and cls_i == 4 and sub_i == 6:
            loc = "INVTYPE_SHIELD"
        if slot == "Ranged" and cls_i == 2 and sub_i == 2:
            loc = "INVTYPE_RANGED"  # bows; guns, crossbows and wands are RANGEDRIGHT
        out["equipLoc"] = loc
        out["slotText"] = slot
        if cls_i == 4 and sub_i in ARMOR:
            out["armorType"] = ARMOR[sub_i]
    if not out["equipLoc"]:
        bag = re.search(r"<br\s*/?>\d+ Slot ([^<]+)", head)
        if bag:
            out["slotText"] = bag[1]
            out["equipLoc"] = "INVTYPE_QUIVER" if bag[1] in {"Quiver", "Ammo Pouch"} else "INVTYPE_BAG"
    m = re.search(r"Classes: (.*?)</div>", head, flags=re.S)
    out["classes"] = ([c.replace("-", "").upper() for c in re.findall(r"/class=\d+/([a-z-]+)", m.group(1))]
                      if m else None)
    m = re.search(r'whtt-droppedby">[^:<]*: ([^<]+)</div>', tip)
    out["droppedBy"] = html.unescape(m.group(1)).strip() if m else None
    m = re.search(r'whtt-dropchance">[^:<]*: ([\d.]+)%', tip)
    out["dropChance"] = float(m.group(1)) if m else None
    # recipe data (only on recipe items)
    m = re.search(r'/skill=(\d+)/[^"]*"[^>]*>[^<]*</a> \((\d+)\)', head)
    if m:
        out["recipeSkill"] = (PROFESSION_SKILL.get(int(m.group(1))), int(m.group(2)))
    m = re.search(r'/spell=(\d+)/[^"]*">Teaches you how to', tip)
    if m:
        out["recipeSpell"] = int(m.group(1))
        m2 = re.search(r'<br /><span class="q\d"><a href="/forever/item=(\d+)/', tip)
        out["recipeCreates"] = int(m2.group(1)) if m2 else None
    m = re.search(r'whtt-reagents">(.*?)</div>', tip, re.S)
    if m:
        out["reagents"] = [(int(i), int(c) if c else 1) for i, c in
                           re.findall(r'item=(\d+)/[^"]*">[^<]*</a>(?:&nbsp;\((\d+)\))?', m.group(1))]
    return out


# --------------------------------------------------------------------------------------------
# data access

def load_items() -> dict[Path, dict[str, Any]]:
    return {p: json.loads(p.read_text(encoding="utf-8")) for p in sorted((DATA / "items").glob("*.json"))}


def boss_names() -> dict[tuple[str, str], str]:
    inst = json.loads((DATA / "world" / "instances.json").read_text(encoding="utf-8"))
    return {(i["key"], b["key"]): b["name"]["enUS"] for i in inst["instances"] for b in i.get("bosses", [])}


def catalog_ids(docs: dict[Path, dict[str, Any]]) -> list[int]:
    ids: set[int] = set()
    for doc in docs.values():
        for rec in doc["items"]:
            ids.add(rec["id"])
            for src in rec.get("sources", []):
                rid = (src.get("recipe") or {}).get("itemId")
                if src["type"] == "craft" and rid:
                    ids.add(rid)
    return sorted(ids)


def cache_path(cache: Path, loc: str, item_id: int, kind: str = "item") -> Path:
    return cache / loc / kind / f"{item_id}.json"


def read_tooltip(cache: Path, loc: str, item_id: int, kind: str = "item") -> dict[str, Any] | None:
    """Payload dict, {} for an ID Wowhead does not know, None when not fetched yet."""
    p = cache_path(cache, loc, item_id, kind)
    if not p.exists():
        return None
    rec = json.loads(p.read_text(encoding="utf-8"))
    if rec.get("status") != 200:
        return {}
    body = json.loads(rec["body"])
    return body if body.get("name") else {}


def fetch(cache: Path, ids: list[int], delay: float = 0.3, kind: str = "item",
          locales: tuple[str, ...] = ("en", "de")) -> int:
    fetched = 0
    for loc in locales:
        for item_id in ids:
            p = cache_path(cache, loc, item_id, kind)
            if p.exists():
                continue
            p.parent.mkdir(parents=True, exist_ok=True)
            req = urllib.request.Request(BASE[loc].format(kind, item_id), headers={"User-Agent": UA})
            for attempt in range(4):
                try:
                    with urllib.request.urlopen(req, timeout=30) as r:
                        status, body = 200, r.read().decode("utf-8")
                except urllib.error.HTTPError as e:
                    status, body = e.code, e.read().decode("utf-8", "replace")
                    if status in (429, 500, 502, 503, 504):
                        time.sleep(2 ** attempt * 2)
                        continue
                except OSError:
                    time.sleep(2 ** attempt * 2)
                    continue
                p.write_text(json.dumps({"status": status, "body": body}), encoding="utf-8")
                fetched += 1
                break
            time.sleep(delay)
    return fetched


# --------------------------------------------------------------------------------------------
# comparison

def _en(src: dict[str, Any], field: str) -> str:
    return (src.get(field) or {}).get("enUS") or ""


def _names(text: str, npc: str) -> bool:
    """True if ``text`` names ``npc`` as a whole name."""
    return re.search(r"(?<![\w'])" + re.escape(npc) + r"(?![\w'])", text) is not None


def _placeholder(name: str) -> bool:
    """Wowhead shows "[English name]" where it has no localized name."""
    return name.startswith("[") and name.endswith("]")


def assess_item(rec: dict[str, Any], en: dict[str, Any] | None, de: dict[str, Any] | None,
                tooltips: dict[int, dict[str, Any]], bosses: dict[tuple[str, str], str],
                classic: tuple[dict[str, Any] | None, dict[str, Any] | None] | None = None
                ) -> dict[str, Any]:
    """Compare one catalog record with its tooltips. Returns fixes, notes and whether the
    record is fully confirmed."""
    res: dict[str, Any] = {"id": rec["id"], "name": rec["name"]["enUS"], "fixes": {},
                           "sourceFixes": [], "notes": [], "confirmedSources": [],
                           "unconfirmedSources": [], "conflicts": []}
    if en is None or de is None:
        res["status"] = "NOT_FETCHED"
        return res
    if not en:
        res["status"] = "NOT_ON_WOWHEAD"
        res["conflicts"].append("item ID unknown to Wowhead Forever")
        return res
    t = parse_item_tooltip(en)
    fixes = res["fixes"]

    def check(field: str, new: Any) -> None:
        old = rec.get(field)
        if old != new:
            fixes[field] = [old, new]

    if rec["name"]["enUS"] != t["name"]:
        fixes["name.enUS"] = [rec["name"]["enUS"], t["name"]]
    de_name = _clean(de.get("name", "")) if de else ""
    cur_de = rec["name"].get("deDE", "")
    if _placeholder(de_name):
        # Wowhead Forever has no German name. Classic items keep their classic name, so take it
        # from Wowhead Classic when Classic knows the same item under the same English name.
        c_en, c_de = classic or (None, None)
        c_de_name = _clean((c_de or {}).get("name", ""))
        if (rec["id"] < FOREVER_ID_START and c_en and _clean(c_en.get("name", "")) == t["name"]
                and c_de_name and not _placeholder(c_de_name)):
            de_name = c_de_name
            res["deDESource"] = "classic"
        else:
            res["notes"].append("no German name on Wowhead Forever")
            de_name = ""
    if de_name and cur_de != de_name:
        untranslated = de_name == t["name"] and rec["id"] >= FOREVER_ID_START
        if untranslated:
            res["notes"].append("Wowhead deDE name equals enUS (likely untranslated); deDE kept")
        else:
            fixes["name.deDE"] = [cur_de, de_name]
    for field in ("quality", "itemLevel", "bind", "unique"):
        if field in t:
            check(field, t[field])
    if t["requiredLevel"] is not None:
        check("requiredLevel", t["requiredLevel"])
    elif rec.get("requiredLevel") is not None:
        # Wowhead prints no level for most quest rewards; that may be real (level 0) or a
        # rendering choice, so the catalog value is kept and the item left unconfirmed.
        res["conflicts"].append(f"tooltip prints no required level (catalog: {rec['requiredLevel']})")
    if t["equipLoc"] or rec.get("equipLoc"):
        cur = rec.get("equipLoc")
        if t["equipLoc"] is None:
            res["conflicts"].append(f"catalog equipLoc {cur} but tooltip shows no slot")
        elif SAME_SLOT.get(cur, cur) != t["equipLoc"]:
            fixes["equipLoc"] = [cur, t["equipLoc"]]
        if t.get("slotText") != "Back":  # cloaks print no armor subclass
            check("armorType", t["armorType"])
    if t["classes"] is not None:
        if sorted(rec.get("classes") or []) != sorted(t["classes"]):
            fixes["classes"] = [rec.get("classes"), t["classes"]]
    elif rec.get("classes") and rec.get("equipLoc") != "INVTYPE_RELIC":
        res["notes"].append(f"catalog classes {rec['classes']} not printed on tooltip")

    bind_after = fixes.get("bind", [None, rec.get("bind")])[1]
    for idx, src in enumerate(rec.get("sources", [])):
        kind = src["type"]
        label = f"{kind}#{idx}"
        if kind == "drop" and src.get("boss"):
            boss = bosses.get((src.get("instance"), src["boss"]))
            label = f"drop {src.get('instance')}/{src['boss']}"
            alias = DROP_ALIASES.get(t["droppedBy"] or "")
            if t["droppedBy"] and boss and (_norm(t["droppedBy"]) == _norm(boss)
                                            or alias == (src.get("instance"), src["boss"])):
                res["confirmedSources"].append(label)
                if t["dropChance"] is not None and src.get("dropChance") != t["dropChance"]:
                    res["sourceFixes"].append([idx, "dropChance", src.get("dropChance"), t["dropChance"]])
            elif t["droppedBy"] and boss:
                # The tooltip names only the top dropper, so this is not a contradiction.
                res["unconfirmedSources"].append(label)
                res["otherDropper"] = True
            else:
                res["unconfirmedSources"].append(label)
        elif kind == "drop" and t["droppedBy"] and _norm(_en(src, "note")) == _norm(t["droppedBy"]):
            # NPCs that are not modelled as bosses are stored as boss=null plus their name in note.
            label = f"drop {src.get('instance')}/{t['droppedBy']}"
            res["confirmedSources"].append(label)
            if t["dropChance"] is not None and src.get("dropChance") != t["dropChance"]:
                res["sourceFixes"].append([idx, "dropChance", src.get("dropChance"), t["dropChance"]])
        elif kind == "other" and t["droppedBy"] and _names(_en(src, "text"), t["droppedBy"]):
            res["confirmedSources"].append(f"other: drops from {t['droppedBy']}")
        elif kind == "world" and src.get("auctionHouse") and not src.get("zone"):
            (res["confirmedSources"] if bind_after == "BOE" else res["unconfirmedSources"]).append("auction house")
        elif kind == "craft" and (src.get("recipe") or {}).get("itemId"):
            recipe_tip = tooltips.get(src["recipe"]["itemId"])
            if recipe_tip and src.get("skill") is None:
                prof, skill = parse_item_tooltip(recipe_tip).get("recipeSkill") or (None, None)
                if prof == src.get("profession") and skill is not None:
                    res["sourceFixes"].append([idx, "skill", None, skill])
                    src = {**src, "skill": skill}
            ok, why = check_recipe(rec["id"], src, recipe_tip)
            label = f"craft {src.get('profession')} {src.get('skill')}"
            if ok:
                res["confirmedSources"].append(label)
            else:
                res["unconfirmedSources"].append(label)
                if why:
                    res["conflicts"].append(f"{label}: {why}")
        else:
            if kind == "drop":
                label = f"drop {src.get('instance')}/trash"
            res["unconfirmedSources"].append(label)
    if res["confirmedSources"] == ["auction house"]:
        # A BoE bind shows the item is tradeable, not where it comes from.
        res["confirmedSources"].clear()
        res["unconfirmedSources"].append("auction house")
    if t["droppedBy"] and not any(s.startswith(("drop ", "other: drops")) for s in res["confirmedSources"]):
        res["notes"].append(f"tooltip: dropped by {t['droppedBy']}"
                            + (f" ({t['dropChance']}%)" if t["dropChance"] is not None else ""))
    final_de = fixes.get("name.deDE", [None, rec["name"].get("deDE", "")])[1]
    if not final_de or _placeholder(final_de):
        res["missingGermanName"] = True
    res["status"] = ("CONFIRMED" if not res["unconfirmedSources"] and not res["conflicts"]
                     and not res.get("missingGermanName") else "FIELDS_ONLY")
    return res


def check_recipe(item_id: int, src: dict[str, Any], payload: dict[str, Any] | None) -> tuple[bool, str]:
    if not payload:
        return False, "recipe item not on Wowhead" if payload == {} else ""
    r = parse_item_tooltip(payload)
    problems = []
    if r.get("recipeCreates") != item_id:
        problems.append(f"recipe creates {r.get('recipeCreates')}")
    prof, skill = r.get("recipeSkill") or (None, None)
    if prof != src.get("profession") or skill != src.get("skill"):
        problems.append(f"recipe requires {prof} {skill}")
    spell = (src.get("recipe") or {}).get("spellId")
    if spell and r.get("recipeSpell") != spell:
        problems.append(f"recipe spell {r.get('recipeSpell')}")
    want = sorted((x["item"], x["count"]) for x in src.get("reagents", []))
    if want and sorted(r.get("reagents") or []) != want:
        problems.append(f"reagents {r.get('reagents')}")
    return (not problems), "; ".join(problems)


def assess_all(cache: Path, selection: set[int] | None = None) -> tuple[dict[Path, dict[str, Any]], list[tuple[Path, dict, dict]]]:
    docs = load_items()
    bosses = boss_names()
    selected = select_items(docs, selection)
    ids = catalog_ids(selected)
    tooltips = {i: read_tooltip(cache, "en", i) for i in ids}
    results = []
    for path, doc in selected.items():
        for rec in doc["items"]:
            classic = (read_tooltip(cache, "classic-en", rec["id"]),
                       read_tooltip(cache, "classic-de", rec["id"]))
            res = assess_item(rec, tooltips.get(rec["id"]), read_tooltip(cache, "de", rec["id"]),
                              tooltips, bosses, classic)
            results.append((path, rec, res))
    return docs, results


def apply_fixes(rec: dict[str, Any], res: dict[str, Any], confirm_only: bool = False) -> bool:
    """Write a result's corrections into the record. Returns True if anything changed."""
    if rec.get("verified"):
        return False
    if confirm_only and (res["fixes"] or res["sourceFixes"]):
        return False
    changed = False
    for field, (_, new) in res["fixes"].items():
        if field.startswith("name."):
            rec["name"][field.split(".", 1)[1]] = new
        elif new is None:
            rec.pop(field, None)
        else:
            rec[field] = new
        changed = True
    for idx, field, _, new in res["sourceFixes"]:
        rec["sources"][idx][field] = new
        changed = True
    if res["status"] == "CONFIRMED" and not rec.get("verified"):
        rec["verified"] = True
        changed = True
    return changed


# --------------------------------------------------------------------------------------------
# world data: boss / NPC / quest IDs

def load_world() -> dict[str, dict[str, Any]]:
    return {n: json.loads((DATA / "world" / f"{n}.json").read_text(encoding="utf-8"))
            for n in ("instances", "npcs", "quests")}


def world_targets(world: dict[str, dict[str, Any]], candidates: dict[str, dict[str, int]] | None = None
                  ) -> list[dict[str, Any]]:
    """Every NPC/quest ID to check: the IDs in the data plus proposed candidates for null IDs."""
    cand = candidates or {}
    out = []
    for inst in world["instances"]["instances"]:
        zones = {inst["name"]["enUS"], *(inst.get("shortName") or {}).values()}
        for b in inst.get("bosses", []):
            ref = f"{inst['key']}/{b['key']}"
            nid = b.get("npcId") or cand.get("bosses", {}).get(ref)
            if nid:
                out.append({"kind": "npc", "ref": ref, "id": nid, "rec": b, "zones": zones,
                            "proposed": not b.get("npcId")})
    for n in world["npcs"]["npcs"]:
        nid = n.get("npcId") or cand.get("npcs", {}).get(n["key"])
        if nid:
            zone = ((n.get("location") or {}).get("zone") or {}).get("enUS", "")
            out.append({"kind": "npc", "ref": n["key"], "id": nid, "rec": n,
                        "zones": {z.strip() for z in zone.split(",") if z.strip()},
                        "proposed": not n.get("npcId")})
    for q in world["quests"]["quests"]:
        qid = q.get("questId") or cand.get("quests", {}).get(q["key"])
        if qid:
            out.append({"kind": "quest", "ref": q["key"], "id": qid, "rec": q, "zones": set(),
                        "proposed": not q.get("questId")})
    return out


def assess_world(t: dict[str, Any], cache: Path) -> dict[str, Any]:
    kind, rec = t["kind"], t["rec"]
    en = read_tooltip(cache, "en", t["id"], kind)
    de = read_tooltip(cache, "de", t["id"], kind)
    res = {"kind": kind, "ref": t["ref"], "id": t["id"], "proposed": t["proposed"], "problems": [],
           "fixes": {}, "wowhead": {}}
    if en is None or de is None:
        res["status"] = "NOT_FETCHED"
        return res
    if not en:
        res["status"] = "NOT_ON_WOWHEAD"
        res["problems"].append("ID unknown to Wowhead Forever")
        return res
    name = _clean(en["name"])
    res["wowhead"]["name"] = name
    if _norm(name) != _norm(rec["name"]["enUS"]):
        res["problems"].append(f"name is {name!r}")
    elif name != rec["name"]["enUS"]:
        res["fixes"]["name.enUS"] = [rec["name"]["enUS"], name]
    de_name = _clean(de.get("name", "")) if de else ""
    if de_name and de_name != rec["name"].get("deDE") and not (de_name == name and t["id"] >= FOREVER_ID_START):
        res["fixes"]["name.deDE"] = [rec["name"].get("deDE"), de_name]
    if kind == "npc":
        zone_id = (en.get("map") or {}).get("zone")
        ztip = read_tooltip(cache, "en", zone_id, "zone") if zone_id else None
        zname = _clean(ztip["name"]) if ztip else None
        res["wowhead"]["zone"] = zname or zone_id
        if t["zones"] and not (zname and any(_zone_norm(z) == _zone_norm(zname)
                                             or _zone_norm(zname) in _zone_norm(z) for z in t["zones"])):
            res["problems"].append(f"Wowhead zone is {zname or zone_id!r}, expected one of {sorted(t['zones'])}")
    else:
        m = re.search(r'<b class="q0">Level (\d+)</b>', en.get("tooltip", ""))
        if m and rec.get("level") and int(m.group(1)) != rec["level"]:
            res["problems"].append(f"level is {m.group(1)} (catalog {rec['level']})")
    res["status"] = "OK" if not res["problems"] else "MISMATCH"
    return res


def run_world(cache: Path, candidates_file: Path | None, do_fetch: bool, do_apply: bool,
              report_file: Path | None = None, confirm_only: bool = False, delay: float = 0.3,
              kinds: tuple[str, ...] = ("npc", "quest")) -> int:
    world = load_world()
    cand = json.loads(candidates_file.read_text(encoding="utf-8")) if candidates_file else None
    targets = [target for target in world_targets(world, cand) if target["kind"] in kinds]
    if do_fetch:
        for kind in kinds:
            fetch(cache, sorted({t["id"] for t in targets if t["kind"] == kind}), delay=delay, kind=kind)
        zone_ids = set()
        for t in targets:
            tip = read_tooltip(cache, "en", t["id"], t["kind"]) if t["kind"] == "npc" else None
            if tip and (tip.get("map") or {}).get("zone"):
                zone_ids.add(tip["map"]["zone"])
        fetch(cache, sorted(zone_ids), delay=delay, kind="zone")
    results = [assess_world(t, cache) for t in targets]
    changed = False
    for t, r in zip(targets, results):
        flag = "proposed " if r["proposed"] else ""
        if r["problems"] or r["fixes"] or r["proposed"]:
            print(f"{r['status']:<13} {flag}{r['kind']} {r['ref']} = {r['id']} {r['wowhead']}")
            for p_ in r["problems"]:
                print(f"              {p_}")
            for f, (old, new) in r["fixes"].items():
                print(f"              fix {f}: {old!r} -> {new!r}")
        if do_apply and r["status"] == "OK" and not t["rec"].get("verified"):
            rec = t["rec"]
            if r["proposed"]:
                rec["questId" if t["kind"] == "quest" else "npcId"] = t["id"]
            changed = changed or r["proposed"]
            for f, (old, new) in r["fixes"].items():
                if confirm_only and (old is not None or _placeholder(new)):
                    continue
                locale = f.split(".", 1)[1]
                rec["name"][locale] = new
                if confirm_only:
                    url = BASE["de" if locale == "deDE" else "en"].format(t["kind"], t["id"])
                    if url not in rec.setdefault("refs", []):
                        rec["refs"].append(url)
                changed = True
    if do_apply and changed:
        for name, doc in world.items():
            (DATA / "world" / f"{name}.json").write_text(
                json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    counts: dict[str, int] = {}
    for r in results:
        counts[r["status"]] = counts.get(r["status"], 0) + 1
    if report_file:
        report_file.write_text(json.dumps(results, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(counts)
    return 0


def select_items(docs, selection):
    if selection is None:
        return docs
    return {path: {"items": [rec for rec in doc["items"] if rec["id"] in selection]}
            for path, doc in docs.items()}


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("command", choices=["fetch", "report", "apply", "world"])
    ap.add_argument("--cache", type=Path, default=ROOT / ".wowhead-cache")
    ap.add_argument("--json", type=Path, help="report/world: also write the full result list here")
    ap.add_argument("--candidates", type=Path,
                    help='world: JSON {"bosses": {"INSTANCE/BOSS": npcId}, "npcs": {KEY: npcId}, '
                         '"quests": {KEY: questId}} proposed for null IDs')
    ap.add_argument("--fetch", action="store_true", help="world: download missing tooltips first")
    ap.add_argument("--apply", action="store_true", help="world: write IDs and names that check out")
    ap.add_argument("--selection", type=Path, help="restrict item operations to a JSON array of item IDs")
    ap.add_argument("--world-kind", choices=("npc", "quest"), help="restrict world checks to one tooltip kind")
    ap.add_argument("--delay", type=float, default=0.3, help="seconds between requests, minimum 0.3")
    ap.add_argument("--forever-only", action="store_true", help="fetch only Forever tooltip locales")
    ap.add_argument("--confirm-only", action="store_true",
                    help="preserve populated fields during apply; still confirm exact item matches")
    args = ap.parse_args(argv)
    if args.delay < 0.3:
        ap.error("--delay must be at least 0.3 seconds")

    if args.command == "world":
        return run_world(args.cache, args.candidates, args.fetch, args.apply,
                         args.json, args.confirm_only, args.delay,
                         (args.world_kind,) if args.world_kind else ("npc", "quest"))
    selection = set(json.loads(args.selection.read_text(encoding="utf-8"))) if args.selection else None

    if args.command == "fetch":
        ids = catalog_ids(select_items(load_items(), selection))
        n = fetch(args.cache, ids, delay=args.delay)
        if not args.forever_only:
            untranslated = [
                i for i in ids if i < FOREVER_ID_START
                and _placeholder(_clean((read_tooltip(args.cache, "de", i) or {}).get("name", "")))
            ]
            n += fetch(args.cache, untranslated, delay=args.delay, locales=("classic-en", "classic-de"))
        print(f"fetched {n} tooltip(s) into {args.cache}")
        return 0

    docs, results = assess_all(args.cache, selection)
    counts: dict[str, int] = {}
    for _, rec, res in results:
        counts[res["status"]] = counts.get(res["status"], 0) + 1
    if args.command == "report":
        for _, rec, res in results:
            if res["fixes"] or res["conflicts"] or res["sourceFixes"]:
                print(f"{rec['id']:>7} {res['status']:<14} {rec['name']['enUS']}")
                for f, (old, new) in res["fixes"].items():
                    print(f"          fix {f}: {old!r} -> {new!r}")
                for idx, f, old, new in res["sourceFixes"]:
                    print(f"          fix sources[{idx}].{f}: {old!r} -> {new!r}")
                for c in res["conflicts"]:
                    print(f"          CONFLICT {c}")
        if args.json:
            args.json.write_text(json.dumps([r for _, _, r in results], indent=2, ensure_ascii=False),
                                 encoding="utf-8")
        print(counts)
        return 0

    touched = set()
    for path, rec, res in results:
        if apply_fixes(rec, res, args.confirm_only):
            touched.add(path)
    for path in sorted(touched):
        path.write_text(json.dumps(docs[path], indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"updated {len(touched)} file(s); {counts}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
