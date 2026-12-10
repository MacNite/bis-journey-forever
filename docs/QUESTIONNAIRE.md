# BiS Journey – Requirements Questionnaire

This file is the single source of truth for **product decisions**.

* **Part A** – questions already answered by the maintainer (2026-12-09). These are binding.
* **Part B** – further questions. Each has a **Default** that the implementation uses until the
  maintainer writes an answer into the `Answer:` line. Change an answer at any time; Claude Code must
  re-read this file at the start of every milestone and follow the current answers.

Legend for Part B: `Answer:` empty = use Default. Write `Answer: Default` to confirm explicitly.

---

## Part A – Answered decisions (binding)

| # | Topic | Decision |
|---|---|---|
| A1 | Addon name | Folder/TOC **`BisJourney`**, title **"BiS Journey"**, slash **`/bis`** and `/bisjourney`. |
| A2 | Packaging | **GitHub Release zip built by GitHub Actions** on every `v*` tag. Zip contains a single top-level folder `BisJourney/` with all libraries. Install = unzip into `_forever_/Interface/AddOns/`. |
| A3 | BiS library format | **JSON** files in `data/` (one file per build + shared catalogs), validated by JSON Schema; converted to Lua by `tools/build_data.py`; generated Lua is committed. |
| A4 | Languages | **German + English** (deDE, enUS). Other locales fall back to English. Data stores names in both. |
| A5 | Main window views | All four: **Paperdoll/slot view**, **Loot browser (AtlasLoot-style)**, **Journey / next steps**, **Shopping & reputation tracker**. |
| A6 | Controller | **Native gamepad navigation + ConsolePort hooks.** Own focus navigation via the client gamepad API; register frames with ConsolePort when it is installed. Mouse + keyboard is the default. |
| A7 | Dungeon popups | **Non-blocking toast**: on instance entry and before each boss (after the previous boss died / on entering the boss area). Auto-hide, pinnable, queued until combat ends. |
| A8 | Popup scope | **Items still needed by this character's selected builds + a section "also needed by your alts".** |
| A9 | "Easiest to obtain" | **Hybrid effort model**: computed from source data (type, group size, drop chance, requirements, character context), overridable per item in the data (`effortOverride`). |
| A10 | Obtained detection | **Auto-scan (equipped, bags, bank when opened) + manual toggle.** |
| A11 | Next-step logic | **Pinned goals first, then value-per-effort ranking**, grouped by location/activity. Curated routes are shown alongside and used as tie-breaker. |
| A12 | Phases | **Pre-raid level 60 + raid phases** as separate lists per build. |
| A13 | Extras v1.0 (A) | **Item tooltip line**, **loot window/roll highlight**, **weekly reset checklist**, **waypoints / map pins** (TomTom or built-in). |
| A14 | Extras v1.0 (B) | **Export/import strings**, **custom list overrides** (in-game), **minimap button + LibDataBroker feed**. *(Stat comparison was not selected → out of scope for v1.0.)* |
| A15 | Seed data | **Resto Shaman seeded** from the maintainer's notes; **every other build exists as an empty stub** that research fills. |
| A16 | License | **GPL-3.0** (public repository). Vendored libraries keep their own licenses. |

Additional fixed requirements from the original brief:

* Folder structure must work with the WoW Forever addon system (download zip → unpack → works).
* Level-60 BiS **plus two good alternatives** per slot, **plus "easy" alternatives** that are slightly
  worse but much easier (solo/group quests, crafts, vendors).
* BiS library for **all classes and builds**, maintained separately and easily (JSON with item IDs).
* Show the actual items in the UI (icons, tooltips, AtlasLoot-like lists).
* Show routes / dungeons / quests / crafting / reputation for how to obtain each item, incl. which are easiest.
* Simple onboarding: one or several builds per character; default = the character's class (and best-guess build).
* Minimap icon to summon the UI.
* Track BiS progress and make the next step obvious.

