"""Tests for tools/build_data.py – run with: python -m pytest tools/tests"""
from __future__ import annotations

import importlib.util
import json
import shutil
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("build_data", ROOT / "tools" / "build_data.py")
bd = importlib.util.module_from_spec(SPEC)
sys.modules["build_data"] = bd
SPEC.loader.exec_module(bd)


@pytest.fixture()
def sandbox(tmp_path, monkeypatch):
    """Copy data/ to a temp dir and point the generator at it."""
    data = tmp_path / "data"
    shutil.copytree(ROOT / "data", data)
    monkeypatch.setattr(bd, "DATA", data)
    monkeypatch.setattr(bd, "SCHEMA_DIR", data / "schema")
    monkeypatch.setattr(bd, "OUT_DIR", tmp_path / "out")
    return data


def run_checks(strict: bool = False) -> bd.Diagnostics:
    diag = bd.Diagnostics()
    lib = bd.load_library(diag)
    bd.index_records(lib, diag)
    bd.schema_validate(lib, diag, strict)
    bd.check_refs(lib, diag)
    return diag


def edit_json(path: Path, mutate) -> None:
    doc = json.loads(path.read_text(encoding="utf-8"))
    mutate(doc)
    path.write_text(json.dumps(doc, ensure_ascii=False, indent=2), encoding="utf-8")


def test_repository_data_is_valid_and_generated_lua_is_current():
    assert bd.main(["--check", "--quiet"]) == 0


def test_seed_data_has_no_errors(sandbox):
    diag = run_checks(strict=True)
    assert diag.errors == []


def test_lua_string_escaping():
    assert bd.lua_string('a"b\\c\n') == '"a\\"b\\\\c\\n"'
    assert bd.lua_string("Böser Hut") == '"Böser Hut"'


def test_lua_keys():
    assert bd.lua_key("enUS") == "enUS"
    assert bd.lua_key("end") == '["end"]'
    assert bd.lua_key(252561) == "[252561]"
    assert bd.lua_key("with space") == '["with space"]'


def test_to_lua_skips_none_and_schema():
    out = bd.to_lua({"$schema": "x", "a": None, "b": 1})
    assert "schema" not in out and "a =" not in out and "b = 1" in out


def test_unknown_item_reference_is_an_error(sandbox):
    build = sandbox / "builds" / "shaman" / "restoration.json"
    edit_json(build, lambda d: d["phases"]["PRERAID"]["slots"]["HEAD"].append({"item": 999999, "rank": "ALT"}))
    diag = run_checks()
    assert any("999999" in e and "not in item catalog" in e for e in diag.errors)


def test_wrong_slot_for_equiploc_is_an_error(sandbox):
    build = sandbox / "builds" / "shaman" / "restoration.json"
    edit_json(build, lambda d: d["phases"]["PRERAID"]["slots"].setdefault("NECK", []).append({"item": 252561, "rank": "BIS"}))
    diag = run_checks()
    assert any("not valid for slot NECK" in e for e in diag.errors)


def test_schema_rejects_unknown_rank(sandbox):
    build = sandbox / "builds" / "shaman" / "restoration.json"
    edit_json(build, lambda d: d["phases"]["PRERAID"]["slots"]["HEAD"][0].update(rank="BEST"))
    diag = run_checks()
    assert any("schema" in e and "BEST" in e for e in diag.errors)


def test_unknown_boss_in_drop_source_is_an_error(sandbox):
    items = sandbox / "items" / "items.json"
    edit_json(items, lambda d: d["items"][0]["sources"].append({"type": "drop", "instance": "STRATHOLME", "boss": "NOT_A_BOSS"}))
    diag = run_checks()
    assert any("unknown boss 'NOT_A_BOSS'" in e for e in diag.errors)


def test_build_not_listed_in_classes_is_an_error(sandbox):
    classes = sandbox / "meta" / "classes.json"
    edit_json(classes, lambda d: d["classes"][0]["builds"].remove("WARRIOR_ARMS"))
    diag = run_checks()
    assert any("not listed in data/meta/classes.json" in e for e in diag.errors)


