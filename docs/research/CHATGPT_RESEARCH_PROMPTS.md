# Research prompts for ChatGPT (BiS library)

These prompts produce **research bundles**: JSON files in exactly the format BiS Journey imports
(`data/schema/bundle.schema.json`, example: `docs/research/example_bundle.json`).

## Workflow

1. Use ChatGPT with **web browsing / deep research** enabled (the prompts require reading live pages).
2. Run **Prompt B (world data)** once first: it fills in instances, bosses, quests, NPCs, factions and the Reals currency
   that the class lists refer to.
3. Run **Prompt A (BiS lists)** once per class: replace `{{CLASS}}` and `{{BUILDS}}` (table below). If the answer
   gets cut off, reply `continue with the next part` – the prompt tells ChatGPT to split into valid parts.
4. Optional: run **Prompt C (verification)** on each bundle in a fresh chat.
5. To fill in **where the build quests start** (quest giver, coordinates, quest IDs, chains) run
   **Prompt D** once per batch of `docs/research/quest_targets.md` (details at Prompt D).
6. Save each JSON answer as `data/inbox/<class>.json` (this folder is git-ignored), then import:
   `python tools/import_bundle.py data/inbox/<class>.json` (built in milestone M1), or ask Claude Code:
   *"Import data/inbox/shaman.json, show me the report, regenerate the Lua and commit."*
7. Read the generated report (`data/inbox/<class>.report.md`): unresolved items and conflicts need a human decision.

| `{{CLASS}}` | `{{BUILDS}}` (keys – keep exactly) |
|---|---|
| WARRIOR | WARRIOR_ARMS, WARRIOR_FURY, WARRIOR_PROTECTION |
| PALADIN | PALADIN_HOLY, PALADIN_PROTECTION, PALADIN_RETRIBUTION |
| HUNTER | HUNTER_BEAST_MASTERY, HUNTER_MARKSMANSHIP, HUNTER_SURVIVAL |
| ROGUE | ROGUE_ASSASSINATION, ROGUE_COMBAT, ROGUE_SUBTLETY |
| PRIEST | PRIEST_DISCIPLINE, PRIEST_HOLY, PRIEST_SHADOW |
| SHAMAN | SHAMAN_ELEMENTAL, SHAMAN_ENHANCEMENT, SHAMAN_RESTORATION |
| MAGE | MAGE_ARCANE, MAGE_FIRE, MAGE_FROST |
| WARLOCK | WARLOCK_AFFLICTION, WARLOCK_DEMONOLOGY, WARLOCK_DESTRUCTION |
| DRUID | DRUID_BALANCE, DRUID_FERAL_CAT, DRUID_FERAL_BEAR, DRUID_RESTORATION |

For **SHAMAN** also paste the "pending" list from `data/builds/shaman/restoration.json` (the maintainer's
personal picks) below the prompt, so ChatGPT resolves those items' IDs first.

> Keys that already exist in the repository are listed in each prompt (state 2026-12-09). If you have
> imported bundles since, regenerate the lists by asking Claude Code: *"Print the current instance/boss/quest/npc/faction/currency keys for the research prompt."*

---

## Prompt A – BiS lists for one class

````text
You are a meticulous World of Warcraft researcher. Build a Best-in-Slot research bundle for the game
mode **World of Warcraft: Forever** (Blizzard, live since November 2026, interface 1.60.1). WoW Forever
is NOT Classic Era, NOT Season of Discovery, NOT retail: it has new dungeons, raids, reputations and
items (many item IDs are above 250000). Only use information that is explicitly about WoW Forever.

CLASS: {{CLASS}}
BUILDS (use these keys exactly): {{BUILDS}}
PHASES:
  - PRERAID  = level-60 gear before raiding (dungeons, quests, crafting, reputation, vendors incl. the
               "Tarnished Undermine Real" vendor Pix Xizzix in Booty Bay)
  - RAID_P1  = raid tier 1: Barrow Deeps (Tiefengrabhügel, 10), Hyjal Summit (Gipfel des Hyjal, 20),
               Onyxia's Lair (40). Only include raid items your sources explicitly list for this phase.