---

## Part B – Open questions (Default applies until answered)

### B1 General scope

1. **Faction-specific content** – Should Horde-only/Alliance-only items, quests and vendors be filtered by the player's faction?
   Default: Yes. Data carries `side`; the UI hides the other faction's sources unless "show all" is enabled in the loot browser.
   Answer:
2. **Below level 60** – How should the addon behave for characters below 60?
   Default: Fully usable; Journey shows a "Reach level 60" step first and items above the character's level are marked "level X required".
   Answer:
3. **Leveling gear** – Leveling milestone lists (e.g. 40/50)?
   Default: Out of scope for v1.0 (phases are data-driven, so a `LEVELING_50` phase can be added later without code changes).
   The loot browser covers all live Forever dungeons. BiS lists remain at level 60.
   Answer:
4. **Hardcore / self-found** – Any special mode (no auction house, no trading)?
   Default: No special mode. A filter "hide auction-house/BoE-only sources" exists in the loot browser.
   Answer:
5. **Other classes** – May a character browse other classes' lists?
   Default: Yes, read-only in the loot browser ("browse other classes" toggle); selection in onboarding is limited to the character's own class.
   Answer:
6. **Item quality floor for EASY picks** – Minimum quality?
   Default: Rare (blue), uncommon (green) allowed only when explicitly listed in the data.
   Answer:

### B2 UI & presentation

7. **Visual style** – Blizzard-like or custom flat style?
   Default: Blizzard-like (standard frame templates/atlases, so it fits the Forever UI and its gamepad skin), with a compact custom content area.
   Answer:
8. **Window size & behaviour** – Default size, movable, scalable?
   Default: ~900×620 at scale 1.0, movable, scale slider 0.7–1.4, remembers position, closes with ESC and the B button.
   Answer:
9. **3D model in the paperdoll** – Show the character model with the selected list "tried on"?
   Default: Yes (DressUpModel), toggleable for performance; Ctrl-click any item opens the dressing room.
   Answer:
10. **Rank symbols & colours** – How to mark BIS / ALT / EASY?
    Default: ★ gold = BIS, ◇ silver = ALT, ⚑ green = EASY; status overlay: ✓ equipped, ● owned (bags/bank), empty = missing.
    Answer:
11. **Effort display** – How to show effort?
    Default: 1–5 pips plus label (Trivial / Easy / Medium / Hard / Raid) and a short reason ("solo quest", "5-man, 8 % drop", "Revered with Argent Dawn").
    Answer:
12. **Pending entries** (items without researched ID) – Show them?
    Default: Yes, greyed out with name + source text and "ID pending" badge, so the list is useful during research. Can be hidden in settings.
    Answer:
13. **Unverified data** – Mark items with `verified: false`?
    Default: Small "?" badge + tooltip line "Data not verified yet"; hidden once verified.
    Answer:

### B3 Data & content

14. **Authoritative source for IDs** when sources disagree?
    Default: Wowhead Forever (`wowhead.com/forever/de`) first, ForeverDB second; BiS choices: majority of jessirocks.tv, mobalytics.gg, icy-veins.com (+ foreverbis.net), ties resolved by the maintainer's personal notes.
    Answer:
15. **Enchants & consumables per build** – Include?
    Default: Yes as optional data (`enchants`, `consumables` in build files) shown in the Journey tab ("Preparation"); not part of progress percentage.
    Answer:
16. **T0.5 and attunement chains** – Model as routes?
    Default: Yes, as shared routes (`data/routes/shared.json`) included by builds.
    Answer:
17. **Legacy talents** – Recommendations per build?
    Default: Out of scope for v1.0 data model; a TASK route step reminds the player. Revisit when the Legacy system is stable.
    Answer:
18. **Drop chances** – Store and use them?
    Default: Yes when known (`dropChance`); Effort and "expected runs" (≈ 1 / chance) use them.
    Answer:
