# Dungeon sets T0 / T0.5 and the T0.5 questline – 2026-12-20

Goal: data for the new Sets tab – every class's Dungeon Set 1 (T0) and Dungeon Set 2 (T0.5) with
pieces, set bonuses and the upgrade questline – without inventing anything. Result:
`data/world/sets.json` (18 sets + chain), 86 new quest records and altQuestIds in `data/world/quests.json`,
1 NPC, 12 new items in `data/items/dungeon_sets.json`.

## Sources and method

| Source | Used for | Notes |
|---|---|---|
| Wowhead Forever tooltip API (`nether.wowhead.com/forever[/de]/tooltip/{item,item-set,quest,npc}/<id>`) | everything stored | Item tooltips carry the set block: `<!--si…-->` groups list the interchangeable items per set slot (the role variants), plus the `(N) Set:` bonus lines (enUS and deDE). Quest tooltips give name, objectives and the reward/required class. |
| Web search summaries (wowpedia, warcraft.wiki.gg, warcrafttavern, hardcorehelper, mobalytics) | order of the shared chain steps only | Full pages of these sites (and wowhead.com pages, bot challenge) were not reachable from the build environment. The step order matches the classic chain; the quest records stay `verified: false`. |

Steps:

1. Item-set tooltips for the 9 T0 sets (181–189) and the 9 T0.5 sets (1667–1778) → piece list.
2. Item tooltips of every piece → slot, class, set-slot groups (variants) and bonuses. Variants were
   assigned to roles by their stats (spell power / healing / agility+strength / defense+stamina).
3. Quest-ID scan 8900–9035, 84140–84215 and 97400–97460 → the class turn-in quests (name +
   class + reward pieces) and the shared chain quests.
