# WoW Forever – client & addon API notes

Research snapshot from 2026-12-09. Almost everything here comes from community sources (guides, addon
pull requests, fan wikis), **not** from official Blizzard API documentation. Treat it as a hypothesis
and confirm it with the in-game checklist at the end (milestone **M0**). Update this file with what you
find; the code must follow the verified results.

## 1. Client identity

| Fact | Value | Confidence |
|---|---|---|
| Interface number (`## Interface:`) | **16001** (patch 1.60.1) | high – several independent sources |
| Internal codename | **Camelot** | high |
| Client folder | `World of Warcraft/_forever_/` (product `wowf`) | medium |
| TOC suffixes the client reads | `AddonName_Forever.toc`, `AddonName_Camelot.toc` (preferred over the base `.toc` if present) | medium – "Camelot may become Forever later" |
| `WOW_PROJECT_ID` | reportedly **18** = `WOW_PROJECT_CAMELOT` on live builds (early beta returned 1 = mainline) | low/medium – check against the named constant, never a literal |
| API family | **modern retail (Mainline) API and UI**, classic-range build number | high |
| Addon restrictions | **Midnight (12.x) rules carry over**: "secret values", aura containers (12.1.0) | high – stated by Blizzard via Wowhead coverage |

Consequences for BiS Journey:

* One base TOC `BisJourney.toc` with `## Interface: 16001` is enough. Add `_Forever.toc` only if the base
  TOC turns out not to load.
* Use retail-style namespaced APIs (`C_Item`, `C_Container`, `C_AddOns`, `C_QuestLog`, `C_CurrencyInfo`,
  `C_Reputation`, `C_Map`, `C_SuperTrack`, `Settings`, `TooltipDataProcessor`, `MenuUtil`) **through
  `Core/Compat.lua`**, with legacy fallbacks, because Forever mixes classic gameplay with retail UI.
* Classic gameplay details still apply: classic talent trees (3 tabs), relic slot for totems/librams/idols
  (inventory slot 18 "ranged"), classic professions, classic reputation standings.

## 2. Secret values – what it means for this addon

In Midnight-rule clients some API results are **secret values**: opaque objects that cannot be compared,
concatenated, used as table keys or converted to numbers in addon code without a Lua error.
`issecretvalue(v)` tests for them.

Reported to be **secret inside instances** (independent of combat): **creature unit names, GUIDs and IDs**
(`UnitGUID`, `UnitName` on NPC units, therefore also NPC IDs parsed from GUIDs). Other combat information
(health, auras, casts) is restricted in combat.

Design rules (binding for the implementation):

1. **Never identify bosses via unit GUID/name/nameplate inside instances.** BigWigs had exactly this bug
   (secret GUIDs reaching `GetCreatureID`).
2. Detect instance context via `GetInstanceInfo()` (8th return = instanceID), boss progression via
   `ENCOUNTER_START` / `ENCOUNTER_END` / `BOSS_KILL` encounter IDs, approach via `GetSubZoneText()` and
   `C_Map.GetBestMapForUnit("player")` floor changes. Guard **every** value with `ns.Compat.IsSecret()`
   before comparing or storing it, and degrade gracefully (manual boss stepper in the toast).
3. Unit GUID based detection is allowed **only outside instances** (open-world rares) and only after an
   `IsSecret` check.
4. Do UI work outside combat where possible (queue toasts until `PLAYER_REGEN_ENABLED`). Our frames are
   non-secure, so showing them in combat is allowed, but never create/modify secure frames in combat.
5. Item APIs (item IDs, links, tooltips for items) are not expected to be secret, but tooltip data hooks
   must still guard against forbidden tooltips and secret fields.

## 3. Controller support

* Blizzard ships **native gamepad support in WoW Forever, labelled beta** (some outlets say alpha):
  XInput controllers, Xbox and PlayStation glyphs, a dedicated gamepad UI that is on by default
  (Options → Gameplay → Gamepad). Some menus still need a mouse.
* Retail gamepad API (since 9.0.1) that addons can use:
  * `C_GamePad.IsEnabled()`, `C_GamePad.GetActiveDeviceID()`, `C_GamePad.SetVibration(type, intensity)` …
  * events `GAME_PAD_ACTIVE_CHANGED (isActive)`, `GAME_PAD_CONNECTED`, `GAME_PAD_DISCONNECTED`,
    `GAME_PAD_CONFIGS_CHANGED`
  * `Frame:EnableGamePadButton(enable)`, `Frame:EnableGamePadStick(enable)` and the scripts
    `OnGamePadButtonDown(self, button)`, `OnGamePadButtonUp`, `OnGamePadStick(self, stick, x, y, len)`.
    Input goes to the **top-most frame enabled for gamepad input**.
  * Button names: `PAD1` (A/Cross), `PAD2` (B/Circle), `PAD3` (X/Square), `PAD4` (Y/Triangle),
    `PADLSHOULDER`, `PADRSHOULDER`, `PADLTRIGGER`, `PADRTRIGGER`, `PADDUP`, `PADDDOWN`, `PADDLEFT`,
    `PADDRIGHT`, `PADLSTICK`, `PADRSTICK`, `PADBACK`, `PADFORWARD`, `PADSOCIAL`, `PADSYSTEM` (check
    `/dump` output in game).
