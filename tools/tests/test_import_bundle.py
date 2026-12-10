"""Tests for tools/import_bundle.py – run with: python -m pytest tools/tests

Every test works on a temporary copy of data/ and a temporary output directory.
All IDs (900001+) and keys (FAKE_*) used here are fake on purpose.
"""
from __future__ import annotations

import copy
import json
import shutil
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import build_data as bd  # noqa: E402
import import_bundle as ib  # noqa: E402

FIXTURE = ROOT / "tests" / "fixtures" / "bundle_small.json"


@pytest.fixture()
def sandbox(tmp_path, monkeypatch):
    """Copy data/ to a temp dir and point generator + importer at it."""
    assert ib.bd is bd
    data = tmp_path / "data"
    shutil.copytree(ROOT / "data", data, ignore=shutil.ignore_patterns("inbox"))
    monkeypatch.setattr(bd, "DATA", data)
    monkeypatch.setattr(bd, "SCHEMA_DIR", data / "schema")
    monkeypatch.setattr(bd, "OUT_DIR", tmp_path / "out")
    return data


def snapshot(root: Path) -> dict[str, bytes]:
    if not root.exists():
        return {}
    return {str(p.relative_to(root)): p.read_bytes() for p in sorted(root.rglob("*")) if p.is_file()}


