-- Hosts that expose individual item buttons. Keep their field names and
-- lifecycle hooks here; scoring, typography and arrow layers are shared.
local _, ns = ...
local C = ns.RecommendationCompat
local Slots = {}
ns.BagSlots = Slots
local bagnonButtons = setmetatable({}, {__mode = "k"})
local bagnonNamespace, ndClass, elvBags, paintItem
local ark, better
local arkButtons = setmetatable({}, {__mode="k"})
local arkLayout = {}

local function IsPlayerBag(bag)
    bag = C.Number(bag)
    return bag and bag >= 0 and bag <= (NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5)
end

Slots.IsPlayerBag = IsPlayerBag

local function Link(value)
    if C.Safe(value) and type(value) == "string" and value ~= "" then return value end
end

local function IsVisible(frame)
    local visible = frame.IsVisible or frame.IsShown
    return not visible or visible(frame)
end
Slots.IsVisible = IsVisible

-- Watch a hidden frame once. Re-read its current slot on show, never retain
-- a link or a temporary host item table from the skipped update.
local deferred = setmetatable({}, {__mode = "kv"})
local UpdateBetter, UpdateBagnonItem, RefreshElvUI, PaintElvSlot
local function OnSlotShown(frame)
    local source = deferred[frame]
    if not source then return end
    deferred[frame] = false
    if type(source) == "function" then
        source(frame)
    elseif source._decoration == frame then
        UpdateBetter(source)
    end
end

local function SlotVisible(frame, source, partial)
    if frame.IsForbidden and frame:IsForbidden() then return false end
    if IsVisible(frame) then
        -- A single slot/quality callback cannot satisfy a pending full repaint.
        if not partial and deferred[frame] then deferred[frame] = false end
        return true
    end
    if deferred[frame] ~= source and frame.HookScript and not InCombatLockdown() then
        if deferred[frame] == nil then frame:HookScript("OnShow", OnSlotShown) end
        deferred[frame] = source
    end
    return false
end

-- Claim the generic quality hook before Other creates a second level-110 label.
-- ElvUI also caches the Blizzard function locally, so its UpdateSlot hook below
-- is authoritative even if it never passes through our global quality hook.
function Slots.Route(button, link)
    -- These hosts finish assigning the slot after the generic quality callback.
    if button.ARK_Data and _G.ArkInventory then return true end
    if better and button.GetName then
        local name = button:GetName()
        if C.Safe(name) and type(name)=="string" and name:match("^BetterBagsItemButton%d+Decoration$") then return true end
    end
    if _G.ElvUI_ContainerFrame and button.bagFrame == _G.ElvUI_ContainerFrame
        and IsPlayerBag(button.BagID) and C.Number(button.SlotID) then
        if SlotVisible(button.bagFrame, RefreshElvUI, true) and SlotVisible(button, PaintElvSlot, true)
            and not Slots.TextCurrent(button, Link(link)) then
            ns.PaintGearLevel(button, "Bag", Link(link))
        end
        return true
    end
    local bagnon = _G.Bagnon
    if bagnon and type(bagnon.ContainerItem) == "table" and getmetatable(button) == bagnon.ContainerItem
        and IsPlayerBag(button.GetBag and button:GetBag()) then
        if SlotVisible(button, UpdateBagnonItem, true) and not Slots.TextCurrent(button, Link(link)) then
            ns.PaintGearLevel(button, "Bag", Link(link))
        end
        return true
    end
end

