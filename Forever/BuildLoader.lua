-- Common metadata and compact 20-player recommendations. Class files register
-- strings only. Index only the classes currently in use.
local _, ns = ...
local packed = {}
ns.ForeverClassData = packed

-- @date samples metric, followed by "section slot values". Gear, Enchant and
-- Consumable contain score,id[,id] tuples. Alternate scores follow Gear order.
local function expand(build, field)
    local raw = build.raw:sub(build.first, build.last)
    setmetatable(build, nil)
    build.raw, build.first, build.last = nil, nil, nil
    local date, samples, metric = raw:match("^@(%S+) (%d+) (%S+)")
    build.date, build.samples, build.metric = date, tonumber(samples), metric
    for section, slot, values in raw:gmatch("\n(%a+) (%d+) ([^\n]+)") do
        local lists = build[section]
        if not lists then lists = {}; build[section] = lists end
        local rows = {}
        lists[tonumber(slot)] = rows
        if section == "DPS" or section == "USAGE" then
            for value in values:gmatch("%S+") do rows[#rows+1] = tonumber(value) end
        else
            for score, id, second in values:gmatch("([%d.]+),(%-?%d+),?(%-?%d*)") do
                local row = {tonumber(score), tonumber(id)}
                if second ~= "" then row[3] = tonumber(second) end
                rows[#rows+1] = row
            end
        end
    end
    return build[field]
end

-- Keep a dense array for #, ipairs and spec selection. Decode in place on
-- the first field read so callers and cached rankings share the same table.
local lazySpec = {__index=expand}
local function indexClass(raw)
    local builds, first = {}, 1
    repeat
        local boundary = raw:find("\n@", first, true)
        builds[#builds+1] = setmetatable({raw=raw, first=first, last=boundary or #raw}, lazySpec)
        first = boundary and boundary + 1
    until not first
    return builds
end

-- Pin the player separately. Inspecting the same class never evicts a visitor.
local player, recent, previous
function ns.GetForeverBuilds(class, isPlayer)
    if not packed[class] then return end
    if player and player.class == class then return player.builds end
    local entry
    if recent and recent.class == class then
        entry = recent
    elseif previous and previous.class == class then
        entry = previous
    else
        entry = {class=class, builds=indexClass(packed[class])}
    end
    if isPlayer then
        player = entry
        if entry == recent then recent, previous = previous, nil
        elseif entry == previous then previous = nil end
    elseif entry ~= recent then
        previous, recent = recent, entry
    end
    return entry.builds
end
