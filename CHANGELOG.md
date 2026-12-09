# Changelog

All notable changes to this project are documented here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
versioning: [SemVer](https://semver.org/) (`v0.x` until feature-complete).

## [Unreleased]

Feature-complete for **v1.0.0** (all milestones M1–M10). The version comes from the git tag; the
`v1.0.0` tag is set by the maintainer after the in-game checks (M0 checklist, 1-hour play session).

### Added
- **Data verification against Wowhead Forever** (report:
  `docs/research/reports/2026-12-09-wowhead-verification.md`): `tools/verify_wowhead.py` checks the item
  catalog and the boss/NPC/quest IDs against Wowhead Forever tooltips (cached, re-runnable, tested in
  `tools/tests/test_verify_wowhead.py`). Result: 278 more items `verified: true` (714 / 851), 266 German
  item names filled (placeholders 309 → 43), 81 boss `npcId`s and 4 NPC IDs filled, classic-era German
  boss names replaced by the names the WoW Forever client uses (e.g. *Baron Rivendare*), Tidal Totem's
  missing fields, a missing craft skill, 12 drop chances and three missing drop sources added.
- **M10 – custom lists, export/import, polish:** `Logic/CustomLists.lua` (per build / phase / slot
  overrides: add with equip-location check, re-rank, remove, move within a rank, reset slot / build,
  `custom` marker, REPLACE mode for imports; applied inside `Builds:Resolve` so planner, progress, tooltips
  and loot alerts all follow), "Set as my…" menu in the item detail (BiS / alternative / easy, move up /
  down, remove, reset slot; controller friendly popup list) and "Reset slot" in the slot panel;
  `Core/Serializer.lua` (`BJ1:<base64>:<adler32>`, typed length-prefixed encoding, strict parser without
  `loadstring`, limits 200 000 chars / depth 10 / 20 000 values); `Logic/ExportImport.lua` (kinds custom
  lists / build selection / everything incl. pinned goals, whitelist sanitizing, unknown builds / phases /
  slots reported and skipped, preview before apply); export / import dialog (Settings → Data, `/bis export`,
  `/bis import`); specs for round trip, malicious input and custom lists; smoke round trip with the real
  library (≈ 5 kB, < 5 ms). Localization check: enUS and deDE have identical key sets. *In game:* open an
  item, "Set as my…" → "Set as my BiS"; the paperdoll shows it as BiS. `/bis export`, copy, `/bis import`,
  paste, Check, Import.
- **M9 – in-instance features:** `Logic/InstanceTracker.lua` (secret-safe: instance by ID or localized
  name, runs with 30-minute continuation, raid kills restored from saved instances, kills via
  ENCOUNTER_END / BOSS_KILL by encounter ID or boss name, wing and "approaching" via subzone, relevance
  filter, manual stepper) with secret-value specs; toast popups (instance summary, next boss, "nothing
  here", modes toast / modal / chat / off, combat and encounter queue, auto-hide unless pinned / hovered /
  focused, binding focuses it for D-pad stepping); item tooltip lines (this character + alts, settings);
  loot window and group-roll alerts with glow, chat line, BIS sound and rumble (never rolls); waypoints
  via TomTom, Blizzard pin or chat coordinates. *In game:* entering a dungeon on your list shows the summary
  toast; after each boss the next boss with your drops appears; item tooltips show the BiS Journey block.
- **M8 – controller support:** `Input/Gamepad.lua` (modes AUTO / NATIVE / CONSOLEPORT / OFF, gamepad
  input capture for our windows with combat-safe deferral, D-pad and left-stick repeat 0.35 s / 0.08 s,
  right stick scrolls lists, Xbox / PlayStation / text glyphs with validated atlases, vibration, mouse use
  hides focus visuals in AUTO), `Input/ConsolePort.lua` bridge (registers our frames with ConsolePort's
  cursor and turns native handling off), focus remembered per tab, onboarding shortcuts (Menu/RB next,
  LB back), controller-only acceptance spec. *In game:* with the gamepad UI enabled, open BiS Journey via
  its key binding and use D-pad, A/B/X/Y, LB/RB, LT/RT without the mouse.
- **M7 – tracker & weekly:** `Logic/Weekly.lua` (reset time from the server, manual ticks cleared at the
  reset, raid lockouts "x/y bosses" from saved instances by instance ID or name, weekly quests open /
  active / done, manual tasks), shopping list (`Professions:GetShoppingList`, reagents of missing crafted
  items incl. bank, only-pinned mode) and relevant reputations (`Reputation:GetRelevant`) with specs;
  Tracker tab (shopping list with reagent sources, currencies have/need incl. gold, reputation bars with
  how-to-farm and repeatables, weekly checklist with reset countdown). *In game:* after a raid boss kill the
  weekly line shows "1/x bosses"; ticks clear at the weekly reset.
- **M6 – effort, planner, routes, journey:** `Logic/Effort.lua` (hybrid model: base tier per source,
  drop-chance / rare / summoned / reputation / prerequisite / level modifiers, curated override, reasons,
  expected runs), `Logic/Planner.lua` (weighted candidates over all selected builds, activities per
  instance wing / quest / zone / vendor / craft / reputation / AH, probability-weighted score, pinned goals
  with limit and reordering, route tie-breaker, easy wins, broker text), `Logic/Routes.lua` (shared route
  expansion with cycle protection, detection for level/quest/instance/reputation/profession/currency/item,
  manual ticks both ways, progress) with specs; Journey tab (next-step card with pin / loot browser /
  waypoint / mark done, up next, easy wins, pinned goals with up/down, preparation, progress per build, route
  checklist with collapsible shared routes); `/bis next` prints the next step. *In game:* `/bis next` names
  a dungeon or quest; obtaining its items changes the recommendation.
- **M5 – loot browser:** three columns (Dungeons, Raids, Quests by zone, Crafting, Reputation, Vendors,
  World/AH, Custom → instances with wings and bosses in kill order, quests, professions with your skill,
  factions with your standing, vendors → items), "n for you · n for alts" counters, relevance subtitles
  (rank + build + slot, alts), drop chance / boss / reagents ready / standing requirement / vendor cost per
  item, filters (relevant only, include alts, own faction, hide AH-only, browse another class),
  "open in loot browser" from the item detail, current-instance jump. *In game:* the Loot tab lists your
  BiS drops per boss; turning "Relevant" off shows the whole library.
- **M4 – inventory, progress, paperdoll, item detail:** `Logic/Inventory.lua` (equipped/bags/bank scan,
  bank remembered between visits, manual obtained marks that win over scans, combat-queued and throttled
  scans, counts for reagents, "where else" across characters), `Logic/Professions.lua`,
  `Logic/Reputation.lua`, `Logic/Currency.lua`, `Logic/Progress.lua` (paired FINGER/TRINKET targets,
  "covered" by a later-phase item, two-hander fills OFF_HAND, value-weighted percent, WhoNeeds across
  characters) with specs; `UI/Format.lua` (source, cost, requirement texts); Paperdoll view (slot rows with
  equipped item → entries in rank order, status overlays, "next" marker, "n builds" badge, pending entries
  greyed and hideable, model with "BiS list / my gear" toggle, header "BiS x/y · % · n pending"); item
  detail overlay (used by, sources with requirement status, reagents have/need, actions: pin, mark
  obtained, link, dressing room, waypoint/loot browser/custom list when available) and slot panel.
  *In game:* equipping or bagging a list item updates its tick within ~1 s; right-click toggles obtained.
- **M3 – builds & onboarding:** `Logic/Builds.lua` (extends resolution, rank sorting, default values
  BIS 100 / ALT 90-85-… / EASY 75-70-…, selection per character, active build, phase, default detection by
  spec id → talent tab → none, dual-spec auto switch, usage index) with specs; onboarding wizard (welcome,
  builds with role and "matches your talents" badges, dual-spec links, phase, preferences, controller step
  with `/bis` macro creation), shown ~5 s after first login and postponed in combat/instances; header
  build/phase selectors. *In game:* a new character gets the wizard after login; finishing it opens the window
  with the chosen build; switching talent groups switches the active build.
- **M2 – UI shell:** main window (header with build/phase selectors and progress bar, tab bar, hint bar,
  movable, scale 70–140 %, ESC/B close, remembered tab/position), widgets (ItemButton, Selector + own popup
  list, Toggle, TabBar, ScrollList, ScrollPanel, ProgressBar, HintBar, confirmation dialog), FocusManager
  core (contexts, spatial navigation, explicit neighbours, scroll integration, keyboard navigation setting),
  Settings tab (all sections of SPEC_UI §14 incl. data stats, invalid item IDs, reset/stale characters) and a
  Blizzard settings category, minimap button (built-in fallback; LDB/LibDBIcon when present), `/bis settings`,
  `/bis instance`, locale completeness test. *In game:* `/bis`, the minimap button, the compartment entry and
  the key binding open the window; tabs switch by click (or Tab / LB/RB); settings survive `/reload`.
- **M1 – data tooling & core:** `tools/import_bundle.py` (validate research bundle, merge into a temp copy of
  `data/`, re-validate, apply + regenerate, Markdown report, `--dry-run`, `--prefer-bundle`) with pytest
  coverage; complete `Core/Compat.lua` (items, equipment slots, containers, talents in both API shapes,
  professions, reputation, currency, quests, instances, saved instances, waypoints, weekly reset, tooltip
  post-calls, settings, gamepad, timers – all secret-safe and tolerant of missing APIs); `Data/DataAPI.lua`
  with all indexes and `BJ_DATA_INDEXED`; `Core/ItemCache.lua` (batched async loading, coalesced
  `BJ_ITEMS_LOADED`, invalid item ID detection); busted setup with fixture library
  (`tests/fixtures/data_small.lua`), richer WoW API mock (frames, timers, secret values) and specs.
  *In game:* `/bis version` still prints the status line; no visible change yet.
- Repository skeleton for the WoW Forever addon **BiS Journey** (interface 16001): TOC, key bindings,
  Addon Compartment entry points, `/bis` status command, module lifecycle, event/message bus,
  account-wide SavedVariables with migrations, enUS/deDE locales, documented stub modules for all features.
- JSON BiS library format with JSON Schemas (`data/schema/`), seed data (Resto Shaman draft from the
  maintainer's notes, 27 build stubs, instances/bosses, quests, factions, currencies, weekly checklist,
  shared routes) and the generator/validator `tools/build_data.py` with pytest coverage.
- Headless test harness (WoW API mock, TOC loader, smoke test), luacheck configuration.
- GitHub Actions: CI (data validation, lint, syntax, smoke test, busted, preview zip) and tag-based release zip.
- Documentation: requirements questionnaire, WoW Forever client notes, implementation plan and specs for
  Claude Code, ChatGPT research prompts and example research bundle.