function UpdateBagnonItem(button)
    if not button or (button.IsForbidden and button:IsForbidden()) then return end
    if InCombatLockdown() then
        -- An empty slot may receive its first item during combat. Read the
        -- current bag and link only when the post-combat refresh runs.
        bagnonButtons[button] = true
        return
    end
    if not SlotVisible(button, UpdateBagnonItem) then
        -- The OnShow callback will put this button back in the active set.
        if deferred[button] then bagnonButtons[button] = nil end
        return
    end
    local bag = button.GetBag and C.Number(button:GetBag())
    local slot = button.GetID and C.Number(button:GetID())
    if not Slots.Wants(button, bag, slot) then return end
    local playerBag = IsPlayerBag(bag)
    local link
    if playerBag then
        local info = button.info
        if C.Safe(info) and type(info) == "table" then
            link = Link(info.hyperlink)
        end
    end
    bagnonButtons[button] = playerBag or nil
    if playerBag or ns.Forever then
        paintItem(button, link, bag, slot)
    else
        Slots.ClearArrow(button)
    end
end

local function RefreshBagnon()
    for button in pairs(bagnonButtons) do
        UpdateBagnonItem(button)
    end
end

local function RegisterBagnonProvider()
    local namespace = _G.Bagnon
    if namespace and namespace ~= bagnonNamespace and type(namespace.ContainerItem) == "table"
        and type(namespace.ContainerItem.Update) == "function" and hooksecurefunc then
        bagnonNamespace = namespace
        hooksecurefunc(namespace.ContainerItem, "Update", UpdateBagnonItem)
    end
end

local function PaintSlot(button, bag, slot, value)
    if not button or (button.IsForbidden and button:IsForbidden()) then return end
    local id = C.Number(slot)
    local link
    if IsPlayerBag(bag) and id and id > 0 then link = Link(value) end
    paintItem(button, link, C.Number(bag), id)
end

local function RefreshNDuiButton(button)
    if not SlotVisible(button, RefreshNDuiButton) or InCombatLockdown() then return end
    local bag, slot = C.Number(button.bagId), C.Number(button.slotId)
    if not Slots.Wants(button, bag, slot) then return end
    if IsPlayerBag(bag) and slot and slot > 0 and C_Container and C_Container.GetContainerItemLink then
        PaintSlot(button, bag, slot, Slots.ReadLink(bag, slot))
    else
        PaintSlot(button)
    end
end

local function RefreshNDui(pack)
    if pack ~= _G.NDui_Backpack or not pack.buttons or not SlotVisible(pack, RefreshNDui)
        or InCombatLockdown() then return end
    for _, button in pairs(pack.buttons) do RefreshNDuiButton(button) end
end

-- NDui recycles buttons and reuses a single item table. Never retain that table.
local function UpdateNDui(button, item)
    local pack = _G.NDui_Backpack
    if pack and not SlotVisible(pack, RefreshNDui, true) then return end
    if not SlotVisible(button, RefreshNDuiButton) then return end
    local link
    if C.Safe(item) and type(item) == "table" and (not canaccesstable or canaccesstable(item)) then link = item.link end
    PaintSlot(button, button.bagId, button.slotId, link)
end

-- ArkInventory uses window bag numbers, including for offline characters.
-- Only its live Bag window should ever be compared to the player's equipment.
local function UpdateArk(button, force)
    if not button or (button.IsForbidden and button:IsForbidden()) then return end
    local data = button.ARK_Data
    local loc = ark.Const.Location.Bag
    if not data or data.loc_id ~= loc then
        local previous = arkButtons[button]
        if previous then arkLayout[previous] = nil end
        arkButtons[button] = nil
        return
    end
    local bag, slot = C.Number(data.blizzard_id), C.Number(data.slot_id)
    local previous = arkButtons[button]
    if previous and previous ~= bag then arkLayout[previous] = nil end
    local layout = arkLayout[bag]
    if layout and layout[slot] ~= button then
        -- A complete remap is authoritative, including after a bag shrinks.
        -- A direct hook between scans instead signals a new or recycled button.
        if force then
            arkButtons[button] = nil
            if IsVisible(button) then PaintSlot(button) end
            return
        end
        arkLayout[bag] = nil
    end
    arkButtons[button] = bag or false
    if not force and not Slots.Wants(button, bag, slot) then return end
    if not SlotVisible(button, UpdateArk) then return end
    local window = ark.Global.Location[loc]
    local link
    if window and not window.isOffline and not window.isLocked and IsPlayerBag(bag) and slot and slot>0 then
        local record = ark.Frame_Item_GetDB(button)
        if record then link = record.h end
    end
    PaintSlot(button, bag, slot, link)
