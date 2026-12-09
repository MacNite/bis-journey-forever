# Contributing

Thanks for helping! The most valuable contributions are **data corrections** (wrong item IDs, missing
sources, better BiS picks) and in-game test reports.

## Data corrections

1. Find the record in `data/` (items in `data/items/`, lists in `data/builds/<class>/<build>.json`,
   instances/quests/NPCs/factions in `data/world/`). Format: [`data/README.md`](data/README.md).
2. Use **Wowhead Forever** (`https://www.wowhead.com/forever/de` / `/forever`) as the reference for IDs and
   names; add the URL to `refs`. Set `"verified": true` only if you checked the record yourself.
3. Never guess IDs – leave `null` or use the build's `pending` list.
   `python tools/verify_wowhead.py report` shows what Wowhead Forever's tooltips confirm or contradict.
4. Run `python tools/build_data.py` (requires `pip install jsonschema`) and commit the JSON **and** the
   regenerated `BisJourney/Data/Generated/` files.
5. Open a pull request describing the source of the change. CI validates schema and references.

## Code

* Read [`CLAUDE.md`](CLAUDE.md) and [`docs/claude/IMPLEMENTATION_PLAN.md`](docs/claude/IMPLEMENTATION_PLAN.md) (golden rules).
* Lua 5.1, no taint, all WoW API calls through `Core/Compat.lua`, every UI string in enUS **and** deDE.
* Run the check list before opening a PR: `python tools/build_data.py --check`, `python -m pytest -q tools/tests`,
  `luacheck BisJourney tests`, `lua5.1 tests/smoke.lua`, `busted tests/spec`.

## Bug reports

Include the addon version (`/bis version`), the full Lua error (BugSack/BugGrabber), what you did, and
whether you used mouse or controller.

By contributing you agree that your contributions are licensed under GPL-3.0.
