#!/usr/bin/env python3
"""Extract the installed Forever addon snapshots with Lua 5.1 and record source locations."""
from __future__ import annotations

import argparse
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data/inbox/extracted"

# Tokenize Lua strings and comments before locating table constructors. Lua itself
# evaluates every expression and table field, including computed keys and references.
TOKEN = re.compile(
    r"--\[(?P<comment>=*)\[.*?\](?P=comment)\]|--[^\n]*"
    r"|\[(?P<long>=*)\[.*?\](?P=long)\]"
    r"""|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'"""
    r"|[A-Za-z_][A-Za-z_0-9]*|\S",
    re.S,
)


def tokens(source):
    return [match for match in TOKEN.finditer(source) if not match[0].startswith("--")]


def constructor(source, index):
    stream = tokens(source)
    for position, token in enumerate(stream):
        if token.start() != index:
            continue
        if token[0] != "{":
            break
        depth = 1
        for following in stream[position + 1:]:
            depth += (following[0] == "{") - (following[0] == "}")
            if depth == 0:
                return following.end()
        break
    raise ValueError(f"No complete Lua constructor at offset {index}")


def select_table(source, declaration, keep_prefix=False):
    match = next(
        (token for token in tokens(source)
         if token[0] == "{" and source[source.rfind("\n", 0, token.start()) + 1:token.start()].strip() == declaration),
        None,
    )
    if match is None:
        raise ValueError(f"Missing Lua table {declaration}")
    start = match.start()
    prefix = source[:source.rfind(declaration, 0, start)] if keep_prefix else "\n" * source.count("\n", 0, start)
    return prefix + "return " + source[start:constructor(source, start)]


def instrument(source):
    parts = []
    end = 0
    line = 1
    for token in tokens(source):
        if token[0] not in ("{", "}"):
            continue
        gap = source[end:token.start()]
        line += gap.count("\n")
        parts.extend((gap, f"__mark({line},{{" if token[0] == "{" else "})"))
        end = token.end()
    return "".join(parts) + source[end:]


LUA = r'''
local mark = {}
local path
local function sortedKeys(t)
    local keys = {}
    for key in pairs(t) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    return keys
end
local function quote(s)
    return '"' .. s:gsub('[%z\1-\31\\"]', function(c)
        if c == '\\' or c == '"' then return '\\' .. c end
        return string.format('\\u%04x', string.byte(c))
    end) .. '"'
end
local function dump(t)
    if type(t) == "string" then return quote(t) end
    if type(t) ~= "table" then return tostring(t) end
    local fields = {}
    if mark[t] then fields[1] = '"@":' .. quote(mark[t]) end
    for _, key in ipairs(sortedKeys(t)) do
        if type(t[key]) ~= "function" then
            fields[#fields + 1] = quote(tostring(key)) .. ":" .. dump(t[key])
        end
    end
    return "{" .. table.concat(fields, ",") .. "}"
end
local locale, localeRefs = {}, {}
local localeWriter = setmetatable({}, {
    __index = locale,
    __newindex = function(_, key, value)
        locale[key] = value
        localeRefs[key] = path .. ":" .. debug.getinfo(2, "l").currentline
    end,
})
local labels = setmetatable({}, {__index = function(_, k) return k end})
local atlasData = {}
for _, name in ipairs({"AddDifficulty", "AddContentType", "AddItemTableType", "AddExtraItemTableType"}) do
    atlasData[name] = function(_, key) return key end
end
local atlas = {
    Locales = labels, GetLocales = function() return localeWriter end,
    CLASSIC_VERSION_NUM = 1, BC_VERSION_NUM = 2, WRATH_VERSION_NUM = 3,
    ItemDB = {Add = function() return atlasData end},
    ReturnForGameVersion = function(first) return first end,
    GameVersion_GE = function(_, v, yes, no) if 1 >= v then return yes end return no end,
    GameVersion_LT = function(_, v, yes, no) if 1 < v then if yes == nil then return true end return yes end return no end,
    GameVersion_EQ = function(_, v) return 1 == v end,
    Data = {ContentPhase = {GetActivePhase = function() return 6 end},
            Droprate = {AddData = function(_, rates) atlasData.rates = rates end}},
}
local ns = {Constants = {}, L = labels}
local env = {
    __mark = function(line, value) mark[value] = path .. ":" .. line; return value end,
    pairs = pairs, ipairs = ipairs, tonumber = tonumber, tostring = tostring, type = type,
    string = string, table = table, math = math, assert = assert, unpack = unpack,
    C_Map = {GetAreaInfo = function(id) return "AREA:" .. id end},
    UnitFactionGroup = function() return "Alliance" end,
    FACTION_ALLIANCE = "Alliance", FACTION_HORDE = "Horde",
    ATLASLOOT_IT_AMOUNT1 = "amount",
    ATLASLOOT_IT_ALLIANCE = "alliance", ATLASLOOT_IT_HORDE = "horde",
    AtlasLoot = atlas, ForeverDungeonJournal_NS = ns, L = labels, ICONS = labels,
}
env._G = env
env.getfenv = function() return env end
local result = {}
for i = 1, #arg, 3 do
    path = arg[i]
    local chunk = assert(loadfile(arg[i+1]))
    local value = setfenv(chunk, env)("Extract", ns)
    if arg[i+2] ~= "-" then result[arg[i+2]] = value end
end
result.atlas = atlasData
result.atlasGerman = locale
result.atlasGermanRefs = localeRefs
result.namespace = ns
io.write(dump(result))
'''


