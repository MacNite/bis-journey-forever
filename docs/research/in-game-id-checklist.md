# In-game ID checklist – dungeons

Generated from `data/world/instances.json` on 2026-12-10. Raid bosses (Barrow Deeps, Hyjal Summit) are
left open on purpose and are not listed. Every value below came from the addon extraction and is
unconfirmed until it is seen in the client.

## Setup (once per login)

1. `/bis debug` – BiS Journey then reports instances and kills it cannot match.
2. Paste this into chat (or a macro). It prints every boss pull and kill with the encounter ID,
   encounter name, success flag, instance ID and floor:

```
/run local f=CreateFrame("Frame")f:RegisterEvent("ENCOUNTER_START")f:RegisterEvent("ENCOUNTER_END")f:SetScript("OnEvent",function(_,e,id,n,_,_,ok)print(e,id,n,ok,select(8,GetInstanceInfo()),C_Map.GetBestMapForUnit("player"))end)
```

3. On entering a dungeon and on every new floor, run:

```
/run local _,_,_,_,_,_,_,i=GetInstanceInfo()print("instance",i,GetInstanceInfo(),"floor",C_Map.GetBestMapForUnit("player"),GetSubZoneText())
```

No macro? `/etrace` (Event Trace) shows the same ENCOUNTER_START / ENCOUNTER_END payloads; the first
argument is the encounter ID.

## What to record

* **Instance ID** – the first number after `instance`. Tick it if it matches, otherwise write the value.
* **Floors** – every `floor` number you see inside the dungeon (also the ones already listed).
* **Encounter ID** – the number after `ENCOUNTER_END` for each boss. Tick it if it matches; if it is one
  of the alternatives, or a new number, write it down. Rares, quest bosses and events may fire nothing –
  write `none` then.
* Copy the chat lines or this file with your notes back into a session; the IDs are then written into the
  data with `verified` evidence.

## Dungeons

### Hall of Thanes (13–20) · `HALL_OF_THANES`

- [ ] Instance ID **3065** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Faldrim Anvilmar | BOSS | 3493 |  |  |
| [ ] | Magmatus | BOSS | 3495 |  |  |
| [ ] | Plunder | BOSS | 3494 |  |  |
| [ ] | Durgen Dirgehammer | BOSS | 3496 |  |  |

### Ragefire Chasm (13–18) · `RAGEFIRE_CHASM`

- [ ] Instance ID **389** · floors: 213

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Oggleflint | BOSS | 2732 | 430 |  |
| [ ] | Taragaman the Hungerer | BOSS | 2733 | 431 |  |
| [ ] | Jergosh the Invoker | BOSS | 2734 | 432 |  |
| [ ] | Bazzalan | BOSS | 2735 | 433 |  |

### Ruins of Lordaeron (15–22) · `RUINS_OF_LORDAERON`

- [ ] Instance ID **2999** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Witherfang | BOSS | 3353 |  |  |
| [ ] | The Baron | BOSS | 3355 |  |  |
| [ ] | Viktor the Vile | BOSS | 3411 |  |  |
| [ ] | The Abandoned | BOSS | 3357 |  |  |
| [ ] | Bjork | BOSS | 3412 |  |  |
| [ ] | Lordaeron Captain | RARE | 3408 |  |  |
| [ ] | Rath'mael | BOSS | 3354 |  |  |

### Wailing Caverns (15–24) · `WAILING_CAVERNS`

- [ ] Instance ID **43** · floors: 279

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Lady Anacondra | BOSS | 585 |  |  |
| [ ] | Lord Cobrahn | BOSS | 586 |  |  |
| [ ] | Kresh | BOSS | 587 |  |  |
| [ ] | Lord Pythas | BOSS | 588 |  |  |
| [ ] | Skum | BOSS | 589 |  |  |
| [ ] | Lord Serpentis | BOSS | 590 |  |  |
| [ ] | Verdan the Everliving | BOSS | 591 |  |  |
| [ ] | Mutanus the Devourer | BOSS | 592 |  |  |
| [ ] | Deviate Faerie Dragon | RARE | — |  |  |

