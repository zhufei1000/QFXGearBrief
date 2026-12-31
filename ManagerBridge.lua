------------------------------------------------------------------
-- QFX 插件管理中心桥：设置定义导出与入口接管
------------------------------------------------------------------

local addon, ns = ...

local function Manager()
    local api = rawget(_G, "QFXAddonManagerAPI")
    if api and type(api.OpenAddonSettings) == "function" then return api end
    return nil
end

function ns.TryOpenManager(key)
    local manager = Manager()
    if not manager then return false end
    -- Prefer the new registration key; older manager builds only know the
    -- legacy key, so fall back to it instead of making settings unreachable.
    local ok, opened = pcall(manager.OpenAddonSettings, "QFXGearBrief", key)
    if ok and opened then return true end
    local legacyOk, legacyOpened = pcall(manager.OpenAddonSettings, "InspectForEllesmereUI", key)
    return legacyOk and legacyOpened == true
end

-- 管理中心适配器通过此表读取设置定义。
_G.QFXGearBriefManagerAPI = ns
-- Compatibility alias for earlier manager adapters; new adapters should use
-- QFXGearBriefManagerAPI.
_G.InspectForEllesmereUIManagerAPI = ns

local L = ns.L or {}

local function Text(en, cn, tw)
    local locale = GetLocale and GetLocale() or "enUS"
    return locale == "zhCN" and cn or locale == "zhTW" and tw or en
end

local function Get(key)
    return ns.GetSetting(key)
end

local function Set(key, value)
    ns.SetSetting(key, value)
end

