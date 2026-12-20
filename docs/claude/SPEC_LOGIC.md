# BiS Journey – Logic & Data Specification

Companion to `IMPLEMENTATION_PLAN.md`. Describes everything below the UI: runtime data access,
compatibility layer, SavedVariables, builds, inventory, progress, effort, planner, routes, weekly
checklist, instance tracking, export/import, item cache and tests.

Conventions: `ns` is the addon namespace (`local _, ns = ...`). Modules are created with
`ns:NewModule(name)` and receive `OnInitialize` (ADDON_LOADED, SavedVariables ready) and `OnEnable`
(PLAYER_LOGIN). Modules communicate through the internal message bus (`ns:Fire`, `ns:On`) – see §15.
**Logic modules never create frames at file load** and call WoW APIs only through `ns.Compat`, so they
can be unit-tested with mocks.

---

## 1. Runtime data model and `DataAPI`

### 1.1 Generated tables (`BisJourney/Data/Generated/*.lua`, produced by `tools/build_data.py`)

```lua
ns.Data = {
  version      = "b9b53d32c644",              -- hash of all data/*.json (shown in /bis version)
  Classes      = { SHAMAN = { classId = 7, name = {enUS=..., deDE=...}, armor = "MAIL", builds = {"SHAMAN_ELEMENTAL", ...} }, ... },
  ClassOrder   = { "WARRIOR", "PALADIN", ... },
  Phases       = { PRERAID = { order = 10, name = {...}, instances = {...}, available = true }, RAID_P1 = {...} },
  PhaseOrder   = { "PRERAID", "RAID_P1" },
  Instances    = { STRATHOLME = { instanceId = 329, type = "DUNGEON", size = 5, name = {...}, wings = {...},
                                  bosses = { {key="BALNAZZAR", order=50, wing="LIVING", encounterId=nil, ...}, ... } } },
  Quests       = { IN_DREAMS = { questId = nil, name = {...}, groupSize = 5, ... } },
  Npcs         = { PIX_XIZZIX = { npcId = nil, kind = "VENDOR", location = { uiMapId=nil, x=nil, y=nil, zone={...} } } },
  Factions     = { ARGENT_DAWN = { factionId = 529, ... } },
  Currencies   = { GOLD = {kind="GOLD"}, REALS = { kind = "UNKNOWN", currencyId = nil, itemId = nil } },
  Weekly       = { WEEKLY_PIX_DUNGEON = { kind = "QUEST", quest = "PIX_WEEKLY_DUNGEON", ... } },
  WeeklyOrder  = { ... },
  Routes       = { ONYXIA_ATTUNEMENT = { steps = {...} }, TIER_05_QUESTLINE = {...} },
  Sets         = { T05_DRUID = { class = "DRUID", tier = "T05", itemSetId = 1667, name = {...},
                                 variants = {"CASTER","HEALER","MELEE","TANK"}, upgradeOf = "T0_DRUID",
                                 pieces = { {slot="HEAD", items={...}}, ... }, bonuses = {...},
                                 turnIns = { {stage="BRACERS", quests={ALLIANCE="T05_EP_DRUID_A", HORDE=...}} } } },
  SetOrder     = { "T0_DRUID", "T05_DRUID", ... },
  SetChain     = { {key="BRACERS", slots={"WRIST"}, steps={ {quests={...}, anyOf=false}, {turnIn=true} }}, ... },
  Items        = { [252561] = { equipLoc = "INVTYPE_HEAD", name = {...}, sources = {...}, verified = false } },
  Builds       = { SHAMAN_RESTORATION = { class = "SHAMAN", role = "HEALER", status = "DRAFT", talentTab = 3,
                                          phases = { PRERAID = { slots = { HEAD = { {item=252561, rank="BIS"}, ... } },
                                                                 pending = { ... } } },
                                          route = {...}, enchants = {...} } },
}
```

Shapes mirror `data/schema/*.schema.json` 1:1 (minus `$schema`, `null` values are omitted, record lists
with `key` become maps keyed by `key`, items are keyed by numeric id). **Never mutate `ns.Data`.**

### 1.2 DataAPI (`Data/DataAPI.lua`)

All other modules read data **only** through this API.