19. **Data versioning** – How are data updates released?
    Default: Data changes bump the patch version (e.g. v0.4.1); the generated data hash is shown in `/bis version` and the settings tab.
    Answer:
20. **Community contributions** – Accept data PRs?
    Default: Yes; CI validates schema and references; `CONTRIBUTING.md` explains the workflow.
    Answer:

### B4 Progress & planning

21. **Dual spec** – Switch the active build automatically when the talent group changes?
    Default: Yes, if the player linked talent groups to builds in onboarding/settings.
    Answer:
22. **Item shared by several selected builds** – Count once?
    Default: Yes, shown once with a "used by 2 builds" badge; progress counts it for each build.
    Answer:
23. **Better item than the list equipped** (e.g. a raid item) – Slot complete?
    Default: Yes if the equipped item is on a later-phase list of that build ("covered"); otherwise the slot stays open but shows "equipped item not on list".
    Answer:
24. **Mailbox / alts' bags** – Count items there?
    Default: Bank yes (when visited), mailbox no. Items on alts are shown as "on <alt>" hints, not as obtained.
    Answer:
25. **Pinned goals limit** – Maximum number?
    Default: 5.
    Answer:
26. **Expected runs** – Show estimated runs to get a drop?
    Default: Yes when drop chance is known.
    Answer:
27. **Professions you do not have** – How to treat crafted BoP items?
    Default: Shown with effort +2 and the hint "requires Leatherworking 300 – you have none"; BoE crafts: "buy from a crafter / AH".
    Answer:

### B5 Popups & notifications

28. **Toast position & duration** – Default?
    Default: Top centre below the objective tracker area, 12 s, movable, sound on (toggle).
    Answer:
29. **Popups in raids** – Also in Barrow Deeps / Hyjal / Onyxia?
    Default: Yes (same logic, raid boss order from data).
    Answer:
30. **Group announcements** – Post needs to party/raid chat?
    Default: Never automatic. Optional button "Post my needs to party" in the toast (out of combat only).
    Answer:
31. **Loot alert threshold** – Which ranks trigger loot highlight/alerts?
    Default: BIS and ALT (EASY only highlighted, no sound).
    Answer:
32. **Repeated boss info** – Show the "next boss" toast again on re-entry after a wipe?
    Default: No; once per boss per run, unless requested via key binding / `/bis instance`.
    Answer:

### B6 Controller

33. **Glyph style** – Which button icons?
    Default: AUTO (detect from client setting if possible), else Xbox; selectable Xbox / PlayStation / text.
    Answer:
34. **Opening the addon with a controller** – How?
    Default: Key binding category "AddOns → BiS Journey" (bindable to gamepad combos) + onboarding offers to create a `/bis` macro to drag onto a gamepad action bar.
    Answer:
35. **Vibration** – Rumble on BiS drop?
    Default: Off; option in settings.
    Answer:
36. **Virtual keyboard** – Text input (search, import strings) with a controller?
    Default: Search uses selectors/filters instead of typing; import/export requires keyboard (documented).
    Answer:

### B7 Minimap & integrations

37. **Minimap button visible by default?**
    Default: Yes; can be hidden; Addon Compartment entry always available.
    Answer:
38. **Waypoint provider** – TomTom vs. built-in?
    Default: TomTom if loaded, else built-in user waypoint (C_Map/C_SuperTrack), else coordinates in chat.
    Answer:
39. **Questie / ForeverDB addon** – Use their data for quest/NPC coordinates?
    Default: No hard dependency in v1.0; optional read-only integration may come later.
    Answer:
40. **DataBroker text** – What does the LDB feed show?
    Default: "BiS 62 % · Next: Stratholme (3)".
    Answer:

### B8 Technical & process

41. **Supported clients** – Only Forever?
    Default: Only WoW Forever (interface 16001). Code stays API-defensive so it could be ported, but no retail/Classic Era TOCs in v1.0.
    Answer:
