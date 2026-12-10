# WoW Forever addon extraction · 2026-12-10

- [x] Phase 0 · Inventory and availability
- [x] Phase 1 · Extractor and synthetic tests
- [x] Phase 2 · Baseline gap and source agreement
- [x] Phase 3 · Forever item metadata
- [x] Phase 4 · WORLD bundles and import
- [x] Phase 5 · Wowhead verification
- [x] Phase 6 · Generated size and refs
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

## Baseline gap and source agreement

Compared against 15 instances, 851 catalog items and 714 verified items.
The verified catalog has 291 structured drop edges. Vendor, craft, quest and free-text sources are outside the exact instance/boss comparison.

| Source (tie-break order) | Verified IDs seen | Exact drop edges | Compared drop edges | Agreement |
| --- | ---: | ---: | ---: | ---: |
| master | 192 | 181 | 190 | 95.3% |
| journal | 203 | 186 | 203 | 91.6% |
| atlas | 203 | 185 | 203 | 91.1% |

An exact edge matches item ID, instance key and boss key, including null for trash. Agreement ranks the sources by exact matches divided by comparable claimed edges. The denominator includes sourced items with an existing verified structured drop edge.

| Instance | Bosses before → candidates | Items before → candidates | New item IDs | Missing map ID filled | Boss encounter IDs proposed | Boss creature IDs proposed |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ALCAZ_PRISON | 2 → 5 | 3 → 29 | 25 | 2994 | 5 | 3 |
| BARROW_DEEPS | 0 → 8 | 0 → 21 | 21 | 3052 | 0 | 8 |
| BLACKFATHOM_DEEPS | 0 → 8 | 0 → 99 | 99 | 48 | 7 | 8 |
| BLACKMAW_HOLD | 2 → 12 | 3 → 47 | 39 | 2974 | 7 | 10 |
| BLACKROCK_DEPTHS | 19 → 35 | 47 → 203 | 156 | — | 21 | 12 |
| BLACKROCK_SPIRE | 21 → 28 | 78 → 229 | 150 | — | 15 | 6 |
| CITY_OF_DALARAN | 0 → 10 | 0 → 37 | 37 | 2959 | 9 | 9 |
| DIRE_MAUL | 20 → 24 | 59 → 213 | 153 | — | 19 | 5 |
| EXCAVATION_SITE_WETLANDS | 0 → 4 | 0 → 19 | 19 | 2998 | 4 | 3 |
| GNOMEREGAN | 0 → 7 | 0 → 76 | 76 | 90 | 5 | 7 |
| HALL_OF_THANES | 0 → 4 | 0 → 13 | 13 | 3065 | 4 | 4 |
| HYJAL_SUMMIT | 0 → 13 | 0 → 59 | 59 | 2981 | 0 | 13 |
| KROLDOK_STRONGHOLD | 1 → 7 | 0 → 35 | 35 | 3039 | 5 | 6 |
| MARAUDON | 2 → 15 | 8 → 74 | 66 | — | 8 | 13 |
| ONYXIAS_LAIR | 1 → 1 | 0 → 12 | 12 | — | 1 | 0 |
| RAGEFIRE_CHASM | 0 → 4 | 0 → 23 | 23 | 389 | 4 | 4 |
| RAZORFEN_DOWNS | 0 → 7 | 0 → 55 | 55 | 129 | 6 | 7 |
| RAZORFEN_KRAUL | 0 → 9 | 0 → 68 | 68 | 47 | 6 | 9 |
| RUINS_OF_LORDAERON | 0 → 7 | 0 → 30 | 30 | 2999 | 7 | 7 |
| SCARLET_MONASTERY | 0 → 12 | 0 → 114 | 114 | 189 | 7 | 11 |
| SCHOLOMANCE | 15 → 17 | 59 → 168 | 106 | — | 14 | 2 |
| SHADOWFANG_KEEP | 0 → 13 | 0 → 71 | 71 | 33 | 8 | 11 |
| SHAPERS_TERRACE | 8 → 11 | 8 → 38 | 27 | 3001 | 11 | 3 |
| STRATHOLME | 18 → 21 | 73 → 226 | 152 | — | 19 | 4 |
| SUNKEN_TEMPLE | 1 → 17 | 8 → 80 | 72 | — | 8 | 15 |
| THE_DEADMINES | 0 → 10 | 0 → 106 | 106 | 36 | 8 | 9 |
| THE_DROWNED_CITY | 0 → 9 | 0 → 35 | 35 | 2970 | 6 | 9 |
| THE_STOCKADE | 0 → 6 | 0 → 75 | 75 | 34 | 5 | 6 |
| ULDAMAN | 0 → 14 | 0 → 80 | 79 | 70 | 8 | 10 |
| WAILING_CAVERNS | 0 → 9 | 0 → 47 | 47 | 43 | 8 | 9 |
| ZULFARRAK | 2 → 14 | 7 → 86 | 79 | — | 8 | 12 |

