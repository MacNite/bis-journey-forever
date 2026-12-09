--[[
    Loads an addon folder the way the WoW client does: reads the .toc, follows XML
    <Script file> / <Include file> entries, and calls every Lua chunk with (addonName, ns).
    Lua 5.1 compatible. Usage:
      local ns = LoadAddon("BisJourney", "BisJourney")
]]
local function readFile(path)
    local fh = assert(io.open(path, "rb"), "cannot open " .. path)
    local content = fh:read("*a")
    fh:close()
    return content
end

local function dirname(path)
    return path:match("^(.*)/[^/]*$") or "."
end

local function normalize(path)
    return (path:gsub("\\", "/"))
end

local loadXml

local function loadLua(path, addonName, ns, loaded)
    local chunk, err = loadfile(path)
    if not chunk then
        error("syntax error in " .. path .. ": " .. tostring(err))
    end
    chunk(addonName, ns)
    loaded[#loaded + 1] = path
end

local skipFn

local function loadEntry(path, addonName, ns, loaded)
    if skipFn and skipFn(path) then
        return
    end
    if path:match("%.lua$") then
        loadLua(path, addonName, ns, loaded)
    elseif path:match("%.xml$") then
        loadXml(path, addonName, ns, loaded)
    end
end

function loadXml(path, addonName, ns, loaded)
    local xml = readFile(path)
    xml = xml:gsub("<!%-%-.-%-%->", "") -- strip comments
    local base = dirname(path)
    for tag, file in xml:gmatch("<(%a+)%s+file%s*=%s*\"([^\"]+)\"") do
        if tag == "Script" or tag == "Include" then
            loadEntry(base .. "/" .. normalize(file), addonName, ns, loaded)
        end
    end
end

--- opts.skip(path) → true to skip a file (e.g. generated data when tests swap in fixtures).
function LoadAddon(folder, addonName, opts)
    skipFn = opts and opts.skip or nil
    local ns = {}
    local loaded = {}
    local toc = readFile(folder .. "/" .. addonName .. ".toc")
    for rawLine in toc:gmatch("[^\r\n]+") do
        local line = rawLine:match("^%s*(.-)%s*$")
        if line ~= "" and not line:match("^#") then
            loadEntry(folder .. "/" .. normalize(line), addonName, ns, loaded)
        end
    end
    return ns, loaded
end

return LoadAddon
