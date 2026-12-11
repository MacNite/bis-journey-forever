-- GENERATED FILE – DO NOT EDIT.
-- Source: data/meta/*.json
-- Regenerate with: python tools/build_data.py
-- Data version: b40c7d30dc6e
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.version = "b40c7d30dc6e"
D.Classes = {
  DRUID = {
    armor = "LEATHER",
    builds = { "DRUID_BALANCE", "DRUID_FERAL_CAT", "DRUID_FERAL_BEAR", "DRUID_RESTORATION" },
    classId = 11,
    key = "DRUID",
    name = { deDE = "Druide", enUS = "Druid" },
  },
  HUNTER = {
    armor = "MAIL",
    builds = { "HUNTER_BEAST_MASTERY", "HUNTER_MARKSMANSHIP", "HUNTER_SURVIVAL" },
    classId = 3,
    key = "HUNTER",
    name = { deDE = "Jäger", enUS = "Hunter" },
  },
  MAGE = {
    armor = "CLOTH",
    builds = { "MAGE_ARCANE", "MAGE_FIRE", "MAGE_FROST" },
    classId = 8,
    key = "MAGE",
    name = { deDE = "Magier", enUS = "Mage" },
  },
  PALADIN = {
    armor = "PLATE",
    builds = { "PALADIN_HOLY", "PALADIN_PROTECTION", "PALADIN_RETRIBUTION" },
    classId = 2,
    key = "PALADIN",
    name = { deDE = "Paladin", enUS = "Paladin" },
  },
  PRIEST = {
    armor = "CLOTH",
    builds = { "PRIEST_DISCIPLINE", "PRIEST_HOLY", "PRIEST_SHADOW" },
    classId = 5,
    key = "PRIEST",
    name = { deDE = "Priester", enUS = "Priest" },
  },
  ROGUE = {
    armor = "LEATHER",
    builds = { "ROGUE_ASSASSINATION", "ROGUE_COMBAT", "ROGUE_SUBTLETY" },
    classId = 4,
    key = "ROGUE",
    name = { deDE = "Schurke", enUS = "Rogue" },
  },
  SHAMAN = {
    armor = "MAIL",
    builds = { "SHAMAN_ELEMENTAL", "SHAMAN_ENHANCEMENT", "SHAMAN_RESTORATION" },
    classId = 7,
    key = "SHAMAN",
    name = { deDE = "Schamane", enUS = "Shaman" },
  },
  WARLOCK = {
    armor = "CLOTH",
    builds = { "WARLOCK_AFFLICTION", "WARLOCK_DEMONOLOGY", "WARLOCK_DESTRUCTION" },
    classId = 9,
    key = "WARLOCK",
    name = { deDE = "Hexenmeister", enUS = "Warlock" },
  },
  WARRIOR = {
    armor = "PLATE",
    builds = { "WARRIOR_ARMS", "WARRIOR_FURY", "WARRIOR_PROTECTION" },
    classId = 1,
    key = "WARRIOR",
    name = { deDE = "Krieger", enUS = "Warrior" },
  },
}
D.ClassOrder = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
D.Phases = {
  PRERAID = {
    available = true,
    description = {
      deDE = "Dungeons, Quests, Handwerk, Ruf und Händlergegenstände vor dem Raiden.",
      enUS = "Dungeons, quests, crafting, reputation and vendor items available before raiding.",
    },
    instances = { "BLACKROCK_DEPTHS", "STRATHOLME", "SCHOLOMANCE", "DIRE_MAUL", "BLACKROCK_SPIRE", "SUNKEN_TEMPLE", "ZULFARRAK", "MARAUDON", "ALCAZ_PRISON", "KROLDOK_STRONGHOLD", "BLACKMAW_HOLD", "SHAPERS_TERRACE" },
    key = "PRERAID",
    name = { deDE = "Pre-Raid (Stufe 60)", enUS = "Pre-Raid (Level 60)" },
    order = 10,
  },
  RAID_P1 = {
    available = true,
    description = {
      deDE = "Erste Raidstufe (laut Community-Quellen seit 09.12.2026 – prüfen): Tiefengrabhügel (10), Gipfel des Hyjal (20), Onyxias Hort (40).",
      enUS = "First raid tier (opened 2026-12-09 according to community sources – verify): Barrow Deeps (10), Hyjal Summit (20), Onyxia's Lair (40).",
    },
    instances = { "BARROW_DEEPS", "HYJAL_SUMMIT", "ONYXIAS_LAIR" },
    key = "RAID_P1",
    name = { deDE = "Raidphase 1", enUS = "Raid Phase 1" },
    order = 20,
  },
}
D.PhaseOrder = { "PRERAID", "RAID_P1" }
