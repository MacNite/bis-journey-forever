"""Tests for tools/verify_wowhead.py - run with: python -m pytest tools/tests

Fixtures are trimmed copies of real Wowhead Forever tooltip API responses; no network is used.
"""
from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("verify_wowhead", ROOT / "tools" / "verify_wowhead.py")
vw = importlib.util.module_from_spec(SPEC)
sys.modules["verify_wowhead"] = vw
SPEC.loader.exec_module(vw)

NAGLERING = {"name": "Naglering", "quality": 3, "tooltip": (
    '<table><tr><td><!--nstart--><b class="q3">Naglering</b><!--nend--><span class="q"><br>Item Level '
    '<!--ilvl-->59</span><!--bo--><br>Binds when picked up<br>Unique-Equipped<!--ue--><!--ue-->'
    '<table width="100%"><tr><td>Finger</td><th><!--scstart4:-2--><span class="q1"></span><!--scend-->'
    '</th></tr></table><!--rf--><span><!--stat7-->+10 Stamina</span></td></tr></table><table><tr><td>'
    'Requires Level <!--rlvl-->54<br><!--rr--><div class="whtt-sellprice">Sell Price: <span '
    'class="moneygold">1</span></div><div class="whtt-extra whtt-droppedby">Dropped by: Golem Lord '
    'Argelmach</div><div class="whtt-extra whtt-dropchance">Drop Chance: 22.08%</div></td></tr></table>'
    '<!--i?11669:1:60:54-->')}

CLOAK = {"name": "Cloak of Warding", "quality": 3, "tooltip": (
    '<table><tr><td><b class="q3">Cloak of Warding</b><span class="q"><br>Item Level <!--ilvl-->62'
    '</span><!--bo--><br>Binds when equipped<!--ue--><!--ue--><table width="100%"><tr><td>Back</td>'
    '</tr></table><!--rf--><span><!--amr-->44 Armor</span></td></tr></table><table><tr><td>Requires '
    'Level <!--rlvl-->57<br><!--rr--><div class="whtt-sellprice">Sell Price: 1</div></td></tr></table>')}

TROUSERS = {"name": "Grovekeeper Trousers", "quality": 4, "tooltip": (
    '<table><tr><td><b class="q4">Grovekeeper Trousers</b><span class="q"><br>Item Level <!--ilvl-->60'
    '</span><!--bo--><br>Binds when equipped<!--ue--><br>Unique-Equipped: Artisan\'s Tier (1)<!--ue-->'
    '<table width="100%"><tr><td>Legs</td><th><!--scstart4:2--><span class="q1">Leather</span>'
    '<!--scend--></th></tr></table><div class="wowhead-tooltip-item-classes">Classes: <a '
    'href="/forever/class=11/druid" class="c11">Druid</a></div></td></tr></table><table><tr><td>Requires '
    'Level <!--rlvl-->60<br><!--rr--><div class="whtt-sellprice">Sell Price: 3</div></td></tr></table>')}

PLANS = {"name": "Plans: Dawnbringer Shoulders", "quality": 3, "tooltip": (
    '<table><tr><td><b class="q3">Plans: Dawnbringer Shoulders</b><span class="q whtt-extra whtt-ilvl">'
    '<br>Item Level <!--ilvl-->58</span><!--bo--><!--ue--><!--ue--></td></tr></table><table><tr><td>'
    'Requires <a href="/forever/skill=164/blacksmithing" class="q1">Blacksmithing</a> (265)<br>'
    '<span class="q2">Use: <a href="/forever/spell=16660/dawnbringer-shoulders">Teaches you how to make '
    'Dawnbringer Shoulders.</a></span><div class="whtt-sellprice">Sell Price: 55</div><br /><span '
    'class="q3"><a href="/forever/item=12625/dawnbringer-shoulders">Dawnbringer Shoulders</a></span>'
    '<span class="q"><br>Item Level <!--ilvl-->58</span><!--bo--><br>Binds when equipped<table '
    'width="100%"><tr><td>Shoulder</td><th><!--scstart4:4--><span class="q1">Plate</span></th></tr>'
    '</table>Requires Level <!--rlvl-->53<br><div class="whtt-sellprice">Sell Price: 1</div>'
    '<div class="q1 whtt-extra whtt-reagents"><br />Requires <a href="/forever/item=12359/thorium-bar">'
    'Thorium Bar</a>&nbsp;(20), <a href="/forever/item=12360/arcanite-bar">Arcanite Bar</a>&nbsp;(4), '
    '<a href="/forever/item=7080/essence-of-water">Essence of Water</a></div></td></tr></table>')}

BOSSES = {("BLACKROCK_DEPTHS", "GOLEM_LORD_ARGELMACH"): "Golem Lord Argelmach",
          ("BLACKROCK_DEPTHS", "LORD_ROCCOR"): "Lord Roccor"}