42. **Automated tests** – Required?
    Default: Yes: Python tests for the generator, busted unit tests for Logic/ with WoW API mocks, headless smoke test, luacheck in CI.
    Answer:
43. **Release cadence & versioning** – Scheme?
    Default: SemVer, `v0.x` until feature-complete, `v1.0.0` after M10; pre-releases `v0.x.y-beta.n`.
    Answer:
44. **CurseForge / Wago** – Publish there?
    Default: Not in v1.0; release workflow can be extended later (API tokens as repository secrets).
    Answer:
45. **Telemetry / data sharing** – Any?
    Default: None. Nothing leaves the client except what the player copies (export strings).
    Answer:
46. **Performance budget** – Limits?
    Default: <5 MB memory with full data, no OnUpdate while hidden, scans throttled (≥0.5 s), zero work in combat except queueing.
    Answer:
47. **Item data source at runtime** – Names from data or from client?
    Default: Client first (`C_Item` / ItemMixin, localized automatically), data names as fallback while loading.
    Answer:

### B9 Ideas not requested (decide later)

48. Guild/raid "loot council" view (who needs what) via addon messages. Default: No.
    Answer:
49. Gold-cost estimate for crafted items using auction data (Auctionator/TSM). Default: No.
    Answer:
50. Achievement-like "journey milestones" with Legacy-point hints. Default: No.
    Answer:

### B10 Added during implementation (Claude Code, 2026-12-09)

51. **Rank / status symbols** – Blizzard fonts may not contain ★ ◇ ⚑ ✓ ●. How to show them?
    Default: ranks as coloured short labels ("BiS" gold, "Alt" silver, "Easy" green); statuses as
    ready-check textures (✓ equipped, ● owned); setting "Status symbols: Icons / Text".
    Answer:
52. **Keyboard navigation** – Should arrow keys / Enter navigate the window like a controller?
    Default: Off (setting "Keyboard navigation"); keys are only captured while the window is open and
    out of combat, all other keys pass through to the game.
    Answer:
53. **Libraries** – LibDataBroker/LibDBIcon could not be vendored automatically (license file missing
    upstream / source not reachable). Default: built-in minimap button; LDB/LibDBIcon are used when another
    addon provides them. Vendor them later?
    Answer:
54. **Next marker** – which entry of a slot gets the paperdoll "next" marker? Default: best
    (value gain / effort tier), so an easy ALT can be marked before a hard BIS.
    Answer:
55. **Recipe known?** – the client cannot always tell if a recipe is learned. Default: known if the
    craft spell is known (when `spellId` is in the data) or the recipe item is in your bags; otherwise a
    recipe that drops / is sold counts with its own effort.
    Answer:
56. **Shopping list scope** – include reagents of crafted items whose profession you do not have (mats you
    would hand to a crafter)? Default: yes, whenever crafting is the item's easiest source.
    Answer:
57. **Planner effort of unknown data** – unknown drop chance, unknown standing or a quest without ID never
    raises effort (and unknown drop chance counts as 15 % for scoring). OK?
    Answer:
58. **Import scope** – importing custom lists replaces your lists *for the builds contained in the string*
    and keeps your lists for other builds; selection and pins are replaced as a whole. Default as described
    (the preview says what will be replaced). OK?
    Answer:
59. **Custom items the client does not know yet** – an item ID unknown to the data library and not yet
    cached by the client cannot be slot-checked. Default: allowed (shown as "custom item – no source
    data"); a known item that does not fit the slot is refused. OK?
    Answer:
60. **Export content** – exports contain custom lists, build selection, phase and pinned goals, never
    owned items, alts or character names. OK, or should progress be exportable too?
    Answer:
61. **Route checklist clicks** – left-click / A ticks a route step (as before); right-click / X sets a map
    pin at the quest giver or dungeon entrance when the data has coordinates (also the new "Map" button).
    Hovering / focusing a row shows why the step matters and where it starts. OK?
    Answer:
