# WoW Forever addon extraction · 2026-12-10

- [x] Phase 0 · Inventory and availability
- [x] Phase 1 · Extractor and synthetic tests
- [x] Phase 2 · Baseline gap and source agreement
- [x] Phase 3 · Forever item metadata
- [x] Phase 4 · WORLD bundles and import
- [x] Phase 5 · Wowhead verification
- [x] Phase 6 · Generated size and refs
- [x] Phase 7 · Checks and documentation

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
| BLACKROCK_DEPTHS | 19 → 36 | 47 → 203 | 156 | — | 21 | 12 |
| BLACKROCK_SPIRE | 21 → 28 | 78 → 229 | 150 | — | 15 | 6 |
| CITY_OF_DALARAN | 0 → 8 | 0 → 37 | 37 | 2959 | 8 | 8 |
| DIRE_MAUL | 20 → 24 | 59 → 213 | 153 | — | 19 | 5 |
| EXCAVATION_SITE_WETLANDS | 0 → 3 | 0 → 19 | 19 | 2998 | 3 | 3 |
| GNOMEREGAN | 0 → 7 | 0 → 76 | 76 | 90 | 5 | 7 |
| HALL_OF_THANES | 0 → 4 | 0 → 13 | 13 | 3065 | 4 | 4 |
| HYJAL_SUMMIT | 0 → 13 | 0 → 59 | 59 | 2981 | 0 | 13 |
| KROLDOK_STRONGHOLD | 1 → 7 | 0 → 35 | 35 | 3039 | 5 | 6 |
| MARAUDON | 2 → 11 | 8 → 70 | 62 | — | 8 | 9 |
| ONYXIAS_LAIR | 1 → 1 | 0 → 12 | 12 | — | 1 | 0 |
| RAGEFIRE_CHASM | 0 → 4 | 0 → 23 | 23 | 389 | 4 | 4 |
| RAZORFEN_DOWNS | 0 → 7 | 0 → 55 | 55 | 129 | 6 | 7 |
| RAZORFEN_KRAUL | 0 → 9 | 0 → 68 | 68 | 47 | 6 | 9 |
| RUINS_OF_LORDAERON | 0 → 7 | 0 → 30 | 30 | 2999 | 7 | 7 |
| SCARLET_MONASTERY | 0 → 12 | 0 → 114 | 114 | 189 | 7 | 11 |
| SCHOLOMANCE | 15 → 17 | 59 → 168 | 106 | — | 14 | 2 |
| SHADOWFANG_KEEP | 0 → 13 | 0 → 71 | 71 | 33 | 8 | 11 |
| SHAPERS_TERRACE | 8 → 11 | 8 → 38 | 27 | 3001 | 11 | 3 |
| STRATHOLME | 18 → 22 | 73 → 226 | 152 | — | 19 | 4 |
| SUNKEN_TEMPLE | 1 → 17 | 8 → 80 | 72 | — | 8 | 15 |
| THE_DEADMINES | 0 → 10 | 0 → 106 | 106 | 36 | 8 | 9 |
| THE_DROWNED_CITY | 0 → 9 | 0 → 35 | 35 | 2970 | 6 | 9 |
| THE_STOCKADE | 0 → 6 | 0 → 75 | 75 | 34 | 5 | 6 |
| ULDAMAN | 0 → 14 | 0 → 80 | 79 | 70 | 8 | 10 |
| WAILING_CAVERNS | 0 → 9 | 0 → 47 | 47 | 43 | 8 | 9 |
| ZULFARRAK | 2 → 14 | 7 → 86 | 79 | — | 8 | 12 |

Found 204 item/instance pairs with conflicting source lists and 89 instance or boss field disagreements. Candidate counts precede quality, scope, tooltip and conflict review.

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
- `THE_DEADMINES/MR_SMITE` encounterId variants had catalog None. master [2745], journal [164, 2745]. Selected 2745.
- `THE_DEADMINES/CAPTAIN_GREENSKIN` encounterId variants had catalog None. master [2744], journal [166, 2744]. Selected 2744.
- `THE_DEADMINES/EDWIN_VANCLEEF` encounterId variants had catalog None. master [2747], journal [167, 2747]. Selected 2747.
- `THE_DEADMINES/COOKIE` encounterId variants had catalog None. master [2746], journal [165, 2746]. Selected 2746.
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
- `CITY_OF_DALARAN/LYN_THE_IGNORED` kind had catalog None. master EVENT, journal QUEST, atlas RARE. Selected EVENT.
- `CITY_OF_DALARAN/ARCANIC_ENIGMA` boss name had catalog None. master Arcanic Enigma, master Mana Elemental, journal Arcanic Enigma, atlas Arcanic Enigma. Selected Arcanic Enigma.
- `CITY_OF_DALARAN/ARCANIC_ENIGMA` npcId had catalog None. master 246016, master 14689, journal 246016. Selected 246016.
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
- `SCHOLOMANCE/RAS_FROSTWHISPER` boss name had catalog Ras Frostwhisper. master Ras Frostwhisperer, journal Ras Frostwhisper, atlas Ras Frostwhisper. Selected Ras Frostwhisper.
- `SCHOLOMANCE/KORMOK` kind had catalog QUEST. journal RARE. Selected QUEST.
- `SHAPERS_TERRACE` name had catalog Shaper's Terrace. master The Shaper's Terrace, journal Shaper's Terrace, atlas Shaper's Terrace. Selected Shaper's Terrace.
- `SHAPERS_TERRACE/IZHAREL_AND_TORREL` boss name had catalog None. master Ravasaur Hunters, journal Izha'Rel and Tor'Rel, atlas Izha'Rel and Tor'Rel. Selected Ravasaur Hunters.
- `SHAPERS_TERRACE/IZHAREL_AND_TORREL` npcId had catalog None. master 261811, journal 253218. Selected 261811.

## Excluded source tables