def naglering_record(**over):
    rec = {"id": 11669, "name": {"enUS": "Naglering", "deDE": "[Naglering]"}, "verified": False,
           "quality": "RARE", "itemLevel": 59, "requiredLevel": 54, "equipLoc": "INVTYPE_FINGER",
           "armorType": "NONE", "bind": "BOP", "unique": True,
           "sources": [{"type": "drop", "instance": "BLACKROCK_DEPTHS", "boss": "GOLEM_LORD_ARGELMACH",
                        "dropChance": 20.0}]}
    rec.update(over)
    return rec


def test_parse_ring_with_drop():
    t = vw.parse_item_tooltip(NAGLERING)
    assert t["quality"] == "RARE" and t["itemLevel"] == 59 and t["requiredLevel"] == 54
    assert t["bind"] == "BOP" and t["unique"] is True
    assert t["equipLoc"] == "INVTYPE_FINGER" and t["armorType"] == "NONE"
    assert t["droppedBy"] == "Golem Lord Argelmach" and t["dropChance"] == 22.08
    assert t["classes"] is None


def test_parse_cloak_without_subclass():
    t = vw.parse_item_tooltip(CLOAK)
    assert t["equipLoc"] == "INVTYPE_CLOAK" and t["slotText"] == "Back"
    assert t["unique"] is False and t["bind"] == "BOE" and t["droppedBy"] is None


def test_parse_unique_category_and_classes():
    t = vw.parse_item_tooltip(TROUSERS)
    assert t["unique"] is True
    assert t["armorType"] == "LEATHER" and t["classes"] == ["DRUID"]


def test_parse_recipe_reads_skill_spell_product_and_reagents():
    t = vw.parse_item_tooltip(PLANS)
    assert t["recipeSkill"] == ("BLACKSMITHING", 265)
    assert t["recipeSpell"] == 16660 and t["recipeCreates"] == 12625
    assert t["reagents"] == [(12359, 20), (12360, 4), (7080, 1)]
    # the embedded crafted item must not leak into the recipe's own fields
    assert t["equipLoc"] is None and t["requiredLevel"] is None


def test_confirmed_drop_fills_german_name_and_drop_chance():
    res = vw.assess_item(naglering_record(), NAGLERING, {"name": "Naglering"}, {}, BOSSES)
    assert res["status"] == "CONFIRMED"
    assert res["fixes"] == {"name.deDE": ["[Naglering]", "Naglering"]}
    assert res["sourceFixes"] == [[0, "dropChance", 20.0, 22.08]]
    rec = naglering_record()
    assert vw.apply_fixes(rec, res) is True
    assert rec["verified"] is True and rec["name"]["deDE"] == "Naglering"
    assert rec["sources"][0]["dropChance"] == 22.08


def test_other_boss_leaves_item_unconfirmed():
    rec = naglering_record(sources=[{"type": "drop", "instance": "BLACKROCK_DEPTHS", "boss": "LORD_ROCCOR"}])
    res = vw.assess_item(rec, NAGLERING, {"name": "Naglering"}, {}, BOSSES)
    assert res["status"] == "FIELDS_ONLY"
    assert res["unconfirmedSources"] == ["drop BLACKROCK_DEPTHS/LORD_ROCCOR"]


def test_missing_required_level_on_tooltip_is_kept_and_blocks_verification():
    tip = {**NAGLERING, "tooltip": NAGLERING["tooltip"].replace("Requires Level <!--rlvl-->54<br>", "")}
    res = vw.assess_item(naglering_record(), tip, {"name": "Naglering"}, {}, BOSSES)
    assert "requiredLevel" not in res["fixes"]
    assert res["status"] == "FIELDS_ONLY"
    assert any("no required level" in c for c in res["conflicts"])


def test_field_mismatch_is_corrected():
    res = vw.assess_item(naglering_record(itemLevel=58, unique=False), NAGLERING, {"name": "Naglering"},
                         {}, BOSSES)
    assert res["fixes"]["itemLevel"] == [58, 59]
    assert res["fixes"]["unique"] == [False, True]


def test_untranslated_forever_name_keeps_placeholder():
    rec = {"id": 270000, "name": {"enUS": "Naglering", "deDE": "[Naglering]"}, "verified": False}
    res = vw.assess_item(rec, NAGLERING, {"name": "Naglering"}, {}, BOSSES)
    assert "name.deDE" not in res["fixes"]


def test_quest_source_stays_unconfirmed_and_verified_is_never_downgraded():
    rec = naglering_record(verified=True, sources=[{"type": "quest", "quest": "SOME_QUEST"}])
    res = vw.assess_item(rec, NAGLERING, {"name": "Naglering"}, {}, BOSSES)
    assert res["status"] == "FIELDS_ONLY"
    vw.apply_fixes(rec, res)
    assert rec["verified"] is True