def test_render_and_check_roundtrip(sandbox):
    diag = run_checks()
    assert not diag.errors
    lib = bd.load_library(bd.Diagnostics())
    bd.index_records(lib, bd.Diagnostics())
    rendered = bd.render(lib)
    assert "Data.xml" in rendered and "Builds/SHAMAN_RESTORATION.lua" in rendered
    bd.write_outputs(rendered)
    assert bd.check_outputs(rendered) == []


def test_example_research_bundle_matches_bundle_schema():
    from jsonschema import Draft202012Validator
    from referencing import Registry, Resource
    from referencing.jsonschema import DRAFT202012

    schema_dir = ROOT / "data" / "schema"
    resources = []
    schemas = {}
    for path in schema_dir.glob("*.schema.json"):
        schema = json.loads(path.read_text(encoding="utf-8"))
        schemas[path.name] = schema
        resources.append((path.name, Resource.from_contents(schema, default_specification=DRAFT202012)))
    registry = Registry().with_resources(resources)
    validator = Draft202012Validator(schemas["bundle.schema.json"], registry=registry)
    bundle = json.loads((ROOT / "docs" / "research" / "example_bundle.json").read_text(encoding="utf-8"))
    errors = [f"{list(e.absolute_path)}: {e.message}" for e in validator.iter_errors(bundle)]
    assert errors == []


def test_lua_omits_refs_without_changing_json_data():
    uri = "https://example.invalid/research"
    payload = {"refs": [uri], "children": [{"key": "FIXTURE", "refs": [uri]}]}
    rendered = bd.to_lua(payload)
    assert "refs" not in rendered and uri not in rendered
    assert "FIXTURE" in rendered
    assert payload["refs"] == payload["children"][0]["refs"] == [uri]


def _set(doc, key):
    return next(s for s in doc["sets"] if s["key"] == key)


def test_set_item_in_wrong_slot_is_an_error(sandbox):
    sets = sandbox / "world" / "sets.json"
    edit_json(sets, lambda d: _set(d, "T0_SHAMAN")["pieces"][0].update(items=[16666]))  # Vest of Elements as HEAD
    diag = run_checks()
    assert any("T0_SHAMAN" in e and "does not fit slot HEAD" in e for e in diag.errors)


def test_set_variant_count_must_match_items(sandbox):
    sets = sandbox / "world" / "sets.json"
    edit_json(sets, lambda d: _set(d, "T05_PALADIN")["pieces"][0]["items"].pop())
    diag = run_checks()
    assert any("T05_PALADIN" in e and "expected 3" in e for e in diag.errors)


def test_set_turn_in_unknown_quest_is_an_error(sandbox):
    sets = sandbox / "world" / "sets.json"
    edit_json(sets, lambda d: _set(d, "T05_MAGE")["turnIns"][0]["quests"].update(HORDE="NOT_A_QUEST"))
    diag = run_checks()
    assert any("T05_MAGE" in e and "unknown quest 'NOT_A_QUEST'" in e for e in diag.errors)


def test_duplicate_alt_quest_id_is_an_error(sandbox):
    quests = sandbox / "world" / "quests.json"

    def mutate(d):
        q = next(q for q in d["quests"] if q["key"] == "T05_EP_DRUID_A")
        q["altQuestIds"] = q.get("altQuestIds", []) + [84155]  # Horde druid quest
    edit_json(quests, mutate)
    diag = run_checks()
    assert any("quest ID 84155 also used" in e for e in diag.errors)


def test_sets_are_written_to_world_lua(sandbox):
    diag = run_checks()
    lib = bd.load_library(diag)
    bd.index_records(lib, diag)
    world = bd.render(lib)["World.lua"]
    assert "D.Sets = " in world and "D.SetChain = " in world and "T05_SHAMAN" in world
