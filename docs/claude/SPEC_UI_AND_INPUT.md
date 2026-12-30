# BiS Journey – UI & Input Specification

Companion to `IMPLEMENTATION_PLAN.md` and `SPEC_LOGIC.md`. Section numbers are referenced from the
stub file headers in `BisJourney/UI/*` and `BisJourney/Input/*`.

---

## 1. Principles

1. **Mouse + keyboard is the default; everything except free-text input must also work with a
   controller** (WoW Forever native gamepad, beta). Design every view with a focus order from day one
   (milestone M2), not as an afterthought.
2. **Non-secure frames only.** Never modify Blizzard secure frames, never call protected functions,
   no taint: hooks only via `hooksecurefunc` / `HookScript` / `TooltipDataProcessor`. Do not use
   `UIDropDownMenu` (taint-prone) – use our own `Selector` widget.
3. Build layouts in Lua; XML only where a template is clearly simpler. All sizes/colors from `UI/Theme.lua`.
4. All UI strings via `ns.L` (enUS + deDE); data texts via `ns.Util.Loc`; item names from the client.
5. Every view module implements: `:Create(parent)`, `:Refresh()`, `:OnShow()`, `:OnHide()`,
   `:GetDefaultFocus()`, `:GetHints(focusedWidget)` and registers its focusable widgets with the
   FocusManager (§16).
6. Views refresh on internal messages (`BJ_PROGRESS_CHANGED`, `BJ_PLAN_CHANGED`, `BJ_ITEMS_LOADED`, …),
   debounced to 0.1 s, and **only while visible** (mark dirty when hidden). No `OnUpdate` while hidden.
7. Accessibility: symbols in addition to colors (★ ◇ ⚑ ✓ ●), focus targets ≥ 32 px, text ≥ 12 px at
   scale 1.0, readable contrast, tooltips available via hover **and** focus.

---

