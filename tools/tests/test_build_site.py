"""Tests for tools/build_site.py - run with: python -m pytest tools/tests (no network)."""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))

import build_site  # noqa: E402


def test_strip_removes_refs_and_schema_at_any_depth():
    doc = {"$schema": "x", "a": {"refs": [1], "b": [{"refs": 2, "c": 3}]}}
    assert build_site.strip(doc) == {"a": {"b": [{"c": 3}]}}


def test_icons_from_cache_only_takes_wowhead_icon_names(tmp_path):
    def put(iid, status, body):
        p = tmp_path / "en" / "item" / f"{iid}.json"
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(json.dumps({"status": status, "body": json.dumps(body)}), encoding="utf-8")

    put(1, 200, {"name": "A", "icon": "INV_Misc_Map_01"})
    put(2, 200, {"name": "B", "icon": "bad/../icon"})
    put(3, 404, {"error": "x"})
    icons = build_site.icons_from_cache(tmp_path, [1, 2, 3, 4], {4: "kept"})
    assert icons == {1: "inv_misc_map_01", 4: "kept"}


def test_site_bundle_covers_the_library(tmp_path):
    lib = build_site.load_lib()
    out = build_site.build_site(tmp_path / "site", {next(iter(lib.items)): "inv_test"}, lib)
    for name in ("index.html", "app.js", "style.css", "data.json", ".nojekyll"):
        assert (out / name).exists(), name
    doc = json.loads((out / "data.json").read_text(encoding="utf-8"))
    assert set(doc["builds"]) == set(lib.builds)
    assert len(doc["items"]) == len(lib.items)
    assert sum(1 for i in doc["items"].values() if "icon" in i) == 1
    assert all("refs" not in i for i in doc["items"].values())
    # every item referenced by a build is in the bundle
    for b in doc["builds"].values():
        for phase in b.get("phases", {}).values():
            for entries in phase.get("slots", {}).values():
                for e in entries:
                    assert str(e["item"]) in doc["items"]
    # the loot index only points at known instances and items
    for inst, bosses in doc["loot"].items():
        assert inst in doc["instances"]
        for ids in bosses.values():
            assert all(str(i) in doc["items"] for i in ids)


def test_committed_icons_file_is_valid():
    icons = build_site.load_icons()
    assert all(isinstance(k, int) and v == v.lower() and v.replace("_", "").replace("-", "").isalnum()
               for k, v in icons.items())