### The Deadmines (17–26) · `THE_DEADMINES`

- [ ] Instance ID **36** · floors: 291, 292

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Rhahk'Zor | BOSS | 2741 | 161 |  |
| [ ] | Miner Johnson | RARE | 3676 |  |  |
| [ ] | Sneed's Shredder | BOSS | — |  |  |
| [ ] | Sneed | BOSS | 2742 | 162 |  |
| [ ] | Gilnid | BOSS | 2743 | 163 |  |
| [ ] | Mr. Smite | BOSS | 2745 | 164 |  |
| [ ] | Captain Greenskin | BOSS | 2744 | 166 |  |
| [ ] | Edwin VanCleef | BOSS | 2747 | 167 |  |
| [ ] | Cookie | BOSS | 2746 | 165 |  |

### Shadowfang Keep (20–30) · `SHADOWFANG_KEEP`

- [ ] Instance ID **33** · floors: 310, 313, 315, 316

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Rethilgore | BOSS | 2748 | 464 |  |
| [ ] | Fel Steed / Shadow Charger | BOSS | — |  |  |
| [ ] | Razorclaw the Butcher | BOSS | 2749 | 465 |  |
| [ ] | Baron Silverlaine | BOSS | 2750 | 466 |  |
| [ ] | Commander Springvale | BOSS | 2751 | 467 |  |
| [ ] | Odo the Blindwatcher | BOSS | 2752 | 468 |  |
| [ ] | Arugal's Voidwalker | BOSS | — |  |  |
| [ ] | Fenrus the Devourer | BOSS | 2753 | 469 |  |
| [ ] | Wolf Master Nandos | BOSS | 2754 | 470 |  |
| [ ] | Archmage Arugal | BOSS | 2755 | 471 |  |
| [ ] | Deathsworn Captain | RARE | — |  |  |

### Blackfathom Deeps (24–32) · `BLACKFATHOM_DEEPS`

- [ ] Instance ID **48** · floors: 221, 222, 223

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Ghamoo-ra | BOSS | 2916 | 219, 2761 |  |
| [ ] | Lady Sarevess | BOSS | 2915 | 220, 2762 |  |
| [ ] | Gelihast | BOSS | 2914 | 221, 2763 |  |
| [ ] | Lorgus Jett | BOSS | 2913 | 222 |  |
| [ ] | Baron Aquanis | BOSS | — |  |  |
| [ ] | Old Serra'kis | BOSS | 2912 | 224, 2765 |  |
| [ ] | Twilight Lord Kelris | BOSS | 2911 | 225, 2766 |  |
| [ ] | Aku'mai | BOSS | 2910 | 226, 2767 |  |

### The Stockade (24–32) · `THE_STOCKADE`

- [ ] Instance ID **34** · floors: 225

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Targorr the Dread | RARE | 2756 |  |  |
| [ ] | Kam Deepfury | BOSS | 2757 |  |  |
| [ ] | Hamhock | RARE | 2758 |  |  |
| [ ] | Dextren Ward | BOSS | 2759 |  |  |
| [ ] | Bazil Thredd | RARE | 2760 |  |  |
| [ ] | Bruegal Ironknuckle | RARE | — |  |  |

### Excavation Site: Wetlands (26–33) · `EXCAVATION_SITE_WETLANDS`

- [ ] Instance ID **2998** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Saltspine | BOSS | 3480 |  |  |
| [ ] | Shadetooth | BOSS | 3481 |  |  |
| [ ] | Relic Guardian | BOSS | 3482 |  |  |

### City of Dalaran (28–35) · `CITY_OF_DALARAN`

- [ ] Instance ID **2959** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Atrexis the Grave Knight | BOSS | 3311 |  |  |
| [ ] | Lyn the Ignored | EVENT | 3310 |  |  |
| [ ] | Arcane Anomaly | BOSS | 3298 |  |  |
| [ ] | Mana Devourer | BOSS | 3300 |  |  |
| [ ] | Fel Ancient | BOSS | 3299 |  |  |
| [ ] | Unstable Sentinel | BOSS | 3302 |  |  |
| [ ] | Arcanic Enigma | BOSS | 3301 |  |  |
| [ ] | Shade of the Archmage | BOSS | 3303 |  |  |

