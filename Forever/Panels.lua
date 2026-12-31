-- Follow the native inspection only. Do not initiate additional inspect requests.
local _, ns = ...
local events = LibStub:GetLibrary("LibEvent.7000")
local read = ns.Readable
local own = {key = "ShowCharacterItemSheet"}
local other = {key = "ShowInspectItemSheet"}

-- Compare actual tab rectangles in the list's coordinate system. The native
-- container can stay on the right even after another addon reparents its tabs.
local GAP = 6
local function bounds(region, scale)
    local x, y, w, h = region:GetRect()
    x, y, w, h = read(x), read(y), read(w), read(h)
    local s = read(region:GetEffectiveScale())
    if not x or not y or not w or not h or not s or s <= 0 or w <= 0 or h <= 0 then return end
    local ratio = s / scale
    return x * ratio, y * ratio, (x + w) * ratio, (y + h) * ratio
end

local function align(view)
    local frame, host = view.list, view.host
    if not frame or not read(frame:IsVisible()) then return end
    if InCombatLockdown() then view.layoutPending = true; return end
    view.layoutPending = nil
    local scale = read(frame:GetEffectiveScale())
    local width = read(frame:GetWidth())
    if not scale or scale <= 0 or not width then return end
    local _, bottom, edge, top = bounds(host, scale)
    if not edge then return end
    local bar = host.ModeTabs
    local tabs = bar and bar.Tabs
    -- Reuse the spans if clearing one column moves the list into another.
    local spans, count = view.spans, 0
    if tabs then
        for _, tab in ipairs(tabs) do
            if not tab:IsForbidden() and read(tab:IsVisible()) and read(tab:GetEffectiveAlpha()) ~= 0 then
                local left, low, right, high = bounds(tab, scale)
                if left and high > bottom and low < top and right > edge then
                    spans[count + 1], spans[count + 2] = left - edge, right - edge
                    count = count + 2
                end
            end
        end
    end
    local offset = GAP
    for pass = 1, count, 2 do
        local before = offset
        for i = 1, count, 2 do
            if spans[i] < offset + width then
                offset = math.max(offset, spans[i + 1] + GAP)
            end
        end
        if offset == before then break end
    end
    if view.offset ~= offset then
        view.offset = offset
        frame:ClearAllPoints()
        frame:SetPoint("BOTTOMLEFT", host, "BOTTOMRIGHT", offset, 0)
        frame:SetPoint("TOPLEFT", host, "TOPRIGHT", offset, 0)
    end
    ns.LayoutForeverSets(frame, width, top - bottom, scale)
end

-- Movement often consists of ClearAllPoints plus several SetPoint calls.
-- Defer the measurement until those calls finish, without rescanning gear.
local function requestLayout(view)
    if view.layoutQueued or not view.list or not read(view.list:IsVisible()) then return end
    if InCombatLockdown() then view.layoutPending = true; return end
    view.layoutQueued = true
    C_Timer.After(0, function()
        view.layoutQueued = nil
        align(view)
    end)
end

local moves = {"SetPoint", "ClearAllPoints", "SetAllPoints", "SetParent", "SetScale", "SetAlpha"}
local function watchLayout(view, region)
    if not region or view.watched[region] or region:IsForbidden() then return end
    view.watched[region] = true
    region:HookScript("OnSizeChanged", view.changed)
    if region == view.list then return end
    region:HookScript("OnShow", view.changed)
    region:HookScript("OnHide", view.changed)
    for _, method in ipairs(moves) do
        if region[method] then hooksecurefunc(region, method, view.changed) end
    end
end

-- Populate badges before the shared renderer measures the equipment columns.
function ns.PrepareForeverBadges(frame, parent)
    local view = parent == PaperDollFrame and own or parent == InspectFrame and other
    if view then ns.UpdateRaidBuild(frame, view) end
end

events:attachTrigger("INSPECT_FRAME_SHOWN", function(_, frame, parent)
    local view = parent == PaperDollFrame and own or parent == InspectFrame and other
    if not view then return end
    view.host = view == own and CharacterFrame or InspectFrame
    view.list = frame
    if not view.changed then
        view.spans = {}
        view.changed = function() requestLayout(view) end
        view.watched = setmetatable({}, {__mode = "k"})
    end
    watchLayout(view, frame)
    watchLayout(view, view.host)
    local bar = view.host.ModeTabs
    watchLayout(view, bar)
    if bar and bar.Tabs then
        for _, tab in ipairs(bar.Tabs) do watchLayout(view, tab) end
    end
    -- The shared renderer restores its default anchor on every list rebuild.
    view.offset = nil
    align(view)
    requestLayout(view)
end)

events:attachEvent("UI_SCALE_CHANGED, DISPLAY_SIZE_CHANGED", function()
    requestLayout(own)
    requestLayout(other)
end)

local function visible(parent)
    return parent and parent:IsShown() and parent:IsVisible()
end

local function average(unit)
    local level
    if unit == "player" then
        level = read(select(2, GetAverageItemLevel()))
    else
        level = read(C_PaperDollInfo.GetInspectItemLevel(unit))
    end
    if type(level) == "number" and level > 0 then return level end
end