local AnchorOptions
local function GetAnchorOptions()
    if AnchorOptions then return AnchorOptions end
    AnchorOptions = {}
    for _, pair in ipairs({
        { "TOPLEFT", "Top left", "左上", "左上" },
        { "TOP", "Top", "上", "上" },
        { "TOPRIGHT", "Top right", "右上", "右上" },
        { "LEFT", "Left", "左", "左" },
        { "CENTER", "Center", "居中", "居中" },
        { "RIGHT", "Right", "右", "右" },
        { "BOTTOMLEFT", "Bottom left", "左下", "左下" },
        { "BOTTOM", "Bottom", "下", "下" },
        { "BOTTOMRIGHT", "Bottom right", "右下", "右下" },
    }) do
        AnchorOptions[#AnchorOptions + 1] = { value = pair[1], text = Text(pair[2], pair[3], pair[4]) }
    end
    return AnchorOptions
end
ns.GetAnchorOptions = GetAnchorOptions

local definition

function ns.GetSettingsDefinition(context)
    if definition then return definition end
    local function section(page, en, cn, tw)
        return page:NewSection(Text(en, cn, tw))
    end
    local locationLabels = {
        EnableItemLevelOther = L.Other,
        EnableItemLevelAltEquipment = L.AltEquipment,
        EnableItemLevelGuildNews = L.GuildNews,
    }
    local function check(s, key, tip, options)
        local label = locationLabels[key] or L[key]
        s:Check(label or key, function() return Get(key) end,
            function(on) Set(key, on) end, tip, options)
    end
    local function settingDropdown(s, label, key, choices, tip, options)
        s:Dropdown(label, function() return Get(key) end,
            function(value) Set(key, value) end, choices, nil, nil,
            options and {getEnabled = options.getEnabled, note = tip} or nil)
    end
    local function dropdown(s, key, choices, tip, options)
        settingDropdown(s, L[key] or key, key, choices, tip, options)
    end
    local function requires(key, extra)
        return {getEnabled = function() return Get(key) == true and (not extra or extra()) end}
    end
    local level = requires("EnableItemLevel")
    local lists = requires("EnableGearLists")
    local inspected = requires("EnableGearLists", function() return Get("ShowInspectItemSheet") end)
    local mouse = requires("EnableItemLevel", function() return Get("EnableMouseItemLevel") end)
    local sizes = {}
    for size = 8, 20 do sizes[#sizes+1] = {value = size, text = tostring(size)} end
    local anchors = {{value = "DEFAULT", text = Text("Use default", "跟随通用", "跟隨通用")}}
    for _, entry in ipairs(GetAnchorOptions()) do anchors[#anchors+1] = entry end
    local sizeOverrides = {{value = "DEFAULT", text = L.FollowDefault}}
    for _, entry in ipairs(sizes) do sizeOverrides[#sizeOverrides+1] = entry end
    local progressAnchors = {{value = "AUTO", text = L.AutoPosition}}
    for _, entry in ipairs(GetAnchorOptions()) do progressAnchors[#progressAnchors+1] = entry end
    local progressSizes = {{value = "DEFAULT", text = L.FollowLevelFontSize}}
    for _, entry in ipairs(sizes) do progressSizes[#progressSizes+1] = entry end

    local function styleLabel(locationKey, font)
        local name = locationLabels["EnableItemLevel" .. locationKey] or L["EnableItemLevel" .. locationKey]
            or L[locationKey] or locationKey
        local pattern = font and L.StyleFontSizeFormat or L.StyleAnchorFormat
        return (pattern or (font and "%s font size" or "%s position")):format(name)
    end
    local function styleControls(s, location, enabled)
        settingDropdown(s, styleLabel(location, false),
            ns.DisplayStyles.SettingKey("ItemLevel", "anchor", location), anchors, nil, enabled)
        settingDropdown(s, styleLabel(location, true),
            ns.DisplayStyles.SettingKey("ItemLevel", "size", location), sizeOverrides, nil, enabled)
    end
    local function slotStyleControls(s, location, enabled)
        local name = locationLabels["EnableItemLevel" .. location] or L["EnableItemLevel" .. location]
            or L["EnableSlotText" .. location] or location
        settingDropdown(s, (L.StyleAnchorFormat or "%s position"):format(name),
            ns.DisplayStyles.SettingKey("SlotText", "anchor", location), anchors, nil, enabled)
        settingDropdown(s, (L.StyleFontSizeFormat or "%s font size"):format(name),
            ns.DisplayStyles.SettingKey("SlotText", "size", location), sizeOverrides, nil, enabled)
    end

    local tabs = {}
    local function tab(key, title, master, build)
        if ns.Forever and (key == "slots" or key == "progress" or key == "gems") then return end
        tabs[#tabs+1] = {key = key, title = title, master = master, build = build}
    end
    tab("quick", Text("General", "常用", "常用"), nil, function(page)
        local s = section(page, "Display switches", "显示总开关", "顯示總開關")
        for _, feature in ipairs(tabs) do
            if feature.master then check(s, feature.master, nil, {destination = feature.key}) end
        end
        page:AddSection(s)
    end)
    tab("itemlevel", Text("Item levels", "装等", "裝等"), "EnableItemLevel", function(page)
        local s = section(page, "Default icon style", "图标通用样式", "圖示通用樣式")
        dropdown(s, "ItemLevelAnchorPoint", GetAnchorOptions(), nil, level)
        dropdown(s, "ItemLevelFontSize", sizes, nil, level)
        if not ns.Forever then
            s:Dropdown(L.ShowColoredItemLevelString or "ShowColoredItemLevelString", function()
                return Get("ShowColoredItemLevelString") and "QUALITY" or "TRACK"
            end, function(value) Set("ShowColoredItemLevelString", value == "QUALITY") end,
                {{value="QUALITY", text=L.ColorByQuality}, {value="TRACK", text=L.ColorByTrack}},
                nil, nil, {getEnabled=level.getEnabled, note=L.ItemLevelTrackColorTip})
        end
        page:AddSection(s)

        s = section(page, "Character and inspect icons", "角色与观察装备栏", "角色與觀察裝備欄")
        check(s, "EnableItemLevelPaperDoll", nil, level)
        check(s, "PaperDollItemLevelOutsideString", L.PaperDollOutsideTip,
            requires("EnableItemLevel", function() return Get("EnableItemLevelPaperDoll") end))
        check(s, "EnableItemLevelInspect", L.InspectLevelTip, level)
        page:AddSection(s)

        s = section(page, "Character and inspect text styles", "角色与观察文字样式", "角色與觀察文字樣式")
        local paperEnabled = requires("EnableItemLevel", function() return Get("EnableItemLevelPaperDoll") end)
        local inspectEnabled = requires("EnableItemLevel", function() return Get("EnableItemLevelInspect") end)
        dropdown(s, "PaperDollLevelPoint", anchors, L.LevelStyleTip, paperEnabled)
        dropdown(s, "PaperDollLevelFontSize", sizeOverrides, L.LevelStyleTip, paperEnabled)
        styleControls(s, "Inspect", inspectEnabled)
        page:AddSection(s)

        s = section(page, "Gear lists", "装备清单", "裝備清單")
        check(s, "CharacterListLevel", L.ListHint, level)
        check(s, "InspectListLevel", L.ListHint, level)
        page:AddSection(s)
        if ns.Forever then
            s = section(page, "Bags", "背包", "背包")
            check(s, "EnableItemLevelBag", nil, level)
            styleControls(s, "Bag", requires("EnableItemLevel", function() return Get("EnableItemLevelBag") end))
            s:Check(Text("Bag slot names", "背包部位文字", "背包部位文字"),
                function() return Get("EnableSlotTextBag") end, function(on) Set("EnableSlotTextBag",on) end)
            slotStyleControls(s, "Bag", requires("EnableSlotTextBag"))
            page:AddSection(s)
            return
        end

        s = section(page, "Bags and banks", "背包与银行", "背包與銀行")
        for _, key in ipairs({"EnableItemLevelBag", "EnableItemLevelBank", "EnableItemLevelGuildBank"}) do
            check(s, key, nil, level)
        end
        page:AddSection(s)

        s = section(page, "Bag and bank text styles", "背包与银行文字样式", "背包與銀行文字樣式")
        for _, location in ipairs({"Bag", "Bank", "GuildBank"}) do
            styleControls(s, location, requires("EnableItemLevel", function()
                return Get("EnableItemLevel" .. location)
            end))
        end
        page:AddSection(s)

        s = section(page, "Other windows and links", "其他窗口与物品链接", "其他視窗與物品連結")
        for _, key in ipairs({"EnableItemLevelMerchant", "EnableItemLevelTrade", "EnableItemLevelLoot",
            "EnableItemLevelAuction", "EnableItemLevelAltEquipment", "EnableItemLevelOther",
            "EnableItemLevelGuildNews", "EnableItemLevelChat"}) do
            local link = key == "EnableItemLevelChat" or key == "EnableItemLevelGuildNews"
            check(s, key, link and L.NewLinksTip or nil, level)
        end
        page:AddSection(s)

        s = section(page, "Other window text styles", "其他窗口文字样式", "其他視窗文字樣式")
        for _, location in ipairs({"Merchant", "Trade", "Loot", "Auction", "AltEquipment", "Other"}) do
            styleControls(s, location, requires("EnableItemLevel", function()
                return Get("EnableItemLevel" .. location)
            end))
        end
        page:AddSection(s)

        s = section(page, "Player tooltips", "玩家鼠标提示", "玩家滑鼠提示")
        check(s, "EnableMouseItemLevel", L.MouseRefreshTip, level)
        check(s, "EnableMouseSpecialization", L.MouseRefreshTip, mouse)
        check(s, "EnableMouseWeaponLevel", L.MouseRefreshTip, mouse)
        page:AddSection(s)
    end)
    tab("slots", L.SlotTab or "Slot names", "EnableSlotText", function(page)
        local options = requires("EnableSlotText")
        local function location(s, kind)
            local key = "EnableSlotText" .. kind
            local levelKey = "EnableItemLevel" .. kind
            s:Check(locationLabels[levelKey] or L[levelKey] or key, function() return Get(key) end,
                function(on) Set(key, on) end, nil, options)
        end
        local s = section(page, "Default slot text style", "部位文字通用样式", "部位文字通用樣式")
        dropdown(s, "SlotTextAnchorPoint", GetAnchorOptions(), L.SlotStyleTip, options)
        dropdown(s, "SlotTextFontSize", sizes, L.SlotStyleTip, options)
        dropdown(s, "SlotTextOutline", {
            {value = "NONE", text = L.OutlineNone or "None"},
            {value = "THIN", text = L.OutlineThin or "Thin outline"},
            {value = "THICK", text = L.OutlineThick or "Thick outline"},
        }, L.SlotTextOutlineTip, options)
        if s.Color then
            local function channel(value)
                return math.floor(math.max(0, math.min(1, value)) * 255 + 0.5)
            end
            s:Color(L.SlotTextColor or "SlotTextColor", ns.DisplayStyles.SlotColor, function(r,g,b)
                Set("SlotTextColor", string.format("%02x%02x%02x", channel(r), channel(g), channel(b)))
            end, options)
        end
        page:AddSection(s)
        s = section(page, "Bags and banks", "背包与银行", "背包與銀行")
        for _, kind in ipairs({"Bag", "Bank", "GuildBank"}) do location(s, kind) end
        page:AddSection(s)
        s = section(page, "Other windows", "其他窗口", "其他視窗")
        for _, kind in ipairs({"Merchant", "Trade", "Loot", "Auction", "AltEquipment", "Other"}) do
            location(s, kind)
        end
        page:AddSection(s)
        s = section(page, "Bag and bank slot text styles", "背包与银行部位文字样式", "背包與銀行部位文字樣式")
        for _, kind in ipairs({"Bag", "Bank", "GuildBank"}) do
            slotStyleControls(s, kind, requires("EnableSlotText", function()
                return Get("EnableSlotText" .. kind)
            end))
        end
        page:AddSection(s)
        s = section(page, "Other window slot text styles", "其他窗口部位文字样式", "其他視窗部位文字樣式")
        for _, kind in ipairs({"Merchant", "Trade", "Loot", "Auction", "AltEquipment", "Other"}) do
            slotStyleControls(s, kind, requires("EnableSlotText", function()
                return Get("EnableSlotText" .. kind)
            end))
        end
        page:AddSection(s)
    end)
    tab("durability", Text("Durability", "耐久", "耐久"), "ShowGearDurability", function(page)
        local s = section(page, "Character gear", "角色装备栏", "角色裝備欄")
        local durability = requires("ShowGearDurability")
        dropdown(s, "GearDurabilityAnchorPoint", GetAnchorOptions(), L.GearDurabilityTip, durability)
        dropdown(s, "GearDurabilityFontSize", sizes, L.DurabilityStyleTip, durability)
        page:AddSection(s)
    end)
    local function detail(key, title, master, paperKey, tip, ownKey, targetKey)
        local child = requires(master)
        tab(key, title, master, function(page)
            local s = section(page, "Character gear", "角色装备栏", "角色裝備欄")
            check(s, paperKey, tip, child)
            page:AddSection(s)
            s = section(page, "Gear lists", "装备清单", "裝備清單")
            check(s, ownKey, L.ListHint, child)
            check(s, targetKey, L.ListHint, child)
            page:AddSection(s)
        end)
    end
    tab("progress", Text("Upgrade progress", "升级进度", "升級進度"), "EnableUpgradeProgress", function(page)
        local child = requires("EnableUpgradeProgress")
        local s = section(page, "Character gear", "角色装备栏", "角色裝備欄")
        check(s, "PaperDollOutsideTrack", L.PaperDollTrackModeTip, child)
        page:AddSection(s)
        s = section(page, "Character progress text style", "角色进度文字样式", "角色進度文字樣式")
        dropdown(s, "ProgressAnchorPoint", progressAnchors, L.ProgressStyleTip, child)
        dropdown(s, "ProgressFontSize", progressSizes, L.ProgressStyleTip, child)
        page:AddSection(s)
        s = section(page, "Gear lists", "装备清单", "裝備清單")
        check(s, "ShowUpgradeInfo", L.ListHint, child)
        check(s, "InspectListTrack", L.ListHint, child)
        page:AddSection(s)
    end)
    detail("enchants", Text("Enchants", "附魔", "附魔"), "EnableEnchants",
        "PaperDollEnchant", L.PaperDollEnchantTip, "CharacterListEnchants", "InspectListEnchants")
    detail("gems", Text("Gems", "宝石", "寶石"), "EnableGems",
        "PaperDollSockets", L.PaperDollSocketsTip, "CharacterListGems", "InspectListGems")
    tab("panel", Text("Gear lists", "装备清单", "裝備清單"), "EnableGearLists", function(page)
        local s = section(page, "Character and inspect panels", "角色与观察面板", "角色與觀察面板")
        check(s, "ShowCharacterItemSheet", L.CharacterSheetTip, lists)
        check(s, "ShowInspectItemSheet", nil, lists)
        if not ns.Forever then
            check(s, "ShowOwnFrameWhenInspecting", nil, inspected)
            check(s, "ShowItemStats", L.StatsTip, inspected)
        end
        page:AddSection(s)

        s = section(page, "Contents and appearance", "清单内容与外观", "清單內容與外觀")
        check(s, "ShowInspectItemSetSummary", nil, lists)
        if not ns.Forever and GetLocale():sub(1, 2) == "zh" then check(s, "ShowPluginGreenState", nil, lists) end
        if not (ns.Skin and ns.Skin.IsEnabled()) then check(s, "ShowInspectAngularBorder", nil, lists) end
        check(s, "ShowInspectColoredLabel", L.LabelTip, requires("EnableGearLists", function()
            return GetLocale():sub(1, 2) ~= "zh" or not Get("ShowPluginGreenState")
        end))
        page:AddSection(s)

        s = section(page, "Fonts", "字体", "字型")
        local fonts = ns.InspectFontChoices()
        dropdown(s, "InspectNameFont", fonts, nil, lists)
        dropdown(s, "InspectItemFont", fonts, nil, lists)
        page:AddSection(s)
    end)
    definition = {external = true, tabs = tabs}
    return definition
end

-- Keep the manager launcher independent of slash routing.
function ns.OpenNativeSettings(key)
    if not ns.OpenSettingsWindow then return false end
    return ns.OpenSettingsWindow(key)
end
