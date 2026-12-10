-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/warrior/fury.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["WARRIOR_FURY"] = {
  class = "WARRIOR",
  key = "WARRIOR_FURY",
  meta = {
    authors = {},
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/warrior/fury/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/warrior/fury/horde/" },
      { accessed = "2026-12-09", name = "Jessirocks", url = "https://jessirocks.tv/guide/wow-forever-furor-krieger-bis/" },
      { accessed = "2026-12-09", name = "Mobalytics", url = "https://mobalytics.gg/wow-forever/bis-lists/fury-warrior" },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/fury-warrior-melee-dps-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/warrior/fury" },
      { accessed = "2026-12-09", name = "WoW Forever Builds", url = "https://wowforeverbuilds.com/bis/fury-warrior" },
      {
        accessed = "2026-12-10",
        name = "Swing Timer – Fury Warrior Phase 1",
        url = "https://swingtimer.com/bis/fury-warrior/",
      },
    },
    updated = "2026-12-10",
  },
  name = { deDE = "Furor", enUS = "Fury" },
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
            listedBy = { "foreverbis", "icyveins" },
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
            item = 252484,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 11726,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 252483,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
          {
            item = 226862,
            listedBy = { "foreverbis", "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        FEET = {
          {
            item = 226857,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13967,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 287033,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
        },
        FINGER = {
          {
            item = 19325,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 17713,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13098,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 272408,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18500,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
          {
            item = 260219,
            listedBy = { "foreverbis", "jessirocks" },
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
            item = 18722,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19049,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226861,
            listedBy = { "icyveins", "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
          {
            item = 21278,
            listedBy = { "foreverbis" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        HEAD = {
          {
            item = 12640,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 20521,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13404,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
          {
            item = 226860,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        LEGS = {
          {
            item = 15062,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 12963,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 15065,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 237819,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
          {
            item = 226859,
            listedBy = { "icyveins" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        MAIN_HAND = {
          {
            item = 22384,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 11684,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12940,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19323,
            listedBy = { "foreverbis" },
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
            item = 19491,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
        },
        OFF_HAND = {
          {
            item = 15806,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 871,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12590,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22322,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Schwarzfelsspitze.",
              enUS = "Repeatable dungeon drop in Blackrock Spire with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        RANGED = {
          {
            item = 18323,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 19107,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12651,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 12927,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22241,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 275737,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 16729,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Schwarzfelsspitze.",
              enUS = "Repeatable dungeon drop in Blackrock Spire with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
          {
            item = 226858,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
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
            item = 19289,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 11815,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
          {
            item = 18537,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
          {
            item = 276337,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19120,
            listedBy = { "icyveins" },
            note = { deDE = "Feste Questbelohnung bei Abgabe.", enUS = "Guaranteed quest reward at turn-in." },
            rank = "EASY",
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
            item = 19044,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272403,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13959,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226864,
            listedBy = { "icyveins" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        WRIST = {
          {
            item = 12936,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 280061,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13400,
            listedBy = { "icyveins", "mobalytics" },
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
            item = 252484,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        FEET = {
          { item = 279263, rank = "BIS" },
          { item = 273947, rank = "ALT" },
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
            item = 18522,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        HANDS = {
          { item = 279264, rank = "BIS" },
          { item = 279257, rank = "ALT" },
          { item = 273945, rank = "ALT" },
        },
        HEAD = {
          { item = 279253, rank = "BIS" },
          {
            item = 12640,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        LEGS = {
          { item = 279265, rank = "BIS" },
          { item = 273944, rank = "ALT" },
        },
        MAIN_HAND = {
          { item = 279259, rank = "BIS" },
          { item = 279261, rank = "ALT" },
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
          { item = 279259, rank = "BIS" },
          { item = 279261, rank = "ALT" },
        },
        RANGED = {
          {
            item = 18323,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        SHOULDER = {
          { item = 273946, rank = "BIS" },
          {
            item = 14503,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        WAIST = {
          {
            item = 19044,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        WRIST = {
          { item = 279256, rank = "BIS" },
          {
            item = 13400,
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
  statPriority = { "HIT", "CRIT", "STRENGTH", "ATTACK_POWER", "AGILITY" },
  status = "DRAFT",
  talentTab = 2,
}