Found 200 item/instance pairs with conflicting source lists and 87 instance or boss field disagreements. Candidate counts precede quality, scope, tooltip and conflict review.

## Instance and encounter disagreements

Existing populated fields win. For new fields, source agreement breaks ties. A runtime encounter ID backed by another addon's variants takes precedence over a single uncorroborated ID. Multi-ID candidates without a selected value need a live event check.

- `HALL_OF_THANES/MAGMATUS` boss name had catalog None. master Magmatus, master Infurnus, journal Magmatus, atlas Magmatus. Selected Magmatus.
- `RAGEFIRE_CHASM/OGGLEFLINT` encounterId variants had catalog None. master [2732], journal [430, 2732]. Selected 2732.
- `RAGEFIRE_CHASM/TARAGAMAN_THE_HUNGERER` encounterId variants had catalog None. master [2733], journal [431, 2733]. Selected 2733.
- `RAGEFIRE_CHASM/JERGOSH_THE_INVOKER` encounterId variants had catalog None. master [2734], journal [432, 2734]. Selected 2734.
- `RAGEFIRE_CHASM/BAZZALAN` encounterId variants had catalog None. master [2735], journal [433, 2735]. Selected 2735.
- `RUINS_OF_LORDAERON/THE_BARON` boss name had catalog None. master The Baron, master The Butcher, journal The Baron, atlas The Baron. Selected The Baron.
- `THE_DEADMINES/RHAHKZOR` encounterId variants had catalog None. master [2741], journal [161, 2741]. Selected 2741.
- `THE_DEADMINES/SNEED` encounterId variants had catalog None. master [2742], journal [162, 2742]. Selected 2742.
- `THE_DEADMINES/GILNID` encounterId variants had catalog None. master [2743], journal [163, 2743]. Selected 2743.
- `THE_DEADMINES/CAPTAIN_GREENSKIN` encounterId variants had catalog None. master [2744], journal [166, 2744]. Selected 2744.
- `THE_DEADMINES/MR_SMITE` encounterId variants had catalog None. master [2745], journal [164, 2745]. Selected 2745.
- `THE_DEADMINES/COOKIE` encounterId variants had catalog None. master [2746], journal [165, 2746]. Selected 2746.
- `THE_DEADMINES/EDWIN_VANCLEEF` encounterId variants had catalog None. master [2747], journal [167, 2747]. Selected 2747.
- `SHADOWFANG_KEEP/RETHILGORE` encounterId variants had catalog None. master [2748], journal [464, 2748]. Selected 2748.
- `SHADOWFANG_KEEP/FEL_STEED_SHADOW_CHARGER` npcId variants had catalog None. journal [3864], atlas [3865, 3864]. Selected 3864.
- `SHADOWFANG_KEEP/RAZORCLAW_THE_BUTCHER` encounterId variants had catalog None. master [2749], journal [465, 2749]. Selected 2749.
- `SHADOWFANG_KEEP/BARON_SILVERLAINE` encounterId variants had catalog None. master [2750], journal [466, 2750]. Selected 2750.
- `SHADOWFANG_KEEP/COMMANDER_SPRINGVALE` encounterId variants had catalog None. master [2751], journal [467, 2751]. Selected 2751.
- `SHADOWFANG_KEEP/ODO_THE_BLINDWATCHER` encounterId variants had catalog None. master [2752], journal [468, 2752]. Selected 2752.
- `SHADOWFANG_KEEP/FENRUS_THE_DEVOURER` encounterId variants had catalog None. master [2753], journal [469, 2753]. Selected 2753.
- `SHADOWFANG_KEEP/WOLF_MASTER_NANDOS` encounterId variants had catalog None. master [2754], journal [470, 2754]. Selected 2754.
- `SHADOWFANG_KEEP/ARCHMAGE_ARUGAL` encounterId variants had catalog None. master [2755], journal [471, 2755]. Selected 2755.
- `BLACKFATHOM_DEEPS/GHAMOO_RA` encounterId variants had catalog None. master [2916], journal [219, 2761, 2916]. Selected 2916.
- `BLACKFATHOM_DEEPS/LADY_SAREVESS` encounterId variants had catalog None. master [2915], journal [220, 2762, 2915]. Selected 2915.
- `BLACKFATHOM_DEEPS/GELIHAST` encounterId variants had catalog None. master [2914], journal [221, 2763, 2914]. Selected 2914.
- `BLACKFATHOM_DEEPS/LORGUS_JETT` encounterId had catalog None. master 2913, journal 222. Selected 2913.
- `BLACKFATHOM_DEEPS/OLD_SERRAKIS` encounterId variants had catalog None. master [2912], journal [224, 2765, 2912]. Selected 2912.
- `BLACKFATHOM_DEEPS/TWILIGHT_LORD_KELRIS` encounterId variants had catalog None. master [2911], journal [225, 2766, 2911]. Selected 2911.
- `BLACKFATHOM_DEEPS/AKUMAI` encounterId variants had catalog None. master [2910], journal [226, 2767, 2910]. Selected 2910.
- `CITY_OF_DALARAN/LYN_THE_IGNORED` kind had catalog None. master QUEST, journal QUEST, atlas RARE. Selected QUEST.
- `GNOMEREGAN/GRUBBIS` encounterId had catalog None. master 2768, journal 379. Selected 2768.
- `GNOMEREGAN/VISCOUS_FALLOUT` encounterId had catalog None. master 2769, journal 378. Selected 2769.
- `GNOMEREGAN/ELECTROCUTIONER_6000` encounterId had catalog None. master 2770, journal 380. Selected 2770.
- `GNOMEREGAN/CROWD_PUMMELER_9_60` encounterId had catalog None. master 2771, journal 381. Selected 2771.
- `GNOMEREGAN/MEKGINEER_THERMAPLUGG` encounterId had catalog None. master 2772, journal 382. Selected 2772.
- `RAZORFEN_KRAUL/AGGEM_THORNCURSE` encounterId variants had catalog None. master [2774], journal [439, 2774]. Selected 2774.
- `RAZORFEN_KRAUL/DEATH_SPEAKER_JARGBA` encounterId variants had catalog None. master [2775], journal [440, 2775]. Selected 2775.
- `RAZORFEN_KRAUL/OVERLORD_RAMTUSK` encounterId variants had catalog None. master [2776], journal [441, 2776]. Selected 2776.
- `RAZORFEN_KRAUL/AGATHELOS_THE_RAGING` encounterId variants had catalog None. master [2777], journal [883, 2777]. Selected 2777.
- `RAZORFEN_KRAUL/CHARLGA_RAZORFLANK` encounterId variants had catalog None. master [2778], journal [443, 2778]. Selected 2778.
- `SCARLET_MONASTERY/BLOODMAGE_THALNOS` encounterId had catalog None. master 2779, journal 445. Selected 2779.
- `THE_DROWNED_CITY/DEATHLESS_MARROW` boss name had catalog None. master Deathless Marrow, master Deathless Guardians, journal Deathless Marrow, atlas Deathless Marrow. Selected Deathless Marrow.
- `THE_DROWNED_CITY/MINLOTH_THE_SERPENT` npcId had catalog None. master 260243, journal 260274. Selected 260243.
- `THE_DROWNED_CITY/PYROMANCER_BRAXTON` boss name had catalog None. master "Pyromancer" Braxton, journal "Pyromancer" Braxton, atlas Pyromancer Braxton. Selected "Pyromancer" Braxton.
- `RAZORFEN_DOWNS/TUTENKASH` encounterId variants had catalog None. master [2780], journal [434, 2780]. Selected 2780.
- `RAZORFEN_DOWNS/MORDRESH_FIRE_EYE` encounterId variants had catalog None. master [2782], journal [435, 2782]. Selected 2782.
- `RAZORFEN_DOWNS/GLUTTON` encounterId variants had catalog None. master [2784], journal [436, 2784]. Selected 2784.
- `RAZORFEN_DOWNS/AMNENNAR_THE_COLDBRINGER` encounterId variants had catalog None. master [2785], journal [437, 2785]. Selected 2785.
- `KROLDOK_STRONGHOLD/WAR_HANDLER_ASHKA` boss name had catalog None. master Handler Ashka, journal War Handler Ashka, atlas War Handler Ashka. Selected Handler Ashka.
- `KROLDOK_STRONGHOLD/OVERLORD_MUGG` boss name had catalog None. master Overseer Mugg, journal Overlord Mugg, atlas Overlord Mugg. Selected Overseer Mugg.
- `ULDAMAN/THE_LOST_DWARVES` boss name had catalog None. master The Lost Dwarves, journal The Lost Dwarves, atlas Baelog. Selected The Lost Dwarves.
- `ZULFARRAK` minLevel had catalog 42. master 44, journal 44. Selected 42.
- `MARAUDON` minLevel had catalog 45. master 46, journal 46. Selected 45.
- `MARAUDON` maxLevel had catalog 57. master 55, journal 55. Selected 57.
- `SUNKEN_TEMPLE` minLevel had catalog 45. master 50, journal 50. Selected 45.
- `SUNKEN_TEMPLE/ALTAR_BOSSES` boss name had catalog None. master Atal'ai Defenders, journal Altar Bosses, atlas Balcony Minibosses. Selected Atal'ai Defenders.
- `SUNKEN_TEMPLE/ALTAR_BOSSES` npcId variants had catalog None. atlas [5716, 5712, 5717, 5714, 5715, 5713]. Selected None.
- `SUNKEN_TEMPLE/JAMMALAN_THE_PROPHET` encounterId variants had catalog None. master [3589], journal [488, 3589]. Selected 3589.
- `SUNKEN_TEMPLE/DREAMSCYTHE_WEAVER` boss name had catalog None. master Dreamscythe, journal Dreamscythe & Weaver, atlas Dreamscythe. Selected Dreamscythe.
- `SUNKEN_TEMPLE/DREAMSCYTHE_WEAVER` encounterId variants had catalog None. master [3588], journal [486, 487, 3587, 3588]. Selected 3588.
- `SUNKEN_TEMPLE/MORPHAZ_HAZZAS` boss name had catalog None. master Morphaz, journal Morphaz & Hazzas, atlas Morphaz. Selected Morphaz.
- `SUNKEN_TEMPLE/MORPHAZ_HAZZAS` encounterId variants had catalog None. master [3586], journal [490, 491, 3586]. Selected 3586.
- `SUNKEN_TEMPLE/SHADE_OF_ERANIKUS` encounterId variants had catalog None. master [3584], journal [493, 3584]. Selected 3584.
- `SUNKEN_TEMPLE/AVATAR_OF_HAKKAR` encounterId variants had catalog None. master [3583], journal [492, 3583]. Selected 3583.
- `BLACKROCK_DEPTHS/PYROMANCER_LOREGRAIN` kind had catalog BOSS. master RARE, atlas RARE. Selected BOSS.
- `BLACKROCK_DEPTHS/DARK_COFFER` npcId variants had catalog None. atlas [9438, 9442, 9443, 9439, 9437, 9441]. Selected None.
- `BLACKROCK_DEPTHS/GUZZLER` npcId variants had catalog None. atlas [9537, 12944, 9543, 9499]. Selected None.
- `BLACKROCK_DEPTHS/CHEST_OF_THE_SEVEN` npcId variants had catalog None. atlas [9034, 9035, 9036, 9037, 9038, 9039, 9040]. Selected None.
- `BLACKROCK_DEPTHS/EMPEROR_DAGRAN_THAURISSAN` encounterId had catalog None. master 2790, journal 245. Selected 2790.
- `BLACKROCK_SPIRE/MOR_GRAYHOOF` kind had catalog QUEST. master QUEST, journal RARE. Selected QUEST.
- `BLACKROCK_SPIRE/PYROGUARD_EMBERSEER` encounterId variants had catalog None. master [3062], journal [276, 3062]. Selected 3062.
- `BLACKROCK_SPIRE/WARCHIEF_REND_BLACKHAND` encounterId variants had catalog None. master [3063], journal [278, 3063]. Selected 3063.
- `BLACKROCK_SPIRE/THE_BEAST` encounterId variants had catalog None. master [3068], journal [279, 3068]. Selected 3068.
- `BLACKROCK_SPIRE/GENERAL_DRAKKISATH` encounterId variants had catalog None. master [3069], journal [280, 3069]. Selected 3069.
- `BLACKROCK_SPIRE/LORD_VALTHALAK` kind had catalog QUEST. journal RARE. Selected QUEST.
- `DIRE_MAUL` minLevel had catalog 55. master 54, journal 54. Selected 55.
- `DIRE_MAUL/ISALIEN` kind had catalog QUEST. master QUEST, journal RARE. Selected QUEST.
- `STRATHOLME/THE_UNFORGIVEN` wing had catalog UNDEAD. journal LIVING. Selected UNDEAD.
- `STRATHOLME/BALNAZZAR` boss name had catalog Balnazzar (Grand Crusader Dathrohan). master Balnazzar, journal Balnazzar, atlas Balnazzar. Selected Balnazzar (Grand Crusader Dathrohan).
- `STRATHOLME/SOTHOS_AND_JARIENS_HEIRLOOMS` boss name had catalog Sothos and Jarien's Heirlooms. master Jarien and Sothos, journal Jarien and Sothos, atlas Sothos and Jarien's Heirlooms. Selected Sothos and Jarien's Heirlooms.
- `STRATHOLME/SOTHOS_AND_JARIENS_HEIRLOOMS` kind had catalog CHEST. master QUEST, journal RARE. Selected CHEST.
- `SCHOLOMANCE/KIRTONOS_THE_HERALD` boss name had catalog Kirtonos the Herald. master Kirtonos, journal Kirtonos the Herald, atlas Kirtonos the Herald. Selected Kirtonos the Herald.
- `SCHOLOMANCE/KORMOK` kind had catalog QUEST. journal RARE. Selected QUEST.
- `SCHOLOMANCE/RAS_FROSTWHISPER` boss name had catalog Ras Frostwhisper. master Ras Frostwhisperer, journal Ras Frostwhisper, atlas Ras Frostwhisper. Selected Ras Frostwhisper.
- `SHAPERS_TERRACE` name had catalog Shaper's Terrace. master The Shaper's Terrace, journal Shaper's Terrace, atlas Shaper's Terrace. Selected Shaper's Terrace.
- `SHAPERS_TERRACE/IZHAREL_AND_TORREL` boss name had catalog None. master Ravasaur Hunters, journal Izha'Rel and Tor'Rel, atlas Izha'Rel and Tor'Rel. Selected Ravasaur Hunters.
- `SHAPERS_TERRACE/IZHAREL_AND_TORREL` npcId had catalog None. master 261811, journal 253218. Selected 261811.

