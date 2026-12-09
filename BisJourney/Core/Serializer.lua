--[[
    BiS Journey – Core/Serializer.lua
    Dependency-free serializer for export/import strings.

      Serializer.Encode(tbl) → "BJ1:<base64>:<adler32 hex>"
      Serializer.Decode(str) → tbl | nil, errorKey

    Payload encoding (typed, length-prefixed):
      s<len>:<bytes>   string       n<number>;   number (finite only)
      T / F            boolean      { k v k v … }  table (keys: string or number)

    Decoding NEVER uses loadstring/load; it is a strict recursive parser with limits
    (input ≤ 200 000 chars, nesting depth ≤ 10, ≤ 20 000 values). Whitelisting of keys is done by the
    caller (Logic/ExportImport.lua). No frames.

    Spec: docs/claude/SPEC_LOGIC.md §13
]]
local _, ns = ...

local Serializer = ns:NewModule("Serializer")
ns.Serializer = Serializer

Serializer.PREFIX = "BJ1"
Serializer.MAX_INPUT = 200000
Serializer.MAX_DEPTH = 10
Serializer.MAX_VALUES = 20000

local floor, byte, char, sub, format = math.floor, string.byte, string.char, string.sub, string.format

-- ---------------------------------------------------------------------------
-- Base64 (arithmetic only – Lua 5.1 has no bit operators)
-- ---------------------------------------------------------------------------

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local ENC, DEC = {}, {}
for i = 1, 64 do
    local c = sub(ALPHABET, i, i)
    ENC[i - 1] = c
    DEC[byte(c)] = i - 1
end