### Gnomeregan (29–38) · `GNOMEREGAN`

- [ ] Instance ID **90** · floors: 226, 227, 228, 229

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Techbot | BOSS | — |  |  |
| [ ] | Grubbis | BOSS | 2768 | 379 |  |
| [ ] | Viscous Fallout | BOSS | 2769 | 378 |  |
| [ ] | Electrocutioner 6000 | BOSS | 2770 | 380 |  |
| [ ] | Crowd Pummeler 9-60 | BOSS | 2771 | 381 |  |
| [ ] | Mekgineer Thermaplugg | BOSS | 2772 | 382 |  |
| [ ] | Dark Iron Ambassador | RARE | — |  |  |

### Razorfen Kraul (29–38) · `RAZORFEN_KRAUL`

- [ ] Instance ID **47** · floors: 301

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Roogug | RARE | 2773 |  |  |
| [ ] | Aggem Thorncurse | BOSS | 2774 | 439 |  |
| [ ] | Razorfen Spearhide | BOSS | — |  |  |
| [ ] | Death Speaker Jargba | BOSS | 2775 | 440 |  |
| [ ] | Overlord Ramtusk | BOSS | 2776 | 441 |  |
| [ ] | Agathelos the Raging | BOSS | 2777 | 883 |  |
| [ ] | Charlga Razorflank | BOSS | 2778 | 443 |  |
| [ ] | Blind Hunter | RARE | — |  |  |
| [ ] | Earthcaller Halmgar | RARE | — |  |  |

### Scarlet Monastery (30–46) · `SCARLET_MONASTERY`

- [ ] Instance ID **189** · floors: 302, 303, 304, 305

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Interrogator Vishas | BOSS | 444 |  |  |
| [ ] | Bloodmage Thalnos | BOSS | 2779 | 445 |  |
| [ ] | Houndmaster Loksey | BOSS | 446 |  |  |
| [ ] | Arcanist Doan | BOSS | 447 |  |  |
| [ ] | Herod | BOSS | 448 |  |  |
| [ ] | High Inquisitor Fairbanks | BOSS | 449 |  |  |
| [ ] | Scarlet Commander Mograine | BOSS | — |  |  |
| [ ] | High Inquisitor Whitemane | BOSS | 450 |  |  |
| [ ] | Azshir the Sleepless | RARE | — |  |  |
| [ ] | Fallen Champion | RARE | — |  |  |
| [ ] | Ironspine | RARE | — |  |  |

### The Drowned City (35–42) · `THE_DROWNED_CITY`

- [ ] Instance ID **2970** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Zul'Alai | BOSS | 3474 |  |  |
| [ ] | Var'Taka | BOSS | 3475 |  |  |
| [ ] | Captain Dreadrise | BOSS | 3476 |  |  |
| [ ] | Primeval Elemental | BOSS | 3511 |  |  |
| [ ] | Deathless Marrow | BOSS | 3478 |  |  |
| [ ] | Min'loth the Serpent | BOSS | 3479 |  |  |
| [ ] | Umbra | RARE | — |  |  |
| [ ] | Gill | RARE | — |  |  |
| [ ] | "Pyromancer" Braxton | RARE | — |  |  |

### Razorfen Downs (37–46) · `RAZORFEN_DOWNS`

- [ ] Instance ID **129** · floors: 300

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Tuten'kash | BOSS | 2780 | 434 |  |
| [ ] | Plaguemaw the Rotting | QUEST | 2781 |  |  |
| [ ] | Mordresh Fire Eye | BOSS | 2782 | 435 |  |
| [ ] | Glutton | BOSS | 2784 | 436 |  |
| [ ] | Ragglesnout | RARE | 2783 |  |  |
| [ ] | Amnennar the Coldbringer | BOSS | 2785 | 437 |  |
| [ ] | Henry Stern | BOSS | — |  |  |

