-- Forever only. Query the exact item source, never other items sharing its appearance.
local _, ns = ...
local data, read = ns.HunterRaid, ns.Readable
local events = LibStub:GetLibrary("LibEvent.7000")
local locale = GetLocale()
local function tr(en, cn, tw)
    if locale == "zhCN" then return cn end
    if locale == "zhTW" then return tw end
    return en
end
local drop = tr("Drop: ", "掉落：", "掉落：")
local category = tr("Source: ", "来源：", "來源：")
local unknown = tr("Unknown source", "未知来源", "未知來源")
local labels = {
    api = tr("API drop", "接口掉落", "介面掉落"),
    observed = tr("Observed", "实测掉落", "實測掉落"),
    builtin = tr("Built-in", "内置表", "內建表"),
    kind = tr("API type", "接口类别", "介面類別"),
    missing = tr("Unknown", "未知", "未知"),
}

local function positive(value)
    return type(read(value)) == "number" and value > 0
end

local function name(value)
    if type(read(value)) == "string" and value ~= "" then return value end
end

local function readableTable(t)
    return type(read(t)) == "table" and (not issecrettable or not issecrettable(t))
        and (not canaccesstable or canaccesstable(t))
end

local function location(instance, boss)
    return instance and instance ~= boss and (instance.." · "..boss) or boss
end

