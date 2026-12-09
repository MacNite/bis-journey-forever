"""Every UI string key used in the addon must exist in enUS.lua AND deDE.lua (CLAUDE.md rule)."""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ADDON = ROOT / "BisJourney"
KEY_USE = re.compile(r"""\bL\[\s*["']([A-Z0-9_]+)["']\s*\]""")
# Declarative definitions (Settings.lua etc.): label = "OPT_X", text = "SETTINGS_X", tooltip = "TIP_X"
KEY_FIELD = re.compile(r'\b(?:label|text|tooltip|hint)\s*=\s*"([A-Z][A-Z0-9]*_[A-Z0-9_]+)"')
KEY_DEF = re.compile(r"""^\s*L\[\s*["']([A-Z0-9_]+)["']\s*\]\s*=""", re.M)
# Keys built dynamically: L["RANK_" .. rank], L["TAB_" .. key], ...
DYNAMIC = re.compile(r"""L\[\s*["']([A-Z0-9_]+_)["']\s*\.\.""")


def defined(name: str) -> set[str]:
    return set(KEY_DEF.findall((ADDON / "Locales" / name).read_text(encoding="utf-8")))


def used() -> set[str]:
    keys: set[str] = set()
    for path in ADDON.rglob("*.lua"):
        if "Generated" in path.parts or "Libs" in path.parts or "Locales" in path.parts:
            continue
        text = path.read_text(encoding="utf-8")
        keys |= set(KEY_USE.findall(text))
        keys |= set(KEY_FIELD.findall(text))
    return keys


def test_all_used_keys_defined_in_enus():
    missing = sorted(used() - defined("enUS.lua"))
    assert not missing, f"keys missing in enUS.lua: {missing}"


def test_deDE_complete():
    missing = sorted(defined("enUS.lua") - defined("deDE.lua"))
    assert not missing, f"keys missing in deDE.lua: {missing}"


def test_no_orphans_in_deDE():
    extra = sorted(defined("deDE.lua") - defined("enUS.lua"))
    assert not extra, f"keys only in deDE.lua: {extra}"


def test_dynamic_prefixes_have_keys():
    en = defined("enUS.lua")
    for path in ADDON.rglob("*.lua"):
        if "Generated" in path.parts or "Libs" in path.parts:
            continue
        for prefix in DYNAMIC.findall(path.read_text(encoding="utf-8")):
            assert any(k.startswith(prefix) for k in en), f"{path.name}: no keys with prefix {prefix}"