- City of Dalaran/Mana Wraith — Omitted by DungeonMaster's active curated boss order. `DungeonMaster-2.1.1/DungeonMaster/Data.lua:677`
- Excavation Site: Wetlands/Highland Horror — Omitted by DungeonMaster's active curated boss order. `DungeonMaster-2.1.1/DungeonMaster/Data.lua:682`
- BlackwingLair — Legacy raid or world table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:6512`
- Dire Maul: East/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Dire Maul: North/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Dire Maul: West/Revanchion — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:4311`
- Dire Maul: West/Shen'dralar Provisioner — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:4325`
- Dire Maul: West/Keys — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:66`
- Maraudon/Quest Rewards — Quest reward, vendor, key index or Classic event table. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:2702`
- Maraudon/The Nameless Prophet — Entrance-area encounter outside the instance. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:2721`
- Maraudon/Kolk — Entrance-area encounter outside the instance. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:2734`
- Maraudon/Gelk — Entrance-area encounter outside the instance. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:2747`
- Maraudon/Magra — Entrance-area encounter outside the instance. `AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua:2760`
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

## Import outcome

15 → 31 instance records, 112 → 355 encounters, and 851 → 2556 catalog items.
1705 new items, 10 existing unverified items with new sources and 2853 new structured drop edges. Wowhead confirmed 351 new items.

| Instance | Bosses before → after | Drop items before → after | Map ID filled | Floor IDs filled | Encounter IDs filled | NPC IDs filled |
| --- | ---: | ---: | ---: | --- | ---: | ---: |
| ALCAZ_PRISON | 2 → 5 | 3 → 28 | 2994 | — | 5 | 3 |
| BARROW_DEEPS | 0 → 8 | 0 → 21 | 3052 | — | 0 | 8 |
| BLACKFATHOM_DEEPS | 0 → 8 | 0 → 98 | 48 | 221, 222, 223 | 7 | 8 |
| BLACKMAW_HOLD | 2 → 12 | 3 → 47 | 2974 | — | 7 | 10 |
| BLACKROCK_DEPTHS | 19 → 36 | 47 → 189 | — | 242, 243 | 21 | 12 |
| BLACKROCK_SPIRE | 21 → 28 | 78 → 211 | — | — | 15 | 6 |
| CITY_OF_DALARAN | 0 → 8 | 0 → 37 | 2959 | — | 8 | 8 |
| DIRE_MAUL | 20 → 23 | 59 → 191 | — | 235, 236, 237, 238, 239, 240 | 19 | 3 |
| EXCAVATION_SITE_WETLANDS | 0 → 3 | 0 → 19 | 2998 | — | 3 | 3 |
| GNOMEREGAN | 0 → 7 | 0 → 70 | 90 | 226, 227, 228, 229 | 5 | 7 |
| HALL_OF_THANES | 0 → 4 | 0 → 13 | 3065 | — | 4 | 4 |
| HYJAL_SUMMIT | 0 → 13 | 0 → 59 | 2981 | — | 0 | 11 |
| KROLDOK_STRONGHOLD | 1 → 7 | 0 → 34 | 3039 | — | 5 | 6 |
| MARAUDON | 2 → 11 | 8 → 68 | — | 280, 281 | 8 | 9 |
| ONYXIAS_LAIR | 1 → 1 | 0 → 12 | — | — | 1 | 0 |
| RAGEFIRE_CHASM | 0 → 4 | 0 → 23 | 389 | 213 | 4 | 4 |
| RAZORFEN_DOWNS | 0 → 7 | 0 → 53 | 129 | 300 | 6 | 7 |
| RAZORFEN_KRAUL | 0 → 9 | 0 → 68 | 47 | 301 | 6 | 9 |
| RUINS_OF_LORDAERON | 0 → 7 | 0 → 30 | 2999 | — | 7 | 7 |
| SCARLET_MONASTERY | 0 → 12 | 0 → 112 | 189 | 302, 303, 304, 305 | 7 | 11 |
| SCHOLOMANCE | 15 → 17 | 59 → 152 | — | 306, 307, 308, 309 | 14 | 2 |
| SHADOWFANG_KEEP | 0 → 13 | 0 → 70 | 33 | 310, 313, 315, 316 | 8 | 11 |
| SHAPERS_TERRACE | 8 → 11 | 8 → 37 | 3001 | — | 11 | 3 |
| STRATHOLME | 18 → 22 | 73 → 195 | — | 317, 318 | 19 | 3 |
| SUNKEN_TEMPLE | 1 → 17 | 8 → 80 | — | — | 8 | 15 |
| THE_DEADMINES | 0 → 10 | 0 → 103 | 36 | 291, 292 | 8 | 9 |
| THE_DROWNED_CITY | 0 → 9 | 0 → 35 | 2970 | — | 6 | 9 |
| THE_STOCKADE | 0 → 6 | 0 → 75 | 34 | 225 | 5 | 6 |
| ULDAMAN | 0 → 14 | 0 → 76 | 70 | 230, 231 | 8 | 10 |
| WAILING_CAVERNS | 0 → 9 | 0 → 47 | 43 | 279 | 8 | 9 |
| ZULFARRAK | 2 → 14 | 7 → 85 | — | — | 8 | 12 |

### In-game checks and coverage gaps

- Read the eighth `GetInstanceInfo()` return in the newly populated maps. `ALCAZ_PRISON` 2994, `BARROW_DEEPS` 3052, `BLACKFATHOM_DEEPS` 48, `BLACKMAW_HOLD` 2974, `CITY_OF_DALARAN` 2959, `EXCAVATION_SITE_WETLANDS` 2998, `GNOMEREGAN` 90, `HALL_OF_THANES` 3065, `HYJAL_SUMMIT` 2981, `KROLDOK_STRONGHOLD` 3039, `RAGEFIRE_CHASM` 389, `RAZORFEN_DOWNS` 129, `RAZORFEN_KRAUL` 47, `RUINS_OF_LORDAERON` 2999, `SCARLET_MONASTERY` 189, `SHADOWFANG_KEEP` 33, `SHAPERS_TERRACE` 3001, `THE_DEADMINES` 36, `THE_DROWNED_CITY` 2970, `THE_STOCKADE` 34, `ULDAMAN` 70, `WAILING_CAVERNS` 43.
- Read `C_Map.GetBestMapForUnit('player')` on each floor of `ALCAZ_PRISON`, `BARROW_DEEPS`, `BLACKMAW_HOLD`, `BLACKROCK_SPIRE`, `CITY_OF_DALARAN`, `EXCAVATION_SITE_WETLANDS`, `HALL_OF_THANES`, `HYJAL_SUMMIT`, `KROLDOK_STRONGHOLD`, `ONYXIAS_LAIR`, `RUINS_OF_LORDAERON`, `SHAPERS_TERRACE`, `SUNKEN_TEMPLE`, `THE_DROWNED_CITY`, `ZULFARRAK`.
- Missing entrance zones. `BARROW_DEEPS`.
- Capture the first `ENCOUNTER_START` argument for the unresolved encounters and the variant IDs listed above. Rare spawns, objects and scripted events may emit no encounter event.
- Recheck branching routes in Maraudon and Hyjal Summit. Maraudon wing assignments cover the explicit route descriptions in the journal. Hyjal's addon tables do not link bosses to named wings. Existing stored order values take precedence where source order differs.
- Journal encounter IDs are resolved dynamically at runtime in the supplied addon. The static extraction has no independent journal-only numeric IDs to list. DungeonEncounter variants in the disagreement list have live-event consumers.
- `BARROW_DEEPS` has no imported loot in scope for Ravus and Darlissa, Well of Sorrow, Del'lynar Songwood, Sonya Darkhallow.
- `HYJAL_SUMMIT` has no imported loot in scope for Ancient of Decay, Time-Lost Battalion, Sylvestris Dusksong, Elder Minderel, Council of Thorns, The Wild King, Nythus the Dreambound.

Wowhead's raid rewards guide still leaves boss loot tables blank where drops have not been seen in-game. [Hyjal Summit rewards guide](https://www.wowhead.com/forever/guide/raids/hyjal-summit/rewards-loot-item-levels)

#### Dungeon encounters with no in-scope drop edge

The source may list these encounters without loot, or list only drops outside the item scope. The Chest of the Seven loot is grouped under The Seven in the catalog, following DungeonMaster's encounter table and DungeonJournal's description of the same reward chest.

- `BLACKROCK_DEPTHS` · Watchman Doomgrip, The Vault, Chest of The Seven
- `GNOMEREGAN` · Techbot
- `MARAUDON` · Veng, Maraudos
- `RAZORFEN_DOWNS` · Henry Stern
- `SCARLET_MONASTERY` · Doan's Strongbox
- `SCHOLOMANCE` · Blood Steward of Kirtonos
- `STRATHOLME` · Stratholme Courier
- `SUNKEN_TEMPLE` · Gasher, Hukku, Loro, Mijan, Zolo, Zul'Lor
- `THE_DEADMINES` · Defias Gunpowder
- `ULDAMAN` · Baelog's Chest
- `ZULFARRAK` · Sandfury Executioner

#### Encounters with no runtime ID

- `BARROW_DEEPS` · CHILLHOWL, KHALITH_THE_DREADSPINNER, AMETHRAX, RAVUS_AND_DARLISSA, ELDER_TANGLECLAW, WELL_OF_SORROW, DELLYNAR_SONGWOOD, SONYA_DARKHALLOW
- `BLACKFATHOM_DEEPS` · BARON_AQUANIS
- `BLACKMAW_HOLD` · MOONTOUCHED_WANDERER, TUNNELWEB_MATRIARCH, MOPES, SABELLA_NO_EYES, GORTEK_THE_APPRENTICE
- `BLACKROCK_DEPTHS` · GOROSH_THE_DERVISH, VEREK, PANZOR_THE_INVINCIBLE, SECRET_SAFE, OKTHOR_THE_BREAKER, DARK_COFFER, GRIZZLE, EVISCERATOR, ANUBSHIAH, HEDRUM_THE_CREEPER, PLANS, THELDREN, WATCHMAN_DOOMGRIP, GUZZLER, CHEST_OF_THE_SEVEN
- `BLACKROCK_SPIRE` · SPIRESTONE_LORD_MAGUS, GYTH, GHOK_BASHGUUD, MOR_GRAYHOOF, SPIRESTONE_BATTLE_LORD, JED_RUNEWATCHER, LARGE_MITHRIL_BOUND_CHEST, SPIRESTONE_BUTCHER, CRYSTAL_FANG, BANNOK_GRIMAXE, BURNING_FELGUARD, GORALUK_ANVILCRACK, DARKSTONE_TABLET
- `DIRE_MAUL` · KNOT_THIMBLEJACKS_CACHE, GORDOK_TRIBUTE, ISALIEN, FERRA
- `GNOMEREGAN` · TECHBOT, DARK_IRON_AMBASSADOR
- `HYJAL_SUMMIT` · BANDALAR, ANCIENT_OF_DECAY, TIME_LOST_BATTALION, SYLVESTRIS_DUSKSONG, OLD_GLOOMLURKER, GHARALIS_THE_ABYSSAL, KATHRIS_THE_HAUNTED, ELDER_MINDEREL, ANARA_CHILLWIND, TRACKER_STILLWIND, COUNCIL_OF_THORNS, THE_WILD_KING, NYTHUS_THE_DREAMBOUND
- `KROLDOK_STRONGHOLD` · BOSSMAN_TOOF, KROOG
- `MARAUDON` · VENG, MARAUDOS, MESHLOK_THE_HARVESTER
- `RAZORFEN_DOWNS` · HENRY_STERN
- `RAZORFEN_KRAUL` · RAZORFEN_SPEARHIDE, BLIND_HUNTER, EARTHCALLER_HALMGAR
- `SCARLET_MONASTERY` · SCARLET_COMMANDER_MOGRAINE, AZSHIR_THE_SLEEPLESS, FALLEN_CHAMPION, IRONSPINE, DOANS_STRONGBOX
- `SCHOLOMANCE` · OLD_TREASURE_CHEST, BLOOD_STEWARD_OF_KIRTONOS, DEATH_KNIGHT_DARKREAVER
- `SHADOWFANG_KEEP` · FEL_STEED_SHADOW_CHARGER, ARUGALS_VOIDWALKER, DEATHSWORN_CAPTAIN, JORDANS_SMITHING_HAMMER, THE_BOOK_OF_UR
- `STRATHOLME` · SOTHOS_AND_JARIENS_HEIRLOOMS, PLANS, STRATHOLME_COURIER
- `SUNKEN_TEMPLE` · GASHER, HUKKU, LORO, MIJAN, ZOLO, ZULLOR, ATALAI_DEFENDERS, OGOM_THE_WRETCHED, SPAWN_OF_HAKKAR
- `THE_DEADMINES` · SNEEDS_SHREDDER, DEFIAS_GUNPOWDER
- `THE_DROWNED_CITY` · UMBRA, GILL, PYROMANCER_BRAXTON
- `THE_STOCKADE` · BRUEGAL_IRONKNUCKLE
- `ULDAMAN` · OLAF, ERIC_THE_SWIFT, BAELOGS_CHEST, CONSPICUOUS_URN, SHADOWFORGE_CACHE, TABLET_OF_WILL
- `WAILING_CAVERNS` · DEVIATE_FAERIE_DRAGON
- `ZULFARRAK` · SANDFURY_EXECUTIONER, SERGEANT_BLY, RUUZLU, ZERILLIS, SANDARR_DUNEREAVER, DUSTWRAITH

#### Encounters with no creature ID

- `BLACKROCK_DEPTHS` · SECRET_SAFE, DARK_COFFER, PLANS, RING_OF_LAW, GUZZLER, THE_VAULT, CHEST_OF_THE_SEVEN
- `BLACKROCK_SPIRE` · LARGE_MITHRIL_BOUND_CHEST, DARKSTONE_TABLET
- `DIRE_MAUL` · KNOT_THIMBLEJACKS_CACHE, GORDOK_TRIBUTE
- `HYJAL_SUMMIT` · TIME_LOST_BATTALION, COUNCIL_OF_THORNS
- `SCARLET_MONASTERY` · DOANS_STRONGBOX
- `SCHOLOMANCE` · OLD_TREASURE_CHEST
- `SHADOWFANG_KEEP` · JORDANS_SMITHING_HAMMER, THE_BOOK_OF_UR
- `STRATHOLME` · SOTHOS_AND_JARIENS_HEIRLOOMS, PLANS
- `SUNKEN_TEMPLE` · ATALAI_DEFENDERS
- `THE_DEADMINES` · DEFIAS_GUNPOWDER
- `ULDAMAN` · BAELOGS_CHEST, CONSPICUOUS_URN, SHADOWFORGE_CACHE, TABLET_OF_WILL

## Item scope and verification

The post-import item report covered the new and changed items. CONFIRMED 351, FIELDS_ONLY 1364.
Previously verified items were immutable. See the [previous verification report](2026-12-09-wowhead-verification.md) for untouched baseline items.

1364 imported or updated items remain unverified. The entire catalog has 1491 unverified items.

- German name absent (982). 862, 1488, 1727, 1975, 1992, 2040, 2262, 2662, 2663, 3456, 4438, 5616, 5756, 5819, 6440, 6690, 6692, 6694, 6695, 6696, 6697, 7684, 7685, 7686, 7687, 7688, 7689, 7690, 7691, 7708, 7709, 7710, 7711, 7712, 7713, 7714, 7717, 7718, 7719, 7720, 7721, 7722, 7723, 7724, 7728, 7729, 7731, 7736, 7752, 7753, 7754, 7755, 7756, 7757, 7758, 7759, 7760, 7761, 7786, 7787, 8225, 8226, 9243, 9379, 9381, 9383, 9384, 9386, 9387, 9388, 9389, 9390, 9391, 9392, 9393, 9394, 9396, 9397, 9398, 9399, 9400, 9401, 9403, 9404, 9406, 9407, 9408, 9409, 9410, 9411, 9412, 9413, 9414, 9415, 9416, 9418, 9419, 9420, 9422, 9423, 9424, 9425, 9426, 9427, 9428, 9429, 9430, 9431, 9432, 9447, 9448, 9455, 9456, 9457, 9458, 9459, 9461, 9465, 9467, 9470, 9473, 9474, 9475, 9476, 9477, 9478, 9479, 9480, 9481, 9482, 9483, 9484, 9485, 9487, 9489, 9491, 9492, 9508, 9510, 9511, 9512, 9640, 9641, 10328, 10329, 10330, 10331, 10332, 10333, 10454, 10567, 10570, 10571, 10572, 10573, 10574, 10578, 10581, 10582, 10583, 10584, 10623, 10624, 10625, 10626, 10627, 10628, 10629, 10630, 10631, 10632, 10633, 10634, 10758, 10760, 10761, 10762, 10763, 10764, 10765, 10766, 10767, 10768, 10769, 10770, 10771, 10772, 10774, 10775, 10776, 10777, 10780, 10781, 10782, 10783, 10784, 10785, 10786, 10787, 10788, 10795, 10796, 10797, 10798, 10799, 10800, 10801, 10802, 10803, 10804, 10805, 10806, 10807, 10808, 10828, 10835, 10836, 10837, 10838, 10842, 10843, 10844, 10845, 10846, 10847, 11086, 11118, 11310, 11311, 11624, 11625, 11627, 11628, 11629, 11630, 11631, 11632, 11633, 11634, 11635, 11665, 11675, 11677, 11678, 11679, 11685, 11686, 11702, 11703, 11722, 11728, 11729, 11730, 11731, 11735, 11742, 11744, 11745, 11747, 11749, 11750, 11764, 11765, 11766, 11767, 11784, 11785, 11786, 11802, 11803, 11805, 11807, 11808, 11809, 11812, 11814, 11816, 11817, 11820, 11824, 11839, 11842, 11920, 11921, 11922, 11923, 11924, 11925, 11926, 11927, 11929, 11930, 11931, 11932, 11934, 11935, 12243, 12463, 12464, 12465, 12466, 12469, 12470, 12471, 12527, 12528, 12531, 12532, 12535, 12542, 12546, 12547, 12549, 12550, 12551, 12552, 12556, 12557, 12582, 12583, 12589, 12603, 12604, 12605, 12608, 12609, 12621, 12626, 12634, 12637, 12654, 12791, 12793, 12871, 12905, 12926, 12952, 12953, 12960, 12964, 12965, 12967, 12968, 12969, 13143, 13161, 13162, 13163, 13166, 13167, 13169, 13173, 13179, 13181, 13182, 13183, 13184, 13185, 13198, 13203, 13204, 13205, 13206, 13210, 13212, 13218, 13244, 13255, 13257, 13258, 13259, 13260, 13261, 13283, 13284, 13286, 13344, 13345, 13359, 13361, 13372, 13374, 13375, 13376, 13377, 13380, 13383, 13384, 13385, 13386, 13387, 13388, 13389, 13390, 13391, 13392, 13394, 13395, 13398, 13399, 13401, 13402, 13403, 13405, 13408, 13409, 13505, 13515, 13524, 13525, 13526, 13527, 13528, 13529, 13530, 13531, 13532, 13533, 13534, 13535, 13537, 13538, 13539, 13944, 13952, 13953, 13955, 13957, 13983, 14024, 14340, 14487, 14502, 14522, 14528, 14531, 14536, 14537, 14538, 14541, 14545, 14576, 14577, 14611, 14614, 14626, 14629, 14631, 14632, 14633, 14636, 14637, 14638, 17061, 17064, 17068, 17075, 17707, 17710, 17711, 17714, 17715, 17717, 17718, 17719, 17728, 17730, 17732, 17734, 17736, 17737, 17738, 17739, 17740, 17741, 17742, 17744, 17745, 17746, 17748, 17749, 17750, 17751, 17752, 17755, 17766, 17767, 17780, 17943, 18043, 18047, 18082, 18083, 18103, 18104, 18295, 18298, 18301, 18302, 18305, 18306, 18308, 18310, 18311, 18312, 18313, 18318, 18319, 18320, 18321, 18324, 18325, 18326, 18328, 18337, 18338, 18339, 18340, 18343, 18344, 18345, 18346, 18347, 18351, 18352, 18353, 18354, 18370, 18373, 18374, 18376, 18379, 18382, 18384, 18387, 18388, 18390, 18394, 18396, 18397, 18425, 18450, 18451, 18459, 18460, 18462, 18463, 18464, 18475, 18476, 18477, 18478, 18479, 18480, 18481, 18482, 18483, 18484, 18485, 18493, 18496, 18498, 18502, 18503, 18505, 18521, 18523, 18526, 18528, 18529, 18532, 18533, 18682, 18683, 18684, 18689, 18693, 18694, 18695, 18696, 18697, 18698, 18699, 18702, 18718, 18720, 18728, 18729, 18730, 18734, 18735, 18737, 18739, 18740, 18744, 18745, 18754, 18755, 18756, 18757, 18758, 18759, 19507, 19508, 19509, 22204, 22205, 22208, 22212, 22223, 22225, 22242, 22245, 22247, 22256, 22257, 22266, 22269, 22270, 22271, 22275, 22301, 22302, 22303, 22304, 22305, 22306, 22311, 22313, 22314, 22317, 22318, 22325, 22326, 22330, 22335, 22337, 22343, 22345, 22394, 22406, 22407, 22410, 22412, 22472, 249523, 271207, 271214, 271718, 273022, 273023, 273024, 273025, 273026, 273027, 273028, 273029, 273030, 273031, 273032, 273033, 273034, 273035, 273036, 273037, 273038, 273039, 273040, 273041, 273042, 273043, 273044, 273045, 273046, 273047, 273048, 273049, 273051, 273052, 273053, 273054, 273055, 274043, 274291, 274292, 274293, 274294, 274295, 274380, 274381, 274385, 274425, 274428, 274430, 274431, 274432, 274484, 274485, 274598, 274599, 274600, 274601, 274602, 274603, 274604, 274605, 274606, 274607, 274608, 274609, 274610, 274611, 274612, 274613, 274614, 274615, 274638, 274639, 274641, 274642, 274643, 274644, 274645, 274646, 274647, 274648, 274651, 274652, 274653, 274654, 274655, 274657, 274658, 274659, 274660, 274995, 274996, 274997, 274998, 274999, 275000, 275001, 275002, 275003, 275004, 275005, 275006, 275007, 275008, 275009, 275010, 275864, 276069, 276394, 276395, 276397, 276398, 276399, 276403, 276419, 276455, 276456, 276732, 276733, 276734, 276735, 276736, 276737, 276738, 276739, 276740, 276741, 276742, 276745, 276877, 276879, 277117, 278202, 278203, 278204, 278205, 278206, 278207, 278208, 278209, 278210, 278211, 278212, 278226, 278227, 278228, 278299, 278302, 278303, 278304, 278305, 278306, 278309, 278413, 278414, 278416, 278417, 278418, 278419, 278420, 278421, 278422, 278424, 278425, 278426, 278428, 278430, 278431, 278432, 278433, 278434, 278435, 278436, 278438, 278439, 278440, 278442, 278449, 278450, 278504, 278509, 278514, 278519, 278548, 278549, 278550, 278551, 278552, 278553, 278555, 278611, 278657, 278664, 278668, 278669, 278914, 278918, 278920, 278921, 278934, 278936, 278938, 278939, 278942, 278958, 278960, 278962, 278963, 278992, 279491, 279493, 279857, 279863, 280009, 280011, 280012, 280013, 280014, 280015, 280016, 280017, 280019, 280021, 280023, 280025, 280026, 280029, 280031, 280045, 280056, 280058, 280060, 280062, 280063, 280064, 280065, 280066, 280067, 280068, 280069, 280070, 280071, 280072, 280073, 280074, 280075, 280076, 280077, 280078, 280079, 280080, 280081, 280082, 280083, 280084, 280085, 280086, 280206, 284587, 286428, 286429, 286430, 286646, 286649, 286650, 286651, 286658, 286662, 286977, 286979, 286980, 286981, 286982, 286983, 286984, 286985, 286986, 286987, 286988, 286989, 286990, 286991, 286992, 286993, 286994, 286995, 286996, 286997, 286998, 286999, 287000, 287001, 287002, 287003, 287004, 287005, 287006, 287007, 287008, 287009, 287010, 287011, 287012, 287013, 287014, 287015, 287016, 287017, 287018, 287019, 287020, 287021, 287022, 287023, 287024, 287025, 287026, 287028, 287029, 287030, 287031, 287032, 287033, 287034, 287035, 287036, 287037, 287038, 287039, 287040, 287041, 287042, 287043, 287044, 287045, 287046, 287068
- At least one drop or other source unconfirmed (748). 776, 862, 932, 1076, 1318, 1454, 1481, 1482, 1483, 1484, 1486, 1488, 1489, 1491, 1727, 1925, 1926, 1927, 1928, 1929, 1930, 1934, 1935, 1936, 1943, 1944, 1945, 1951, 1958, 1959, 1974, 1975, 1976, 1978, 1992, 2034, 2039, 2040, 2205, 2262, 2264, 2271, 2292, 2549, 2567, 2801, 2807, 3194, 3413, 3414, 3415, 3416, 3417, 3569, 4408, 4409, 4410, 4412, 4414, 4415, 4416, 4417, 4438, 4676, 5442, 5616, 5756, 5786, 5787, 5819, 5824, 5881, 6212, 6283, 6341, 6440, 6641, 6642, 6716, 6895, 7091, 7495, 7560, 7666, 7669, 7671, 7727, 7728, 7729, 7730, 7736, 7742, 7752, 7753, 7754, 7755, 7757, 7758, 7759, 7760, 7761, 7786, 7787, 8157, 8225, 8226, 8623, 9243, 9280, 9281, 9282, 9316, 9326, 9381, 9383, 9384, 9386, 9391, 9392, 9393, 9394, 9396, 9397, 9398, 9399, 9400, 9401, 9403, 9404, 9406, 9420, 9422, 9423, 9424, 9425, 9426, 9427, 9428, 9429, 9430, 9431, 9432, 9465, 9479, 9480, 9481, 9482, 9483, 9484, 9485, 9486, 9487, 9488, 9489, 9490, 9491, 9508, 9509, 9510, 9511, 9512, 9523, 9738, 10328, 10329, 10330, 10331, 10332, 10333, 10400, 10401, 10402, 10413, 10567, 10570, 10571, 10572, 10573, 10574, 10578, 10581, 10582, 10583, 10584, 10623, 10624, 10625, 10626, 10627, 10628, 10629, 10630, 10631, 10632, 10633, 10634, 10660, 10663, 10780, 10781, 10782, 10783, 10784, 10785, 10786, 10787, 10788, 10795, 10796, 10797, 10838, 10842, 10843, 10844, 10845, 10846, 11312, 11446, 11464, 11611, 11614, 11615, 11732, 11733, 11734, 11736, 11737, 11827, 11828, 11920, 11921, 11922, 11923, 11925, 11926, 11927, 11929, 11945, 11946, 12243, 12358, 12463, 12464, 12465, 12466, 12527, 12528, 12531, 12532, 12535, 12542, 12546, 12547, 12549, 12550, 12551, 12552, 12556, 12557, 12696, 12728, 12806, 12827, 12830, 12845, 13053, 13250, 13260, 13359, 13483, 13494, 13520, 13920, 14448, 14495, 14512, 14513, 14536, 14611, 14614, 14626, 14629, 14631, 14632, 14633, 14636, 14637, 14638, 14666, 14794, 14904, 14922, 14948, 14960, 15637, 15642, 15733, 15749, 15759, 15768, 15770, 15773, 15775, 15776, 15777, 15781, 16048, 16049, 16052, 16053, 16216, 16244, 16247, 16248, 16249, 16250, 16254, 16255, 16671, 16673, 16680, 16681, 16683, 16684, 16685, 16696, 16697, 16702, 16703, 16704, 16705, 16710, 16714, 16715, 16716, 16722, 16735, 17061, 18082, 18083, 18295, 18298, 18332, 18333, 18334, 18337, 18338, 18339, 18340, 18343, 18344, 18354, 18356, 18357, 18358, 18359, 18360, 18361, 18362, 18363, 18364, 18401, 18414, 18415, 18416, 18417, 18418, 18450, 18451, 18459, 18460, 18462, 18463, 18464, 18493, 18496, 18498, 18514, 18515, 18516, 18517, 18518, 18519, 18592, 18654, 18655, 18658, 18661, 18682, 18683, 18684, 18697, 18698, 18699, 18702, 18718, 18720, 18744, 18745, 20019, 20022, 20025, 20085, 20400, 20606, 20607, 20608, 21524, 21525, 21984, 22046, 22205, 22206, 22256, 22301, 22305, 22317, 22318, 22330, 249523, 249524, 250183, 251340, 251341, 251342, 251343, 251344, 251345, 251346, 251347, 251348, 251349, 251350, 251351, 251352, 251353, 251354, 251360, 251361, 251362, 251363, 251364, 251375, 251376, 251377, 251378, 251379, 251380, 251381, 251382, 251383, 251384, 251398, 251399, 251400, 251401, 251402, 251403, 251404, 251405, 251407, 251451, 251452, 251453, 251467, 252455, 252456, 252512, 252513, 252514, 252515, 252771, 252772, 252773, 252774, 252775, 252776, 252777, 252778, 252779, 252780, 252781, 252782, 252792, 252793, 252794, 252795, 252796, 252797, 252798, 252799, 252800, 252801, 252802, 252803, 252814, 252815, 252816, 252817, 252818, 252819, 252820, 252821, 252822, 252823, 252824, 252825, 252843, 252844, 252845, 252846, 252847, 252867, 252868, 252869, 252870, 252871, 252891, 252893, 252894, 252895, 252896, 252897, 252898, 252899, 252918, 252919, 252920, 252937, 252938, 252939, 252940, 253902, 253904, 253906, 253908, 253910, 253912, 253938, 253940, 253942, 253944, 253946, 253948, 253976, 253978, 253980, 253982, 253984, 253986, 254038, 254040, 254042, 254044, 254046, 254048, 254096, 254098, 254100, 254102, 254106, 254140, 255730, 264213, 264229, 264230, 264231, 267086, 271718, 273103, 273109, 274092, 274642, 275001, 275002, 275003, 275007, 275008, 275009, 275010, 276631, 278202, 278203, 278204, 278205, 278206, 278207, 278208, 278209, 278210, 278211, 278212, 278226, 278227, 278228, 278299, 278302, 278303, 278304, 278305, 278306, 278309, 278413, 278414, 278416, 278417, 278418, 278419, 278420, 278421, 278422, 278424, 278425, 278426, 278428, 278430, 278431, 278432, 278433, 278434, 278435, 278436, 278438, 278439, 278440, 278442, 278449, 278450, 278504, 278509, 278514, 278519, 278548, 278549, 278550, 278551, 278552, 278553, 278555, 278611, 278657, 278664, 278668, 278669, 278914, 278918, 278920, 278921, 278934, 278936, 278938, 278939, 278942, 278958, 278960, 278962, 278963, 278992, 279028, 279029, 279030, 279031, 279032, 279033, 279040, 279041, 279042, 279491, 279493, 280012, 280013, 280014, 280026, 280029, 280031, 280206, 284587, 285292, 286977, 286978, 286979, 286980, 286981, 286982, 286983, 286984, 286985, 286986, 286987, 286988, 286989, 286990, 286991, 286992, 286993, 286994, 286995, 286996, 286997, 286998, 286999, 287000, 287001, 287002, 287003, 287004, 287005, 287006, 287007, 287008, 287009, 287010, 287011, 287012, 287013, 287014, 287015, 287016, 287017, 287018, 287019, 287020, 287021, 287022, 287023, 287024, 287025, 287026, 287028, 287029, 287030, 287031, 287032, 287033, 287034, 287035, 287036, 287037, 287038, 287039, 287040, 287041, 287042, 287043, 287044, 287045, 287046, 287068
- Tooltip and existing fields conflict (0). None
- Tooltips missing (0). None

#### Unresolved candidate items excluded from the catalog

- 11743 · Item 11743 · No usable enUS Forever tooltip. BLACKROCK_DEPTHS. `file:docs/source/AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua#L3332`
- 11768 · Incendic Bracers · No usable enUS Forever tooltip. BLACKROCK_DEPTHS. `file:docs/source/AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua#L3239` `file:docs/source/DungeonJournal3.0.5/ForeverDungeonJournal/Data/Dungeons.lua#L11060`
- 12588 · Item 12588 · No usable enUS Forever tooltip. BLACKROCK_SPIRE. `file:docs/source/AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua#L3931`
- 13148 · Item 13148 · No usable enUS Forever tooltip. BLACKROCK_SPIRE. `file:docs/source/AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua#L3768`
- 13950 · Item 13950 · No usable enUS Forever tooltip. SCHOLOMANCE. `file:docs/source/AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua#L4965`
- 14543 · Item 14543 · No usable enUS Forever tooltip. SCHOLOMANCE. `file:docs/source/AtlasLoot-Classic-Forever-1.6.5-101226-16001/AtlasLootClassic_DungeonsAndRaids/data.lua#L4614` `file:docs/source/DungeonMaster-2.1.1/DungeonMaster/Data.lua#L672`