SOURCES – read them live, cite them, note the access date:
  BiS lists (decide picks by consensus):
    1. https://jessirocks.tv/guide/wow-forever-bis-listen/
    2. https://mobalytics.gg/wow-forever/bis-lists
    3. https://www.icy-veins.com/wow-forever/  (class/spec gear guides)
    4. https://foreverbis.net/ (e.g. /shaman/restoration/alliance/) – supporting source
  IDs, German names, sources/drop locations (authoritative):
    5. https://www.wowhead.com/forever/de   (item=, quest=, npc=, zone= pages; German names)
    6. https://www.wowhead.com/forever      (English names)
    7. https://foreverdb.net/de/           (cross-check only)

TASK – for every build and phase, for every slot
  HEAD, NECK, SHOULDER, BACK, CHEST, WRIST, HANDS, WAIST, LEGS, FEET, FINGER, TRINKET, MAIN_HAND,
  OFF_HAND, RANGED (RANGED also covers relics: totems/librams/idols, wands, thrown):
  - 1 × BIS  (FINGER and TRINKET: 2 × BIS, because there are two slots)
  - 2 × ALT  = the two best alternatives (FINGER/TRINKET: up to 4)
  - up to 2 × EASY = slightly worse than BIS/ALT but MUCH easier to obtain: solo or small-group quest
    rewards, gold vendors, BoE crafts, reputation up to Honored, low-effort dungeons. Explain in "note"
    why it is easy (e.g. "solo quest in Azshara").
  - MAIN_HAND may hold a two-hander (then OFF_HAND entries are for one-hand setups).
  Consensus rule: an item listed by more guides ranks higher; record which guides list it in "listedBy"
  (values: "jessirocks", "mobalytics", "icyveins", "foreverbis"). If guides disagree, choose by majority,
  then by the most recently updated guide, and record the decision in "conflicts".
  If several builds of the class share an identical list, still output every build; you may use
  "extends": "<OTHER_BUILD_KEY>" and only list the slots that differ.

ITEMS – for every item you reference, add one record to "items":
  - "id": the numeric ID from the Wowhead Forever URL (…/forever/de/item=<ID>/…). NEVER guess or reuse a
    Classic Era ID. If you cannot open a Wowhead Forever (or ForeverDB) page that confirms the ID, do not
    put the item into "builds"/"items" – put it into "unresolved" with the reason and candidate URLs.
  - "name": { "enUS": "...", "deDE": "..." } exactly as Wowhead shows them.
  - "equipLoc" (one of INVTYPE_HEAD, INVTYPE_NECK, INVTYPE_SHOULDER, INVTYPE_CLOAK, INVTYPE_CHEST,
    INVTYPE_ROBE, INVTYPE_WRIST, INVTYPE_HAND, INVTYPE_WAIST, INVTYPE_LEGS, INVTYPE_FEET, INVTYPE_FINGER,
    INVTYPE_TRINKET, INVTYPE_WEAPON, INVTYPE_WEAPONMAINHAND, INVTYPE_WEAPONOFFHAND, INVTYPE_2HWEAPON,
    INVTYPE_SHIELD, INVTYPE_HOLDABLE, INVTYPE_RANGED, INVTYPE_RANGEDRIGHT, INVTYPE_THROWN, INVTYPE_RELIC),
    "quality" (UNCOMMON/RARE/EPIC/LEGENDARY), "itemLevel", "requiredLevel", "armorType"
    (CLOTH/LEATHER/MAIL/PLATE/NONE), "bind" (BOP/BOE/BOU/QUEST), "unique", "side" (ALLIANCE/HORDE/BOTH),
    "classes" if class-restricted.
  - "sources": how to obtain it (all that apply). Types and fields:
      {"type":"drop","instance":"<INSTANCE_KEY>","boss":"<BOSS_KEY or null for trash>","dropChance":<0-100 if shown>}
      {"type":"quest","quest":"<QUEST_KEY>","choice":true|false}
      {"type":"craft","profession":"LEATHERWORKING|TAILORING|BLACKSMITHING|ENGINEERING|ALCHEMY|ENCHANTING|...",
       "skill":300,"recipe":{"itemId":<id or null>,"name":{...},"bind":"BOP|BOE","sources":[<source>]},
       "reagents":[{"item":<id>,"count":20,"name":{"enUS":"...","deDE":"..."}}]}
      {"type":"vendor","npc":"<NPC_KEY>","cost":[{"currency":"GOLD|REALS|<CURRENCY_KEY>","amount":50}],
       "requires":{"reputation":{"faction":"<FACTION_KEY>","standing":"FRIENDLY|HONORED|REVERED|EXALTED"}}}
      {"type":"world","zone":{...},"auctionHouse":true}
      {"type":"other","text":{"enUS":"...","deDE":"..."}}
    Any source may carry "requires": {"level":60, "side":"ALLIANCE", "quest":"<QUEST_KEY>",
    "reputation":{...}, "profession":{"profession":"...","skill":300}}.
  - Every reagent of a craft must also appear in "items" with "isReagent": true (id + names + sources if known).
  - "verified": true only if you opened the Wowhead Forever page and the ID, names and sources match.
  - "refs": the URLs you used.

