local function candidate(name)
    return assert(loadstring(TEST_DATA_FILE(name), "@"..name))
end
-- Embedded data must yield to legacy split providers without executing its payloads.
for _, providers in ipairs({{"QFXGearData"}, {"QFXConsumableData"}, {"QFXGearData","QFXConsumableData"}}) do
    QFXGearData, QFXConsumableData = nil, nil
    local originals = {}
    for _, name in ipairs(providers) do
        local api = {manifest={modules={}}, data={sentinel=true}, schemaVersion=1}
        function api:GetRecommendation() return nil end
        originals[name] = api
        _G[name] = api
    end
    local ns = {}
    candidate("core.lua")("QFXGearBrief",ns)
    assert(ns.RecommendationData and not ns.RecommendationData.Load,
        "split providers leave a safe registration namespace and disable embedded loading")
    candidate("sources.lua")("QFXGearBrief",ns)
    for _, path in ipairs(TEST_DATA_MODULES) do
        candidate(path)("QFXGearBrief",ns)
    end
    for name, api in pairs(originals) do
        assert(_G[name]==api and api.data.sentinel and not api.__gearSingle,
            "embedded registration never replaces an enabled split provider")
    end
end
print("PASS legacy gear/consumable providers alone and together; all embedded modules register safely")

QFXGearData, QFXConsumableData = nil, nil
local ns = {}
local function loadModule(path)
    candidate(path)("QFXGearBrief", ns)
end
loadModule("core.lua")
loadModule("sources.lua")
for _, path in ipairs(TEST_DATA_MODULES) do loadModule(path) end
local rd, gear, cons = ns.RecommendationData, QFXGearData, QFXConsumableData
assert(not next(gear.data) and not next(cons.data) and not rd.sourcesLoaded)
local ids = {}
for id in pairs(rd.specs) do ids[#ids+1] = id end
table.sort(ids)
local first = ids[1]
rd.Load(first, "raid")
assert(rd.sourcesLoaded and not gear.data[first].mythic_plus and not cons.data[first].mythic_plus)
local held = assert(gear.data[first].raid)
local function count(data)
    local n = 0
    for _, modes in pairs(data) do
        for _ in pairs(modes) do n = n + 1 end
    end
    return n
end
for i = 2, #ids do
    rd.Load(ids[i])
    assert(count(gear.data) <= 4 and count(cons.data) <= 4)
end
assert(not gear.data[first] and not cons.data[first])
local restored = assert(gear:GetRecommendation(first, "raid"))
assert(held ~= restored and held.schemaVersion == 1 and held.seasonID == restored.seasonID)
assert(cons:GetRecommendation(first, "raid"))
rd.Load(first)
assert(gear.data[first].mythic_plus and cons.data[first].mythic_plus)
assert(count(gear.data) == 4 and count(cons.data) == 4)
print("PASS lazy modes, bounded recommendation cache, eviction and reload")

-- The source catalog stays lazy through scoring and direct queries. Legacy
-- consumers still get a complete map, including entries evicted from the FIFO.
assert(gear.GetItemSources and not rawget(gear,"itemSources"))
assert(not gear:GetItemSources(-1) and not rawget(gear,"itemSources"))
local visited, weak = {}, setmetatable({}, {__mode="k"})
for _,id in ipairs(ids) do
    for _,mode in ipairs({"mythic_plus","raid"}) do
        local record=gear:GetRecommendation(id,mode)
        for _,slot in pairs(record and record.gearSlots or {}) do
            for _,item in ipairs(slot.top3 or {}) do
                local rows=gear:GetItemSources(item.itemID)
                if rows then
                    assert(rows==gear:GetItemSources(item.itemID))
                    weak[rows]=true
                    visited[item.itemID]=rows[1].sourceName
                end
            end
        end
    end
end
collectgarbage("collect")
collectgarbage("collect")
local live=0
for _ in pairs(weak) do live=live+1 end
assert(live<=48 and not rawget(gear,"itemSources"))
local all=gear.itemSources
for id,name in pairs(visited) do assert(all[id][1].sourceName==name) end
for id,rows in pairs(all) do assert(gear:GetItemSources(id)==rows) end
assert(not gear:GetItemSources(-1))
print("PASS lazy item sources, bounded shared groups and legacy iteration",live)