def evaluate(base, parts):
    """Run only named data chunks in an environment without file, network or process APIs."""
    from tempfile import TemporaryDirectory

    with TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        helper = tmp / "load.lua"
        helper.write_text(LUA, encoding="utf-8")
        args = ["lua5.1", str(helper)]
        for index, (relative, transform, output) in enumerate(parts):
            original = base / relative
            source = original.read_text(encoding="utf-8-sig")
            chunk = tmp / f"part{index}.lua"
            chunk.write_text(instrument(transform(source)), encoding="utf-8")
            args.extend((str(original.resolve().relative_to(base.parent.parent.resolve())), str(chunk), output))
        run = subprocess.run(args, capture_output=True, text=True, timeout=60, check=False)
        if run.returncode:
            raise RuntimeError(run.stderr.strip())
        return json.loads(run.stdout)


def serial(records):
    """Iterate numeric Lua keys in ascending order, retaining tables with sparse indexes."""
    return [records[k] for k in sorted((k for k in records if k.isdecimal()), key=int)]


def identity(source):
    return source


def atlas_data(source):
    # The TOC-loaded data file ends with a separate animation implementation.
    return source.split("local activeIcons = {}", 1)[0]


def capture(declaration):
    return lambda source: select_table(source, declaration)


def extract_raw(source):
    def addon(prefix, leaf):
        directories = sorted(source.glob(prefix + "*/" + leaf))
        if len(directories) != 1:
            raise ValueError(f"Expected one {leaf} directory, found {directories}")
        return directories[0]

    atlas = addon("AtlasLoot-Classic-Forever", "AtlasLootClassic_DungeonsAndRaids")
    journal = addon("DungeonJournal", "ForeverDungeonJournal")
    master = addon("DungeonMaster", "DungeonMaster")

    atlas_rows = evaluate(atlas, [
            ("data.lua", atlas_data, "-"),
            ("droprate.lua", identity, "-"),
            ("Locales/constants.de.lua", identity, "-"),
            ("../AtlasLootClassic/Data/Token.lua", capture("TOKEN_DATA.CLASSIC ="), "tokenData"),
        ])
    # The Forever raid table explicitly annotates token rows with a trailing
    # "(token)" comment. Candidate IDs still come from evaluated Lua tables.
    raw_path = atlas / "data.lua"
    source_text = raw_path.read_text(encoding="utf-8-sig")
    source_path = raw_path.relative_to(source)
    atlas_rows["tokenRefs"] = [
        f"{source_path}:{source_text.count(chr(10), 0, token.start()) + 1}"
        for token in TOKEN.finditer(source_text)
        if token[0].startswith("--") and token[0].rstrip().endswith("(token)")
    ]
    return {
        "atlas": atlas_rows,
        "journal": evaluate(journal, [
            ("Data/Dungeons.lua", identity, "-"),
            ("Data/SharedLoot.lua", lambda s: select_table(s, "local SHARED =", keep_prefix=True), "shared"),
            ("Data/RunLogEncounters.lua", identity, "-"),
            ("Data/RunLogWings.lua", identity, "-"),
            ("Core/Journal.lua", capture("FDJ.DUNGEON_MAPS ="), "floors"),
            ("Core/Journal.lua", capture("FDJ.INSTANCE_ID_TO_DUNGEON ="), "maps"),
            ("Localization/Content_deDE.lua", identity, "-"),
            ("Localization/Content_NewDungeons.lua", capture("DATA.deDE ="), "deExtra"),
        ]),
        "master": evaluate(master, [
            ("Data.lua", identity, "-"),
            ("Curated.lua", identity, "-"),
            ("TrashData.lua", identity, "-"),
            ("Dungeons.lua", capture("local SECRET ="), "summons"),
        ]),
    }


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")