| Function | Returns |
|---|---|
| `GetItem(id)` | item record or nil |
| `GetItemDisplayName(id)` | client name (via ItemCache) → data name (`Util.Loc`) → `"item:"..id` |
| `GetClass(classKey)`, `GetClassByFile(classFile)` | class record |
| `GetBuild(key)` | raw build record (use `Builds:Resolve` for logic) |
| `GetBuildsForClass(classKey)` | ordered list of build keys |
| `GetPhase(key)`, `GetPhases()` | phase record / ordered list |
| `GetInstance(key)`, `GetInstanceByInstanceId(id)` | instance record |
| `GetBoss(instanceKey, bossKey)`, `GetBossByEncounterId(encId)` | boss record (+ instance key) |
| `GetQuest(key)`, `GetNpc(key)`, `GetFaction(key)`, `GetCurrency(key)`, `GetRoute(key)`, `GetWeekly()` | records |
| `GetSources(itemId)` | list of normalized sources (§1.3) |
| `GetItemsForBoss(instanceKey, bossKey)` | item ids (bossKey `nil` = trash) |
| `GetItemsForInstance(instanceKey)` | `{ [bossKey or "_TRASH"] = {ids} }` |
| `GetItemsForQuest(questKey)`, `GetItemsForNpc(npcKey)`, `GetItemsForFaction(factionKey)`, `GetItemsForProfession(prof)` | id lists |
| `GetReagentUsers(reagentId)` | crafted item ids using this reagent |
| `GetItemsRequiringQuest(questKey)` | item ids whose source (or recipe source) has `requires.quest = questKey` |
| `GetQuestFollowUps(questKey)` | quest keys listing `questKey` in `prereqs` (next quests of a chain), sorted |
| `GetInstancesUnlockedBy(questKey)` | instance keys whose `attunement` is `questKey`, sorted |
| `GetQuestIds(key)` | `{questId, altQuestIds...}` (either ID counts as completed) |
| `GetSet(key)`, `GetSets(classKey?)`, `GetClassSet(classKey, tier)` | set record(s) (`tier` = `"T0"` / `"T05"`) |
| `GetSetChain()` | the T0.5 chain stages |
| `GetSetForItem(itemId)` | `setKey, slot, variantIndex` or nil (set pieces are tracked by the inventory scan) |
| `GetBuildUsage(itemId)` | `{ {build=, phase=, slot=, rank=}, ... }` from **base data** (custom lists are added by `Builds`) |

Indexes are built **once** in `DataAPI:OnInitialize` (single pass over items and builds), then
`ns:Fire("BJ_DATA_INDEXED")`. Target: < 50 ms with the full library.

### 1.3 Normalized source

`GetSources(itemId)` flattens item sources into:

```lua
{ type = "drop"|"quest"|"craft"|"vendor"|"world"|"trainer"|"other",
  raw = <source table from data>,
  instanceKey = ..., bossKey = ..., questKey = ..., npcKey = ..., profession = ..., skill = ...,
  requires = <requirements or nil>,
  groupSize = <number: 1 solo, 5, 10, 20, 40>,   -- derived: quest.groupSize / instance.size / 1
  side = "ALLIANCE"|"HORDE"|"BOTH" }
```

Recipe sources of crafted items are kept under `raw.recipe.sources` and normalized recursively when
the UI asks (`DataAPI:GetRecipeSources(itemId)`).

---

## 2. Compatibility layer (`Core/Compat.lua`)

The only module that calls version-dependent WoW APIs. Forever = retail API family with classic
gameplay and Midnight-era restrictions (see `docs/FOREVER_CLIENT_NOTES.md`). Each wrapper:
prefer the namespaced API → fall back to the legacy global → return `nil` (never error) if neither
exists → never return a secret value (`Compat.IsSecret` → return `nil`).

Required wrappers (extend the skeleton):

