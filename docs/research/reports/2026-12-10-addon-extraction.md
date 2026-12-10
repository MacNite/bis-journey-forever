# WoW Forever addon extraction · 2026-12-10

- [x] Phase 0 · Inventory and availability
- [x] Phase 1 · Extractor and synthetic tests
- [ ] Phase 2 · Baseline gap and source agreement
- [ ] Phase 3 · Forever item metadata
- [ ] Phase 4 · WORLD bundles and import
- [ ] Phase 5 · Wowhead verification
- [ ] Phase 6 · Generated size and refs
- [ ] Phase 7 · Checks and documentation

## Source inventory

Paths below are relative to each addon's directory. The supplied archives stay local.

| Source | Version and license | On-disk structure and localization |
| --- | --- | --- |
| AtlasLoot Forever | Archive 1.6.5-101226-16001, TOC Forever 1.60.1, GPL v2 text in `AtlasLootClassic/LICENSE` | `AtlasLootClassic_DungeonsAndRaids/AtlasLootClassic_DungeonsAndRaids_Forever.toc` loads `data.lua`, `data-tbc.lua`, and `droprate.lua`. Classic and Forever entries share `data.lua`. `forever.lua` is an unloaded duplicate/placeholder dataset. Instance tokens index tables with ordered boss and item rows by difficulty. German translations are in module and core `Locales/constants.de.lua` plus the bundled LibBabble libraries. |
| DungeonJournal | 3.0.5 in `ForeverDungeonJournal.toc:5`. No addon-level license found in the archive. LibDeflate has a separate license. | `Data/Dungeons.lua` provides English name and wing keys with ordered boss rows and loot. `Data/SharedLoot.lua` supplements those rows. `Data/Bosses.lua` contains level and display tables plus a distinct trash creature table. `Data/RunLogEncounters.lua` maps runtime encounter IDs. `Core/Journal.lua` contains instance aliases and floor definitions. German data is in `Localization/Content_deDE.lua`. |
| DungeonMaster | 2.1.1 in `DungeonMaster.toc:15`, GPL v3 text in `LICENSE` | `Data.lua:656` keys instances by numeric map ID, with wing membership and ordered encounter records. `Curated.lua:426` overrides boss properties and ordering. `TrashData.lua:3` holds instance-specific trash item IDs. `Data.lua:696` also lists generic drops. `Locales.lua` has German UI strings, while the instance UI uses client localization for map names. |

## ID evidence

- AtlasLoot `AtlasLootClassic/Data/AutoSelect.lua:1086` registers `InstanceID` and `:1142` looks it up using the fourth return of `UnitPosition`. DungeonMaster independently calibrates the map IDs for Blackrock Depths 230, Blackrock Spire 229, Scholomance 289, Stratholme 329, Dire Maul 429 and Onyxia's Lair 249. `AtlasLootClassic/ItemDB/ItemDB.lua:528` sends `MapID` to `C_Map.GetAreaInfo`, so that field is an area ID. `:301` and `GUI/ItemFrame.lua:199` pass the boss `npcID` to the item controls for drop-rate lookup. `DisplayIDs` feed models. `AtlasMapBossID` is the boss marker index.
- DungeonJournal `Core/Journal.lua:2822–2849` keys its dungeon map by the eighth return of `GetInstanceInfo`. At `:12449–12452`, `uiMapID` feeds the C_Map floor art API. `Systems/RunLog.lua:3138` passes the first ENCOUNTER_START argument to `:2066`, where it indexes `RUNLOG_ENCOUNTERS`. `:3228–3253` uses that same table for ENCOUNTER_END through `:1041`. Several bosses have multiple IDs in this table. `Core/Journal.lua:4744–4766` passes the third EJ_GetEncounterInfoByIndex result to EJ_GetCreatureInfo. That journal encounter ID is a separate namespace and is excluded from production encounter IDs.
- DungeonMaster `Timeline.lua:530–531` passes the eighth GetInstanceInfo return to `pickDungeon`. `Dungeons.lua:176–200` selects from the index built using `ns.dungeons` numeric keys. `Timeline.lua:575–579` compares `boss.encounter` directly to the first ENCOUNTER_END argument. `:467` and `:585–589` match `boss.npcID` to the creature component of the loot-source GUID. Entrance coordinates describe outdoor C_Map maps.

## Availability decisions

- DungeonMaster 2.1.1 displays its pre-release raid warning for every raid (`DungeonMaster.lua:3282–3285`). Blizzard's dated release notice supersedes the blanket warning for Barrow Deeps, Hyjal Summit and Onyxia's Lair as of 2026-12-09 23:00 UTC. Raid loot comes from the Forever Atlas tables and the Forever tooltip service. [Blizzard's release notice](https://worldofwarcraft.blizzard.com/en-us/news/24320506/world-of-warcraft-forever-raids-go-live-9-december)
- AtlasLoot's legacy Classic phase counter is 6 in `AtlasLootClassic/Data/ContentPhase.lua:10`. That counter does not establish a Forever release. Skip Molten Core, Zul'Gurub, Blackwing Lair, Ruins of Ahn'Qiraj, Temple of Ahn'Qiraj and Naxxramas, plus the legacy Onyxia variant, open-world boss table, Burning Crusade and SoD tables. Scarlet Enclave is future content. [Wowhead Forever raid overview](https://www.wowhead.com/forever/guide/raids-overview-hub-dates-locations)
- DungeonMaster's `unconfirmed` flag is for incomplete quests and loot in released dungeons. The five flagged instance IDs are 2970, 3039, 2994, 2974 and 3001 (`Dungeons.lua:9` and `DungeonMaster.lua:3284–3285`).

Baseline generated Items.lua is 940,979 bytes.

## Extraction

`tools/extract_addon_data.py` runs the TOC-loaded AtlasLoot data prefix, the Journal's data files and selected table declarations, and DungeonMaster's static databases in a Lua 5.1 stub environment. The extraction records Lua table locations before evaluation and writes the three normalized datasets and their merge to `data/inbox/extracted/`. AtlasLoot `InstanceID` values are joined against the runtime-map tables. Journal display IDs, Atlas area IDs and outdoor entrance map IDs stay outside the production instance-floor fields.