### Krol'dok Stronghold (40–47) · `KROLDOK_STRONGHOLD`

- [ ] Instance ID **3039** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Bossman Toof | BOSS | — |  |  |
| [ ] | Slavecrusher Grox | BOSS | 3450 |  |  |
| [ ] | Twilight Commander Zarmok | BOSS | 3452 |  |  |
| [ ] | War Handler Ashka | BOSS | 3453 |  |  |
| [ ] | Nar'gurk | BOSS | 3449 |  |  |
| [ ] | Kroog | RARE | — |  |  |
| [ ] | Overlord Mugg | BOSS | 3451 |  |  |

### Uldaman (41–51) · `ULDAMAN`

- [ ] Instance ID **70** · floors: 230, 231

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Olaf | BOSS | — |  |  |
| [ ] | Revelosh | BOSS | 547 |  |  |
| [ ] | Eric "The Swift" | BOSS | — |  |  |
| [ ] | The Lost Dwarves | BOSS | 548 |  |  |
| [ ] | Ironaya | BOSS | 549 |  |  |
| [ ] | Obsidian Sentinel | BOSS | 1887 |  |  |
| [ ] | Ancient Stone Keeper | BOSS | 551 |  |  |
| [ ] | Galgann Firehammer | BOSS | 552 |  |  |
| [ ] | Grimlok | BOSS | 553 |  |  |
| [ ] | Archaedas | BOSS | 554 |  |  |

### Zul'Farrak (44–54) · `ZULFARRAK`

- [ ] Instance ID **209** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Antu'sul | BOSS | 595 |  |  |
| [ ] | Sandfury Executioner | BOSS | — |  |  |
| [ ] | Sergeant Bly | EVENT | — |  |  |
| [ ] | Gahz'rilla | QUEST | 594 |  |  |
| [ ] | Hydromancer Velratha | BOSS | 593 |  |  |
| [ ] | Theka the Martyr | BOSS | 596 |  |  |
| [ ] | Witch Doctor Zum'rah | BOSS | 597 |  |  |
| [ ] | Nekrum Gutchewer | BOSS | 598 |  |  |
| [ ] | Shadowpriest Sezz'ziz | BOSS | 599 |  |  |
| [ ] | Ruuzlu | BOSS | — |  |  |
| [ ] | Chief Ukorz Sandscalp | BOSS | 600 |  |  |
| [ ] | Zerillis | RARE | — |  |  |
| [ ] | Sandarr Dunereaver | RARE | — |  |  |
| [ ] | Dustwraith | RARE | — |  |  |

### Maraudon (45–57) · `MARAUDON`

- [ ] Instance ID **349** · floors: 280, 281

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Veng | QUEST | — |  |  |
| [ ] | Noxxion | BOSS | 422 |  |  |
| [ ] | Razorlash | BOSS | 423 |  |  |
| [ ] | Lord Vyletongue | BOSS | 424 |  |  |
| [ ] | Tinkerer Gizlock | BOSS | 427 |  |  |
| [ ] | Maraudos | QUEST | — |  |  |
| [ ] | Celebras the Cursed | BOSS | 425 |  |  |
| [ ] | Princess Theradras | BOSS | 429 |  |  |
| [ ] | Landslide | BOSS | 426 |  |  |
| [ ] | Rotgrip | BOSS | 428 |  |  |
| [ ] | Meshlok the Harvester | RARE | — |  |  |

### Alcaz Prison (48–55) · `ALCAZ_PRISON`

- [ ] Instance ID **2994** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Blazeroar | BOSS | 3409 |  |  |
| [ ] | Overseer Wrex | BOSS | 3403 |  |  |
| [ ] | The Questioner | BOSS | 3415 |  |  |
| [ ] | Tidemistress Ca'zass | BOSS | 3410 |  |  |
| [ ] | Katerina the Cleaner | BOSS | 3418 |  |  |

### Sunken Temple (50–60) · `SUNKEN_TEMPLE`

