-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/hunter/beast_mastery.json
-- Regenerate with: python tools/build_data.py
-- Data version: 76ec33564ae0
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["HUNTER_BEAST_MASTERY"] = {
  class = "HUNTER",
  key = "HUNTER_BEAST_MASTERY",
  meta = {
    authors = {},
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/hunter/beast-mastery/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/hunter/beast-mastery/horde/" },
      {
        accessed = "2026-12-09",
        name = "Jessirocks",
        url = "https://jessirocks.tv/guide/wow-forever-tierherrschaft-jaeger-bis/",
      },
      {
        accessed = "2026-12-09",
        name = "Mobalytics",
        url = "https://mobalytics.gg/wow-forever/bis-lists/beast-mastery-hunter",
      },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/beast-mastery-hunter-ranged-dps-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/hunter/beast-mastery" },
      {
        accessed = "2026-12-09",
        name = "WoW Forever Builds",
        url = "https://wowforeverbuilds.com/bis/beast-mastery-hunter",
      },
    },
    updated = "2026-12-09",
  },
  name = { deDE = "Tierherrschaft", enUS = "Beast Mastery" },
  phases = {
    PRERAID = {
      slots = {
        BACK = {
          {
            item = 13340,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272414,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18511,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        CHEST = {
          {
            item = 252483,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18530,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 16721,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226886,
            listedBy = { "foreverbis", "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        FEET = {
          {
            item = 226881,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13967,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 16711,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18506,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        FINGER = {
          {
            item = 19325,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18500,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272408,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13098,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 17713,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 260217,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        HANDS = {
          {
            item = 15063,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18349,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13963,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 21278,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
          {
            item = 226883,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        HEAD = {
          {
            item = 252605,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18421,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226887,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        LEGS = {
          {
            item = 15062,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18736,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12963,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 17754,
            listedBy = { "foreverbis", "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Maraudon.",
              enUS = "Repeatable dungeon drop in Maraudon with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
          {
            item = 226882,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        MAIN_HAND = {
          {
            item = 279910,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 250619,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18725,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        NECK = {
          {
            item = 15411,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22340,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18381,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        RANGED = {
          {
            item = 13023,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 19107,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12653,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 18742,
            listedBy = { "foreverbis", "icyveins" },
            rank = "BIS",
          },
          {
            item = 18686,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 16708,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        TRINKET = {
          {
            item = 13965,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22321,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 280065,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13213,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 280032,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 18537,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
        },
        WAIST = {
          {
            item = 22232,
            listedBy = { "foreverbis", "icyveins", "jessirocks" },
            rank = "BIS",
          },
          {
            item = 18393,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22207,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226888,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        WRIST = {
          {
            item = 226885,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18375,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18296,
            listedBy = { "foreverbis", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 19687,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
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
            item = 13340,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        CHEST = {
          {
            item = 252483,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        FEET = {
          { item = 273903, rank = "BIS" },
          {
            item = 13967,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        FINGER = {
          {
            item = 18500,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        HANDS = {
          { item = 279257, rank = "BIS" },
          { item = 273901, rank = "ALT" },
        },
        HEAD = {
          { item = 279253, rank = "BIS" },
          {
            item = 252605,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        LEGS = {
          { item = 273900, rank = "BIS" },
          {
            item = 15062,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        MAIN_HAND = {
          {
            item = 250619,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        NECK = {
          {
            item = 18404,
            note = {
              deDE = "Eine Belohnung pro Abgabe des Kopfs von Onyxia.",
              enUS = "One reward per Head of Onyxia quest turn-in.",
            },
            rank = "BIS",
          },
        },
        RANGED = {
          { item = 279273, rank = "BIS" },
        },
        SHOULDER = {
          { item = 273902, rank = "BIS" },
        },
        WAIST = {
          {
            item = 22232,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        WRIST = {
          {
            item = 19687,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
      },
    },
  },
  role = "DPS_RANGED",
  side = "BOTH",
  statPriority = { "HIT", "AGILITY", "CRIT", "RANGED_ATTACK_POWER" },
  status = "DRAFT",
  talentTab = 1,
}
