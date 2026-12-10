-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/rogue/subtlety.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["ROGUE_SUBTLETY"] = {
  class = "ROGUE",
  key = "ROGUE_SUBTLETY",
  meta = {
    authors = {},
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/rogue/subtlety/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/rogue/subtlety/horde/" },
      {
        accessed = "2026-12-09",
        name = "Jessirocks",
        url = "https://jessirocks.tv/guide/wow-forever-taeuschung-schurke-bis/",
      },
      { accessed = "2026-12-09", name = "Mobalytics", url = "https://mobalytics.gg/wow-forever/bis-lists/subtlety-rogue" },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/subtlety-rogue-melee-dps-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/rogue/subtlety" },
      { accessed = "2026-12-09", name = "WoW Forever Builds", url = "https://wowforeverbuilds.com/bis/subtlety-rogue" },
      {
        accessed = "2026-12-10",
        name = "Swing Timer – Subtlety Rogue Phase 1",
        url = "https://swingtimer.com/bis/subtlety-rogue/",
      },
    },
    updated = "2026-12-10",
  },
  name = { deDE = "Täuschung", enUS = "Subtlety" },
  phases = {
    PRERAID = {
      slots = {
        BACK = {
          {
            item = 272414,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13340,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 11626,
            listedBy = { "icyveins", "mobalytics" },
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
            item = 226825,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 16721,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
        },
        FEET = {
          {
            item = 226831,
            listedBy = { "foreverbis", "icyveins", "jessirocks" },
            rank = "BIS",
          },
          {
            item = 16711,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12553,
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
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272408,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 17713,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13098,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18701,
            listedBy = { "foreverbis" },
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
            item = 260211,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14640,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19049,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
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
        },
        HEAD = {
          {
            item = 226829,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 12587,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19984,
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
            item = 276746,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 15065,
            listedBy = { "foreverbis" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
          {
            item = 226827,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        MAIN_HAND = {
          {
            item = 12590,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 12783,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22384,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 19324,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
          {
            item = 17705,
            listedBy = { "icyveins" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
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
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22150,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
        },
        OFF_HAND = {
          {
            item = 18392,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13368,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12590,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 212587,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        RANGED = {
          {
            item = 18323,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 19107,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18680,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 226826,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 16708,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12927,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        TRINKET = {
          {
            item = 22321,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13965,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 11815,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19289,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 280065,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18537,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
          {
            item = 270275,
            listedBy = { "icyveins" },
            note = {
              deDE = "Feste Questbelohnung bei Abgabe. Nur Allianz.",
              enUS = "Guaranteed quest reward at turn-in. Alliance only.",
            },
            rank = "EASY",
          },
        },
        WAIST = {
          {
            item = 272395,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 16713,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226832,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19044,
            listedBy = { "foreverbis", "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        WRIST = {
          {
            item = 226830,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18375,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13120,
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
          { item = 273931, rank = "BIS" },
          {
            item = 16711,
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
          {
            item = 22255,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        HANDS = {
          { item = 273929, rank = "BIS" },
        },
        HEAD = {
          { item = 279253, rank = "BIS" },
        },
        LEGS = {
          { item = 273928, rank = "BIS" },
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
          { item = 279261, rank = "BIS" },
          { item = 279259, rank = "ALT" },
          {
            item = 17068,
            note = {
              deDE = "Onyxia-Beute aus dem Ausrüstungsvergleich für Phase 1 von Swing Timer.",
              enUS = "Onyxia drop listed in Swing Timer’s Phase 1 gear comparison.",
            },
            rank = "ALT",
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
          {
            item = 11933,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        OFF_HAND = {
          { item = 279261, rank = "BIS" },
          { item = 279259, rank = "ALT" },
        },
        SHOULDER = {
          { item = 273930, rank = "BIS" },
          {
            item = 16708,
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
  role = "DPS_MELEE",
  side = "BOTH",
  statPriority = { "HIT", "AGILITY", "CRIT", "ATTACK_POWER" },
  status = "DRAFT",
  talentTab = 3,
}
