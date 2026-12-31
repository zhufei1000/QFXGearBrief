local _, ns = ...
local R = ns.ForeverUpgrades or ns.Recommendations
local C = R.C

local arrows = setmetatable({}, {__mode = "k"})
local bagLinks = setmetatable({}, {__mode = "k"})
local hookedBags = setmetatable({}, {__mode = "k"})
local baganatorCorners = setmetatable({}, {__mode = "k"})
local baganatorButtons = setmetatable({}, {__mode = "k"})
local ellesmereBags, baganatorFilterAPI, baganatorWidgetAPI, refreshTimer
local pluginID = "QFXGearBrief"
local pluginLabel = "QFX GearBrief"
local upgradeArrowAtlas = "bags-greenarrow"
local fallbackArrow = ns.Forever and C_Texture and C_Texture.GetAtlasInfo
    and not C_Texture.GetAtlasInfo(upgradeArrowAtlas) and "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up"
local styles = ns.DisplayStyles
local arrowPoint, arrowWidth, arrowHeight, arrowLevel, stylePending
local pendingInvalidation, pendingClearItems
local pendingSlots

local Slots = ns.BagSlots
local IsPlayerBag = Slots.IsPlayerBag
local painted = setmetatable({}, {__mode="k"})
local epoch, changedBags, queuedBags, activeBags = 0
local bagDecisions, storeDecision

local function CreateUpgradeArrow(parent)
    local arrow = parent:CreateTexture(nil, "OVERLAY", nil, 7)
    arrow:SetBlendMode("BLEND")

    local shadow = parent:CreateTexture(nil, "OVERLAY", nil, 6)
    if fallbackArrow then
        arrow:SetTexture(fallbackArrow)
        shadow:SetTexture(fallbackArrow)
        arrow:SetVertexColor(.1,1,.1)
    else
        arrow:SetAtlas(upgradeArrowAtlas)
        shadow:SetAtlas(upgradeArrowAtlas)
    end
    shadow:SetPoint("CENTER", arrow, "CENTER", 0, -0.5)
    shadow:SetVertexColor(0, 0, 0, 0.9)
    arrow.shadow = shadow
    return arrow
end

-- Providers may recycle buttons or change their text overlay level in place.
local function SyncArrowLevel(layer, textParent)
    local target = textParent:GetFrameLevel() + arrowLevel
    if layer:GetFrameLevel() ~= target then layer:SetFrameLevel(target) end
end

-- Only resolve geometry on creation or an explicit style change.
local function ReadArrowStyle()
    arrowPoint = styles.ArrowValue("UpgradeArrowPoint")
    arrowHeight = styles.ArrowValue("UpgradeArrowSize")
    arrowWidth = math.floor(arrowHeight * 19 / 21 + 0.5)
    arrowLevel = styles.ArrowValue("UpgradeArrowLevel")
end

local function ApplyArrowStyle(arrow, layer, textParent, corner)
    if not arrowPoint then ReadArrowStyle() end
    local point, width, height = arrowPoint, arrowWidth, arrowHeight
    SyncArrowLevel(layer, textParent)
    arrow:ClearAllPoints()
    arrow.shadow:SetSize(width + 2, height + 2)
    if corner and point == "AUTO" then
        corner:SetSize(width, height)
        arrow:SetAllPoints()
        return
    end
    if corner then corner:SetSize(19, 21) end
    if point == "AUTO" then point = arrow.defaultPoint end
    local x = point:find("LEFT") and 1 or point:find("RIGHT") and -1 or 0
    local y = point:find("TOP") and -1 or point:find("BOTTOM") and 1 or 0
    arrow:SetSize(width, height)
    -- Baganator's corner can move independently of the full-icon overlay.
    arrow:SetPoint(point, corner and textParent or layer, point, x, y)
end

local function RefreshArrowStyle()
    stylePending = InCombatLockdown()
    if stylePending then return end
    ReadArrowStyle()
    for _, arrow in pairs(arrows) do
        ApplyArrowStyle(arrow, arrow.layer, arrow.layer:GetParent())
    end
    for corner in pairs(baganatorCorners) do
        ApplyArrowStyle(corner.upgradeArrow, corner.arrowLayer, corner.overlay, corner)
    end
