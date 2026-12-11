-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/warlock/demonology.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["WARLOCK_DEMONOLOGY"] = {
  class = "WARLOCK",
  key = "WARLOCK_DEMONOLOGY",
  meta = {
    authors = {},
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/warlock/demonology/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/warlock/demonology/horde/" },
      {
        accessed = "2026-12-09",
        name = "Jessirocks",
        url = "https://jessirocks.tv/guide/wow-forever-daemonologie-hexenmeister-bis/",
      },
      {
        accessed = "2026-12-09",
        name = "Mobalytics",
        url = "https://mobalytics.gg/wow-forever/bis-lists/demonology-warlock",
      },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/demonology-warlock-ranged-dps-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/warlock/demonology" },
      { accessed = "2026-12-09", name = "WoW Forever Builds", url = "https://wowforeverbuilds.com/bis/demonology-warlock" },
      {
        accessed = "2026-12-10",
        name = "Swing Timer – Demonology Warlock Phase 1",
        url = "https://swingtimer.com/bis/demonology-warlock/",
      },
    },
    updated = "2026-12-10",
  },
  name = { deDE = "Dämonologie", enUS = "Demonology" },
  phases = {
    PRERAID = {
      slots = {
        BACK = {
          {
            item = 272411,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 11623,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18510,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 15421,
            listedBy = { "icyveins", "mobalytics" },
            note = { deDE = "Feste Questbelohnung bei Abgabe.", enUS = "Guaranteed quest reward at turn-in." },
            rank = "EASY",
          },
        },
        CHEST = {
          {
            item = 280057,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 14106,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14136,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
        },
        FEET = {
          {
            item = 11822,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18102,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22231,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 275606,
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
            item = 272406,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22339,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22433,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12545,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13001,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19325,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        HANDS = {
          {
            item = 226911,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 14146,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18407,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18408,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
          {
            item = 21318,
            listedBy = { "icyveins" },
            note = { deDE = "Feste Questbelohnung bei Abgabe.", enUS = "Guaranteed quest reward at turn-in." },
            rank = "EASY",
          },
        },
        HEAD = {
          {
            item = 22267,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18727,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226909,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14111,
            listedBy = { "icyveins", "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
          {
            item = 10504,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        LEGS = {
          {
            item = 13170,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22342,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226910,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14144,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
          {
            item = 14107,
            listedBy = { "icyveins" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        MAIN_HAND = {
          {
            item = 18534,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13937,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22383,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
        },
        NECK = {
          {
            item = 22403,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18691,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12103,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 274384,
            listedBy = { "icyveins" },
            note = { deDE = "Feste Questbelohnung bei Abgabe.", enUS = "Guaranteed quest reward at turn-in." },
            rank = "EASY",
          },
        },
        OFF_HAND = {
          {
            item = 13353,
            listedBy = { "foreverbis", "icyveins" },
            rank = "BIS",
          },
          {
            item = 11904,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
          {
            item = 22253,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
          {
            item = 18316,
            listedBy = { "icyveins", "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Düsterbruch.",
              enUS = "Repeatable dungeon drop in Dire Maul with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        RANGED = {
          {
            item = 13938,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13396,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22408,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 19050,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18681,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19059,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14112,
            listedBy = { "icyveins", "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        TRINKET = {
          {
            item = 272438,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13968,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 12930,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18467,
            listedBy = { "foreverbis", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 276744,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 249469,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
        },
        WAIST = {
          {
            item = 18405,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 11662,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 272393,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        WRIST = {
          {
            item = 18497,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 254123,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
          {
            item = 254067,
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
          { item = 279269, rank = "BIS" },
          {
            item = 18510,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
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
        FEET = {
          { item = 273943, rank = "BIS" },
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
            item = 22433,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        HANDS = {
          { item = 273941, rank = "BIS" },
          {
            item = 14146,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        HEAD = {
          {
            item = 18727,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        LEGS = {
          { item = 273940, rank = "BIS" },
        },
        NECK = {
          {
            item = 12103,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        OFF_HAND = {
          {
            item = 13353,
            note = {
              deDE = "Beste Wahl vor den Schlachtzügen, bis mehrere Quellen die Schlachtzugsoptionen bestätigen.",
              enUS = "Pre-raid best-in-slot carried forward until there is broader agreement on raid options.",
            },
            rank = "BIS",
          },
          {
            item = 17067,
            note = {
              deDE = "Onyxia-Beute aus dem Ausrüstungsvergleich für Phase 1 von Swing Timer.",
              enUS = "Onyxia drop listed in Swing Timer’s Phase 1 gear comparison.",
            },
            rank = "ALT",
          },
        },
        RANGED = {
          { item = 279246, rank = "BIS" },
          {
            item = 22408,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        SHOULDER = {
          { item = 273942, rank = "BIS" },
          {
            item = 19050,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        TRINKET = {
          {
            item = 249469,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        WAIST = {
          {
            item = 18405,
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
  role = "DPS_CASTER",
  side = "BOTH",
  statPriority = { "SPELL_HIT", "SPELL_POWER", "SPELL_CRIT", "INTELLECT" },
  status = "DRAFT",
  talentTab = 2,
}
