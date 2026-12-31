-------------------------------------
-- 裝備側欄寶石、插槽與附魔顯示
-------------------------------------

local addon, ns = ...
local L = ns.L or {}
local LibItemGem = LibStub:GetLibrary("LibItemGem.7000")
local LibSchedule = LibStub:GetLibrary("LibSchedule.7000")
local LibEvent = LibStub:GetLibrary("LibEvent.7000")
local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local GetItemIcon = C_Item and C_Item.GetItemIconByID
local RequestItem = C_Item and C_Item.RequestLoadItemDataByID
local panels = setmetatable({}, {__mode = "k"})
local nextPanelID = 0
local ENCHANT_STAR_SIZE = 22
local ENCHANT_LINE_TYPE = Enum and Enum.TooltipDataLineType
    and (Enum.TooltipDataLineType.ItemEnchantmentPermanent or Enum.TooltipDataLineType.ItemEnchant) or 15
local enchantPattern
if (ENCHANTED_TOOLTIP_LINE) then
    local head, tail = ENCHANTED_TOOLTIP_LINE:match("^(.-)%%s(.*)$")
    if (head) then
        local function EscapePattern(text)
            return text:gsub("([%(%)%.%[%]%^%$%*%+%-%?%%])", "%%%1")
        end
        enchantPattern = "^" .. EscapePattern(head) .. "(.+)" .. EscapePattern(tail) .. "$"
    end
end
-- Derive both display formats from the socket types supported by the client.
local sockets = {}
for suffix in ("Meta Red Yellow Blue Hydraulic Cogwheel Prismatic Domination Cypher "
    .. "Primordial Tinker PunchcardRed PunchcardYellow PunchcardBlue"):gmatch("%a+") do
    sockets["EMPTY_SOCKET_" .. suffix:upper()] = {
        atlas = "socket-" .. suffix:lower(),
        texture = [[Interface\ItemSocketingFrame\UI-EmptySocket-]] .. suffix,
    }
end
local function socketArt(key)
    return sockets[key] or sockets.EMPTY_SOCKET_PRISMATIC
end

local function ItemID(link)
    return type(link) == "string" and tonumber(link:match("item:(%d+):")) or nil
end

