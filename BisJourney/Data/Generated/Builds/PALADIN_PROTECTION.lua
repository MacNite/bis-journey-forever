-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/paladin/protection.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["PALADIN_PROTECTION"] = {
  class = "PALADIN",
  key = "PALADIN_PROTECTION",
  meta = {
    authors = {},
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/paladin/protection/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/paladin/protection/horde/" },
      { accessed = "2026-12-09", name = "Jessirocks", url = "https://jessirocks.tv/guide/wow-forever-schutz-paladin-bis/" },
      {
        accessed = "2026-12-09",
        name = "Mobalytics",
        url = "https://mobalytics.gg/wow-forever/bis-lists/protection-paladin",
      },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/protection-paladin-tank-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/paladin/protection" },
      { accessed = "2026-12-09", name = "WoW Forever Builds", url = "https://wowforeverbuilds.com/bis/protection-paladin" },
      {
        accessed = "2026-12-10",
        name = "Swing Timer – Protection Paladin Phase 1",
        url = "https://swingtimer.com/bis/protection-paladin/",
      },
    },
    updated = "2026-12-10",
  },
  name = { deDE = "Schutz", enUS = "Protection" },
  phases = {
    PRERAID = {
      slots = {
        BACK = {
          {
            item = 18495,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272411,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18511,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        CHEST = {
          {
            item = 14624,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226992,
            listedBy = { "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12895,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        FEET = {
          {
            item = 14621,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226991,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13381,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
        },
        FINGER = {
          {
            item = 11669,
            listedBy = { "foreverbis", "icyveins", "jessirocks" },
            rank = "BIS",
          },
          {
            item = 272408,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272409,
            listedBy = { "icyveins", "jessirocks" },
            rank = "ALT",
          },
          {
            item = 22339,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22331,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 276396,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        HANDS = {
          {
            item = 226990,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 250553,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 14622,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18383,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Düsterbruch.",
              enUS = "Repeatable dungeon drop in Dire Maul with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        HEAD = {
          {
            item = 226989,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 276071,
            listedBy = { "foreverbis", "icyveins" },
            rank = "ALT",
          },
          {
            item = 250599,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22411,
            listedBy = { "jessirocks", "mobalytics" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Stratholme.",
              enUS = "Repeatable dungeon drop in Stratholme with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        LEGS = {
          {
            item = 14623,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226988,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22328,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13498,
            listedBy = { "jessirocks" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Schwarzfelsspitze.",
              enUS = "Repeatable dungeon drop in Blackrock Spire with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        MAIN_HAND = {
          {
            item = 22383,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22332,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 9639,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 12794,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        NECK = {
          {
            item = 275736,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13177,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 13091,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        OFF_HAND = {
          {
            item = 12602,
            listedBy = { "foreverbis", "icyveins", "jessirocks" },
            rank = "BIS",
          },
          {
            item = 18499,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 280063,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22336,
            listedBy = { "jessirocks", "mobalytics" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Schwarzfelsspitze.",
              enUS = "Repeatable dungeon drop in Blackrock Spire with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
          {
            item = 19321,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        RANGED = {
          {
            item = 23203,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272435,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 22400,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 14552,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226987,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 16733,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 16729,
            listedBy = { "jessirocks", "mobalytics" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Schwarzfelsspitze.",
              enUS = "Repeatable dungeon drop in Blackrock Spire with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        TRINKET = {
          {
            item = 13965,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272437,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 14557,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 276743,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 11810,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 13966,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 19120,
            listedBy = { "icyveins" },
            note = { deDE = "Feste Questbelohnung bei Abgabe.", enUS = "Guaranteed quest reward at turn-in." },
            rank = "EASY",
          },
        },
        WAIST = {
          {
            item = 14620,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 16723,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 16736,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 226971,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
            rank = "EASY",
          },
        },
        WRIST = {
          {
            item = 226985,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 250583,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13951,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 250590,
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
            item = 18511,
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
        FEET = {
          { item = 279263, rank = "BIS" },
          { item = 273919, rank = "ALT" },
          {
            item = 11787,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        FINGER = {
          {
            item = 13373,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "BIS",
          },
        },
        HANDS = {
          { item = 279264, rank = "BIS" },
          { item = 273917, rank = "ALT" },
        },
        LEGS = {
          { item = 279265, rank = "BIS" },
          { item = 273916, rank = "ALT" },
          {
            item = 250596,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        MAIN_HAND = {
          {
            item = 22383,
            note = {
              deDE = "Beste Wahl vor den Schlachtzügen, bis mehrere Quellen die Schlachtzugsoptionen bestätigen.",
              enUS = "Pre-raid best-in-slot carried forward until there is broader agreement on raid options.",
            },
            rank = "BIS",
          },
          {
            item = 17075,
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
            item = 18205,
            note = {
              deDE = "Onyxia-Beute aus dem Ausrüstungsvergleich für Phase 1 von Swing Timer.",
              enUS = "Onyxia drop listed in Swing Timer’s Phase 1 gear comparison.",
            },
            rank = "ALT",
          },
        },
        RANGED = {
          { item = 279247, rank = "BIS" },
        },
        SHOULDER = {
          { item = 273918, rank = "BIS" },
          {
            item = 16733,
            note = {
              deDE = "In der Phase-1-Vorschau empfohlene Ausrüstung aus der Zeit vor den Schlachtzügen.",
              enUS = "Pre-raid carryover recommended in the Phase 1 preview.",
            },
            rank = "ALT",
          },
        },
        WRIST = {
          {
            item = 13951,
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
  role = "TANK",
  side = "BOTH",
  statPriority = { "DEFENSE", "STAMINA", "ARMOR", "BLOCK_VALUE", "SPELL_POWER" },
  status = "DRAFT",
  talentTab = 2,
}
