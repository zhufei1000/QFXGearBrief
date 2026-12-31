-- Character durability is independent of item-level labels.
local _, ns = ...
local LibEvent = LibStub:GetLibrary("LibEvent.7000")
local GetInventoryItemDurability = GetInventoryItemDurability

local CharacterPaperDollButtons = {
    CharacterHeadSlot, CharacterNeckSlot, CharacterShoulderSlot, CharacterBackSlot, CharacterChestSlot, CharacterWristSlot,
    CharacterHandsSlot, CharacterWaistSlot, CharacterLegsSlot, CharacterFeetSlot, CharacterFinger0Slot, CharacterFinger1Slot,
    CharacterTrinket0Slot, CharacterTrinket1Slot, CharacterMainHandSlot, CharacterSecondaryHandSlot
}

if ns.HasRangedSlot then table.insert(CharacterPaperDollButtons, CharacterRangedSlot) end

local function GetDurabilityFrame(button)
    if (not button) then return end
    if (not button.QFXGearBriefDurabilityFrame) then
        local fontAdjust = GetLocale():sub(1,2) == "zh" and 0 or -2
        local anchor, w, h = ns.GearIcons.Bounds(button)
        button.QFXGearBriefDurabilityFrame = CreateFrame("Frame", nil, button)
        button.QFXGearBriefDurabilityFrame:SetScale(max(0.75, h<32 and h/32 or 1))
        button.QFXGearBriefDurabilityFrame:SetFrameLevel(111)
        button.QFXGearBriefDurabilityFrame:SetSize(w, h)
        button.QFXGearBriefDurabilityFrame:SetPoint("CENTER", anchor, "CENTER", 0, 0)
        button.QFXGearBriefDurabilityFrame.text = button.QFXGearBriefDurabilityFrame:CreateFontString(nil, "OVERLAY")
        button.QFXGearBriefDurabilityFrame.text:SetFont(STANDARD_TEXT_FONT, 11+fontAdjust, "OUTLINE")
        button.QFXGearBriefDurabilityFrame.text:SetHeight(0)
    end
    return button.QFXGearBriefDurabilityFrame
end

local function ClearPaperDollDurability(button)
    local frame = button and button.QFXGearBriefDurabilityFrame
    if (frame and frame.text) then
        frame.text:SetText("")
        frame.textState = nil
    end
end

local function SetDurabilityTextColor(fontString, percentage)
    if (percentage > 66) then
        fontString:SetTextColor(0, 1, 0)
    elseif (percentage > 33) then
        fontString:SetTextColor(1, 1, 0)
    else
        fontString:SetTextColor(1, 0, 0)
    end
end

--裝備耐久度（位置可調，EUI 的耐久度位置不可調）
local function SetPaperDollDurability(button)
    if (not button) then return end
    if (QFXGearBriefDB and QFXGearBriefDB.ShowGearDurability == false) then
        ClearPaperDollDurability(button)
        return
    end
    if (not GetInventoryItemDurability) then return end
    local frame = GetDurabilityFrame(button)
    if (not frame or not frame.text) then return end

    local current, maxDurability = GetInventoryItemDurability(button:GetID())
    if issecretvalue and (issecretvalue(current) or issecretvalue(maxDurability)) then
        frame.text:SetText("")
        frame.textState = nil
        return
    end
    if (not current or not maxDurability or maxDurability <= 0) then
        frame.text:SetText("")
        frame.textState = nil
        return
    end

    local percentage = (current / maxDurability) * 100
    local legacySize = GetLocale():sub(1, 2) == "zh" and 11 or 9
    local size = ns and ns.DisplayStyles and ns.DisplayStyles.FontSize("Durability", nil, legacySize)
        or tonumber(QFXGearBriefDB and QFXGearBriefDB.GearDurabilityFontSize) or legacySize
    local anchor = ns and ns.DisplayStyles and ns.DisplayStyles.Anchor("Durability")
        or (QFXGearBriefDB and QFXGearBriefDB.GearDurabilityAnchorPoint) or "BOTTOM"
    local bucket = percentage > 66 and 1 or percentage > 33 and 2 or 3
    local state = anchor .. "|" .. size .. "|" .. string.format("%.0f", percentage) .. "|" .. bucket
    if frame.textState == state then return end
    frame.textState = state
    frame.text:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
    frame.text:ClearAllPoints()
    frame.text:SetWidth(0)
    ns.GearIcons.Place(frame.text, frame, anchor or "BOTTOM")
    SetDurabilityTextColor(frame.text, percentage)
    frame.text:SetFormattedText("%.0f%%", percentage)
end

local function CharacterPaperDollDurabilityUpdate()
    for _, button in ipairs(CharacterPaperDollButtons) do
        SetPaperDollDurability(button)
    end
end
PaperDollFrame:HookScript("OnShow", function(self)
    CharacterPaperDollDurabilityUpdate()
end)
LibEvent:attachEvent("PLAYER_EQUIPMENT_CHANGED", function(self)
    if (CharacterFrame:IsShown()) then
        CharacterPaperDollDurabilityUpdate()
    end
end)
LibEvent:attachEvent("UPDATE_INVENTORY_DURABILITY", function(self)
    if (CharacterFrame:IsShown()) then
        CharacterPaperDollDurabilityUpdate()
    end
end)
LibEvent:attachTrigger("GEAR_DURABILITY_DISPLAY_CHANGED", function(self)
    if (CharacterFrame:IsShown()) then
        CharacterPaperDollDurabilityUpdate()
    end
end)
LibEvent:attachTrigger("ANCHOR_POINT_CHANGED", function(self, anchorkey)
    if (anchorkey == "GearDurabilityAnchorPoint" and CharacterFrame:IsShown()) then
        CharacterPaperDollDurabilityUpdate()
    end
end)
