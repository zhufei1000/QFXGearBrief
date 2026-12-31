
-------------------------------------
-- 查看装备等级
-------------------------------------

local addon, ns = ...

local LibEvent = LibStub:GetLibrary("LibEvent.7000")
local LibItemInfo = LibStub:GetLibrary("LibItemInfo.7000")
local GetItemQualityColorAPI = C_Item and C_Item.GetItemQualityColor or GetItemQualityColor
local Readable = ns.Readable
local items = ns.InspectItems
local slots, QualityStyle = items.Slots, items.QualityStyle
local BuildInspectItemText, GetUnitItemSetSummary = items.Format, items.SetSummary

-- The label and secondary-stat cells share the same flat border.
local function borderSpec(square)
    local padding = square and 1 or 4
    return {
        insets = {top = padding, bottom = padding, left = padding, right = padding},
        edgeSize = square and 1 or 16,
        edgeFile = square and [[Interface\Buttons\WHITE8X8]] or [[Interface\Tooltips\UI-Tooltip-Border]],
        bgFile = [[Interface\Tooltips\UI-Tooltip-Background]],
        tileSize = 8, tile = true,
    }
end
local flatBorder, tooltipBorder = borderSpec(true), borderSpec(false)

--創建面板
local function GetInspectItemListFrame(parent)
    if (not parent.inspectFrame) then
        local itemfont = "ChatFontNormal"
        local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
        local height = parent:GetHeight()
        if (height < 424) then
            height = 424
        end
        frame.backdrop = tooltipBorder
        frame:SetSize(160, height)
        frame:SetFrameLevel(0)
        frame:SetPoint("TOPLEFT", parent, "TOPRIGHT", 0, 0)
        if (not ns.Skin.Shell(frame)) then
            frame:SetBackdrop(frame.backdrop)
            frame:SetBackdropColor(0, 0, 0, 0.8)
            frame:SetBackdropBorderColor(0.6, 0.6, 0.6)
        end
        frame.portrait = CreateFrame("Frame", nil, frame, "GarrisonFollowerPortraitTemplate")
        frame.portrait:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -16)
        frame.portrait:SetScale(0.8)
        frame.title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLargeOutline")
        frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 66, -18)
        frame.setSummary = frame:CreateFontString(nil, "ARTWORK", itemfont)
        frame.setSummary:SetPoint("TOPLEFT", frame, "TOPLEFT", 66, -42)
        frame.setSummary:SetFont(frame.setSummary:GetFont(), 14, "THINOUTLINE")
        frame.setSummary:SetTextColor(1, 0.82, 0)
        ns.Skin.Font(frame.title, "sidebarTitle")
        ns.Skin.Font(frame.setSummary, "sidebarBody")

        local itemframe
        local fontsize = GetLocale():sub(1,2) == "zh" and 12 or 9
        --偶數個實體像素的行距，避免相鄰行的中心交替落在半像素上。
        local rowHeight = ns.Skin.Pixel(min((height-82)/#slots,28) / 2, frame, "floor") * 2
        for i, v in ipairs(slots) do
            itemframe = CreateFrame("Button", nil, frame, "BackdropTemplate")
            itemframe:SetSize(120, rowHeight)
            itemframe.index = v.index
            itemframe.backdrop = flatBorder
            if (i == 1) then
                itemframe:SetPoint("TOPLEFT", frame, "TOPLEFT", ns.Skin.Pixel(15, frame), -ns.Skin.Pixel(70, frame))
            else
                itemframe:SetPoint("TOPLEFT", frame["item"..(i-1)], "BOTTOMLEFT")
            end
            itemframe.label = CreateFrame("Frame", nil, itemframe, "BackdropTemplate")
            itemframe.label:SetSize(38, 16)
            itemframe.label:SetPoint("LEFT")
            itemframe.label:SetBackdrop(flatBorder)
            itemframe.label:SetBackdropBorderColor(0, 0.9, 0.9, 0.2)
            itemframe.label:SetBackdropColor(0, 0.9, 0.9, 0.2)
            itemframe.label.text = itemframe.label:CreateFontString(nil, "ARTWORK")
            itemframe.label.text:SetFont(UNIT_NAME_FONT, fontsize, "THINOUTLINE")
            itemframe.label.text:SetSize(34, 16)
            itemframe.label.text:SetPoint("CENTER", 0, 0)
            itemframe.label.text:SetJustifyV("MIDDLE")
            itemframe.label.text:SetWordWrap(false)
            itemframe.slotName = v.name
            itemframe.label.text:SetText(v.name)
            itemframe.label.text:SetTextColor(0, 0.9, 0.9)
            itemframe.levelString = itemframe:CreateFontString(nil, "ARTWORK", itemfont)
            itemframe.levelString:SetPoint("LEFT", itemframe.label, "RIGHT", 4, 0)
            itemframe.levelString:SetJustifyH("LEFT")
            itemframe.levelString:SetHeight(16)
            itemframe.levelString:SetJustifyV("MIDDLE")
            itemframe.levelString:SetWordWrap(false)
            itemframe.badgeString = itemframe:CreateFontString(nil, "ARTWORK", itemfont)
            itemframe.badgeString:SetHeight(16)
            itemframe.badgeString:SetJustifyH("LEFT")
            itemframe.badgeString:SetJustifyV("MIDDLE")
            itemframe.badgeString:SetWordWrap(false)
            itemframe.itemString = itemframe:CreateFontString(nil, "ARTWORK", itemfont)
            itemframe.itemString:SetHeight(16)
            itemframe.itemString:SetWordWrap(false)
            itemframe.itemString:SetJustifyH("LEFT")
            itemframe.itemString:SetJustifyV("MIDDLE")
            itemframe.itemString:SetPoint("LEFT", itemframe.levelString, "RIGHT", 2, 0)
            ns.Skin.Font(itemframe.label.text, "sidebarBody")
            ns.Skin.Font(itemframe.levelString, "sidebarBody")
            ns.Skin.Font(itemframe.badgeString, "sidebarBody")
            ns.Skin.Font(itemframe.itemString, "sidebarBody")
            itemframe:SetScript("OnEnter", function(self)
                local r, g, b, a = self.label:GetBackdropColor()
                if (a) then self.label:SetBackdropColor(r, g, b, a+0.5) end
                if (self.link or (self.level and self.level > 0)) then
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetInventoryItem(self:GetParent().unit, self.index)
                    GameTooltip:Show()
                end
            end)
            itemframe:SetScript("OnLeave", function(self)
                local r, g, b, a = self.label:GetBackdropColor()
                if (a) then self.label:SetBackdropColor(r, g, b, abs(a-0.5)) end
                GameTooltip:Hide()
            end)
            itemframe:SetScript("OnDoubleClick", function(self)
                if (self.link) then
                    ChatEdit_ActivateChat(ChatEdit_ChooseBoxForSend())
                    ChatEdit_InsertLink(self.link)
                end
            end)
            frame["item"..i] = itemframe
            LibEvent:trigger("INSPECT_ITEMFRAME_CREATED", itemframe)
        end
        
        frame.closeButton = CreateFrame("Button", nil, frame)
        frame.closeButton:SetSize(12, 12)
        frame.closeButton:SetScale(0.85)
        --EUI 風格：關閉鍵固定在右上角（層級高於 EUI 外框貼圖）
        frame.closeButton:SetFrameLevel(frame:GetFrameLevel() + 8)
        frame.closeButton:SetPoint("TOPRIGHT", -6, -6)
        frame.closeButton:SetNormalTexture("Interface\\Cursor\\Item")
        frame.closeButton:GetNormalTexture():SetTexCoord(0, 12/32, 12/32, 0)
        frame.closeButton:SetScript("OnClick", function(self)
            self:GetParent():Hide()
        end)
        ns.Skin.CloseButton(frame.closeButton)

        parent:HookScript("OnHide", function(self) frame:Hide() end)
        parent.inspectFrame = frame
        ns.RegisterInspectFonts(frame)
        LibEvent:trigger("INSPECT_FRAME_CREATED", frame, parent)
    end

    return parent.inspectFrame
end

local function LayoutItemColumns(frame, width, showLevel, sameView, iconExtra)
    local pixel = ns.Skin.Pixel
    local scale = frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
    local labelWidth, badgeWidth, levelWidthRaw = 0, 0, 0
    local function RegionWidth(region)
        local measureWidth = region.GetUnboundedStringWidth or region.GetStringWidth
        return measureWidth(region)
    end
    for i in ipairs(slots) do
        local row = frame["item"..i]
        labelWidth = max(labelWidth, row.prefixWidth or (row.label.text:GetStringWidth() + 4))
        badgeWidth = max(badgeWidth, RegionWidth(row.badgeString))
        levelWidthRaw = max(levelWidthRaw, RegionWidth(row.levelString))
    end
    -- 三位装等共用固定列宽，超出时整列一起扩展。
    local measure = frame.item1.levelString
    local measureText = measure:GetText()
    measure:SetText("999")
    levelWidthRaw = max(levelWidthRaw, RegionWidth(measure))
    measure:SetText(measureText or "")
    local levelWidth = showLevel and pixel(levelWidthRaw, frame, "ceil", scale) or 0
    badgeWidth = pixel(badgeWidth, frame, "ceil", scale)
    local levelX = pixel(labelWidth + 4, frame, nil, scale)
    local badgeX = pixel(levelX + levelWidth + (showLevel and 3 or 0), frame, nil, scale)
    local nameX = pixel(badgeX + badgeWidth + (badgeWidth > 0 and 4 or 0), frame, nil, scale)
    local layout = frame.rowLayout
    local reposition = not layout or layout.labelWidth ~= labelWidth or layout.levelX ~= levelX or layout.badgeX ~= badgeX
        or layout.badgeWidth ~= badgeWidth or layout.levelWidth ~= levelWidth or layout.nameX ~= nameX
    if reposition then
        frame.rowLayout = {labelWidth = labelWidth, levelX = levelX, badgeX = badgeX, badgeWidth = badgeWidth,
            levelWidth = levelWidth, nameX = nameX}
    end
    for i in ipairs(slots) do
        local row = frame["item"..i]
        local itemString = row.itemString
        local measureWidth = itemString.GetUnboundedStringWidth or itemString.GetStringWidth
        local nameWidth = pixel(min(260, measureWidth(itemString)), frame, "ceil", scale)
        if reposition then
            row.label:SetWidth(labelWidth)
            row.label.text:SetWidth(labelWidth - 4)
            if showLevel then row.levelString:Show() else row.levelString:Hide() end
            row.levelString:SetWidth(levelWidth)
            row.levelString:ClearAllPoints()
            row.levelString:SetPoint("LEFT", row, "LEFT", levelX, 0)
            row.badgeString:SetWidth(badgeWidth)
            row.badgeString:ClearAllPoints()
            row.badgeString:SetPoint("LEFT", row, "LEFT", badgeX, 0)
            itemString:ClearAllPoints()
            itemString:SetPoint("LEFT", row, "LEFT", nameX, 0)
        end
        if row.nameWidth ~= nameWidth then
            row.nameWidth = nameWidth
            itemString:SetWidth(nameWidth)
        end
        local rowWidth = nameX + nameWidth
        if row.width ~= rowWidth then
            row.width = rowWidth
            row:SetWidth(rowWidth)
        end
        width = max(width, rowWidth)
    end
    local newWidth = width + 36
    if sameView then newWidth = max(newWidth, frame.gemBaseWidth or 0) end
    frame.gemBaseWidth = newWidth
    frame:SetWidth(newWidth + (iconExtra or 0))
end

-- Talent changes only affect ranks. Preserve space occupied by enchant icons.
if ns.Forever then
    function ns.RelayoutForeverRanks(frame)
        local extra = max(0, frame:GetWidth() - frame.gemBaseWidth)
        LayoutItemColumns(frame, frame.foreverHeaderWidth, frame.showLevel, false, extra)
    end
end

--顯示面板
function ShowInspectItemListFrame(unit, parent, ilevel, maxLevel)
    if not parent:IsShown() or (parent.IsVisible and not parent:IsVisible()) then return end
    local frame = GetInspectItemListFrame(parent)
    --同目标重复构建时宽度只增不减：徽章/名称/宝石分批到达，重算会忽宽忽窄
    local guid = UnitGUID and Readable(UnitGUID(unit))
    local green = not ns.Forever and GetLocale():sub(1, 2) == "zh" and QFXGearBriefDB and QFXGearBriefDB.ShowPluginGreenState
    local db = QFXGearBriefDB or {}
    local levelKey = unit == "player" and "CharacterListLevel" or "InspectListLevel"
    local trackKey = unit == "player" and "ShowUpgradeInfo" or "InspectListTrack"
    local showLevel = db.EnableItemLevel ~= false and db[levelKey] ~= false
    local showTrack = not ns.Forever and db.EnableUpgradeProgress ~= false and db[trackKey] ~= false
    local sameView = frame.showLevel == showLevel and frame:IsShown() and guid ~= nil and frame.guid == guid and frame.green == green
    frame.guid, frame.green, frame.showLevel = guid, green, showLevel
    local class = select(2, UnitClass(unit))
    if issecretvalue and issecretvalue(class) then class = nil end
    local color = RAID_CLASS_COLORS[class] or NORMAL_FONT_COLOR
    frame.unit = unit
    local recommendations = ns.Recommendations
    frame.recommendationData = recommendations and recommendations:SidebarData(unit) or nil
    frame.portrait:SetLevel(Readable(UnitLevel(unit)) or 0)
    frame.portrait.PortraitRingQuality:SetVertexColor(color.r, color.g, color.b)
    frame.portrait.LevelBorder:SetVertexColor(color.r, color.g, color.b)
    SetPortraitTexture(frame.portrait.Portrait, unit)
    frame.title:SetText(Readable(UnitName(unit)) or "")
    frame.title:SetTextColor(color.r, color.g, color.b)
    frame.setSummary:SetText("")
    frame.setSummary:Hide()
    local missing, name, level, link, quality
    local itemframe, mframe, oframe
    local width = max(160, floor(frame.title:GetStringWidth()) + 70)
    --槽位数据缓存（面板复用、观察新人时覆盖，天然有界）
    frame.slotCache = frame.slotCache or {}
    frame.itemStats = frame.itemStats or {}
    for key in pairs(frame.itemStats) do frame.itemStats[key] = nil end
    frame.itemLevel = Readable(ilevel)
    if ns.Forever and showLevel and frame.itemLevel and frame.itemLevel > 0 then
        frame.setSummary:SetText(format("%s  %.1f", STAT_AVERAGE_ITEM_LEVEL or "iLvl", frame.itemLevel))
        frame.setSummary:Show()
        width = max(width, floor(frame.setSummary:GetStringWidth()) + 80)
    end
    if ns.Forever then frame.awaitingItems = false end
    for i, v in ipairs(slots) do
        local entry = frame.slotCache[v.index] or {}
        local itemSetID
        if ns.Forever and db.ShowInspectItemSetSummary then
            missing, level, name, link, quality = ns.ReadForeverSetSlot(unit, v.index, entry)
        else
            missing, level, name, link, quality, _, _, _, _, _, _, _, _, _, _, _, _, itemSetID =
                LibItemInfo:GetUnitItemInfo(unit, v.index, not ns.Forever and frame.itemStats or nil, entry)
        end
        if ns.Forever and missing ~= 0 then frame.awaitingItems = true end
        level, name, link, quality = Readable(level), Readable(name), Readable(link), Readable(quality)
        level = type(level) == "number" and level or 0
        --完整裝備連結保留寶石和製作品質。舊版物品庫沒有 slot 輸出。
        if entry.inventoryLink == nil then entry.inventoryLink = Readable(GetInventoryItemLink(unit, v.index)) or false end
        link = entry.inventoryLink or link
        entry.inventoryLink = nil
        if entry.link ~= link then entry.setID, entry.upgradeText, entry.upgradeLevelColor = nil, nil, nil end
        itemSetID = Readable(itemSetID)
        if type(itemSetID) == "number" and itemSetID > 0 then entry.setID = itemSetID end
        entry.level, entry.name, entry.link, entry.quality = level, name, link, quality
        frame.slotCache[v.index] = entry
        itemframe = frame["item"..i]
        entry.row = itemframe
        itemframe.name = name
        itemframe.link = link
        itemframe.level = level
        itemframe.quality = quality
        itemframe.badgeString:SetText("")
        itemframe.badgeRanked = nil
        local levelColor
        if (level > 0) then
            itemframe.levelString:SetText(format("%d", floor(level)))
            local text
            if ns.Forever then
                text = link or name or ""
            elseif link then
                --配色始终解析升级轨道；设置只决定是否把轨道文字拼到装备名前。
                text = entry.upgradeText
                levelColor = entry.upgradeLevelColor
                if not text then
                    local resolved
                    text, resolved, levelColor = BuildInspectItemText(link, name, quality)
                    if resolved then
                        entry.upgradeText, entry.upgradeLevelColor = text, levelColor
                    end
                end
                if not showTrack then
                    text = link or name or ""
                end
            else
                text = name or ""
            end
            local gearSlots = frame.recommendationData and frame.recommendationData.gearSlots
            if (recommendations) then
                local badge, ranked = recommendations:GearBadge(gearSlots, v.index, link)
                if (badge) then
                    itemframe.badgeString:SetText("[" .. badge .. "]")
                    itemframe.badgeRanked = ranked
                    if (ranked) then
                        itemframe.badgeString:SetTextColor(0.25, 1, 0.35)
                    else
                        itemframe.badgeString:SetTextColor(0.55, 0.55, 0.55)
                    end
                end
            end
            itemframe.itemString:SetText(ns.Skin.InlineQualityIcons(text, 11))
        else
            itemframe.levelString:SetText("")
            itemframe.itemString:SetText("")
        end
        if db.ShowColoredItemLevelString or not levelColor then levelColor = QualityStyle(quality) end
        itemframe.levelColor = levelColor
        itemframe.levelString:SetTextColor(levelColor.r, levelColor.g, levelColor.b)
        if (v.index == 16) then
            mframe = itemframe
            mframe:SetAlpha(1)
        elseif (v.index == 17) then
            oframe = itemframe
            oframe:SetAlpha(1)
        end
        LibEvent:trigger("INSPECT_ITEMFRAME_UPDATED", itemframe)
    end
    if ns.Forever then
        local setWidth, changed = ns.UpdateForeverSets(frame, db.ShowInspectItemSetSummary)
        width = max(width, setWidth)
        if changed then sameView = false end
    elseif QFXGearBriefDB and QFXGearBriefDB.ShowInspectItemSetSummary then
        local setName, equippedCount, maxPieces = GetUnitItemSetSummary(frame.slotCache)
        if (setName and equippedCount and maxPieces and maxPieces > 0) then
            frame.setSummary:SetText(format("%s (%d/%d)", setName, equippedCount, maxPieces))
            frame.setSummary:Show()
            width = max(width, floor(frame.setSummary:GetStringWidth()) + 70)
        end
    end
    if not ns.Forever and mframe and oframe and (mframe.quality == 6 or oframe.quality == 6) then
        level = max(mframe.level, oframe.level)
        if mframe.link then
            mframe.levelString:SetText(format("%d", floor(level)))
        end
        if oframe.link then
            oframe.levelString:SetText(format("%d", floor(level)))
        end
    end
    if (mframe and mframe.level <= 0) then
        mframe:SetAlpha(0.4)
    end
    if (oframe and oframe.level <= 0) then
        oframe.link = nil
        oframe:SetAlpha(0.4)
    end
    if ns.Forever then
        frame.foreverHeaderWidth = width
        ns.PrepareForeverBadges(frame, parent)
    end
    LayoutItemColumns(frame, width, showLevel, sameView)
    frame:Show()

    LibEvent:trigger("INSPECT_FRAME_SHOWN", frame, parent, ilevel)
    if (not ns.Skin.IsEnabled()) then
        frame:SetBackdrop(frame.backdrop)
        frame:SetBackdropColor(0, 0, 0, 0.9)
        frame:SetBackdropBorderColor(color.r, color.g, color.b)
    end

    return frame
end


--設置邊框
LibEvent:attachTrigger("INSPECT_FRAME_SHOWN", function(self, frame, parent, ilevel)
    if (ns.Skin.IsEnabled()) then
        frame:SetPoint("TOPLEFT", parent, "TOPRIGHT", 0, 0)
        return
    end
    local square = QFXGearBriefDB and QFXGearBriefDB.ShowInspectAngularBorder
    frame.backdrop = square and flatBorder or tooltipBorder
    frame:SetPoint("TOPLEFT", parent, "TOPRIGHT", square and 2 or 0, 0)
end)

--高亮橙裝和武器
LibEvent:attachTrigger("INSPECT_ITEMFRAME_UPDATED", function(self, itemframe)
    local r, g, b = 0, 0.9, 0.9
    if (QFXGearBriefDB and QFXGearBriefDB.ShowInspectColoredLabel) then
        if (itemframe.quality and itemframe.quality > 4) then
            r, g, b = GetItemQualityColorAPI(itemframe.quality)
        elseif (itemframe.name and not itemframe.link) then
            r, g, b = 0.9, 0.8, 0.4
        elseif (not itemframe.link) then
            r, g, b = 0.5, 0.5, 0.5
        end
    end
    itemframe.label:SetBackdropBorderColor(r, g, b, 0.2)
    itemframe.label:SetBackdropColor(r, g, b, 0.2)
    itemframe.label.text:SetTextColor(r, g, b)
end)

if ns.Forever then return end

--裝備變更時
LibEvent:attachEvent("UNIT_INVENTORY_CHANGED", function(self, unit)
    if (InspectFrame and InspectFrame.unit and InspectFrame.unit == unit) then
        ReInspect(unit)
    end
end)

--@see InspectCore.lua
LibEvent:attachTrigger("UNIT_INSPECT_READY, UNIT_REINSPECT_READY", function(self, data)
    if QFXGearBriefDB and (not QFXGearBriefDB.EnableGearLists or not QFXGearBriefDB.ShowInspectItemSheet) then return end
    local guid = InspectFrame and InspectFrame.unit and Readable(UnitGUID(InspectFrame.unit))
    if guid and guid == data.guid then
        local frame = ShowInspectItemListFrame(InspectFrame.unit, InspectFrame, data.ilevel, data.maxLevel)
        LibEvent:trigger("INSPECT_FRAME_COMPARE", frame)
    end
end)

--自己裝備列表
LibEvent:attachTrigger("INSPECT_FRAME_COMPARE", function(self, frame)
    if (not frame) then return end
    if (QFXGearBriefDB and QFXGearBriefDB.ShowOwnFrameWhenInspecting) then
        local _, ilevel, _, _, _, maxLevel = LibItemInfo:GetUnitItemLevel("player")
        local playerFrame = ShowInspectItemListFrame("player", frame, ilevel, maxLevel)
        if (frame.statsFrame) then
            frame.statsFrame:SetParent(playerFrame)
        end
    else
        if frame.inspectFrame then frame.inspectFrame:Hide() end
        if frame.statsFrame then frame.statsFrame:SetParent(frame) end
    end
    if (frame.statsFrame) then
        frame.statsFrame:ClearAllPoints()
        frame.statsFrame:SetPoint("TOPLEFT", frame.statsFrame:GetParent(), "TOPRIGHT", 1, -1)
    end
end)


----------------
--   Player   --
----------------

local function UpdateCharacterSheet()
    local frame = PaperDollFrame.inspectFrame
    if QFXGearBriefDB and (not QFXGearBriefDB.EnableGearLists or not QFXGearBriefDB.ShowCharacterItemSheet) then
        if frame then frame:Hide() end
        return
    end
    if not PaperDollFrame:IsShown() or (PaperDollFrame.IsVisible and not PaperDollFrame:IsVisible()) then return end
    local _, ilevel, _, _, _, maxLevel = LibItemInfo:GetUnitItemLevel("player")
    ShowInspectItemListFrame("player", PaperDollFrame, ilevel, maxLevel)
end

PaperDollFrame:HookScript("OnShow", UpdateCharacterSheet)
LibEvent:attachEvent("PLAYER_EQUIPMENT_CHANGED", UpdateCharacterSheet)

-- Repaint only open views. A manually closed list stays closed until its own switch is enabled.
local pending
local function matches(keys, key)
    if type(keys) == "table" then return keys[key] == true end
    return keys == key
end
local function matchesPrefix(keys, prefix)
    if type(keys) == "table" then
        for key in pairs(keys) do
            if type(key) == "string" and key:match(prefix) then return true end
        end
        return false
    end
    return type(keys) == "string" and keys:match(prefix) ~= nil
end
local function hasOtherKey(keys, excluded)
    if type(keys) == "table" then
        for key in pairs(keys) do
            if key ~= excluded then return true end
        end
        return false
    end
    return keys ~= excluded
end
local function RefreshLists(_, keys)
    if InCombatLockdown() then
        pending = pending or {}
        if type(keys) == "table" then
            for key in pairs(keys) do pending[key] = true end
        else
            pending[keys] = true
        end
        return
    end
    local own = PaperDollFrame.inspectFrame
    local shared = matchesPrefix(keys, "^CharacterList") or matches(keys, "ShowUpgradeInfo")
        or matches(keys, "EnableItemLevel") or matches(keys, "ShowColoredItemLevelString")
        or matches(keys, "EnableGems") or matches(keys, "EnableEnchants")
        or matches(keys, "EnableUpgradeProgress") or matches(keys, "ShowInspectItemSetSummary")
        or matches(keys, "ShowInspectAngularBorder") or matches(keys, "ShowInspectColoredLabel")
    if matches(keys, "EnableGearLists") or matches(keys, "ShowCharacterItemSheet")
        or (shared and own and own:IsShown()) then
        if own then own.gemBaseWidth = nil end
        UpdateCharacterSheet()
    end
    if not hasOtherKey(keys, "ShowCharacterItemSheet") or not InspectFrame then return end
    local frame = InspectFrame.inspectFrame
    if not QFXGearBriefDB.EnableGearLists or not QFXGearBriefDB.ShowInspectItemSheet then
        if frame then frame:Hide() end
        return
    end
    if not InspectFrame:IsShown() or (InspectFrame.IsVisible and not InspectFrame:IsVisible()) then return end
    if not matches(keys, "ShowInspectItemSheet") and not matches(keys, "EnableGearLists")
        and not (frame and frame:IsShown()) then return end
    local unit = Readable(InspectFrame.unit)
    local guid = unit and Readable(UnitGUID(unit))
    if not guid then return end
    local data = ns.CachedInspection and ns.CachedInspection(guid)
    local level = data and data.ilevel or (frame and frame.guid == guid and frame.itemLevel)
    if not level then
        -- The list may have been disabled for the entire inspection.
        local missing, current = LibItemInfo:GetUnitItemLevel(unit)
        if missing ~= 0 or not current or current <= 0 then return end
        level = current
    end
    if frame then frame.gemBaseWidth = nil end
    frame = ShowInspectItemListFrame(unit, InspectFrame, level, data and data.maxLevel)
    LibEvent:trigger("INSPECT_FRAME_COMPARE", frame)
end
LibEvent:attachTrigger("SIDEBAR_DISPLAY_CHANGED", RefreshLists)
LibEvent:attachTrigger("ITEMLEVEL_DISPLAY_CHANGED", function(_, key)
    if key == "EnableItemLevel" or key == "ShowColoredItemLevelString" then RefreshLists(nil, key) end
end)
LibEvent:attachEvent("PLAYER_REGEN_ENABLED", function()
    if not pending then return end
    local changes = pending
    pending = nil
    RefreshLists(nil, changes)
end)