| Area | Wrappers | Notes |
|---|---|---|
| Secrets | `IsSecret(v)`, `Safe(v)` (nil if secret) | `issecretvalue` may not exist → false |
| Client | `GetBuildInfo()`, `IsForever()`, `GetLocale()` | compare project id with named constants only |
| Items | `GetItemInfoInstant`, `GetItemInfo`, `GetItemIcon`, `GetItemCount(id, includeBank)`, `GetItemQualityColor(q)`, `GetDetailedItemLevel?` | `C_Item.*` first |
| Equipment | `GetEquippedItemId(slotId)`, `SLOT_IDS` map (HEAD=1 … RANGED=18 with `INVSLOT_*` constants when present) | build slot → inventory slot ids (FINGER → 11,12; TRINKET → 13,14) |
| Containers | `GetContainerNumSlots`, `GetContainerItemID`, `GetBagIds()`, `GetBankBagIds()` | `Enum.BagIndex` when present, else `0..NUM_BAG_SLOTS`, `BANK_CONTAINER(-1)`, `NUM_BAG_SLOTS+1 .. +NUM_BANKBAGSLOTS` |
| Character | `GetPlayerClass()` (classFile), `GetPlayerFaction()`, `GetPlayerLevel()` | |
| Talents | `GetTalentTabPoints()` → `{ [tab] = points }`, `GetActiveTalentGroup()`, `GetSpecializationId()` | `GetTalentTabInfo` return shape differs between clients: detect numeric `pointsSpent` among returns defensively; pcall |
| Professions | `GetProfessionSkills()` → `{ LEATHERWORKING = 300, ... }` | prefer skill line IDs (Alchemy 171, Blacksmithing 164, Enchanting 333, Engineering 202, Herbalism 182, Leatherworking 165, Mining 186, Skinning 393, Tailoring 197, Jewelcrafting 755, Inscription 773, First Aid 129, Cooking 185, Fishing 356); fallback: localized names table in `Locales` |
| Reputation | `GetFactionStanding(factionId)` → `{ standing = 1..8, value, min, max, name }` | `C_Reputation.GetFactionDataByID` (table) or `GetFactionInfoByID` (multiple returns) |
| Currency | `GetCurrencyAmount(currencyRecord)` | GOLD → `GetMoney()/10000`; CURRENCY → `C_CurrencyInfo.GetCurrencyInfo(id).quantity`; ITEM → `GetItemCount(itemId, true)`; UNKNOWN → nil |
| Quests | `IsQuestCompleted(questId)`, `IsOnQuest(questId)`, `GetQuestTitle(questId)` | `C_QuestLog.*` |
| Instances | `GetInstanceInfo()` → `{ name, instanceType, difficultyId, maxPlayers, instanceId }` (secret-safe), `GetSubZone()`, `GetPlayerMapId()`, `GetSavedInstances()` normalized list incl. encounters | |
| Map | `SetUserWaypoint(uiMapId, x, y)`, `CanSetUserWaypoint(uiMapId)`, `GetMapName(uiMapId)`, `FindMapIdByName(name)` | `C_Map` + `UiMapPoint` + `C_SuperTrack`; `FindMapIdByName` builds a name → uiMapID index once from `C_Map.GetMapChildrenInfo(root, nil, true)` (root = walk up `parentMapID` from the player's map or `GetFallbackWorldMapID`), zone maps (`Enum.UIMapType.Zone`) win over other types with the same name, "Subzone, Zone" also tries the part after the comma; used for data points with coordinates but no `uiMapId` (no IDs are guessed) |
| Time | `GetSecondsUntilWeeklyReset()`, `GetServerTime()` | |
| Tooltip | `AddItemTooltipPostCall(fn)` | `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, ...)`; fallback `GameTooltip:HookScript("OnTooltipSetItem")` |
| Settings | `RegisterSettingsCategory(frame, name)` | `Settings.RegisterCanvasLayoutCategory` + `Settings.RegisterAddOnCategory`; fallback `InterfaceOptions_AddCategory` |
| Gamepad | `IsGamePadEnabled()`, `IsGamePadActive()`, `SetVibration(kind, intensity)`, `FrameSupportsGamePad(frame)` | all pcall-guarded |
| Addons | `IsAddOnLoaded(name)` | `C_AddOns.IsAddOnLoaded` |
| Timer | `After(seconds, fn)`, `NewTicker(...)` | `C_Timer` |

Every wrapper gets a busted test for "new API present", "legacy API present", "neither present".

---

## 3. SavedVariables (`BisJourneyDB`, account-wide)

Defaults live in `Core/DB.lua` (`GLOBAL_DEFAULTS`, `CHAR_DEFAULTS`). One table for everything so alt
data is available on every character.

```lua
BisJourneyDB = {
  schemaVersion = 1,
  global = { debug, minimap = {hide, minimapPos}, ui = {...}, popups = {...}, tooltip = {...},
             loot = {...}, controller = {...}, waypoints = {...}, planner = {...} },
  customLists = { [buildKey] = { [phaseKey] = { [slot] = <CustomSlot> } } },   -- §4.3
  chars = {
    ["Name-Realm"] = {
      onboarded, class, faction, level, lastSeen,
      builds = { [buildKey] = true }, activeBuild, phase,
      talentGroupBuilds = { [1] = buildKey, [2] = buildKey },
      owned  = { [itemId] = "EQUIPPED"|"BAGS"|"BANK" },      -- last scan, alt snapshot
      manual = { [itemId] = true|false },                    -- manual override
      pinned = { {type="ITEM", id=123}, {type="ACTIVITY", key="INSTANCE:STRATHOLME"}, {type="STEP", key="..."} },
      routeDone = { [stepKey] = true|false },
      weekly = { resetAt = <server time>, done = { [weeklyKey] = true } },
      professions = { LEATHERWORKING = 300 },
      reputations = { ARGENT_DAWN = { standing = 6, value = 1234 } },   -- snapshot for alt views
      instanceRun = { instanceKey, startedAt, lastSeen, wing, killed = {[bossKey]=true}, shown = {[bossKey]=true} },
    },
  },
}
```

Rules: add migrations in `DB.lua` (`MIGRATIONS[n]`) whenever the shape changes; never delete user
data silently; characters not seen for > 180 days are only *marked* (`stale = true`) and can be removed
from Settings → Data.

---

## 4. Builds (`Logic/Builds.lua`, `Logic/CustomLists.lua`)

### 4.1 Resolution

`Builds:Resolve(buildKey)` → resolved build (memoized; invalidated on `BJ_CUSTOMLIST_CHANGED` and data
reload):

1. If `extends` is set, start from the resolved parent (deep copy). For every phase, child slot lists
   **replace** the parent's list for that slot; `pending` lists are concatenated; child `route`,
   `enchants`, `consumables`, `statPriority` replace the parent's if present.
2. Apply custom lists (§4.3).
3. Sort each slot list: BIS, then ALT, then EASY; keep data order within a rank.
4. Assign default `value` where missing: BIS → 100; ALT → 90, 85, 80 … (by order); EASY → 75, 70 …
5. Annotate entries: `custom = true` for user entries, `pending = true` never (pending stays separate).

Resolved shape:

```lua
{ key, class, name, role, status, statPriority,
  phases = { [phaseKey] = { slots = { [slot] = { {item, rank, value, note, custom}, ... } }, pending = {...} } },
  route = {...}, enchants = {...}, consumables = {...} }
```

### 4.2 Selection, default detection, dual spec

* `Builds:GetSelected(charKey?)` → ordered list; `Builds:SetSelected(key, bool)`; `Builds:GetActive()` /
  `SetActive(key)`; `Builds:GetPhase()` / `SetPhase(key)`. Fire `BJ_BUILDS_CHANGED`,
  `BJ_ACTIVE_BUILD_CHANGED`, `BJ_PHASE_CHANGED`.
* Default detection for onboarding (`Builds:DetectDefault()`):
  1. if `Compat.GetSpecializationId()` returns a spec id → builds whose `specId` matches;
  2. else talent points per tab → tab with most points → builds of the player's class with that
     `talentTab` (if several, e.g. Druid Feral Cat/Bear, return all, first is pre-checked);
  3. else (no talents / below level 10) → no build pre-checked, but the **class is always fixed to the
     player's class**.
* Dual spec: on `ACTIVE_TALENT_GROUP_CHANGED` / `PLAYER_TALENT_UPDATE`, if
  `char.talentGroupBuilds[group]` is set, switch the active build.

### 4.3 Custom lists

Stored per build/phase/slot:

```lua
CustomSlot = { mode = "PATCH" | "REPLACE",
               add = { {item=123, rank="ALT", value=88, position=2}, ... },
               remove = { [itemId] = true },
               rank = { [itemId] = "BIS" } }      -- re-rank base entries
```

API: `AddEntry(build, phase, slot, itemId, rank, position)`, `RemoveEntry`, `SetRank`, `Move(…, delta)`,
`ResetSlot`, `ResetBuild`. Validate: `Compat.GetItemInfoInstant(itemId)` equipLoc must fit the slot
(same table as `SLOT_EQUIPLOCS` in `tools/build_data.py`). Items unknown to `ns.Data.Items` are allowed
("custom item – no source data").

---

## 5. Inventory & ownership (`Logic/Inventory.lua`)

* **Tracked set** = every item id appearing in any build (all classes – cheap, enables alt tooltips),
  every reagent of crafted items in selected builds, currency items.
* Scan triggers (throttled to ≥ 0.5 s with `C_Timer.After`, never `OnUpdate`): `PLAYER_LOGIN` (+2 s),
  `PLAYER_EQUIPMENT_CHANGED`, `BAG_UPDATE_DELAYED`, `BANKFRAME_OPENED`, `PLAYERBANKSLOTS_CHANGED`,
  `BANKFRAME_CLOSED` (final scan). Bank contents persist in `owned` as `BANK` until the next bank visit.
* Identity = item id (ignore enchants, random suffixes).
* `Inventory:IsObtained(itemId, charKey?)` = `manual[itemId]` if not nil, else `owned[itemId] ~= nil`.
* `Inventory:GetCount(itemId)` for reagents (bags + bank via `Compat.GetItemCount(id, true)`).
* `Inventory:SetManual(itemId, true|false|nil)`.
* Fire `BJ_INVENTORY_CHANGED(changedIds)` only when something actually changed.
* No scanning in combat (queue until `PLAYER_REGEN_ENABLED`).

---

## 6. Progress (`Logic/Progress.lua`)

* A **target** is one gear position: every slot has 1 target, FINGER and TRINKET have 2.
* `Progress:GetSlotState(buildKey, phase, slot, charKey?)` →
  `{ entries = { {item, rank, value, status = "EQUIPPED"|"OWNED"|"MISSING"} }, targets = n,
     bestOwnedValues = {v1, v2}, done = bool, covered = bool, nextUpgrade = entry|nil }`
  * `done`: every target is filled by an obtained BIS entry.
  * `covered`: the equipped item in that slot appears in a **later phase** list of the same build.
  * `nextUpgrade`: the entry the Planner recommends for this slot (best value/effort among entries with
    value > best owned).
* `Progress:GetBuildProgress(buildKey, phase, charKey?)` →
  `{ percent, bisOwned, bisTotal, slotsDone, slotsTotal, pending }` where
  `percent = Σ_targets (best obtained value or 0) / (100 × targets)` (value-weighted, so ALT/EASY give
  partial credit; covered slots count 100).
* `Progress:WhoNeeds(itemId)` → list of `{ charKey, isCurrentChar, buildKey, phase, slot, rank, value }`
  for every character whose **selected** builds list the item and for whom it is an upgrade
  (value > best owned value for that slot) and not obtained. Used by tooltip, toast, loot highlight.
* Cache per character; invalidate on `BJ_INVENTORY_CHANGED`, `BJ_BUILDS_CHANGED`,
  `BJ_PHASE_CHANGED`, `BJ_CUSTOMLIST_CHANGED`; fire `BJ_PROGRESS_CHANGED`.

---

## 7. Effort – hybrid model (`Logic/Effort.lua`)

`Effort:ForItem(itemId, charKey?)` → `{ tier = 1..5, label, sourceIndex, reasons = {...}, expectedRuns }`.
The item effort is the **minimum over its sources** (easiest way wins). If `item.effortOverride` is set,
it is the final tier (reasons: "curated").

Base tier per source:

| Source | Base |
|---|---|
| quest, groupSize 1 | 1 |
| quest, groupSize 2–5 | 2 |
| quest, groupSize ≥ 10 | 4 |
| trainer | 1 |
| vendor, gold only | 1 |
| vendor, other currency | 2 (1 if the player already has enough) |
| world drop / auction house (BoE) | 2 |
| craft, player has profession and skill | 2, raised to the recipe's own effort if the recipe is not known/owned |
| craft, player lacks profession, item BoE | 2 ("buy from a crafter / AH") |
| craft, player lacks profession, item BoP | 4 |
| drop, 5-man dungeon | 3 |
| drop, 10-man raid | 4 |
| drop, 20/40-man raid | 5 |
| other | 3 |

Modifiers (clamp to 1..5):

* drop chance known: `< 5 %` +1, `< 1 %` +2, `≥ 25 %` −1;
* boss `kind` RARE +1, QUEST (summoned/event) +1;
* reputation requirement not yet met: HONORED +1, REVERED +2, EXALTED +3 (0 if already reached);
* prerequisite/attunement quest not completed +1;
* required level above the player's level: +1 and flag `levelLocked`.

Labels: 1 Trivial, 2 Easy, 3 Medium, 4 Hard, 5 Very hard / Raid.
`expectedRuns = ceil(100 / dropChance)` when known. Reasons are short localized strings
("Solo quest", "5-man · 8 % drop", "Revered with Argent Dawn (you: Honored)").
Cache per character; invalidate on level, profession, reputation, quest completion changes.

---

## 8. Planner – next steps (`Logic/Planner.lua`)

1. **Candidates**: for every selected build (active build weight 1.0, other selected builds 0.6), every
   target not `done`/`covered`, every entry with `value > bestOwned` and not obtained:
   `gain = (value − bestOwned) × weight`; empty slot / unknown equipped item → `bestOwned = 50`.
   Merge candidates of the same item (sum gains, cap at 100).
2. **Activity** of a candidate = its easiest source mapped to a key:
   `INSTANCE:<key>[:<wing>]`, `QUEST:<questKey>` (and `ZONE:<zone>` for grouping several solo quests),
   `VENDOR:<npcKey>`, `CRAFT:<profession>`, `REP:<factionKey>` (when a standing is missing),
   `WORLD:AH`.
3. **Score** per activity = `Σ (gain_i × p_i) / effortTier(activity)`; `p_i = dropChance/100` if known,
   `0.15` for drops without chance, `1` for deterministic sources. Activity effort = median of member
   item tiers.
4. **Pinned goals** (`char.pinned`, max `planner.maxPinned`) come first in their order.
5. Tie-breakers: earliest open curated route step that matches the activity, then lower effort.
6. Output `Planner:GetNextSteps(n)` → list of
   `{ key, kind, title, subtitle, items = {ids}, effort, score, pinned, routeStepKey, waypoint }`
   (subtitle e.g. "3 items · Medium · ~4 runs").
7. `Planner:GetEasyWins(n)` = candidates with effort ≤ 2 sorted by gain.
8. `Planner:GetBrokerText()` for the LDB feed: `"BiS 62 % · Next: Stratholme (3)"`.
Must run in < 5 ms on typical data; cached until `BJ_PROGRESS_CHANGED` / effort invalidation;
fires `BJ_PLAN_CHANGED`.

---

## 9. Routes (`Logic/Routes.lua`)

* `Routes:Expand(buildKey)` → flat list of steps; `ROUTE` steps are replaced by the shared route's steps
  (recursive, cycle-protected), keys prefixed `<routeKey>/<stepKey>`.
* Step status `DONE | OPEN | MANUAL` with detection:
  LEVEL (`UnitLevel ≥ level`), QUEST (`IsQuestCompleted(questId)`; `questId == nil` → MANUAL),
  INSTANCE (no missing items of the selected builds/phase from that instance; shows "x items left"),
  REPUTATION (standing ≥ target), PROFESSION (skill ≥ target), CURRENCY (amount ≥ target), ITEM
  (obtained), TASK (manual).
* Manual tick/untick for every step (`char.routeDone[key] = true|false` overrides detection).
* `Routes:GetProgress(buildKey)` = done / non-optional steps.
* `Routes:Explain(entry, charKey?)` – why a step matters and where it starts, from the data only (checklist
  tooltip, next-step card): step `note`, the shared route it belongs to (`entry.parentRoute`) or, for a
  ROUTE group, its route description; QUEST: rewards on the selected builds' lists (`{item, uses, owned}`,
  plus a count of other rewards), list items that need the quest first (`requires.quest`), instances it
  unlocks (`attunement`), follow-up quests (`prereqs` of other quests), its own prerequisites with
  detected state, the quest and giver records, `questIdKnown`; INSTANCE: items left; REPUTATION: the
  faction record (how to farm); ITEM: the item's uses.

