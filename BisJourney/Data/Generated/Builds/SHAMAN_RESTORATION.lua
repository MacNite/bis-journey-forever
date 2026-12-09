-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/shaman/restoration.json
-- Regenerate with: python tools/build_data.py
-- Data version: 9eca7898423f
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["SHAMAN_RESTORATION"] = {
  class = "SHAMAN",
  enchants = {
    {
      name = { deDE = "+8 Intelligenz (Verfügbarkeit prüfen)", enUS = "+8 Intellect (verify availability)" },
      slot = "HEAD",
    },
    {
      name = { deDE = "+8 Intelligenz (Verfügbarkeit prüfen)", enUS = "+8 Intellect (verify availability)" },
      slot = "LEGS",
    },
    {
      name = { deDE = "+11 Heilung / +4 Zauberschaden", enUS = "+11 Healing / +4 Spell Damage" },
      slot = "NECK",
    },
    {
      name = { deDE = "+10 Intelligenz", enUS = "+10 Intellect" },
      slot = "CHEST",
    },
    {
      name = { deDE = "+24 Heilung", enUS = "+24 Healing" },
      slot = "WRIST",
    },
    {
      name = { enUS = "Mystic Rugged Armor Kit" },
      slot = "HANDS",
    },
    {
      name = { enUS = "Mystic Rugged Armor Kit" },
      slot = "FEET",
    },
    {
      name = { deDE = "Passende Heilungsverzauberung", enUS = "Best healing weapon enchant" },
      slot = "MAIN_HAND",
    },
  },
  key = "SHAMAN_RESTORATION",
  meta = {
    authors = { "MacNite" },
    notes = "Personal BiS favourites: ★ = BIS, ◇ = ALT. Not re-verified against ForeverDB/Wowhead.",
    sources = {
      { accessed = "2026-12-08", name = "Personal planning notes" },
      { name = "foreverbis.net", url = "https://foreverbis.net/shaman/restoration/alliance/" },
    },
    updated = "2026-12-08",
  },
  name = { deDE = "Wiederherstellung", enUS = "Restoration" },
  phases = {
    PRERAID = {
      pending = {
        {
          name = { enUS = "Black Guard Skullcap" },
          rank = "ALT",
          slot = "HEAD",
          sourceText = { deDE = "Stratholme – Black Guard Swordsmith", enUS = "Stratholme – Black Guard Swordsmith" },
        },
        {
          name = { enUS = "Insightful Hood" },
          rank = "ALT",
          slot = "HEAD",
          sourceText = {
            deDE = "Düsterbruch Nord – Cho'Rush der Beobachter",
            enUS = "Dire Maul North – Cho'Rush the Observer",
          },
        },
        {
          name = { deDE = "Animierte Kettenhalskette", enUS = "Animated Chain Necklace" },
          rank = "BIS",
          slot = "NECK",
          sourceText = { deDE = "Stratholme – Ramstein der Verschlinger", enUS = "Stratholme – Ramstein the Gorger" },
        },
        {
          name = { deDE = "Herz des Unholds", enUS = "Heart of the Fiend" },
          rank = "ALT",
          slot = "NECK",
          sourceText = { deDE = "Scholomance – Kirtonos der Herold", enUS = "Scholomance – Kirtonos the Herald" },
        },
        {
          name = { deDE = "Zahn von Gnarr", enUS = "Tooth of Gnarr" },
          rank = "ALT",
          slot = "NECK",
          sourceText = { deDE = "UBRS – General Drakkisath", enUS = "UBRS – General Drakkisath" },
        },
        {
          name = { deDE = "Drachenauge", enUS = "Dragon's Eye" },
          rank = "EASY",
          slot = "NECK",
          sourceText = { deDE = "Versunkener Tempel – Schemen von Eranikus", enUS = "Sunken Temple – Shade of Eranikus" },
        },
        {
          name = { deDE = "Kugel des Dunkelmonds", enUS = "Orb of the Darkmoon" },
          rank = "EASY",
          slot = "NECK",
          sourceText = { deDE = "Dunkelmond-Jahrmarkt – 1.200 Lose", enUS = "Darkmoon Faire – 1,200 tickets" },
        },
        {
          name = { deDE = "Lebendige Schultern", enUS = "Living Shoulders" },
          rank = "BIS",
          slot = "SHOULDER",
          sourceText = {
            deDE = "Lederverarbeitung 270 (Classic-Referenz) – Musterhändler Feralas",
            enUS = "Leatherworking 270 (Classic reference) – pattern vendor in Feralas",
          },
        },
        {
          name = { deDE = "Mantel der verlorenen Hoffnung", enUS = "Mantle of Lost Hope" },
          rank = "ALT",
          slot = "SHOULDER",
          sourceText = { deDE = "BRD – Lord Roccor", enUS = "BRD – Lord Roccor" },
        },
        {
          name = { enUS = "Royal Cap Spaulders" },
          rank = "ALT",
          slot = "SHOULDER",
          sourceText = { deDE = "Scholomance – Jandice Barov", enUS = "Scholomance – Jandice Barov" },
        },
        {
          name = { enUS = "Ironfeather Shoulders" },
          rank = "EASY",
          slot = "SHOULDER",
          sourceText = {
            deDE = "Lederverarbeitung 245 (Alternativen: Eternity Pauldrons, Spiritcaller Epaulets)",
            enUS = "Leatherworking 245 (alternatives: Eternity Pauldrons, Spiritcaller Epaulets)",
          },
        },
        {
          name = { deDE = "Balg der Wildnis", enUS = "Hide of the Wild" },
          rank = "BIS",
          slot = "BACK",
          sourceText = {
            deDE = "Lederverarbeitung 300 – Muster aus Knot Zwingschraubs Behälter, Düsterbruch Nord",
            enUS = "Leatherworking 300 – pattern from Knot Thimblejack's Cache, Dire Maul North",
          },
        },
        {
          name = { deDE = "Umhang des Kosmos", enUS = "Cloak of the Cosmos" },
          rank = "ALT",
          slot = "BACK",
          sourceText = { deDE = "Dire Maul West – Immol'thar", enUS = "Dire Maul West – Immol'thar" },
        },
        {
          name = { deDE = "Umhang der Erholung", enUS = "Cloak of Recovery (verify English name)" },
          rank = "ALT",
          slot = "BACK",
          sourceText = {
            deDE = "Pix Xizzix – 75 Reals (überspringen bei Balg der Wildnis)",
            enUS = "Pix Xizzix – 75 Reals (skip if Hide of the Wild)",
          },
        },
        {
          name = { enUS = "Chimaera Wing Cape" },
          rank = "EASY",
          slot = "BACK",
          sourceText = { deDE = "Quest „Bait the Beast“, Hyjal", enUS = "Quest 'Bait the Beast', Mount Hyjal" },
        },
        {
          name = { deDE = "Roben des Erhabenen", enUS = "Robes of the Exalted" },
          rank = "BIS",
          slot = "CHEST",
          sourceText = { deDE = "Stratholme – Baron Totenschwur", enUS = "Stratholme – Baron Rivendare" },
        },
        {
          name = { enUS = "Tunic of the Crescent Moon" },
          rank = "ALT",
          slot = "CHEST",
          sourceText = { deDE = "Stratholme – Baron Totenschwur", enUS = "Stratholme – Baron Rivendare" },
        },
        {
          name = { enUS = "Greenroot Mail" },
          rank = "ALT",
          slot = "CHEST",
          sourceText = { deDE = "Düsterbruch Ost – Pusillin", enUS = "Dire Maul East – Pusillin" },
        },
        {
          name = { enUS = "Gahz'rilla Scale Armor" },
          rank = "EASY",
          slot = "CHEST",
          sourceText = { deDE = "Zul'Farrak – Gahz'rilla", enUS = "Zul'Farrak – Gahz'rilla" },
        },
        {
          name = { enUS = "Loomguard Armbraces" },
          rank = "BIS",
          slot = "WRIST",
          sourceText = { deDE = "Scholomance – Kirtonos der Herold", enUS = "Scholomance – Kirtonos the Herald" },
        },
        {
          name = { enUS = "Bracers of Prosperity" },
          rank = "ALT",
          slot = "WRIST",
          sourceText = { deDE = "Düsterbruch Nord – König Gordok", enUS = "Dire Maul North – King Gordok" },
        },
        {
          name = { enUS = "Bleak Howler Armguards" },
          rank = "ALT",
          slot = "WRIST",
          sourceText = { deDE = "LBRS – Gizrul der Geifernde", enUS = "LBRS – Gizrul the Slavener" },
        },
        {
          name = { enUS = "Mender's Mail Bracers" },
          rank = "EASY",
          slot = "WRIST",
          sourceText = { deDE = "Lederverarbeitung", enUS = "Leatherworking" },
        },
        {
          name = { deDE = "Hände des erhabenen Herolds", enUS = "Hands of the Exalted Herald" },
          rank = "BIS",
          slot = "HANDS",
          sourceText = { deDE = "BRD – Prinzessin Moira Bronzebart", enUS = "BRD – Princess Moira Bronzebeard" },
        },
        {
          name = { enUS = "Harmonious Gauntlets" },
          rank = "ALT",
          slot = "HANDS",
          sourceText = { deDE = "Düsterbruch Nord – König Gordok", enUS = "Dire Maul North – King Gordok" },
        },
        {
          name = { deDE = "Handschuhe der Wiederherstellung", enUS = "Gloves of Restoration (verify English name)" },
          rank = "ALT",
          slot = "HANDS",
          sourceText = { deDE = "Düsterbruch Ost – Alzzin der Wildformer", enUS = "Dire Maul East – Alzzin the Wildshaper" },
        },
        {
          name = { enUS = "Mender's Mail Gauntlets" },
          rank = "EASY",
          slot = "HANDS",
          sourceText = {
            deDE = "Lederverarbeitung 250, BoP (Alternative: Green Dragonscale Gauntlets)",
            enUS = "Leatherworking 250, BoP (alternative: Green Dragonscale Gauntlets)",
          },
        },
        {
          name = { deDE = "Weisheit der Holzschlundfeste", enUS = "Wisdom of the Timbermaw" },
          rank = "BIS",
          slot = "WAIST",
          sourceText = {
            deDE = "Schneiderei 300, Rufrezept Holzschlundfeste",
            enUS = "Tailoring 300, Timbermaw Hold reputation recipe",
          },
        },
        {
          name = { deDE = "Augenstielkordel", enUS = "Eyestalk Cord (verify English name)" },
          rank = "ALT",
          slot = "WAIST",
          sourceText = { deDE = "Dire Maul West – Immol'thar", enUS = "Dire Maul West – Immol'thar" },
        },
        {
          name = { deDE = "Schärpe der Gnade", enUS = "Sash of Grace (verify English name)" },
          rank = "ALT",
          slot = "WAIST",
          sourceText = { deDE = "Weltdrop / Auktionshaus", enUS = "World drop / auction house" },
        },
        {
          name = { enUS = "Mender's Mail Belt" },
          rank = "EASY",
          slot = "WAIST",
          sourceText = {
            deDE = "Lederverarbeitung (Alternative: Elderwild Waistcord)",
            enUS = "Leatherworking (alternative: Elderwild Waistcord)",
          },
        },
        {
          name = { deDE = "Padres Hose", enUS = "Padre's Trousers" },
          rank = "BIS",
          slot = "LEGS",
          sourceText = { deDE = "Düsterbruch West – Illyanna Rabeneiche", enUS = "Dire Maul West – Illyanna Ravenoak" },
        },
        {
          name = { enUS = "Legplates of the Chromatic Defier" },
          rank = "ALT",
          slot = "LEGS",
          sourceText = {
            deDE = "Gleichnamige Quest, Westliche Pestländer (?)",
            enUS = "Quest of the same name, Western Plaguelands (?)",
          },
        },
        {
          name = { enUS = "Ironfeather Leggings" },
          rank = "EASY",
          slot = "LEGS",
          sourceText = {
            deDE = "Lederverarbeitung (Alternative: Elderwild Pants)",
            enUS = "Leatherworking (alternative: Elderwild Pants)",
          },
        },
        {
          name = { enUS = "Ogreseer Tower Boots" },
          rank = "BIS",
          slot = "FEET",
          sourceText = { deDE = "LBRS – Felsspitz-Lordmagus (Rare)", enUS = "LBRS – Spirestone Lord Magus (rare)" },
        },
        {
          name = { deDE = "Stiefel des Vollmonds", enUS = "Boots of the Full Moon" },
          rank = "ALT",
          slot = "FEET",
          sourceText = { deDE = "Düsterbruch Nord – Hauptmann Krombruch", enUS = "Dire Maul North – Captain Kromcrush" },
        },
        {
          name = { enUS = "Spiritcaller Greaves" },
          rank = "EASY",
          slot = "FEET",
          sourceText = {
            deDE = "Lederverarbeitung (Alternative: Mender's Mail Sabatons)",
            enUS = "Leatherworking (alternative: Mender's Mail Sabatons)",
          },
        },
        {
          name = { deDE = "Fordrings Siegel", enUS = "Fordring's Seal (verify English name)" },
          rank = "BIS",
          slot = "FINGER",
          sourceText = { deDE = "Quest „In Träumen“, Westliche Pestländer", enUS = "Quest 'In Dreams', Western Plaguelands" },
        },
        {
          name = { enUS = "Band of Mending" },
          rank = "BIS",
          slot = "FINGER",
          sourceText = { deDE = "Stratholme – Balnazzar (lebende Seite)", enUS = "Stratholme – Balnazzar (living side)" },
        },
        {
          name = { enUS = "Emerald Flame Ring" },
          rank = "ALT",
          slot = "FINGER",
          sourceText = { deDE = "Düsterbruch West – Prinz Tortheldrin", enUS = "Dire Maul West – Prince Tortheldrin" },
        },
        {
          name = { enUS = "Don Mauricio's Band of Domination" },
          rank = "ALT",
          slot = "FINGER",
          sourceText = { deDE = "Scholomance – Dunkelmeister Gandling", enUS = "Scholomance – Darkmaster Gandling" },
        },
        {
          name = { enUS = "Jereman's Bauble" },
          rank = "EASY",
          slot = "FINGER",
          sourceText = { deDE = "Quest „Return to Jereman“, Hyjal", enUS = "Quest 'Return to Jereman', Mount Hyjal" },
        },
        {
          name = { enUS = "Ring of Nature's Cycles" },
          rank = "EASY",
          slot = "FINGER",
          sourceText = { deDE = "Quest „Work Well Done“, Hyjal (?)", enUS = "Quest 'Work Well Done', Mount Hyjal (?)" },
        },
        {
          name = { deDE = "Zweiter Wind", enUS = "Second Wind" },
          rank = "BIS",
          slot = "TRINKET",
          sourceText = { deDE = "BRD – Golemlord Argelmach", enUS = "BRD – Golem Lord Argelmach" },
        },
        {
          name = { deDE = "Feld der Beschaulichkeit", enUS = "Field of Tranquility (verify English name)" },
          rank = "BIS",
          slot = "TRINKET",
          sourceText = { deDE = "Pix Xizzix – 125 Reals", enUS = "Pix Xizzix – 125 Reals" },
        },
        {
          name = { deDE = "Wissensschub", enUS = "Burst of Knowledge" },
          rank = "ALT",
          slot = "TRINKET",
          sourceText = { deDE = "BRD – Botschafter Flammenschlag", enUS = "BRD – Ambassador Flamelash" },
        },
        {
          name = { enUS = "Zarla's Snack Pouch" },
          rank = "ALT",
          slot = "TRINKET",
          sourceText = { deDE = "Alcaz-Gefängnis – Blazeroar", enUS = "Alcaz Prison – Blazeroar" },
        },
        {
          name = { enUS = "Gift of the Elven Magi" },
          rank = "BIS",
          slot = "MAIN_HAND",
          sourceText = { deDE = "Stratholme – Balnazzar (lebende Seite)", enUS = "Stratholme – Balnazzar (living side)" },
        },
        {
          name = { enUS = "Lorespinner" },
          rank = "ALT",
          slot = "MAIN_HAND",
          sourceText = {
            deDE = "Quest „Lethtendris’ Netz“, Düsterbruch Ost",
            enUS = "Quest 'Lethtendris's Web', Dire Maul East",
          },
        },
        {
          name = { enUS = "Penelope's Rose" },
          rank = "BIS",
          slot = "OFF_HAND",
          sourceText = { deDE = "Scholomance – Kirtonos-Quest", enUS = "Scholomance – Kirtonos quest" },
        },
        {
          name = { deDE = "Thaurissans königliches Szepter", enUS = "Thaurissan's Royal Scepter" },
          rank = "ALT",
          slot = "OFF_HAND",
          sourceText = { deDE = "BRD – Imperator Dagran Thaurissan", enUS = "BRD – Emperor Dagran Thaurissan" },
        },
      },
      slots = {
        HEAD = {
          {
            item = 252561,
            note = { deDE = "Hergestellt (Lederverarbeitung 300).", enUS = "Crafted (Leatherworking 300)." },
            rank = "BIS",
          },
          {
            item = 260212,
            note = {
              deDE = "Questbelohnung „Deadliest Catch“, Azshara.",
              enUS = "Quest reward 'Deadliest Catch', Azshara.",
            },
            rank = "EASY",
          },
        },
        RANGED = {
          {
            item = 272431,
            note = { deDE = "50 Reals bei Pix Xizzix – zuerst kaufen.", enUS = "50 Reals at Pix Xizzix – buy first." },
            rank = "BIS",
          },
        },
      },
    },
    RAID_P1 = {
      note = {
        deDE = "Wird recherchiert, sobald Raid-Beute bekannt ist.",
        enUS = "To be researched once raid loot tables are known.",
      },
      slots = {},
    },
  },
  role = "HEALER",
  route = {
    {
      key = "SPELL_RANKS",
      text = { deDE = "Letzte Zauberränge kaufen", enUS = "Buy the last spell ranks" },
      type = "TASK",
    },
    {
      key = "DUAL_SPEC",
      text = { deDE = "Dual-Spec zum Solo-Farmen einrichten", enUS = "Set up dual spec for solo farming" },
      type = "TASK",
    },
    {
      key = "LEGACY_TALENTS",
      text = {
        deDE = "Vermächtnistalente optimieren (Rufbonus prüfen; bisher genannte Grenze: 16 Punkte)",
        enUS = "Optimise Legacy talents (check reputation bonus; 16-point limit noted)",
      },
      type = "TASK",
    },
    {
      key = "FORDRING_SEAL",
      note = { deDE = "Fordrings Siegel (Ring).", enUS = "Fordring's Seal (ring)." },
      quest = "IN_DREAMS",
      type = "QUEST",
    },
    { key = "DALARAN", quest = "DALARAN_ACCESS", type = "QUEST" },
    {
      key = "HYJAL_INTRO",
      text = {
        deDE = "Hyjal-Questreihen und Tiefengrabhügel-Einführung abschließen",
        enUS = "Finish the Hyjal questlines and the Barrow Deeps introduction",
      },
      type = "TASK",
    },
    { key = "ONYXIA", route = "ONYXIA_ATTUNEMENT", type = "ROUTE" },
    { instance = "BLACKROCK_DEPTHS", key = "RUN_BRD", type = "INSTANCE" },
    {
      instance = "STRATHOLME",
      key = "RUN_STRAT",
      note = { deDE = "Argentumdämmerung parallel farmen.", enUS = "Farm Argent Dawn in parallel." },
      type = "INSTANCE",
    },
    {
      instance = "SCHOLOMANCE",
      key = "RUN_SCHOLO",
      note = { deDE = "Geißelsteine sammeln.", enUS = "Collect Scourgestones." },
      type = "INSTANCE",
    },
    {
      instance = "DIRE_MAUL",
      key = "RUN_DM",
      note = { deDE = "Zuerst West, dann Nord/Ost.", enUS = "West first, then North and East." },
      type = "INSTANCE",
    },
    { instance = "BLACKROCK_SPIRE", key = "RUN_BRS", type = "INSTANCE" },
    {
      amount = 175,
      currency = "REALS",
      key = "REALS_BIS",
      note = { deDE = "Totem der Gezeiten (50) + Schmuck (125).", enUS = "Tidal Totem (50) + trinket (125)." },
      type = "CURRENCY",
    },
    { faction = "ARGENT_DAWN", key = "AD_HONORED", standing = "HONORED", type = "REPUTATION" },
    { faction = "GUARDIANS_OF_HYJAL", key = "HYJAL_REVERED", standing = "REVERED", type = "REPUTATION" },
    { key = "LW_300", profession = "LEATHERWORKING", skill = 300, type = "PROFESSION" },
    {
      key = "CRAFT_BIS",
      text = {
        deDE = "Crafting-BiS herstellen und alle Slots mit Pre-Raid-Gear besetzen",
        enUS = "Craft BiS items and fill every slot with pre-raid gear",
      },
      type = "TASK",
    },
    { key = "T05", route = "TIER_05_QUESTLINE", type = "ROUTE" },
    {
      key = "ENCHANTS",
      text = {
        deDE = "Ausrüstung verzaubern und Raidvorrat anlegen",
        enUS = "Enchant gear and stock raid consumables",
      },
      type = "TASK",
    },
    {
      key = "FIRST_AID_300",
      optional = true,
      profession = "FIRST_AID",
      skill = 300,
      type = "PROFESSION",
    },
    {
      key = "COOKING_300",
      optional = true,
      profession = "COOKING",
      skill = 300,
      type = "PROFESSION",
    },
    {
      key = "FISHING_300",
      optional = true,
      profession = "FISHING",
      skill = 300,
      type = "PROFESSION",
    },
    {
      key = "EPIC_MOUNT",
      optional = true,
      text = { deDE = "Episches 100%-Reittier finanzieren", enUS = "Finance the epic 100% mount" },
      type = "TASK",
    },
  },
  side = "BOTH",
  statPriority = { "HEALING_POWER", "SPELL_CRIT", "INTELLECT", "MP5", "SPIRIT" },
  status = "DRAFT",
  summary = {
    deDE = "Startliste aus den persönlichen Planungsnotizen (docs/source/WoW_Forever_Resto_Endgame.md). Nur drei Gegenstände haben IDs; alles andere steht unter 'pending' bis zur Recherche.",
    enUS = "Seed list from the maintainer's personal planning notes (docs/source/WoW_Forever_Resto_Endgame.md). Only three items have verified IDs; everything else is in 'pending' until researched.",
  },
  talentTab = 3,
}