end

-- A layer may move even if visibility did not change. Always sync the level,
-- but change both textures only on a visibility transition.
local function ShowArrow(arrow, layer, parent, shown)
    if shown then SyncArrowLevel(layer, parent) end
    if arrow.lastShown == shown then return end
    arrow.lastShown = shown
    arrow:SetShown(shown)
    arrow.shadow:SetShown(shown)
end

local function PaintArrow(button, parent, shouldShow, bottomRight)
    local arrow = arrows[button]
    if shouldShow and not arrow then
        -- Text renders above textures on the same frame, even at OVERLAY 7.
        local layer = CreateFrame("Frame", nil, parent)
        layer:SetAllPoints(parent)
        arrow = CreateUpgradeArrow(layer)
        arrow.layer = layer
        arrow.defaultPoint = bottomRight and "BOTTOMRIGHT" or "TOPLEFT"
        ApplyArrowStyle(arrow, layer, parent)
        arrows[button] = arrow
    elseif shouldShow and arrow.layer:GetParent() ~= parent then
        arrow.layer:SetParent(parent)
        arrow.layer:ClearAllPoints()
        arrow.layer:SetAllPoints(parent)
    end
    if arrow then ShowArrow(arrow, arrow.layer, parent, shouldShow) end
end

function Slots.ClearArrow(button)
    painted[button] = nil
    PaintArrow(button, button, false)
end

local function Current(state)
    return state and state.epoch == epoch and
        (not state.group or state.revision == R:BagGroupRevision(state.group))
end

-- All bag buttons and Baganator searches share the same bounded cache.
-- Share only resolved decisions, keyed by the full link, never by item ID.
local function BagDecision(link, key)
    if bagDecisions then
        local result = bagDecisions[link]
        if result ~= nil then
            if result == true or result == false then return result, true end
            if result.revision == R:BagGroupRevision(result.group) then
                return result.upgrade, true, result.group, result.revision
            end
        end
    end
    local upgrade = R:IsGearUpgrade(link)
    local ready, group, revision = R:BagDisplayState(link, key)
    if ready then
        if not bagDecisions then bagDecisions, storeDecision = ns.NewGearItemCache() end
        storeDecision(link, group and {group=group, revision=revision, upgrade=upgrade} or upgrade)
    end
    return upgrade, ready, group, revision
end

local function SearchBaganator(link)
    if InCombatLockdown() or not C.Safe(link) or type(link) ~= "string" or link == "" then return false end
    return (BagDecision(link))
end

-- Only the changed containers need a link lookup. A weapon partner or the
-- winner for an empty equipment slot may live in another container.
function Slots.Wants(button, bag, slot)
    if not activeBags or activeBags[bag] then return true end
    local state = painted[button]
    return not state or state.bag ~= bag or state.slot ~= slot or not Current(state)
end

function Slots.ReadLink(bag, slot)
    if activeBags and R.SnapshotBagLink then
        local cached = R:SnapshotBagLink(bag, slot)
        if cached ~= nil then return cached end
    end
    local ok, link = pcall(C_Container.GetContainerItemLink, bag, slot)
    if ok and C.Safe(link) then return link end
end

function Slots.TextCurrent(button, link)
    local state = painted[button]
    if not state then return false end
    if state.epoch == epoch and state.link == link and not InCombatLockdown() then return true end
    -- A transient empty quality update may clear text before the final host callback.
    state.epoch = nil
    return false
end

local function NonEquipment(link, key)
    local facts = key and ns.CachedGearFacts and ns.CachedGearFacts(key)
    if facts then return facts.level == false end
    if C_Item and C_Item.GetItemInfoInstant then
        local id, _, _, location = C_Item.GetItemInfoInstant(link)
        return C.Number(id) and C.Safe(location) and location == ""
    end
end

