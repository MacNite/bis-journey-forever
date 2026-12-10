"""Tests for tools/quest_research_targets.py and the bundle shape Prompt D asks ChatGPT for.

All keys (FAKE_*) and IDs (900001+ / 990001+) are fake on purpose.
"""
from __future__ import annotations

import json
import shutil
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import build_data as bd  # noqa: E402
import import_bundle as ib  # noqa: E402
import quest_research_targets as qt  # noqa: E402


def L(en: str, de: str | None = None) -> dict:
    return {"enUS": en, "deDE": de} if de else {"enUS": en}


def write(path: Path, doc: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(doc, ensure_ascii=False), encoding="utf-8")


@pytest.fixture()
def lib(tmp_path) -> bd.Library:
    data = tmp_path / "data"
    write(data / "world" / "quests.json", {"quests": [
        {"key": "FAKE_ROUTE_Q", "questId": None, "name": L("Fake Access (name TODO)")},
        {"key": "FAKE_REWARD_Q", "questId": 990401, "name": L("Fake Reward", "Falsche Belohnung"),
         "giver": "FAKE_GIVER", "zone": L("Fake Zone")},
        {"key": "FAKE_DONE_Q", "questId": 990402, "name": L("Fake Done", "Fertig"), "giver": "FAKE_PLACED"},
        {"key": "FAKE_RECIPE_Q", "questId": 990403, "name": L("Fake Recipe Quest", "Rezeptquest")},
        {"key": "FAKE_REQ_Q", "questId": 990404, "name": L("Fake Requirement", "Voraussetzung")},
        {"key": "FAKE_HIDDEN_Q", "questId": 990405, "name": L("Overridden", "Überschrieben")},
        {"key": "FAKE_UNUSED_Q", "questId": 990406, "name": L("Unused", "Unbenutzt")},
    ]})
    write(data / "world" / "npcs.json", {"npcs": [
        {"key": "FAKE_GIVER", "npcId": 990601, "name": L("Fake Giver"),
         "location": {"uiMapId": None, "x": None, "y": None, "zone": L("Fake Zone")}},
        {"key": "FAKE_PLACED", "npcId": 990602, "name": L("Fake Placed"),
         "location": {"uiMapId": None, "x": 0.25, "y": 0.5, "zone": L("Fake Zone")}},
    ]})
    write(data / "items" / "items.json", {"items": [
        {"id": 900001, "name": L("Fake Helm"), "sources": [{"type": "quest", "quest": "FAKE_REWARD_Q"}]},
        {"id": 900002, "name": L("Fake Ring"), "sources": [{"type": "quest", "quest": "FAKE_DONE_Q"}]},
        {"id": 900003, "name": L("Fake Gloves"), "sources": [{"type": "craft", "profession": "TAILORING",
            "recipe": {"sources": [{"type": "quest", "quest": "FAKE_RECIPE_Q"}]}}]},
        {"id": 900004, "name": L("Fake Boots"), "sources": [{"type": "vendor", "npc": "FAKE_GIVER",
            "requires": {"quest": "FAKE_REQ_Q"}}]},
        {"id": 900005, "name": L("Fake Old Helm"), "sources": [{"type": "quest", "quest": "FAKE_HIDDEN_Q"}]},
    ]})
    write(data / "routes" / "shared.json", {"routes": [
        {"key": "FAKE_CHAIN", "name": L("Fake chain"), "steps": [{"key": "S1", "type": "QUEST", "quest": "FAKE_ROUTE_Q"}]},
    ]})
    write(data / "builds" / "fake" / "base.json", {"key": "FAKE_BASE", "class": "FAKE", "phases": {"PRERAID": {"slots": {
        "HEAD": [{"item": 900005, "rank": "BIS"}],
        "FINGER": [{"item": 900002, "rank": "BIS"}],
    }}}, "route": [{"key": "CH", "type": "ROUTE", "route": "FAKE_CHAIN"}]})
    write(data / "builds" / "fake" / "child.json", {"key": "FAKE_CHILD", "class": "FAKE", "extends": "FAKE_BASE",
        "phases": {"PRERAID": {"slots": {
            "HEAD": [{"item": 900001, "rank": "BIS"}],
            "HANDS": [{"item": 900003, "rank": "BIS"}],
            "FEET": [{"item": 900004, "rank": "EASY"}],
        }}}})
    return qt.load(data)