# The identity aliases below join names of matching source rows. Area IDs,
# display IDs and journal IDs are never used as production IDs.
ATLAS_NAMES = {
    "Ragefire": "Ragefire Chasm",
    "TheTempleOfAtal'Hakkar": "Sunken Temple",
    "MountHyjal": "Hyjal Summit",
    "OnyxiasLairNew": "Onyxia's Lair",
    "DireMaulEast": "Dire Maul: East",
    "DireMaulWest": "Dire Maul: West",
    "DireMaulNorth": "Dire Maul: North",
}
INSTANCE_NAMES = {
    "lowerblackrockspire": "Blackrock Spire",
    "upperblackrockspire": "Blackrock Spire",
    "stormwindstockades": "The Stockade",
}
BOSS_ALIASES = {
    "alcazprison": {"katerinacleaner": "katerinathecleaner"},
    "drownedcity": {"deathlessguardians": "deathlessmarrow"},
    "cityofdalaran": {"manaelemental": "arcanicenigma"},
    "ruinsoflordaeron": {"butcher": "baron"},
    "hallofthanes": {"infurnus": "magmatus"},
    "kroldokstronghold": {"warhandlerashka": "handlerashka", "overlordmugg": "overseermugg"},
    "shapersterrace": {"ravasaurhunters": "izharelandtorrel", "torrelandizharel": "izharelandtorrel"},
    "diremaul": {"gordoktributechest": "gordoktribute", "tribute": "gordoktribute"},
    "sunkentemple": {"balconyminibosses": "atalaidefenders", "altarbosses": "atalaidefenders",
                     "atalaidefenders": "atalaidefenders"},
    "stratholme": {"jarienandsothos": "sothosandjarien", "sothosandjariensheirlooms": "sothosandjarien"},
    "scholomance": {"kirtonos": "kirtonostheherald"},
}
LAUNCH_RAIDS = {"Barrow Deeps", "Hyjal Summit", "Onyxia's Lair"}
EVENTS = {
    "Blackrock Depths": {"Ring of Law", "Guzzler", "The Vault", "The Seven"},
    "Sunken Temple": {"Altar Bosses", "Balcony Minibosses", "Atal'ai Defenders", "Atal'alarion"},
    "Hyjal Summit": {"Time-Lost Battalion", "Council of Thorns"},
    "Zul'Farrak": {"Sergeant Bly"},
}
ATLAS_SECTIONS = {"Trash", "Trash Mobs", "Books"}
ATLAS_OTHER = {"Keys", "Atiesh", "Shen'dralar Provisioner"}
ATLAS_CHESTS = {"Conspicuous Urn", "Shadowforge Cache", "Defias Gunpowder",
                "Darkstone Tablet", "Tablet of Will", "Jordan's Smithing Hammer", "The Book of Ur"}
SOURCE_ORDER = ("journal", "master", "atlas")


def fields(record):
    return ((k, v) for k, v in record.items() if k != "@")


def norm(value):
    return re.sub(r"[^a-z0-9]", "", re.sub(r"^the ", "", value.casefold()))


def instance_identity(name):
    parts = name.split(": ", 1)
    if len(parts) == 2 and parts[0] in {"Dire Maul", "Scarlet Monastery", "Stratholme"}:
        return parts
    if name in {"Upper Blackrock Spire", "Lower Blackrock Spire"}:
        return "Blackrock Spire", name.split()[0]
    return INSTANCE_NAMES.get(norm(name), name), None


def localized(en, de=None):
    value = {"enUS": en}
    if isinstance(de, str) and de.strip():
        value["deDE"] = de.strip()
    return value


def reference(row):
    return row.get("@")


def item_edge(iid, row, **values):
    return {"id": iid, "ref": reference(row), **values}


def boss_entry(name, row, items, *, wing=None, npc=None, encounters=(), kind=None,
               aliases=(), de=None, refs=()):
    return {
        "name": localized(name, de), "wing": wing, "npcIds": npc or [],
        "encounterIds": list(encounters), "kind": kind, "aliases": list(aliases),
        "items": items, "refs": sorted({r for r in (reference(row), *refs) if r}),
    }


def npc_ids(value):
    if isinstance(value, dict):
        return [v for v in serial(value) if isinstance(v, int) and v > 0]
    return [value] if type(value) is int and value > 0 else []


def atlas_name(token, row, maps):
    if token in ATLAS_NAMES:
        return ATLAS_NAMES[token]
    if token.startswith("ScarletMonastery"):
        return "Scarlet Monastery: " + token.removeprefix("ScarletMonastery")
    rendered = row.get("name", "")
    if rendered.startswith("AREA:"):
        return maps[row["InstanceID"]]
    return rendered.split("|", 1)[0].strip()