## Excluded source tables

- BlackwingLair — Legacy raid or world table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:6512`
- Dire Maul: East/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Dire Maul: North/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Dire Maul: West/Revanchion — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:4311`
- Dire Maul: West/Shen'dralar Provisioner — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:4325`
- Dire Maul: West/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Maraudon/Quest Rewards — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:2702`
- MoltenCore — Legacy raid or world table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:5742`
- Naxxramas — Legacy raid or world table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:7254`
- Onyxia — Legacy raid or world table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:6083`
- Razorfen Downs/Lady Falther'ess — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:2090`
- Scarlet Monastery: Armory/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Scarlet Monastery: Cathedral/Quest Rewards - Alliance Only — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:1967`
- Scarlet Monastery: Cathedral/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Scarlet Monastery: Graveyard/Scorn — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:1683`
- Scarlet Monastery: Graveyard/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Scarlet Monastery: Library/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Scholomance/Lord Blackwood — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:5008`
- Scholomance/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Shadowfang Keep/Sever — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:884`
- Stratholme/Atiesh — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:5493`
- Stratholme/Balzaphon — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:5503`
- Stratholme/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Alcaz Prison/Blood Red Bandanas (Horde Quest) — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:8273`
- Alcaz Prison/Thrall Needs to Know (Horde Quest) — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:8281`
- Alcaz Prison/A Little Payback (Horde Quest) — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:8290`
- Alcaz Prison/A Bit of Wet Work (Alliance Quest) — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:8297`
- Alcaz Prison/A Bit of Wet Work (Horde Quest) — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:8306`
- The Deadmines/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Krol'dok Stronghold/Quest Rewards (Eye of Mugg) — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:8180`
- Krol'dok Stronghold/Alliance Only Quest Rewards — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:8189`
- Krol'dok Stronghold/Horde Only Quest Rewards — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:8198`
- TheRuinsofAhnQiraj — Legacy raid or world table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:6778`
- TheTempleofAhnQiraj — Legacy raid or world table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:6998`
- WorldBosses — Legacy raid or world table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:5539`
- Zul'Gurub — Legacy raid or world table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:6132`