def test_collects_route_reward_recipe_and_required_quests(lib):
    targets = qt.collect_targets(lib)
    assert set(targets) == {"FAKE_ROUTE_Q", "FAKE_REWARD_Q", "FAKE_DONE_Q", "FAKE_RECIPE_Q", "FAKE_REQ_Q", "FAKE_HIDDEN_Q"}
    route = targets["FAKE_ROUTE_Q"]
    assert route.route_builds == {"FAKE_BASE", "FAKE_CHILD"}  # route inherited through extends
    assert targets["FAKE_REWARD_Q"].reward_items == {900001}
    assert targets["FAKE_RECIPE_Q"].list_builds == {"FAKE_CHILD"}
    assert targets["FAKE_REQ_Q"].needed_by_items == {900004}
    # the child's HEAD list replaces the parent's: the old helm's quest is only used by the base build
    assert targets["FAKE_HIDDEN_Q"].builds == {"FAKE_BASE"}
    assert targets["FAKE_DONE_Q"].builds == {"FAKE_BASE", "FAKE_CHILD"}  # inherited FINGER slot


def test_missing_fields(lib):
    assert qt.missing_fields(lib, "FAKE_ROUTE_Q") == ["questId", "real quest name", "German name", "giver / start"]
    assert qt.missing_fields(lib, "FAKE_REWARD_Q") == ["giver coordinates"]
    assert qt.missing_fields(lib, "FAKE_DONE_Q") == []
    assert qt.missing_fields(lib, "NO_SUCH_QUEST") == ["quest record"]


def test_render_batches_route_quests_first_and_lists_npc_keys(lib):
    text = qt.render(lib, qt.collect_targets(lib), batch=2, today="2026-01-01")
    assert "6 quests are used by the builds; 5 listed here (with gaps), in 3 batch(es)" in text
    assert text.count("## Batch ") == 3
    assert text.index("- FAKE_ROUTE_Q") < text.index("- FAKE_REWARD_Q")
    assert "- FAKE_DONE_Q" not in text
    assert 'FAKE_PLACED = "Fake Placed" (npcId 990602)' in text
    assert 'giver: FAKE_GIVER ("Fake Giver", npcId 990601, Fake Zone, no coordinates)' in text
    assert "route step of FAKE_BASE, FAKE_CHILD" in text
    assert "required for: 900004 Fake Boots" in text
    full = qt.render(lib, qt.collect_targets(lib), include_all=True, batch=10, today="2026-01-01")
    assert "- FAKE_DONE_Q" in full and "missing: nothing – confirm only" in full
    assert "Fake Zone, 25.0, 50.0" in full


def test_main_writes_file(lib, tmp_path):
    out = tmp_path / "targets.md"
    data = tmp_path / "data"
    assert qt.main(["--data", str(data), "--out", str(out), "--batch", "3"]) == 0
    assert out.read_text(encoding="utf-8").startswith("# Quest research targets (generated)")
    with pytest.raises(SystemExit):
        qt.main(["--data", str(data), "--batch", "0"])


def test_real_library_has_targets():
    lib = qt.load()
    targets = qt.collect_targets(lib)
    assert targets, "the builds use quests"
    for key in targets:
        assert key in lib.quests, f"{key} is referenced but has no quest record"


# --------------------------------------------------------------------------- #
# The answer format of Prompt D imports cleanly
# --------------------------------------------------------------------------- #
@pytest.fixture()
def sandbox(tmp_path, monkeypatch):
    data = tmp_path / "data"
    shutil.copytree(ROOT / "data", data, ignore=shutil.ignore_patterns("inbox"))
    monkeypatch.setattr(bd, "DATA", data)
    monkeypatch.setattr(bd, "SCHEMA_DIR", data / "schema")
    monkeypatch.setattr(bd, "OUT_DIR", tmp_path / "out")
    return data


