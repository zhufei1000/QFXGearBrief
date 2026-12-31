-- Loaded only on Camelot by the shared manifest.
local _, ns = ...
ns.Forever = true
ns.HasRangedSlot = C_PaperDollInfo.IsRangedSlotShown()
function ns.Readable(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

-- Effective settings for the Forever client. Imported preferences stay intact.
local fixed = {
    EnableGems = false, CharacterListGems = false, InspectListGems = false, PaperDollSockets = false,
    EnableUpgradeProgress = false, PaperDollOutsideTrack = false, ShowUpgradeInfo = false, InspectListTrack = false,
    EnableSlotText = false, ShowPluginGreenState = false,
    ShowColoredItemLevelString = true, ShowOwnFrameWhenInspecting = false, ShowItemStats = false,
    EnableMouseItemLevel = false, EnableMouseSpecialization = false, EnableMouseWeaponLevel = false,
    EnableItemLevelOther = false, EnableItemLevelAltEquipment = false, EnableItemLevelGuildNews = false,
}
for _, kind in ipairs(ns.LevelLocations) do
    if kind ~= "PaperDoll" and kind ~= "Inspect" and kind ~= "Bag" then fixed["EnableItemLevel" .. kind] = false end
end
for _, kind in ipairs(ns.DisplayStyles.SlotLocations) do
    if kind ~= "Bag" then fixed["EnableSlotText" .. kind] = false end
end
ns.FixedSettings = fixed

-- Earlier Forever builds forced this key off before there was a user control.
LibStub:GetLibrary("LibEvent.7000"):attachEvent("VARIABLES_LOADED", function()
    local db = QFXGearBriefDB
    if not db.foreverSetSummaryInitialized then
        db.ShowInspectItemSetSummary = true
        db.foreverSetSummaryInitialized = true
    end
end)

local locale, L = GetLocale(), ns.L
local function label(en, cn, tw)
    if locale == "zhCN" then return cn end
    if locale == "zhTW" then return tw end
    return en
end
L.ListHint = label("Choose which equipment lists to show.", "选择要显示的装备清单。", "選擇要顯示的裝備清單。")
L.CharacterSheetTip = label("Show your equipment beside the character panel.", "在人物面板旁显示装备清单。", "在人物面板旁顯示裝備清單。")
L.PaperDollOutsideTip = label("Weapon levels stay on their icons.", "武器装等仍显示在图标内。", "武器裝等仍顯示在圖示內。")
L.PaperDollEnchantTip = label("Missing enchants appear in red. Hover over a list star for enchant details and available recommendations.", "可附魔部位缺少附魔时显示红色提示。悬停清单星标查看附魔和可用推荐。", "可附魔部位缺少附魔時顯示紅色提示。滑鼠移到清單星號查看附魔和可用推薦。")
L.LabelTip = label("Highlight empty slots and gear above epic quality.", "高亮高于史诗品质的装备和空槽。", "醒目顯示高於史詩品質的裝備和空槽。")
