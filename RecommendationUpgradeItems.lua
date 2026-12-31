-- Parse complete item links, project ratings and own the bounded item cache.
local _, ns = ...
local R = ns.Recommendations
local C = R.C
local Item = C_Item

local equipSlots = {
    INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3},
    INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5}, INVTYPE_WAIST = {6}, INVTYPE_LEGS = {7},
    INVTYPE_FEET = {8}, INVTYPE_WRIST = {9}, INVTYPE_HAND = {10},
    INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14}, INVTYPE_CLOAK = {15},
    INVTYPE_WEAPON = {16, 17}, INVTYPE_WEAPONMAINHAND = {16}, INVTYPE_WEAPONOFFHAND = {17},
    INVTYPE_2HWEAPON = {16, 17}, INVTYPE_RANGED = {16}, INVTYPE_RANGEDRIGHT = {16},
    INVTYPE_SHIELD = {17}, INVTYPE_HOLDABLE = {17},
}
local itemKinds = {
    INVTYPE_NECK = "neck", INVTYPE_FINGER = "ring", INVTYPE_TRINKET = "trinket",
    INVTYPE_WEAPON = "onehand", INVTYPE_WEAPONMAINHAND = "onehand", INVTYPE_WEAPONOFFHAND = "onehand",
    INVTYPE_2HWEAPON = "twohand", INVTYPE_RANGED = "ranged", INVTYPE_RANGEDRIGHT = "ranged",
    INVTYPE_SHIELD = "shield", INVTYPE_HOLDABLE = "held",
}
local jewelryKinds = {neck = true, ring = true}
local statTokens = {
    crit = "ITEM_MOD_CRIT_RATING_SHORT", haste = "ITEM_MOD_HASTE_RATING_SHORT",
    mastery = "ITEM_MOD_MASTERY_RATING_SHORT", versatility = "ITEM_MOD_VERSATILITY",
}
local rankForBonus, trackCaps, ascendedNeckCaps = {}, {}, {}
-- The season table is ordered from Adventurer (1) to Myth (5), as in ns.UpgradeTier.
for tier, track in ipairs(ns.upgradeTracks) do
    trackCaps[track.levels[track.baseRanks or #track.ids]] = tier
    if track.baseRanks and track.baseRanks < #track.ids then
        ascendedNeckCaps[track.levels[#track.ids]] = tier
    end
    for rank, id in ipairs(track.ids) do
        rankForBonus[id] = {track = track, rank = rank}
    end
end

local items, storeItem = ns.NewGearItemCache()
local stale = {}
local catalyst = ns.upgradeCatalyst

local function IsReadableTable(value)
    return C.Safe(value) and type(value) == "table" and (not issecrettable or not issecrettable(value))
        and (not canaccesstable or canaccesstable(value))
end

local function ItemString(link)
    if C.Safe(link) and type(link) == "string" then
        -- The item cache is keyed by normalized item strings. Some providers
        -- supply these directly, so a hit needs no further pattern matching.
        if items[link] ~= nil then return link end
        return link:match("|H(item:[^|]+)|h") or link:match("^(item:[%d:%-]+)$")
    end
end

local function TrackFields(link)
    local fields = {}
    for field in (link:sub(6) .. ":"):gmatch("(.-):") do
        fields[#fields + 1] = field
    end
    local count = tonumber(fields[13]) or 0
    if count == 0 then return fields end
    if count < 0 or 13 + count > #fields then return end

    local entry, position, catalystBonus, crestTier
    for i = 14, 13 + count do
        local bonus = tonumber(fields[i])
        local found = rankForBonus[bonus]
        if found then
            if entry then return end
            entry, position = found, i
        end
        if bonus == catalyst.bonusID then catalystBonus = true end
        if bonus == 13835 then crestTier = 4 elseif bonus == 13836 then crestTier = 5 end
    end
    return fields, entry, position, catalystBonus, crestTier
end

local function UpgradeMatches(link, track, rank, info, itemLevel)
    local level = itemLevel or C.Number(Item.GetDetailedItemLevelInfo(link))
    if not level or level <= 0 then return end
    if level ~= track.levels[rank] then return false end
    info = info or Item.GetItemUpgradeInfo(link)
    if not IsReadableTable(info) then return end
    local current, maximum, reportedCap = C.Number(info.currentLevel), C.Number(info.maxLevel), C.Number(info.maxItemLevel)
    if not current or not maximum or not reportedCap then return end
    local baseRanks = track.baseRanks or #track.ids
    local baseCap = track.levels[baseRanks]
    -- Retail can return 0 for the cap, and Venomforged levels still display /6.
    return current == rank and maximum == baseRanks
        and (reportedCap == 0 or reportedCap == baseCap
            or (rank > baseRanks and reportedCap == track.levels[rank]))
end

local function MaxRankLink(fields, track, position)
    local capRank = track.baseRanks or #track.ids
    fields[position] = tostring(track.ids[capRank])
    local link = "item:" .. table.concat(fields, ":")
    local level = C.Number(Item.GetDetailedItemLevelInfo(link))
    if not level or level <= 0 then return end
    local cap = track.levels[capRank]
    if level == cap then return UpgradeMatches(link, track, capRank, nil, level) and link end

    -- Some links carry a separate item-level offset. Preserve the original bonuses
    -- and let the client verify the rank and level after adding the missing delta.
    if math.abs(cap - level) > 30 then return false end
    local count = tonumber(fields[13])
    table.insert(fields, 14 + count, tostring(1472 + cap - level))
    fields[13] = tostring(count + 1)
    link = "item:" .. table.concat(fields, ":")
    return UpgradeMatches(link, track, capRank) and link
end

local function RequestItem(itemID)
    R:RequestItem(itemID, "upgrade")
end

local function WithPlainRatings(link, modifiers, kind)
    local stats = Item.GetItemStats(link)
    if not IsReadableTable(stats) then return end
    if jewelryKinds[kind] and not next(stats) then return end
    local ratings = {}
    if next(modifiers) then ratings.base = {} end
    local found = false
    for key, token in pairs(statTokens) do
        local value = stats[token]
        if not C.Safe(value) or (value ~= nil and type(value) ~= "number") then return end
        if value and value > 0 then found = true end
        ratings[key] = (value or 0) + (modifiers[key] or 0)
        if ratings.base then ratings.base[key] = value or 0 end
    end
    if found then return ratings end
    if kind == "ring" then
        -- A ring can have stamina and special sockets but no base ratings.
        -- Require a readable stat before accepting zero, otherwise retry.
        local stamina = C.Number(stats.ITEM_MOD_STAMINA_SHORT)
        if stamina and stamina > 0 then return ratings end
        return
    end
    return false
end

-- Primary gems in the Archon data have no static secondary ratings.
local primaryGems = {[240983]=true,[240967]=true,[240969]=true,[240971]=true,[213743]=true}

local function ExtractModifiers(fields)
    local totals = {}
    for index = 2, math.min(6, #fields) do
        local id = tonumber(fields[index]) or 0
        if id ~= 0 then
            local catalog = index == 2 and ns.upgradeEnchants or ns.upgradeGems
            local stats = catalog[id]
            if stats then
                for key, amount in pairs(stats) do
                    totals[key] = (totals[key] or 0) + amount
                end
            elseif index == 2 or not primaryGems[id] then
                totals.unknown = true
            end
        end
        fields[index] = "0"
    end
    return totals
end

local function CanScoreRatings(link)
    local tooltipAPI, lineType = C_TooltipInfo, Enum and Enum.TooltipDataLineType
    if not (tooltipAPI and tooltipAPI.GetHyperlink and lineType) then return false end
    local data = tooltipAPI.GetHyperlink(link)
    if not IsReadableTable(data) or not IsReadableTable(data.lines) or #data.lines == 0 then return end
    for _, line in ipairs(data.lines) do
        if not IsReadableTable(line) then return end
        local kind = C.Number(line.type)
        if not kind or kind == lineType.ErrorLine then return end
        if kind == lineType.ItemSpellTriggerOnUse or kind == lineType.ItemSpellTriggerOnEquip
            or kind == lineType.ItemSpellTriggerOnProc then return false end
    end
    return true
end

-- A client-reported track can be valid even when its cap is outside our
-- projection table. Keep missing or unreadable progress distinct from no track.
local function JewelryHasTrack(item, info)
    if item.trackLevel then return true end
    if not Item.GetItemUpgradeInfo or not C.Safe(info) then return end
    if info == nil and not item.unknownTrack then return false end
    if not IsReadableTable(info) then return end
    local current, maximum = C.Number(info.currentLevel), C.Number(info.maxLevel)
    if current and maximum and current > 0 and maximum > 0 then return true end
    if current == 0 and maximum == 0 and not item.unknownTrack then return false end
end

-- Match maximum quality crafts to the cap for their tier. These offsets
-- classify the item only. Rating reads always use the actual crafted link.
local function CraftedJewelryTier(item, rarity, crestTier)
    local level = item.itemLevel
    local neck = item.kind == "neck"
    local cap = level + (neck and level == 337 and 4 or 3)
    local tier = trackCaps[cap] or (neck and ascendedNeckCaps[cap])
    local quality = C.CraftedQuality(item.id, item.link)
    if quality == 5 and tier then return tier, cap end

    -- A lower-quality craft can share a level with a different tier's max.
    if crestTier then return crestTier end
    if not quality or quality == 5 then return end
    local first = rarity == 4 and 3 or 1
    local last = rarity == 3 and 2 or #ns.upgradeTracks
    for tier = first, last do
        local track = ns.upgradeTracks[tier]
        local maxCraft = track.levels[(track.baseRanks or #track.ids) - 1]
        if level >= track.levels[1] and level <= maxCraft then return tier end
    end
end

local function ReadItem(link)
    if not (Item and Item.GetItemInfo and Item.GetItemInfoInstant and Item.GetDetailedItemLevelInfo) then return end
    local shared = ns.CachedGearFacts and ns.CachedGearFacts(link)
    local id, location, classID, subclass
    if shared and shared.classID and shared.subclass then
        id, location, classID, subclass = shared.id, shared.slot, shared.classID, shared.subclass
    else
        local _, ignored
        id, _, ignored, location, _, classID, subclass = Item.GetItemInfoInstant(link)
    end
    id, classID, subclass = C.Number(id), C.Number(classID), C.Number(subclass)
    if not (id and classID and subclass and C.Safe(location)) then return end
    local slots = location and equipSlots[location]
    if not slots or (classID ~= 4 and classID ~= 2) then return false end

    local name, _, rarity, _, requiredLevel, _, _, _, _, _, _, _, _, _, _, setID = Item.GetItemInfo(link)
    if not (C.Safe(name) and name) then RequestItem(id); return end
    local itemLevel = (shared and shared.level) or C.Number(Item.GetDetailedItemLevelInfo(link))
    if not C.Safe(setID) or not itemLevel or itemLevel <= 0 then return end
    if not shared and ns.RememberGearFacts then
        ns.RememberGearFacts(link, id, location, classID, subclass, itemLevel)
    end

    local kind = classID == 2 and subclass == 19 and "onehand" or itemKinds[location]
    local item = {
        id = id, slots = slots, classID = classID, subclass = subclass, itemLevel = itemLevel,
        kind = kind, setID = C.Number(setID) or 0,
        requiredLevel = C.Number(requiredLevel), link = link,
    }
    if Item.GetItemUniqueness then
        local category, limit = Item.GetItemUniqueness(link)
        if C.Safe(category) and C.Safe(limit) then
            item.limitCategory, item.limitMax = C.Number(category), C.Number(limit) or 0
        end
    end
    local _, entry, _, catalystBonus, crestTier = TrackFields(link)
    item.catalystBonus = catalystBonus
    local info = Item.GetItemUpgradeInfo and Item.GetItemUpgradeInfo(link)
    if entry and IsReadableTable(info) and UpgradeMatches(link, entry.track, entry.rank, info, itemLevel) then
        local track = entry.track
        local baseRanks = track.baseRanks or #track.ids
        item.trackLevel = track.levels[baseRanks]
    else
        local rank = IsReadableTable(info) and C.Number(info.currentLevel)
        item.unknownTrack = entry ~= nil or (rank and rank > 0)
        local craftedCap = itemLevel + 3
        if not jewelryKinds[kind] and not item.unknownTrack and trackCaps[craftedCap] and C.CraftedQuality(id, link) then
            item.trackLevel = craftedCap
        end
    end
    if jewelryKinds[kind] then
        item.hasTrack = JewelryHasTrack(item, info)
        if item.hasTrack == nil then
            ns.UpgradeItems.pendingReads = ns.UpgradeItems.pendingReads + 1
            return
        elseif item.hasTrack then
            item.trackTier = trackCaps[item.trackLevel] or (ns.UpgradeTier and ns.UpgradeTier(info))
            -- A client-confirmed track outside the projection table can still
            -- use the item's actual ratings. Never project a mismatched bonus.
            if not entry then item.unknownTrack = nil end
        else
            local tier, cap = CraftedJewelryTier(item, C.Number(rarity), crestTier)
            if tier then
                local track = ns.upgradeTracks[tier]
                item.hasTrack, item.trackTier = true, tier
                item.trackLevel = cap or track.levels[track.baseRanks or #track.ids]
            end
        end
    end
    return item
end

local function GetItem(link)
    if not link then return end
    local item = items[link]
    if item == nil or item == stale then
        item = ReadItem(link)
        if item ~= nil then storeItem(link, item) end
    end
    return item or nil
end

local function ReadRatings(item)
    if item.kind == "trinket" or item.unknownTrack or not Item.GetItemStats
        or (not item.trackLevel and not jewelryKinds[item.kind]) then return false end
    local fields, entry, position = TrackFields(item.link)
    if not fields then return false end
    local jewelry = jewelryKinds[item.kind]
    local modifiers = ExtractModifiers(fields)
    local ratingLink = "item:" .. table.concat(fields, ":")
    -- Jewelry effects never participate in the static score. The tooltip can
    -- still be loading when the item is moved from equipment to a bag.
    if not jewelry then
        local canScore = CanScoreRatings(ratingLink)
        if not canScore then return canScore end
    end

    -- Only validated rank bonuses can be projected. Crafts use actual ratings.
    if entry and entry.rank < (entry.track.baseRanks or #entry.track.ids) then
        ratingLink = MaxRankLink(fields, entry.track, position)
        if ratingLink == nil then return nil, true end
    end
    if not ratingLink then return false end
    local ratings = WithPlainRatings(ratingLink, modifiers, item.kind)
    -- Without a display scheduler, leave the next direct query free to retry.
    if jewelry and ratings == nil and R.RequestGearUpgradeDisplay then return nil, true end
    if ratings and modifiers.unknown then ratings.unknown = true end
    return ratings
end

local projectionAttempts = 3
local function GetRatings(item)
    if item.ratings ~= nil then return item.ratings or nil end
    -- Keep one unreadable projection from consuming all retries in one bag pass.
    -- After two retries, cache the verdict until a normal invalidation. Leave
    -- ratings unset so a later equipment refresh can recover without a reload.
    if item.projectionRetryAt and GetTime() < item.projectionRetryAt then
        if item.projectionMisses >= projectionAttempts then return end
    else
        local ratings, missingProjection = ReadRatings(item)
        if not missingProjection then
            item.projectionRetryAt, item.projectionMisses = nil, nil
            item.ratings = ratings
            if ratings ~= nil then return ratings or nil end
        else
            item.projectionMisses = (item.projectionMisses or 0) + 1
            item.projectionRetryAt = GetTime() + 0.15
            if item.projectionMisses >= projectionAttempts then return end
        end
    end
    if item.projectionRetryAt and R.RequestGearUpgradeDisplay then R:RequestGearUpgradeDisplay() end
    ns.UpgradeItems.pendingReads = ns.UpgradeItems.pendingReads + 1
end

ns.UpgradeItems = {
    pendingReads = 0,
    Get = GetItem, Ratings = GetRatings, Key = ItemString,
    IsReadableTable = IsReadableTable, Jewelry = jewelryKinds,
    Cached = function(key)
        local item = items[key]
        if item ~= stale then return item end
    end,
    -- Both hands share partners. Paired rings/trinkets share the first slot.
    BagGroup = function(key)
        local item = items[key]
        if item == false then return false end
        local slots
        if item and item ~= stale then
            slots = item.slots
        else
            local id, _, _, location = Item.GetItemInfoInstant(key)
            if not C.Number(id) or not C.Safe(location) or not location then return end
            slots = equipSlots[location]
        end
        if not slots then return false end
        return slots[1] == 17 and 16 or slots[1]
    end,
    Forget = function(key)
        if not key or items[key] == nil or items[key] == stale then return false end
        items[key] = stale
        return true
    end,
    Clear = function() items, storeItem = ns.NewGearItemCache() end,
}