## Resume the extraction

From the repository root with Lua 5.1, Python and the repository's existing test tools available:

```bash
python tools/extract_addon_data.py
python tools/report_addon_gaps.py
python tools/prepare_addon_items.py --fetch --cache .wowhead-cache --delay 0.3
python tools/make_addon_bundles.py --cache .wowhead-cache --fetch-world-evidence --delay 0.3
```

The gap tool writes `gap.md`, `gap-details.json` and `drop-conflicts.json` to `data/inbox/extracted/`. The bundle tool writes WORLD bundles and stores the pre-import catalog snapshot, selected item IDs and decisions alongside those files. Refresh the bundles before importing an updated addon snapshot.

## Item metadata checkpoint

Fetched both Forever tooltip locales for 1,819 incoming IDs through the existing verifier cache with a 0.3-second delay. Classified 1,705 candidates in scope, including 1,302 equipment pieces, 263 recipes, 131 quest items and 9 tokens. Set or quest classification can also use an explicit AtlasLoot token or quest objective annotation. Six candidates had no usable tooltip and remain unresolved. The remaining 108 candidates fall outside the requested item scope. German names come from the Forever tooltip when available, and printed class restrictions come from the enUS tooltip.

## Bundle import checkpoint

Ran a dry run and apply for every one of the 31 WORLD bundles. Neither pass emitted errors, warnings or merge conflicts. `--items-file` placed newly seen IDs in flat `data/items/loot_<instance>.json` files. Shared items retain the file chosen by the first bundle that introduces them. Existing item files retain their established IDs. A comparison with the pre-import snapshot confirmed that all 714 verified items and all existing instance and boss keys survived unchanged at their protected fields. Generated Lua came from `tools/build_data.py`.