## 2. Main window (`UI/MainFrame.lua`)

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ [class icon] BiS Journey   Mockshaman · ◀ Restoration ▶ · ◀ Pre-Raid ▶ · ███░ 62 % [X]│
├──────────────────────────────────────────────────────────────────────────────┤
│  Paperdoll │ Alternatives │ Sets │ Loot │ Journey │ Tracker │ Settings (LB◀ ▶RB) │
├──────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│                              active view                                     │
│                                                                              │
├──────────────────────────────────────────────────────────────────────────────┤
│ [A] Details  [X] Obtained  [Y] Pin  [B] Close  [LT/RT] Build     data b9b5… │
└──────────────────────────────────────────────────────────────────────────────┘
```

* Default ~900×620, movable (saved position), scale slider (Settings), closes with ESC
  (`tinsert(UISpecialFrames, name)`) and B. Strata `HIGH`. Remembers the last tab.
* Frame template: `PortraitFrameTemplate`/`ButtonFrameTemplate` if available (fits the Forever UI and its
  gamepad skin), else `BackdropTemplate` fallback.
* Header: character name (class colour), build selector (only selected builds; LT/RT on controller),
  phase selector, progress bar for active build + phase, close button.
* `ns.UI` public functions: `Toggle()`, `Show(tab?)`, `Hide()`, `ShowNextStep()` (opens Journey),
  `ShowInstanceLoot()` (opens Loot browser at current instance / focuses the toast),
  `ShowItem(itemId)` (Item detail), `OpenSettings()`.
* First open on a character with `onboarded == false` shows Onboarding (§8) instead.

### 2.2 Tab bar (`UI/Widgets/TabBar.lua`)
Tabs: Paperdoll, Alternatives, Sets, Loot, Journey, Tracker, Settings (`UI.TABS`). Tab width =
`min(130, (width − 2·inset − 4·(n−1)) / n)` so all seven fit the default window. Mouse click; LB/RB cycle;
number keys 1–7 when the window has keyboard focus (optional).

### 2.3 Item button (`UI/Widgets/ItemButton.lua`)
* 37 px icon (`Compat.GetItemIcon`), quality-coloured border, rank badge (★ BIS gold / ◇ ALT silver /
  ⚑ EASY green), status overlay (✓ equipped, ● owned, none = missing), effort pips (1–5) underneath,
  optional name/subtitle in list mode, "?" badge if `verified == false` (setting), greyed "ID pending"
  variant for pending entries (question-mark icon, name from data).
* Hover **or focus** → `GameTooltip:SetItemByID(id)` plus our lines (rank in builds, effort + reason,
  easiest source, "also needed by"). Focus shows the tooltip after 0.2 s.
* Mouse: left click → Item detail; Shift-click → link to chat (`ChatEdit_InsertLink`); Ctrl-click →
  dressing room (`DressUpItemLink`); right click → toggle obtained (manual).
  Controller: A → detail, X → toggle obtained, Y → pin.

### 2.4 Scroll list (`UI/Widgets/ScrollList.lua`)
Virtualised list: retail `ScrollBox` (`CreateScrollBoxListLinearView`, `ScrollUtil.InitScrollBoxListWithScrollBar`)
when available, else `FauxScrollFrame`. Integrates with the FocusManager: moving focus past the visible
range scrolls and refocuses; right stick scrolls.

### 2.5 Selector (`UI/Widgets/Selector.lua`)
`◀ value ▶`. Click arrows or the value (opens an own popup list frame – not UIDropDownMenu).
Controller: left/right cycles when focused, A opens the list, B closes it.
`Widgets.CreateSlider`: label · horizontal stepped slider (32 px focus target) · live value · Reset;
dragging calls `preview`, release commits `set`; left/right (keyboard, controller) step and commit;
programmatic refreshes never write.

### 2.6 Progress bar (`UI/Widgets/ProgressBar.lua`)
Text overlay ("62 % · BiS 7/17"), colour by percent; reused for reputation (standing colours) and
currency goals.

---

## 3. Paperdoll view (`UI/Views/Paperdoll.lua`)

```
 HEAD     [eq] → [★][◇][◇][⚑]        |                |  HANDS   [eq] → [★][◇][◇][⚑]
 NECK     [eq] → [★][◇][◇][⚑]        |   3D model     |  WAIST   ...
 SHOULDER ...                         | (BiS tried on) |  LEGS    ...
 BACK     ...                         |                |  FEET    ...
 CHEST    ...                         |                |  FINGER  [eq][eq] → [★][★][◇][◇][⚑]
 WRIST    ...                         |                |  TRINKET [eq][eq] → [★][★][◇][◇]
                 MAIN_HAND [eq] → ...   OFF_HAND [eq] → ...   RANGED [eq] → ...
```

* Each slot row: currently equipped item → list entries in rank order with status overlay; a small
  "▶ next" marker on the Planner's recommended entry for that slot (best value/effort).
* MAIN_HAND entry with a two-hander greys out OFF_HAND for that choice.
* **Default: BiS only.** A row shows the BIS entries (and BIS pending entries) only; ALT/EASY entries are
  counted and folded into the "+N" button, whose tooltip says "N alternatives – see the Alternatives tab".
  "+N" (click / A) opens the Alternatives view scrolled to that slot. Setting
  `ui.showAlternatives` (Settings → General, default `false`) restores the full row (every rank, "+N" for
  overflow only, opening the slot panel).
* Pending entries appear greyed at the end of their slot (setting to hide).
* Slot click / A on slot label → slot panel (right side) listing every entry with sources, effort,
  requirements, actions.
* Model (`DressUpModel`, toggle in Settings): "Show: BiS list | my gear".
* Header line: "BiS 7/17 · 62 % · 51 entries pending research" for the active build/phase.
* Items used by several selected builds show a "2 builds" badge.

### 3.4 Alternatives view (`UI/Views/Alternatives.lua`, tab `ALTS`)

One scroll panel for the active build + phase, slot by slot in paperdoll order:

```
 [All ▸ ALT ▸ EASY]  [Hide owned]                       intro: "Alternatives to your BiS, easiest first"
 HEAD   BiS: [★] Crown of Something ✓
   [◇] Helm of X           ALT 2   ●●●○○
        T0.5 set piece: Feralheart Cowl (Feralheart)
        Drop: Baron Rivendare (Stratholme)
        Quest: Anthion's Parting Words · needs: Just Compensation
        "Good until Molten Core"
   [⚑] Easy Hat            EASY    ●○○○○
        Vendor: … · 3 more sources (open item detail)
 NECK   …