def read(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def edit_json(path: Path, mutate) -> None:
    doc = read(path)
    mutate(doc)
    path.write_text(ib.dump_json(doc), encoding="utf-8")


def write_bundle(tmp_path: Path, bundle, name: str = "bundle.json") -> Path:
    path = tmp_path / name
    path.write_text(bundle if isinstance(bundle, str) else json.dumps(bundle, ensure_ascii=False), encoding="utf-8")
    return path


def bundle_of(**parts) -> dict:
    doc = {"bundleVersion": 1, "scope": {"kind": "BUILDS", "class": "SHAMAN"}}
    doc.update(parts)
    return doc


def find_item(data: Path, iid: int) -> tuple[str, dict] | tuple[None, None]:
    for f in sorted((data / "items").glob("*.json")):
        for item in read(f)["items"]:
            if item["id"] == iid:
                return f.name, item
    return None, None


def keyed(data: Path, rel: str, list_key: str, key: str) -> dict | None:
    return next((r for r in read(data / rel)[list_key] if r["key"] == key), None)


def add_fake_item(data: Path, **fields) -> None:
    item = {"id": 900020, "name": {"enUS": "Fake Cloak"}, "equipLoc": "INVTYPE_CLOAK", "itemLevel": 50,
            "sources": [{"type": "other", "text": {"enUS": "Fake source A"}}], "verified": True}
    item.update(fields)
    edit_json(data / "items" / "items.json", lambda d: d["items"].append(item))


def validate(data: Path) -> bd.Diagnostics:
    return ib.validate_dir(data)[1]


# --------------------------------------------------------------------------- #
# Parsing
# --------------------------------------------------------------------------- #
def test_parse_accepts_plain_and_fenced_json():
    assert ib.parse_bundle_text('{"a": 1}') == {"a": 1}
    assert ib.parse_bundle_text('```json\n{"a": 1}\n```') == {"a": 1}
    assert ib.parse_bundle_text('﻿  ```\n{"a": 2}\n```\n') == {"a": 2}


@pytest.mark.parametrize("text", [
    'Here is your bundle:\n```json\n{"a": 1}\n```',
    '```json\n{"a": 1}\n```\n```json\n{"b": 2}\n```',
    '{"a": 1} // comment',
    '[1, 2]',
    'not json at all',
])
def test_parse_rejects_garbage(text):
    with pytest.raises(ib.BundleError):
        ib.parse_bundle_text(text)


def test_garbage_file_exits_1_and_changes_nothing(sandbox, tmp_path, capsys):
    before = snapshot(sandbox)
    assert ib.main([str(write_bundle(tmp_path, "Sure! ```json {} ```"))]) == 1
    assert "ERROR" in capsys.readouterr().out
    assert snapshot(sandbox) == before


def test_missing_file_is_usage_error(sandbox, tmp_path):
    assert ib.main([str(tmp_path / "nope.json")]) == 2


def test_schema_error_is_reported_readably(sandbox, tmp_path, capsys):
    bad = {"bundleVersion": 2, "scope": {"kind": "BUILDS"}, "items": [{"id": "x", "name": {"enUS": "Fake"}}]}
    before = snapshot(sandbox)
    assert ib.main([str(write_bundle(tmp_path, bad))]) == 1
    out = capsys.readouterr().out
    assert "bundle at bundleVersion" in out and "bundle at items/0/id" in out
    assert snapshot(sandbox) == before


# --------------------------------------------------------------------------- #
# Fixture: dry run + full import
# --------------------------------------------------------------------------- #
def test_fixture_is_a_valid_bundle():
    assert ib.validate_bundle(ib.parse_bundle_text(FIXTURE.read_text(encoding="utf-8"))) == []


def test_dry_run_writes_nothing(sandbox, tmp_path, capsys):
    before = snapshot(sandbox)
    assert ib.main([str(FIXTURE), "--dry-run"]) == 0
    out = capsys.readouterr().out
    assert "# Import report: bundle_small.json" in out and "DRY RUN" in out
    assert "item 900001 (Fake Helm of Testing) -> data/items/shaman.json" in out
    assert snapshot(sandbox) == before
    assert not (tmp_path / "out").exists()


def test_fixture_import_applies_regenerates_and_reports(sandbox, tmp_path, capsys):
    report = tmp_path / "report.md"
    assert ib.main([str(FIXTURE), "--report", str(report)]) == 0
    # new items go to the scope class file, kept sorted
    fname, item = find_item(sandbox, 900001)
    assert fname == "shaman.json" and item["equipLoc"] == "INVTYPE_HEAD"
    ids = [i["id"] for i in read(sandbox / "items" / "shaman.json")["items"]]
    assert ids == sorted(ids)
    # keyed records, new build file + class listing
    assert keyed(sandbox, "world/instances.json", "instances", "FAKE_INSTANCE")["bosses"][0]["key"] == "FAKE_BOSS"
    build = read(sandbox / "builds" / "shaman" / "fake_totemic.json")
    assert build["$schema"] == "../../schema/build.schema.json" and build["key"] == "SHAMAN_FAKE_TOTEMIC"
    shaman = next(c for c in read(sandbox / "meta" / "classes.json")["classes"] if c["key"] == "SHAMAN")
    assert "SHAMAN_FAKE_TOTEMIC" in shaman["builds"]
    # output formatting matches the library (2-space, UTF-8, trailing newline)
    text = (sandbox / "items" / "shaman.json").read_text(encoding="utf-8")
    assert text == ib.dump_json(json.loads(text))
    # generator ran on the result
    assert (tmp_path / "out" / "Builds" / "SHAMAN_FAKE_TOTEMIC.lua").exists()
    assert "900001" in (tmp_path / "out" / "Items.lua").read_text(encoding="utf-8")
    assert validate(sandbox).errors == []
    # report
    md = report.read_text(encoding="utf-8")
    assert "## Added (10)" in md
    assert "Fake Gloves of Testing" in md and "Fixture: no item ID on purpose." in md  # unresolved
    assert "chose 'Fake Helm of Testing'" in md  # bundle conflicts
    assert "## Bundle items still verified: false (3)" in md and "900002 Fake Totem of Testing" in md
    assert "Report:" in capsys.readouterr().out


def test_default_report_path_and_reimport_is_idempotent(sandbox, capsys):
    assert ib.main([str(FIXTURE)]) == 0
    assert (sandbox / "inbox" / "bundle_small.report.md").exists()
    after_first = snapshot(sandbox / "items")
    capsys.readouterr()
    assert ib.main([str(FIXTURE)]) == 0
    assert "0 data file(s) changed" in capsys.readouterr().out
    assert snapshot(sandbox / "items") == after_first


# --------------------------------------------------------------------------- #
# Items
# --------------------------------------------------------------------------- #
def test_new_item_without_scope_class_goes_to_items_json(sandbox, tmp_path):
    item = {"id": 900010, "name": {"enUS": "Fake Trinket"}, "equipLoc": "INVTYPE_TRINKET",
            "sources": [{"type": "other", "text": {"enUS": "Fake"}}], "verified": False}
    bundle = {"bundleVersion": 1, "scope": {"kind": "WORLD"}, "items": [item]}
    assert ib.main([str(write_bundle(tmp_path, bundle))]) == 0
    fname, got = find_item(sandbox, 900010)
    assert fname == "items.json" and got == item


def test_item_merge_locales_sources_and_verified(sandbox, tmp_path):
    add_fake_item(sandbox)
    incoming = {"id": 900020, "name": {"enUS": "Fake Cloak", "deDE": "Falscher Umhang"},
                "sources": [{"type": "other", "text": {"enUS": "Fake source A"}},
                            {"type": "other", "text": {"enUS": "Fake source B"}}],
                "verified": False, "refs": ["https://example.invalid/fake"]}
    assert ib.main([str(write_bundle(tmp_path, bundle_of(items=[incoming])))]) == 0
    fname, item = find_item(sandbox, 900020)
    assert fname == "items.json"  # stays in the file that already holds it
    assert item["name"] == {"enUS": "Fake Cloak", "deDE": "Falscher Umhang"}
    assert [s["text"]["enUS"] for s in item["sources"]] == ["Fake source A", "Fake source B"]
    assert item["verified"] is True
    assert item["refs"] == ["https://example.invalid/fake"]
    assert sum(1 for f in (sandbox / "items").glob("*.json") for i in read(f)["items"] if i["id"] == 900020) == 1


@pytest.mark.parametrize("prefer, expected", [(False, 50), (True, 55)])
def test_item_scalar_conflict(sandbox, tmp_path, prefer, expected):
    add_fake_item(sandbox)
    incoming = {"id": 900020, "name": {"enUS": "Fake Cloak"}, "itemLevel": 55}
    report = tmp_path / "r.md"
    args = [str(write_bundle(tmp_path, bundle_of(items=[incoming]))), "--report", str(report)]
    assert ib.main(args + (["--prefer-bundle"] if prefer else [])) == 0
    assert find_item(sandbox, 900020)[1]["itemLevel"] == expected
    md = report.read_text(encoding="utf-8")
    assert "## Conflicts (merge) (1)" in md
    assert "item 900020 (Fake Cloak).itemLevel: existing 50 vs bundle 55" in md
    assert ("kept bundle" if prefer else "kept existing") in md


# --------------------------------------------------------------------------- #
# Keyed world records + instances
# --------------------------------------------------------------------------- #
def test_keyed_records_fill_null_ids_and_report_conflicts(sandbox, tmp_path):
    edit_json(sandbox / "world" / "npcs.json", lambda d: d["npcs"].append(
        {"key": "FAKE_NPC", "npcId": None, "name": {"enUS": "Fake Npc"}}))
    edit_json(sandbox / "world" / "quests.json", lambda d: d["quests"].append(
        {"key": "FAKE_Q", "questId": 900301, "name": {"enUS": "Fake Q"}}))
    bundle = bundle_of(
        npcs=[{"key": "FAKE_NPC", "npcId": 900302, "name": {"enUS": "Fake Npc", "deDE": "Falscher Npc"}}],
        quests=[{"key": "FAKE_Q", "questId": 900303, "name": {"enUS": "Fake Q"}}],
    )
    report = tmp_path / "r.md"
    path = write_bundle(tmp_path, bundle)
    assert ib.main([str(path), "--report", str(report)]) == 0
    npc = keyed(sandbox, "world/npcs.json", "npcs", "FAKE_NPC")
    assert npc["npcId"] == 900302 and npc["name"]["deDE"] == "Falscher Npc"
    assert keyed(sandbox, "world/quests.json", "quests", "FAKE_Q")["questId"] == 900301
    assert "quest FAKE_Q.questId: existing 900301 vs bundle 900303 -> kept existing" in report.read_text(encoding="utf-8")
    assert ib.main([str(path), "--prefer-bundle", "--report", str(report)]) == 0
    assert keyed(sandbox, "world/quests.json", "quests", "FAKE_Q")["questId"] == 900303


def test_instance_bosses_and_wings_merged_by_key(sandbox, tmp_path):
    edit_json(sandbox / "world" / "instances.json", lambda d: d["instances"].append({
        "key": "FAKE_INSTANCE", "instanceId": None, "type": "DUNGEON", "size": 5, "name": {"enUS": "Fake Instance"},
        "bosses": [{"key": "FAKE_A", "name": {"enUS": "Fake A"}, "order": 10, "encounterId": None},
                   {"key": "FAKE_C", "name": {"enUS": "Fake C"}, "order": 30}]}))
    bundle = bundle_of(instances=[{
        "key": "FAKE_INSTANCE", "instanceId": 900401, "type": "DUNGEON", "size": 5, "name": {"enUS": "Fake Instance"},
        "wings": [{"key": "FAKE_WING", "name": {"enUS": "Fake Wing"}}],
        "bosses": [{"key": "FAKE_A", "name": {"enUS": "Fake A"}, "order": 10, "encounterId": 900402},
                   {"key": "FAKE_B", "name": {"enUS": "Fake B"}, "order": 20, "wing": "FAKE_WING"}]}])
    assert ib.main([str(write_bundle(tmp_path, bundle))]) == 0
    inst = keyed(sandbox, "world/instances.json", "instances", "FAKE_INSTANCE")
    assert inst["instanceId"] == 900401
    assert [b["key"] for b in inst["bosses"]] == ["FAKE_A", "FAKE_C", "FAKE_B"]
    assert inst["bosses"][0]["encounterId"] == 900402
    assert inst["wings"] == [{"key": "FAKE_WING", "name": {"enUS": "Fake Wing"}}]


# --------------------------------------------------------------------------- #
# Builds
# --------------------------------------------------------------------------- #
RESTO = Path("builds") / "shaman" / "restoration.json"


def resto_bundle(status: str, slots: dict, **phase_extra) -> dict:
    phase = {"slots": slots}
    phase.update(phase_extra)
    hat = {"id": 900030, "name": {"enUS": "Fake Hat Renamed", "deDE": "falscher HUT"}, "equipLoc": "INVTYPE_HEAD",
           "sources": [{"type": "other", "text": {"enUS": "Fake"}}], "verified": False}
    build = {"key": "SHAMAN_RESTORATION", "class": "SHAMAN", "name": {"enUS": "Restoration"}, "role": "HEALER",
             "status": status, "statPriority": ["MP5"], "phases": {"PRERAID": phase}}
    return bundle_of(builds=[build], items=[hat])


def test_build_phase_slots_replaced_pending_resolved_status_never_stub(sandbox, tmp_path):
    pending = [
        {"slot": "HEAD", "rank": "ALT", "name": {"enUS": "Fake Hat", "deDE": "Falscher Hut"}},
        {"slot": "HEAD", "rank": "BIS", "name": {"enUS": "Fake Hat"}},  # different rank: stays
        {"slot": "HANDS", "rank": "BIS", "name": {"enUS": "Other Fake"}},
    ]
    edit_json(sandbox / RESTO, lambda d: d["phases"]["PRERAID"].__setitem__("pending", pending))
    before = read(sandbox / RESTO)
    slots = {"HEAD": [{"item": 252561, "rank": "BIS"}, {"item": 900030, "rank": "ALT"}]}
    assert ib.main([str(write_bundle(tmp_path, resto_bundle("STUB", slots)))]) == 0
    after = read(sandbox / RESTO)
    assert after["phases"]["PRERAID"]["slots"] == slots
    assert [(p["slot"], p["rank"]) for p in after["phases"]["PRERAID"]["pending"]] == [("HEAD", "BIS"), ("HANDS", "BIS")]
    assert after["phases"]["RAID_P1"] == before["phases"]["RAID_P1"]
    assert after["status"] == "DRAFT"  # never back to STUB
    assert after["statPriority"] == ["MP5"]
    assert after["meta"] == before["meta"] and after["talentTab"] == before["talentTab"]


def test_build_status_taken_from_bundle_and_new_pending_added(sandbox, tmp_path):
    slots = {"HEAD": [{"item": 252561, "rank": "BIS"}]}
    new_pending = [{"slot": "NECK", "rank": "BIS", "name": {"enUS": "Fake Amulet"}}]
    assert ib.main([str(write_bundle(tmp_path, resto_bundle("REVIEWED", slots, pending=new_pending)))]) == 0
    after = read(sandbox / RESTO)
    assert after["status"] == "REVIEWED"
    assert after["phases"]["PRERAID"]["pending"] == new_pending


def test_merge_phase_unit_resolution_is_case_insensitive(sandbox):
    merger = ib.Merger(sandbox, resto_bundle("DRAFT", {}), prefer=False)
    old = {"slots": {}, "pending": [{"slot": "HEAD", "rank": "ALT", "name": {"enUS": "x", "deDE": "FALSCHER hut"}}]}
    new = {"slots": {"HEAD": [{"item": 900030, "rank": "ALT"}]}}
    assert "pending" not in merger.merge_phase(old, new)


# --------------------------------------------------------------------------- #
# Rollback
# --------------------------------------------------------------------------- #
def test_validation_failure_aborts_without_changes(sandbox, tmp_path, capsys):
    build = {"key": "SHAMAN_FAKE_BROKEN", "class": "SHAMAN", "name": {"enUS": "Fake Broken"}, "role": "HEALER",
             "status": "DRAFT", "phases": {"PRERAID": {"slots": {"HEAD": [{"item": 999998, "rank": "BIS"}]}}}}
    item = {"id": 900040, "name": {"enUS": "Fake Ok Item"}, "sources": [{"type": "other", "text": {"enUS": "Fake"}}]}
    before = snapshot(sandbox)
    report = tmp_path / "r.md"
    assert ib.main([str(write_bundle(tmp_path, bundle_of(builds=[build], items=[item]))), "--report", str(report)]) == 1
    out = capsys.readouterr().out
    assert "999998" in out and "not in item catalog" in out and "nothing changed" in out
    assert snapshot(sandbox) == before
    assert not (tmp_path / "out").exists() and not report.exists()


def test_generic_merge_never_mutates_inputs():
    old = {"a": {"enUS": "x"}, "l": [1], "verified": True}
    new = {"a": {"deDE": "y"}, "l": [2], "verified": False}
    old_c, new_c = copy.deepcopy(old), copy.deepcopy(new)
    out = ib.merge_value(old, new, "t", ib.MergeLog(), prefer=False)
    assert out == {"a": {"enUS": "x", "deDE": "y"}, "l": [1, 2], "verified": True}
    assert old == old_c and new == new_c


def test_failure_while_writing_generated_lua_restores_both_trees(sandbox, tmp_path, monkeypatch, capsys):
    assert ib.main([str(FIXTURE), "--report", str(tmp_path / "first.md")]) == 0
    out = tmp_path / "out"
    data_before, out_before = snapshot(sandbox), snapshot(out)
    assert out_before

    def failing_write(rendered):
        # behave like write_outputs part-way: drop one existing file, rewrite another, add a new one, fail
        files = sorted(p for p in out.rglob("*.lua"))
        files[0].unlink()
        files[1].write_text("-- half written", encoding="utf-8")
        (out / "Extra").mkdir()
        (out / "Extra" / "New.lua").write_text("-- new", encoding="utf-8")
        raise OSError("disk full (injected)")

    monkeypatch.setattr(bd, "write_outputs", failing_write)
    item = {"id": 900041, "name": {"enUS": "Fake Second Item"}, "sources": [{"type": "other", "text": {"enUS": "Fake"}}]}
    assert ib.main([str(write_bundle(tmp_path, bundle_of(items=[item]))), "--report", str(tmp_path / "r.md")]) == 1
    assert "disk full (injected)" in capsys.readouterr().out
    assert snapshot(sandbox) == data_before
    assert snapshot(out) == out_before
    assert not (out / "Extra").exists()


def test_items_file_routes_only_new_items(sandbox, tmp_path):
    second = {"id": 900099, "name": {"enUS": "New fixture item"}, "verified": False}
    bundle = tmp_path / "world.json"
    existing = sandbox / "items" / "shaman.json"
    before = json.loads(existing.read_text())
    item = before["items"][0]
    bundle.write_text(json.dumps({"bundleVersion": 1, "scope": {"kind": "WORLD"}, "items": [item, second]}))
    dest = sandbox / "items" / "loot_fixture.json"

    assert ib.main([str(bundle), "--dry-run", "--items-file", dest.name]) == 0
    assert not dest.exists()
    assert ib.main([str(bundle), "--items-file", dest.name]) == 0
    assert json.loads(dest.read_text())["items"] == [second]
    assert json.loads(existing.read_text()) == before
    assert ib.main([str(bundle), "--items-file", "../loot_fixture.json"]) == 2