### 9.1 Dungeon sets T0 / T0.5 (`Logic/Sets.lua`)

Frameless; data from `D.Sets` / `D.SetChain` (`data/world/sets.json`).

* `Sets:GetClassSets(classKey)` → `t0, t05` records.
* `Sets:IsQuestDone(questKey)` → `true` if any of `questId`/`altQuestIds` is completed
  (`Compat.IsQuestCompleted`), `false` if all known IDs are open, `nil` without an ID.
* `Sets:ForSide(map, side)` picks the `ALLIANCE`/`HORDE` value (turn-in quests differ per faction).
* `Sets:GetPieceState(itemId)` → `EQUIPPED | OWNED | MISSING` (Inventory); `Sets:GetSetProgress(set)` →
  `{owned, total, pieces = { {slot, states...} }}` – a slot counts when any variant is owned.
* `Sets:GetPreferredVariant(set)` – variant index for the build role (TANK→TANK, HEALER→HEALER,
  DPS_MELEE→MELEE, DPS_CASTER→CASTER, DPS_RANGED→RANGED) of the active build if it is of that class, else
  the first selected build of the class; `nil` when no variant fits.
* `Sets:GetChain(classKey, side)` → stages in chain order, each with `steps` (quests with `done`
  true/false/nil, `anyOf`), the class `turnIn` quest for the side, base T0 pieces with state, reward
  piece states, `done`; a later done step marks the earlier steps/stages done (linear chain); `next` =
  first open step, `preferred` = preferred variant.

