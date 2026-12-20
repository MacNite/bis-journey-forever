# BiS Journey – Implementation Plan for Claude Code (Claude Opus 5.5)

You are implementing **BiS Journey**, a World of Warcraft **Forever** addon (interface 16001) that
shows level-60 Best-in-Slot lists for every class/build (BIS + 2 alternatives + "easy" alternatives),
explains how to obtain each item (dungeon/raid boss, quest, crafting, reputation, vendor) ranked by
effort, tracks progress per character, recommends the next step, and pops up "what could drop" inside
dungeons. Mouse + keyboard by default, fully usable with the native WoW Forever gamepad support.

This document is the **work order**. The detailed behaviour is in:

| Document | Content |
|---|---|
| `docs/QUESTIONNAIRE.md` | product decisions – Part A binding, Part B defaults (re-read before every milestone) |
| `docs/claude/SPEC_LOGIC.md` | data API, compat layer, SavedVariables, builds, inventory, progress, effort, planner, routes, weekly, instance tracker, export/import, tests |
| `docs/claude/SPEC_UI_AND_INPUT.md` | windows, views, widgets, toast, tooltip, loot highlight, waypoints, settings, gamepad, focus manager, ConsolePort |
| `docs/FOREVER_CLIENT_NOTES.md` | client facts (interface, retail API family, **secret values**, gamepad API) + in-game checklist |
| `data/README.md` | JSON data format, how to add/verify data, generator usage |
| `docs/research/CHATGPT_RESEARCH_PROMPTS.md` | how the BiS library is researched (bundle format you import) |
| `docs/source/WoW_Forever_Resto_Endgame.md` | the maintainer's original planning notes (Resto Shaman) |

---

## 0. Golden rules

1. **Read before you write.** At the start of every session: `CLAUDE.md`, this plan, the questionnaire,
   and the spec sections of the milestone you work on. Check `CHANGELOG.md` "Unreleased" and
   `git log` to see where the last session stopped.
2. **One milestone at a time**, in order. Finish its acceptance criteria, keep CI green, update
   `CHANGELOG.md` (Unreleased) and tick the milestone checklist in this file, then commit.
3. **Product decisions are the maintainer's.** If something is not covered by Part A/B of the
   questionnaire or the specs, choose the conservative default, implement it behind a setting if it is
   user-visible, and add a new question with your default to Part B of `docs/QUESTIONNAIRE.md`.
   Technical decisions (structure, algorithms, naming) are yours – document non-obvious ones in the
   relevant spec.
4. **Never invent game data.** No made-up item, quest, NPC, encounter or map IDs – not in `data/`, not in
   code, not in tests against the real library. Unknown → `null` / `pending` / `verified: false`. Test
   fixtures use obviously fake IDs (e.g. 900001+).
5. **API-defensive code.** Forever runs the retail API family with Midnight-era restrictions. All
   version-dependent calls go through `Core/Compat.lua`; every wrapper tolerates missing APIs. Never
   compare/store/concatenate a value that may be **secret** (`ns.Compat.IsSecret`). Never identify
   bosses by unit GUID/name inside instances (see `FOREVER_CLIENT_NOTES.md` §2).
6. **No taint.** Non-secure frames only, no `UIDropDownMenu`, no modification of Blizzard secure frames,
   no secure frame changes in combat. Hooks only via `hooksecurefunc`/`HookScript`/`TooltipDataProcessor`.
7. **Controller from day one.** Every interactive widget registers with the FocusManager when it is
   created (M2 onward). A view without a focus order is not done.
8. **Performance.** No `OnUpdate` while hidden; throttle scans (≥ 0.5 s, `C_Timer`); nothing but
   queueing in combat; memory < 5 MB with the full library.
9. **Generated data is generated.** Never edit `BisJourney/Data/Generated/*` by hand. Change
   `data/*.json` (or the generator) and run `python tools/build_data.py`. Commit JSON + generated Lua
   together.
10. **Tests are part of the feature.** Logic modules get busted specs; the headless smoke test must pass;
    luacheck 0 warnings; generator tests pass. Run the full check list (§3) before every commit.
