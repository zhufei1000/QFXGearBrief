-- Resolve text position and font size for each icon overlay independently.
-- Missing, "DEFAULT", and out-of-range values fall back to the general style.
local addon, ns = ...

local S = {}
ns.DisplayStyles = S

local points = {
    TOPLEFT = true, TOP = true, TOPRIGHT = true,
    LEFT = true, CENTER = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}
local defaultDurabilitySize = (GetLocale and GetLocale():sub(1, 2) == "zh") and 11 or 9

S.Points = points
S.Locations = {
    "PaperDoll", "Inspect", "Bag", "Bank", "GuildBank", "Merchant",
    "Trade", "Loot", "Auction", "AltEquipment", "Other",
}
S.SlotLocations = {
    "Bag", "Bank", "GuildBank", "Merchant", "Trade", "Loot",
    "Auction", "AltEquipment", "Other",
}

local specs = {
    ItemLevel = {defaultAnchor = "TOP", defaultSize = 12},
    SlotText = {defaultAnchor = "BOTTOMLEFT", defaultSize = 10},
    Progress = {defaultAnchor = "AUTO"},
    Durability = {defaultAnchor = "BOTTOM", defaultSize = defaultDurabilitySize},
}

local function raw(key)
    local db = QFXGearBriefDB
    return db and db[key]
end

local function sizeValue(value)
    value = tonumber(value)
    if not value then return end
    return math.max(8, math.min(20, value))
end

local function validValue(kind, property, value)
    if property == "anchor" then
        return points[value] == true or (kind == "Progress" and value == "AUTO")
    end
    return sizeValue(value) ~= nil
end

function S.SettingKey(kind, property, location)
    if kind == "ItemLevel" then
        if location == "PaperDoll" then
            return property == "anchor" and "PaperDollLevelPoint" or "PaperDollLevelFontSize"
        end
        return "ItemLevel" .. (property == "anchor" and "AnchorPoint" or "FontSize") .. (location or "")
    elseif kind == "SlotText" then
        return "SlotText" .. (property == "anchor" and "AnchorPoint" or "FontSize") .. (location or "")
    elseif kind == "Progress" then
        return "Progress" .. (property == "anchor" and "AnchorPoint" or "FontSize")
    elseif kind == "Durability" then
        return property == "anchor" and "GearDurabilityAnchorPoint" or "GearDurabilityFontSize"
    end
end

function S.Anchor(kind, location)
    local spec = specs[kind]
    if not spec then return "TOP" end
    if location then
        local value = raw(S.SettingKey(kind, "anchor", location))
        if validValue(kind, "anchor", value) then return value end
    end
    local value = raw(S.SettingKey(kind, "anchor"))
    if validValue(kind, "anchor", value) then return value end
    return spec.defaultAnchor
end

function S.FontSize(kind, location, inherited)
    local spec = specs[kind]
    if not spec then return inherited end
    if location then
        local value = sizeValue(raw(S.SettingKey(kind, "size", location)))
        if value then return value end
    end
    local value = sizeValue(raw(S.SettingKey(kind, "size")))
    if value then return value end
    if spec.defaultSize then return spec.defaultSize end
    return inherited
end

-- Options uses this table to seed dropdowns and route changed settings to the
-- existing display refresh triggers without coupling them to GearLevels.
S.Defaults = {UpgradeArrowPoint = "AUTO", UpgradeArrowSize = 22, UpgradeArrowLevel = 1}
S.KeyEvent = {}
for key in pairs(S.Defaults) do S.KeyEvent[key] = "UPGRADE_ARROW_STYLE_CHANGED" end

S.Defaults.SlotTextColor = "ffffff"
S.KeyEvent.SlotTextColor = "SLOT_TEXT_COLOR_CHANGED"
S.Defaults.SlotTextOutline = "NONE"
S.KeyEvent.SlotTextOutline = "SLOT_TEXT_OUTLINE_CHANGED"

function S.SlotColor()
    local color = raw("SlotTextColor")
    if type(color) ~= "string" or not color:match("^%x%x%x%x%x%x$") then color = S.Defaults.SlotTextColor end
    return tonumber(color:sub(1,2),16)/255, tonumber(color:sub(3,4),16)/255, tonumber(color:sub(5,6),16)/255
end

-- Slot names use no outline by default; item levels keep their own outline.
function S.SlotOutline()
    local value = raw("SlotTextOutline")
    if value == "THIN" then return "OUTLINE" end
    if value == "THICK" then return "THICKOUTLINE" end
    return nil
end

S.ArrowRanges = {UpgradeArrowSize = {12, 32}, UpgradeArrowLevel = {1, 5}}
function S.ArrowValue(key)
    local value = raw(key)
    if key == "UpgradeArrowPoint" then return points[value] and value or "AUTO" end
    local range = S.ArrowRanges[key]
    value = tonumber(value) or S.Defaults[key]
    return math.max(range[1], math.min(range[2], math.floor(value + 0.5)))
end

local scopesByKey = {}
for _, kind in ipairs({"ItemLevel", "SlotText", "Progress", "Durability"}) do
    local spec = specs[kind]
    local scopes = {false}
    if kind == "ItemLevel" then
        for _, location in ipairs(S.Locations) do scopes[#scopes + 1] = location end
    elseif kind == "SlotText" then
        for _, location in ipairs(S.SlotLocations) do scopes[#scopes + 1] = location end
    end
    for _, location in ipairs(scopes) do
        local scope = location or nil
        local anchorKey = S.SettingKey(kind, "anchor", scope)
        local sizeKey = S.SettingKey(kind, "size", scope)
        local target = kind == "Progress" and "PaperDoll" or scope
        if target then scopesByKey[anchorKey], scopesByKey[sizeKey] = target, target end
        if not S.Defaults[anchorKey] then
            S.Defaults[anchorKey] = kind == "Progress" and "AUTO" or (scope and kind ~= "Durability" and "DEFAULT" or spec.defaultAnchor)
            if anchorKey ~= "GearDurabilityAnchorPoint" then
                S.KeyEvent[anchorKey] = kind == "Durability" and "GEAR_DURABILITY_DISPLAY_CHANGED" or "ITEMLEVEL_DISPLAY_CHANGED"
            end
        end
        if not S.Defaults[sizeKey] then
            S.Defaults[sizeKey] = kind == "Progress" and "DEFAULT" or (scope and "DEFAULT" or spec.defaultSize)
            S.KeyEvent[sizeKey] = kind == "Durability" and "GEAR_DURABILITY_DISPLAY_CHANGED" or "ITEMLEVEL_DISPLAY_CHANGED"
        end
    end
end

-- A nil scope is a shared default. Never infer a bag refresh from an unrelated
-- per-window font, anchor or visibility change.
function S.Scope(key)
    if not key then return end
    if key:match("^PaperDoll") or key == "EnableUpgradeProgress" or key == "EnableGems"
        or key == "EnableEnchants" then return "PaperDoll" end
    return scopesByKey[key] or key:match("^EnableItemLevel(.+)$") or key:match("^EnableSlotText(.+)$")
end

function S.IsItemLevelSetting(key)
    if type(key) ~= "string" then return false end
    return key:match("^ItemLevelAnchorPoint") ~= nil or key:match("^ItemLevelFontSize") ~= nil
        or key:match("^SlotTextAnchorPoint") ~= nil or key:match("^SlotTextFontSize") ~= nil
        or key:match("^ProgressAnchorPoint") ~= nil or key:match("^ProgressFontSize") ~= nil
        or key:match("^PaperDollLevelPoint$") ~= nil or key:match("^PaperDollLevelFontSize$") ~= nil
end
