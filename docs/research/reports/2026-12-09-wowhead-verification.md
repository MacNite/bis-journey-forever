# Data verification against Wowhead Forever and AtlasLoot – 2026-12-09

Goal: fill in the IDs and names that `main` lists as unknown and confirm unverified records,
using Wowhead Forever and the WoW Forever version of AtlasLoot. Every change can be re-checked with
`tools/verify_wowhead.py` (see "Re-running" at the end).

## Summary

| | before (`main`) | after |
|---|---|---|
| Items `verified: true` | 436 / 851 | **714 / 851** |
| Items `verified: false` | 415 | **137** |
| Items with a placeholder German name (`[English name]`) | 309 | **43** |
| Bosses without `npcId` (chests excluded) | 81 | **0** |
| NPCs without `npcId` | 7 | **3** |
| Quests without `questId` | 9 | 9 (see "Still open") |
| `encounterId`, Forever `instanceId`, `factionId` | unknown | unknown (not published on Wowhead) |

Field corrections were rare: apart from German names, every value Wowhead prints already matched the
catalog except for the items listed under "Changes".

## Sources and what was reachable

| Source | Used for | Notes |
|---|---|---|
| Wowhead Forever tooltip API (`nether.wowhead.com/forever[/de]/tooltip/{item,npc,quest,zone}/<id>`) | all checks | Public endpoint used by Wowhead's tooltip script. 1 047 item IDs (catalog + recipe items), all known to Wowhead Forever. |
| Wowhead Classic tooltip API (`nether.wowhead.com/classic[/de]/…`) | German item names only | Only where Wowhead Forever itself shows `[English name]`, only for classic item IDs (< 200000) and only when Classic has the same English name. On a random sample of 40 classic items that *do* have a German name on Wowhead Forever, Classic and Forever agreed 40/40. |
| Full wowhead.com pages | – | Not used: they sit behind a bot challenge (CloudFront), so "Dropped by"/"Sold by" lists beyond the tooltip were not available. |
| AtlasLoot Classic Forever (Sliccer, CurseForge) | – | Not reachable from the build environment (CurseForge blocks automated access; no public source repository). |
| [AtlasLootForeverImenso](https://github.com/Imenso/AtlasLootForeverImenso) `Reference.lua` | cross-check only | The only WoW Forever AtlasLoot loot table that was reachable. Pulled from foreverchanges.pro during the beta (2026-09-20) and described by its author as "not proof", so it never sets `verified`. Covers the classic dungeons; none of the level-50+ Forever dungeons. |

## Rules applied

An item is set to `verified: true` only when **all** of the following hold:

1. enUS name, quality, item level, required level, slot (`equipLoc`), armor type, bind, unique and the
   printed class restriction match the Wowhead Forever tooltip (after the corrections below);
2. the German name is known (not a `[placeholder]`);
3. **every** source is confirmed:
   * `drop` from a boss – the tooltip's "Dropped by" names that boss (aliases: *Mizzle the Crafty* =
     Gordok Tribute, *Grand Crusader Dathrohan* = Balnazzar); for NPCs stored as `boss: null` with the
     NPC name in `note`, or `other` sources whose text names the NPC, the tooltip must name that NPC;
   * `craft` – the recipe item's tooltip teaches this item, with the same profession, skill, spell and
     reagents;
   * `world` auction house – only together with another confirmed source, and only for BoE items;
   * `quest`, `vendor`, trash drops and other free text cannot be confirmed from a tooltip;
   * items without any source (reagents) need only 1 and 2.