end

-- The level hook registers newly drawn buttons. Only discover pre-existing
-- buttons again when the window mapping changes or a scan was incomplete.
local function DiscoverArkBag(id, entry, window, main, partial)
    local count = C.Number(C_Container.GetContainerNumSlots(id))
    local cached = arkLayout[id]
    if partial and cached and cached.count == count and cached.entry == entry
        and cached.bag == entry.bag_id_window and cached.window == window and cached.main == main then
        return true
    end
    arkLayout[id] = nil
    local layout = setmetatable({count=count, entry=entry, bag=entry.bag_id_window, window=window, main=main},
        {__mode="v"})
    local complete = count and main and window and not window.isOffline and not window.isLocked
    for slot=1,count or 0 do
        local _, button = ark.ContainerItemNameGet(entry.loc_id_window, entry.bag_id_window, slot)
        if button then
            arkButtons[button], layout[slot] = id, button
        else
            complete = false
        end
    end
    if complete then arkLayout[id] = layout end
    return false
end

local function RefreshArk(batch, related)
    local main, mainHidden
    if type(ark.Frame_Main_Get) == "function" then
        local loc = ark.Const and ark.Const.Location and ark.Const.Location.Bag
        local ok, frame = pcall(ark.Frame_Main_Get, loc)
        local visible = ok and frame and (frame.IsVisible or frame.IsShown)
        if type(visible) == "function" then
            local shownOk, shown = pcall(visible, frame)
            if shownOk and shown == false then mainHidden = true
            elseif shownOk and shown then main = frame end
        end
    end
    local map = ark.Global.Map and ark.Global.Map.Blizzard
    local window = ark.Global.Location[ark.Const.Location.Bag]
    local partial = type(batch) == "table" and main and window and not window.isOffline and not window.isLocked
    local stable = partial
    if not mainHidden and map and ark.ContainerItemNameGet and C_Container and C_Container.GetContainerNumSlots then
        for id=0,(NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5) do
            local entry = map[id]
            if entry and entry.loc_id_window == ark.Const.Location.Bag then
                if not DiscoverArkBag(id, entry, window, main, partial) then stable = false end
            else
                if arkLayout[id] then stable = false end
                arkLayout[id] = nil
            end
        end
    else
        if next(arkLayout) then arkLayout = {} end
        stable = false
    end
    -- A related comparison (e.g. paired weapons) may affect another bag.
    -- Otherwise use only the changed bags once all mapped buttons are known.
    if stable and not related then
        for id in pairs(batch) do
            local layout = arkLayout[id]
            if not layout then stable = false; break end
            for slot=1,layout.count do
                local button = layout[slot]
                if not button then arkLayout[id] = nil; break end
                UpdateArk(button)
            end
            if not arkLayout[id] then stable = false; break end
        end
        if stable then return end
    end
    for button in pairs(arkButtons) do
        UpdateArk(button, not stable)
    end
end

-- BetterBags draws the visible icon on the decoration, separate from its
-- interaction button. Empty draws can return before the item/Updated message.
function UpdateBetter(item)
    local button = item._decoration
    if not button or not SlotVisible(button, item) then return end
    local data = item.drawnAs=="item" and not item.released and item.currentData
    if not data or data.isItemEmpty then
        PaintSlot(button)
        return
    end
    if Slots.Wants(button, C.Number(data.bagid), C.Number(data.slotid)) then
        PaintSlot(button, data.bagid, data.slotid, data.itemInfo and data.itemInfo.itemLink)
    end
end