```

* Entries: every ALT and EASY entry of the slot (rank order), each as an item line (ItemButton + name +
  rank + effort pips). Underneath: set membership (`DataAPI:GetSetForItem`), up to three sources
  (other faction removed via `src.side`, sorted by `UI.detail.SortedSources`, duplicate lines merged)
  with unmet requirements, "N more sources", and the list note.
* Header per slot: the slot's BiS item(s) with status, so the comparison is on one line.
* Filter cycle All → ALT → EASY; "Hide owned" toggle. Empty result → `ALTS_EMPTY`.
* `View:ScrollToSlot(slot)` (from the paperdoll "+N"): resets filters, scrolls to the slot header and
  focuses its first item when the controller is active.
* Focus: filter buttons, then every item button in reading order. Hints: A details, X obtained, Y pin.

### 3.5 Sets view (`UI/Views/Sets.lua`, tab `SETS`)

T0 (Dungeon Set 1) and T0.5 (Dungeon Set 2) for one class, plus the T0.5 upgrade questline.
Logic in `Logic/Sets.lua` (SPEC_LOGIC §9.1), data in `data/world/sets.json`.

```
 ◀ Druid ▶  [Alliance]   T0 5/8 · T0.5 2/8 · next: Just Compensation
┌ Wildheart (T0) ──────────────────────┐┌ T0.5 questline ───────────────────────────┐
│ HEAD  [■] Wildheart Cowl   Drop: …    ││ 1 Bracers                       [current] │
│ …                                      ││   hand in: [■] Wildheart Bracers         │
│ (2)…(8) set bonuses                    ││   reward:  [■] Feralheart Bracers (Healer)│
│ Feralheart (T0.5)                      ││   [x] A Supernatural Device   [Map]      │
│        Caster Healer Melee Tank        ││    >  The Ectoplasmic Distiller [Map]    │
│ HEAD   [■]    [■]    [■]   [■]         ││   [ ] …                                  │
│ …   bonuses                            ││ 2 Belt + Gloves …                        │
└────────────────────────────────────────┘└───────────────────────────────────────────┘
```

* Class selector (classes with sets; default = player class), faction toggle (default = player faction;
  quests differ per faction for each class turn-in). Sources are filtered once, by the selected faction
  ("Only obtainable by the other faction" when none is left).
* Left: T0 pieces with their source summary, then the T0.5 variant table (one column per role variant,
  the preferred role – from the active/selected build, `Sets:GetPreferredVariant` – highlighted); set
  bonuses of both sets behind "Set bonuses".
* Right: one header row per stage ("Stage i/4 · name", steps done/total, [x] / current). The stage of
  `Sets:GetChain().next` is open, the others collapsed but reachable; choices are kept across refreshes
  and the new stage opens when the chain advances. An open current stage shows the **next quest** first,
  then the **T0 pieces still missing** for the hand-in (name + source), then the **reward** (preferred
  version; "Show all versions" on demand), then the remaining steps. Step state `[x]` done / `[ ]` open /
  `[?]` completion unavailable (no quest ID, or the client gave no answer) – the "Next" tag is separate.
  "Questline complete" only when the chain exists and no step is left. A on a step shows its quest details
  (giver, zone, objective); tooltip as well; "Map" pins the quest giver via
  `Waypoints:LocationForActivity`. Completion stays automatic (alternate quest IDs, faction filter, one-of
  choices, later steps imply earlier ones); free-text requirements are never turned into counters.
* Summary line: owned T0 / T0.5 pieces and the next step of the chain.
* `SetsView:ShowCurrent(class, side)` (Journey's Tier 0.5 link) opens the tab at the current stage.
* Focus: selector, faction button, item buttons, Map buttons.

---

## 4. Loot browser (`UI/Views/LootBrowser.lua`) – AtlasLoot-style

Three columns:

1. **Category**: Dungeons, Raids, Quests (by zone), Crafting (by profession), Reputation (by faction),
   Vendors (by NPC / currency), World / Auction house, Custom (user-added items).
2. **Source**: e.g. instance → wings → bosses in kill order with "3 for you · 1 for alts" counters;
   profession → recipes; faction → standings.
3. **Items**: grid or list of ItemButtons with relevance (rank badges for the active build, alt badge
   with class icon), effort, drop chance, requirements status.

Filters (Selectors/toggles, all controller-friendly): "Only relevant to my builds" (default on),
"Include alts", "Browse class" (read-only lists of other classes), phase, "Hide other faction",
"Hide auction-house-only sources".
Crafting view shows recipe source + reagents with have/need. Reputation view shows the current standing
bar and items per standing. Instance view is the same data the toast uses (§9).

---

## 5. Journey view (`UI/Views/Journey.lua`)

Goal on opening: what to do next, what it earns and where to go. Empty sections are omitted.

**Left pane**
* **Next step card** (large): `Planner:GetNextSteps(6)[1]` – the level goal below 60, else the highest
  pin, else the best activity ("Pinned" tag for pins); subtitle ("3 items · Medium · ~4 runs"), item icons,
  route reasons, actions: Waypoint · Pin · Show in loot browser · Show in route + Mark done (route steps).
* **Up next**: the next two planner steps as list rows; "Show N more" reveals the rest.
* **Pinned goals**: one row per pin (A = go to it); reorder (Up / Down) and Remove appear under
  "Manage pins".
* Folded sections (collapsed by default, header shows the count): **Easy wins** (effort ≤ 2),
  **Preparation** (enchants, consumables), **Other builds** (progress bars of the other selected builds –
  the active build's weighted % and BiS count are in the window header).

**Right pane**
* No route for the active build → **Gear goals** (with a one-line note). With a route → **Route** by
  default and a **Gear goals** button beside it (session choice). No active build → the setup prompt.
* **Gear goals**: for the active build and phase, `Compat.SLOT_ORDER`, `Progress:GetSlotState`; one row
  per slot that is neither done nor covered and has a `nextUpgrade` (its real BIS / ALT / EASY rank, so the
  two-hand and dual-slot rules of Progress apply). Row: item button (A = item detail, X = obtained,
  Y = pin) + "Slot: item RANK" + one source summary with its first unmet requirement. A manual ownership
  change from a row shows "Marked … as obtained/missing" with **Undo** (restores the previous manual value)
  even though the row disappears. "No list for this phase yet" (no entries) is distinct from "Every slot
  is done or covered". No completion flag of its own, no percentage.
* **Route**: authored order, nested groups collapsible; bar "Required steps d/t · p %"
  (`Routes:GetProgress`, independent of filters and collapse). **Hide done** / **Show all** filter: done
  steps hidden, groups without visible steps hidden, ancestors of visible steps kept.
  Rows (§5.1) show state, name and one supporting line; a manual override is marked "set manually" with an
  **Auto** button (`Routes:SetManual(key, nil)`). The Tier 0.5 group has a **Sets** button that opens the
  current stage of the questline in the Sets tab (class of the active build, character's faction).
* Every row has a tooltip (mouse-over; controller focus shows it too) built from `Routes:Explain`:
  *Why this step* (note, rewards on your lists with rank/build/slot and ✓ when owned, "needed first for",
  "unlocks access to", "leads to the quest", how to farm, "part of" the shared route), *Quest* (level range,
  group size, faction-only, quest note, prerequisites, detection) and *Where it starts* (quest giver, zone,
  coordinates – or which of them the data does not have yet).
* **Up next / pinned route steps**: A selects the Route, expands the step's groups, keeps it visible under
  "Hide done", scrolls to it and focuses it – without ticking it.

### 5.1 List rows (`UI/Widgets/Builder.lua`)

Quiet list style: no button chrome, ≥ 32 px high, faint hover, the FocusManager ring for focus, a
wrapping title and one supporting line; action buttons (Map, Auto, Sets, Up/Down/Remove) keep the button
style. Full details stay in the tooltip.

| Row | At a glance | A / left-click | X / right-click | Y |
| --- | --- | --- | --- | --- |
| Route quest | state, quest, reward · first unmet prerequisite or giver – zone; reward item icon | tick / untick | map pin (only with valid coordinates) | pin |
| Route group | ± indicator, name, required steps done/total | expand / collapse | – | – |
| Gear goal | slot, item, rank, one source + first blocker | item detail | obtained | pin |
| Set quest | state, quest, giver or objective; "Next" tag | quest details | map pin (valid coordinates) | – |

Right-click never falls through to the primary action. The builder clears every row field, callback,
label geometry and open tooltip when a pooled widget is reused, keeps the controller focus on the same
logical key (`bjKey`) across a refresh and moves it to the nearest visible widget when that key is gone.
Hints name the actual actions of the focused row.

---

## 6. Tracker view (`UI/Views/Tracker.lua`)

* **Shopping list**: aggregated reagents of missing crafted items in the selected builds (+ pinned
  goals); columns need / have (bags + bank) / missing; reagent source if known; "only pinned" toggle.
* **Reputation**: factions relevant to missing items: bar current → target standing, "how to farm"
  text, repeatables (e.g. "8 beads = 150 rep").
* **Currencies**: Reals have / needed (sum of missing vendor items), gold costs.
* **Weekly checklist**: data-driven list (raids "3/8 bosses", weekly quest, manual tasks) with reset
  countdown.

---

## 7. Item detail (`UI/Views/ItemDetail.lua`)

Panel sliding over the right half of the main window (B closes):

* Icon, name (quality colour), slot, item level, bind type, "data not verified" badge.
* **Used by**: builds/phases/slots/ranks for this character and alts (class-coloured names).
* **Sources** sorted by effort: type icon + text (instance – boss [wing], quest name + zone + giver +
  group size, craft profession/skill + recipe source + reagents have/need, vendor NPC + cost +
  reputation requirement, world/AH), requirement status (✓/✗ with current values), effort pips + reasons,
  drop chance + expected runs.
* Actions: Pin · Mark obtained / not obtained · Waypoint (giver / vendor / entrance) · Link to chat ·
  Dressing room · Set as my BIS/ALT/EASY for this slot (custom list) · Open in loot browser.

---

## 8. Onboarding (`UI/Onboarding.lua`)

Wizard (own frame, fully controller-navigable, ≤ 6 steps):

1. **Welcome** – one paragraph, "Skip" possible (then defaults apply).
2. **Builds** – class is fixed to the character's class (icon + name). Build cards with role icons and
   multi-select checkboxes; pre-checked by `Builds:DetectDefault()`. Zero builds allowed ("browse
   only" – Journey then asks to pick a build).
3. **Dual spec** (only if ≥ 2 builds selected): link talent group 1 / 2 to builds.
4. **Phase** – Pre-raid / Raid phase 1 (default Pre-raid).
5. **Preferences** – popups (mode), minimap button, tooltip lines, controller hints (auto).
6. **Controller extras** (only if a gamepad is active): "Create a /bis macro" (`CreateMacro`, out of
   combat, if a slot is free) + hint where to bind the toggle key.

Shown automatically on the first login of a character (`char.onboarded == false`), delayed ~5 s, never
in combat or inside an instance (then a one-line chat hint + minimap button pulse instead).
"Run setup again" in Settings.

---

## 9. Toast popups (`UI/Toast.lua`)

```
┌ Stratholme · Next: Baron Rivendare ───────── 📌 ✕ ┐
│ For you:  [★ Robes of the Exalted] [◇ Tunic …]       │
│ Alts:     Tankadin ◇ [..]   Holybro ⚑ [..]            │
│ ◀ prev boss        Details        next boss ▶          │
└────────────────────────────────────────────────────────┘
```

* Triggers: `BJ_INSTANCE_ENTERED` (instance summary: bosses with relevant items) and `BJ_NEXT_BOSS`.
* ≤ 6 item icons for the current character, ≤ 4 for alts (+ "n more"), alt names class-coloured.
* Auto-hide after `popups.duration` (0 = stay) unless pinned, hovered or focused. Movable; position saved.
* Right-clicking the minimap inside a known instance manually reopens the summary (or the no-loot toast),
  pinned by default, silent, and queued during combat. Manual reopening uses a window even in CHAT/OFF;
  an explicit reopen takes priority over queued automatic popups.
* Combat: queue while `InCombatLockdown()` / after `BJ_ENCOUNTER_STARTED`, flush on `PLAYER_REGEN_ENABLED`.
* Modes: TOAST (default), MODAL (larger centre window until closed), CHAT (item links in chat), OFF.
* Controller: the toast never steals gamepad input. The binding "Show loot of current instance" focuses
  and reopens the pinned summary: D-pad = spatial loot focus, LB/RB = boss stepper,
  A = details, B = close, X = pin/unpin, Y = summary, right stick = scroll boss counts.
  The manual summary displays per-boss counts without hover.
* "Nothing on your lists here" small toast once per run (setting).
* Optional "Post my needs to party" button (never automatic, out of combat).

---

## 10. Minimap, DataBroker, Addon Compartment (`UI/Minimap.lua`)

* Icon: `Theme.textures.ICON` = `Interface\Icons\INV_Misc_Map_01` (a parchment map – "journey"), the same
  in the TOC `IconTexture`, the window title and the onboarding macro (maintainer feedback 2026-12-10).
* LibDataBroker object `"BisJourney"` (type `data source`): icon, `text = Planner:GetBrokerText()`,
  `OnClick` (left: toggle window, right: reopen instance summary inside a known instance or Journey/next
  step elsewhere, shift-left: settings), `OnTooltipShow`
  (progress per selected build + next 3 steps).
* `LibDBIcon:Register("BisJourney", obj, ns.db.global.minimap)`; hide/show from Settings.
* Fallback if the libraries are missing: built-in draggable minimap button.
* Addon Compartment: TOC `AddonCompartmentFunc*` → functions in `Core/Commands.lua`.

---

## 11. Item tooltips (`UI/Tooltip.lua`)

Lines appended to any item tooltip (bags, loot, chat links, vendors, our UI):

```
BiS Journey
★ BiS · Restoration (Hands)              ✓ obtained
◇ Alt · Elemental (Hands)
Also: Tankadin ◇ Protection · Holybro ⚑ Holy (+1)
```

* `Compat.AddItemTooltipPostCall` (TooltipDataProcessor, fallback OnTooltipSetItem). Guard
  `tooltip:IsForbidden()` and secret values. Respect settings (enabled, show alts, show rank).
* Data from `Progress:WhoNeeds` + resolved builds; cache per item id until `BJ_PROGRESS_CHANGED`.

---

## 12. Loot highlight (`UI/LootHighlight.lua`)

* `LOOT_OPENED`/`LOOT_READY`: iterate `GetNumLootItems()`, `GetLootSlotLink(i)` → item id →
  `WhoNeeds`. Relevant → glow on the loot button (find frames defensively, pcall – retail LootFrame uses
  a ScrollBox) + chat line with link and who needs it + sound for BIS.
* `START_LOOT_ROLL(rollId)`: `GetLootRollItemLink(rollId)` → highlight the group loot frame + chat line
  (+ optional vibration).
* Threshold `loot.minRank` (default ALT). If frames cannot be found: chat alert only. **Never auto-roll.**

---

## 13. Waypoints (`UI/Waypoints.lua`)

`Waypoints:Set(mapPoint, title)`: TomTom (`TomTom:AddWaypoint(uiMapId, x, y, { title=, from="BiS Journey",
persistent=false })`) if loaded and provider allows → else Blizzard user waypoint
(`C_Map.CanSetUserWaypointOnMap`, `C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(...))`,
`C_SuperTrack.SetSuperTrackedUserWaypoint(true)`) → else chat "Zone 43.2, 84.1".
Missing coordinates → button disabled with tooltip "No coordinates in the data yet" (route checklist: no
Map button; the row tooltip says which part of the location is missing).
Locations: vendor NPC, quest giver (`Waypoints:LocationForRouteStep` for QUEST route steps), instance
entrance. A point with `x`/`y` but `uiMapId = null` is placed on the map whose localized name equals its
`zone` (`Compat.FindMapIdByName`; the quest's `zone` stands in when the giver has none); no match → no pin.

---

## 14. Settings (`UI/Views/Settings.lua`)

In-window tab (controller-navigable) with sections:

* General: minimap button, window style, window scale, **background opacity** (slider 40–100 % in steps of
  5, live value, Reset; only the main window background – text, borders, icons, focus ring, tooltips and
  popups keep their opacity; the skin's alpha is multiplied: Classic 0.95, Modern 0.92 at 100 %; dragging
  previews, release / left-right commits), 3D model, show alternatives, show pending entries, show
  "unverified" badges.
* Popups: mode, on instance entry, before each boss, include alts, duration, sound, show all bosses.
* Tooltip & loot: tooltip lines, alts in tooltip, loot highlight, loot threshold, chat alerts.
* Controller: mode (Auto / Native / ConsolePort / Off), glyph style, hint bar, vibration.
* Planner: max pinned goals, active vs. other build weight (advanced).
* Data: data version, counts (builds by status, items, pending, unverified), **invalid item IDs found
  in this client**, run setup again, reset this character, remove stale characters, export / import.

Also register a category in the Blizzard Settings panel (`Compat.RegisterSettingsCategory`) with an
"Open BiS Journey settings" button and the most important toggles.

---

## 15. Gamepad detection & mapping (`Input/Gamepad.lua`)

* State: `enabled = Compat.IsGamePadEnabled()`; `active` from `GAME_PAD_ACTIVE_CHANGED(isActive)`
  (last input device was the gamepad); connection events `GAME_PAD_CONNECTED/DISCONNECTED`.
* `controller.mode`: AUTO (focus visuals + hint bar while `active`), NATIVE (always), CONSOLEPORT
  (bridge §18 if ConsolePort is loaded, else NATIVE), OFF. Fire `BJ_CONTROLLER_MODE_CHANGED`.
* Detect the native Forever Beta UI separately via InputUtil.IsGamepadUIEnabled. Observe the active
  Blizzard FrameControlsManager frame read-only and yield capture while it is visible; never mutate
  the native secure binding stack. AUTO prefers the native route when the Beta is enabled.
* Only the foremost attached BiS Journey root (main window, onboarding, selector, confirmation, export
  or focused toast) can own raw input. While that mode is active: `frame:EnableGamePadButton(true)` (+ `EnableGamePadStick` if present),
  `OnGamePadButtonDown` → `FocusManager:HandleButton(button)`, `OnGamePadStick` → navigation/scroll.
  All calls existence-checked and pcall-guarded; change input/propagation settings only out of combat
  (fallback: `SetPropagateKeyboardInput`). While our window is open it behaves like a Blizzard menu
  and consumes navigation buttons; `PADSYSTEM`/`PADSOCIAL` are never handled by addon navigation.
  Hide captured addon windows on combat start; release capture on close, restore the previous root on
  modal close. Right-stick scrolling repeats while held and stops on neutral, context change or release.
* Default mapping:

| Button | Action |
|---|---|
| D-pad / left stick | move focus (repeat: 0.35 s delay, 0.08 s rate) |
| A (`PAD1`) | activate / open detail |
| B (`PAD2`) | back / close context / close window |
| X (`PAD3`) | toggle obtained (item) / secondary action |
| Y (`PAD4`) | pin goal / tertiary action |
| LB / RB | previous / next tab |
| LT / RT | previous / next build (or page in lists) |
| right stick | scroll current list |
| Menu / Start (`PADFORWARD`) | Settings tab |
| View / Back (`PADBACK`) | toggle hint bar / help overlay |

* Vibration (`controller.vibration`): short low rumble on a BIS loot alert.

---

## 16. Focus manager (`Input/FocusManager.lua`)

* `FocusManager:Register(widget, opts)` with `opts = { context, onActivate, onSecondary, onTertiary,
  tooltip, neighbors = { up, down, left, right }, group }`; `Unregister(widget)`.
* **Context stack**: main window → tab content; onboarding; selector popup; item detail; toast. B pops
  the top context (or closes the window at the root). Remember last focus per tab/context.
* **Spatial navigation**: candidates = visible, enabled widgets of the current context; for direction d
  compute centres (`GetCenter() × GetEffectiveScale()`); choose the candidate with positive delta along
  d minimizing `primaryDelta + 2 × secondaryDelta`; explicit `neighbors` override; no wrap-around by
  default; scroll lists scroll when focus leaves the visible range.
* Visual: animated glow border parented to the focused widget, shown only when the controller mode is
  active; tooltip for the focused widget after 0.2 s. Mouse movement/clicks hide the focus visuals in
  AUTO mode.
* Default focus per view (`view:GetDefaultFocus()`), e.g. Paperdoll → first slot's BIS, Journey → next
  step card.
* Unit-testable core: the navigation math is a pure function (`FocusManager.PickNeighbor(rects, from,
  dir)`) with busted tests.

---

## 17. Hint bar & glyphs (`UI/Widgets/HintBar.lua`)

* Bottom bar with up to 6 hints from the current context: `view:GetHints(focused)` →
  `{ {button="PAD1", label=L["DETAILS"]}, ... }`.
* Glyphs: try Blizzard gamepad atlases (validate with `C_Texture.GetAtlasInfo`), else text labels
  ("[A]", "[✕]"). Style: AUTO (client setting if detectable) / Xbox / PlayStation / text.
* Hidden in mouse mode (AUTO) – the footer then shows the data version / status line.

---

## 18. ConsolePort integration (`Input/ConsolePort.lua`)

* If ConsolePort is loaded and mode is CONSOLEPORT or AUTO with no native Beta interface: register our top-level frames with its
  interface cursor (check the available API at runtime, e.g. `ConsolePort.AddInterfaceCursorFrame`;
  versions differ – existence checks only, never hard errors) and disable native focus handling while
  ConsolePort's cursor is active to avoid double input; rejected registration falls back to native capture.
* Our buttons are standard `Button`s with `OnClick` and `OnEnter` tooltips, so ConsolePort can click
  and hover them.

---

## 19. Theme & visual style (`UI/Theme.lua`)

* Blizzard-like frame chrome; compact custom content area.
* **Skins** (`ui.skin`, Settings → General → Window style, also in the Blizzard settings panel):
  `CLASSIC` (default) – fantasy look: `UI-DialogBox-Border` stone/gold frame on the dark dialog
  background, dark carved header strip with a gold line, gold-rimmed icon frame, red buttons with gold rims,
  bronze tabs (active tab gold), gold-rimmed leather panels/popups, quest-title font for titles and section
  headers, textured status bars; `MODERN` – the flat dark look (thin grey tooltip border).
  Stock client textures only, no custom art. Chrome asks for a *role* (`Theme.ApplyBackdrop(frame, "WINDOW" |
  "PANEL" | "POPUP" | "BUTTON" | "TAB" | "TAB_ACTIVE")`, `Theme.RoleFontString(parent, "TITLE" | "HEADER")`,
  `Theme.SkinStatusBar(bar)`); the skin maps roles to backdrops/fonts. Switching is live:
  `Theme.RefreshSkin()` restyles every registered element and fires `BJ_SKIN_CHANGED` (main window
  re-applies insets, header strip, icon frame, tab colours). Font objects are used only if the client has
  them (fallback `GameFontNormalLarge`). Design preview: the "BiS Journey – fantasy UI preview" canvas.
* Colours: BIS gold `(1.00, 0.82, 0.00)`, ALT silver `(0.75, 0.80, 0.88)`, EASY green
  `(0.40, 0.90, 0.40)`, pending grey `(0.5, 0.5, 0.5)`, owned ✓ green, missing dim; effort tiers 1→5
  green → yellow → orange → red → purple; class colours from `RAID_CLASS_COLORS`; quality colours from
  `ITEM_QUALITY_COLORS`/`C_Item.GetItemQualityColor`.
* Fonts: Blizzard font objects (`GameFontNormal`, `GameFontHighlightSmall`, …) so the client's font
  scaling applies.
* Spacing constants (padding 8, row height 40, icon 37) in one table.

---

## 20. Localization

* `Locales/enUS.lua` defines every key; `Locales/deDE.lua` overrides all of them (German is a primary
  language – keep it complete). Missing keys fall back to the key itself → visible in testing.
* Data texts: `Util.Loc(localizedString)` (client locale → enUS).
* Numbers/dates: `FormatLargeNumber`/`SecondsToTime` when available.
