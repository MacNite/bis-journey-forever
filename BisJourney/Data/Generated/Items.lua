-- GENERATED FILE – DO NOT EDIT.
-- Source: data/items/*.json
-- Regenerate with: python tools/build_data.py
-- Data version: b9b53d32c644
local _, ns = ...
ns.Data = ns.Data or {}
local D = ns.Data

D.Items = {
  [252561] = {
    equipLoc = "INVTYPE_HEAD",
    name = { deDE = "Lebendige Krone", enUS = "Living Crown" },
    refs = { "https://foreverdb.net/de/item/252561-living-crown", "https://www.wowhead.com/forever/de/item=252561" },
    requiredLevel = 56,
    sources = {
      {
        note = {
          deDE = "Bisherige Angaben (unbestätigt): 20 Unverwüstliches Leder, 20 Lebendige Essenz, 20 Essenz des Wassers, 10 Pristine Scale, 4 Geschmeidiger unverwüstlicher Balg, 10 Runenfaden, 20 Fel Leather.",
          enUS = "Planning notes (unverified): 20 Rugged Leather, 20 Living Essence, 20 Essence of Water, 10 Pristine Scale, 4 Cured Rugged Hide, 10 Rune Thread, 20 Fel Leather.",
        },
        profession = "LEATHERWORKING",
        recipe = {
          name = { deDE = "Muster: Lebendige Krone", enUS = "Pattern: Living Crown" },
          sources = {
            {
              instance = "DIRE_MAUL",
              note = {
                deDE = "Warpwood-Treants (Trash) – Flügel prüfen.",
                enUS = "Warpwood Treants (trash) – wing to verify.",
              },
              type = "drop",
            },
          },
        },
        skill = 300,
        type = "craft",
      },
    },
    verified = false,
  },
  [260212] = {
    equipLoc = "INVTYPE_HEAD",
    name = { deDE = "Böser Hut", enUS = "Bad Hat" },
    refs = { "https://foreverdb.net/de/item/260212-bad-hat", "https://www.wowhead.com/forever/de/item=260212" },
    sources = {
      { quest = "DEADLIEST_CATCH", type = "quest" },
    },
    verified = false,
  },
  [272431] = {
    classes = { "SHAMAN" },
    equipLoc = "INVTYPE_RELIC",
    name = { deDE = "Totem der Gezeiten", enUS = "Tidal Totem" },
    refs = { "https://foreverdb.net/de/item/272431-tidal-totem", "https://www.wowhead.com/forever/de/item=272431" },
    sources = {
      {
        cost = {
          { amount = 50, currency = "REALS" },
        },
        npc = "PIX_XIZZIX",
        type = "vendor",
      },
    },
    verified = false,
  },
}