def test_auction_house_alone_does_not_confirm():
    rec = {"id": 18413, "name": {"enUS": "Cloak of Warding", "deDE": "Umhang"}, "verified": False,
           "quality": "RARE", "itemLevel": 62, "requiredLevel": 57, "equipLoc": "INVTYPE_CLOAK",
           "armorType": "CLOTH", "bind": "BOE", "unique": False,
           "sources": [{"type": "world", "auctionHouse": True}]}
    res = vw.assess_item(rec, CLOAK, {"name": "Umhang"}, {}, BOSSES)
    assert res["fixes"] == {}  # cloak armor type is not compared
    assert res["status"] == "FIELDS_ONLY"


def test_recipe_source_is_checked_against_recipe_tooltip():
    src = {"type": "craft", "profession": "BLACKSMITHING", "skill": 265,
           "recipe": {"itemId": 12698, "spellId": 16660},
           "reagents": [{"item": 12359, "count": 20}, {"item": 12360, "count": 4}, {"item": 7080, "count": 1}]}
    assert vw.check_recipe(12625, src, PLANS) == (True, "")
    ok, why = vw.check_recipe(12625, {**src, "skill": 250}, PLANS)
    assert not ok and "265" in why


def test_placeholder_german_name_blocks_verification():
    tip_de = {"name": "[Naglering]"}
    res = vw.assess_item(naglering_record(), NAGLERING, tip_de, {}, BOSSES)
    assert res["status"] == "FIELDS_ONLY" and res["missingGermanName"] is True
    assert "name.deDE" not in res["fixes"]


def test_classic_german_name_fills_placeholder_for_classic_items():
    classic = ({"name": "Naglering"}, {"name": "Naglring"})
    res = vw.assess_item(naglering_record(), NAGLERING, {"name": "[Naglering]"}, {}, BOSSES, classic)
    assert res["fixes"]["name.deDE"] == ["[Naglering]", "Naglring"]
    assert res["deDESource"] == "classic" and res["status"] == "CONFIRMED"
    # a different item under the same ID on Classic is not used
    other = ({"name": "Something Else"}, {"name": "Etwas"})
    res = vw.assess_item(naglering_record(), NAGLERING, {"name": "[Naglering]"}, {}, BOSSES, other)
    assert "name.deDE" not in res["fixes"]


def test_named_npc_in_drop_note_or_other_text_is_confirmed():
    rec = naglering_record(sources=[{"type": "drop", "instance": "BLACKROCK_DEPTHS", "boss": None,
                                     "note": {"enUS": "Golem Lord Argelmach"}}])
    res = vw.assess_item(rec, NAGLERING, {"name": "Naglering"}, {}, BOSSES)
    assert res["status"] == "CONFIRMED"
    assert res["sourceFixes"] == [[0, "dropChance", None, 22.08]]
    rec = naglering_record(sources=[{"type": "other", "text": {"enUS": "Drops from Golem Lord Argelmach."}}])
    assert vw.assess_item(rec, NAGLERING, {"name": "Naglering"}, {}, BOSSES)["status"] == "CONFIRMED"
    rec = naglering_record(sources=[{"type": "other", "text": {"enUS": "Unconfirmed."}}])
    assert vw.assess_item(rec, NAGLERING, {"name": "Naglering"}, {}, BOSSES)["status"] == "FIELDS_ONLY"


def test_bag_and_ammunition_tooltips_have_inventory_types():
    bag = {"name": "Fixture Bag", "quality": 2, "tooltip": "<br />10 Slot Bag<!--rf-->"}
    quiver = {**bag, "tooltip": "<br />16 Slot Ammo Pouch<!--rf-->"}
    ammo = {**bag, "tooltip": '<table width="100%"><tr><td>Ammo</td><th><!--scstart6:2-->'}
    assert vw.parse_item_tooltip(bag)["equipLoc"] == "INVTYPE_BAG"
    assert vw.parse_item_tooltip(quiver)["equipLoc"] == "INVTYPE_QUIVER"
    assert vw.parse_item_tooltip(ammo)["equipLoc"] == "INVTYPE_AMMO"


def test_confirm_only_preserves_fields_and_requires_exact_match():
    rec = naglering_record(name={"enUS": "Naglering", "deDE": "Naglring"})
    res = vw.assess_item(rec, NAGLERING, {"name": "Naglring"}, {}, BOSSES)
    assert not vw.apply_fixes(rec, res, confirm_only=True)
    assert rec["verified"] is False
    rec["sources"][0]["dropChance"] = 22.08
    res = vw.assess_item(rec, NAGLERING, {"name": "Naglring"}, {}, BOSSES)
    assert vw.apply_fixes(rec, res, confirm_only=True)
    assert rec["verified"] is True


def test_previously_verified_item_is_immutable():
    rec = naglering_record(verified=True)
    res = vw.assess_item(rec, NAGLERING, {"name": "Naglring"}, {}, BOSSES)
    assert not vw.apply_fixes(rec, res)
    assert rec["name"]["deDE"] == "[Naglering]"
    assert rec["sources"][0]["dropChance"] == 20.0
