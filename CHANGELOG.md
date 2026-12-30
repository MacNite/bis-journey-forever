# Changelog

All notable changes to this project are documented here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
versioning: [SemVer](https://semver.org/) (`v0.x` until feature-complete).

## [Unreleased]

### Added

- Controller-first dungeon navigation: instance binding reopens a pinned summary with scrollable boss counts, shoulder buttons step bosses, D-pad selects loot, A opens details, X toggles the pin, Y restores the summary and B closes. Add dialog hints, held right-stick scrolling and confirmation before disabling controller navigation.

- Native Forever Beta controller support: detect the native UI separately, defer to Blizzard focus, prefer native navigation in AUTO, transfer capture between visible addon windows, release on combat, and expose `/bis controller` diagnostics.

- Controller reliability: repair stale/hidden focus, directional dispatch, stick scrolling, failed input capture, repeat cancellation and ConsolePort fallback; queue manual dungeon requests in combat and retain pinning when stepping bosses.

- **Minimap right-click inside a known instance** reopens the dungeon/raid loot summary, pinned by default;
  outside an instance it still opens Next Step. Manual requests queue in combat and work even if automatic
  popups are disabled or chat-only.

- **Journey reworked** so it says what to do next:
  - Builds without a curated route (27 of 28) get **Gear goals**: the next upgrade for every slot that isn't
    done, with its rank, one source and the first thing blocking it. Marking an item obtained there offers
    **Undo**.
  - Builds with a route show the Route by default, with Gear goals beside it. The Route has **Hide done /
    Show all**, "Required steps" totals, done/total per group, a "set manually" marker with an **Auto**
    button, the quest reward and a link from the Tier 0.5 group to the Sets tab.
  - The left pane shows the next step, two upcoming steps (more on demand) and your pins (reorder / remove
    under "Manage pins"). Easy wins, preparation and other builds are folded.
- **Sets tab**: the current stage of the Tier 0.5 questline opens first, with the next quest, the Tier 0
  pieces you still need (and where they drop) and your reward; the other stages stay one click away. Steps
  whose completion can't be detected say "Completion unavailable" instead of asking you to tick them; "Next"
  is shown separately. Click a step for its quest details. Sources follow the faction you preview.
- **Background opacity** slider (Settings → General, 40–100 %): fades only the main window background,
  live while dragging, with Reset.
- Lists use a quieter row style with larger click / focus targets (32 px), wrapping titles and one line of
  detail; the Alternatives tab shows one source line plus a count of further sources.

- Paperdoll shows **BiS only** by default – alternatives are folded into the "+N" button, which opens the
  new Alternatives tab at that slot. Settings → General → "Show alternatives on the character page"
  restores the old full rows. The web preview does the same: build pages show BiS only, each slot has a
  "+N alternatives" expander, and a "Show alternatives" switch (remembered in the browser) shows every row.
- **Alternatives** tab: every ALT and EASY entry of the active build per slot, next to the slot's BiS, with
  where to get it (sources of your faction, requirements still missing, effort), set membership and the
  list note; filter All/ALT/EASY and "hide owned"; controller support.
- **Sets** tab: Dungeon Set 1 (T0) and Dungeon Set 2 (T0.5) for every class – pieces with sources and
  ownership, the T0.5 role variants (your build's role highlighted), set bonuses, and the T0.5 upgrade
  questline per faction with progress, next step, quest tooltips and map pins.
- Data: `data/world/sets.json` (18 sets, chain stages), 86 T0.5 quests with classic + re-issued quest IDs
  (`altQuestIds`), 12 T0.5 role-variant items. Research report `docs/research/reports/2026-12-20-dungeon-sets.md`.

- Window style setting (Settings → General → Window style; also in the Blizzard settings panel):
  **Classic** (new default) gives BiS Journey a fantasy look – stone/gold dialog frame, carved header strip,
  gold-rimmed icon, red buttons with gold rims, bronze tabs, gold-rimmed popups, quest-title font for
  headings and textured progress bars, all from stock client textures. **Modern** keeps the previous flat
  dark look. Switching applies immediately, no /reload.

- Web preview for GitHub Pages (`web/`, `tools/build_site.py`, `.github/workflows/pages.yml`): BiS lists
  per class, build and phase with stat priority, enchants and route; loot of every instance by boss;
  quests with their gear rewards; item search with slot/quality filters; English and German. Item icons
  (names from Wowhead Forever's tooltip API, `web/icons.json`) and Wowhead hover tooltips.
- Logo and banner (`docs/branding/`) for the CurseForge project page and the website.
- CurseForge upload: every release (merged pull request or version tag) also uploads the zip to CurseForge
  with the GitHub release notes as changelog (`release.yml`); skipped until the secret
  `CURSEFORGE_API_TOKEN` is set. Built in: project ID 1866948 (also `X-Curse-Project-ID` in the TOC) and game
  version 17053 (WoW Forever 1.60.1); the variables `CURSEFORGE_PROJECT_ID` / `CURSEFORGE_GAME_VERSIONS` override them.
  Helper workflow "CurseForge game versions" lists the game-version IDs.

- Quest starts and prerequisite chains for level-60 gear, including separate Alliance and Horde paths for Onyxia's Lair and City of Dalaran.
- Entrance pins for the three launch raids, updated reputation and weekly quest data, and 33 Onyxia gear alternatives across 19 builds.

### Fixed

- Right-click on a Journey row without a map pin no longer ticks the step or opens the loot browser.
- Clicking a pinned or upcoming route step now shows it in the route (expanded, scrolled to, focused)
  instead of doing nothing.
- Reused list rows no longer keep actions, tooltips or layout from what they showed before; the controller
  focus stays on the same row after a refresh, or moves to the nearest one.

- Small / low-resolution screens (e.g. Steam Deck 1280×800, large UI scale): UI elements no longer draw
  outside their window or popup.
  - The main window, onboarding, export/import dialog, loot popup and confirm dialog scale down
    automatically when they would not fit on the screen (also with the window scale setting up to 1.4),
    re-fit on UI-scale / resolution changes and are kept on screen.
  - Selector popup lists open upwards when there is no room below, show fewer (scrollable) rows on short
    screens, are clamped to the screen and follow the window scale.
  - Loot browser: the class filter stuck ~60 px out of the window on the right; the four on/off filters are
    now compact (no arrow buttons) and the whole filter bar fits.
  - Paperdoll: the "+N" buttons of the right column stuck out of the window and the weapon rows overlapped;
    rows now count the "+N" button and show as many entries as fit (weapons: 4 + "+N").
  - Button, selector and popup-list labels are truncated ("…") instead of running past the button; the
    controller hint bar hides hints that do not fit; the loot browser's empty-list text wraps in its column.
  - Opening the window on a tab while it was already open (e.g. "next step", "instance loot") left the
    previous view visible underneath the new one.

## [0.4.0] – 2026-12-10

### Added

- Journey route checklist: every row has a tooltip (mouse-over or controller focus) that explains why the
  step matters – its note, quest rewards on your lists (rank, build, slot, ✓ when owned), items the quest is
  needed for, the instance it unlocks, the next quest of the chain, the questline it belongs to – plus
  level, group size, faction, prerequisites, whether completion is detected automatically, and where the
  quest starts (quest giver, zone, coordinates). Missing data is named instead of guessed.
- Map pins from the route checklist: rows whose quest giver or dungeon entrance has coordinates get a
  "Map" button (also right-click on the row, controller X) that sets a TomTom or Blizzard map pin. Pinned
  route steps show their reason and a waypoint button on the next-step card.
- Coordinates without a map ID in the data are placed on the zone the client names
  (`Compat.FindMapIdByName`), so the waypoint button also appears for quest givers like Thrall or
  Warlord Goretooth (item detail of the Horde Onyxia-chain rewards).
- Research prompt D (`docs/research/CHATGPT_RESEARCH_PROMPTS.md`): ChatGPT finds where every quest the
  builds use starts – quest ID, names, quest giver and coordinates, chains, per-class / per-faction
  variants – and answers with an importable WORLD bundle. `tools/quest_research_targets.py` lists those
  quests with what the data already has and what is missing, in batches
  (`docs/research/quest_targets.md`: 74 quests used, 72 with gaps).

### Changed

- The addon icon is a map (`INV_Misc_Map_01`) instead of a book – minimap button, DataBroker, addon list,
  addon compartment, window title and the onboarding macro.

### Known gaps

- The quests of the shipped Resto Shaman route have no quest-giver coordinates yet (most have no giver or
  quest ID at all), so their tooltips say so and no "Map" button appears until the data is researched
  (Prompt D).

## [0.3.0] – 2026-12-10

### Fixed

- Boss names where the addon extraction followed one addon against the other two: Krol'dok Stronghold
  "War Handler Ashka" and "Overlord Mugg" (matching the German names and Wowhead), Shaper's Terrace
  "Izha'Rel and Tor'Rel". Keys stay unchanged.
- Removed two German boss names that translated a different label (Atal'ai Defenders, The Lost Dwarves);
  the German client shows the English name until a matching translation is sourced.
- Unsourced level ranges where two addons agree: Zul'Farrak from 44, Sunken Temple from 50, Dire Maul
  from 54. Maraudon keeps its sourced 45–57.
- Pyromancer Loregrain (Blackrock Depths) is an optional rare spawn, as two addons agree, so his drops
  are rated one effort tier harder with the reason "rare spawn".
- Maraudon belongs to the pre-raid phase (107 pre-raid list entries drop there).
- `tools/extract_addon_data.py`: new fields take the value most addons agree on (ranking only breaks
  ties), and a German name is taken only from a source whose English name was selected.

## [0.2.0] – 2026-12-10

### Added

- Loot browser coverage for 28 Forever dungeons and encounter rosters for the three launch raids.
  The catalog includes 1,705 new equipment, quest, recipe and token records with sourced loot locations.
- A re-runnable addon extraction workflow and per-instance WORLD bundle import destination.

### Changed

- Generated Lua omits research references. The JSON catalog retains source provenance.

## [0.1.0] – 2026-12-09

First release. All milestones M1–M10 are implemented; `v1.0.0` follows after the in-game checks (M0
checklist, 1-hour play session). From now on every merged pull request is released automatically as the
next minor version.

### Fixed (code audit `docs/code-audit.md`)
- **Custom items count as owned:** items that are only on a custom list are now part of the inventory scan;
  the tracked set is rebuilt and a rescan runs after every custom-list change, import or reset.
- **No wrong-faction vendors:** the easiest source is chosen among sources the character's faction can use
  (e.g. a Horde shaman is sent to the Horde vendor). Items available only to the other faction stay
  browsable, are marked "only from the other faction" and ranked as the hardest tier.
- **One ring, one target:** an item listed in the current and a later phase is credited once, so an empty
  second ring / trinket slot no longer hides real upgrades. Two equipped copies still count twice.
- **Bank:** the last bank visit is remembered separately from bag copies (removing the bag copy no longer
  loses the bank copy); WoW Forever's character bank tabs are scanned via `C_Bank` (the keyring is no
  longer mistaken for the bank) and the reagent bag is included; a changed stack size (reagents) now
  refreshes the shopping list.
- **Level-up:** the level snapshot updates on `PLAYER_LEVEL_UP`, so level-60 weekly entries, effort and
  Journey update without a relog; below 60 Journey starts with "Reach level 60".
- **Popups:** "Show the next boss and its loot" also controls the popup after a kill, and a popup queued in
  combat is dropped if popups were turned off meanwhile (manual stepping always shows).
- **Import:** item pins need an item ID, activity / step pins a key; an import only applies the sections of
  its declared kind (a build-selection string can no longer change custom lists or pins); broken pins in
  SavedVariables are skipped instead of causing Lua errors.
- **Data importer:** a failure while writing the generated Lua restores both `data/` and
  `BisJourney/Data/Generated/`.
- **Client safety:** `Compat.IsSecret` calls the client predicate before touching the value and treats a
  failing check as secret; the tooltip processor checks `canaccesstable`; events unknown to the client are
  skipped instead of raising (`LEARNED_SPELL_IN_SKILL_LINE` on Forever); talent points and spec ID also via
  the namespaced `C_SpecializationInfo` API.
- **Loot:** EASY entries are highlighted silently under the default BIS + ALT alert cutoff (questionnaire B31).
- **Controller:** selector arrows, value buttons and popup-list rows are 32 px focus targets.

### Changed
- Release workflow: the tag is passed through an environment variable and validated against the full
  `vX.Y.Z[-pre]` format; release and preview zips contain the GPL-3.0 `LICENSE`.
- New `auto-release.yml`: a pull request merged into `main` tags the next minor version and publishes it
  (label `no-release` skips this).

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