local function refresh(view, attempt)
    local parent = view.parent
    if not visible(parent) then return end
    if InCombatLockdown() then view.pending = true; return end
    local db = QFXGearBriefDB
    if not db then return end
    local frame = parent.inspectFrame
    local unit = view == own and "player" or read(parent.unit)
    local guid = unit and read(UnitGUID(unit))
    if not guid or (view == other and guid ~= view.guid) then
        if frame then frame:Hide() end
        ns.RefreshEquipmentIcons(view == own, nil)
        return
    end
    local enabled = db.EnableGearLists and db[view.key]
    if not enabled or (frame and not frame:IsShown() and not view.open) then
        if frame then frame:Hide() end
        ns.RefreshEquipmentIcons(view == own, unit)
        return
    end
    local openingInspect = view == other and view.open
    view.open = nil
    local level = average(unit)
    frame = ShowInspectItemListFrame(unit, parent, level)
    ns.RefreshEquipmentIcons(view == own, unit, frame and frame.slotCache)
    if not frame or attempt >= 5 then return end
    if frame.awaitingItems or not level or (openingInspect and attempt == 0) then
        local generation = view.generation
        C_Timer.After(0.15 * (attempt + 1), function()
            if generation == view.generation then refresh(view, attempt + 1) end
        end)
    end
end

local function queue(view)
    if view.queued then return end
    view.queued = true
    view.generation = (view.generation or 0) + 1
    C_Timer.After(0, function()
        view.queued = nil
        refresh(view, 0)
    end)
end

local function watch(view, parent)
    if not parent or view.parent == parent then return end
    view.parent = parent
    parent:HookScript("OnShow", function()
        view.open, view.newSession = true, true
        queue(view)
    end)
    parent:HookScript("OnHide", function()
        view.open,view.inspectPoints = nil,nil
        view.guid, view.pending, view.generation = nil, nil, (view.generation or 0) + 1
    end)
end
ns.CharacterDetails.Watch(function()
    if visible(own.parent) then queue(own) end
end)
watch(own, PaperDollFrame)
watch(other, InspectFrame)
events:attachEvent("ADDON_LOADED", function(_, name)
    if read(name) == "Blizzard_InspectUI" then watch(other, InspectFrame) end
end)
events:attachEvent("INSPECT_READY", function(_, guid)
    local unit = InspectFrame and read(InspectFrame.unit)
    guid = read(guid)
    if unit and guid and read(UnitGUID(unit)) == guid then
        if other.guid ~= guid then other.open,other.newSession = true,true end
        other.inspectPoints = ns.ForeverInspectPoints(unit)
        other.guid, other.talentsDirty = guid, true
        queue(other)
    end
end)
local function updatePlayerBuild()
    own.talentsDirty = true
    if visible(own.parent) and own.list and visible(own.list) then
        if InCombatLockdown() then own.pending = true
        else
            ns.UpdateRaidBuild(own.list, own)
            ns.RelayoutForeverRanks(own.list)
        end
    end
end
events:attachEvent("PLAYER_TALENT_UPDATE", updatePlayerBuild)
-- Several trait events can arrive during the same talent change. Read the
-- final configuration once, including when only the bags are open.
local talentRefreshPending
events:attachEvent("TRAIT_CONFIG_UPDATED, ACTIVE_TALENT_GROUP_CHANGED, TRAIT_TREE_CURRENCY_INFO_UPDATED",function()
    if talentRefreshPending then return end
    talentRefreshPending=true
    C_Timer.After(0,function()
        talentRefreshPending=nil
        ns.ForeverUpgrades:InvalidateGearUpgrades()
        updatePlayerBuild()
    end)
end)
-- Guardian and Feral share a talent tab. Keep both views on the same role.
local lastRole
events:attachEvent("PLAYER_ROLES_ASSIGNED, GROUP_ROSTER_UPDATE",function()
    if read(select(2,UnitClass("player")))~="DRUID" or not UnitGroupRolesAssigned then return end
    local role=read(UnitGroupRolesAssigned("player"))
    if lastRole==role then return end
    lastRole=role
    ns.ForeverUpgrades:InvalidateGearUpgrades()
    updatePlayerBuild()
end)
events:attachEvent("PLAYER_LEVEL_UP",function()
    own.talentsDirty=true
end)
events:attachEvent("PLAYER_EQUIPMENT_CHANGED, PLAYER_LEVEL_UP", function()
    if visible(own.parent) then queue(own) end
end)
events:attachEvent("UNIT_INVENTORY_CHANGED", function(_, unit)
    unit = read(unit)
    if unit == "player" and visible(own.parent) then queue(own) end
    if unit and visible(other.parent) and unit == read(other.parent.unit) then queue(other) end
end)
events:attachEvent("PLAYER_REGEN_ENABLED", function()
    for _, view in ipairs({own, other}) do
        if view.pending then
            view.pending = nil
            queue(view)
        elseif view.layoutPending then
            requestLayout(view)
        end
    end
end)
events:attachEvent("ITEM_DATA_LOAD_RESULT", function(_, id, success)
    if not read(success) then return end
    for _, view in ipairs({own, other}) do
        local frame = view.parent and view.parent.inspectFrame
        if visible(frame) and not view.queued and frame.awaitingItems then
            for _, entry in pairs(frame.slotCache) do
                if entry.level == 0 and entry.link and tonumber(entry.link:match("item:(%d+)")) == read(id) then
                    queue(view)
                    break
                end
            end
        end
    end
end)
events:attachTrigger("SIDEBAR_DISPLAY_CHANGED", function(_, key)
    for _, view in ipairs({own, other}) do
        if visible(view.parent) then
            if key == view.key or key == "EnableGearLists" then view.open = true end
            if view.open or visible(view.parent.inspectFrame) then queue(view) end
        end
    end
end)
events:attachTrigger("ITEMLEVEL_DISPLAY_CHANGED", function(_, key)
    local kind = ns.DisplayStyles.Scope(key)
    if (not kind or kind == "PaperDoll") and visible(own.parent) then queue(own) end
    if (not kind or kind == "Inspect") and visible(other.parent) then queue(other) end
end)