- [ ] Instance ID **109** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Gasher | BOSS | — |  |  |
| [ ] | Hukku | BOSS | — |  |  |
| [ ] | Loro | BOSS | — |  |  |
| [ ] | Mijan | BOSS | — |  |  |
| [ ] | Zolo | BOSS | — |  |  |
| [ ] | Zul'Lor | BOSS | — |  |  |
| [ ] | Atal'alarion | EVENT | 3582 |  |  |
| [ ] | Atal'ai Defenders | EVENT | — |  |  |
| [ ] | Jammal'an the Prophet | BOSS | 3589 | 488 |  |
| [ ] | Shade of Eranikus | BOSS | 3584 | 493 |  |
| [ ] | Ogom the Wretched | BOSS | — |  |  |
| [ ] | Weaver | BOSS | 3587 |  |  |
| [ ] | Dreamscythe | BOSS | 3588 |  |  |
| [ ] | Hazzas | BOSS | 3585 |  |  |
| [ ] | Morphaz | BOSS | 3586 |  |  |
| [ ] | Spawn of Hakkar | BOSS | — |  |  |
| [ ] | Avatar of Hakkar | QUEST | 3583 | 492 |  |

### Blackrock Depths (52–60) · `BLACKROCK_DEPTHS`

- [ ] Instance ID **230** · floors: 242, 243

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Lord Roccor | BOSS | 228 |  |  |
| [ ] | High Interrogator Gerstahn | BOSS | 227 |  |  |
| [ ] | Gorosh the Dervish | BOSS | — |  |  |
| [ ] | Houndmaster Grebmar | BOSS | 229 |  |  |
| [ ] | Golem Lord Argelmach | BOSS | 237 |  |  |
| [ ] | Grizzle | BOSS | — |  |  |
| [ ] | Ambassador Flamelash | BOSS | 242 |  |  |
| [ ] | Eviscerator | BOSS | — |  |  |
| [ ] | Pyromancer Loregrain | RARE | 231 |  |  |
| [ ] | Anub'shiah | BOSS | — |  |  |
| [ ] | Warder Stilgiss | BOSS | 233 |  |  |
| [ ] | Hedrum the Creeper | BOSS | — |  |  |
| [ ] | Emperor Dagran Thaurissan | BOSS | 2790 | 245 |  |
| [ ] | Fineous Darkvire | BOSS | 234 |  |  |
| [ ] | Princess Moira Bronzebeard | BOSS | 2789 |  |  |
| [ ] | Theldren | QUEST | — |  |  |
| [ ] | General Angerforge | BOSS | 236 |  |  |
| [ ] | Ring of Law | EVENT | 230 |  |  |
| [ ] | Hurley Blackbreath | BOSS | 238 |  |  |
| [ ] | Watchman Doomgrip | BOSS | — |  |  |
| [ ] | Lord Incendius | BOSS | 232 |  |  |
| [ ] | Bael'Gar | BOSS | 235 |  |  |
| [ ] | Magmus | BOSS | 244 |  |  |
| [ ] | Verek | BOSS | — |  |  |
| [ ] | Panzor the Invincible | RARE | — |  |  |
| [ ] | Ok'thor the Breaker | BOSS | — |  |  |
| [ ] | Guzzler | EVENT | — |  |  |
| [ ] | Phalanx | BOSS | 239 |  |  |
| [ ] | Ribbly Screwspigot | BOSS | 240 |  |  |
| [ ] | Plugger Spazzring | BOSS | 241 |  |  |
| [ ] | The Vault | EVENT | 2791 |  |  |
| [ ] | The Seven | EVENT | 243 |  |  |

### Dire Maul (54–60) · `DIRE_MAUL`