local function PaintBagItem(button, link, bag, slot, parent, corner)
    if not C.Safe(link) or type(link) ~= "string" or link == "" then link = nil end
    local target = parent or button
    local state = painted[button]
    if InCombatLockdown() then
        painted[button] = nil
        if ns.PaintGearLevel then ns.PaintGearLevel(button, "Bag", link, parent) end
        return false
    end
    if not Slots.fullRefresh and state and state.link == link and state.bag == bag and state.slot == slot
        and state.parent == parent and Current(state) then
        local arrow = corner and corner.upgradeArrow or arrows[button]
        if arrow and arrow.lastShown then SyncArrowLevel(corner and corner.arrowLayer or arrow.layer, target) end
        return state.upgrade
    end
    if not state then state = {}; painted[button] = state end
    if ns.PaintGearLevel then ns.PaintGearLevel(button, "Bag", link, parent) end
    -- Only the equipment classification is intrinsic to a resolved link.
    -- A forced pass must still re-evaluate the recommendation.
    local key, gear
    if link then
        if state.link == link and state.key then
            key, gear = state.key, state.gear
        else
            key = link:sub(1,5) == "item:" and link or link:match("|H(item:[^|]+)|h")
            gear = not NonEquipment(link, key)
        end
    end
    local upgrade, ready, group, revision = false, true
    if gear then upgrade, ready, group, revision = BagDecision(link, key) end
    state.link, state.bag, state.slot, state.parent = link, bag, slot, parent
    state.key, state.gear = ready and key or nil, gear
    state.epoch, state.group, state.revision, state.upgrade = ready and epoch or nil, group, revision, upgrade
    if not corner then PaintArrow(button, target, upgrade, parent ~= nil) end
    return upgrade
end

-- The native UpdateItems pass has already fetched the complete link. Consume
-- it once, and re-read the slot on independent refreshes or missed hooks.
function ns.RecordBagLink(button, link)
    local frame = button.containerFrame
    if hookedBags[frame] then
        if not Slots.IsVisible(frame) then
            hookedBags[frame] = "deferred"
            bagLinks[button] = nil
            return
        end
        -- false denotes an empty slot, nil means no snapshot was recorded.
        if link == nil then bagLinks[button] = false
        elseif type(link) == "string" then bagLinks[button] = link
        else bagLinks[button] = nil end
    end
end

local function PaintNativeBag(frame, independent)
    if (frame.IsForbidden and frame:IsForbidden()) or InCombatLockdown() then return end
    if not Slots.IsVisible(frame) then
        hookedBags[frame] = "deferred"
        return
    end
    -- Ignore any quality snapshots left over from a previous opening.
    if hookedBags[frame] == "deferred" then
        independent = true
        hookedBags[frame] = true
    end
    if not (C_Container and C_Container.GetContainerItemLink) then return end
    if ns.Forever and not frame.EnumerateValidItems then
        local name, bag = frame:GetName(), C.Number(frame:GetID())
        if not name or not IsPlayerBag(bag) then return end
        for index = 1, C_Container.GetContainerNumSlots(bag) do
            local button = _G[name .. "Item" .. index]
            if button then
                local slot = C.Number(button:GetID())
                if Slots.Wants(button, bag, slot) then
                    local link = slot and slot > 0 and Slots.ReadLink(bag, slot)
                    PaintBagItem(button, link, bag, slot)
                end
            end
        end
        return
    end
    for _, button in frame:EnumerateValidItems() do
        if button and not (button.IsForbidden and button:IsForbidden()) then
            local bag, slot = button.GetBagID and button:GetBagID(), C.Number(button:GetID())
            if ns.Forever and not button.GetBagID then bag=frame:GetID() end
            bag = C.Number(bag)
            if Slots.Wants(button, bag, slot) then
                local link
                if IsPlayerBag(bag) and slot and slot > 0 then
                    if not independent then link = bagLinks[button] end
                    if link == nil then link = Slots.ReadLink(bag, slot) end
                end
                PaintBagItem(button, link, bag, slot)
            end
            bagLinks[button] = nil
        end
    end
end

local function NativeBagShown(bag)
    if ns.Forever or hookedBags[bag] == "deferred" then PaintNativeBag(bag, true) end
end

local function UpdateNativeBag(bag)
    if not bag or (bag.IsForbidden and bag:IsForbidden()) then return end
    if not ns.Forever and (type(bag.UpdateItems) ~= "function"
        or type(bag.EnumerateValidItems) ~= "function") then return end
    if not hookedBags[bag] then
        if type(bag.UpdateItems) == "function" then hooksecurefunc(bag, "UpdateItems", PaintNativeBag) end
        if bag.HookScript then bag:HookScript("OnShow", NativeBagShown) end
        hookedBags[bag] = true
    end
    PaintNativeBag(bag, true)