11. **Lua 5.1.** WoW uses Lua 5.1: no `goto`, no integer division `//`, no `table.unpack` (use `unpack`),
    no bit operators (use `bit.*`), `#` on sequences only.
12. **Locales.** Every user-visible string via `ns.L`; add the key to `enUS.lua` **and** `deDE.lua`.

---

## 1. Repository map

```
bis-journey-forever/
├── BisJourney/                  ← the addon folder (zipped as-is by the release workflow)
│   ├── BisJourney.toc           ← load order; Interface 16001
│   ├── Bindings.xml             ← key/gamepad bindings
│   ├── Libs/                    ← vendored libs (LibStub, CallbackHandler, LDB, LibDBIcon) – M2
│   ├── Locales/                 ← enUS (all keys), deDE
│   ├── Core/                    ← Init, Util, Compat, Events, DB, ItemCache, Serializer, Commands, Bootstrap
│   ├── Data/Generated/          ← GENERATED Lua (Meta, World, Items, Builds/*.lua, Data.xml)
│   ├── Data/DataAPI.lua         ← read-only access + indexes
│   ├── Logic/                   ← no frames; unit-tested
│   ├── Input/                   ← Gamepad, FocusManager, ConsolePort bridge
│   └── UI/                      ← Theme, Widgets/, MainFrame, Views/, Onboarding, Toast, Minimap, Tooltip, LootHighlight, Waypoints
├── data/                        ← JSON BiS library (source of truth) + schema/
├── tools/build_data.py          ← JSON → Lua generator + validator;  tools/tests/ (pytest)
├── tools/import_bundle.py       ← research bundle importer (M1)
├── tests/                       ← mocks/, harness/, smoke.lua, spec/ (busted), fixtures/
├── docs/                        ← questionnaire, client notes, claude/ specs, research prompts, source notes
└── .github/workflows/           ← ci.yml (data, lua, preview zip), release.yml (tag → release zip)
```

Current state (skeleton, 2026-12-09): the addon loads, initialises SavedVariables, answers `/bis`
(status line), has key bindings and Addon Compartment entry points. All other modules are stubs with
a header describing their job and spec section. Data: 28 builds (Resto Shaman = DRAFT seed with 3
resolved items + 51 pending entries, 27 stubs), 14 instances, 14 quests, 6 factions.

## 2. Architecture

```
            data/*.json ──(tools/build_data.py)──► Data/Generated/*.lua ──► DataAPI (indexes)
                                                                              │
 WoW API ◄── Compat ◄── Logic: Builds ◄ CustomLists                           │
                          Inventory ─► Progress ─► Planner ◄─ Effort ◄─ Professions/Reputation/Currency
                          Routes, Weekly, InstanceTracker, ExportImport
                                   │  ns:Fire("BJ_*") messages
                                   ▼
 UI: MainFrame (Paperdoll, Loot, Journey, Tracker, Settings, ItemDetail), Onboarding, Toast,
     Minimap/LDB, Tooltip, LootHighlight, Waypoints      ◄── Input: Gamepad, FocusManager, ConsolePort
```

* Modules: `ns:NewModule(name)` → `OnInitialize` (SV ready) → `OnEnable` (login). TOC order = init order.
* Communication: internal messages (`SPEC_LOGIC.md` §15); UI never computes game logic itself.
* Persistence: one account-wide `BisJourneyDB` (`SPEC_LOGIC.md` §3).

## 3. Check list before every commit

```bash
python tools/build_data.py --check        # data valid + generated Lua current
python -m pytest -q tools/tests           # generator tests
luacheck BisJourney tests                 # 0 warnings
lua5.1 tests/smoke.lua                    # headless load + login + slash commands   (CI: lua tests/smoke.lua)
busted tests/spec                         # unit tests (from M1 on)
```

Install locally if missing: `pip install jsonschema pytest`, `apt-get install lua5.1 luarocks`,
`luarocks install luacheck busted`. CI (`.github/workflows/ci.yml`) runs the same.

