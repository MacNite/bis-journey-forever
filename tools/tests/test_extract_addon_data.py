import shutil
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import extract_addon_data as extract


def test_select_table_respects_lua_lexical_boundaries():
    source = """--[[ { data outside the constructor } ]]
local payload = {
  [ [=[}]=] ] = {"{", [=[ } ]=]}, -- } ignored
}
error('UI code outside the data')
"""
    data = extract.select_table(source, "local payload =")
    assert data.startswith("\nreturn {")
    assert data.endswith("}")
    assert "error" not in data
    assert extract.instrument(data).count("__mark(") == 2


@pytest.mark.skipif(shutil.which("lua5.1") is None, reason="Lua 5.1 executable unavailable")
def test_evaluate_computed_keys_and_preserve_provenance(tmp_path):
    addon = tmp_path / "source" / "Fixture" / "Example"
    addon.mkdir(parents=True)
    (addon / "Fixture.lua").write_text(
        'local _, ns = ...\nlocal key = 900001\nns.rows = {\n'
        '  [key] = { "Test {boss}", 900002 },\n}\n',
        encoding="utf-8",
    )
    result = extract.evaluate(addon, [("Fixture.lua", extract.identity, "-")])
    row = result["namespace"]["rows"]["900001"]
    assert row == {"1": "Test {boss}", "2": 900002, "@": "Fixture/Example/Fixture.lua:4"}


def test_verified_agreement_measures_boss_and_trash_separately():
    cases = [{"id": 900001, "sources": [{"type": "drop", "instance": "TEST", "boss": "BOSS"}]},
             {"id": 900002, "sources": [{"type": "drop", "instance": "TEST", "boss": None}]}]
    facts = {"atlas": {(900001, "TEST", "BOSS"), (900002, "TEST", "BOSS")}}
    assert extract.agreement(facts, cases)["atlas"] == {
        "verifiedItemsSeen": 2, "exactDropEdges": 1, "comparedDropEdges": 2,
        "verifiedDropEdges": 2, "offCatalogDropEdges": 1,
    }


def test_merger_keeps_existing_keys_and_preserves_ambiguous_runtime_ids():
    old = {"key": "TEST", "instanceId": 900001, "name": {"enUS": "Test Dungeon"}, "size": 5,
           "bosses": [{"key": "STABLE", "name": {"enUS": "Test Boss"}, "order": 30, "npcId": 900002}]}
    row = {"name": {"enUS": "Test Dungeon"}, "instanceId": 900001, "raid": False, "trash": [],
           "bosses": [extract.boss_entry("Test Boss", {"@": "fixture:1"}, [], npc=[900010],
                                         encounters=[900003, 900004])], "refs": ["fixture:1"]}
    result = extract.merge_extraction(
        {name: {"instances": [row] if name == "journal" else [], "skipped": []}
         for name in extract.SOURCE_ORDER}, [old], [],
    )
    boss, = result["instances"]["TEST"]["instance"]["bosses"]
    assert boss["key"] == "STABLE"
    assert boss["npcId"] == 900002
    assert boss["encounterId"] is None
    assert boss["order"] == 30
    assert result["conflicts"][0]["selected"] == 900002


def test_journal_container_with_trash_flag_keeps_its_named_loot():
    instance = {"level": "10-20", "@": "fixture:1", "bosses": {"1": {
        "name": "Fixture Chest", "@": "fixture:2", "trash": True, "lootChest": True,
        "loot": {"1": {"1": 900003, "2": "Test plans", "@": "fixture:3"}},
    }}}
    raw = {"namespace": {
        "ContentLocales": {"deDE": {"dungeons": {}, "bosses": {}}},
        "RunLogWingGroups": {}, "RUNLOG_ENCOUNTERS": {},
        "ORDER": {"1": "Fixture Dungeon"}, "DB": {"Fixture Dungeon": instance},
    }, "maps": {"900001": "Fixture Dungeon", "@": "fixture:4"},
        "deExtra": {"dungeons": {}}, "shared": {}, "floors": {}}
    entry, = extract.normalize_journal(raw)["instances"]
    chest, = entry["bosses"]
    assert chest["kind"] == "CHEST"
    assert chest["items"][0]["id"] == 900003
    assert not entry["trash"]


def test_compare_prefers_the_majority_over_the_source_ranking():
    issues = []
    outvoted = [("master", "Fixture Lord"), ("journal", "Fixture Overlord"), ("atlas", "Fixture Overlord")]
    assert extract.compare(issues, "X/Y", "boss name", None, outvoted) == "Fixture Overlord"
    # Two rows from one addon do not outvote two other addons.
    split = [("master", "Fixture A"), ("master", "Fixture B"), ("journal", "Fixture B"), ("atlas", "Fixture A")]
    assert extract.compare(issues, "X/Y", "boss name", None, split) == "Fixture A"
    # A tie keeps the ranking order, and an existing value always wins.
    assert extract.compare(issues, "X/Y", "kind", None, [("master", "EVENT"), ("journal", "RARE")]) == "EVENT"
    assert extract.compare(issues, "X/Y", "kind", "BOSS", outvoted) == "BOSS"


def test_merger_takes_a_german_name_only_from_the_selected_label():
    def row(boss):
        return {"name": {"enUS": "Fixture Dungeon"}, "instanceId": 900001, "raid": False, "trash": [],
                "bosses": [boss], "refs": ["fixture:1"]}

    sources = {
        "journal": row(extract.boss_entry("Fixture Trio", {"@": "fixture:2"}, [], npc=[900005])),
        "master": row(extract.boss_entry("Fixture Trio", {"@": "fixture:3"}, [], npc=[900005])),
        "atlas": row(extract.boss_entry("Fixture Member", {"@": "fixture:4"}, [], npc=[900005],
                                        de="Fixture Mitglied")),
    }
    result = extract.merge_extraction(
        {name: {"instances": [sources[name]], "skipped": []} for name in extract.SOURCE_ORDER}, [], [],
    )
    boss, = result["instances"]["FIXTURE_DUNGEON"]["instance"]["bosses"]
    assert boss["name"] == {"enUS": "Fixture Trio"}