KEYS – internal keys are UPPER_SNAKE_CASE derived from the English name (e.g. "Baron Rivendare" →
"BARON_RIVENDARE"). Reuse these existing keys whenever the thing already exists:
  Instances/bosses:
  - BLACKROCK_DEPTHS: LORD_ROCCOR, GOROSH_THE_DERVISH, GOLEM_LORD_ARGELMACH, AMBASSADOR_FLAMELASH,
    EMPEROR_DAGRAN_THAURISSAN, PRINCESS_MOIRA_BRONZEBEARD
  - STRATHOLME (wings LIVING, UNDEAD): BALNAZZAR, BLACK_GUARD_SWORDSMITH, RAMSTEIN_THE_GORGER, BARON_RIVENDARE
  - SCHOLOMANCE: KIRTONOS_THE_HERALD, JANDICE_BAROV, VECTUS, DARKMASTER_GANDLING
  - DIRE_MAUL (wings EAST, NORTH, WEST): PUSILLIN, LETHTENDRIS, ALZZIN_THE_WILDSHAPER, KNOT_THIMBLEJACKS_CACHE,
    CAPTAIN_KROMCRUSH, CHORUSH_THE_OBSERVER, KING_GORDOK, ILLYANNA_RAVENOAK, IMMOLTHAR, PRINCE_TORTHELDRIN
  - BLACKROCK_SPIRE (wings LOWER, UPPER): SPIRESTONE_LORD_MAGUS, GIZRUL_THE_SLAVENER, GYTH, GENERAL_DRAKKISATH
  - SUNKEN_TEMPLE: SHADE_OF_ERANIKUS · ZULFARRAK: GAHZRILLA · ALCAZ_PRISON: BLAZEROAR ·
    KROLDOK_STRONGHOLD: BOSSMAN_TOOF · BLACKMAW_HOLD, SHAPERS_TERRACE, BARROW_DEEPS, HYJAL_SUMMIT: (bosses not yet known) ·
    ONYXIAS_LAIR: ONYXIA
  Quests: IN_DREAMS, DEADLIEST_CATCH, WORK_WELL_DONE, RETURN_TO_JEREMAN, BAIT_THE_BEAST,
    LEGPLATES_OF_THE_CHROMATIC_DEFIER, LETHTENDRIS_WEB, DALARAN_ACCESS, ONYXIA_ATTUNEMENT, WATCHERS_OWL_INTRO,
    AN_EARNEST_PROPOSITION, ANTHIONS_PARTING_WORDS, SAVING_THE_BEST_FOR_LAST, PIX_WEEKLY_DUNGEON
  NPCs: PIX_XIZZIX
  Factions: ARGENT_DAWN, TIMBERMAW_HOLD, GUARDIANS_OF_HYJAL, THE_WATCHERS, BAUMRINDE_FURBOLGS, KIRIN_TOR
  Currencies: GOLD, REALS (= Tarnished Undermine Real)
  If you need a NEW instance, boss, quest, NPC, faction or currency, add a full record for it to the
  matching top-level array ("instances", "quests", "npcs", "factions", "currencies") – see FORMAT. For an
  existing instance you may add missing bosses by repeating the instance record with "key", "type",
  "size", "name" and only the new "bosses" (they are merged by boss key).

