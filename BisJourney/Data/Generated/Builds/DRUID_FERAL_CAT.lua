-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/druid/feral_cat.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["DRUID_FERAL_CAT"] = {
  class = "DRUID",
  key = "DRUID_FERAL_CAT",
  meta = {
    authors = {},
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/druid/feral-cat/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/druid/feral-cat/horde/" },
      {
        accessed = "2026-12-09",
        name = "Jessirocks",
        url = "https://jessirocks.tv/guide/wow-forever-wilder-kampf-druide-bis/",
      },
      { accessed = "2026-12-09", name = "Mobalytics", url = "https://mobalytics.gg/wow-forever/bis-lists/feral-druid-dps" },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/feral-druid-melee-dps-and-tank-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/druid/feral-dps" },
      { accessed = "2026-12-09", name = "WoW Forever Builds", url = "https://wowforeverbuilds.com/bis/feral-combat-druid" },
    },
    updated = "2026-12-09",
  },
  name = { deDE = "Wilder Kampf (Katze)", enUS = "Feral (Cat)" },
  phases = {
    PRERAID = {
      slots = {
        BACK = {
          {
            item = 13340,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272414,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 11626,
            listedBy = { "foreverbis", "mobalytics" },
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
            item = 226795,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 252483,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 15064,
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
            item = 12553,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226794,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 226803,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 16711,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Scholomance.",
              enUS = "Repeatable dungeon drop in Scholomance with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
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
            item = 22255,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272408,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 284282,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 260219,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 13098,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 17713,
            listedBy = { "icyveins" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Maraudon.",
              enUS = "Repeatable dungeon drop in Maraudon with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        HANDS = {
          {
            item = 19049,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 16712,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226793,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
        },
        HEAD = {
          {
            item = 12587,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226792,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 284086,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226801,
            listedBy = { "foreverbis" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        LEGS = {
          {
            item = 15065,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 8300,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18736,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 15062,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        MAIN_HAND = {
          {
            item = 19323,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18420,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 280018,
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
            item = 13089,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19491,
            listedBy = { "icyveins", "jessirocks" },
            rank = "ALT",
          },
        },
        RANGED = {
          {
            item = 220606,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272427,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22397,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 226790,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22241,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12927,
            listedBy = { "icyveins", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 226798,
            listedBy = { "foreverbis" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
          {
            item = 19058,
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
            item = 13965,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 280065,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18537,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 272437,
            listedBy = { "icyveins", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 280032,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 11815,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19120,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        WAIST = {
          {
            item = 19044,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272396,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13252,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226789,
            listedBy = { "foreverbis", "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        WRIST = {
          {
            item = 270124,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 12966,
            listedBy = { "icyveins", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 226788,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 226796,
            listedBy = { "foreverbis" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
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
            item = 18511,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        CHEST = {
          {
            item = 15064,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        FEET = {
          { item = 273899, rank = "BIS" },
          { item = 273891, rank = "ALT" },
        },
        FINGER = {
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
          { item = 273897, rank = "BIS" },
          { item = 273889, rank = "ALT" },
        },
        HEAD = {
          { item = 279253, rank = "BIS" },
          {
            item = 252485,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        LEGS = {
          { item = 273896, rank = "BIS" },
          { item = 273888, rank = "ALT" },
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
          { item = 279251, rank = "BIS" },
        },
        SHOULDER = {
          { item = 273898, rank = "BIS" },
          { item = 273890, rank = "ALT" },
          {
            item = 19058,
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
  statPriority = { "HIT", "AGILITY", "STRENGTH", "CRIT", "ATTACK_POWER" },
  status = "DRAFT",
  talentTab = 2,
}