def normalize_atlas(raw, maps):
    skipped = []
    instances = []
    rates = raw["atlas"].get("rates", {})
    german = raw["atlasGerman"]
    token_refs = set(raw["tokenRefs"])
    for token, row in fields(raw["atlas"]):
        if not isinstance(row, dict) or "items" not in row:
            continue
        category = row["ContentType"]
        if category not in ("Dungeons", "Forever Dungeons", "Forever Raids"):
            skipped.append({"label": token, "ref": reference(row), "reason": "Legacy raid or world table"})
            continue
        name = atlas_name(token, row, maps)
        base, wing = instance_identity(name)
        entry = {
            "name": localized(base), "wing": wing, "instanceId": row.get("InstanceID"),
            "raid": category == "Forever Raids", "bosses": [], "trash": [],
            "levelRange": serial(row.get("LevelRange", {})),
            "refs": [reference(row)], "areaId": row.get("MapID"),
        }
        for encounter in serial(row["items"]):
            title = re.sub(r"\|c[\da-fA-F]{8}|\|r", "", encounter["name"]).strip()
            if (title in ATLAS_OTHER or "Quest Rewards" in title or title.endswith(" Quest)")
                    or encounter.get("specialType") == "scourgeInvasion"):
                skipped.append({"label": f"{name}/{title}", "ref": reference(encounter),
                                "reason": "Quest reward, vendor, key index or Classic event table"})
                continue
            if str(encounter.get("AtlasMapFile", "")).endswith("Ent"):
                skipped.append({"label": f"{name}/{title}", "ref": reference(encounter),
                                "reason": "Entrance-area encounter outside the instance"})
                continue
            title = title.removesuffix(" - Tier 0.5 Sets")
            npcs = npc_ids(encounter.get("npcID"))
            items = []
            drops = rates.get(str(npcs[0]), {}) if len(npcs) == 1 else {}
            for difficulty in ("NORMAL", "Alliance", "Horde", "20RAID", "40RAID"):
                for loot in serial(encounter.get(difficulty, {})):
                    iid = loot.get("2")
                    if type(iid) is int and iid > 0:
                        token = raw["tokenData"].get(str(iid), {})
                        token = token if isinstance(token, dict) else {}
                        marker = token.get("type")
                        items.append(item_edge(
                            iid, loot, dropChance=drops.get(str(iid)), chanceRef=reference(drops),
                            token=reference(loot) in token_refs or marker in (6, 8),
                            quest=marker == 4, scopeRef=reference(token) if marker in (4, 6, 8) else None,
                        ))
            if title in ATLAS_SECTIONS:
                entry["trash"].extend(items)
                continue
            special = encounter.get("specialType")
            kind = "RARE" if special == "rare" else None
            if special == "quest" and base == "Maraudon":
                kind = "QUEST"
            if title in EVENTS.get(base, ()):
                kind = "EVENT"
            container = "chest" in title.casefold() or "strongbox" in title.casefold()
            if title == "Plans" or (encounter.get("ObjectID") and not npcs) or container or title in ATLAS_CHESTS:
                kind = "CHEST"
            entry["bosses"].append(boss_entry(title, encounter, items, wing=wing, npc=npcs,
                                              kind=kind, de=german.get(title),
                                              refs=[raw["atlasGermanRefs"].get(title)]))
        instances.append(entry)
    return {"instances": instances, "skipped": skipped}