FORMAT – output exactly ONE JSON object (no comments, no trailing commas) inside a single ```json block:
{
  "bundleVersion": 1,
  "scope": {"kind": "BUILDS", "class": "{{CLASS}}", "phases": ["PRERAID", "RAID_P1"]},
  "generatedAt": "<YYYY-MM-DD>",
  "generator": "<model name>",
  "builds": [
    {"key": "<BUILD_KEY>", "class": "{{CLASS}}", "name": {"enUS": "...", "deDE": "..."},
     "role": "TANK|HEALER|DPS_MELEE|DPS_RANGED|DPS_CASTER", "side": "BOTH", "status": "DRAFT",
     "talentTab": <1-3>, "statPriority": ["HEALING_POWER", "MP5", ...],
     "meta": {"updated": "<YYYY-MM-DD>", "sources": [{"name": "...", "url": "...", "accessed": "<YYYY-MM-DD>"}]},
     "phases": {
       "PRERAID": {"slots": {"HEAD": [{"item": <id>, "rank": "BIS", "listedBy": ["jessirocks","icyveins"],
                                       "note": {"enUS": "...", "deDE": "..."}}, ...], ...}},
       "RAID_P1": {"slots": {...}}
     }}
  ],
  "items": [ {"id": <id>, "name": {...}, "equipLoc": "...", "sources": [...], "verified": true, "refs": [...]} ],
  "quests":  [ {"key": "...", "questId": <id or null>, "name": {...}, "zone": {...}, "giver": "<NPC_KEY>",
               "minLevel": 58, "groupSize": 1, "side": "BOTH", "verified": false, "refs": [...]} ],
  "npcs":    [ {"key": "...", "npcId": <id or null>, "name": {...}, "kind": "VENDOR|QUEST_GIVER|TRAINER|REPUTATION_QUARTERMASTER|OTHER",
               "location": {"uiMapId": <id or null>, "x": <0-1>, "y": <0-1>, "zone": {...}}, "verified": false, "refs": [...]} ],
  "instances": [ {"key": "...", "type": "DUNGEON|RAID", "size": 5, "name": {...},
                  "bosses": [{"key": "...", "name": {...}, "order": 10, "kind": "BOSS", "wing": "<WING_KEY>"}]} ],
  "factions": [ {"key": "...", "factionId": <id or null>, "name": {...}} ],
  "currencies": [ {"key": "...", "kind": "CURRENCY|ITEM|UNKNOWN", "currencyId": null, "itemId": null, "name": {...}} ],
  "unresolved": [ {"kind": "ITEM|QUEST|NPC|INSTANCE|BOSS|FACTION|CURRENCY|OTHER", "name": {"enUS": "...", "deDE": "..."},
                   "context": "<BUILD / PHASE / SLOT / RANK>", "reason": "...", "candidateUrls": ["..."]} ],
  "conflicts": [ {"context": "<BUILD / PHASE / SLOT>", "options": ["..."], "chosen": "...", "reason": "..."} ],
  "sourceNotes": [ {"name": "...", "url": "...", "accessed": "<YYYY-MM-DD>", "note": "..."} ]
}
Coordinates: Wowhead shows 0–100; divide by 100 (43.2 → 0.432). Unknown values: null (IDs) or omit the field.
Instance records need "type", "size", "name" and "bosses" when they are new.

RULES
  - Never invent IDs, names or sources. Unknown → null / omitted / "unresolved".
  - Every item id used in "builds" must exist in "items" of this bundle (or be one of: 252561, 260212, 272431).
  - Max per slot and phase: BIS 1 (2 for FINGER/TRINKET), ALT 2 (4), EASY 2 (4); no duplicates within a slot.
  - Use German names from wowhead.com/forever/de and English names from wowhead.com/forever.
  - If the answer would be too long, split it into parts "PART 1/n", "PART 2/n", … – each part must be a
    complete, valid JSON object of this format (e.g. one build per part, all items that part uses).
  - After the JSON block, add a short plain-text summary: builds covered, number of items, unresolved count,
    and the 3 biggest uncertainties.
````

---

## Prompt B – World data (instances, bosses, quests, NPCs, factions, currencies)

````text
You are a meticulous World of Warcraft researcher. Collect reference data for the game mode
**World of Warcraft: Forever** (Blizzard, live since November 2026, interface 1.60.1 – not Classic Era,
not retail). Only use information explicitly about WoW Forever.

SOURCES (read live, cite, note access date):
  https://www.wowhead.com/forever/de (IDs + German names), https://www.wowhead.com/forever (English names),
  https://foreverdb.net/de/ (cross-check), https://www.icy-veins.com/wow-forever/ ,
  https://mobalytics.gg/wow-forever/bis-lists , https://jessirocks.tv/guide/wow-forever-bis-listen/

COLLECT
 1. All level-55+ dungeons and all raids of WoW Forever, incl. new ones (Alcaz Prison, Krol'dok Stronghold,
    Blackmaw Hold, Shaper's Terrace, City of Dalaran, Barrow Deeps, Hyjal Summit) and the classic ones
    (Blackrock Depths, Lower/Upper Blackrock Spire, Stratholme, Scholomance, Dire Maul, Onyxia's Lair,
    Sunken Temple, Zul'Farrak). For each: "key", "instanceId" (the map/instance ID if Wowhead shows it,
    else null), "type", "size", "minLevel", "name" (enUS + deDE), "zone", "entrance" coordinates
    (uiMapId, x, y), "attunement" quest key if any, "wings" (key + name + subzone names), and "bosses" in
    typical kill order: "key", "name" (enUS + deDE), "kind" (BOSS/RARE/CHEST/EVENT/QUEST), "order" (10, 20, 30 …),
    "wing", "npcId", "encounterId" (DungeonEncounter ID if shown, else null), "subzones"
    ({"enUS": [...], "deDE": [...]} – area names of the boss room, if known), "optional".
 2. Quests that reward pre-raid gear or are attunements/key quests (Onyxia attunement, Tier 0.5 chain,
    Dalaran access, Hyjal questlines, owl statuette intro for The Watchers): "questId", names, zone, giver NPC key,
    minLevel, groupSize, side, prereqs (quest keys), weekly/repeatable flags.
 3. NPCs: vendors (Pix Xizzix and every reputation quartermaster / recipe vendor relevant for gear), quest givers
    of the quests above: "npcId", names, kind, location (uiMapId, x, y as 0–1, zone names).
 4. Reputation factions relevant to gear: Argent Dawn, Timbermaw Hold, Guardians of Hyjal, The Watchers
    ("Die Behüter" in German – confirm), the Hyjal furbolg faction ("Baumrindenfurbolgs" – find the English name),
    Kirin Tor, plus any other: "factionId", names, howToFarm, repeatables (text, rep, item, count).
 5. Currencies: "Tarnished Undermine Real" (key REALS) – is it a currency (currencyId) or an item (itemId)?
    How is it earned? Darkmoon Faire tickets if relevant.
 6. Weekly activities at level 60 (weekly quest at Pix Xizzix, raid lockouts).

EXISTING KEYS – reuse them (fill their null IDs, add missing bosses):
  Instances/bosses: BLACKROCK_DEPTHS (LORD_ROCCOR, GOROSH_THE_DERVISH, GOLEM_LORD_ARGELMACH, AMBASSADOR_FLAMELASH,
  EMPEROR_DAGRAN_THAURISSAN, PRINCESS_MOIRA_BRONZEBEARD), STRATHOLME [LIVING, UNDEAD] (BALNAZZAR, BLACK_GUARD_SWORDSMITH,
  RAMSTEIN_THE_GORGER, BARON_RIVENDARE), SCHOLOMANCE (KIRTONOS_THE_HERALD, JANDICE_BAROV, VECTUS, DARKMASTER_GANDLING),
  DIRE_MAUL [EAST, NORTH, WEST] (PUSILLIN, LETHTENDRIS, ALZZIN_THE_WILDSHAPER, KNOT_THIMBLEJACKS_CACHE, CAPTAIN_KROMCRUSH,
  CHORUSH_THE_OBSERVER, KING_GORDOK, ILLYANNA_RAVENOAK, IMMOLTHAR, PRINCE_TORTHELDRIN), BLACKROCK_SPIRE [LOWER, UPPER]
  (SPIRESTONE_LORD_MAGUS, GIZRUL_THE_SLAVENER, GYTH, GENERAL_DRAKKISATH), SUNKEN_TEMPLE (SHADE_OF_ERANIKUS),
  ZULFARRAK (GAHZRILLA), ALCAZ_PRISON (BLAZEROAR), KROLDOK_STRONGHOLD (BOSSMAN_TOOF), BLACKMAW_HOLD, SHAPERS_TERRACE,
  BARROW_DEEPS, HYJAL_SUMMIT, ONYXIAS_LAIR (ONYXIA).
  Quests: IN_DREAMS, DEADLIEST_CATCH, WORK_WELL_DONE, RETURN_TO_JEREMAN, BAIT_THE_BEAST, LEGPLATES_OF_THE_CHROMATIC_DEFIER,
  LETHTENDRIS_WEB, DALARAN_ACCESS, ONYXIA_ATTUNEMENT, WATCHERS_OWL_INTRO, AN_EARNEST_PROPOSITION, ANTHIONS_PARTING_WORDS,
  SAVING_THE_BEST_FOR_LAST, PIX_WEEKLY_DUNGEON.  NPCs: PIX_XIZZIX.
  Factions: ARGENT_DAWN, TIMBERMAW_HOLD, GUARDIANS_OF_HYJAL, THE_WATCHERS, BAUMRINDE_FURBOLGS, KIRIN_TOR.  Currencies: GOLD, REALS.
  Keys never change once published, even if the English name turns out different – fix the "name" instead.

FORMAT – exactly ONE JSON object in a single ```json block (no comments, no trailing commas), same format as the
research bundle used for BiS lists, with "scope": {"kind": "WORLD"} and the arrays "instances", "quests", "npcs",
"factions", "currencies", "unresolved", "conflicts", "sourceNotes" (omit "builds" and "items").
Record shapes:
  instance: {"key","instanceId","uiMapIds":[...],"type","size","minLevel","maxLevel","name","shortName","zone",
             "entrance":{"uiMapId","x","y","zone"},"attunement","keyItem","wings":[{"key","name","subzones"}],
             "bosses":[{"key","name","kind","order","wing","npcId","encounterId","subzones","uiMapId","optional","note"}],
             "note","verified","refs"}
  quest:    {"key","questId","name","zone","giver","minLevel","level","groupSize","side","prereqs":[...],"repeatable","weekly","note","verified","refs"}
  npc:      {"key","npcId","name","title","kind","location":{"uiMapId","x","y","zone"},"side","note","verified","refs"}
  faction:  {"key","factionId","name","side","howToFarm","repeatables":[{"text","rep","item","count","untilStanding"}],"note","verified","refs"}
  currency: {"key","kind":"CURRENCY|ITEM|UNKNOWN","currencyId","itemId","name","howToEarn","verified","refs"}