- [ ] Instance ID **429** · floors: 235, 236, 237, 238, 239, 240

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Pusillin | BOSS | 2792 |  |  |
| [ ] | Tendris Warpwood | BOSS | 350 |  |  |
| [ ] | Guard Mol'dar | BOSS | 362 |  |  |
| [ ] | Lethtendris | BOSS | 345 |  |  |
| [ ] | Illyanna Ravenoak | BOSS | 347 |  |  |
| [ ] | Zevrim Thornhoof | BOSS | 343 |  |  |
| [ ] | Captain Kromcrush | BOSS | 366 |  |  |
| [ ] | Hydrospawn | BOSS | 344 |  |  |
| [ ] | Magister Kalendris | BOSS | 348 |  |  |
| [ ] | Guard Fengus | BOSS | 364 |  |  |
| [ ] | Cho'Rush the Observer | BOSS | 367 |  |  |
| [ ] | Guard Slip'kik | BOSS | 365 |  |  |
| [ ] | Alzzin the Wildshaper | BOSS | 346 |  |  |
| [ ] | King Gordok | BOSS | 368 |  |  |
| [ ] | Immol'thar | BOSS | 349 |  |  |
| [ ] | Prince Tortheldrin | BOSS | 361 |  |  |
| [ ] | Isalien | QUEST | — |  |  |
| [ ] | Ferra | BOSS | — |  |  |
| [ ] | Stomper Kreeg | BOSS | 363 |  |  |
| [ ] | Lord Hel'nurath | RARE | 2793 |  |  |
| [ ] | Tsu'zee | RARE | 2794 |  |  |

### Blackmaw Hold (55–60) · `BLACKMAW_HOLD`

- [ ] Instance ID **2974** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Withermaw | BOSS | 3315 |  |  |
| [ ] | Impaan the Imprisoner | BOSS | 3316 |  |  |
| [ ] | Bonesnout the Unbroken | BOSS | 3322 |  |  |
| [ ] | Elder Shaman Bloodmane | BOSS | 3327 |  |  |
| [ ] | Varrox Bleakhoof | BOSS | 3334 |  |  |
| [ ] | Blackmaw Behemoth | BOSS | 3323 |  |  |
| [ ] | Unbound Spirit | BOSS | 3336 |  |  |
| [ ] | Moontouched Wanderer | RARE | — |  |  |
| [ ] | Tunnelweb Matriarch | RARE | — |  |  |
| [ ] | Mopes | RARE | — |  |  |
| [ ] | Sabella No-Eyes | RARE | — |  |  |
| [ ] | Gortek the Apprentice | RARE | — |  |  |

### Blackrock Spire (55–60) · `BLACKROCK_SPIRE`

- [ ] Instance ID **229** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Pyroguard Emberseer | BOSS | 3062 | 276 |  |
| [ ] | Highlord Omokk | BOSS | 267 |  |  |
| [ ] | Spirestone Lord Magus | RARE | — |  |  |
| [ ] | Warchief Rend Blackhand | BOSS | 3063 | 278 |  |
| [ ] | Gyth | BOSS | — |  |  |
| [ ] | Shadow Hunter Vosh'gajin | BOSS | 268 |  |  |
| [ ] | Gizrul the Slavener | BOSS | 273 |  |  |
| [ ] | The Beast | BOSS | 3068 | 279 |  |
| [ ] | War Master Voone | BOSS | 269 |  |  |
| [ ] | Mor Grayhoof | QUEST | — |  |  |
| [ ] | Lord Valthalak | QUEST | 3070 |  |  |
| [ ] | Mother Smolderweb | BOSS | 270 |  |  |
| [ ] | Urok Doomhowl | EVENT | 271 |  |  |
| [ ] | Quartermaster Zigris | BOSS | 272 |  |  |
| [ ] | Halycon | BOSS | 274 |  |  |
| [ ] | General Drakkisath | BOSS | 3069 | 280 |  |
| [ ] | Overlord Wyrmthalak | BOSS | 275 |  |  |
| [ ] | Spirestone Butcher | RARE | — |  |  |
| [ ] | Ghok Bashguud | RARE | — |  |  |
| [ ] | Spirestone Battle Lord | RARE | — |  |  |
| [ ] | Jed Runewatcher | RARE | — |  |  |
| [ ] | Crystal Fang | RARE | — |  |  |
| [ ] | Bannok Grimaxe | RARE | — |  |  |
| [ ] | Burning Felguard | RARE | — |  |  |
| [ ] | Solakar Flamewreath | BOSS | 277 |  |  |
| [ ] | Goraluk Anvilcrack | BOSS | — |  |  |