---

## 10. Professions, reputation, currency

10.1 `Professions`: snapshot `char.professions` on `SKILL_LINES_CHANGED`, `TRADE_SKILL_SHOW`,
`PLAYER_LOGIN`. `Professions:Get(prof)` → skill or nil.

10.2 `Reputation`: `Reputation:Get(factionKey)` → `{ standing, value, min, max }` via
`Compat.GetFactionStanding(faction.factionId)`; `factionId == nil` → unknown (UI shows "?").
Snapshot into `char.reputations` on `UPDATE_FACTION` (throttled).

10.3 `Currency`: `Currency:Get(currencyKey)` via `Compat.GetCurrencyAmount`; `Currency:GetNeeded(key)` =
sum of costs of missing vendor items in selected builds/phase.

---

## 11. Weekly checklist (`Logic/Weekly.lua`)

* `char.weekly.resetAt = GetServerTime() + GetSecondsUntilWeeklyReset()`; when now ≥ resetAt → clear
  `done`, recompute `resetAt`, fire `BJ_WEEKLY_CHANGED`.
* RAID: `RequestRaidInfo()` on login and `UPDATE_INSTANCE_INFO` → saved instances; match by
  `instanceId` (if returned) else localized name; state "x/y bosses" from encounter info.
* QUEST: `IsQuestCompleted(questId)` / `IsOnQuest` (`questId == nil` → manual).
* TASK: manual.