local function RegisterExtraBags()
    local ai = _G.ArkInventory
    if ai and ai~=ark and ai.Frame_Item_Update_Level and ai.Frame_Item_GetDB then
        ark=ai
        arkLayout, arkButtons = {}, setmetatable({}, {__mode="k"})
        hooksecurefunc(ai,"Frame_Item_Update_Level",function(button) UpdateArk(button) end)
    end
    if better then return end
    local ace = LibStub and LibStub.libs and LibStub:GetLibrary("AceAddon-3.0", true)
    local addon = ace and ace:GetAddon("BetterBags",true)
    local frames = addon and addon:GetModule("ItemFrame",true)
    local proto = frames and frames.itemProto
    if proto and proto.SetItemFromData and proto.ResetVisuals and proto.SetFreeSlots then
        better=frames
        hooksecurefunc(proto,"SetItemFromData",UpdateBetter)
        hooksecurefunc(proto,"ResetVisuals",UpdateBetter)
        hooksecurefunc(proto,"SetFreeSlots",UpdateBetter)
    end
end

function PaintElvSlot(button, bagID, slotID)
    if not button or not SlotVisible(button, PaintElvSlot) then return end
    if not bagID then
        -- A deferred button may have been reused while its parent was hidden.
        if not elvBags or button.bagFrame ~= elvBags.BagFrame then return end
        bagID, slotID = button.BagID, button.SlotID
    end
    if Slots.Wants(button, bagID, slotID) then PaintSlot(button, bagID, slotID, button.itemLink) end
end

local function UpdateElvUI(module, frame, bagID, slotID)
    if not frame or frame ~= module.BagFrame or not IsPlayerBag(bagID) or not C.Number(slotID) then return end
    if not SlotVisible(frame, RefreshElvUI, true) then return end
    local bag = frame.Bags and frame.Bags[bagID]
    if bag then PaintElvSlot(bag[slotID], bagID, slotID) end
end

function RefreshElvUI(frame)
    if not elvBags or frame ~= elvBags.BagFrame or not frame.Bags or not SlotVisible(frame, RefreshElvUI)
        or InCombatLockdown() then return end
    for id = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5) do
        local bag = frame.Bags[id]
        if bag then
            for slot = 1, (bag.numSlots or #bag) do PaintElvSlot(bag[slot], id, slot) end
        end
    end
end

function Slots.Register(drawItem)
    if not hooksecurefunc then return end
    paintItem = drawItem
    RegisterBagnonProvider()
    RegisterExtraBags()
    local pack = _G.NDui_Backpack
    -- buttonClass is assigned only on first open. Look up the existing prototype
    -- without asking cargBags to create or initialize anything.
    local class = pack and (pack.buttonClass or (pack.GetClass and pack:GetClass("ItemButton")))
    if class and class ~= ndClass and type(class.OnUpdateButton) == "function" then
        hooksecurefunc(class, "OnUpdateButton", UpdateNDui)
        ndClass = class
    end
    local engine = _G.ElvUI and _G.ElvUI[1]
    local module = engine and engine.GetModule and engine:GetModule("Bags", true)
    if module and module ~= elvBags and type(module.UpdateSlot) == "function" then
        hooksecurefunc(module, "UpdateSlot", UpdateElvUI)
        elvBags = module
    end
end

-- Reuse the existing coalesced equipment/load/combat refresh. Also covers
-- populated slots that predate our hooks, with no timers owned by adapters.
function Slots.Refresh(batch, related)
    Slots.fullRefresh = not batch
    RefreshBagnon()
    if ark then RefreshArk(batch, related) end
    if better and better.buttonsBySlotkey then
        for _,item in pairs(better.buttonsBySlotkey) do
            UpdateBetter(item)
        end
    end
    local pack = _G.NDui_Backpack
    if ndClass and pack then RefreshNDui(pack) end
    local frame = elvBags and elvBags.BagFrame
    if frame then RefreshElvUI(frame) end
    Slots.fullRefresh = nil
end