### Scholomance (58–60) · `SCHOLOMANCE`

- [ ] Instance ID **289** · floors: 306, 307, 308, 309

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Kirtonos the Herald | QUEST | 2805 |  |  |
| [ ] | Blood Steward of Kirtonos | BOSS | — |  |  |
| [ ] | Jandice Barov | BOSS | 2804 |  |  |
| [ ] | Rattlegore | BOSS | 2811 |  |  |
| [ ] | Vectus | BOSS | 2813 |  |  |
| [ ] | Marduk Blackpool | BOSS | 2809 |  |  |
| [ ] | Kormok | QUEST | 3055 |  |  |
| [ ] | Ras Frostwhisper | BOSS | 2810 |  |  |
| [ ] | Instructor Malicia | BOSS | 2803 |  |  |
| [ ] | Doctor Theolen Krastinov | BOSS | 2802 |  |  |
| [ ] | Darkmaster Gandling | BOSS | 2801 |  |  |
| [ ] | Lorekeeper Polkelt | BOSS | 2808 |  |  |
| [ ] | The Ravenian | BOSS | 2812 |  |  |
| [ ] | Lord Alexei Barov | BOSS | 2807 |  |  |
| [ ] | Lady Illucia Barov | BOSS | 2806 |  |  |
| [ ] | Death Knight Darkreaver | RARE | — |  |  |

### Shaper's Terrace (58–60) · `SHAPERS_TERRACE`

- [ ] Instance ID **3001** · floors: missing

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | Titanosaur | BOSS | 3498 |  |  |
| [ ] | Snowtalon | BOSS | 3597 |  |  |
| [ ] | Venomridge | BOSS | 3501 |  |  |
| [ ] | Cinder | BOSS | 3503 |  |  |
| [ ] | Bolt | BOSS | 3505 |  |  |
| [ ] | Thunderhoof | BOSS | 3500 |  |  |
| [ ] | Vitrix | BOSS | 3600 |  |  |
| [ ] | Direhorn Matriarch | BOSS | 3507 |  |  |
| [ ] | Izha'Rel and Tor'Rel | BOSS | 3499 |  |  |
| [ ] | Nanaya | BOSS | 3502 |  |  |
| [ ] | King Op | RARE | 3504 |  |  |

### Stratholme (58–60) · `STRATHOLME`

- [ ] Instance ID **329** · floors: 317, 318

| ✓ | Boss | Kind | Encounter ID | Alternatives seen in addons | Seen in game |
|---|---|---|---:|---|---|
| [ ] | The Unforgiven | BOSS | 472 |  |  |
| [ ] | Ezra Grimm | BOSS | 2797 |  |  |
| [ ] | Hearthsinger Forresten | RARE | 473 |  |  |
| [ ] | Black Guard Swordsmith | EVENT | 2795 |  |  |
| [ ] | Timmy the Cruel | BOSS | 474 |  |  |
| [ ] | Postmaster Malown | EVENT | 2798 |  |  |
| [ ] | Nerub'enkan | BOSS | 480 |  |  |
| [ ] | Skul | RARE | 2799 |  |  |
| [ ] | Ramstein the Gorger | BOSS | 483 |  |  |
| [ ] | Stonespine | RARE | 2800 |  |  |
| [ ] | Cannon Master Willey | BOSS | 475 |  |  |
| [ ] | Maleki the Pallid | BOSS | 481 |  |  |
| [ ] | Balnazzar (Grand Crusader Dathrohan) | BOSS | 478 |  |  |
| [ ] | Magistrate Barthilas | BOSS | 482 |  |  |
| [ ] | Archivist Galford | BOSS | 477 |  |  |
| [ ] | Baron Rivendare | BOSS | 484 |  |  |
| [ ] | Malor the Zealous | BOSS | 476 |  |  |
| [ ] | Crimson Hammersmith | EVENT | 2796 |  |  |
| [ ] | Stratholme Courier | BOSS | — |  |  |
| [ ] | Baroness Anastari | BOSS | 479 |  |  |