end

local function PaintEllesmereItem(button, data)
    if not button or button:IsForbidden() then return end
    local valid = C.Safe(data) and type(data) == "table"
    local bag, slot = valid and C.Number(data.bag), valid and C.Number(data.slot)
    local link = bag and slot and slot > 0 and C.Safe(data.itemLink) and data.itemLink
    local playerBag = IsPlayerBag(bag)
    local parent = button._textOverlay or button
    if playerBag then
        PaintBagItem(button, link, bag, slot, parent)
    else
        painted[button] = nil
        if ns.PaintGearLevel then ns.PaintGearLevel(button, "Bank", link, parent) end
        if not InCombatLockdown() then PaintArrow(button, parent, false, true) end
    end
end

local function BaganatorBagLink(details)
    if not C.Safe(details) or type(details) ~= "table" then return end
    local location = details.itemLocation
    if not C.Safe(location) or type(location) ~= "table" then return end
    local slot = C.Number(location.slotIndex)
    if not IsPlayerBag(location.bagID) or not slot or slot <= 0 then return end
    local link = details.itemLink
    if not C.Safe(link) or type(link) ~= "string" or link == "" then return end
    return link, location.bagID, slot
end

local function UpdateBaganatorCorner(corner, details)
    local button = baganatorButtons[corner]
    if not button then return false end
    local link, bag, slot = BaganatorBagLink(details)
    local overlay = corner.overlay
    local arrowShown = PaintBagItem(button, link, bag, slot, overlay, corner)
    local textShown = ns.HasGearLevelText and ns.HasGearLevelText(button) or false
    ShowArrow(corner.upgradeArrow, corner.arrowLayer, overlay, arrowShown)
    return textShown or arrowShown
end

local function CreateBaganatorCorner(button)
    local corner = CreateFrame("Frame", nil, button)
    -- Keep Baganator's corner widget separate from the full-icon text overlay.
    -- Hiding or repositioning the corner frame then cannot clip or move QFX text.
    local overlay = CreateFrame("Frame", nil, corner)
    overlay:SetAllPoints(button)
    -- Text on the overlay is a child frame above the corner widget. Keep the
    -- upgrade arrow in its own frame level above all QFX slot and level text.
    local arrowLayer = CreateFrame("Frame", nil, overlay)
    arrowLayer:SetAllPoints(corner)
    local arrow = CreateUpgradeArrow(arrowLayer)
    ApplyArrowStyle(arrow, arrowLayer, overlay, corner)
    corner.overlay = overlay
    corner.arrowLayer = arrowLayer
    corner.upgradeArrow = arrow
    baganatorCorners[corner] = true
    baganatorButtons[corner] = button
    return corner
end

local function RegisterBagProviders()
    local bags = _G.EUI_Bags
    if bags and bags ~= ellesmereBags and type(bags.RegisterItemOverlayIcon) == "function" then
        bags.RegisterItemOverlayIcon(pluginID, PaintEllesmereItem)
        ellesmereBags = bags
    end
    Slots.Register(PaintBagItem)
    local api = _G.Baganator and _G.Baganator.API
    if api and api ~= baganatorFilterAPI and type(api.RegisterUpgradePlugin) == "function" then
        api.RegisterUpgradePlugin(pluginLabel, pluginID, SearchBaganator)
        baganatorFilterAPI = api
    end
    if api and api ~= baganatorWidgetAPI and type(api.RegisterCornerWidget) == "function" then
        api.RegisterCornerWidget(pluginLabel, pluginID, UpdateBaganatorCorner, CreateBaganatorCorner,
            {corner = "bottom_right", priority = 2})
        baganatorWidgetAPI = api
    end
    return api
end