def normalize_journal(raw):
    ns = raw["namespace"]
    de = ns["ContentLocales"]["deDE"]
    maps = {v: int(k) for k, v in fields(raw["maps"])}
    wing_groups = ns["RunLogWingGroups"]
    for key, names in fields(wing_groups):
        maps.update({name: int(key) for name in serial(names)})
    encounter_ids = {}
    for key, value in fields(ns["RUNLOG_ENCOUNTERS"]):
        encounter_ids.setdefault((value["1"], norm(value["2"])), []).append((int(key), reference(value)))
    shared = {}
    for loot in serial(raw["shared"]):
        for name, bosses in fields(loot["3"]):
            for boss in serial(bosses):
                shared.setdefault((name, boss), []).append(item_edge(loot["1"], loot, name=loot["2"]))
    instances = []
    for name in serial(ns["ORDER"]):
        row = ns["DB"][name]
        base, wing = instance_identity(name)
        loc = {**raw["deExtra"]["dungeons"].get(name, {}), **de["dungeons"].get(name, {})}
        floors = [f for f in serial(raw["floors"].get(name, {}).get("floors", {})) if f.get("uiMapID")]
        level = re.fullmatch(r"(\d+)(?:\s*[-–]\s*(\d+))?", row["level"])
        entry = {
            "name": localized(base, loc.get("name") if not wing else None), "wing": wing,
            "wingName": localized(wing, loc.get("name")) if wing else None,
            "instanceId": maps.get(name), "uiMapIds": [f["uiMapID"] for f in floors],
            "minLevel": int(level[1]) if level else None,
            "maxLevel": int(level[2] or level[1]) if level else None,
            "zone": localized(row["location"], loc.get("location")) if row.get("location") else None,
            "raid": False, "bosses": [], "trash": [],
            "refs": [reference(row), *(reference(f) for f in floors),
                     *([reference(raw["deExtra"]["dungeons"][name])]
                       if name in raw["deExtra"]["dungeons"] else []),
                     reference(wing_groups.get(str(maps.get(name)), raw["maps"])),
                     *([reference(loc)] if reference(loc) else [])],
        }
        quest_drops = {}
        for quest in serial(row.get("quests", {})):
            for field in ("startItem", "noteItem"):
                loot = quest.get(field, {})
                note = loot.get("4", "")
                if type(loot.get("1")) is int and note.startswith("Dropped by: "):
                    dropper = norm(note.removeprefix("Dropped by: "))
                    quest_drops.setdefault(dropper, []).append(item_edge(loot["1"], loot,
                                                                         name=loot.get("2"), quest=True))
        for boss in serial(row["bosses"]):
            title = boss["name"]
            items = [item_edge(loot["1"], loot, name=loot.get("2"), quest=bool(loot.get("questItem")))
                     for loot in serial(boss.get("loot", {})) if type(loot.get("1")) is int and loot["1"] > 0]
            if boss.get("trash") and not boss.get("lootChest"):
                plans = {loot["1"] for loot in serial(boss.get("loot", {}))
                         if loot.get("5") == "Blacksmithing Plans" and type(loot.get("1")) is int}
                if plans:
                    entry["bosses"].append(boss_entry("Plans", boss, [i for i in items if i["id"] in plans],
                                                      wing=wing, kind="CHEST"))
                entry["trash"].extend(item for item in items if item["id"] not in plans)
                continue
            matches = encounter_ids.get((name, norm(title)), [])
            for alias in serial(boss.get("aliases", {})):
                matches = matches + encounter_ids.get((name, norm(alias)), [])
            kind = None
            if boss.get("rare"):
                kind = "RARE"
            if boss.get("summonItem") or boss.get("spawnQuest"):
                kind = "QUEST"
            if title in EVENTS.get(base, ()):
                kind = "EVENT"
            if boss.get("lootChest"):
                kind = "CHEST" if not boss.get("npcID") else kind
            items.extend(shared.get((name, title), []))
            items.extend(quest_drops.get(norm(title), []))
            section = wing
            if name == "Maraudon":
                description = boss.get("description", "").casefold()
                for route, hint in (("Orange", "orange"), ("Purple", "purple wing"),
                                    ("Earth Song Falls", "earth song falls")):
                    if hint in description:
                        section = route
                        break
            entry["bosses"].append(boss_entry(
                title, boss, items, wing=section, npc=npc_ids(boss.get("npcID")),
                encounters=sorted({eid for eid, _ in matches}), kind=kind,
                aliases=serial(boss.get("aliases", {})), de=de["bosses"].get(title),
                refs=[ref for _, ref in matches] + ([reference(de["bosses"])] if title in de["bosses"] else []),
            ))
        instances.append(entry)
    return {"instances": instances, "skipped": []}


def normalize_master(raw):
    ns = raw["namespace"]
    instances = []
    skipped = []
    generic = {int(i) for i in ns["genericDrops"].split(",") if i}
    for key, row in sorted(fields(ns["dungeons"]), key=lambda pair: int(pair[0])):
        section = ns["curatedDungeons"].get(key, {})
        curated = section.get("bosses", {})
        original = {b["name"]: b for b in serial(row["bosses"])}
        base, _ = instance_identity(row["name"])
        preferred_order = serial(section.get("order", {}))
        names = list(dict.fromkeys([*preferred_order, *original, *dict(fields(curated))]))
        if preferred_order:
            live = {boss_name_key(base, name) for name in preferred_order}
            for name in names:
                if boss_name_key(base, name) not in live:
                    skipped.append({"label": f"{base}/{name}", "ref": reference(original.get(name, curated.get(name, {}))),
                                    "reason": "Omitted by DungeonMaster's active curated boss order"})
            names = [name for name in names if boss_name_key(base, name) in live]
        if norm(base) == "deadmines":
            base = "The Deadmines"
        if row.get("raid") and base not in LAUNCH_RAIDS:
            skipped.append({"label": base, "ref": reference(row), "reason": "Raid has no reviewed Forever release"})
            continue
        wings = {name: wing["name"] for wing in serial(row.get("wings", {})) for name in serial(wing["bosses"])}
        trash = ns["trashLoot"].get(key, {})
        entry = {
            "name": localized(base), "instanceId": int(key), "raid": bool(row.get("raid")),
            "size": row.get("size"), "minLevel": row.get("min"), "maxLevel": row.get("max"),
            "refs": [reference(row)], "bosses": [], "curatedOrder": bool(section.get("order")),
            "entranceAreaId": section.get("entrance", {}).get("zone"),
            "entranceRef": reference(section.get("entrance", {})),
            "trash": [item_edge(iid, trash) for iid in serial(trash)],
        }
        for name in names:
            old = original.get(name, {})
            fix = curated.get(name, {})
            boss = {**old, **fix}
            # The journal labels raid loot in this version as unconfirmed Classic loot.
            loot = boss.get("loot", {}) if not row.get("raid") else {}
            event = boss.get("encounter")
            kind = "RARE" if boss.get("rare") else None
            if name in EVENTS.get(base, ()):
                kind = "EVENT"
            if name in raw["summons"]:
                kind = "QUEST" if "quest" in raw["summons"][name].lower() else "EVENT"
            entry["bosses"].append(boss_entry(
                name, boss, [item_edge(iid, loot) for iid in serial(loot) if "loot" in fix or iid not in generic],
                wing=wings.get(name), npc=npc_ids(boss.get("npcID")),
                encounters=[event] if type(event) is int and event > 0 else [], kind=kind,
                refs=[reference(old), reference(fix), reference(section.get("order", {})),
                      reference(row.get("wings", {})) if name in wings else None,
                      reference(raw["summons"]) if name in raw["summons"] else None],
            ))
        instances.append(entry)
    return {"instances": instances, "skipped": skipped}


