-- GENERATED FILE – DO NOT EDIT.
-- Source: data/builds/druid/feral_bear.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Builds = D.Builds or {}
D.Builds["DRUID_FERAL_BEAR"] = {
  class = "DRUID",
  key = "DRUID_FERAL_BEAR",
  meta = {
    authors = {},
    notes = "Ranked by distinct guide coverage, with source update date resolving ties. Stat priorities are qualitative. Phase 1 is a launch preview.",
    sources = {
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/druid/feral-bear/alliance/" },
      { accessed = "2026-12-09", name = "Forever BiS", url = "https://foreverbis.net/druid/feral-bear/horde/" },
      {
        accessed = "2026-12-09",
        name = "Jessirocks",
        url = "https://jessirocks.tv/guide/wow-forever-wilder-kampf-druide-bis/",
      },
      {
        accessed = "2026-12-09",
        name = "Mobalytics",
        url = "https://mobalytics.gg/wow-forever/bis-lists/feral-druid-tank",
      },
      {
        accessed = "2026-12-09",
        name = "Icy Veins",
        url = "https://www.icy-veins.com/wow-forever/feral-druid-melee-dps-and-tank-pve-gear-best-in-slot",
      },
      { accessed = "2026-12-09", name = "LootGuard", url = "https://www.lootguard.de/forever/bis/druid/feral-tank" },
      { accessed = "2026-12-09", name = "WoW Forever Builds", url = "https://wowforeverbuilds.com/bis/feral-combat-druid" },
      {
        accessed = "2026-12-10",
        name = "Swing Timer – Feral Tank Druid Phase 1",
        url = "https://swingtimer.com/bis/feral-tank-druid/",
      },
    },
    updated = "2026-12-10",
  },
  name = { deDE = "Wilder Kampf (Bär)", enUS = "Feral (Bear)" },
  phases = {
    PRERAID = {
      slots = {
        BACK = {
          {
            item = 272415,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13397,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18413,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        CHEST = {
          {
            item = 226804,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 13378,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 15064,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
        },
        FEET = {
          {
            item = 226803,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 14641,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18716,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19052,
            listedBy = { "foreverbis" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        FINGER = {
          {
            item = 260216,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 15855,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 11669,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13373,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12544,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18315,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        HANDS = {
          {
            item = 226802,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 18377,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 252549,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
        },
        HEAD = {
          {
            item = 226801,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 14539,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 252485,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13404,
            listedBy = { "icyveins", "mobalytics" },
            note = {
              deDE = "Wiederholbarer Dungeon-Fund mit vergleichsweise hoher Beuterate in Stratholme.",
              enUS = "Repeatable dungeon drop in Stratholme with a comparatively high recorded drop rate.",
            },
            rank = "EASY",
          },
        },
        LEGS = {
          {
            item = 11821,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226799,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 270115,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 15065,
            listedBy = { "jessirocks", "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        MAIN_HAND = {
          {
            item = 18531,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 280059,
            listedBy = { "foreverbis", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 274432,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 19323,
            listedBy = { "mobalytics" },
            note = { deDE = "Bei einem Händler für Gold erhältlich.", enUS = "Available from a vendor for gold." },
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
            item = 11755,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        RANGED = {
          {
            item = 23198,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 22397,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
          {
            item = 22398,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        SHOULDER = {
          {
            item = 226798,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 19058,
            listedBy = { "foreverbis", "icyveins", "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13358,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        TRINKET = {
          {
            item = 14557,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 272437,
            listedBy = { "icyveins", "jessirocks", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 10418,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13966,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 13965,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 277559,
            listedBy = { "foreverbis" },
            rank = "ALT",
          },
        },
        WAIST = {
          {
            item = 287040,
            listedBy = { "foreverbis", "icyveins", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226797,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 272396,
            listedBy = { "jessirocks", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 19044,
            listedBy = { "mobalytics" },
            note = {
              deDE = "Handelbares Handwerksstück. Über Handwerker oder Auktionshaus erhältlich.",
              enUS = "Tradeable craft. A crafter or the auction house can supply it.",
            },
            rank = "EASY",
          },
        },
        WRIST = {
          {
            item = 18726,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "BIS",
          },
          {
            item = 226796,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 18700,
            listedBy = { "foreverbis", "mobalytics" },
            rank = "ALT",
          },
          {
            item = 12966,
            listedBy = { "icyveins", "jessirocks" },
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
      },
    },
  },
  role = "TANK",
  side = "BOTH",
  statPriority = { "ARMOR", "STAMINA", "AGILITY", "DEFENSE", "HIT" },
  status = "DRAFT",
  talentTab = 2,
}
