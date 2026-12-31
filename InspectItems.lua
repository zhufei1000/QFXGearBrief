-- Shared list data for the character and inspected unit. No frame lifecycle here.
local _, ns = ...
local GetItemUpgradeInfoAPI = C_Item.GetItemUpgradeInfo
local GetItemInfoAPI = C_Item.GetItemInfo
local GetItemSetInfoAPI = C_Item.GetItemSetInfo
local GetLootJournalItemSetItemsAPI = C_LootJournal and C_LootJournal.GetItemSetItems
local GetItemQualityColorAPI = C_Item and C_Item.GetItemQualityColor or GetItemQualityColor
local L = ns.L or {}
local Readable = ns.Readable

-- Equipment slots in display order.
local slots_retail = {
    { index = 1, name = HEADSLOT, },
    { index = 2, name = NECKSLOT, },
    { index = 3, name = SHOULDERSLOT, },
    { index = 15, name = BACKSLOT, },
    { index = 5, name = CHESTSLOT, },
    { index = 9, name = WRISTSLOT, },
    { index = 10, name = HANDSSLOT, },
    { index = 6, name = WAISTSLOT, },
    { index = 7, name = LEGSSLOT, },
    { index = 8, name = FEETSLOT, },
    { index = 11, name = FINGER0SLOT, },
    { index = 12, name = FINGER1SLOT, },
    { index = 13, name = TRINKET0SLOT, },
    { index = 14, name = TRINKET1SLOT, },
    { index = 16, name = MAINHANDSLOT, },
    { index = 17, name = SECONDARYHANDSLOT, },

}