def normalize(raw):
    master = normalize_master(raw["master"])
    journal = normalize_journal(raw["journal"])
    maps = {e["instanceId"]: e["name"]["enUS"] for e in master["instances"]}
    maps.update({int(k): v for k, v in fields(raw["journal"]["maps"])})
    return {"atlas": normalize_atlas(raw["atlas"], maps), "journal": journal, "master": master}


def boss_name_key(instance, name):
    key = norm(name)
    return BOSS_ALIASES.get(norm(instance), {}).get(key, key)


def key_for_name(name):
    key = re.sub(r"[^A-Z0-9]+", "_", re.sub(r"['’]", "", name).upper()).strip("_")
    return key if key[:1].isalpha() else "ENCOUNTER_" + key


def unique_key(key, used):
    if key not in used:
        return key
    suffix = 2
    while f"{key}_{suffix}" in used:
        suffix += 1
    return f"{key}_{suffix}"


def item_locations(items):
    return {(r["id"], drop["instance"], drop.get("boss"))
            for r in items for drop in r.get("sources", []) if drop["type"] == "drop"}


def inventory():
    instances = json.loads((ROOT / "data/world/instances.json").read_text(encoding="utf-8"))["instances"]
    items = [
        item for p in sorted((ROOT / "data/items").glob("*.json"))
        for item in json.loads(p.read_text(encoding="utf-8"))["items"]
    ]
    return instances, items


def identify_instances(extracted, catalog):
    """Match by proven map ID first and normalized names for addon rows without map IDs."""
    by_id = {}
    by_name = {}
    used = {r["key"] for r in catalog}
    for old in catalog:
        if old.get("instanceId"):
            by_id[old["instanceId"]] = old["key"]
        by_name[norm(old["name"]["enUS"])] = old["key"]
    instances = {}
    for addon in SOURCE_ORDER:
        for record in extracted[addon]["instances"]:
            name = record["name"]["enUS"]
            map_id = record["instanceId"]
            key = by_id.get(map_id) or by_name.get(norm(name))
            if key is None:
                key = unique_key(key_for_name(name), used)
                used.add(key)
            by_name[norm(name)] = key
            if map_id:
                by_id.setdefault(map_id, key)
            instances.setdefault(key, {}).setdefault(addon, []).append(record)
    return instances


def identify_bosses(instance, sources, existing):
    groups = {r["key"]: {"existing": r, "candidates": {}} for r in existing}
    by_name = {}
    by_npc = {}
    for boss in existing:
        by_name[boss_name_key(instance, boss["name"]["enUS"])] = boss["key"]
        if boss.get("npcId"):
            by_npc.setdefault(boss["npcId"], set()).add(boss["key"])
    order = {}
    trash = {}
    for addon in SOURCE_ORDER:
        order[addon] = []
        trash[addon] = []
        for record in sources.get(addon, []):
            trash[addon].extend(record["trash"])
            for candidate in record["bosses"]:
                name = candidate["name"]["enUS"]
                name_key = boss_name_key(instance, name)
                key = by_name.get(name_key)
                if key is None and len(candidate["npcIds"]) == 1:
                    keys = by_npc.get(candidate["npcIds"][0], set())
                    if len(keys) == 1:
                        possible = next(iter(keys))
                        # One source may list separate encounters involving the same creature.
                        if addon not in groups[possible]["candidates"]:
                            key = possible
                if key is None:
                    key = unique_key(key_for_name(name), groups)
                    groups[key] = {"existing": {}, "candidates": {}}
                group = groups[key]
                group["candidates"].setdefault(addon, []).append(candidate)
                by_name.setdefault(name_key, key)
                if len(candidate["npcIds"]) == 1:
                    by_npc.setdefault(candidate["npcIds"][0], set()).add(key)
                if key not in order[addon]:
                    order[addon].append(key)
    return groups, order, trash


def agreement(drops, verified_items):
    verified = {r["id"] for r in verified_items}
    catalog = item_locations(verified_items)
    catalog_with_drop = {iid for iid, _, _ in catalog}
    result = {}
    for addon, facts in drops.items():
        covered = {iid for iid, _, _ in facts} & verified
        candidate_edges = {f for f in facts if f[0] in catalog_with_drop}
        matched = candidate_edges & catalog
        result[addon] = {
            "verifiedItemsSeen": len(covered), "exactDropEdges": len(matched),
            "comparedDropEdges": len(candidate_edges), "verifiedDropEdges": len(catalog),
            "offCatalogDropEdges": len(candidate_edges - catalog),
        }
    return result