## Verification checkpoint

Ran Forever fetch, report and confirmation for 1,715 new or changed items. Wowhead confirmed 351. Another 1,364 had usable tooltip fields with at least one source or field still unconfirmed. The NPC-only world run found 324 matches and 31 name or zone mismatches. The verifier retains populated fields in confirmation mode and the existing verified catalog passed a record-by-record comparison.

The coverage review restored 30 unverified drop locations to their named containers in Dire Maul, Blackrock Depths and Stratholme. DungeonJournal's named chest rows carry both `lootChest` and `trash`. Its blacksmithing plans rows explicitly identify the plans containers. The corrected extractor preserves both types and the item and NPC verification commands were rerun.

The Dire Maul tribute chest uses the existing `GORDOK_TRIBUTE` key and retains its original order. AtlasLoot's shorter name and DungeonJournal's longer chest name both refer to that encounter.

## Generated Lua size

| Items.lua measurement | Bytes |
| --- | ---: |
| Original catalog | 940,979 |
| Expanded verified catalog with refs | 2337330 |
| Expanded verified catalog after omitting refs | 1424521 |
| Bytes saved in expanded catalog | 912809 |

The generator omits research references from every generated Lua table. The JSON catalog preserves provenance. A regression test covers nested references and confirms the input data stays intact.