`verified: true` is never downgraded. NPC/quest records keep `verified: false` (coordinates, givers
and prerequisites are not on the tooltip); their IDs were filled only when the Wowhead Forever NPC
tooltip gave the exact name **and** a zone matching the instance (or the NPC's zone).

Wowhead names were taken over 1:1 except for whitespace (Wowhead has `Wache  Mol'dar` with two spaces).

## Changes

### Items (`data/items/*.json`)

* **278 items newly `verified: true`** (all rules above met).
* **266 German names filled** from Wowhead Classic (rule above), e.g. Warstrife Leggings →
  *Kriegszwist-Gamaschen*, Bonecrusher → *Knochenzermalmer*, Idol of Ferocity → *Götze der Wildheit*.
* **Corrections from Wowhead Forever:**
  * 272431 Tidal Totem – added the missing quality `RARE`, item level 65, `BOP`, not unique, required
    level 60, armor type `NONE`.
  * 10020 Stormcloth Vest – craft `skill` was `null`, now 190 (from the recipe tooltip).
  * Missing `dropChance` filled from the tooltip: 9469 Gahz'rilla Scale Armor 30.35 %, 14548 Royal Cap
    Spaulders 11.06 %, 18309 Gloves of Restoration 18.26 %, and the named-NPC drops 12462, 12606, 13353,
    13498, 13502, 16695, 18048, 18761, 22334.
* **Sources filled where the catalog had none** (Wowhead "Dropped by" names a boss that already exists
  in `instances.json`):
  * 280061 Spike Crested Bracers – was "unidentified creature", now drop Blackmaw Hold / Bonesnout the
    Unbroken (31.27 %).
  * 18304 Greenroot Mail – was "acquisition unconfirmed", now drop Dire Maul / Pusillin (19.13 %).
  * 276434 Black Guard Skullcap – was "acquisition unconfirmed", now drop Stratholme / Black Guard
    Swordsmith (33.32 %).
  * 280063 Bloodfur Bulwark and 280078 Apprentice's Protective Treads – "unidentified creature" text
    replaced by the Wowhead dropper (*Withermaw* / *Welkschlund*, *Gortek the Apprentice* /
    *Gortek der Lehrling*); their instance is not known, so they stay `other`.

### Bosses, NPCs, quests (`data/world/*.json`)

* **81 boss `npcId`s filled** – every boss of BRD, Stratholme, Scholomance, Dire Maul, BRS, Sunken
  Temple, Zul'Farrak, Maraudon, Onyxia's Lair, Alcaz Prison and Krol'dok Stronghold now has one. 65
  candidates came from the reviewed research bundle (`data/reviewed/world.json`), 16 were classic NPC
  IDs; all passed the name + zone check. Two were accepted by hand:
  * Onyxia (10184): exact name and "Dragonkin (Boss)", but Wowhead's tooltip has no zone.
  * Balnazzar (10813): the catalog name is "Balnazzar (Grand Crusader Dathrohan)" (both phases); the
    NPC is *Balnazzar*. Names left unchanged.
* **NPC IDs filled:** Pix Xizzix 227853, Taelan Fordring 1842 (name corrected to *Highlord Taelan
  Fordring* / *Hochlord Taelan Fordring*), Latronicus Moonspear 7877, Talo Thornhoof 7776.
* **German names from Wowhead Forever** – the WoW Forever German client uses the modern names (many
  proper names were changed back to English years ago), so classic-era translations were replaced:
  Baron Totenschwur → *Baron Rivendare*, Marduk Schwarzborn → *Marduk Blackpool*, Hauptmann Krombruch →
  *Captain Kromcrush*, Fineous Dunkelader → *Fineous Darkvire*, Prinzessin Moira Bronzebart →
  *Prinzessin Moira Bronzebeard*, Kriegshäuptling Rend Schwarzfaust → *Kriegshäuptling Rend Blackhand*,
  Felsspitz-Lordmagus → *Maguslord der Felsspitzoger*, Schemen von Eranikus → *Eranikus' Schemen*,
  quest In Träumen → *In den Träumen*. This matters for the boss-kill detection, which matches German
  boss names where no `encounterId` is known. 23 missing German boss/NPC/quest names were added.
  Note: Wowhead has *De Rückeroberung des Schwarzschlunds* for Blackmaw Reclamation ("De" probably a
  client typo) – kept as published.
* 198 of the 200 IDs the world data now contains pass the check; the other two are the hand-accepted
  Onyxia and Balnazzar above.

## AtlasLoot cross-check

Drop sources with a boss, compared with the AtlasLoot Forever reference table:

| | count |
|---|---|
| same boss | 277 |
| item not in the reference (mostly T0.5 summons, Forever-only items, chests) | 73 |
| reference lists the item under another boss / trash | 12 |
| instance not covered by the reference | 17 |

Of the 48 still-unverified items with a boss drop source, the reference agrees with the catalog for 26
– useful as a priority list for the in-game check, but not proof. The 12 disagreements:

| ID | Item | Catalog | AtlasLoot reference |
|---|---|---|---|
| 18700 | Malefic Bracers | Scholomance / Old Treasure Chest | Trash |
| 18736 | Plaguehound Leggings | Stratholme / Baron Rivendare | Trash |
| 22334 | Band of Mending | Stratholme / Sothos and Jarien's Heirlooms | Balnazzar (Wowhead agrees: Grand Crusader Dathrohan 2.0 %) |
| 22254 | Wand of Eternal Light | BRD / Secret Safe | Dark Coffer, Watchman Doomgrip |
| 22255 | Magma Forged Band | BRD / Secret Safe | Dark Coffer, Watchman Doomgrip |
| 16713 | Shadowcraft Belt (verified on `main`) | BRS / Quartermaster Zigris | Trash |
| 18701 | Innervating Band (5 boss sources) | Scholomance bosses | Trash |
| 18044 | Hurley's Tankard (verified) | BRD / Hurley Blackbreath | Grim Guzzler |

## Still open

* **137 items unverified** (appendix A; reasons overlap): 50 have quest or vendor sources (a tooltip
  cannot confirm those), 55 have trash or boss drops the tooltip does not name, 9 rely on `other` text,
  43 have no German name on Wowhead yet, 43 are blocked only or also by the required-level question
  below. These need the in-game check or the full Wowhead pages.
* **Required level** (appendix B): Wowhead prints no "Requires Level" for 103 items, almost all quest
  rewards. That may be real (no requirement) or a tooltip rendering choice, so the catalog values were
  kept; the 43 of them that were unverified stay unverified (the other 60 were already verified on
  `main` and keep that). One look at such an item in game settles all of them.
* **Quest IDs still `null`:** `LETHTENDRIS_WEB` and `DEADLIEST_CATCH` are side-neutral parents – the
  side-specific keys already carry the IDs (7488/7489, 89015/91611); `AN_EARNEST_PROPOSITION` and
  `ANTHIONS_PARTING_WORDS` exist once per class on Wowhead (classic IDs 8905–8920 and 8951–8959; the
  data already uses Forever-specific IDs such as 97447, so the classic ones were not used);
  `ONYXIA_ATTUNEMENT` differs per side; `SAVING_THE_BEST_FOR_LAST`, `DALARAN_ACCESS`,
  `WATCHERS_OWL_INTRO` (names still TODO) and `PIX_WEEKLY_DUNGEON` (rotates) were not found / not
  applicable.
* **NPC IDs still `null`:** Gatekeeper Rageroar, Tiala Whitemane, Fayran Elthas (no candidate ID).
* **Not published on Wowhead:** all `encounterId`s, `instanceId` of the Forever instances, faction IDs
  (Wowhead has no faction tooltip), the REALS currency item ID. Chests have no `npcId` by design.
* **Wowhead names an unlisted dropper** for four reagents (appendix C) – informational.

## Re-running

```bash
python tools/verify_wowhead.py fetch  --cache .wowhead-cache   # cached, ~0.3 s between requests
python tools/verify_wowhead.py report --cache .wowhead-cache   # what would change, conflicts
python tools/verify_wowhead.py apply  --cache .wowhead-cache   # write corrections / verified flags
python tools/verify_wowhead.py world  --cache .wowhead-cache --fetch   # boss/NPC/quest IDs
python tools/build_data.py
```

`.wowhead-cache/` is git-ignored. Delete it to pick up newer Wowhead data.

## Appendix

### A. Items still `verified: false` (137)

| ID | Item | File | Not confirmed by Wowhead |
|---|---|---|---|
| 647 | Destiny | warrior.json | drop BLACKROCK_DEPTHS/trash ×2; drop BLACKROCK_SPIRE/trash ×15; drop BLACKROCK_SPIRE/GHOK_BASHGUUD; drop STRATHOLME/trash ×12; drop SCHOLOMANCE/trash ×10; drop DIRE_MAUL/trash ×4; auction house |
| 812 | Glowing Brightwood Staff | priest.json | drop BLACKROCK_DEPTHS/trash ×11; drop BLACKROCK_SPIRE/trash ×8; drop STRATHOLME/trash ×3; drop DIRE_MAUL/trash ×2; auction house |
| 944 | Elemental Mage Staff | mage.json | drop SCHOLOMANCE/DARKMASTER_GANDLING; drop BLACKROCK_SPIRE/trash ×5; drop STRATHOLME/trash ×9; drop BLACKROCK_SPIRE/WARCHIEF_REND_BLACKHAND; drop SCHOLOMANCE/trash ×4; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; other ×2 |
| 1443 | Jeweled Amulet of Cainwyn | priest.json | drop BLACKROCK_SPIRE/trash ×14; drop BLACKROCK_SPIRE/PYROGUARD_EMBERSEER; drop STRATHOLME/trash ×12; drop SCHOLOMANCE/trash ×7; drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/KIRTONOS_THE_HERALD; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV; auction house |
| 2100 | Precisely Calibrated Boomstick | warrior.json | drop SUNKEN_TEMPLE/trash ×6; drop ZULFARRAK/trash ×2; drop BLACKROCK_DEPTHS/trash ×2; drop MARAUDON/trash ×3; auction house |
| 9533 | Masons Fraternity Ring | hunter.json | required level not printed; quest |
| 10455 | Chained Essence of Eranikus | hunter.json | required level not printed; quest |
| 11962 | Manacle Cuffs | mage.json | required level not printed; quest |
| 12103 | Star of Mystaria | priest.json | drop STRATHOLME/trash; drop STRATHOLME/BALNAZZAR ×2 |
| 12544 | Thrall's Resolve | druid.json | required level not printed; quest |
| 12545 | Eye of Orgrimmar | priest.json | required level not printed; quest |
| 12553 | Swiftwalker Boots | rogue.json | drop BLACKROCK_DEPTHS/PRINCESS_MOIRA_BRONZEBEARD; other |
| 12554 | Hands of the Exalted Herald | paladin.json | drop BLACKROCK_DEPTHS/PRINCESS_MOIRA_BRONZEBEARD; other |
| 12555 | Battlechaser's Greaves | warrior.json | drop BLACKROCK_DEPTHS/trash ×13 |
| 12895 | Breastplate of the Chromatic Flight | warrior.json | required level not printed; quest |
| 12945 | Legplates of the Chromatic Defier | paladin.json | required level not printed; quest |
| 13001 | Maiden's Circle | priest.json | drop BLACKROCK_SPIRE/trash ×17; drop STRATHOLME/trash ×7; drop SCHOLOMANCE/trash ×10; drop SCHOLOMANCE/RATTLEGORE; auction house |
| 13348 | Demonshear | warrior.json | drop STRATHOLME/trash; drop STRATHOLME/BALNAZZAR |
| 13358 | Wyrmtongue Shoulders | druid.json | drop STRATHOLME/trash; drop STRATHOLME/BALNAZZAR ×2 |
| 13360 | Gift of the Elven Magi | priest.json | drop STRATHOLME/trash; drop STRATHOLME/BALNAZZAR |
| 13369 | Fire Striders | mage.json | drop STRATHOLME/trash; drop STRATHOLME/BALNAZZAR |
| 13958 | Wyrmthalak's Shackles | priest.json | required level not printed; quest ×2 |
| 13959 | Omokk's Girth Restrainer | warrior.json | required level not printed; quest ×2 |
| 13963 | Voone's Vice Grips | hunter.json | required level not printed; quest ×2 |
| 13965 | Blackhand's Breadth | warrior.json | required level not printed; quest ×2 |
| 13966 | Mark of Tyranny | warrior.json | required level not printed; quest ×2 |
| 13968 | Eye of the Beast | priest.json | required level not printed; quest ×2 |
| 14552 | Stockade Pauldrons | paladin.json | drop BLACKROCK_DEPTHS/trash ×8; drop BLACKROCK_SPIRE/trash ×12; drop STRATHOLME/trash ×9; drop SCHOLOMANCE/trash ×2; drop DIRE_MAUL/trash ×3; auction house |
| 14553 | Sash of Mercy | paladin.json | drop BLACKROCK_SPIRE/trash ×7; drop BLACKROCK_SPIRE/GYTH; drop STRATHOLME/trash ×9; drop BLACKROCK_SPIRE/WARCHIEF_REND_BLACKHAND; drop SCHOLOMANCE/trash ×5; drop SCHOLOMANCE/RAS_FROSTWHISPER; drop DIRE_MAUL/trash; other ×2 |
| 14557 | The Lion Horn of Stormwind | warrior.json | drop BLACKROCK_SPIRE/trash ×3 |
| 14558 | Lady Maye's Pendant | paladin.json | drop BLACKROCK_SPIRE/GENERAL_DRAKKISATH; drop BLACKROCK_SPIRE/trash |
| 14612 | Bloodmail Legguards | shaman.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 14615 | Bloodmail Gauntlets | shaman.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 14616 | Bloodmail Boots | warrior.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 14620 | Deathbone Girdle | paladin.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 14621 | Deathbone Sabatons | paladin.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 14622 | Deathbone Gauntlets | paladin.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 14623 | Deathbone Legguards | paladin.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 14624 | Deathbone Chestplate | paladin.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 14640 | Cadaverous Gloves | rogue.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 14641 | Cadaverous Walkers | druid.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 15411 | Mark of Fordring | warrior.json | required level not printed; quest |
| 15413 | Ornate Adamantium Breastplate | warrior.json | required level not printed; quest |
| 15421 | Shroud of the Exile | mage.json | required level not printed; quest |
| 15805 | Penelope's Rose | paladin.json | required level not printed; quest |
| 15806 | Mirah's Song | warrior.json | required level not printed; quest |
| 16058 | Fordring's Seal | paladin.json | required level not printed; quest |
| 18289 | Barbed Thorn Necklace | shaman.json | drop DIRE_MAUL/trash ×5 |
| 18296 | Marksman Bands | hunter.json | drop DIRE_MAUL/trash ×6 |
| 18368 | Gordok's Gloves | hunter.json | required level not printed; quest ×2 |
| 18420 | Bonecrusher | druid.json | required level not printed; quest ×2 |
| 18421 | Backwood Helm | hunter.json | required level not printed; quest ×2 |
| 18458 | Modest Armguards | shaman.json | drop DIRE_MAUL/GUARD_FENGUS; drop DIRE_MAUL/GUARD_SLIPKIK; drop DIRE_MAUL/GUARD_MOLDAR |
| 18466 | Royal Seal of Eldre'Thalas | warrior.json | required level not printed; quest |
| 18467 | Royal Seal of Eldre'Thalas | warlock.json | required level not printed; quest |
| 18468 | Royal Seal of Eldre'Thalas | mage.json | required level not printed; quest |
| 18469 | Royal Seal of Eldre'Thalas | priest.json | required level not printed; quest |
| 18471 | Royal Seal of Eldre'Thalas | shaman.json | required level not printed; quest |
| 18491 | Lorespinner | priest.json | required level not printed; quest ×2 |
| 18494 | Denwatcher's Shoulders | shaman.json | drop DIRE_MAUL/GUARD_SLIPKIK; drop DIRE_MAUL/GUARD_MOLDAR |
| 18497 | Sublime Wristguards | priest.json | drop DIRE_MAUL/GUARD_SLIPKIK; drop DIRE_MAUL/GUARD_MOLDAR |
| 18538 | Treant's Bane | shaman.json | drop DIRE_MAUL/GORDOK_TRIBUTE |
| 18680 | Ancient Bone Bow | rogue.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 18681 | Burial Shawl | mage.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 18700 | Malefic Bracers | druid.json | drop SCHOLOMANCE/OLD_TREASURE_CHEST; drop SCHOLOMANCE/trash ×13 |
| 18701 | Innervating Band | rogue.json | drop SCHOLOMANCE/DARKMASTER_GANDLING; drop SCHOLOMANCE/trash ×8; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/KIRTONOS_THE_HERALD; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 18717 | Hammer of the Grand Crusader | paladin.json | drop STRATHOLME/trash; drop STRATHOLME/BALNAZZAR |
| 18736 | Plaguehound Leggings | hunter.json | drop STRATHOLME/trash ×8; drop STRATHOLME/BARON_RIVENDARE |
| 18741 | Morlune's Bracer | paladin.json | drop STRATHOLME/trash ×14 |
| 18742 | Stratholme Militia Shoulderguard | hunter.json | drop STRATHOLME/trash ×18 |
| 18743 | Gracious Cape | paladin.json | drop STRATHOLME/trash ×22 |
| 19426 | Orb of the Darkmoon | shaman.json | quest; vendor |
| 19491 | Amulet of the Darkmoon | warrior.json | quest; vendor |
| 19984 | Ebon Mask | rogue.json | required level not printed; quest |
| 20036 | Fire Ruby | mage.json | required level not printed; quest |
| 20037 | Arcane Crystal Pendant | mage.json | required level not printed; quest |
| 20082 | Woestave | priest.json | required level not printed; quest |
| 20133 | Skyfury Gauntlets | shaman.json | required level not printed; quest ×2; no German name |
| 20521 | Fury Visor | warrior.json | required level not printed; quest |
| 20534 | Abyss Shard | warlock.json | required level not printed; quest |
| 22254 | Wand of Eternal Light | priest.json | drop BLACKROCK_DEPTHS/SECRET_SAFE |
| 22255 | Magma Forged Band | rogue.json | drop BLACKROCK_DEPTHS/SECRET_SAFE |
| 22327 | Amulet of the Redeemed | paladin.json | drop STRATHOLME/SOTHOS_AND_JARIENS_HEIRLOOMS |
| 22328 | Legplates of Vigilance | paladin.json | drop STRATHOLME/SOTHOS_AND_JARIENS_HEIRLOOMS |
| 22329 | Scepter of Interminable Focus | mage.json | drop STRATHOLME/SOTHOS_AND_JARIENS_HEIRLOOMS |
| 22334 | Band of Mending | paladin.json | drop STRATHOLME/SOTHOS_AND_JARIENS_HEIRLOOMS |
| 23200 | Totem of Sustaining | shaman.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 23201 | Libram of Divinity | paladin.json | drop SCHOLOMANCE/LADY_ILLUCIA_BAROV; drop SCHOLOMANCE/LORD_ALEXEI_BAROV; drop SCHOLOMANCE/INSTRUCTOR_MALICIA; drop SCHOLOMANCE/THE_RAVENIAN; drop SCHOLOMANCE/LOREKEEPER_POLKELT; drop SCHOLOMANCE/DOCTOR_THEOLEN_KRASTINOV |
| 252591 | Mender's Mail Belt | shaman.json | craft |
| 260216 | Ouroboros Ring | warrior.json | required level not printed; quest; no German name |
| 260217 | Eagle's Head Signet | hunter.json | required level not printed; quest; no German name |
| 260219 | Engraved Band | warrior.json | required level not printed; quest; no German name |
| 270115 | Leggings of Freedom and Sorrow | druid.json | required level not printed; quest; no German name |
| 270124 | Warpwood Bracers | druid.json | required level not printed; quest ×2; no German name |
| 270125 | Satyrhide Armbands | hunter.json | required level not printed; quest ×2; no German name |
| 272406 | Channeler's Ring | paladin.json | vendor |
| 272431 | Tidal Totem | items.json | vendor |
| 272855 | Premier Luminous Shoulders | paladin.json | vendor ×2 |
| 274030 | Malleable Essence of Nature | warrior.json | required level not printed; other |
| 274217 | Premier Linkmail Walkers | shaman.json | vendor ×2 |
| 274432 | Stone Keeper Spire | druid.json | no German name |
| 275711 | Chimaera Wing Cape | shaman.json | quest |
| 276071 | The Black Helm | paladin.json | no German name |
| 276072 | Soulwoven Drape | priest.json | no German name |
| 276073 | Band of the Damned | mage.json | no German name |
| 276396 | Ezra's Seal of Authenticity | paladin.json | no German name |
| 276404 | Masterwork Crimson Hammer | paladin.json | no German name |
| 276434 | Black Guard Skullcap | shaman.json | no German name |
| 276743 | Fingerbreaker Stamp | paladin.json | no German name |
| 276744 | Zarla's Snack Pouch | shaman.json | no German name |
| 276746 | Defias Enforcer's Legguards | rogue.json | no German name |
| 276884 | Verek's Loyal Wraps | priest.json | no German name |
| 277559 | Shen'dralar Relic | warrior.json | quest; no German name |
| 279910 | Beastslayer's Trident | hunter.json | required level not printed; quest ×2; no German name |
| 280010 | Gargantuan Wristguards | warrior.json | no German name |
| 280012 | Talon of Tor'Rel | rogue.json | no German name |
| 280018 | Hammer of Thundering Hooves | druid.json | no German name |
| 280020 | Deep Jungle Rifle | warrior.json | no German name |
| 280022 | Scaleguard Scimitar | warrior.json | no German name |
| 280024 | Legplates of Reinforced Crystal | warrior.json | no German name |
| 280027 | Crownroar Chestplate | paladin.json | drop SHAPERS_TERRACE/SNOWTALON; drop SHAPERS_TERRACE/VITRIX; other; no German name |
| 280028 | Heartflame Gauntlets | paladin.json | drop SHAPERS_TERRACE/CINDER; drop SHAPERS_TERRACE/VITRIX; no German name |
| 280031 | Sparklance Wand | mage.json | other; no German name |
| 280032 | Bolt's Charged Eyeball | hunter.json | drop SHAPERS_TERRACE/BOLT; drop SHAPERS_TERRACE/VITRIX; no German name |
| 280057 | Robes of Dark Summons | priest.json | no German name |
| 280059 | Tuskblade Halberd | druid.json | no German name |
| 280061 | Spike Crested Bracers | warrior.json | no German name |
| 280063 | Bloodfur Bulwark | warrior.json | no German name |
| 280065 | Behemoth Bones | hunter.json | no German name |
| 280078 | Apprentice's Protective Treads | rogue.json | no German name |
| 284079 | High Clerist's Seal | priest.json | no German name |
| 284086 | Scarlet Executioner's Guise | warrior.json | no German name |
| 287026 | Escape Plan | rogue.json | other; no German name |
| 287033 | Furbolg Berserker's Boots | warrior.json | auction house; no German name |
| 287034 | Grove Subjugator's Blade | shaman.json | auction house; no German name |
| 287040 | Dinosaur Hide Belt | druid.json | other; no German name |
| 287070 | Skypierce Javelin | warrior.json | drop ZULFARRAK/trash ×6; drop SUNKEN_TEMPLE/trash ×2; drop MARAUDON/trash ×8; auction house; no German name |

### B. Wowhead prints no required level; catalog value kept (103)

Almost all are quest rewards. ID, name and the catalog value:

9533 Masons Fraternity Ring (40), 10455 Chained Essence of Eranikus (48), 10504 Green Lens (10), 11904 Spirit of Aquementas (47), 11962 Manacle Cuffs (50), 12544 Thrall's Resolve (48), 12545 Eye of Orgrimmar (48), 12895 Breastplate of the Chromatic Flight (57), 12945 Legplates of the Chromatic Defier (57), 13958 Wyrmthalak's Shackles (55), 13959 Omokk's Girth Restrainer (55), 13963 Voone's Vice Grips (55), 13965 Blackhand's Breadth (55), 13966 Mark of Tyranny (55), 13968 Eye of the Beast (55), 15411 Mark of Fordring (52), 15413 Ornate Adamantium Breastplate (52), 15421 Shroud of the Exile (52), 15805 Penelope's Rose (55), 15806 Mirah's Song (55), 15855 Ring of Protection (50), 16058 Fordring's Seal (52), 17705 Thrash Blade (45), 18368 Gordok's Gloves (56), 18403 Dragonslayer's Signet (60), 18404 Onyxia Tooth Pendant (60), 18420 Bonecrusher (56), 18421 Backwood Helm (56), 18466 Royal Seal of Eldre'Thalas (54), 18467 Royal Seal of Eldre'Thalas (54), 18468 Royal Seal of Eldre'Thalas (54), 18469 Royal Seal of Eldre'Thalas (54), 18471 Royal Seal of Eldre'Thalas (54), 18491 Lorespinner (54), 19107 Bloodseeker (58), 19108 Wand of Biting Cold (58), 19120 Rune of the Guard Captain (46), 19984 Ebon Mask (50), 20036 Fire Ruby (50), 20037 Arcane Crystal Pendant (50), 20082 Woestave (50), 20133 Skyfury Gauntlets (58), 20521 Fury Visor (50), 20534 Abyss Shard (50), 21318 Earth Warder's Gloves (45), 22084 Virtuous Sandals (58), 22150 Beads of Ogre Might (58), 226775 Feralheart Wraps (58), 226782 Feralheart Bindings (58), 226788 Feralheart Bands (58), 226796 Feralheart Wristguards (58), 226825 Darkmantle Tunic (58), 226826 Darkmantle Spaulders (58), 226827 Darkmantle Pants (58), 226828 Darkmantle Grips (58), 226829 Darkmantle Cap (58), 226830 Darkmantle Bracers (58), 226831 Darkmantle Footpads (58), 226832 Darkmantle Belt (58), 226865 Wristguards of Heroism (58), 226881 Beastmaster's Treads (58), 226882 Beastmaster's Pants (58), 226883 Beastmaster's Gauntlets (58), 226885 Beastmaster's Bindings (58), 226886 Beastmaster's Tunic (58), 226887 Beastmaster's Cap (58), 226888 Beastmaster's Belt (58), 226909 Deathmist Mask (58), 226910 Deathmist Leggings (58), 226911 Deathmist Wraps (58), 226929 Sorcerer's Bindings (58), 226930 Sorcerer's Gauntlets (58), 226931 Sorcerer's Sandals (58), 226932 Sorcerer's Robes (58), 226933 Sorcerer's Leggings (58), 226934 Sorcerer's Belt (58), 226935 Sorcerer's Crown (58), 226936 Sorcerer's Mantle (58), 226949 Virtuous Bracers (58), 226953 Virtuous Wraps (58), 226970 Soulforge Bracers (58), 226977 Soulforge Bindings (58), 226985 Soulforge Wristguards (58), 227001 Bindings of The Five Thunders (58), 227009 Bracers of The Five Thunders (58), 227017 Bands of The Five Thunders (58), 260211 Panic Hands (50), 260212 Bad Hat (50), 260216 Ouroboros Ring (47), 260217 Eagle's Head Signet (47), 260219 Engraved Band (47), 270115 Leggings of Freedom and Sorrow (38), 270124 Warpwood Bracers (54), 270125 Satyrhide Armbands (54), 270275 Cleansed Vilebranch Medallion (40), 274030 Malleable Essence of Nature (1), 274384 Illegible Dogtags (56), 275736 Horn of Ve'han (54), 275737 Hermit's Pauldron (54), 275738 Jereman's Bauble (54), 275740 Ring of Nature's Cycles (54), 276337 Thaelemaches' Talisman (56), 279910 Beastslayer's Trident (55)

### C. Wowhead names a dropper that no catalog source names (4)

| ID | Item | Wowhead tooltip | Catalog sources |
|---|---|---|---|
| 3577 | Gold Bar | dropped by Corporal Keeshan | – |
| 11382 | Blood of the Mountain | dropped by Molten Destroyer (12.72%) | – |
| 14048 | Bolt of Runecloth | dropped by Fyldren Moonfeather | – |
| 15417 | Devilsaur Leather | dropped by King Mosh (2.13%) | – |

### D. No German name on Wowhead Forever (43)

20133 Skyfury Gauntlets, 260216 Ouroboros Ring, 260217 Eagle's Head Signet, 260219 Engraved Band, 270115 Leggings of Freedom and Sorrow, 270124 Warpwood Bracers, 270125 Satyrhide Armbands, 274432 Stone Keeper Spire, 276071 The Black Helm, 276072 Soulwoven Drape, 276073 Band of the Damned, 276396 Ezra's Seal of Authenticity, 276404 Masterwork Crimson Hammer, 276434 Black Guard Skullcap, 276743 Fingerbreaker Stamp, 276744 Zarla's Snack Pouch, 276746 Defias Enforcer's Legguards, 276884 Verek's Loyal Wraps, 277559 Shen'dralar Relic, 279910 Beastslayer's Trident, 280010 Gargantuan Wristguards, 280012 Talon of Tor'Rel, 280018 Hammer of Thundering Hooves, 280020 Deep Jungle Rifle, 280022 Scaleguard Scimitar, 280024 Legplates of Reinforced Crystal, 280027 Crownroar Chestplate, 280028 Heartflame Gauntlets, 280031 Sparklance Wand, 280032 Bolt's Charged Eyeball, 280057 Robes of Dark Summons, 280059 Tuskblade Halberd, 280061 Spike Crested Bracers, 280063 Bloodfur Bulwark, 280065 Behemoth Bones, 280078 Apprentice's Protective Treads, 284079 High Clerist's Seal, 284086 Scarlet Executioner's Guise, 287026 Escape Plan, 287033 Furbolg Berserker's Boots, 287034 Grove Subjugator's Blade, 287040 Dinosaur Hide Belt, 287070 Skypierce Javelin