function ns.PaperDollSocketInfo(link)
    if ns.Forever or not LibItemGem.GetItemGemInfo then return end
    local _, gems, _, pending = LibItemGem:GetItemGemInfo(link)
    local waiting = pending and {} or nil
    if waiting and ItemID(link) then waiting[ItemID(link)] = true end
    for i = 1, math.min(3, #gems) do
        local gem = gems[i]
        local id = gem.itemID or ItemID(gem.link)
        if id then
            gem.art = GetItemIcon and ns.Readable(GetItemIcon(id))
            if not gem.art then
                gem.art = 134400
                waiting = waiting or {}
                waiting[id] = true
            end
        else
            gem.atlas = socketArt(gem.socket).atlas
        end
    end
    return gems, waiting
end

local function ReadEnchant(row, unit, link)
    local id = tonumber(link:match("item:%d+:(%d+)"))
    if (not id or id == 0) then return end
    if (row.enchantLink == link and row.enchantUnit == unit and row.enchantName) then return row.enchantName end
    local text
    if (not InCombatLockdown() and ns.Skin.IsEnabled() and EllesmereUI and type(EllesmereUI.GetEnchantText) == "function") then
        text = EllesmereUI.GetEnchantText(row.index, unit)
    end
    if (issecretvalue and issecretvalue(text)) then text = nil end
    local data
    if (not text or text == "") then
        data = C_TooltipInfo and C_TooltipInfo.GetInventoryItem and C_TooltipInfo.GetInventoryItem(unit, row.index)
        data = ns.Readable(data)
        if type(data) ~= "table" or (issecrettable and issecrettable(data)) then data = nil end
        if (data and not InCombatLockdown() and TooltipUtil and TooltipUtil.SurfaceArgs) then TooltipUtil.SurfaceArgs(data) end
        local lines = data and ns.Readable(data.lines)
        if lines and canaccesstable and not canaccesstable(lines) then lines = nil end
        for _, line in ipairs(lines or {}) do
            if not ns.Readable(line) or (canaccesstable and not canaccesstable(line)) then break end
            local raw = line.leftText
            if (not (issecretvalue and (issecretvalue(raw) or issecretvalue(line.type))) and type(raw) == "string") then
                raw = raw:gsub("|cn.-:(.-)|r", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                local matched = enchantPattern and raw:match(enchantPattern)
                if (line.type == ENCHANT_LINE_TYPE or matched) then
                    text = matched or raw
                    if (text ~= "") then break end
                end
            end
        end
    end
    if (issecretvalue and issecretvalue(text)) then text = nil end
    if (type(text) == "string" and text ~= "") then
        text = text:gsub("|cn.-:(.-)|r", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        text = (enchantPattern and text:match(enchantPattern)) or text
        row.enchantLink, row.enchantUnit, row.enchantName = link, unit, text
        return text
    end
    return L.EnchantedEquipment or "Enchanted", true, data and ns.Readable(data.dataInstanceID)
end

function ns.GetInspectEnchantText(row, unit)
    if not row or (unit ~= "player" and InCombatLockdown()) then return end
    local link = ns.Readable(row.link)
    if type(link) == "string" then return ReadEnchant(row, unit, link) end
end

local function enchantRanking(gearSlots, slot)
    local data = gearSlots and gearSlots[slot]
    if not data then return end
    local list = data.enchantList
    local best = data.enchant or (list and list[1])
    -- Ring rankings may be duplicated while only one slot has a verified effect ID.
    if best and not best.enchantID and (slot == 11 or slot == 12) then
        local other = gearSlots[slot == 11 and 12 or 11]
        local verified = other and other.enchant
        if verified and verified.itemID and verified.itemID == best.itemID then best = verified end
    end
    return best, list
end

local function ShowEnchant(row, anchor, text, link, recommendation, list, foreverKind)
    local recommendations = ns.Recommendations
    local display = row.enchantFrame
    if (not display) then
        display = CreateFrame("Button", nil, row)
        display:SetSize(ENCHANT_STAR_SIZE, ENCHANT_STAR_SIZE)
        display.tex = display:CreateTexture(nil, "ARTWORK")
        display.tex:SetAllPoints(display)
        display.tex:SetAtlas("PetJournal-FavoritesIcon")
        display:SetScript("OnEnter", function(self)
            if ns.ForeverEnchantTooltip then ns.ForeverEnchantTooltip(self); return end
            local r = ns.Recommendations
            if (r and self.enchant) then r:EnchantTooltip(self); return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.currentEnchantText or (L.EnchantedEquipment or "Enchanted"))
            GameTooltip:Show()
        end)
        display:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.enchantFrame = display
    end
    display.itemLink = link
    display.currentEnchantText = text
    display.currentEnchantID = recommendations and recommendations.C.EnchantID(link)
    display.enchant, display.enchantList = recommendation, list
    display.enchantState = recommendations and recommendations:EnchantState(display.enchant, display.currentEnchantID) or "unknown"
    if ns.UpdateForeverEnchantStar then
        ns.UpdateForeverEnchantStar(display, row, row:GetParent(), foreverKind)
    elseif (recommendations) then
        display.tex:SetVertexColor(recommendations:EnchantColor(display.enchantState))
    else
        display.tex:SetVertexColor(1, 0.85, 0.2)
    end
    display:ClearAllPoints()
    display:SetPoint("LEFT", anchor, "RIGHT", 4, 0)
    display:Show()
    return ENCHANT_STAR_SIZE + 4
end

local function CreateIcon(frame, index)
    local icon = CreateFrame("Button", nil, frame)
    icon:SetSize(16, 16)
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints(icon)
    icon:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if (self.itemLink) then
            GameTooltip:SetHyperlink(self.itemLink)
        elseif self.title == L.NoGemSocketed and ns.Recommendations then
            GameTooltip:AddLine(ns.Recommendations.L.gems)
            GameTooltip:AddLine(self.title, 1, 0.3, 0.3)
        else
            GameTooltip:SetText(self.title or EMPTY)
        end
        if ns.Recommendations then ns.Recommendations:AddGemRankings(frame.recommendationData, self.gemID, self.itemLink and self.title) end
        GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    icon:SetScript("OnDoubleClick", function(self)
        if (self.itemLink) then
            ChatEdit_ActivateChat(ChatEdit_ChooseBoxForSend())
            ChatEdit_InsertLink(self.itemLink)
        end
    end)
    frame["xicon" .. index] = icon
    return icon
end

local function HideIcons(frame)
    local rowIndex = 1
    while (frame["item" .. rowIndex]) do
        local row = frame["item" .. rowIndex]
        if (row.enchantFrame) then
            row.enchantFrame.itemLink = nil
            row.enchantFrame.currentEnchantText = nil
            row.enchantFrame.foreverKind, row.enchantFrame.currentChoice, row.enchantFrame.currentEnchantID = nil, nil, nil
            row.enchantFrame.enchant, row.enchantFrame.enchantList, row.enchantFrame.enchantState = nil, nil, nil
            row.enchantFrame:Hide()
        end
        rowIndex = rowIndex + 1
    end
    local index = 1
    while (frame["xicon" .. index]) do
        local icon = frame["xicon" .. index]
        icon.itemLink, icon.title, icon.gemID = nil, nil, nil
        icon:Hide()
        index = index + 1
    end
end

local function RequestGemItem(frame, itemID)
    if not RequestItem or not itemID then return end
    local now = GetTime()
    local expires = frame.gemRequestedItems[itemID]
    if not expires or expires <= now then
        frame.gemRequestedItems[itemID] = now + 60
        RequestItem(itemID)
    end
end

local noGems = {}
local function RefreshGems(frame, settled, readLiveLinks)
    if frame.unit ~= "player" and InCombatLockdown() then return false end
    HideIcons(frame)
    local db = QFXGearBriefDB
    if not db then return false end
    local own = frame.unit == "player"
    local gems = not ns.Forever and db.EnableGems and db[own and "CharacterListGems" or "InspectListGems"]
    local enchants = db.EnableEnchants and db[own and "CharacterListEnchants" or "InspectListEnchants"]
    if not gems and not enchants then
        frame.gemWaitItems, frame.enchantWaitTooltips = nil, nil
        return false
    end
    local width = frame.gemBaseWidth or frame:GetWidth()
    local iconIndex, rowIndex, pending = 0, 1, false
    frame.gemWaitItems = {}
    frame.enchantWaitTooltips = {}
    while (frame["item" .. rowIndex]) do
        local row = frame["item" .. rowIndex]
        local slot = frame.slotCache[row.index]
        local link = slot and slot.link
        --重試和載入事件讀取新連結，避免丟失延遲同步的插槽。
        if readLiveLinks and not ns.Forever then link = GetInventoryItemLink(frame.unit, row.index) end
        link = ns.Readable(link)
        if type(link) == "string" then
            local equipmentID = ItemID(link)
            if (equipmentID) then frame.gemWaitItems[equipmentID] = true end
            local count, info, _, loading = 0, noGems
            if gems then count, info, _, loading = LibItemGem:GetItemGemInfo(link) end
            pending = pending or loading
            if loading then RequestGemItem(frame, equipmentID) end
            local anchor = row.itemString
            for i, gem in ipairs(info) do
                iconIndex = iconIndex + 1
                local icon = frame["xicon" .. iconIndex] or CreateIcon(frame, iconIndex)
                local data = gem.link or gem.itemID
                local texture
                icon.texture:SetAtlas(nil)
                if (data) then
                    local _, _, _, _, _, _, _, _, _, art = GetItemInfo(data)
                    art = ns.Readable(art)
                    texture = art or (GetItemIcon and ns.Readable(GetItemIcon(data)))
                    local gemID = gem.itemID or ItemID(gem.link)
                    if (gemID) then frame.gemWaitItems[gemID] = true end
                    if (not art or not gem.link) then
                        pending = true
                        RequestGemItem(frame, gemID)
                    end
                    icon.gemID = gemID
                    icon.itemLink = gem.link or (gemID and ("item:" .. gemID))
                    icon.title = gem.name
                    icon.texture:SetTexture(texture or 134400)
                    icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                else
                    --暫時沒有寶石連結不能直接斷言空槽；短時間重讀後再顯示空槽提示。
                    pending = pending or not settled
                    icon.title = settled and L.NoGemSocketed or (L.LoadingGemInfo or "Loading gem information…")
                    icon.texture:SetTexture(socketArt(gem.socket).texture)
                    icon.texture:SetTexCoord(0, 1, 0, 1)
                    RequestGemItem(frame, equipmentID)
                end
                icon:ClearAllPoints()
                icon:SetPoint("LEFT", anchor, "RIGHT", i == 1 and 4 or 2, 0)
                icon:Show()
                anchor = icon
            end
            local enchant, enchantLoading, tooltipID
            if enchants then enchant, enchantLoading, tooltipID = ReadEnchant(row, frame.unit, link) end
            local iconWidth = count > 0 and (4 + count * 16 + (count - 1) * 2) or 0
            local gearSlots = enchants and frame.recommendationData and frame.recommendationData.gearSlots
            local recommendation, list = enchantRanking(gearSlots, row.index)
            local foreverKind = enchants and ns.ForeverEnchantSlot and ns.ForeverEnchantSlot(row.index, link)
            local missing = foreverKind and ns.ForeverEnchantEffect(link)==0
            if enchants and (enchant or recommendation or missing) then
                iconWidth = iconWidth + ShowEnchant(row, anchor, enchant, link, recommendation, list, foreverKind)
            end
            width = math.max(width, row.width + iconWidth + 36)
            pending = pending or enchantLoading
            if (not (issecretvalue and issecretvalue(tooltipID)) and tooltipID) then
                frame.enchantWaitTooltips[tooltipID] = true
            end
            if enchantLoading then RequestGemItem(frame, equipmentID) end
        elseif (row.link and not settled) then
            pending = true
        end
        rowIndex = rowIndex + 1
    end
    frame:SetWidth(width)
    return pending
end

local function QueueRefresh(frame)
    if (not frame:IsShown() or (frame.IsVisible and not frame:IsVisible()) or InCombatLockdown()) then return end
    local tasks = LibSchedule:SearchTask(frame.gemTaskKey)
    if (tasks and #tasks > 0) then return end
    LibSchedule:AddTask({
        identity = frame.gemTaskKey, elasped = 0.5, expired = GetTime() + 3,
        onExecute = function()
            if (not frame:IsShown() or (frame.IsVisible and not frame:IsVisible()) or InCombatLockdown()) then return true end
            local settled = GetTime() >= frame.gemRetryUntil
            return not RefreshGems(frame, settled, true) or settled
        end,
        onTimeout = function()
            if (frame:IsShown() and not InCombatLockdown()) then RefreshGems(frame, true, true) end
        end,
    }, true)
end

hooksecurefunc("ShowInspectItemListFrame", function(unit, parent)
    local frame = parent.inspectFrame
    if not frame or not parent:IsShown() or not frame:IsShown() or frame.unit ~= unit
        or (frame.IsVisible and not frame:IsVisible()) then return end
    if (not panels[frame]) then
        nextPanelID = nextPanelID + 1
        frame.gemTaskKey = "InspectGemAndEnchantPanel" .. nextPanelID
        panels[frame] = true
        frame:HookScript("OnHide", function()
            LibSchedule:RemoveTask(frame.gemTaskKey)
            frame.gemRetryUntil = nil
            HideIcons(frame)
        end)
    end
    LibSchedule:RemoveTask(frame.gemTaskKey)
    local changed = frame.gemUnit ~= unit or frame.gemGUID ~= frame.guid
    frame.gemEquipment = frame.gemEquipment or {}
    for slot, entry in pairs(frame.slotCache or {}) do
        if frame.gemEquipment[slot] ~= entry.link then changed = true end
        frame.gemEquipment[slot] = entry.link
    end
    frame.gemUnit, frame.gemGUID = unit, frame.guid
    if changed or not frame.gemRetryUntil then
        frame.gemRetryUntil = GetTime() + 2
        frame.gemRequestedItems = {}
    end
    if (RefreshGems(frame, GetTime() >= frame.gemRetryUntil)) then QueueRefresh(frame) end
end)

--沿用統一事件庫，只刷新可見面板並合併連續物品載入事件。
LibEvent:attachEvent("GET_ITEM_INFO_RECEIVED, ITEM_DATA_LOAD_RESULT", function(_, itemID)
    if (issecretvalue and issecretvalue(itemID)) then return end
    for frame in pairs(panels) do
        if (frame.gemWaitItems and frame.gemWaitItems[itemID]) then QueueRefresh(frame) end
    end
end)
if not ns.Forever then
    LibEvent:attachEvent("UNIT_INVENTORY_CHANGED", function(_, unit)
        for frame in pairs(panels) do
            if (frame.unit == unit) then QueueRefresh(frame) end
        end
    end)
end
LibEvent:attachEvent("TOOLTIP_DATA_UPDATE", function(_, tooltipID)
    if (issecretvalue and issecretvalue(tooltipID)) then return end
    for frame in pairs(panels) do
        if (frame.enchantWaitTooltips and frame.enchantWaitTooltips[tooltipID]) then QueueRefresh(frame) end
    end
end)
LibEvent:attachEvent(ns.Forever and "PLAYER_REGEN_ENABLED" or "SOCKET_INFO_UPDATE, PLAYER_REGEN_ENABLED", function()
    for frame in pairs(panels) do QueueRefresh(frame) end
end)