local function RefreshBaganator(api, widgetsOnly)
    if not (api and api.RequestItemButtonsRefresh) then return end
    local widgetActive = api == baganatorWidgetAPI and api.IsCornerWidgetActive and api.IsCornerWidgetActive(pluginID)
    local filterActive = not widgetsOnly and api == baganatorFilterAPI and api.IsUpgradePluginActive and api.IsUpgradePluginActive(pluginID)
    if not (widgetActive or filterActive) then return end

    local constants = _G.Baganator.Constants
    local reasons = constants and constants.RefreshReason
    if not reasons then
        api.RequestItemButtonsRefresh()
        return
    end
    local refresh = {}
    if widgetActive then refresh[#refresh + 1] = reasons.ItemWidgets end
    if filterActive then refresh[#refresh + 1] = reasons.Searches end
    api.RequestItemButtonsRefresh(refresh)
end

local libEvent = LibStub and LibStub.GetLibrary and LibStub:GetLibrary("LibEvent.7000")
if ns.UpgradeItems and libEvent and libEvent.attachEvent then
    libEvent:attachEvent("ITEM_CHANGED", function(_, previous, current)
        bagDecisions, storeDecision = nil, nil
        local key = ns.UpgradeItems.Key(current)
        if ns.UpgradeItems.Forget(key) then R:InvalidateGearUpgrades() end
    end)
end
if libEvent and libEvent.attachTrigger then
    libEvent:attachTrigger("UPGRADE_ARROW_STYLE_CHANGED", RefreshArrowStyle)
    libEvent:attachTrigger("ITEMLEVEL_DISPLAY_CHANGED", function(_, changed)
        if InCombatLockdown() or refreshTimer then return end
        local scope = ns.DisplayStyles.Scope(changed)
        if scope and scope ~= "Bag" then return end
        -- Changing text cannot affect the upgrade search filter.
        RefreshBaganator(RegisterBagProviders(), true)
    end)
end

-- nil forces a repaint. true compares every bag, a set limits the pass to
-- BAG_UPDATE's bag IDs. A full request always wins a coalesced batch.
function R:RequestGearUpgradeDisplay(bags)
    if not bags then bagDecisions, storeDecision = nil, nil end
    if InCombatLockdown() then return end
    if not bags then
        epoch = epoch + 1
        queuedBags = nil
    elseif not refreshTimer then
        queuedBags = bags
    elseif queuedBags and queuedBags ~= true then
        if bags == true then queuedBags = true
        else for bag in pairs(bags) do queuedBags[bag] = true end end
    end
    if refreshTimer then return end
    refreshTimer = C_Timer.NewTimer(0.2, function()
        local batch = queuedBags
        refreshTimer, queuedBags = nil, nil
        if InCombatLockdown() then return end
        activeBags = type(batch) == "table" and batch or nil
        local baganatorAPI = RegisterBagProviders()
        if hooksecurefunc then
            UpdateNativeBag(ContainerFrameCombinedBags)
            for index = 1, (NUM_TOTAL_BAG_FRAMES or NUM_CONTAINER_FRAMES or 0) do
                UpdateNativeBag(_G["ContainerFrame" .. index])
            end
        end
        -- These hosts already refresh changed items. Ask for an extra pass
        -- only when other items can be affected, or the scope is unknown.
        local refreshHosts = not activeBags or (R.HasBagComparisons and R:HasBagComparisons())
        if refreshHosts and ellesmereBags and ellesmereBags:IsVisible() and ellesmereBags.RefreshInventory then
            ellesmereBags:RefreshInventory()
        end
        Slots.Refresh(batch, refreshHosts)
        activeBags = nil
        if refreshHosts then RefreshBaganator(baganatorAPI) end
    end)
end

local function AddUpgradeLine(tooltip, data)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
    if InCombatLockdown() or tooltip:IsForbidden() then return end
    if tooltip.GetPrimaryTooltipData and (not ns.Forever or data~=nil) then
        local primary = tooltip:GetPrimaryTooltipData()
        if not C.Safe(primary) or not C.Safe(data) or primary ~= data then return end
    end
    local owner = tooltip:GetOwner()
    local name = owner and owner.GetName and owner:GetName()
    if C.Safe(name) and type(name) == "string" and name:match("^Character%u") then return end
    local _, link = tooltip:GetItem()
    local reason = R:GearUpgradeReason(link)
    if reason then
        local label = R.L.gearUpgrade
        if R.L[reason] then label = label .. " · " .. R.L[reason] end
        tooltip:AddLine(" ")
        local icon = fallbackArrow and "|T"..fallbackArrow..":18:18:0:0:0:0:0:0:0:0:25:255:25|t" or "|A:" .. upgradeArrowAtlas .. ":18:18|a"
        tooltip:AddLine(icon .. " " .. label, 1, 1, 1)
    end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, AddUpgradeLine)
elseif ns.Forever then
    for _, tooltip in ipairs({GameTooltip,ItemRefTooltip}) do
        if tooltip.HookScript and (not tooltip.HasScript or tooltip:HasScript("OnTooltipSetItem")) then
            tooltip:HookScript("OnTooltipSetItem",AddUpgradeLine)
        end
    end
end

local function InvalidateOrDefer(clearItems)
    if InCombatLockdown() then
        pendingInvalidation = true
        if clearItems then pendingClearItems = true end
    else
        R:InvalidateGearUpgrades(clearItems)
    end
end

function R:GearUpgradeOnEvent(event, arg)
    if event == "PLAYER_REGEN_ENABLED" and stylePending then RefreshArrowStyle() end
    if event == "BAG_UPDATE" then
        local bag = C.Number(arg)
        if not bag then
            changedBags = false
        elseif IsPlayerBag(bag) and changedBags ~= false then
            changedBags = changedBags or {}
            changedBags[bag] = true
        end
        return true
    elseif event == "BAG_UPDATE_DELAYED" then
        local bags = changedBags
        changedBags = nil
        self:InvalidateUpgradeBags(bags or nil)
    elseif event == "PLAYER_LOGIN" then
        self:RequestGearUpgradeDisplay()
    elseif event == "PLAYER_REGEN_DISABLED" then
        epoch = epoch + 1
        for _, arrow in pairs(arrows) do
            if arrow.lastShown then
                arrow.lastShown = false
                arrow:Hide()
                arrow.shadow:Hide()
            end
        end
        for corner in pairs(baganatorCorners) do corner:Hide() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        local changed = pendingSlots
        pendingSlots = nil
        if pendingInvalidation then
            local clearItems = pendingClearItems
            pendingInvalidation, pendingClearItems = nil, nil
            self:InvalidateGearUpgrades(clearItems)
        else
            if changed then
                for slot in pairs(changed) do self:InvalidateEquipmentSlot(slot) end
            end
            -- Combat entry already expired the button visuals. Restore every
            -- visible slot without discarding valid full-link decisions.
            self:RequestGearUpgradeDisplay(true)
        end
    elseif event == "ADDON_LOADED" then
        if C.Safe(arg) and (arg == "Baganator" or arg == "Bagnon" or arg == "NDui"
            or arg == "ArkInventory" or arg == "BetterBags"
            or arg == "ElvUI" or arg == "EllesmereUIBags" or arg == "Blizzard_UIPanels_Game") then
            self:RequestGearUpgradeDisplay()
        elseif C.Safe(arg) and type(arg) == "string" and arg:match("^QFXGearData") then
            self:InvalidateGearUpgrades()
        end
    elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_LEVEL_UP" then
        InvalidateOrDefer(true)
    elseif event == "CURRENCY_DISPLAY_UPDATE" then
        if C.Safe(arg) and (arg == nil or arg == ns.upgradeCatalyst.currencyID) then InvalidateOrDefer() end
        return true
    elseif event == "ITEM_CONVERSION_DATA_READY" then
        InvalidateOrDefer()
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        local slot = C.Number(arg)
        if not slot or slot < 1 or slot > 19 or slot % 1 ~= 0 or not self.InvalidateEquipmentSlot then
            InvalidateOrDefer()
        elseif InCombatLockdown() then
            pendingSlots = pendingSlots or {}
            pendingSlots[slot] = true
        else
            self:InvalidateEquipmentSlot(slot)
        end
    elseif event == "TRAIT_CONFIG_UPDATED" or event == "PLAYER_TALENT_UPDATE"
        or (event == "PLAYER_SPECIALIZATION_CHANGED" and C.Safe(arg) and arg == "player") then
        InvalidateOrDefer()
    end
end
