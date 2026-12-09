# CLAUDE.md – BiS Journey (WoW Forever addon)

BiS Journey shows level-60 Best-in-Slot lists (BIS + 2 alternatives + easy alternatives) for every
class/build in **World of Warcraft: Forever** (interface **16001**, retail API family with Midnight-era
"secret value" restrictions), how to obtain each item ranked by effort, progress tracking, next-step
recommendations and in-dungeon loot popups. Mouse + keyboard and native gamepad.

## Read first

1. `docs/claude/IMPLEMENTATION_PLAN.md` – work order, golden rules, milestones M0–M10, check list
2. `docs/QUESTIONNAIRE.md` – product decisions (Part A binding; Part B defaults until answered)
3. `docs/claude/SPEC_LOGIC.md`, `docs/claude/SPEC_UI_AND_INPUT.md` – detailed behaviour
4. `docs/FOREVER_CLIENT_NOTES.md` – client facts, secret values, gamepad API, in-game checklist
5. `data/README.md` – JSON data library and generator

## Layout

* `BisJourney/` – the addon (zipped as-is). TOC order = module init order. `Data/Generated/` is generated.
* `data/` – JSON source of truth + `schema/`. `tools/build_data.py` → Lua. `tools/import_bundle.py` (M1).
* `tests/` – WoW API mock, TOC loader harness, `smoke.lua`, busted specs in `tests/spec/`.
* `.github/workflows/` – CI (data, lint, smoke, busted, preview zip), tag-based release zip and
  `auto-release.yml` (merged pull request → next minor version tag + release).

## Commands (run all before committing)

```bash
python tools/build_data.py --check
python -m pytest -q tools/tests
luacheck BisJourney tests
lua5.1 tests/smoke.lua
busted tests/spec          # once specs exist
```

## Non-negotiables (details in the plan, §0)

* Never invent game data (IDs, names, sources). Unknown → `null` / `pending` / `verified: false`.
* Never edit `BisJourney/Data/Generated/*` – edit `data/*.json` and regenerate; commit both.
* All version-dependent WoW API calls go through `Core/Compat.lua`; guard secret values
  (`ns.Compat.IsSecret`); never identify bosses via unit GUID/name inside instances.
* No taint: non-secure frames, no `UIDropDownMenu`, no secure-frame changes in combat.
* Every interactive widget registers with the FocusManager (controller support is not optional).
* Lua 5.1 only. Every UI string in `Locales/enUS.lua` **and** `Locales/deDE.lua`.
* Logic modules create no frames and are covered by busted specs; keep the smoke test green.
* One milestone at a time; update `CHANGELOG.md` and the milestone checklist; commit per milestone.
* Push to the branch your session instructions name; never push tags by hand unless the maintainer asks
  (merged pull requests are released automatically as the next minor version).