---

## 4. Milestones

Tick the boxes as you complete them. Each milestone ends with: checks green, CHANGELOG updated, commit
(`feat(M<n>): …`), and a short "how to test in game" note in the commit body or CHANGELOG.

### M0 – In-game verification (needs the maintainer)
Goal: replace assumptions in `FOREVER_CLIENT_NOTES.md` with facts.
- [ ] Maintainer runs the checklist in `FOREVER_CLIENT_NOTES.md` §5 with a preview zip (CI artifact) or a `v0.0.1-beta.1` release and pastes the results.
- [ ] Claude records them in §6 of that file and adjusts `Compat.lua`/specs where reality differs (e.g. TOC suffix, gamepad script names, talent API shape, Reals currency id).
Acceptance: addon listed as up to date; `/bis` prints the status line; findings recorded.
*(M1–M2 can start before M0 is done; revisit Compat after M0.)*

### M1 – Data tooling, DataAPI, Compat, ItemCache
*Done 2026-12-09.* Importer notes: conflicts keep the existing value (or the bundle's with
`--prefer-bundle`), are listed in the report and do not abort; new items go to
`data/items/<scope class>.json` (else `items.json`); `verified` is OR-ed; a bundle phase only replaces
`slots` when it contains `slots`. `build_data.py` gained optional `data_dir`/`schema_dir` parameters.
- [x] `tools/import_bundle.py` (see §5): validate a research bundle against `data/schema/bundle.schema.json`, merge into `data/`, write a review report, run the generator, roll back on failure. Pytest coverage.
- [x] `build_data.py`: keep as is, extend only if needed (e.g. emit `pending` per phase – already included).
- [x] `Data/DataAPI.lua` complete per `SPEC_LOGIC.md` §1 incl. indexes and `BJ_DATA_INDEXED`.
- [x] `Core/Compat.lua` complete per §2 with busted specs for both API shapes.
- [x] `Core/ItemCache.lua` per §14 incl. invalid-ID detection.
- [x] Set up busted: `tests/spec/helpers.lua` (loads mock + addon, swaps in fixtures), `tests/fixtures/data_small.lua`.
Acceptance: `busted tests/spec` green; importing `data/inbox/example.json` (create a small fake bundle in `tests/fixtures/`) works in a temp copy; DataAPI answers all functions for the seed data.

### M2 – Libraries, UI shell, widgets, focus core, minimap, settings
*Done 2026-12-09.* Libraries not vendored (see `Libs/README.md`, QUESTIONNAIRE B53) – built-in minimap
button + runtime LDB/LibDBIcon. ScrollList is an own pooled list (no ScrollBox/Faux templates).
- [x] Vendor LibStub, CallbackHandler-1.0, LibDataBroker-1.1, LibDBIcon-1.0 into `BisJourney/Libs/` (check licenses, fill `Libs/README.md`, enable `embeds.xml`). If downloads are blocked in your environment, ask the maintainer to add them and continue with the built-in fallback button.
- [x] `UI/Theme.lua`, widgets (ItemButton, TabBar, ScrollList, Selector, ProgressBar, HintBar skeleton).
- [x] `Input/FocusManager.lua` core (registration, context stack, spatial `PickNeighbor` with busted tests) and keyboard arrow support for testing without a pad.
- [x] `UI/MainFrame.lua` shell with tabs (empty placeholder views), ESC/B close, position/scale persistence.
- [x] `UI/Minimap.lua` (LDB + LibDBIcon + fallback button), Addon Compartment opens the window.
- [x] `UI/Views/Settings.lua` (sections from SPEC_UI §14, wired to `ns.db.global`) + Blizzard Settings category.
Acceptance: minimap button / compartment / `/bis` / key binding open the window; tabs switch with mouse and LB/RB (or arrow keys in dev mode); settings persist across `/reload`.

