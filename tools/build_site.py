#!/usr/bin/env python3
"""Build the static GitHub Pages preview of BiS Journey.

The site shows the same data library the addon ships (``data/*.json``): BiS lists per class/build and
phase, the loot of every instance, quests and an item search. Item icons and hover tooltips come from
Wowhead Forever: icon names are taken from Wowhead's public tooltip API (cached by
``tools/verify_wowhead.py``) and stored in ``web/icons.json``; tooltips load in the visitor's browser
through Wowhead's tooltip script.

    python tools/build_site.py                       # web/ + data bundle -> _site/
    python tools/build_site.py --out DIR
    python tools/build_site.py --icons-from-cache .wowhead-cache   # refresh web/icons.json first
    python tools/build_site.py --fetch-icons          # fetch missing item tooltips, then refresh icons

Only icon names that Wowhead returned are stored; items without one show a placeholder.
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_data  # noqa: E402

ROOT = build_data.ROOT
WEB = ROOT / "web"
ICONS = WEB / "icons.json"
BRANDING = ROOT / "docs" / "branding"
DEFAULT_OUT = ROOT / "_site"
DEFAULT_CACHE = ROOT / ".wowhead-cache"

# Fields the site never shows (research bookkeeping, schema pointers).
DROP_FIELDS = {"$schema", "refs"}


def strip(value: Any) -> Any:
    """Copy of ``value`` without DROP_FIELDS at any depth."""
    if isinstance(value, dict):
        return {k: strip(v) for k, v in value.items() if k not in DROP_FIELDS}
    if isinstance(value, list):
        return [strip(v) for v in value]
    return value


def load_icons(path: Path = ICONS) -> dict[int, str]:
    if not path.exists():
        return {}
    return {int(k): v for k, v in json.loads(path.read_text(encoding="utf-8")).items()}


def icons_from_cache(cache: Path, ids: list[int], known: dict[int, str]) -> dict[int, str]:
    """Merge icon names from cached enUS item tooltips into ``known`` (cache wins)."""
    import verify_wowhead

    out = dict(known)
    for iid in ids:
        payload = verify_wowhead.read_tooltip(cache, "en", iid)
        icon = (payload or {}).get("icon")
        if isinstance(icon, str) and icon and all(c.isalnum() or c in "_-" for c in icon):
            out[iid] = icon.lower()
    return out


def write_icons(icons: dict[int, str], path: Path = ICONS) -> None:
    body = json.dumps({str(k): icons[k] for k in sorted(icons)}, indent=0, ensure_ascii=False)
    path.write_text(body + "\n", encoding="utf-8")


def bundle(lib: build_data.Library, icons: dict[int, str]) -> dict[str, Any]:
    """The JSON document the site loads (``data.json``)."""
    items = {}
    for iid, item in sorted(lib.items.items()):
        rec = strip({k: v for k, v in item.items() if k != "id"})
        if iid in icons:
            rec["icon"] = icons[iid]
        items[str(iid)] = rec
    # Instance loot index: instance key -> boss key ("" = trash/other) -> item ids, in catalog order.
    loot: dict[str, dict[str, list[int]]] = {}
    for iid, item in sorted(lib.items.items()):
        for src in item.get("sources", []):
            if src.get("type") == "drop" and src.get("instance"):
                bosses = loot.setdefault(src["instance"], {})
                ids = bosses.setdefault(src.get("boss") or "", [])
                if iid not in ids:
                    ids.append(iid)
    instances = {}
    for k, inst in lib.instances.items():
        inst = strip(inst)
        inst["bosses"] = sorted(inst.get("bosses", []), key=lambda b: (b.get("wing") or "", b.get("order", 0)))
        instances[k] = inst
    return {
        "version": build_data.data_version(lib),
        "classes": strip(lib.classes),
        "phases": strip(lib.phases),
        "instances": instances,
        "quests": strip(lib.quests),
        "npcs": strip(lib.npcs),
        "factions": strip(lib.factions),
        "currencies": strip(lib.currencies),
        "routes": strip(lib.routes),
        "builds": {k: strip(b) for k, b in sorted(lib.builds.items())},
        "items": items,
        "loot": loot,
    }


def build_site(out: Path, icons: dict[int, str], lib: build_data.Library) -> Path:
    if out.exists():
        shutil.rmtree(out)
    shutil.copytree(WEB, out, ignore=shutil.ignore_patterns("icons.json"))
    img = out / "img"
    img.mkdir(exist_ok=True)
    for name in ("logo-512.png", "banner.png", "logo.svg"):
        if (BRANDING / name).exists():
            shutil.copy2(BRANDING / name, img / name)
    doc = bundle(lib, icons)
    (out / "data.json").write_text(json.dumps(doc, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    (out / ".nojekyll").write_text("", encoding="utf-8")
    return out


def load_lib() -> build_data.Library:
    diag = build_data.Diagnostics()
    lib = build_data.load_library(diag)
    build_data.index_records(lib, diag)
    if diag.errors:
        for e in diag.errors:
            print(e, file=sys.stderr)
        raise SystemExit("data library has errors – run tools/build_data.py")
    return lib


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", type=Path, default=DEFAULT_OUT)
    ap.add_argument("--icons-from-cache", type=Path, metavar="DIR", help="refresh web/icons.json from a tooltip cache")
    ap.add_argument("--fetch-icons", action="store_true", help="fetch missing enUS item tooltips into .wowhead-cache first")
    args = ap.parse_args(argv)

    lib = load_lib()
    icons = load_icons()
    cache = args.icons_from_cache
    if args.fetch_icons:
        import verify_wowhead

        cache = cache or DEFAULT_CACHE
        missing = [i for i in sorted(lib.items) if i not in icons]
        print(f"fetching {len(missing)} item tooltips (cached in {cache})")
        verify_wowhead.fetch(cache, missing, locales=("en",))
    if cache:
        before = len(icons)
        icons = icons_from_cache(cache, sorted(lib.items), icons)
        write_icons(icons)
        print(f"web/icons.json: {len(icons)} icons ({len(icons) - before:+d})")

    out = build_site(args.out, icons, lib)
    size = (out / "data.json").stat().st_size
    print(f"site written to {out} ({len(lib.builds)} builds, {len(lib.items)} items, "
          f"{sum(1 for i in lib.items if i in icons)} with icon, data.json {size // 1024} KiB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