## Creature verification and conflicting IDs

Wowhead boss and NPC results. MISMATCH 31, OK 324.
A creature tooltip can confirm the creature and zone. Encounter order and live event IDs still require a client check, so the extraction leaves boss records unverified.

- `DIRE_MAUL/GORDOK_TRIBUTE` proposed 14324, which Wowhead names Cho'Rush the Observer. Left empty.
- `DIRE_MAUL/KNOT_THIMBLEJACKS_CACHE` proposed 14338, which Wowhead names Knot Thimblejack. Left empty.
- `HYJAL_SUMMIT/TIME_LOST_BATTALION` proposed 3339, which Wowhead names Captain Thalo'thas Brightsun. Left empty.
- `HYJAL_SUMMIT/COUNCIL_OF_THORNS` proposed 250082, which Wowhead names Elder Sendariel. Left empty.
- `STRATHOLME/SOTHOS_AND_JARIENS_HEIRLOOMS` proposed 16101. Left empty.
- `BLACKROCK_DEPTHS/THE_SEVEN` npc 9039 · name is "Doom'rel".
- `STRATHOLME/BALNAZZAR` npc 10813 · name is 'Balnazzar'.
- `KROLDOK_STRONGHOLD/HANDLER_ASHKA` npc 259281 · name is 'War Handler Ashka'.
- `KROLDOK_STRONGHOLD/OVERSEER_MUGG` npc 258968 · name is 'Overlord Mugg'.
- `BLACKMAW_HOLD/BLACKMAW_BEHEMOTH` npc 247207 · Wowhead zone is None, expected one of ['Blackmaw Hold'].
- `SHAPERS_TERRACE/RAVASAUR_HUNTERS` npc 261811 · name is "Tor'Rel".
- `BARROW_DEEPS/CHILLHOWL` npc 259867 · Wowhead zone is None, expected one of ['Barrow Deeps'].
- `BARROW_DEEPS/KHALITH_THE_DREADSPINNER` npc 259902 · Wowhead zone is None, expected one of ['Barrow Deeps'].
- `BARROW_DEEPS/AMETHRAX` npc 259907 · Wowhead zone is None, expected one of ['Barrow Deeps'].
- `BARROW_DEEPS/RAVUS_AND_DARLISSA` npc 259905 · name is 'Ravus'. Wowhead zone is None, expected one of ['Barrow Deeps'].
- `BARROW_DEEPS/ELDER_TANGLECLAW` npc 259904 · Wowhead zone is None, expected one of ['Barrow Deeps'].
- `BARROW_DEEPS/WELL_OF_SORROW` npc 259866 · Wowhead zone is None, expected one of ['Barrow Deeps'].
- `BARROW_DEEPS/DELLYNAR_SONGWOOD` npc 259911 · Wowhead zone is None, expected one of ['Barrow Deeps'].
- `BARROW_DEEPS/SONYA_DARKHALLOW` npc 259912 · Wowhead zone is None, expected one of ['Barrow Deeps'].
- `HYJAL_SUMMIT/BANDALAR` npc 249790 · name is 'Bandalar, Summit Guardian'.
- `HYJAL_SUMMIT/ANCIENT_OF_DECAY` npc 250076 · Wowhead zone is None, expected one of ['Hyjal Summit'].
- `HYJAL_SUMMIT/SYLVESTRIS_DUSKSONG` npc 257638 · Wowhead zone is None, expected one of ['Hyjal Summit'].
- `HYJAL_SUMMIT/OLD_GLOOMLURKER` npc 250070 · Wowhead zone is None, expected one of ['Hyjal Summit'].
- `HYJAL_SUMMIT/GHARALIS_THE_ABYSSAL` npc 250075 · Wowhead zone is None, expected one of ['Hyjal Summit'].
- `HYJAL_SUMMIT/KATHRIS_THE_HAUNTED` npc 250077 · name is 'Kathris'.
- `HYJAL_SUMMIT/ELDER_MINDEREL` npc 253861 · Wowhead zone is None, expected one of ['Hyjal Summit'].
- `HYJAL_SUMMIT/ANARA_CHILLWIND` npc 249787 · Wowhead zone is None, expected one of ['Hyjal Summit'].
- `HYJAL_SUMMIT/TRACKER_STILLWIND` npc 250074 · Wowhead zone is None, expected one of ['Hyjal Summit'].
- `HYJAL_SUMMIT/THE_WILD_KING` npc 250079 · name is 'Valdrus Blackthorne'. Wowhead zone is None, expected one of ['Hyjal Summit'].
- `HYJAL_SUMMIT/NYTHUS_THE_DREAMBOUND` npc 250078 · Wowhead zone is None, expected one of ['Hyjal Summit'].
- `ONYXIAS_LAIR/ONYXIA` npc 10184 · Wowhead zone is None, expected one of ["Onyxia's Lair"].
- `MARAUDON/VENG` npc 13738 · Wowhead zone is None, expected one of ['Maraudon'].
- `MARAUDON/MARAUDOS` npc 13739 · Wowhead zone is None, expected one of ['Maraudon'].
- `GNOMEREGAN/TECHBOT` npc 6231 · Wowhead zone is None, expected one of ['Gnomeregan'].
- `SHADOWFANG_KEEP/FEL_STEED_SHADOW_CHARGER` npc 3864 · name is 'Fel Steed'.
- `ULDAMAN/THE_LOST_DWARVES` npc 6906 · name is 'Baelog'.

