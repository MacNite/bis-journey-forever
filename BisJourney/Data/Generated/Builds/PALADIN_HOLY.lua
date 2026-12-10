-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/paladin/holy.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["PALADIN_HOLY"] = {
  class = "PALADIN",
  key = "PALADIN_HOLY",
  meta = {
    authors = {},
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/paladin/holy/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/paladin/holy/horde/" },
      { accessed = "2026-12-09", name = "Jessirocks", url = "https://jessirocks.tv/guide/wow-forever-heilig-paladin-bis/" },
      { accessed = "2026-12-09", name = "Mobalytics", url = "https://mobalytics.gg/wow-forever/bis-lists/holy-paladin" },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/holy-paladin-healer-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/paladin/holy" },
      { accessed = "2026-12-09", name = "WoW Forever Builds", url = "https://wowforeverbuilds.com/bis/holy-paladin" },
      {
        accessed = "2026-12-10",
        name = "Swing Timer – Holy Paladin Phase 1",
        url = "https://swingtimer.com/bis/holy-paladin/",
      },
    },
    updated = "2026-12-10",
  },
  name = { deDE = "Heilig", enUS = "Holy" },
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
            item = 280027,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 250601,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226984,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        FEET = {
          {
            item = 226974,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13954,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226983,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 15802,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
          {
            item = 16725,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Stratholme.",
              enUS = "Repeatable dungeon drop in Stratholme with a comparatively high recorded drop rate.",
            },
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
            item = 272407,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 275738,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        HANDS = {
          {
            item = 226982,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 12554,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226975,
            listedBy = { "foreverbis", "jessirocks" },
            rank = "ALT",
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
            item = 226981,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12633,
            listedBy = { "jessirocks", "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
          {
            item = 22411,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Stratholme.",
              enUS = "Repeatable dungeon drop in Stratholme with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        LEGS = {
          {
            item = 250600,
            listedBy = { "foreverbis", "icyveins", "jessirocks" },
            rank = "BIS",
          },
          {
            item = 18386,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12945,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226980,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
          {
            item = 18380,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Düsterbruch.",
              enUS = "Repeatable dungeon drop in Dire Maul with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        MAIN_HAND = {
          {
            item = 18717,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22315,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 276404,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22333,
            listedBy = { "foreverbis", "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Scholomance.",
              enUS = "Repeatable dungeon drop in Scholomance with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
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
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22327,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22403,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Stratholme.",
              enUS = "Repeatable dungeon drop in Stratholme with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        OFF_HAND = {
          {
            item = 15805,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22319,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19312,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
        },
        RANGED = {
          {
            item = 272436,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 23203,
            listedBy = { "foreverbis", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 23201,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 226979,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22234,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 272855,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12625,
            listedBy = { "jessirocks", "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
          {
            item = 14139,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        TRINKET = {
          {
            item = 272439,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18371,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 11819,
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
          {
            item = 249473,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
        },
        WAIST = {
          {
            item = 18327,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226978,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14553,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19047,
            listedBy = { "foreverbis" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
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
            item = 226977,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18741,
            listedBy = { "foreverbis", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 12936,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Schwarzfelsspitze.",
              enUS = "Repeatable dungeon drop in Blackrock Spire with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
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
            item = 250601,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        FEET = {
          { item = 273915, rank = "BIS" },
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
          { item = 273913, rank = "ALT" },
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
          { item = 273912, rank = "ALT" },
          {
            item = 250600,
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
          { item = 279248, rank = "BIS" },
        },
        SHOULDER = {
          { item = 279255, rank = "BIS" },
          { item = 273914, rank = "ALT" },
          {
            item = 12625,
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
  side = "BOTH",
  statPriority = { "HEALING_POWER", "SPELL_CRIT", "INTELLECT", "MP5" },
  status = "DRAFT",
  talentTab = 1,
}