### M3 – Builds & onboarding
*Done 2026-12-09.* Active build after onboarding = build linked to the current talent group, else the detected one.
- [x] `Logic/Builds.lua` (resolution, default values, selection, phase, default detection, dual-spec link) + specs.
- [x] `UI/Onboarding.lua` wizard per SPEC_UI §8 (class fixed to player class, builds pre-checked, multi-select, dual spec, phase, preferences, macro offer).
- [x] Header build/phase selectors in MainFrame.
Acceptance: fresh character → onboarding appears (not in combat/instance), defaults correct, selections persist; dual-spec swap switches the active build.

### M4 – Inventory, progress, paperdoll, item detail
*Done 2026-12-09.* Bank contents persist between visits; manual marks win over scans; slots without list entries do not count; the slot panel and the item detail share one overlay (context DETAIL).
- [x] `Logic/Inventory.lua`, `Logic/Professions.lua`, `Logic/Reputation.lua`, `Logic/Currency.lua` + specs.
- [x] `Logic/Progress.lua` (paired slots, covered, value-weighted percent, WhoNeeds) + specs.
- [x] `UI/Views/Paperdoll.lua` (slot rows, statuses, pending entries, model toggle, slot panel).
- [x] `UI/Views/ItemDetail.lua` (sources, requirements, effort placeholder until M6, actions: mark obtained, link, dressing room).
Acceptance: equipping/bagging/banking a list item updates statuses within 1 s; manual toggle works and wins over scans; percent matches spec examples in tests.

### M5 – Loot browser
*Done 2026-12-09.* Phase filter = header phase selector; filter settings persist in `browser.*`; bosses without relevant items are hidden unless "show all bosses" or "Relevant" is off.
- [x] `UI/Views/LootBrowser.lua`: categories, sources, items, filters (relevant only, alts, browse class, phase, faction, AH-only), crafting reagents have/need, reputation standing view.
Acceptance: every source type of the seed data is browsable; relevance badges correct for active build and alts; fully controller-navigable.

### M6 – Effort, planner, routes, journey
*Done 2026-12-09.* Unknown drop chance / standing / quest id never raises effort. Recipe known = craft spell known (if spellId) or recipe item owned; otherwise a recipe with drop/vendor sources counts with its own effort. Planner ≈1 ms warm, ≈9 ms cold (incl. progress/effort) for a 2-build character; `/bis next` prints the step and opens the Journey tab.
- [x] `Logic/Effort.lua` (hybrid model, reasons, expected runs) + specs for every rule.
- [x] `Logic/Planner.lua` (candidates, activities, scoring, pinned, tie-breakers, easy wins, broker text) + specs.
- [x] `Logic/Routes.lua` (expansion, detection, manual ticks) + specs.
- [x] `UI/Views/Journey.lua` (next-step card, up next, easy wins, pinned goals, route checklist, preparation).
- [x] `/bis next`, key binding "Show next step", LDB text use the Planner.
Acceptance: next step changes when an item is obtained; pinned goals come first; easy wins only effort ≤ 2; route steps auto-complete where detectable.

