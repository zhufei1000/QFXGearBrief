
--------------
-- 配置面板 --
--------------

local LibEvent = LibStub:GetLibrary("LibEvent.7000")

local VERSION = 3.0

local addon, ns = ...

local L = ns.L or {}

local DefaultDB = {
    version = VERSION,                    --配置的版本號
    EnableItemLevel  = true,              --物品等級
      ShowColoredItemLevelString = false, --裝等文字隨物品品質
    EnableSlotText = true,
        EnableItemLevelAltEquipment = true,
        EnableItemLevelGuildNews = true,
        EnableItemLevelOther = true,
    ShowInspectAngularBorder = false,     --觀察面板直角邊框
    ShowInspectColoredLabel = true,       --觀察面板高亮橙裝武器標簽
    ShowCharacterItemSheet = true,        --顯示玩家自己裝備列表
    ShowInspectItemSheet = true,          --顯示观察对象装备列表 --20190318Added
        ShowOwnFrameWhenInspecting = false,   --觀察同時顯示自己裝備列表
        ShowItemStats = false,                --顯示裝備屬性統計
        ShowUpgradeInfo = true,               --顯示升級路徑信息
        ShowInspectItemSetSummary = true,     --顯示套裝摘要
    ShowGearDurability = true,            --裝備耐久度顯示
    GearDurabilityAnchorPoint = "BOTTOM", --裝備耐久度位置
    ShowPluginGreenState = false,         --裝備綠字屬性前綴顯示
    EnableUpgradeProgress = true,
    EnableEnchants = true,
    EnableGems = true,
    EnableGearLists = true,
    PaperDollLevelPoint = "DEFAULT",
    CharacterListLevel = true,
}

ns.LevelLocations = {
    "PaperDoll", "Inspect", "Bag", "Bank", "GuildBank", "Merchant", "Trade", "Loot", "Auction", "Chat",
}
for _, location in ipairs(ns.LevelLocations) do
    DefaultDB["EnableItemLevel" .. location] = location ~= "Chat"
end
local slotLocations = ns.DisplayStyles.SlotLocations
for _, kind in ipairs(slotLocations) do DefaultDB["EnableSlotText" .. kind] = true end

-- Preserve the previous visible categories without coupling future changes to item levels.
local function seedSlotText(db)
    local other = db.ShowItemSlotString ~= false
    local bag = db.ShowBagSlotString
    if bag == nil then bag = other end
    local any = bag or other
    if db.EnableSlotText == nil then db.EnableSlotText = any and db.EnableItemLevel ~= false end
    for _, kind in ipairs(slotLocations) do
        local key = "EnableSlotText" .. kind
        if db[key] == nil then
            local selected = other
            if kind == "Bag" then selected = bag end
            db[key] = (not any or selected) and db["EnableItemLevel" .. kind] ~= false
        end
    end
end

DefaultDB.ItemLevelAnchorPoint = "TOP"
DefaultDB.ItemLevelFontSize = 12
DefaultDB.EnableMouseItemLevel = false
DefaultDB.EnableMouseSpecialization = true
DefaultDB.EnableMouseWeaponLevel = true

DefaultDB.PaperDollItemLevelOutsideString = true
DefaultDB.PaperDollOutsideTrack = true
DefaultDB.PaperDollEnchant = true
DefaultDB.PaperDollSockets = true
DefaultDB.InspectNameFont = "default"
DefaultDB.InspectItemFont = "default"
for key, value in pairs(ns.DisplayStyles and ns.DisplayStyles.Defaults or {}) do
    DefaultDB[key] = value
end

-- Seed each new location only once. Keep old preferences available for rollback.
local splitSettings = {
    CharacterListGems = "ShowGemAndEnchant", InspectListGems = "ShowGemAndEnchant",
    CharacterListEnchants = "ShowGemAndEnchant", InspectListEnchants = "ShowGemAndEnchant",
    InspectListTrack = "ShowUpgradeInfo", InspectListLevel = "EnableItemLevelInspect",
}
for key in pairs(splitSettings) do DefaultDB[key] = true end

local RemovedDBKeys = { "ShowItemBorder" }
local settingEvents = {
    ShowCharacterItemSheet = "SIDEBAR_DISPLAY_CHANGED",
    ShowInspectItemSheet = "SIDEBAR_DISPLAY_CHANGED",
    ShowOwnFrameWhenInspecting = "SIDEBAR_DISPLAY_CHANGED",
    ShowItemStats = "SIDEBAR_DISPLAY_CHANGED",
    ShowUpgradeInfo = "SIDEBAR_DISPLAY_CHANGED",
    ShowInspectItemSetSummary = "SIDEBAR_DISPLAY_CHANGED",
    CharacterListLevel = "SIDEBAR_DISPLAY_CHANGED",
    EnableGearLists = "SIDEBAR_DISPLAY_CHANGED",
    PaperDollLevelPoint = "ITEMLEVEL_DISPLAY_CHANGED",
    ShowInspectAngularBorder = "SIDEBAR_DISPLAY_CHANGED",
    ShowInspectColoredLabel = "SIDEBAR_DISPLAY_CHANGED",
    PaperDollOutsideTrack = "ITEMLEVEL_DISPLAY_CHANGED",
    PaperDollEnchant = "ITEMLEVEL_DISPLAY_CHANGED",
    PaperDollSockets = "ITEMLEVEL_DISPLAY_CHANGED",
    EnableMouseItemLevel = "MOUSE_INSPECT_CHANGED",
    PaperDollItemLevelOutsideString = "ITEMLEVEL_DISPLAY_CHANGED",
    InspectNameFont = "INSPECT_FONTS_CHANGED",
    InspectItemFont = "INSPECT_FONTS_CHANGED",
    ItemLevelAnchorPoint = "ITEMLEVEL_DISPLAY_CHANGED",
    ItemLevelFontSize = "ITEMLEVEL_DISPLAY_CHANGED",
    ShowColoredItemLevelString = "ITEMLEVEL_DISPLAY_CHANGED",
    ShowGearDurability = "GEAR_DURABILITY_DISPLAY_CHANGED",
    ShowPluginGreenState = "INSPECT_GREEN_STATE_CHANGED",
}