def test_prompt_d_bundle_shape_imports(sandbox, tmp_path):
    def edit(rel, fn):
        doc = json.loads((sandbox / rel).read_text(encoding="utf-8"))
        fn(doc)
        (sandbox / rel).write_text(ib.dump_json(doc), encoding="utf-8")

    edit("world/npcs.json", lambda d: d["npcs"].append(
        {"key": "FAKE_KNOWN_GIVER", "npcId": None, "name": L("Fake Known Giver"),
         "location": {"uiMapId": None, "x": None, "y": None, "zone": L("Fake Zone")}}))
    edit("world/quests.json", lambda d: d["quests"].append(
        {"key": "FAKE_QUEST_END", "questId": None, "name": L("Fake quest (name TODO)"), "giver": "FAKE_KNOWN_GIVER"}))
    bundle = {
        "bundleVersion": 1, "scope": {"kind": "WORLD"}, "generatedAt": "2026-12-10", "generator": "test",
        "quests": [
            {"key": "FAKE_QUEST_END", "questId": 990451, "name": L("Fake Quest End", "Falsches Questende"),
             "zone": L("Fake Zone"), "giver": "FAKE_KNOWN_GIVER", "minLevel": 58, "level": 60, "groupSize": 1,
             "side": "BOTH", "prereqs": ["FAKE_QUEST_START"], "verified": True, "refs": ["https://example.invalid/q"]},
            {"key": "FAKE_QUEST_START", "questId": 990450, "name": L("Fake Quest Start", "Falscher Queststart"),
             "giver": "FAKE_NEW_GIVER", "note": L("Starts the chain."), "verified": False},
        ],
        "npcs": [
            {"key": "FAKE_KNOWN_GIVER", "npcId": 990651, "kind": "QUEST_GIVER", "name": L("Fake Known Giver"),
             "location": {"uiMapId": None, "x": 0.432, "y": 0.841, "zone": L("Fake Zone", "Falsche Zone")}},
            {"key": "FAKE_NEW_GIVER", "npcId": 990652, "kind": "QUEST_GIVER", "name": L("Fake New Giver", "Neuer Geber"),
             "location": {"uiMapId": None, "x": 0.1, "y": 0.2, "zone": L("Fake Zone")}, "side": "BOTH",
             "note": L("inside Fake Keep"), "verified": True, "refs": ["https://example.invalid/n"]},
        ],
        "unresolved": [{"kind": "QUEST", "name": L("Fake item start"), "context": "FAKE_QUEST_END",
                        "reason": "starts from item/object", "candidateUrls": []}],
        "conflicts": [{"context": "FAKE_QUEST_END", "options": ["a", "b"], "chosen": "a", "reason": "test"}],
        "sourceNotes": [{"name": "Wowhead", "url": "https://example.invalid", "accessed": "2026-12-10", "note": "test"}],
    }
    assert ib.validate_bundle(bundle) == []
    path = tmp_path / "quests-1.json"
    path.write_text(json.dumps(bundle, ensure_ascii=False), encoding="utf-8")
    assert ib.run(path, prefer=True, report_path=tmp_path / "report.md") == 0
    quests = {q["key"]: q for q in json.loads((sandbox / "world/quests.json").read_text(encoding="utf-8"))["quests"]}
    npcs = {n["key"]: n for n in json.loads((sandbox / "world/npcs.json").read_text(encoding="utf-8"))["npcs"]}
    assert quests["FAKE_QUEST_END"]["name"]["enUS"] == "Fake Quest End"  # placeholder replaced (--prefer-bundle)
    assert quests["FAKE_QUEST_END"]["prereqs"] == ["FAKE_QUEST_START"]
    assert npcs["FAKE_KNOWN_GIVER"]["location"]["x"] == 0.432  # null coordinates filled
    assert npcs["FAKE_KNOWN_GIVER"]["npcId"] == 990651
    assert "FAKE_NEW_GIVER" in npcs