4. German quest and set names from `/forever/de/`; three quests have no German name on Wowhead and keep a
   translated fallback ("Die angemessene Entlohnung", "Anthions Abschiedsworte", "Das Beste gibt's zum
   Schluss").

## Findings

* **Role variants (SoD-style).** WoW Forever's T0.5 has several versions of every piece for most classes:
  Druid Caster/Healer/Melee/Tank, Paladin Melee/Healer/Tank, Priest Healer/Caster, Shaman
  Caster/Healer/Melee, Warrior Melee/Tank; Hunter, Mage, Rogue and Warlock have one. Each set also lists
  a generic placeholder item per slot (no durability, not obtainable, not in the catalog) – excluded.
* **Two quest-ID families.** Every class turn-in exists with its classic ID (8905–9022) and a re-issued
  ID (84147–84210). Horde Paladin (97411–97414) and Alliance Shaman (97447–97450) only have new IDs.
  Stored: `questId` = new ID, `altQuestIds` = classic ID; the addon counts either as completed.
* **Turn-ins** per class and faction: An Earnest Proposition (bracers), Just Compensation (belt + gloves,
  one of the two), Anthion's Parting Words (boots + legs + shoulders, choice), Saving the Best for Last
  (head + chest, choice). Each requires the matching T0 pieces and offers every role variant as choice.
* **Mux Manascrambler** (16014, Gadgetzan) added as NPC; coordinates unknown.

### Sets

| Set | itemSetId | Name (enUS / deDE) | Variants | Pieces (slot: item IDs per variant) |
|---|---|---|---|---|
| `T0_DRUID` | 185 | Wildheart Raiment / Herz der Wildnis | – | HEAD: 16720<br>SHOULDER: 16718<br>CHEST: 16706<br>WRIST: 16714<br>HANDS: 16717<br>WAIST: 16716<br>LEGS: 16719<br>FEET: 16715 |
| `T0_HUNTER` | 186 | Beaststalker Armor / Rüstung des Bestienjägers | – | HEAD: 16677<br>SHOULDER: 16679<br>CHEST: 16674<br>WRIST: 16681<br>HANDS: 16676<br>WAIST: 16680<br>LEGS: 16678<br>FEET: 16675 |
| `T0_MAGE` | 181 | Magister's Regalia / Ornat des Magisters | – | HEAD: 16686<br>SHOULDER: 16689<br>CHEST: 16688<br>WRIST: 16683<br>HANDS: 16684<br>WAIST: 16685<br>LEGS: 16687<br>FEET: 16682 |
| `T0_PALADIN` | 188 | Lightforge Armor / Esse des Lichts | – | HEAD: 16727<br>SHOULDER: 16729<br>CHEST: 16726<br>WRIST: 16722<br>HANDS: 16724<br>WAIST: 16723<br>LEGS: 16728<br>FEET: 16725 |
| `T0_PRIEST` | 182 | Vestments of the Devout / Gewänder des Gläubigen | – | HEAD: 16693<br>SHOULDER: 16695<br>CHEST: 16690<br>WRIST: 16697<br>HANDS: 16692<br>WAIST: 16696<br>LEGS: 16694<br>FEET: 16691 |
| `T0_ROGUE` | 184 | Shadowcraft Armor / Rüstung der Schattenkunst | – | HEAD: 16707<br>SHOULDER: 16708<br>CHEST: 16721<br>WRIST: 16710<br>HANDS: 16712<br>WAIST: 16713<br>LEGS: 16709<br>FEET: 16711 |
| `T0_SHAMAN` | 187 | The Elements / Die Elemente | – | HEAD: 16667<br>SHOULDER: 16669<br>CHEST: 16666<br>WRIST: 16671<br>HANDS: 16672<br>WAIST: 16673<br>LEGS: 16668<br>FEET: 16670 |
| `T0_WARLOCK` | 183 | Dreadmist Raiment / Nebel der Furcht | – | HEAD: 16698<br>SHOULDER: 16701<br>CHEST: 16700<br>WRIST: 16703<br>HANDS: 16705<br>WAIST: 16702<br>LEGS: 16699<br>FEET: 16704 |
| `T0_WARRIOR` | 189 | Battlegear of Valor / Schlachtrüstung der Ehre | – | HEAD: 16731<br>SHOULDER: 16733<br>CHEST: 16730<br>WRIST: 16735<br>HANDS: 16737<br>WAIST: 16736<br>LEGS: 16732<br>FEET: 16734 |
| `T05_DRUID` | 1667 | Feralheart Raiment / Ungezähmtes Herz | CASTER, HEALER, MELEE, TANK | HEAD: 226773 / 226786 / 226792 / 226801<br>SHOULDER: 226778 / 226785 / 226790 / 226798<br>CHEST: 226776 / 226783 / 226795 / 226804<br>WRIST: 226775 / 226782 / 226788 / 226796<br>HANDS: 226777 / 226784 / 226793 / 226802<br>WAIST: 226772 / 226780 / 226789 / 226797<br>LEGS: 226779 / 226787 / 226791 / 226799<br>FEET: 226774 / 226781 / 226794 / 226803 |
| `T05_HUNTER` | 1669 | Beastmaster Armor / Rüstung der Tierherrschaft | – | HEAD: 226887<br>SHOULDER: 226884<br>CHEST: 226886<br>WRIST: 226885<br>HANDS: 226883<br>WAIST: 226888<br>LEGS: 226882<br>FEET: 226881 |
| `T05_MAGE` | 1671 | Sorcerer's Regalia / Ornat der Zauberkünste | – | HEAD: 226935<br>SHOULDER: 226936<br>CHEST: 226932<br>WRIST: 226929<br>HANDS: 226930<br>WAIST: 226934<br>LEGS: 226933<br>FEET: 226931 |
| `T05_PALADIN` | 1673 | Soulforge Armor / Rüstung der Seelenschmiede | MELEE, HEALER, TANK | HEAD: 226976 / 226981 / 226989<br>SHOULDER: 226969 / 226979 / 226987<br>CHEST: 226973 / 226984 / 226992<br>WRIST: 226970 / 226977 / 226985<br>HANDS: 226975 / 226982 / 226990<br>WAIST: 226971 / 226978 / 226986<br>LEGS: 226972 / 226980 / 226988<br>FEET: 226974 / 226983 / 226991 |
| `T05_PRIEST` | 1675 | Vestments of the Virtuous / Gewänder des Tugendhaften | HEALER, CASTER | HEAD: 226947 / 226957<br>SHOULDER: 226951 / 226955<br>CHEST: 226945 / 226960<br>WRIST: 226949 / 226953<br>HANDS: 226950 / 226958<br>WAIST: 226948 / 226954<br>LEGS: 226946 / 226956<br>FEET: 226952 / 226959 |
| `T05_ROGUE` | 1676 | Darkmantle Armor / Rüstung der Finsternis | – | HEAD: 226829<br>SHOULDER: 226826<br>CHEST: 226825<br>WRIST: 226830<br>HANDS: 226828<br>WAIST: 226832<br>LEGS: 226827<br>FEET: 226831 |
| `T05_SHAMAN` | 1679 | The Five Thunders / Die fünf Donner | CASTER, HEALER, MELEE | HEAD: 227002 / 227013 / 227021<br>SHOULDER: 227003 / 227011 / 227019<br>CHEST: 227004 / 227016 / 227024<br>WRIST: 227001 / 227009 / 227017<br>HANDS: 227006 / 227014 / 227022<br>WAIST: 227008 / 227010 / 227018<br>LEGS: 227005 / 227012 / 227020<br>FEET: 227007 / 227015 / 227023 |
| `T05_WARLOCK` | 1681 | Deathmist Raiment / Roben des Todesnebels | – | HEAD: 226909<br>SHOULDER: 226912<br>CHEST: 226906<br>WRIST: 226907<br>HANDS: 226911<br>WAIST: 226905<br>LEGS: 226910<br>FEET: 226908 |
| `T05_WARRIOR` | 1778 | Battlegear of Heroism / Schlachtrüstung des Heldentums | MELEE, TANK | HEAD: 226860 / 226869<br>SHOULDER: 226858 / 226867<br>CHEST: 226862 / 226872<br>WRIST: 226863 / 226865<br>HANDS: 226861 / 226870<br>WAIST: 226864 / 226866<br>LEGS: 226859 / 226868<br>FEET: 226857 / 226871 |

### Class turn-in quests (new ID, classic ID in brackets)

| Class | Side | Bracers | Belt + Gloves | Boots + Legs + Shoulders | Head + Chest |
|---|---|---|---|---|---|
| Druid | Alliance | 84147 (8905) | 84163 (8926) | 84179 (8951) | 84195 (8999) |
| Druid | Horde | 84155 (8913) | 84171 (8927) | 84187 (9016) | 84203 (9007) |
| Hunter | Alliance | 84148 (8906) | 84164 (8931) | 84180 (8952) | 84196 (9000) |
| Hunter | Horde | 84156 (8914) | 84172 (8938) | 84188 (9017) | 84204 (9008) |
| Mage | Alliance | 84149 (8907) | 84165 (8932) | 84181 (8953) | 84197 (9001) |
| Mage | Horde | 84157 (8915) | 84173 (8939) | 84189 (9018) | 84205 (9014) |
| Paladin | Alliance | 84150 (8908) | 84166 (8933) | 84182 (8954) | 84198 (9002) |
| Paladin | Horde | 97411 | 97412 | 97413 | 97414 |
| Priest | Alliance | 84151 (8909) | 84167 (8934) | 84183 (8955) | 84199 (9003) |
| Priest | Horde | 84158 (8916) | 84174 (8940) | 84190 (9019) | 84206 (9009) |
| Rogue | Alliance | 84152 (8910) | 84168 (8935) | 84184 (8956) | 84200 (9004) |
| Rogue | Horde | 84159 (8917) | 84175 (8941) | 84191 (9020) | 84207 (9010) |
| Shaman | Alliance | 97447 | 97448 | 97449 | 97450 |
| Shaman | Horde | 84160 (8918) | 84176 (8942) | 84192 (8957) | 84208 (9011) |
| Warlock | Alliance | 84153 (8911) | 84169 (8936) | 84185 (8958) | 84201 (9005) |
| Warlock | Horde | 84161 (8919) | 84177 (8943) | 84193 (9021) | 84209 (9012) |
| Warrior | Alliance | 84154 (8912) | 84170 (8937) | 84186 (8959) | 84202 (9006) |
| Warrior | Horde | 84162 (8920) | 84178 (8944) | 84194 (9022) | 84210 (9013) |

### Shared chain steps

**Bracers** (WRIST):
1. class turn-in quest

**Belt and gloves** (WAIST, HANDS):
1. A Supernatural Device (8922) + A Supernatural Device (8923)
2. The Ectoplasmic Distiller (8921)
3. Hunting for Ectoplasm (8924)
4. A Portable Power Source (8925)
5. A Shifty Merchant (8928)
6. Return to Deliana (8977) + Return to Mokvar (8978)
7. class turn-in quest

**Boots, legs and shoulders** (FEET, LEGS, SHOULDER):
1. In Search of Anthion (8929) + In Search of Anthion (8930)
2. Dead Man's Plea (8945)
3. Proof of Life (8946)
4. Anthion's Strange Request (8947)
5. Anthion's Old Friend (8948)
6. Falrin's Vendetta (8949)
7. The Instigator's Enchantment (8950)
8. The Challenge (9015)
9. class turn-in quest

**Head and chest** (HEAD, CHEST):
1. Bodley's Unfortunate Fate (8960)
2. Three Kings of Flame (8961)
3. Components of Importance (8962) **or** Components of Importance (8963) **or** Components of Importance (8964) **or** Components of Importance (8965)
4. The Left Piece of Lord Valthalak's Amulet (8966) **or** The Left Piece of Lord Valthalak's Amulet (8967) **or** The Left Piece of Lord Valthalak's Amulet (8968) **or** The Left Piece of Lord Valthalak's Amulet (8969)
5. I See Alcaz Island In Your Future... (8970)
6. More Components of Importance (8986) **or** More Components of Importance (8985) **or** More Components of Importance (8987) **or** More Components of Importance (8988)
7. The Right Piece of Lord Valthalak's Amulet (8989) **or** The Right Piece of Lord Valthalak's Amulet (8990) **or** The Right Piece of Lord Valthalak's Amulet (8991) **or** The Right Piece of Lord Valthalak's Amulet (8992)
8. Final Preparations (8994)
9. Mea Culpa, Lord Valthalak (8995)
10. Return to Bodley (8996)
11. Back to the Beginning (8997) + Back to the Beginning (8998)
12. class turn-in quest


## Still open

* Which quest-ID family the live client marks completed (both are checked, so detection works either way).
* Coordinates of Mux Manascrambler; quest givers of the new chain quests are partly unknown.
* The 12 variant items new to the catalog (226791, 226863, 226884, 226905–226908, 226912, 226972,
  226976, 226986, 227022) and all new quest records are `verified: false` until checked in game.
* Existing T0.5 catalog items list vendor sources (Mokvar, Deliana, Ironforge Guard) from an older import;
  left unchanged here.