---

## 12. Instance tracker (`Logic/InstanceTracker.lua`)

**Secret-value rule**: creature names/GUIDs/IDs are secret inside instances on Forever. Do not use
nameplates, target or mouseover to identify bosses inside instances. Guard every API value with
`Compat.IsSecret` and treat secret values as unknown.

State machine:

* **Enter / leave** – `PLAYER_ENTERING_WORLD`, `ZONE_CHANGED_NEW_AREA`: `IsInInstance()`,
  `Compat.GetInstanceInfo().instanceId` → `DataAPI:GetInstanceByInstanceId`; fallback: localized
  instance name vs data names; unknown instance → no popups (debug log "unknown instanceId N" so the
  data can be fixed).
* **Run** – `char.instanceRun`; a new run starts when the instance differs or `lastSeen` is older than
  30 minutes; raids restore killed bosses from saved-instance encounter info (match by localized name).
  Fire `BJ_INSTANCE_ENTERED(instanceKey, isNewRun)`; on leaving `BJ_INSTANCE_LEFT`.
* **Kills** – `ENCOUNTER_END(encounterId, name, difficultyId, groupSize, success)` with `success == 1`
  and `BOSS_KILL(encounterId, name)`: map `encounterId` → boss (`DataAPI:GetBossByEncounterId`), else
  match `name` against localized boss names; mark killed; fire `BJ_BOSS_KILLED(bossKey)` and compute
  the next boss.