local slots_classic = {unpack(slots_retail)}
slots_classic[#slots_classic + 1] = {index = 18, name = RANGEDSLOT}

local slots_wotlk = {unpack(slots_classic)}
slots_wotlk[#slots_wotlk + 1] = {index = 4, name = SHIRTSLOT}
slots_wotlk[#slots_wotlk + 1] = {index = 19, name = TABARDSLOT}

local slots = slots_retail
if ns.Forever then
    if ns.HasRangedSlot then slots = slots_classic end
elseif WOW_PROJECT_WRATH_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_WRATH_CLASSIC then
    slots = slots_wotlk
elseif WOW_PROJECT_CLASSIC and WOW_PROJECT_ID == WOW_PROJECT_CLASSIC then
    slots = slots_classic
end

local UPGRADE_TEXT_COLOR = "|cffffd200"
local function HexColorCode(r, g, b)
    return format("|cff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

-- Ordinary prefix colors are independent of the shared item-level palette.
local listColors = {}
for tier, rgb in ipairs({"ffffff", "1eff00", "0070dd", "a335ee", "ff7d00"}) do
    local r, g, b = rgb:match("^(..)(..)(..)$")
    listColors[tier] = {code = "|cff" .. rgb, r = tonumber(r, 16) / 255,
        g = tonumber(g, 16) / 255, b = tonumber(b, 16) / 255}
end
listColors[0] = listColors[1]

local function QualityStyle(quality)
    quality = Readable(quality)
    if (type(quality) == "number" and GetItemQualityColorAPI) then
        local ok, r, g, b = pcall(GetItemQualityColorAPI, quality)
        r, g, b = Readable(r), Readable(g), Readable(b)
        if (ok and type(r) == "number" and type(g) == "number" and type(b) == "number") then
            return {r = r, g = g, b = b, code = HexColorCode(r, g, b)}
        end
    end
    return {r = 1, g = 1, b = 1, code = "|cffffffff"}
end

local function FormatUpgradePrefix(text, link, color)
    return format("%s[%s]|r %s", color, text, link)
end

local function BuildInspectItemText(link, name, quality)
    if ns.Forever then return Readable(link) or name or "", true, QualityStyle(quality) end
    if (issecretvalue and issecretvalue(link)) or not link then return name or "", false, QualityStyle(quality) end

    local crafting = C_TradeSkillUI
    local crafted = crafting and crafting.GetItemCraftedQualityInfo and crafting.GetItemCraftedQualityInfo(link)
    crafted = Readable(crafted)
    if type(crafted) ~= "table" or (issecrettable and issecrettable(crafted)) then crafted = nil end
    local craftedQuality = crafted and Readable(crafted.quality)
    if (not craftedQuality and crafting and crafting.GetItemCraftedQualityByItemInfo) then
        craftedQuality = crafting.GetItemCraftedQualityByItemInfo(link)
    end
    if (issecretvalue and issecretvalue(craftedQuality)) then craftedQuality = nil end
    if (type(craftedQuality) == "number" and craftedQuality > 0 and craftedQuality <= 5) then
        local atlas = crafted and (Readable(crafted.iconChat) or Readable(crafted.iconSmall) or Readable(crafted.icon))
            or ("Professions-ChatIcon-Quality-Tier" .. craftedQuality)
        local qualityIcon = format("|A:%s:14:14|a", atlas)
        local displayLink = link:gsub("|A:Professions%-ChatIcon%-Quality%-Tier%d+:[^|]*|a", "")
        local hue = ns.TrackHue(link)
        local color = hue == ns.VenomHue and hue.code or UPGRADE_TEXT_COLOR
        local label = format("%s %s", L.CraftedEquipment or "Crafted", qualityIcon)
        return FormatUpgradePrefix(label, displayLink, color), true, hue
    end

    local info = GetItemUpgradeInfoAPI and GetItemUpgradeInfoAPI(link)
    info = Readable(info)
    if type(info) ~= "table" or (issecrettable and issecrettable(info)) then info = nil end
    local hue = ns.TrackHue(link, info)
    local track = info and Readable(info.trackString)
    if (not track or track == "") then
        local label = hue == ns.VenomHue and (L.VenomforgedEquipment or "Ascendant Venomforged")
            or (L.NoUpgradeTrack or "No upgrade track")
        local color = hue == ns.VenomHue and hue.code or UPGRADE_TEXT_COLOR
        return FormatUpgradePrefix(label, link, color), info ~= nil and track == "", hue
    end
    local current, maximum = Readable(info.currentLevel), Readable(info.maxLevel)
    local label = track
    if (current ~= nil and maximum ~= nil) then
        label = format("%s %d/%d", track, current, maximum)
    end
    local tier = maximum ~= 0 and ns.UpgradeTier(info)
    local style = listColors[tier] or QualityStyle(quality)
    local prefixColor = hue == ns.VenomHue and hue.code or style.code
    return FormatUpgradePrefix(label, link, prefixColor), true, hue
end

local function SafeGetItemSetID(entry)
    if entry.setID ~= nil then return entry.setID end
    local ok, name, _, _, _, _, _, _, _, _, _, _, _, _, _, _, setID = pcall(GetItemInfoAPI, entry.link)
    setID = Readable(setID)
    if ok and Readable(name) then
        entry.setID = type(setID) == "number" and setID > 0 and setID or false
        return entry.setID
    end
end

local function SafeGetItemSetName(setID)
    if (not setID) then return end
    local ok, name = pcall(GetItemSetInfoAPI, setID)
    if (ok and type(name) == "string" and name ~= "") then
        return name
    end
end

local setPieceCounts = {}
local function GetItemSetMaxPieces(setID, equippedCount)
    local maxPieces = equippedCount or 0
    if (not setID) then
        return maxPieces
    end

    local count = setPieceCounts[setID]
    if count then return max(maxPieces, count) end
    local ok, items = pcall(GetLootJournalItemSetItemsAPI, setID)
    if (not ok or type(items) ~= "table") then
        return maxPieces
    end

    local invTypes, invTypeCount = {}, 0
    local itemIDs, itemIDCount = {}, 0
    for _, item in ipairs(items) do
        local invType = item and item.invType
        local itemID = item and Readable(item.itemID)
        if type(itemID) == "number" and itemID > 0 and not itemIDs[itemID] then
            itemIDs[itemID] = true
            itemIDCount = itemIDCount + 1
        end
        if (invType and not invTypes[invType]) then
            invTypes[invType] = true
            invTypeCount = invTypeCount + 1
        end
    end
    local total = invTypeCount > 0 and invTypeCount or itemIDCount
    if total > 0 then setPieceCounts[setID] = total end
    return max(maxPieces, total)
end

local function GetUnitItemSetSummary(slotCache)
    local sets = {}
    for _, slot in ipairs(slots) do
        local info = slotCache and slotCache[slot.index]
        local level, link = info and info.level, info and info.link
        if (link and level and level > 0) then
            local setID = SafeGetItemSetID(info)
            if (setID) then
                local setInfo = sets[setID]
                if (not setInfo) then
                    setInfo = { id = setID, count = 0 }
                    sets[setID] = setInfo
                end
                setInfo.count = setInfo.count + 1
            end
        end
    end

    local best
    for _, setInfo in pairs(sets) do
        if (not best or setInfo.count > best.count) then
            best = setInfo
        end
    end
    if (not best) then return end

    local name = SafeGetItemSetName(best.id)
    if (not name) then return end

    return name, best.count, GetItemSetMaxPieces(best.id, best.count)
end

ns.InspectItems = {
    Slots = slots,
    QualityStyle = QualityStyle,
    Format = BuildInspectItemText,
    SetSummary = GetUnitItemSetSummary,
}