### M7 – Tracker & weekly
*Done 2026-12-09.* Raid lockouts snapshot per character (alts show their last state until the reset); the shopping list covers items whose easiest source is crafting (Part B #56).
- [x] `Logic/Weekly.lua` + specs; `UI/Views/Tracker.lua` (shopping list, reputation bars, currencies, weekly checklist with countdown).
Acceptance: reagent counts include bank; weekly items reset at the weekly reset; raid lockout progress shows "x/y".

### M8 – Full controller support
*Done 2026-12-09.* Verified headless with the mock (acceptance walkthrough in `tests/spec/gamepad_spec.lua`); button scripts, stick names, atlas glyph names and Sony detection must be confirmed in game (M0 checklist). Onboarding: Menu/RB = next step, LB = previous. Focus is remembered per tab.
- [x] `Input/Gamepad.lua` (detection, modes, mapping, repeat, vibration, glyphs) per SPEC_UI §15/§17.
- [x] FocusManager polish: focus visuals, tooltips on focus, scroll integration, remembered focus, every view's `GetHints`.
- [x] `Input/ConsolePort.lua` bridge per §18.
- [x] Onboarding controller extras (macro creation).
Acceptance: with only a controller the maintainer can open the addon (binding/macro), complete onboarding, browse all tabs, open item details, toggle obtained, pin goals, change build/phase and close – no mouse needed. Mouse use hides focus visuals in AUTO.

### M9 – Instance tracker, toast, tooltip, loot highlight, waypoints
*Done 2026-12-09.* Instances without instanceId are matched by localized name; bosses without encounterId by localized boss name (BOSS_KILL / ENCOUNTER_END name, Compat.Safe); "approaching" uses subzone texts only. The optional "post my needs to party" button is not implemented (never automatic anyway). Real BRD/Strat/Scholo behaviour needs the in-game check.
- [x] `Logic/InstanceTracker.lua` per SPEC_LOGIC §12 (secret-safe!) + specs with secret-value mocks.
- [x] `UI/Toast.lua` per SPEC_UI §9 (modes, combat queue, stepper, alts section, pin).
- [x] `UI/Tooltip.lua`, `UI/LootHighlight.lua`, `UI/Waypoints.lua`.
Acceptance: entering BRD/Strat/Scholo shows the instance summary once; after each boss kill the next boss with relevant drops appears; no Lua errors when GUIDs are secret; tooltip lines appear on items in bags and chat links; loot alerts fire for list items; waypoints set via TomTom or Blizzard pin.

### M10 – Custom lists, export/import, polish, v1.0
- [x] `Logic/CustomLists.lua` + UI actions ("set as my BIS/ALT/EASY", remove, reorder, reset) + specs.
- [x] `Core/Serializer.lua` + `Logic/ExportImport.lua` + Settings UI (export box, import with preview) + specs (round-trip, malicious input).
- [x] Localization pass (deDE complete – key sets identical, checked by script), performance pass headless (planner worst case ≈ 28 ms with all 28 builds, ≈ 1–9 ms for a normal character; export round trip < 5 ms). *In game still open:* memory / `debugprofilestop` profiling and the accessibility pass (UI scale, text glyphs, contrast) – see the in-game test plan.
- [ ] README feature list + screenshots placeholder, CHANGELOG, version bump – **done**; tag `v1.0.0` – **open: maintainer tags after the in-game checks**.
Acceptance: all Part A requirements demonstrably met; no Lua errors in a 1-hour play session (BugSack/BugGrabber); release zip installs by unzip only.

### Audit follow-up (2026-12-09)
Fixes for the code audit in `docs/code-audit.md` (regression specs in `tests/spec/audit_fixes_spec.lua`).
- [x] Custom-list items are tracked by the inventory scan (rebuilt on every custom-list change / import).
- [x] Effort picks only sources the character's faction can use; other-faction-only items are marked, tier 5.
- [x] One physical item fills at most one progress target (ring in two phases no longer counts twice).
- [x] Bank snapshot kept independently of bag copies; stack-count changes are inventory changes; Forever
      character bank tabs via `C_Bank` / `Enum.BagIndex.CharacterBankTab_*`, reagent bag scanned.
- [x] Release workflow: tag via environment variable + full format check; LICENSE in release and preview zip;
      automatic minor release after a merged pull request (`auto-release.yml`).
- [x] `PLAYER_LEVEL_UP` updates the level snapshot (weekly unlocks, effort, Journey); "Reach level 60" step.
- [x] Popup settings honoured after kills and when a queued popup is delivered.
- [x] Import: pins need their type's field, sections limited to the declared kind, broken saved pins dropped.
- [x] Importer restores `data/` *and* `BisJourney/Data/Generated/` when writing the generated Lua fails.
- [x] Client safety: `IsSecret` predicate first / failure = secret, `canaccesstable` guard in the tooltip
      processor, unknown events skipped (`LEARNED_SPELL_IN_SKILL_LINE`), talent tabs via `C_SpecializationInfo`.
- [x] EASY loot drops highlighted silently under the default cutoff; selector + popup-list focus targets 32 px.
- [ ] *In game:* bank tabs, `C_SpecializationInfo` talent points, `LEARNED_SPELL_IN_SKILL_LINE` (checklist §5).
- [ ] Other focus targets below 32 px (toast buttons 22–24 px, several 26–30 px buttons) – needs a layout pass in game.
- [ ] Data gaps from the audit (raid-phase ranks, NPC / entrance coordinates, encounter IDs) – research, not code.

### Maintainer feedback (2026-12-10)
Regression specs in `tests/spec/route_explain_spec.lua` and `tests/spec/ui_spec.lua`.
- [x] Addon icon is a map (`INV_Misc_Map_01`) instead of a book: minimap button, DataBroker, TOC, window, macro.
- [x] Route checklist tooltip: why the step matters (`Routes:Explain`), quest facts, where the quest starts.
- [x] Map pin for route quests / instances with coordinates ("Map" button, right-click, controller X);
      coordinates without `uiMapId` are placed by zone name (`Compat.FindMapIdByName`).
- [x] Research prompt D + `tools/quest_research_targets.py` (targets: every quest the builds use, in batches).
- [ ] *Data:* quest givers / coordinates / quest IDs for the route quests (Dalaran access, Onyxia attunement,
      T0.5 chain) and dungeon entrances – run Prompt D and import; the tooltip says what is still missing.
- [ ] *In game:* icon renders, zone-name lookup, map pin + super-track arrow (checklist §5 of the client notes).

### Maintainer feedback (2026-12-20) – less cluttered UI, dungeon sets
Regression specs in `tests/spec/paperdoll_spec.lua`, `tests/spec/sets_spec.lua`, `tests/spec/alts_sets_view_spec.lua`.
- [x] Research: T0 / T0.5 pieces, role variants, set bonuses and the full T0.5 quest chain (9 classes ×
      2 factions × 4 turn-ins) from Wowhead Forever tooltips (`docs/research/reports/2026-12-20-dungeon-sets.md`).
- [x] Paperdoll shows BiS only by default; alternatives folded into "+N" (setting `ui.showAlternatives`).
- [x] New Alternatives tab: ALT/EASY entries per slot with sources, requirements, effort, filters.
- [x] New Sets tab: T0 / T0.5 per class with role variants, bonuses and the T0.5 questline with progress.
- [ ] *Data:* which quest-ID family (classic 89xx or re-issued 84xxx/97xxx) the live client completes;
      Mux Manascrambler coordinates; verify the 12 new variant items in game.
- [ ] *In game:* layout of the seven-tab bar and the Sets view at small window sizes.

### PR #13 UI audit (2026-12-20) – next action first, quieter rows, opacity
Specs: `tests/spec/journey_spec.lua`, `alts_sets_view_spec.lua`, `ui_spec.lua`, `gamepad_spec.lua`.
- [x] Journey: gear goals for builds without a route (27 of 28), Route / Gear goals switch, Undo for manual
      ownership, phase without a list vs. completed gear; left pane: next step, two up-next rows + show more,
      pins with Manage pins, folded easy wins / preparation / other builds.
- [x] Route: Hide done / Show all (ancestors kept, empty groups hidden, totals unchanged), "Required steps",
      group done/total, manual override marker + Auto, reward icon, Tier 0.5 group links to Sets.
- [x] Rows: quiet list style ≥ 32 px with a wrapping title and one supporting line (`UI/Widgets/Builder.lua`);
      right-click never runs the primary action; pinned / up-next route steps reveal and focus the step;
      pooled widgets reset all state; focus restored by key; hints match the actions.
- [x] Sets: current stage open first, next quest → missing hand-ins → preferred reward; Next separate from
      Unknown ("Completion unavailable"); expansion kept; chain complete; sources filtered once by faction.
- [x] Alternatives: one-line source summary with a count of further sources.
- [x] Background opacity slider (40–100 %, main window background only, live preview, Reset).
- [ ] *In game:* both skins and languages at 70 / 100 / 140 % scale and 40 / 60 / 100 % opacity; long titles;
      mouse, keyboard and controller; a real quest turn-in and item pickup updating gear goals and the Sets tab.

---

## 5. `tools/import_bundle.py` specification (M1)

Input: a research bundle JSON (format: `data/schema/bundle.schema.json`, produced by the ChatGPT
prompts in `docs/research/CHATGPT_RESEARCH_PROMPTS.md`), usually saved as `data/inbox/<name>.json`
(git-ignored).

```
python tools/import_bundle.py data/inbox/shaman.json [--dry-run] [--prefer-bundle] [--report PATH]
```

1. Parse + validate against the bundle schema (fail with readable errors; ChatGPT output may contain
   markdown fences or comments → strip a single surrounding ```json fence, reject anything else).
2. Merge into a **temporary copy** of `data/`:
   * **items** → `data/items/items.json` (create topic files later if it grows, e.g. by phase);
     new ids appended (sorted by id); existing ids: add missing locales, union sources (dedupe by
     canonical JSON), never downgrade `verified: true`; differing scalar fields → conflict.
   * **quests / npcs / factions / currencies** → merge by `key`; fill `null` game IDs; both non-null and
     different → conflict (keep existing unless `--prefer-bundle`).
   * **instances** → merge by `key`, bosses merged by boss `key` (same rules), wings by key.
   * **builds** → `data/builds/<class>/<build>.json`: for each phase in the bundle replace that phase's
     `slots`; drop `pending` entries that the bundle resolved (same slot + rank + matching name in any
     locale, case-insensitive); keep phases not in the bundle; replace `route`/`enchants`/`consumables`/
     `statPriority` when present; set `status` from the bundle (never back to `STUB`); add unknown build
     keys to `data/meta/classes.json`.
3. Run the generator validation on the temp copy; on errors print them and abort (nothing changed).
4. On success copy the temp files over `data/`, run `tools/build_data.py` to regenerate Lua.
5. Write a Markdown report (default `data/inbox/<name>.report.md`): added/updated records, conflicts,
   the bundle's `unresolved` and `conflicts` sections, items still `verified: false`.
`--dry-run` stops after step 3 and prints the report.

---

## 6. Releases

* `CHANGELOG.md` → move "Unreleased" to the new version.
* **Automatic minor releases (maintainer decision 2026-12-09):** every pull request merged into `main`
  triggers `.github/workflows/auto-release.yml`, which tags the merge commit with the next minor version
  (first `v0.1.0`, then `v0.2.0`, …) and calls `release.yml`. Label a pull request `no-release` to skip it.
  Move "Unreleased" in `CHANGELOG.md` to the new version as part of the pull request.
* Manual releases (patch / major / pre-release): tag `vX.Y.Z` (pre-release `vX.Y.Z-beta.N`) and push the tag:
  `.github/workflows/release.yml` validates the tag format, stamps the version into the TOC and publishes
  `BisJourney-vX.Y.Z.zip` (single top folder `BisJourney/`, including the GPL-3.0 `LICENSE`).
* Every push to `main` also builds a preview zip artifact in CI (`package-preview` job).
* Do not push tags by hand unless the maintainer asks for a release.

## 7. Definition of done (v1.0)

* All Part A decisions implemented; Part B defaults (or answers) respected.
* All milestone acceptance criteria met; CI green; no luacheck warnings.
* deDE and enUS complete; controller-only walkthrough possible; no taint, no errors with secret values.
* Data pipeline: research bundle → import → generator → release works end-to-end for at least two classes.

## 8. Risks & mitigations

| Risk | Mitigation |
|---|---|
| Forever API differs from retail assumptions | Compat layer + M0 verification + pcall/existence checks |
| Secret values break boss detection | encounter IDs/subzones/manual stepper; never GUIDs in instances |
| Gamepad API incomplete in beta client | keyboard-arrow fallback for focus nav, ConsolePort bridge, bindings + macro |
| Research data wrong (IDs, sources) | `verified` flags, invalid-ID detection via ItemCache, import reports, community PRs |
| Big data tables cost memory | generated Lua is compact; consider load-on-demand per class only if > 5 MB |
| Libraries unavailable offline | built-in minimap fallback; libs vendored once by the maintainer if needed |
