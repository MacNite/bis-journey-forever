-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/shaman/restoration.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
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
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-08", name = "Personal planning notes" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/shaman/restoration/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/shaman/restoration/horde/" },
      {
        accessed = "2026-12-09",
        name = "Jessirocks",
        url = "https://jessirocks.tv/guide/wow-forever-wiederherstellung-schamane-bis/",
      },
      {
        accessed = "2026-12-09",
        name = "Mobalytics",
        url = "https://mobalytics.gg/wow-forever/bis-lists/restoration-shaman",
      },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/restoration-shaman-healer-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/shaman/restoration" },
      { accessed = "2026-12-09", name = "WoW Forever Builds", url = "https://wowforeverbuilds.com/bis/restoration-shaman" },
      {
        accessed = "2026-12-10",
        name = "Swing Timer – Restoration Shaman Phase 1",
        url = "https://swingtimer.com/bis/restoration-shaman/",
      },
      {
        accessed = "2026-12-10",
        name = "Forever BiS – Restoration Shaman",
        url = "https://foreverbis.net/shaman/restoration/horde/",
      },
    },
    updated = "2026-12-10",
  },
  name = { deDE = "Wiederherstellung", enUS = "Restoration" },
  phases = {
    PRERAID = {
      slots = {
        BACK = {
          {
            item = 18510,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272413,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18743,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        CHEST = {
          {
            item = 13346,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 227016,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12462,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 227004,
            listedBy = { "foreverbis" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
          {
            item = 14138,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        FEET = {
          {
            item = 227015,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13282,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 274217,
            listedBy = { "icyveins", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 227007,
            listedBy = { "foreverbis" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
          {
            item = 227023,
            listedBy = { "foreverbis" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        FINGER = {
          {
            item = 22334,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 16058,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272407,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13178,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18395,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 275738,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        HANDS = {
          {
            item = 12554,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 227014,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18527,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 227006,
            listedBy = { "foreverbis" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
          {
            item = 18409,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        HEAD = {
          {
            item = 252561,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 260212,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 227013,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 10833,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Versunkener Tempel.",
              enUS = "Repeatable dungeon drop in Sunken Temple with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        LEGS = {
          {
            item = 18386,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 12945,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 227012,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        MAIN_HAND = {
          {
            item = 13360,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18491,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22315,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        NECK = {
          {
            item = 18723,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13141,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 22327,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        OFF_HAND = {
          {
            item = 15805,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 19312,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 11928,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        RANGED = {
          {
            item = 249398,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 23200,
            listedBy = { "foreverbis", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 23199,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 227011,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22234,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14139,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 227003,
            listedBy = { "foreverbis" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
          {
            item = 16669,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Schwarzfelsspitze.",
              enUS = "Repeatable dungeon drop in Blackrock Spire with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        TRINKET = {
          {
            item = 11819,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272439,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18371,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 1713,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 11832,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 11302,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
        },
        WAIST = {
          {
            item = 14553,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 227010,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18327,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19047,
            listedBy = { "foreverbis", "icyveins" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
          {
            item = 11783,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Blackrocktiefen.",
              enUS = "Repeatable dungeon drop in Blackrock Depths with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        WRIST = {
          {
            item = 13969,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 227009,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13208,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
      },
    },
    RAID_P1 = {
      note = {
        deDE = "Vorschau zum Start. Bossbeute aus den Tiefengrabhügeln und dem Gipfel des Hyjal muss noch bestätigt werden.",
        enUS = "Launch preview. Barrow Deeps and Hyjal Summit boss drops are pending confirmation.",
      },
      slots = {
        BACK = {
          {
            item = 18510,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
          {
            item = 17078,
            note = {
              deDE = "Onyxia-Beute aus dem Ausrüstungsvergleich für Phase 1 von Swing Timer.",
              enUS = "Onyxia drop listed in Swing Timer’s Phase 1 gear comparison.",
            },
            rank = "ALT",
          },
        },
        CHEST = {
          { item = 279266, rank = "BIS" },
          {
            item = 13346,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        FEET = {
          { item = 273939, rank = "BIS" },
        },
        FINGER = {
          {
            item = 18403,
            note = {
              deDE = "Eine Belohnung pro Abgabe des Kopfs von Onyxia.",
              enUS = "One reward per Head of Onyxia quest turn-in.",
            },
            rank = "BIS",
          },
          {
            item = 18395,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        HANDS = {
          { item = 279257, rank = "BIS" },
          { item = 273937, rank = "ALT" },
          {
            item = 18409,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        HEAD = {
          {
            item = 252561,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        LEGS = {
          { item = 279254, rank = "BIS" },
          { item = 273936, rank = "ALT" },
          {
            item = 18386,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        NECK = {
          {
            item = 18723,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        RANGED = {
          { item = 279249, rank = "BIS" },
        },
        SHOULDER = {
          { item = 279255, rank = "BIS" },
          { item = 273938, rank = "ALT" },
          {
            item = 14139,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        TRINKET = {
          {
            item = 249473,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
          {
            item = 17064,
            listedBy = { "foreverbis" },
            note = {
              deDE = "Onyxia-Beute aus dem Ausrüstungsvergleich für Phase 1 von Swing Timer.",
              enUS = "Onyxia drop listed in Swing Timer’s Phase 1 gear comparison.",
            },
            rank = "ALT",
          },
        },
        WAIST = {
          { item = 279252, rank = "BIS" },
        },
        WRIST = {
          { item = 279256, rank = "BIS" },
          {
            item = 13969,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
      },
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
  talentTab = 3,
}