All names are {"enUS": "...", "deDE": "..."}. Unknown IDs: null. Coordinates 0–1. Never invent IDs; use "unresolved".
Split into valid parts "PART 1/n" if too long. End with a short summary of gaps.
````

---

## Prompt C – Verify a bundle

````text
You are reviewing a research bundle for the WoW Forever addon "BiS Journey". Below is a JSON bundle.
For EVERY item, quest, NPC, instance, boss, faction and currency in it:
  1. Open its Wowhead Forever page (https://www.wowhead.com/forever/de/... and the English page) and
     check the numeric ID, the enUS and deDE names, the equip slot (equipLoc), and the sources
     (boss / quest / recipe / vendor / reputation requirement / cost).
  2. Check that each build/slot list is plausible against https://jessirocks.tv/guide/wow-forever-bis-listen/,
     https://mobalytics.gg/wow-forever/bis-lists and https://www.icy-veins.com/wow-forever/.
Output:
  A) the corrected bundle as ONE JSON object in a single ```json block, same format, with "verified": true
     only for records you confirmed, wrong IDs removed (moved to "unresolved"), and
  B) after the block, a change log table: record | field | old | new | evidence URL.
Never invent IDs. Keep keys unchanged.

BUNDLE:
<paste the JSON here>
````

---

## Prompt D – Quest givers: where the build quests start

Fills the gaps the Journey route tooltip and the "Map" pin need: quest ID, real names, the quest giver (or
what else starts the quest), the giver's coordinates and the quest chain. The targets are every quest the
builds use – route steps and quests that reward items on any build list.

1. Regenerate the target list (it repeats `data/` and changes with every import):
   `python tools/quest_research_targets.py --out docs/research/quest_targets.md`
   (`--all` also lists quests without gaps, `--batch N` changes the batch size; default 12).
2. In a **new chat per batch** (web browsing / deep research on), paste the prompt below, replace
   `{{QUESTS}}` with one batch and `{{NPC_KEYS}}` with the NPC key list from the same file. Batch 1 holds
   the route quests (Tier 0.5, Onyxia attunement, Dalaran) – their per-class / per-faction variants make
   the answer long, so expect several parts (reply `continue with the next part`).
3. Save the answer as `data/inbox/quests-<batch>.json`, then
   `python tools/import_bundle.py data/inbox/quests-<batch>.json --dry-run` and read the report.
   Placeholder names such as "Dalaran access questline (name TODO)" show up as conflicts; once the
   report looks right, import with `--prefer-bundle` so the researched values replace them.
4. Regenerate `quest_targets.md` and commit data + generated Lua + targets together.

````text
You are a meticulous World of Warcraft researcher. Find out WHERE AND HOW each quest below starts, for the
game mode **World of Warcraft: Forever** (Blizzard, live since November 2026, interface 1.60.1 – not
Classic Era, not Season of Discovery, not retail). Only use information explicitly about WoW Forever.
The answer feeds an addon that shows players why a quest matters and puts a map pin on its start.

SOURCES (read live, cite, note the access date):
  https://www.wowhead.com/forever/quest=<id> and /forever/de/quest=<id>   (quest: ID, names, start, chain)
  https://www.wowhead.com/forever/npc=<id>  and /forever/de/npc=<id>     (NPC: ID, names, map + coordinates)
  https://www.wowhead.com/forever/item=<id>                              (item page tab "Reward from" finds
                                                                           a quest whose ID is unknown)
  https://foreverdb.net/de/                                               (cross-check only)

QUESTS TO RESEARCH (key – names | what the data already has | why the builds need it | missing fields):
{{QUESTS}}

EXISTING NPC KEYS (reuse them; fill their null IDs and missing locations instead of creating duplicates):
{{NPC_KEYS}}

TASK – for every quest above:
  1. Find the quest on Wowhead Forever: by its questId if given, otherwise by name or via the "Reward from"
     tab of one of the listed reward items. Fill "questId", "name" (enUS + deDE exactly as Wowhead shows them;
     replace placeholder names that contain "TODO", "verify" or "prüfen"), "zone" (zone of the quest start),
     "level", "minLevel", "groupSize" (1 solo, 5 group/elite/dungeon, 10/20/40 raid), "side"
     (ALLIANCE / HORDE / BOTH), "repeatable", "weekly" where they apply.
  2. How it starts:
     - Started by an NPC → "giver": the NPC key. Add/complete the NPC record: "npcId", "name" (enUS + deDE),
       "kind": "QUEST_GIVER", "side", and "location": {"uiMapId": null, "x": <0-1>, "y": <0-1>,
       "zone": {"enUS": ..., "deDE": ...}}. Coordinates: Wowhead shows 0–100, divide by 100 (43.2 → 0.432).
       "zone" MUST be the name of the map the coordinates belong to, exactly as the game names it
       (a capital city is its own map, e.g. "Orgrimmar", "Ironforge"; a giver inside a dungeon uses the
       dungeon's map name and gets "note": "inside <dungeon>"). Leave "uiMapId" null unless Wowhead states
       the uiMapID explicitly. Several spawn points → the one Wowhead marks for the quest start; list the
       others in the NPC "note".
     - Started by an item (looted or found) or a game object → "giver" stays absent; put the start into the
       quest "note" ({"enUS": "Starts from the item <name> (item <id>), dropped by <NPC> in <zone>.", "deDE": ...})
       and add an "unresolved" entry (kind QUEST, reason "starts from item/object").
  3. Chains: if the quest is not the first quest of its chain, the player has to start at the first one.
     Add a record for EVERY earlier quest of the chain (new keys, same fields incl. giver and NPC location)
     and link them with "prereqs" (each quest lists the key(s) of the quest(s) directly before it).
  4. Variants: some quests exist as several quests – one per faction and/or one per class (e.g. the Tier 0.5
     quests, the Onyxia attunement). Then:
     - keep the EXISTING key as the shared record: "questId" only if every variant has the same ID (else
       null), "side": "BOTH", no "giver" when the variants start at different NPCs, and a "note" that names
       each variant's start ({"enUS": "Alliance: <NPC>, <zone> <x>, <y>; Horde: <NPC>, <zone> <x>, <y>", "deDE": ...});
     - add one record per variant with the key "<EXISTING_KEY>_A" / "<EXISTING_KEY>_H" (per class:
       "<EXISTING_KEY>_<CLASS>_A" / "_H", CLASS = WARRIOR, PALADIN, HUNTER, ROGUE, PRIEST, SHAMAN, MAGE,
       WARLOCK, DRUID), each with its own "questId", "giver", "side" and the variant's names;
     - add the variants' NPCs with locations as usual, and list the variant keys in "conflicts"
       (context = the existing key) so the maintainer can link them to the right builds.
  5. "verified": true only for records whose Wowhead Forever page you opened and whose ID, names and start
     you confirmed. "refs": the URLs you used.

KEYS – never rename an existing key (fix "name" instead). New keys: UPPER_SNAKE_CASE of the English name
("Anthion Harmon" → "ANTHION_HARMON"). Every "giver" must be a key from EXISTING NPC KEYS or an NPC record
in your answer; every "prereqs" entry must be a quest key from the list above or a quest record in your
answer.

FORMAT – output exactly ONE JSON object (no comments, no trailing commas) inside a single ```json block:
{
  "bundleVersion": 1,
  "scope": {"kind": "WORLD"},
  "generatedAt": "<YYYY-MM-DD>",
  "generator": "<model name>",
  "quests": [ {"key": "...", "questId": <id or null>, "name": {"enUS": "...", "deDE": "..."},
               "zone": {"enUS": "...", "deDE": "..."}, "giver": "<NPC_KEY>", "minLevel": 58, "level": 60,
               "groupSize": 1, "side": "BOTH", "prereqs": ["<QUEST_KEY>"], "note": {"enUS": "...", "deDE": "..."},
               "verified": true, "refs": ["..."]} ],
  "npcs":   [ {"key": "...", "npcId": <id or null>, "name": {"enUS": "...", "deDE": "..."}, "kind": "QUEST_GIVER",
               "location": {"uiMapId": null, "x": <0-1>, "y": <0-1>, "zone": {"enUS": "...", "deDE": "..."}},
               "side": "BOTH", "note": {"enUS": "..."}, "verified": true, "refs": ["..."]} ],
  "unresolved": [ {"kind": "QUEST|NPC|OTHER", "name": {"enUS": "..."}, "context": "<QUEST_KEY>",
                   "reason": "...", "candidateUrls": ["..."]} ],
  "conflicts": [ {"context": "<QUEST_KEY>", "options": ["..."], "chosen": "...", "reason": "..."} ],
  "sourceNotes": [ {"name": "...", "url": "...", "accessed": "<YYYY-MM-DD>", "note": "..."} ]
}
Only the fields listed here – no "items", "builds" or "instances". Omit a field you could not confirm
(or set an ID to null); never guess IDs, names or coordinates – use "unresolved" instead.
If the answer would be too long, split it into parts "PART 1/n", "PART 2/n", … – each a complete, valid
JSON object of this format.

After the JSON block, add a plain-text table: quest key | starts at (NPC / item / object) | zone x, y |
chain start (first quest key) | confidence (high / medium / low) – and list the quests you could not find.
````

---

## Tips

* ChatGPT answers are often long: ask for **one build per part** for big classes (Druid).
* If ChatGPT cannot open a site (paywall/bot protection), it must say so in `sourceNotes` – do not accept
  silently "remembered" lists.
* Wowhead Forever item URLs look like `https://www.wowhead.com/forever/de/item=252561/lebendige-krone`.
* After importing, `/bis` → Settings → Data in game lists **invalid item IDs** the client does not know –
  feed those back into Prompt C.
* Prompt D results: hover the quest in Journey → Route in game; the tooltip shows the giver and
  coordinates, and the row's "Map" button places the pin – a pin in the wrong place means the coordinates
  belong to another map than the record's `location.zone`.