for key in pairs(splitSettings) do settingEvents[key] = "SIDEBAR_DISPLAY_CHANGED" end
local featureMasters = {EnableUpgradeProgress = true, EnableEnchants = true, EnableGems = true}

function ns.GetSetting(key)
    if ns.FixedSettings and ns.FixedSettings[key] ~= nil then return ns.FixedSettings[key] end
    -- Migration already runs on ADDON_LOADED / VARIABLES_LOADED and before the
    -- first write. Do not rescan both legacy tables on every control refresh.
    if type(QFXGearBriefDB) ~= "table" and ns.MigrateLegacyDatabases then ns.MigrateLegacyDatabases() end
    local db = QFXGearBriefDB
    if db and db[key] ~= nil then return db[key] end
    return DefaultDB[key]
end

function ns.SetSetting(key, value)
    if ns.FixedSettings and ns.FixedSettings[key] ~= nil then return false end
    if type(QFXGearBriefDB) ~= "table" then
        if ns.MigrateLegacyDatabases then ns.MigrateLegacyDatabases() end
        if type(QFXGearBriefDB) ~= "table" then QFXGearBriefDB = {} end
    end
    if QFXGearBriefDB[key] == value then return end
    QFXGearBriefDB[key] = value
    if ns.RefreshSettings then ns.RefreshSettings() end
    if featureMasters[key] then
        LibEvent:trigger("ITEMLEVEL_DISPLAY_CHANGED", key)
        LibEvent:trigger("SIDEBAR_DISPLAY_CHANGED", key)
        return
    end
    local event = ns.DisplayStyles and ns.DisplayStyles.KeyEvent[key]
    if not event then
        event = (key:match("^EnableItemLevel") or key:match("^EnableSlotText")) and "ITEMLEVEL_DISPLAY_CHANGED" or settingEvents[key]
    end
    if event then LibEvent:trigger(event, key) end
    if key == "GearDurabilityAnchorPoint" then LibEvent:trigger("ANCHOR_POINT_CHANGED", key, value) end
end

local frame = CreateFrame("Frame", nil, UIParent)
frame:Hide()
local displayName = "QFX GearBrief"
frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
frame.title:SetPoint("TOPLEFT", 18, -16)
frame.title:SetText(displayName)
frame.name = displayName
ns.SettingsFrame = frame

-- Restoring UIParent must never open a window automatically.
frame:HookScript("OnShow", function()
    if frame.launcher then return end
    frame.launcher = ns.QFXWidgets:WideButton(frame, L.OpenSettings, -52, function()
        ns.OpenNativeSettings()
    end)
end)

LibEvent:attachEvent("VARIABLES_LOADED", function()
    if ns.MigrateLegacyDatabases then ns.MigrateLegacyDatabases() end
    if type(QFXGearBriefDB) ~= "table" then
        QFXGearBriefDB = {}
    end
    local version = tonumber(QFXGearBriefDB.version)
    if not version or version < VERSION then QFXGearBriefDB.version = VERSION end
    for key, previous in pairs(splitSettings) do
        if QFXGearBriefDB[key] == nil then QFXGearBriefDB[key] = QFXGearBriefDB[previous] end
    end
    seedSlotText(QFXGearBriefDB)
    for k, v in pairs(DefaultDB) do
        if QFXGearBriefDB[k] == nil then QFXGearBriefDB[k] = v end
    end
    QFXGearBriefDB.ShowCorruptedMark = nil
    QFXGearBriefDB.EnchantParts = nil
    for _, key in ipairs(RemovedDBKeys) do
        QFXGearBriefDB[key] = nil
    end
end)

if InterfaceOptions_AddCategory then -- ui-lint: allow qfx/foreign-options-framework
    InterfaceOptions_AddCategory(frame) -- ui-lint: allow qfx/foreign-options-framework
elseif Settings then
    local category = Settings.RegisterCanvasLayoutCategory(frame, displayName)
    frame.category = category
    Settings.RegisterAddOnCategory(category)
end

local function HandleGearBriefCommand(msg, editbox)
    local command, argument = (msg or ""):match("^%s*(%S+)%s*(.-)%s*$")
    local recommendations = ns.Recommendations
    if command == "threshold" and recommendations and recommendations.GetUpgradeTolerance then
        if argument ~= "" and not recommendations:SetUpgradeTolerance(tonumber(argument)) then
            print(recommendations.L.upgradeToleranceHelp)
        else
            if ns.RefreshSettings then ns.RefreshSettings() end
            print(recommendations.L.upgradeToleranceStatus:format(recommendations:GetUpgradeTolerance()))
        end
        return
    end
    if command == "manager" and ns.TryOpenManager() then return end
    ns.OpenNativeSettings(command)
end

SlashCmdList.QFXGearBrief = HandleGearBriefCommand
-- Legacy command-table alias for integrations and saved macros.
SlashCmdList.InspectForEllesmereUI = HandleGearBriefCommand
SLASH_QFXGearBrief1 = "/gearbrief"
SLASH_QFXGearBrief2 = "/qfxgearbrief"
SLASH_QFXGearBrief3 = "/ifeui"
SLASH_QFXGearBrief4 = "/inspectforellesmereui"