local function dropNames(list)
    if not readableTable(list) then return end
    local names, seen = {}, {}
    for _, entry in ipairs(list) do
        if readableTable(entry) then
            local boss = name(entry.encounter)
            if boss then
                local text = location(name(entry.instance), boss)
                if not seen[text] then
                    seen[text] = true
                    names[#names+1] = text
                end
            end
        end
    end
    if #names > 0 then return table.concat(names, " / ") end
end

local function query(id, result)
    local api = C_TransmogCollection
    if not api or not api.GetItemInfo then result.status = "no API"; return end
    local _, source = api.GetItemInfo(id)
    if not positive(source) then result.status = "no sourceID"; return end
    result.source = source
    if api.GetSourceItemID then
        local ok, item = pcall(api.GetSourceItemID, source)
        if ok and positive(item) and item ~= id then result.status = "item mismatch"; return end
    end
    if api.GetAppearanceSourceDrops then
        local ok, list = pcall(api.GetAppearanceSourceDrops, source)
        if ok then result.drop = dropNames(list) end
        result.status = result.drop and "OK" or (ok and "empty" or "error")
    else
        result.status = "no drop API"
    end
    if not result.drop and api.GetAppearanceSourceInfo then
        local info = api.GetAppearanceSourceInfo(source)
        if readableTable(info) and positive(info.sourceType) then
            result.sourceType = info.sourceType
            result.kind = name(_G["TRANSMOG_SOURCE_"..info.sourceType])
        end
    end
end

local cache = {}
local function lookup(id, refresh)
    local result = cache[id]
    if not InCombatLockdown() and (refresh or not result or (not result.drop and GetTime() >= result.retry)) then
        result = {retry = GetTime() + 5}
        if not pcall(query, id, result) then result.status = "error" end
        cache[id] = result
    end
    return result
end

-- Only retain gear in the recommendation lists. Do not store looter names or links.
local gear, ids = {}, {}
for _, builds in pairs(ns.ForeverBuilds) do
    for _, build in ipairs(builds) do
        for _, rows in pairs(build.Gear) do
            for _, row in ipairs(rows) do
                local id = row[2]
                if id > 0 and not gear[id] then
                    gear[id] = true
                    ids[#ids+1] = id
                end
            end
        end
    end
end

local function observed(create)
    local db = QFXGearBriefDB
    if type(db) ~= "table" then return end
    if type(db.foreverDrops) ~= "table" then
        if not create then return end
        db.foreverDrops = {}
    end
    if type(db.foreverDrops[locale]) ~= "table" then
        if not create then return end
        db.foreverDrops[locale] = {}
    end
    return db.foreverDrops[locale]
end

local encounters = {}
local function remember(encounterID, itemID)
    local encounter = encounters[encounterID]
    if not encounter or not encounter.boss then return end
    local records = observed(true)
    if records then records[itemID] = encounter.boss end
end

-- Match by encounter ID even if the loot event arrives before the kill event.
local function killed(_, id, boss)
    if not positive(id) or not name(boss) then return end
    local encounter = encounters[id] or {}
    encounters[id] = encounter
    local instance = GetInstanceInfo and name(GetInstanceInfo())
    encounter.boss = location(instance, boss)
    if encounter.pending then
        for item in pairs(encounter.pending) do remember(id, item) end
        encounter.pending = nil
    end
end

local function listen(event, callback)
    if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(event) then return end
    events:attachEvent(event, callback)
end
listen("BOSS_KILL", killed)
listen("ENCOUNTER_END", function(self, id, boss, _, _, success)
    if read(success) == 1 then killed(self, id, boss) end
end)
listen("ENCOUNTER_LOOT_RECEIVED", function(_, id, item)
    if not positive(id) or not positive(item) or not gear[item] then return end
    local encounter = encounters[id]
    if encounter and encounter.boss then
        remember(id, item)
    else
        if not encounter then encounter = {pending={}}; encounters[id] = encounter end
        encounter.pending[item] = true
    end
end)
events:attachEvent("PLAYER_ENTERING_WORLD", function() encounters = {} end)

local function resolve(id, result, full)
    if result and result.drop then return drop..result.drop, "api" end
    local records = observed()
    if records and name(records[id]) then return drop..records[id], "observed" end
    -- A running client may still have the old manifest until it restarts.
    local formatted = ns.FormatForeverSource and ns.ForeverSourceCandidates and ns.FormatForeverSource(id, full)
    if formatted then return formatted, "builtin" end
    local entry = data.sources and data.sources[id]
    if type(entry) == "table" then entry = entry[locale] or entry.enUS or entry.zhCN or entry.zhTW end
    if name(entry) then return drop..entry, "builtin" end
    if result and result.kind then return category..result.kind, "kind" end
    return unknown, "missing"
end

function ns.ForeverGearSource(id, full)
    if not positive(id) then return unknown end
    return (resolve(id, lookup(id), full))
end

-- Explicit in-game diagnostics. No full scan on login or when opening the panel.
local function report(text) print("|cff4a9cfaQFX|r "..text) end
local paused = tr("Combat. Retry later.", "请在脱战后重试。", "請在脫戰後重試。")
local scanning = false
local function scan()
    if scanning then return end
    scanning = true
    local counts = {api=0, observed=0, builtin=0, kind=0, missing=0}
    local i, sources, sample = 1, 0, nil
    -- Request item data in small batches before querying the collection on a cold client.
    local warming = true
    local function batch()
        if InCombatLockdown() then scanning = false; report(paused); return end
        for j=i, math.min(i+9, #ids) do
            local id = ids[j]
            if warming then
                C_Item.GetItemInfo(id)
            else
                local result = lookup(id, true)
                if result.source then sources = sources + 1 end
                local text, key = resolve(id, result)
                counts[key] = counts[key] + 1
                if key == "api" and not sample then sample = "#"..id.." · "..text end
            end
        end
        i = i + 10
        if i <= #ids then C_Timer.After(.05, batch); return end
        if warming then
            warming, i = false, 1
            C_Timer.After(.25, batch)
            return
        end
        scanning = false
        local parts = {tostring(#ids), "sourceID "..sources}
        for _, key in ipairs({"api","observed","builtin","kind","missing"}) do
            parts[#parts+1] = labels[key].." "..counts[key]
        end
        report(table.concat(parts," · "))
        if sample then report(sample) end
    end
    batch()
end

SLASH_QFXGEARSOURCE1 = "/qfxsource"
SlashCmdList.QFXGEARSOURCE = function(msg)
    if InCombatLockdown() then report(paused); return end
    local arg = (msg or ""):match("^%s*(.-)%s*$")
    if arg == "scan" then scan(); return end
    local id = arg == "" and 13967 or tonumber(arg:match("^%d+$") or arg:match("item:(%d+)") or "")
    if not positive(id) or id > 2147483647 then report("/qfxsource 13967  /qfxsource scan"); return end
    local result = lookup(id, true)
    local text, key = resolve(id, result, true)
    report(("#%d · sourceID=%s · type=%s · API=%s · [%s] %s"):format(id,
        result.source or "-", result.sourceType or "-", result.status, labels[key], text))
end