## Contested item sources

Existing drop edges and verified items take precedence. For new conflicting claims, an exact Forever tooltip source or agreement from two addons can override the single-source tie-break. A known top dropper does not establish a rate for another boss or for trash.

- `ALCAZ_PRISON` 276746 · no new edge. Excluded trash (Existing drop locations in this instance retained).
- `BLACKMAW_HOLD` 280081 · MOPES. Excluded trash (Forever tooltip confirms the competing location).
- `BLACKMAW_HOLD` 280082 · MOPES. Excluded trash (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 2662 · RIBBLY_SCREWSPIGOT. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 2663 · RIBBLY_SCREWSPIGOT. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11612 · RIBBLY_SCREWSPIGOT. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11633 · HEDRUM_THE_CREEPER. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11634 · HEDRUM_THE_CREEPER. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11635 · HEDRUM_THE_CREEPER. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11662 · no new edge. Excluded RING_OF_LAW (Verified catalog item retained).
- `BLACKROCK_DEPTHS` 11665 · OKTHOR_THE_BREAKER. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11675 · ANUBSHIAH. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11677 · ANUBSHIAH. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11678 · ANUBSHIAH. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11679 · EVISCERATOR. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11685 · EVISCERATOR. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11686 · EVISCERATOR. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11702 · GRIZZLE. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11703 · GRIZZLE. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11722 · GRIZZLE. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11726 · no new edge. Excluded RING_OF_LAW (Verified catalog item retained).
- `BLACKROCK_DEPTHS` 11728 · OKTHOR_THE_BREAKER. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11729 · HEDRUM_THE_CREEPER. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11730 · EVISCERATOR. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11731 · ANUBSHIAH. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11735 · HURLEY_BLACKBREATH. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11742 · RIBBLY_SCREWSPIGOT. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11755 · no new edge. Excluded WARDER_STILGISS (Verified catalog item retained).
- `BLACKROCK_DEPTHS` 11824 · OKTHOR_THE_BREAKER. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 11841 · no new edge. Excluded GENERAL_ANGERFORGE (Verified catalog item retained).
- `BLACKROCK_DEPTHS` 11920 · THE_SEVEN. Excluded CHEST_OF_THE_SEVEN (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_DEPTHS` 11921 · THE_SEVEN. Excluded CHEST_OF_THE_SEVEN (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_DEPTHS` 11922 · THE_SEVEN. Excluded CHEST_OF_THE_SEVEN (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_DEPTHS` 11923 · THE_SEVEN. Excluded CHEST_OF_THE_SEVEN (Conflicting single-source location lost the measured source tie-break), DARK_COFFER (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_DEPTHS` 11925 · THE_SEVEN. Excluded CHEST_OF_THE_SEVEN (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_DEPTHS` 11926 · THE_SEVEN. Excluded CHEST_OF_THE_SEVEN (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_DEPTHS` 11927 · THE_SEVEN. Excluded CHEST_OF_THE_SEVEN (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_DEPTHS` 11929 · THE_SEVEN. Excluded CHEST_OF_THE_SEVEN (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_DEPTHS` 12791 · PLUGGER_SPAZZRING. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 12793 · PLUGGER_SPAZZRING. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 18043 · HURLEY_BLACKBREATH. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 18044 · no new edge. Excluded GUZZLER (Verified catalog item retained).
- `BLACKROCK_DEPTHS` 18653 · PLUGGER_SPAZZRING. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 22242 · VEREK. Excluded WARDER_STILGISS (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 22254 · no new edge. Excluded DARK_COFFER (Existing drop locations in this instance retained), WATCHMAN_DOOMGRIP (Existing drop locations in this instance retained), trash (Existing drop locations in this instance retained).
- `BLACKROCK_DEPTHS` 22255 · no new edge. Excluded DARK_COFFER (Existing drop locations in this instance retained), WATCHMAN_DOOMGRIP (Existing drop locations in this instance retained), trash (Existing drop locations in this instance retained).
- `BLACKROCK_DEPTHS` 22257 · GOROSH_THE_DERVISH. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 22266 · GOROSH_THE_DERVISH. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 22270 · GRIZZLE. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 22271 · GOROSH_THE_DERVISH. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 22275 · HURLEY_BLACKBREATH. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 276877 · PLUGGER_SPAZZRING. Excluded GUZZLER (Forever tooltip confirms the competing location).
- `BLACKROCK_DEPTHS` 276884 · no new edge. Excluded WARDER_STILGISS (Existing drop locations in this instance retained).
- `BLACKROCK_DEPTHS` 277117 · GRIZZLE. Excluded RING_OF_LAW (Forever tooltip confirms the competing location).
- `BLACKROCK_SPIRE` 12606 · no new edge. Excluded SOLAKAR_FLAMEWREATH (Verified catalog item retained).
- `BLACKROCK_SPIRE` 13498 · no new edge. Excluded GORALUK_ANVILCRACK (Verified catalog item retained).
- `BLACKROCK_SPIRE` 13502 · no new edge. Excluded GORALUK_ANVILCRACK (Verified catalog item retained).
- `BLACKROCK_SPIRE` 16673 · trash. Excluded QUARTERMASTER_ZIGRIS (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_SPIRE` 16680 · trash. Excluded QUARTERMASTER_ZIGRIS (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_SPIRE` 16683 · trash. Excluded QUARTERMASTER_ZIGRIS (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_SPIRE` 16695 · no new edge. Excluded SOLAKAR_FLAMEWREATH (Verified catalog item retained).
- `BLACKROCK_SPIRE` 16696 · trash. Excluded QUARTERMASTER_ZIGRIS (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_SPIRE` 16703 · trash. Excluded QUARTERMASTER_ZIGRIS (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_SPIRE` 16716 · trash. Excluded QUARTERMASTER_ZIGRIS (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_SPIRE` 16717 · no new edge. Excluded trash (Verified catalog item retained).
- `BLACKROCK_SPIRE` 16735 · trash. Excluded QUARTERMASTER_ZIGRIS (Conflicting single-source location lost the measured source tie-break).
- `BLACKROCK_SPIRE` 18048 · no new edge. Excluded GORALUK_ANVILCRACK (Verified catalog item retained).
- `DIRE_MAUL` 7080 · no new edge. Excluded HYDROSPAWN (Verified catalog item retained).
- `DIRE_MAUL` 18401 · HYDROSPAWN. Excluded trash (Conflicting single-source location lost the measured source tie-break).
- `DIRE_MAUL` 18493 · GUARD_MOLDAR, GUARD_SLIPKIK. Excluded GUARD_FENGUS (Conflicting single-source location lost the measured source tie-break).
- `DIRE_MAUL` 18494 · no new edge. Excluded GUARD_FENGUS (Existing drop locations in this instance retained).
- `DIRE_MAUL` 18495 · no new edge. Excluded GORDOK_TRIBUTE (Verified catalog item retained), trash (Verified catalog item retained).
- `DIRE_MAUL` 18496 · GUARD_MOLDAR, GUARD_SLIPKIK. Excluded GUARD_FENGUS (Conflicting single-source location lost the measured source tie-break).
- `DIRE_MAUL` 18497 · no new edge. Excluded GUARD_FENGUS (Existing drop locations in this instance retained).
- `DIRE_MAUL` 18498 · GUARD_MOLDAR, GUARD_SLIPKIK. Excluded GUARD_FENGUS (Conflicting single-source location lost the measured source tie-break).
- `DIRE_MAUL` 18499 · no new edge. Excluded GORDOK_TRIBUTE (Verified catalog item retained), trash (Verified catalog item retained).
- `DIRE_MAUL` 18500 · no new edge. Excluded GORDOK_TRIBUTE (Verified catalog item retained), trash (Verified catalog item retained).
- `DIRE_MAUL` 18530 · no new edge. Excluded GORDOK_TRIBUTE (Verified catalog item retained), trash (Verified catalog item retained).
- `DIRE_MAUL` 18531 · no new edge. Excluded GORDOK_TRIBUTE (Verified catalog item retained), trash (Verified catalog item retained).
- `DIRE_MAUL` 18534 · no new edge. Excluded GORDOK_TRIBUTE (Verified catalog item retained), trash (Verified catalog item retained).
- `DIRE_MAUL` 18537 · no new edge. Excluded GORDOK_TRIBUTE (Verified catalog item retained), trash (Verified catalog item retained).
- `DIRE_MAUL` 18538 · no new edge. Excluded GORDOK_TRIBUTE (Existing drop locations in this instance retained), trash (Existing drop locations in this instance retained).
- `KROLDOK_STRONGHOLD` 275005 · NARGURK. Excluded trash (Forever tooltip confirms the competing location).
- `KROLDOK_STRONGHOLD` 275006 · NARGURK. Excluded trash (Forever tooltip confirms the competing location).
- `RAZORFEN_KRAUL` 6679 · RAZORFEN_SPEARHIDE. Excluded trash (Forever tooltip confirms the competing location).
- `SCARLET_MONASTERY` 10330 · HEROD, SCARLET_COMMANDER_MOGRAINE. Excluded trash (Conflicting single-source location lost the measured source tie-break).
- `SCHOLOMANCE` 12753 · no new edge. Excluded INSTRUCTOR_MALICIA (Verified catalog item retained), LADY_ILLUCIA_BAROV (Verified catalog item retained), LOREKEEPER_POLKELT (Verified catalog item retained), THE_RAVENIAN (Verified catalog item retained), trash (Verified catalog item retained).
- `SCHOLOMANCE` 12808 · no new edge. Excluded JANDICE_BAROV (Verified catalog item retained), LADY_ILLUCIA_BAROV (Verified catalog item retained), LOREKEEPER_POLKELT (Verified catalog item retained), RAS_FROSTWHISPER (Verified catalog item retained), RATTLEGORE (Verified catalog item retained), THE_RAVENIAN (Verified catalog item retained).
- `SCHOLOMANCE` 18761 · no new edge. Excluded DEATH_KNIGHT_DARKREAVER (Verified catalog item retained).
- `SCHOLOMANCE` 20520 · no new edge. Excluded trash (Verified catalog item retained).
- `SHADOWFANG_KEEP` 5943 · ARUGALS_VOIDWALKER. Excluded trash (Forever tooltip confirms the competing location).
- `SHAPERS_TERRACE` 280027 · no new edge. Excluded KING_OP (Existing drop locations in this instance retained).
- `STRATHOLME` 12811 · no new edge. Excluded ARCHIVIST_GALFORD (Verified catalog item retained), trash (Verified catalog item retained).
- `STRATHOLME` 13353 · no new edge. Excluded BALNAZZAR (Verified catalog item retained).
- `STRATHOLME` 18742 · no new edge. Excluded MALOR_THE_ZEALOUS (Existing drop locations in this instance retained).
- `STRATHOLME` 22334 · no new edge. Excluded BALNAZZAR (Existing drop locations in this instance retained).
- `SUNKEN_TEMPLE` 10783 · ATALAI_DEFENDERS. Excluded GASHER (Conflicting single-source location lost the measured source tie-break), HUKKU (Conflicting single-source location lost the measured source tie-break), LORO (Conflicting single-source location lost the measured source tie-break), MIJAN (Conflicting single-source location lost the measured source tie-break), ZOLO (Conflicting single-source location lost the measured source tie-break), ZULLOR (Conflicting single-source location lost the measured source tie-break).
- `SUNKEN_TEMPLE` 10784 · ATALAI_DEFENDERS. Excluded GASHER (Conflicting single-source location lost the measured source tie-break), HUKKU (Conflicting single-source location lost the measured source tie-break), LORO (Conflicting single-source location lost the measured source tie-break), MIJAN (Conflicting single-source location lost the measured source tie-break), ZOLO (Conflicting single-source location lost the measured source tie-break), ZULLOR (Conflicting single-source location lost the measured source tie-break).
- `SUNKEN_TEMPLE` 10785 · ATALAI_DEFENDERS. Excluded GASHER (Conflicting single-source location lost the measured source tie-break), HUKKU (Conflicting single-source location lost the measured source tie-break), LORO (Conflicting single-source location lost the measured source tie-break), MIJAN (Conflicting single-source location lost the measured source tie-break), ZOLO (Conflicting single-source location lost the measured source tie-break), ZULLOR (Conflicting single-source location lost the measured source tie-break).
- `SUNKEN_TEMPLE` 10786 · ATALAI_DEFENDERS. Excluded GASHER (Conflicting single-source location lost the measured source tie-break), HUKKU (Conflicting single-source location lost the measured source tie-break), LORO (Conflicting single-source location lost the measured source tie-break), MIJAN (Conflicting single-source location lost the measured source tie-break), ZOLO (Conflicting single-source location lost the measured source tie-break), ZULLOR (Conflicting single-source location lost the measured source tie-break).
- `SUNKEN_TEMPLE` 10787 · ATALAI_DEFENDERS. Excluded GASHER (Conflicting single-source location lost the measured source tie-break), HUKKU (Conflicting single-source location lost the measured source tie-break), LORO (Conflicting single-source location lost the measured source tie-break), MIJAN (Conflicting single-source location lost the measured source tie-break), ZOLO (Conflicting single-source location lost the measured source tie-break), ZULLOR (Conflicting single-source location lost the measured source tie-break).
- `SUNKEN_TEMPLE` 10788 · ATALAI_DEFENDERS. Excluded GASHER (Conflicting single-source location lost the measured source tie-break), HUKKU (Conflicting single-source location lost the measured source tie-break), LORO (Conflicting single-source location lost the measured source tie-break), MIJAN (Conflicting single-source location lost the measured source tie-break), ZOLO (Conflicting single-source location lost the measured source tie-break), ZULLOR (Conflicting single-source location lost the measured source tie-break).
- `SUNKEN_TEMPLE` 10801 · SPAWN_OF_HAKKAR. Excluded trash (Forever tooltip confirms the competing location).
- `SUNKEN_TEMPLE` 12462 · no new edge. Excluded AVATAR_OF_HAKKAR (Verified catalog item retained).
- `THE_DEADMINES` 1937 · SNEEDS_SHREDDER. Excluded SNEED (Forever tooltip confirms the competing location).
- `THE_DEADMINES` 2169 · SNEEDS_SHREDDER. Excluded SNEED (Forever tooltip confirms the competing location).
- `THE_DROWNED_CITY` 271718 · CAPTAIN_DREADRISE, DEATHLESS_MARROW, GILL, MINLOTH_THE_SERPENT, PRIMEVAL_ELEMENTAL, PYROMANCER_BRAXTON, UMBRA, VARTAKA, ZULALAI. Excluded trash (Conflicting single-source location lost the measured source tie-break).
- `ULDAMAN` 251400 · OBSIDIAN_SENTINEL. Excluded THE_LOST_DWARVES (Conflicting single-source location lost the measured source tie-break).
- `ZULFARRAK` 9243 · ANTUSUL, CHIEF_UKORZ_SANDSCALP, HYDROMANCER_VELRATHA, NEKRUM_GUTCHEWER, SHADOWPRIEST_SEZZZIZ, THEKA_THE_MARTYR, WITCH_DOCTOR_ZUMRAH. Excluded trash (Conflicting single-source location lost the measured source tie-break).
- `ZULFARRAK` 9484 · ANTUSUL. Excluded trash (Conflicting single-source location lost the measured source tie-break).
- `ZULFARRAK` 9511 · RUUZLU. Excluded trash (Conflicting single-source location lost the measured source tie-break).
- `ZULFARRAK` 274654 · RUUZLU. Excluded CHIEF_UKORZ_SANDSCALP (Forever tooltip confirms the competing location).
- `ZULFARRAK` 274655 · RUUZLU. Excluded CHIEF_UKORZ_SANDSCALP (Forever tooltip confirms the competing location).
- `BLACKFATHOM_DEEPS` 251375 · journal AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas GELIHAST, OLD_SERRAKIS. Final sources AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 251376 · journal AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas AKUMAI. Final sources AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 251377 · journal AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas AKUMAI, LORGUS_JETT. Final sources AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 251378 · journal AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas AKUMAI. Final sources AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 251383 · journal GHAMOO_RA, LADY_SAREVESS, atlas LADY_SAREVESS. Final sources GHAMOO_RA, LADY_SAREVESS.
- `BLACKFATHOM_DEEPS` 252798 · journal GHAMOO_RA, LADY_SAREVESS, atlas LADY_SAREVESS. Final sources GHAMOO_RA, LADY_SAREVESS.
- `BLACKFATHOM_DEEPS` 252820 · journal AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas GELIHAST, TWILIGHT_LORD_KELRIS. Final sources AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 252821 · journal AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas AKUMAI, GELIHAST, TWILIGHT_LORD_KELRIS. Final sources AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 252822 · journal AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas TWILIGHT_LORD_KELRIS. Final sources AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 252823 · journal AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas TWILIGHT_LORD_KELRIS. Final sources AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 252824 · journal AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas AKUMAI. Final sources AKUMAI, GELIHAST, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 253940 · journal GHAMOO_RA, LADY_SAREVESS, atlas GHAMOO_RA. Final sources GHAMOO_RA, LADY_SAREVESS.
- `BLACKFATHOM_DEEPS` 253942 · journal GHAMOO_RA, LADY_SAREVESS, atlas GHAMOO_RA. Final sources GHAMOO_RA, LADY_SAREVESS.
- `BLACKFATHOM_DEEPS` 253944 · journal GHAMOO_RA, LADY_SAREVESS, atlas LADY_SAREVESS. Final sources GHAMOO_RA, LADY_SAREVESS.
- `BLACKFATHOM_DEEPS` 253978 · journal AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas GELIHAST, LORGUS_JETT, OLD_SERRAKIS. Final sources AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 253980 · journal AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas AKUMAI, GELIHAST. Final sources AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 253982 · journal AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS. Final sources AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKFATHOM_DEEPS` 253984 · journal AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS, atlas AKUMAI. Final sources AKUMAI, GELIHAST, LORGUS_JETT, OLD_SERRAKIS, TWILIGHT_LORD_KELRIS.
- `BLACKROCK_DEPTHS` 11614 · journal PLANS, atlas PLANS, trash. Final sources PLANS.
- `BLACKROCK_DEPTHS` 11615 · journal PLANS, atlas PLANS, trash. Final sources PLANS.
- `BLACKROCK_DEPTHS` 22205 · journal SECRET_SAFE, atlas DARK_COFFER, WATCHMAN_DOOMGRIP. Final sources SECRET_SAFE.
- `BLACKROCK_DEPTHS` 22256 · journal SECRET_SAFE, atlas DARK_COFFER, WATCHMAN_DOOMGRIP. Final sources SECRET_SAFE.
- `BLACKROCK_DEPTHS` 22305 · journal THELDREN, master RING_OF_LAW, atlas THELDREN. Final sources RING_OF_LAW, THELDREN.
- `BLACKROCK_DEPTHS` 22317 · journal THELDREN, master RING_OF_LAW, atlas THELDREN. Final sources RING_OF_LAW, THELDREN.
- `BLACKROCK_DEPTHS` 22318 · journal THELDREN, master RING_OF_LAW, atlas THELDREN. Final sources RING_OF_LAW, THELDREN.
- `BLACKROCK_DEPTHS` 22330 · journal THELDREN, master RING_OF_LAW, atlas THELDREN. Final sources RING_OF_LAW, THELDREN.
- `BLACKROCK_SPIRE` 16713 · journal QUARTERMASTER_ZIGRIS, trash, master trash, atlas trash. Final sources QUARTERMASTER_ZIGRIS, trash.
- `DIRE_MAUL` 18250 · master CAPTAIN_KROMCRUSH, GUARD_FENGUS, GUARD_MOLDAR, GUARD_SLIPKIK, atlas GUARD_FENGUS, GUARD_MOLDAR, GUARD_SLIPKIK, trash. Final sources No catalog edge passed scope or tooltip review.
- `GNOMEREGAN` 9327 · master CROWD_PUMMELER_9_60, ELECTROCUTIONER_6000, MEKGINEER_THERMAPLUGG, atlas trash. Final sources No catalog edge passed scope or tooltip review.
- `SCARLET_MONASTERY` 7146 · journal ARCANIST_DOAN, atlas DOANS_STRONGBOX. Final sources No catalog edge passed scope or tooltip review.
- `SCHOLOMANCE` 12843 · master DARKMASTER_GANDLING, DOCTOR_THEOLEN_KRASTINOV, INSTRUCTOR_MALICIA, JANDICE_BAROV, KIRTONOS_THE_HERALD, LADY_ILLUCIA_BAROV, LORD_ALEXEI_BAROV, MARDUK_BLACKPOOL, RAS_FROSTWHISPER, THE_RAVENIAN, VECTUS, atlas trash. Final sources No catalog edge passed scope or tooltip review.
- `SCHOLOMANCE` 16684 · journal DOCTOR_THEOLEN_KRASTINOV, master DOCTOR_THEOLEN_KRASTINOV, trash, atlas DOCTOR_THEOLEN_KRASTINOV. Final sources DOCTOR_THEOLEN_KRASTINOV, trash.
- `SCHOLOMANCE` 16705 · journal LOREKEEPER_POLKELT, master LOREKEEPER_POLKELT, trash, atlas LOREKEEPER_POLKELT. Final sources LOREKEEPER_POLKELT, trash.
- `SCHOLOMANCE` 18699 · journal trash, master RAS_FROSTWHISPER, atlas trash. Final sources RAS_FROSTWHISPER, trash.
- `SCHOLOMANCE` 18700 · journal trash, master trash, atlas trash. Final sources OLD_TREASURE_CHEST, trash.
- `SCHOLOMANCE` 18701 · journal trash, master trash, atlas trash. Final sources DARKMASTER_GANDLING, DOCTOR_THEOLEN_KRASTINOV, INSTRUCTOR_MALICIA, KIRTONOS_THE_HERALD, LORD_ALEXEI_BAROV, trash.
- `SHADOWFANG_KEEP` 932 · journal FEL_STEED_SHADOW_CHARGER, master trash, atlas FEL_STEED_SHADOW_CHARGER. Final sources FEL_STEED_SHADOW_CHARGER, trash.
- `SHADOWFANG_KEEP` 6341 · journal COMMANDER_SPRINGVALE, FEL_STEED_SHADOW_CHARGER, master trash, atlas COMMANDER_SPRINGVALE, FEL_STEED_SHADOW_CHARGER. Final sources COMMANDER_SPRINGVALE, FEL_STEED_SHADOW_CHARGER, trash.
- `SHAPERS_TERRACE` 280026 · journal KING_OP, SNOWTALON, VITRIX, master KING_OP, SNOWTALON, VITRIX, atlas SNOWTALON. Final sources KING_OP, SNOWTALON, VITRIX.
- `SHAPERS_TERRACE` 280028 · journal CINDER, VITRIX, master CINDER, VITRIX, atlas CINDER. Final sources CINDER, VITRIX.
- `SHAPERS_TERRACE` 280029 · journal CINDER, VITRIX, master CINDER, VITRIX, atlas CINDER. Final sources CINDER, VITRIX.
- `SHAPERS_TERRACE` 280032 · journal BOLT, VITRIX, master BOLT, VITRIX, atlas BOLT. Final sources BOLT, VITRIX.
- `STRATHOLME` 12103 · journal BALNAZZAR, master BALNAZZAR, atlas BALNAZZAR. Final sources BALNAZZAR, trash.
- `STRATHOLME` 12735 · journal trash, master RAMSTEIN_THE_GORGER, atlas trash. Final sources No catalog edge passed scope or tooltip review.
- `STRATHOLME` 12843 · master BARONESS_ANASTARI, BARON_RIVENDARE, HEARTHSINGER_FORRESTEN, MAGISTRATE_BARTHILAS, MALEKI_THE_PALLID, NERUBENKAN, POSTMASTER_MALOWN, RAMSTEIN_THE_GORGER, SKUL, STONESPINE, THE_UNFORGIVEN, TIMMY_THE_CRUEL, atlas trash. Final sources No catalog edge passed scope or tooltip review.
- `STRATHOLME` 13348 · journal BALNAZZAR, master BALNAZZAR, atlas BALNAZZAR. Final sources BALNAZZAR, trash.
- `STRATHOLME` 13358 · journal BALNAZZAR, master BALNAZZAR, atlas BALNAZZAR. Final sources BALNAZZAR, trash.
- `STRATHOLME` 13360 · journal BALNAZZAR, master BALNAZZAR, atlas BALNAZZAR. Final sources BALNAZZAR, trash.
- `STRATHOLME` 13369 · journal BALNAZZAR, master BALNAZZAR, atlas BALNAZZAR. Final sources BALNAZZAR, trash.
- `STRATHOLME` 16725 · journal BALNAZZAR, master BALNAZZAR, atlas BALNAZZAR. Final sources BALNAZZAR, trash.
- `STRATHOLME` 18717 · journal BALNAZZAR, master BALNAZZAR, atlas BALNAZZAR. Final sources BALNAZZAR, trash.
- `STRATHOLME` 18736 · journal trash, master trash, atlas trash. Final sources BARON_RIVENDARE, trash.
- `STRATHOLME` 18745 · journal trash, master MALOR_THE_ZEALOUS, trash, atlas trash. Final sources MALOR_THE_ZEALOUS, trash.
- `SUNKEN_TEMPLE` 10795 · journal DREAMSCYTHE, MORPHAZ, master DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER, atlas DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER. Final sources DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER.
- `SUNKEN_TEMPLE` 10796 · journal DREAMSCYTHE, MORPHAZ, master DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER, atlas DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER. Final sources DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER.
- `SUNKEN_TEMPLE` 10797 · journal DREAMSCYTHE, MORPHAZ, master DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER, atlas DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER. Final sources DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER.
- `SUNKEN_TEMPLE` 12243 · journal DREAMSCYTHE, MORPHAZ, master DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER, atlas DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER. Final sources DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER.
- `SUNKEN_TEMPLE` 12463 · journal DREAMSCYTHE, MORPHAZ, master DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER, atlas DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER. Final sources DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER.
- `SUNKEN_TEMPLE` 12464 · journal DREAMSCYTHE, MORPHAZ, master DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER, atlas DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER. Final sources DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER.
- `SUNKEN_TEMPLE` 12465 · journal DREAMSCYTHE, MORPHAZ, master DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER, atlas DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER. Final sources DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER.
- `SUNKEN_TEMPLE` 12466 · journal DREAMSCYTHE, MORPHAZ, master DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER, atlas DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER. Final sources DREAMSCYTHE, HAZZAS, MORPHAZ, WEAVER.
- `THE_DEADMINES` 285292 · journal SNEEDS_SHREDDER, master SNEED, atlas SNEED, SNEEDS_SHREDDER. Final sources SNEED, SNEEDS_SHREDDER.
- `THE_STOCKADE` 253976 · journal BAZIL_THREDD, BRUEGAL_IRONKNUCKLE, DEXTREN_WARD, HAMHOCK, KAM_DEEPFURY, atlas BAZIL_THREDD. Final sources BAZIL_THREDD, BRUEGAL_IRONKNUCKLE, DEXTREN_WARD, HAMHOCK, KAM_DEEPFURY.
- `THE_STOCKADE` 253986 · journal BAZIL_THREDD, BRUEGAL_IRONKNUCKLE, DEXTREN_WARD, HAMHOCK, KAM_DEEPFURY, atlas BAZIL_THREDD. Final sources BAZIL_THREDD, BRUEGAL_IRONKNUCKLE, DEXTREN_WARD, HAMHOCK, KAM_DEEPFURY.
- `ULDAMAN` 9394 · journal THE_LOST_DWARVES, master THE_LOST_DWARVES, atlas ERIC_THE_SWIFT. Final sources ERIC_THE_SWIFT, THE_LOST_DWARVES.
- `ULDAMAN` 9398 · journal THE_LOST_DWARVES, master THE_LOST_DWARVES, atlas ERIC_THE_SWIFT. Final sources ERIC_THE_SWIFT, THE_LOST_DWARVES.
- `ULDAMAN` 9403 · journal THE_LOST_DWARVES, master THE_LOST_DWARVES, atlas OLAF. Final sources OLAF, THE_LOST_DWARVES.
- `ULDAMAN` 9404 · journal THE_LOST_DWARVES, master THE_LOST_DWARVES, atlas OLAF. Final sources OLAF, THE_LOST_DWARVES.
- `WAILING_CAVERNS` 253938 · journal LORD_PYTHAS, master LORD_PYTHAS, VERDAN_THE_EVERLIVING. Final sources LORD_PYTHAS, VERDAN_THE_EVERLIVING.

## Import, verify and regenerate

Run the import step after the extraction and bundle commands above. Keep the dry-run output with the per-instance import reports when reproducing a review.

```bash
set -e
for bundle in data/inbox/addon_*.json; do
  instance=${bundle##*/addon_}
  instance=${instance%.json}
  python tools/import_bundle.py "$bundle" --items-file "loot_${instance}.json" --dry-run
  python tools/import_bundle.py "$bundle" --items-file "loot_${instance}.json"
done

extracted=data/inbox/extracted
python tools/verify_wowhead.py fetch --cache .wowhead-cache --selection "$extracted/verify-items.json" --forever-only --delay 0.3
python tools/verify_wowhead.py report --cache .wowhead-cache --selection "$extracted/verify-items.json" --json "$extracted/item-verification.json"
python tools/verify_wowhead.py apply --cache .wowhead-cache --selection "$extracted/verify-items.json" --confirm-only
python tools/verify_wowhead.py world --cache .wowhead-cache --world-kind npc --fetch --apply --confirm-only --json "$extracted/world-verification.json" --delay 0.3
python tools/build_data.py
python tools/report_addon_gaps.py --outcome --report "$extracted/outcome.md"

python tools/build_data.py --check
python -m pytest -q tools/tests
luacheck BisJourney tests
lua5.1 tests/smoke.lua
busted tests/spec
```

## Repository checks

The generated data check, Python suite, Lua lint, Lua 5.1 smoke test and busted suite all passed. The baseline audit compared every previously verified item, preserved stable instance and boss keys and confirmed that the BiS phase and build files are unchanged.

A fresh extraction and merge of all 31 bundles against the completed catalog yielded zero changes. Stratholme's Blacksmithing Plans table spans Living and Undead routes, so its shared record has no single wing assignment.

## Follow-up corrections · 2026-12-10

- Boss names chosen by source rank against a two-addon majority were corrected: `KROLDOK_STRONGHOLD/HANDLER_ASHKA`
  → War Handler Ashka, `KROLDOK_STRONGHOLD/OVERSEER_MUGG` → Overlord Mugg (both match the German names and
  Wowhead's creature names), `SHAPERS_TERRACE/RAVASAUR_HUNTERS` → Izha'Rel and Tor'Rel. Keys are unchanged.
- German names that translated a different source label were removed: `SUNKEN_TEMPLE/ATALAI_DEFENDERS`
  ("Balkon Minibosse") and `ULDAMAN/THE_LOST_DWARVES` ("Baelog").
- Unsourced skeleton values that two addons contradict were replaced: Zul'Farrak minLevel 44, Sunken Temple 50,
  Dire Maul 54, `BLACKROCK_DEPTHS/PYROMANCER_LOREGRAIN` kind RARE (optional). Maraudon keeps 45–57, which cites
  the Wowhead Forever overview and foreverdb.
- Maraudon joined the PRERAID phase.
- `tools/extract_addon_data.py` now selects new field values by addon majority (rank breaks ties) and takes a
  German name only from a source whose English name was selected, so a re-run does not reintroduce these.
- In-game confirmation of dungeon instance, floor and encounter IDs: `docs/research/in-game-id-checklist.md`.
  Raid bosses stay open.