def precedence(agreement_stats):
    def score(addon):
        stats = agreement_stats[addon]
        count = stats["comparedDropEdges"]
        return (-(stats["exactDropEdges"] / count if count else 0),
                -stats["exactDropEdges"], SOURCE_ORDER.index(addon))

    return sorted(SOURCE_ORDER, key=score)


def combine_order(order, ranking):
    result = []
    for addon in ranking:
        pending = []
        for key in order[addon]:
            if key not in result:
                pending.append(key)
            else:
                index = result.index(key)
                result[index:index] = pending
                pending.clear()
        result.extend(pending)
    return result


def consensus(choices):
    """Value claimed by the most addons; a tie keeps the source ranking (first claimant wins).

    An addon that lists several values for one field counts once per value, not once per row.
    """
    support = {}
    for position, (source, value) in enumerate(choices):
        token = json.dumps(value, sort_keys=True)
        entry = support.setdefault(token, {"value": value, "sources": set(), "first": position})
        entry["sources"].add(source)
    best = max(support.values(), key=lambda e: (len(e["sources"]), -e["first"]))
    return best["value"]


def compare(issues, local, field, old, proposals):
    choices = [(source, value) for source, value in proposals if value not in (None, [], {})]
    distinct = {json.dumps(value, sort_keys=True) for _, value in choices}
    selected = old if old not in (None, [], {}) else (consensus(choices) if choices else None)
    if field == "wing" and old is None and len(distinct) > 1:
        # A combined encounter table can span wings, but the schema allows one.
        selected = None
    if len(distinct) > 1 or (old not in (None, [], {}) and any(v != old for _, v in choices)):
        issues.append({"location": local, "field": field, "existing": old,
                       "candidates": choices, "selected": selected})
    return selected


def refs_for(rows):
    return sorted({ref for row in rows for ref in row["refs"] if ref})