* **Approach** – `ZONE_CHANGED`, `ZONE_CHANGED_INDOORS`: `GetSubZoneText()` vs `boss.subzones[locale]`,
  `C_Map.GetBestMapForUnit("player")` vs `boss.uiMapId`; also determines the current wing.
* **Next boss** = first boss by `order` (in the current wing if known) that is not killed. By default
  bosses without any relevant item for this character or alts are skipped (setting "show all bosses").
  Fire `BJ_NEXT_BOSS(bossKey, reason)` once per boss per run (`shown`), reasons:
  `"enter" | "kill" | "subzone" | "manual"`.
* **Manual stepping** – `InstanceTracker:Step(delta)` for the toast's ◀ ▶ buttons (does not mark kills).
* `ENCOUNTER_START` → `BJ_ENCOUNTER_STARTED` (toast hides). Combat start/end is handled by the toast
  queue (UI), not here.
* Outside instances only: optional open-world rare detection via `UnitGUID("target")` after
  `IsSecret` check.
* If `instanceId`, encounter IDs or subzones are missing in the data, the feature degrades to:
  instance summary on entry + manual stepper. Log missing IDs in debug mode for data fixing.

---

## 13. Export / import (`Core/Serializer.lua`, `Logic/ExportImport.lua`)

* String format: `BJ1:<base64>:<checksum>` (checksum = Adler-32 of the decoded payload, hex).
* Payload (serialized table): `{ v = 1, kind = "CUSTOMLISTS"|"SELECTION"|"PROFILE", addon = version,
  data = ns.Data.version, customLists = {...}, builds = {...}, phase = ..., pinned = {...} }`.
