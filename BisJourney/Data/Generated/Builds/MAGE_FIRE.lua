-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/mage/fire.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["MAGE_FIRE"] = {
  class = "MAGE",
  key = "MAGE_FIRE",
  meta = {
    authors = {},
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/mage/fire/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/mage/fire/horde/" },
      { accessed = "2026-12-09", name = "Jessirocks", url = "https://jessirocks.tv/guide/wow-forever-feuer-magier-bis/" },
      { accessed = "2026-12-09", name = "Mobalytics", url = "https://mobalytics.gg/wow-forever/bis-lists/fire-mage" },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/fire-mage-ranged-dps-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/mage/fire" },
      { accessed = "2026-12-09", name = "WoW Forever Builds", url = "https://wowforeverbuilds.com/bis/fire-mage" },
      { accessed = "2026-12-10", name = "Swing Timer – Fire Mage Phase 1", url = "https://swingtimer.com/bis/fire-mage/" },
    },
    updated = "2026-12-10",
  },
  name = { deDE = "Feuer", enUS = "Fire" },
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
            item = 13007,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18510,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        CHEST = {
          {
            item = 280057,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 14152,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13314,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226932,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        FEET = {
          {
            item = 13369,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226931,
            listedBy = { "foreverbis", "icyveins", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 22231,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        FINGER = {
          {
            item = 22339,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272406,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13001,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22433,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12545,
            listedBy = { "foreverbis" },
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
            item = 226930,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18408,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14146,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 10019,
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
            item = 22267,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226935,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18727,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        LEGS = {
          {
            item = 226933,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13170,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14045,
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
        },
        MAIN_HAND = {
          {
            item = 944,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22383,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 287034,
            listedBy = { "foreverbis", "mobalytics" },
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
            item = 12103,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 275736,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        OFF_HAND = {
          {
            item = 18316,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 11904,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22253,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 19311,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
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
            item = 11748,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18761,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 19050,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18681,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 226936,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19059,
            listedBy = { "foreverbis" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        TRINKET = {
          {
            item = 13968,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272438,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 12930,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13213,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 20036,
            listedBy = { "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22268,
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
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 272393,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19090,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Bei einem Händler für Gold erhältlich. Nur Horde.",
              enUS = "Available from a vendor for gold. Horde only.",
            },
            rank = "EASY",
          },
          {
            item = 19094,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Bei einem Händler für Gold erhältlich. Nur Allianz.",
              enUS = "Available from a vendor for gold. Alliance only.",
            },
            rank = "EASY",
          },
        },
        WRIST = {
          {
            item = 18497,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226929,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 254123,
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
            item = 14152,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        FEET = {
          { item = 273907, rank = "BIS" },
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
          { item = 273905, rank = "BIS" },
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
          { item = 273904, rank = "BIS" },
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
          { item = 273906, rank = "BIS" },
          {
            item = 19050,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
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