def merge_extraction(extracted, catalog, items):
    by_key = {r["key"]: r for r in catalog}
    sources = identify_instances(extracted, catalog)
    comparable = {addon: set() for addon in SOURCE_ORDER}
    working = {}
    for key, records in sources.items():
        old = by_key.get(key, {})
        name = old.get("name", next(iter(records.values()))[0]["name"])["enUS"]
        groups, order, trash = identify_bosses(name, records, old.get("bosses", []))
        for addon in SOURCE_ORDER:
            comparable[addon].update((item["id"], key, None) for item in trash[addon])
            for boss, group in groups.items():
                comparable[addon].update(
                    (item["id"], key, boss) for row in group["candidates"].get(addon, [])
                    for item in row["items"]
                )
        working[key] = groups, order, trash

    stats = agreement(comparable, [r for r in items if r.get("verified")])
    ranking = precedence(stats)
    issues = []
    merged = {}
    for key, records in sources.items():
        groups, order, trash = working[key]
        old = by_key.get(key, {})
        rows = [(addon, row) for addon in ranking for row in records.get(addon, [])]
        instance = {"key": key, "verified": False}
        for field in ("instanceId", "name", "zone", "raid", "size"):
            proposals = [(addon, row.get(field)) for addon, row in rows]
            if field in {"name", "zone"}:
                localized_values = [(addon, value["enUS"]) for addon, value in proposals if value]
                previous = old.get(field, {})
                en = compare(issues, key, field, previous.get("enUS"), localized_values)
                de = previous.get("deDE") or next((v["deDE"] for _, v in proposals if v and v.get("deDE")), None)
                if en:
                    instance[field] = localized(en, de)
                continue
            value = compare(issues, key, field, old.get(field), proposals)
            if value is not None:
                instance[field] = value
        instance["type"] = old.get("type") or ("RAID" if instance.get("raid") else "DUNGEON")
        instance.pop("raid", None)
        instance.setdefault("size", 5)
        for field, opt in (("minLevel", min), ("maxLevel", max)):
            ranges = [(addon, opt(row[field] for row in candidates if row.get(field)))
                      for addon in ranking if (candidates := records.get(addon))
                      and any(row.get(field) for row in candidates)]
            if value := compare(issues, key, field, old.get(field), ranges):
                instance[field] = value
        floors = sorted({floor for _, row in rows for floor in row.get("uiMapIds", [])})
        if floors:
            instance["uiMapIds"] = floors
        instance["refs"] = refs_for([row for _, row in rows])
        wings = {w["key"]: w for w in old.get("wings", [])}
        for _, row in rows:
            if row.get("wing"):
                wing = key_for_name(row["wing"])
                entry = wings.setdefault(wing, {"key": wing, "name": row.get("wingName") or localized(row["wing"])})
                if row.get("uiMapIds") and "uiMapIds" not in entry:
                    wings[wing] = {**entry, "uiMapIds": row["uiMapIds"]}
        bosses = []
        npc_candidates = {}
        public_keys = {}
        used_boss_keys = {b["key"] for b in old.get("bosses", [])}
        curated = any(row.get("curatedOrder") for row in records.get("master", []))
        source_order = ranking
        if not curated:
            primary_order = "atlas" if key == "HYJAL_SUMMIT" else "journal"
            source_order = [primary_order, *(a for a in ranking if a != primary_order)]
        all_order = combine_order(order, source_order)
        for position, bkey in enumerate(all_order, 1):
            group = groups[bkey]
            previous = group["existing"]
            candidates = [(addon, row) for addon in ranking for row in group["candidates"].get(addon, [])]
            local = f"{key}/{bkey}"
            name = compare(issues, local, "boss name", previous.get("name", {}).get("enUS"),
                           [(addon, row["name"]["enUS"]) for addon, row in candidates])
            # A German name only counts when it belongs to the selected English name; an addon
            # that labels the encounter differently translates its own label, not ours.
            de = previous.get("name", {}).get("deDE") or next(
                (r["name"]["deDE"] for _, r in candidates
                 if r["name"].get("deDE") and r["name"]["enUS"] == name), None)
            public = previous.get("key") or unique_key(key_for_name(name), used_boss_keys)
            public_keys[bkey] = public
            used_boss_keys.add(public)
            boss = {"key": public, "name": localized(name, de), "verified": False,
                    "order": previous.get("order", position * 10), "refs": refs_for([r for _, r in candidates])}
            for field in ("wing", "kind", "npcId", "encounterId"):
                if field in ("npcId", "encounterId"):
                    proposals = [(a, v) for a, r in candidates if (v := r[field + "s"])]
                    if field == "encounterId":
                        # Only uniquely supported IDs within a source may break a tie.
                        # A single choice corroborated by another source's variants wins.
                        singles = [(a, values[0]) for a, values in proposals if len(values) == 1]
                        corroborated = [(a, i) for a, i in singles
                                        if any(other != a and i in values for other, values in proposals)]
                        choices = corroborated or singles
                    else:
                        choices = [(a, values[0]) for a, values in proposals if len(values) == 1]
                    selected = compare(issues, local, field, previous.get(field), choices)
                    if len({v for _, values in proposals for v in values}) > 1 and len(choices) <= 1:
                        issues.append({"location": local, "field": field + " variants", "existing": previous.get(field),
                                       "candidates": proposals, "selected": selected})
                    boss[field] = selected
                    continue
                proposals = [(a, r.get(field)) for a, r in candidates]
                if field == "wing":
                    proposals = [(a, key_for_name(v)) for a, v in proposals if v]
                selected = compare(issues, local, field, previous.get(field), proposals)
                if selected:
                    boss[field] = selected
                elif field == "kind":
                    boss["kind"] = "BOSS"
            npc_candidates[public] = {
                "ids": list(dict.fromkeys(i for _, r in candidates for i in r["npcIds"])),
                "names": sorted({r["name"]["enUS"] for _, r in candidates}
                                | {a for _, r in candidates for a in r["aliases"]}),
            }
            if boss.get("wing") and boss["wing"] not in wings:
                wings[boss["wing"]] = {"key": boss["wing"], "name": localized(
                    next(r["wing"] for _, r in candidates if r.get("wing") and key_for_name(r["wing"]) == boss["wing"]))}
            if boss["kind"] in {"RARE", "QUEST"}:
                boss["optional"] = previous.get("optional", True)
            bosses.append(boss)
        if wings:
            instance["wings"] = list(wings.values())
        instance["bosses"] = bosses
        claims = []
        for addon in ranking:
            claims.extend({**item, "boss": None, "addon": addon} for item in trash[addon])
            for bkey, group in groups.items():
                for source in group["candidates"].get(addon, []):
                    claims.extend({**item, "boss": public_keys[bkey], "addon": addon} for item in source["items"])
        entrance = next(({"id": row["entranceAreaId"], "ref": row["entranceRef"]}
                         for _, row in rows if row.get("entranceAreaId")), None)
        merged[key] = {"instance": instance, "claims": claims, "npcCandidates": npc_candidates,
                       "entranceArea": entrance}
    return {"instances": merged, "agreement": stats, "ranking": ranking, "conflicts": issues,
            "skipped": [r for a in SOURCE_ORDER for r in extracted[a]["skipped"]]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "docs/source")
    parser.add_argument("--output", type=Path, default=OUT)
    args = parser.parse_args()
    raw = extract_raw(args.source)
    extracted = normalize(raw)
    for name, addon in extracted.items():
        write_json(args.output / f"{name}.json", addon)
    catalog, items = inventory()
    merged = merge_extraction(extracted, catalog, items)
    write_json(args.output / "merged.json", merged)


if __name__ == "__main__":
    main()