* Serializer: compact typed encoding (strings length-prefixed, numbers, booleans, nested tables);
  **decoder is a strict parser – never `loadstring`/`load`**; limits: input ≤ 200 000 chars, depth ≤ 10,
  only whitelisted keys; unknown build keys / slots are reported and skipped.
* Import UX: preview (what will change) → confirm → apply → fire `BJ_CUSTOMLIST_CHANGED`.

---

## 14. Item cache (`Core/ItemCache.lua`)

* `ItemCache:Request(ids, callback?)` – for uncached ids use `Item:CreateFromItemID(id):ContinueOnItemLoad`
  (ItemMixin); fallback `C_Item.RequestLoadItemDataByID` + `GET_ITEM_INFO_RECEIVED(itemId, success)`.
* Batch ≤ 50 requests per frame; coalesce completions and fire one `BJ_ITEMS_LOADED(ids)` per frame.
* `success == false` → mark id **invalid** (does not exist on this client): debug log + listed in
  Settings → Data ("invalid item IDs") – important feedback for the research data.
* Getters (`GetName`, `GetLink`, `GetQuality`, `GetIcon`) return data fallbacks while loading
  (`GetItemIcon` is instant).

---

## 15. Messages & public API

Internal messages (`ns:Fire`): `BJ_READY`, `BJ_DATA_INDEXED`, `BJ_ITEMS_LOADED`, `BJ_INVENTORY_CHANGED`,
`BJ_BUILDS_CHANGED`, `BJ_ACTIVE_BUILD_CHANGED`, `BJ_PHASE_CHANGED`, `BJ_CUSTOMLIST_CHANGED`,
`BJ_PROGRESS_CHANGED`, `BJ_PLAN_CHANGED`, `BJ_INSTANCE_ENTERED`, `BJ_INSTANCE_LEFT`, `BJ_NEXT_BOSS`,
`BJ_BOSS_KILLED`, `BJ_ENCOUNTER_STARTED`, `BJ_WEEKLY_CHANGED`, `BJ_CONTROLLER_MODE_CHANGED`,
`BJ_SETTINGS_CHANGED`.

Public API for other addons (`BisJourney.API`, stable once v1.0):
`GetVersion()`, `GetItemUsage(itemId)` (→ WhoNeeds for the current character),
`IsItemNeeded(itemId)`, `GetNextSteps(n)`, `RegisterCallback(message, owner, fn)`.

---

## 16. Testing

* **Python** (`tools/tests`, pytest): generator, schema, cross references (exists).
* **Headless smoke** (`tests/smoke.lua`): loads the addon via `tests/harness/load_addon.lua` with
  `tests/mocks/wow_api.lua`; must stay green after every change.
* **Unit tests** (`tests/spec/*_spec.lua`, busted, Lua 5.1): one spec per Logic module. Use fixture
  data (`tests/fixtures/*.lua` replacing `ns.Data`) instead of the real library so tests are stable
  while the library grows. Required coverage: Compat wrappers (both API shapes), Builds resolution
  (extends, custom lists, default values), Inventory (manual override precedence), Progress
  (paired slots, covered, percent), Effort (every base row + modifiers + override), Planner (grouping,
  pinned order, tie-breakers), Routes (expansion, cycle guard, detection), InstanceTracker (secret
  values → no errors, encounter mapping, next boss, wing handling), Serializer (round-trip, rejects
  malformed/oversized input, no code execution).
* Extend the mock (`WoWMock`) instead of sprinkling ad-hoc globals; keep it close to real behaviour.