function Serializer.Base64Encode(s)
    local out = {}
    for i = 1, #s, 3 do
        local a, b, c = byte(s, i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        local c1 = floor(n / 262144)
        local c2 = floor(n / 4096) % 64
        local c3 = floor(n / 64) % 64
        local c4 = n % 64
        out[#out + 1] = ENC[c1] .. ENC[c2] .. (b and ENC[c3] or "=") .. (c and ENC[c4] or "=")
    end
    return table.concat(out)
end

function Serializer.Base64Decode(s)
    if #s % 4 ~= 0 then
        return nil
    end
    local out = {}
    for i = 1, #s, 4 do
        local q = { byte(s, i, i + 3) }
        local v, pad = {}, 0
        for j = 1, 4 do
            if q[j] == 61 then -- "="
                if i + 3 ~= #s or j < 3 then
                    return nil
                end
                pad = pad + 1
                v[j] = 0
            else
                if pad > 0 then
                    return nil
                end
                v[j] = DEC[q[j]]
                if not v[j] then
                    return nil
                end
            end
        end
        local n = v[1] * 262144 + v[2] * 4096 + v[3] * 64 + v[4]
        local a, b, c = floor(n / 65536), floor(n / 256) % 256, n % 256
        if pad == 0 then
            out[#out + 1] = char(a, b, c)
        elseif pad == 1 then
            out[#out + 1] = char(a, b)
        else
            out[#out + 1] = char(a)
        end
    end
    return table.concat(out)
end

function Serializer.Adler32(s)
    local a, b = 1, 0
    for i = 1, #s do
        a = (a + byte(s, i)) % 65521
        b = (b + a) % 65521
    end
    return format("%08x", b * 65536 + a)
end

-- ---------------------------------------------------------------------------
-- Typed encoding
-- ---------------------------------------------------------------------------

local function isFinite(n)
    return n == n and n ~= math.huge and n ~= -math.huge
end

local function encodeValue(v, out, depth)
    if depth > Serializer.MAX_DEPTH then
        error("depth", 0)
    end
    local t = type(v)
    if t == "string" then
        out[#out + 1] = "s" .. #v .. ":" .. v
    elseif t == "number" then
        if not isFinite(v) then
            error("number", 0)
        end
        if v == floor(v) and v > -1e15 and v < 1e15 then
            out[#out + 1] = format("n%d;", v)
        else
            out[#out + 1] = format("n%.17g;", v)
        end
    elseif t == "boolean" then
        out[#out + 1] = v and "T" or "F"
    elseif t == "table" then
        out[#out + 1] = "{"
        -- deterministic order: array part first, then sorted other keys
        local n = #v
        for i = 1, n do
            if v[i] ~= nil then
                encodeValue(i, out, depth + 1)
                encodeValue(v[i], out, depth + 1)
            end
        end
        local keys = {}
        for k in pairs(v) do
            local kt = type(k)
            if kt == "string" or (kt == "number" and not (k >= 1 and k <= n and k == floor(k))) then
                keys[#keys + 1] = k
            elseif kt ~= "number" then
                error("key", 0)
            end
        end
        table.sort(keys, function(a, b)
            if type(a) == type(b) then
                return a < b
            end
            return type(a) == "number"
        end)
        for _, k in ipairs(keys) do
            encodeValue(k, out, depth + 1)
            encodeValue(v[k], out, depth + 1)
        end
        out[#out + 1] = "}"
    else
        error("type", 0)
    end
end

function Serializer.Pack(v)
    local out = {}
    local ok, err = pcall(encodeValue, v, out, 1)
    if not ok then
        return nil, err
    end
    return table.concat(out)
end

--- Strict parser. Returns value or nil, error.
function Serializer.Unpack(s)
    local pos, count = 1, 0
    local len = #s

    local function fail(msg)
        error(msg, 0)
    end

    local parse

    local function parseKey(depth)
        local k = parse(depth)
        local kt = type(k)
        if kt ~= "string" and kt ~= "number" then
            fail("key")
        end
        return k
    end

    parse = function(depth)
        if depth > Serializer.MAX_DEPTH then
            fail("depth")
        end
        count = count + 1
        if count > Serializer.MAX_VALUES then
            fail("size")
        end
        local c = sub(s, pos, pos)
        if c == "s" then
            local colon = s:find(":", pos + 1, true)
            if not colon or colon - pos > 7 then
                fail("string")
            end
            local digits = sub(s, pos + 1, colon - 1)
            if not digits:match("^%d+$") then
                fail("string")
            end
            local n = tonumber(digits)
            if colon + n > len then
                fail("string")
            end
            local v = sub(s, colon + 1, colon + n)
            pos = colon + n + 1
            return v
        elseif c == "n" then
            local semi = s:find(";", pos + 1, true)
            if not semi or semi - pos > 30 then
                fail("number")
            end
            local text = sub(s, pos + 1, semi - 1)
            if not text:match("^%-?[%d%.eE%+%-]+$") then
                fail("number")
            end
            local v = tonumber(text)
            if not v or not isFinite(v) then
                fail("number")
            end
            pos = semi + 1
            return v
        elseif c == "T" then
            pos = pos + 1
            return true
        elseif c == "F" then
            pos = pos + 1
            return false
        elseif c == "{" then
            pos = pos + 1
            local t = {}
            while true do
                if pos > len then
                    fail("eof")
                end
                if sub(s, pos, pos) == "}" then
                    pos = pos + 1
                    return t
                end
                local k = parseKey(depth + 1)
                if pos > len or sub(s, pos, pos) == "}" then
                    fail("value")
                end
                if t[k] ~= nil then
                    fail("duplicate")
                end
                t[k] = parse(depth + 1)
            end
        end
        fail("token")
    end

    local ok, result = pcall(function()
        local v = parse(1)
        if pos <= len then
            fail("trailing")
        end
        return v
    end)
    if not ok then
        return nil, result
    end
    return result
end

-- ---------------------------------------------------------------------------
-- Envelope
-- ---------------------------------------------------------------------------

function Serializer.Encode(v)
    local packed, err = Serializer.Pack(v)
    if not packed then
        return nil, err
    end
    return Serializer.PREFIX .. ":" .. Serializer.Base64Encode(packed) .. ":" .. Serializer.Adler32(packed)
end

--- Returns value or nil, errorKey ("EMPTY", "TOO_LONG", "FORMAT", "CHECKSUM", "PARSE").
function Serializer.Decode(str)
    if type(str) ~= "string" then
        return nil, "EMPTY"
    end
    if #str > Serializer.MAX_INPUT then
        return nil, "TOO_LONG"
    end
    str = str:gsub("%s+", "") -- copy-paste may add line breaks
    if str == "" then
        return nil, "EMPTY"
    end
    local prefix, body, sum = str:match("^(BJ%d+):([A-Za-z0-9%+/=]+):(%x+)$")
    if not prefix then
        return nil, "FORMAT"
    end
    if prefix ~= Serializer.PREFIX then
        return nil, "VERSION"
    end
    local packed = Serializer.Base64Decode(body)
    if not packed then
        return nil, "FORMAT"
    end
    if Serializer.Adler32(packed) ~= sum:lower() then
        return nil, "CHECKSUM"
    end
    local v = Serializer.Unpack(packed)
    if v == nil then
        return nil, "PARSE"
    end
    return v
end