* A Forever addon PR (Rummage 1.14.0) reports `EnableGamePadButton`, `C_GamePad.IsEnabled` and the
  `GAME_PAD_*` events as present, but `OnGamePadButtonDown` and a gamepad-specific propagation flag as
  "undocumented"; it fell back to `SetPropagateKeyboardInput` and only changed propagation out of combat.
  → Verify in game; wrap every call in `pcall`/existence checks (see SPEC_UI_AND_INPUT.md §15).
* Key bindings defined in `Bindings.xml` appear under Options → Keybindings → AddOns and can be bound to
  gamepad buttons/combos by the player.
* ConsolePort (third-party) may also be used by players; integrate optionally (SPEC_UI_AND_INPUT.md §18).

## 4. Game content facts relevant to the data model

* Live since **2026-11-04**. Raid tier 1 opened **2026-12-09** (community sources): **Barrow Deeps**
  (German: Tiefengrabhügel, 10 players), **Hyjal Summit** (Gipfel des Hyjal, 20 players, 13 bosses,
  final boss possibly "The Wild King"), **Onyxia's Lair** (40).
* Reputation: **Guardians of Hyjal** (Wächter des Hyjal) – crafted tier patterns sold by Aisarra
  Nightmeadow; **The Watchers** – gates a ring vendor (most likely the maintainer's "Die Behüter");
  plus Argent Dawn, Timbermaw Hold, Kirin Tor, a furbolg faction ("Baumrindenfurbolgs", English name unknown).
* **Tarnished Undermine Real** ("Reals"): currency dropping in endgame dungeons, spent at **Pix Xizzix**
  (goblin, Booty Bay), who also hands out a **weekly dungeon quest** paying gold. Whether Reals are a
  currency (`C_CurrencyInfo`) or an item is unknown → `kind: "UNKNOWN"` in `data/world/currencies.json`.
* **Legacy system**: account-wide, achievement-like challenges award Legacy points; per-character spend
  cap (16 at launch per one source, 25 per tree per another); resets at class trainer.
* New dungeons referenced in planning notes: Alcaz Prison, Krol'dok Stronghold, Blackmaw Hold,
  Shaper's Terrace, City of Dalaran (dungeon).

## 5. In-game verification checklist (milestone M0)

Run these in the WoW Forever client and record the results in this file (section 6):

```
/dump (select(4, GetBuildInfo()))                 -- expect 16001
/dump GetBuildInfo()
/dump WOW_PROJECT_ID, WOW_PROJECT_CAMELOT, WOW_PROJECT_FOREVER, WOW_PROJECT_MAINLINE
/dump issecretvalue ~= nil
/dump C_GamePad and C_GamePad.IsEnabled()
/dump C_AddOns ~= nil, C_Item ~= nil, C_Container ~= nil, C_Reputation ~= nil, C_CurrencyInfo ~= nil
/dump TooltipDataProcessor ~= nil, Settings ~= nil, MenuUtil ~= nil
/dump GetTalentTabInfo ~= nil, GetSpecialization ~= nil, GetActiveTalentGroup ~= nil
/dump C_SpecializationInfo.GetSpecializationInfo(1)   -- 7th value = points spent in tab 1
/dump C_Bank.FetchPurchasedBankTabIDs(Enum.BankType.Character), Enum.BagIndex.CharacterBankTab_1
                                                   -- at the bank: put a list item in the highest tab, close, /bis
/dump GetProfessions ~= nil, GetSkillLineInfo ~= nil
/dump INVSLOT_RANGED, GetInventoryItemID("player", 18)   -- relic/totem slot
/dump GetInstanceInfo()                            -- inside BRD/Strat/...: note the 8th value (instanceID)
/dump C_Map.GetBestMapForUnit("player"), GetSubZoneText()
/dump C_Map.GetMapChildrenInfo ~= nil, C_Map.GetFallbackWorldMapID and C_Map.GetFallbackWorldMapID()
/dump BisJourney.Compat.FindMapIdByName(GetZoneText())   -- expect the current zone's uiMapID (route "Map" pins)
/dump UnitGUID("target"), issecretvalue(UnitGUID("target"))   -- target a boss inside an instance
/dump C_Item.GetItemInfoInstant(252561)            -- Living Crown: equipLoc, icon
/dump C_CurrencyInfo.GetCurrencyInfo(<id>)         -- find the Reals currency id, or C_Item.GetItemCount(<itemId>, true)
/etrace                                            -- watch ENCOUNTER_START/ENCOUNTER_END payloads on a boss pull
```

Also check: does the addon list show BiS Journey as up to date (not "out of date")? Does the Addon
Compartment (minimap addon menu) exist? Does `/bis` print the status line? Does a key binding under
AddOns → BiS Journey accept a gamepad button? Do the minimap button, the addon list and the compartment
show the map icon (`INV_Misc_Map_01`, not a green square)? Journey → route checklist: does hovering a quest
row show the explanation tooltip, and does "Map" / right-click on a row with coordinates put a Blizzard map
pin with the super-track arrow? (The shipped Resto Shaman route has no quest-giver or entrance coordinates
yet, so no row shows "Map" until the data gains them.)
Window style (Settings → General → Window style, default Classic): does the main window show the
gold/stone dialog border (`Interface\DialogFrame\UI-DialogBox-Border`) on the dark dialog background, red
buttons and tabs with gold rims, the quest-title font (`QuestTitleFont`) for the title, and the textured
progress bar (`Interface\TargetingFrame\UI-StatusBar`) – no green squares? Does switching to Modern and back
restyle the open window without /reload?
Small screens (Steam Deck 1280×800 or a large UI scale, `/console uiScale 1.15`): does the main window scale
down and stay fully on screen (also with Settings → window scale 1.4)? Do selector lists near the bottom open
upwards, and does nothing (loot class filter, paperdoll "+N" buttons, hint bar) draw outside the window?

## 6. Verified results

| Date | Build | Check | Result |
|---|---|---|---|
| | | | |

## Sources

* Interface 16001 / `_Camelot.toc`: community addon guides and PRs, e.g.
  [DeModal PR #50](https://github.com/nezroy/DeModal/pull/50),
  [AdventureGuideClassic PR #47](https://github.com/fooxytv/AdventureGuideClassic/pull/47),
  [wowlua PR #100](https://github.com/DomenikIrrgang/wowlua/pull/100),
  [Warcraft Wiki – TOC format](https://warcraft.wiki.gg/wiki/TOC_format)
* Midnight addon restrictions in Forever:
  [Wowhead – WoW: Forever will have addon changes from Midnight](https://www.wowhead.com/news/wow-forever-will-have-addon-changes-from-midnight-382921),
  [wowforeverguides – addon patterns](https://wowforeverguides.com/addons/patterns),
  [wowforevertierlist – addon restrictions](https://wowforevertierlist.com/addons/restrictions)
* Secret GUIDs in instances:
  [Warcraft Wiki – Patch 12.0.0 API changes](https://warcraft.wiki.gg/wiki/Patch_12.0.0/Planned_API_changes),
  [BigWigs issue #2808](https://github.com/BigWigsMods/BigWigs/issues/2808),
  [wow-secret-lint](https://github.com/Booyaka101/wow-secret-lint),
  [adventure-guide-forever PR #167](https://github.com/cjber/adventure-guide-forever/pull/167)
* Gamepad: [Blizzard – Explore WoW: Forever with a Gamepad](https://worldofwarcraft.blizzard.com/en-us/news/24316974/explore-wow-forever-with-a-gamepad),
  [Warcraft Tavern – controller guide](https://www.warcrafttavern.com/forever/guides/controller/),
  [Warcraft Wiki – C_GamePad.IsEnabled](https://warcraft.wiki.gg/wiki/API:C_GamePad.IsEnabled),
  [Wowpedia – Frame:EnableGamePadButton](https://wowpedia.fandom.com/wiki/API_Frame_EnableGamePadButton),
  [Rummage PR #20 (Forever controller navigation)](https://github.com/SeanShaffer88/Rummage/pull/20)
* Content: [Hyjal Summit (mmonster)](https://mmonster.co/wow-forever/guides/raids/hyjal-summit),
  [Guardians of Hyjal reputation (conquestcapped)](https://conquestcapped.com/guides/wow-forever/wow-forever-guardians-of-hyjal-reputation/),
  [Barrow Deeps / Tiefengrabhügel (expcarry, de)](https://expcarry.com/de/wow-forever-barrow-deeps-raid-guiden),
  [Pix Xizzix (Warcraft Wiki)](https://warcraft.wiki.gg/wiki/Pix_Xizzix),
  [Weekly quest (conquestcapped, de)](https://conquestcapped.com/guides/de/wow-forever/wow-forever-weekly-quest/),
  [Legacy system (Icy Veins)](https://www.icy-veins.com/wow-forever/legacy-system),
  [WoW Forever is live (Warcraft Tavern)](https://www.warcrafttavern.com/forever/news/world-of-warcraft-forever-is-now-live/)
