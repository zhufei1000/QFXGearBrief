-- Icon typography and character-only rows. Item lookup and refresh stay in GearLevels.
local _, ns = ...
local events = LibStub:GetLibrary("LibEvent.7000")
local read = ns.Readable
local enabled, placeAnchored = ns.GearIcons.LevelEnabled, ns.GearIcons.Place
local Details = {}
ns.CharacterDetails = Details
local styles = setmetatable({}, {__mode = "k"})
local points = {TOPLEFT=true, TOP=true, TOPRIGHT=true, LEFT=true, CENTER=true,
    RIGHT=true, BOTTOMLEFT=true, BOTTOM=true, BOTTOMRIGHT=true}
local displayStyles = ns.DisplayStyles

local function styleAnchor(kind, location, fallback)
    if displayStyles and displayStyles.Anchor then return displayStyles.Anchor(kind, location) end
    return fallback
end

local function styleSize(kind, location, inherited)
    if displayStyles and displayStyles.FontSize then return displayStyles.FontSize(kind, location, inherited) end
    return inherited
end

local function extendsRight(slot)
    return slot <= 5 or slot == 9 or slot == 15 or slot == 17
end

local function beside(text, parent, slot, y, outside, reservedWidth)
    local right = extendsRight(slot)
    local gap = outside and 8 or (slot >= 16 and 5 or 7)
    if outside and slot >= 16 then y = y - 8 end
    if reservedWidth and not right then gap = gap + reservedWidth end
    text:SetJustifyH(right and "LEFT" or "RIGHT")
    text:SetPoint(right and "LEFT" or "RIGHT", parent, right and "RIGHT" or "LEFT", right and gap or -gap, y)
end

function ns.StyleLevel(text, parent, characterSlot, hasEnchant, hasRank, location)
    local db = QFXGearBriefDB or {}
    local styleLocation = characterSlot and "PaperDoll" or location
    local point = styleAnchor("ItemLevel", styleLocation, "TOP")
    local size = styleSize("ItemLevel", styleLocation, 12)
    local outside = characterSlot and enabled("PaperDoll") and db.PaperDollItemLevelOutsideString and characterSlot or nil
    -- An explicit character-panel position can place the outside level independently.
    -- "DEFAULT" keeps the original outward layout alongside progress and enchants.
    if ns.Forever and characterSlot and characterSlot >= 16 then outside = nil end
    local directOutside = outside and points[db.PaperDollLevelPoint] and db.PaperDollLevelPoint or nil
    local progressAnchored = characterSlot and styleAnchor("Progress", nil, "AUTO") ~= "AUTO"
    local style = styles[text]
    if not style then style = {}; styles[text] = style end
    if style.size ~= size or style.font ~= STANDARD_TEXT_FONT then
        text:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
        style.size, style.font = size, STANDARD_TEXT_FONT
    end
    -- Center a single row, or balance the two rows around the slot midpoint.
    local rise = outside and hasEnchant and (size / 2 + 1) or 0
    -- The progress row stays beside the icon when it has its own position.
    local rankFirst = outside and hasRank and not directOutside and not progressAnchored and true or false
    if style.point == point and style.outside == outside and style.parent == parent
        and style.rise == rise and style.rankFirst == rankFirst
        and style.directOutside == directOutside then return end
    style.rankFirst = rankFirst
    style.point, style.outside, style.parent, style.rise = point, outside, parent, rise
    style.directOutside = directOutside
    text:ClearAllPoints()
    if characterSlot then
        text:SetWordWrap(false)
        text:SetWidth(0)
    end
    if directOutside then
        placeAnchored(text, parent, point)
        return
    end
    if outside then
        if not rankFirst then beside(text, parent, outside, rise, true) end
        return
    end
    placeAnchored(text, parent, point)
end

-- Color picker drags only repaint existing slot labels, never rescan items.
local slotLabels = setmetatable({}, {__mode = "k"})
events:attachTrigger("SLOT_TEXT_COLOR_CHANGED", function()
    local r, g, b = displayStyles.SlotColor()
    for label in pairs(slotLabels) do
        if not label.IsForbidden or not label:IsForbidden() then label:SetTextColor(r, g, b) end
    end
end)

-- Outline changes retypeset existing labels in place; no item rescan or relayout.
local function slotOutlineStyle()
    return displayStyles.SlotOutline and displayStyles.SlotOutline() or nil
end
local function applySlotOutline(label, outline)
    local style = styles[label]
    if not style or (style.outline == outline and style.font == STANDARD_TEXT_FONT) then return end
    if label.IsForbidden and label:IsForbidden() then return end
    label:SetFont(STANDARD_TEXT_FONT, style.size or 10, outline)
    style.font, style.outline = STANDARD_TEXT_FONT, outline
end
events:attachTrigger("SLOT_TEXT_OUTLINE_CHANGED", function()
    local outline = slotOutlineStyle()
    for label in pairs(slotLabels) do applySlotOutline(label, outline) end
end)

function ns.StyleSlot(text, parent, location)
    if not slotLabels[text] then
        slotLabels[text] = true
        text:SetTextColor(displayStyles.SlotColor())
    end
    local anchor = styleAnchor("SlotText", location, "BOTTOMLEFT")
    local size = styleSize("SlotText", location, 10)
    local outline = slotOutlineStyle()
    local style = styles[text]
    if not style then
        style = {}
        styles[text] = style
        text:SetWordWrap(false)
        text:SetJustifyH("LEFT")
        text:SetWidth(0)
    end
    if style.font ~= STANDARD_TEXT_FONT or style.size ~= size or style.outline ~= outline then
        text:SetFont(STANDARD_TEXT_FONT, size, outline)
        style.font, style.size, style.outline = STANDARD_TEXT_FONT, size, outline
    end
    if style.point == anchor and style.parent == parent then return end
    style.point, style.parent = anchor, parent
    text:ClearAllPoints()
    placeAnchored(text, parent, anchor)
end

local function anchorOutward(region, slot, anchor, gap, y)
    local right = extendsRight(slot)
    region:SetPoint(right and "LEFT" or "RIGHT", anchor, right and "RIGHT" or "LEFT", right and gap or -gap, y or 0)
end

local function detail(state, key, value, y, size, outside, badgeWidth, anchorOverride)
    local line = state[key]
    if not value then
        if line then line:Hide() end
        return
    end
    if not line then
        line = state.parent:CreateFontString(nil, "OVERLAY", nil, 7)
        line:SetWordWrap(false)
        state[key] = line
    end
    line:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
    line:ClearAllPoints()
    line:SetText(value)
    line:SetWidth(outside and 0 or 126)
    if outside and key == "trackLine" then
        -- Mirror the row from the equipment icon outward: rank, level, sockets.
        local slot = state.characterSlot
        local explicit = anchorOverride and anchorOverride ~= "AUTO"
        if explicit then
            placeAnchored(line, state.parent, anchorOverride)
        else
            beside(line, state.parent, slot, styles[state.text].rise, true)
        end
        if styles[state.text].rankFirst then
            state.text:ClearAllPoints()
            state.text:SetJustifyH(extendsRight(slot) and "LEFT" or "RIGHT")
            anchorOutward(state.text, slot, line, 0)
        end
    else
        if outside and line:GetStringWidth() > 80 then line:SetWidth(80) end
        if anchorOverride and anchorOverride ~= "AUTO" then
            placeAnchored(line, state.parent, anchorOverride)
        else
            beside(line, state.parent, state.characterSlot, y, outside, badgeWidth)
        end
    end
    line:Show()
    return line
end

local waitingTooltips = {}
local function clearTooltip(state)
    if state.tooltipID then
        waitingTooltips[state] = nil
        state.tooltipID = nil
    end
end

-- Match the outside layout's enchant eligibility by equipment type and level.
local enchantSlots = {
    INVTYPE_SHOULDER=true, INVTYPE_CHEST=true, INVTYPE_ROBE=true, INVTYPE_LEGS=true,
    INVTYPE_FEET=true, INVTYPE_FINGER=true, INVTYPE_WEAPON=true, INVTYPE_2HWEAPON=true,
    INVTYPE_RANGED=true, INVTYPE_RANGEDRIGHT=true, INVTYPE_WEAPONMAINHAND=true,
    INVTYPE_WEAPONOFFHAND=true, INVTYPE_NECK=120, INVTYPE_HAND=120, INVTYPE_SHIELD=120,
    INVTYPE_HOLDABLE=120, INVTYPE_CLOAK=170, INVTYPE_WRIST=170,
}
local function canEnchant(slot, level)
    if slot == "INVTYPE_HEAD" then return level >= 120 and level <= 999 end
    local rule = enchantSlots[slot]
    return rule == true or (rule and level <= rule)
end

local function enchantCaption(description)
    -- Keep a trailing quality badge separate so text clipping cannot cut it in half.
    local start, atlas = description:match("()|A:([^:|]+)[^|]*|a%s*$")
    local caption = start and description:sub(1, start - 1) or description
    local suffix = caption:match(".*%s+%-%s+(.+)$")
    return (suffix or caption):gsub("[%s+]", ""), false, atlas
end

function Details.Enchant(state, level, slot)
    clearTooltip(state)
    local db = QFXGearBriefDB
    if not (db.EnableEnchants and db.PaperDollEnchant and ns.GetInspectEnchantText) then return end

    state.index = state.characterSlot
    local ok, value, pending, tooltip = pcall(ns.GetInspectEnchantText, state, "player")
    if not ok then return end
    local name = read(value)
    if pending then
        state.epoch = nil
        state.tooltipID = read(tooltip)
        waitingTooltips[state] = state.tooltipID
        return name
    end
    if type(name) == "string" and name ~= "" then
        if ns.Forever and state.index >= 16 and state.index <= 18 then
            -- Keep the original name on the slot for the hover tooltip.
            name = name:match("^.-－%s*(.+)$") or name:match("^.-：%s*(.+)$") or name
        end
        return enchantCaption(name)
    end
    if ns.Forever then
        if ns.ForeverEnchantEffect and ns.ForeverEnchantEffect(state.link)==0
            and ns.ForeverEnchantSlot(state.index, state.link) then
            return ns.L.PaperDollNoEnchant, true
        end
        return
    end
    local enchantID = state.link:match("item:%d+:([^:|]*)")
    if enchantID and not enchantID:find("[^0]") and canEnchant(slot, level) then
        return ns.L.PaperDollNoEnchant, true
    end
end

-- Exact effect/item pairs. Effect IDs are not spell IDs.
-- Keep this small lookup independent of the recommendation cache and selected spec.
local enchantItems = {
    [7935]=240133, [7937]=240155, [7961]=243951, [7963]=243953, [7967]=243957,
    [7969]=243959, [7973]=243963, [7987]=243977, [7991]=243981, [7993]=243983,
    [8001]=243991, [8013]=244003, [8017]=244007, [8019]=244009, [8025]=244015,
    [8031]=244021, [8039]=244029, [8041]=244031, [8159]=244641, [8163]=244643,
    [8689]=273072,
    -- Include both qualities of each ring enchant, even outside the top pick.
    [7964]=243954, [7965]=243955, [7966]=243956, [7968]=243958,
    [7994]=243984, [7995]=243985, [7996]=243986, [7997]=243987,
    [8020]=244010, [8021]=244011, [8022]=244012, [8023]=244013, [8024]=244014,
}
ns.EnchantItems = enchantItems

local function showDetail(target)
    if GameTooltip:IsForbidden() then return end
    GameTooltip:SetOwner(target, "ANCHOR_CURSOR")
    -- Reuse the displayed item's link. Hover never needs to query the slot.
    if target.link and pcall(GameTooltip.SetHyperlink, GameTooltip, target.link) then
        if target.caption then GameTooltip:AddLine(target.caption, 0, 1, 0, true) end
    else
        GameTooltip:SetText(target.caption or target.fallback or ns.L.LoadingGemInfo)
    end
    GameTooltip:Show()
end

local function leaveDetail(target)
    if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(target) then GameTooltip:Hide() end
end

local function linkDetail(target)
    if not target.link or InCombatLockdown() or not IsModifiedClick("CHATLINK") then return end
    local _, link = C_Item.GetItemInfo(target.link)
    if read(link) then HandleModifiedItemClick(link) end
end

local function hideDetail(region)
    if region and region.detailTarget then region.detailTarget:Hide() end
end

local function bindDetail(parent, region, link, caption, fallback)
    local target = region.detailTarget
    if not target then
        target = CreateFrame("Button", nil, parent)
        region.detailTarget = target
        target:SetAllPoints(region)
        target:SetScript("OnEnter", showDetail)
        target:SetScript("OnLeave", leaveDetail)
        target:SetScript("OnHide", leaveDetail)
        target:SetScript("OnClick", linkDetail)
    end
    target.link, target.caption, target.fallback = link, caption, fallback
    target:Show()
    if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(target) then showDetail(target) end
end

local waitingSockets = {}
local function hideSockets(state, first)
    local icons = state.sockets
    if icons then
        for i = first or 1, #icons do hideDetail(icons[i]); icons[i]:Hide() end
    end
end

local function socketInfo(state)
    waitingSockets[state] = nil
    if ns.Forever or not QFXGearBriefDB.EnableGems or not QFXGearBriefDB.PaperDollSockets or not ns.PaperDollSocketInfo then return end
    local ok, gems, pending = pcall(ns.PaperDollSocketInfo, state.link)
    if not ok or not gems then return end
    if pending then
        state.epoch = nil
        waitingSockets[state] = pending
    end
    local count = math.min(3, #gems)
    if count > 0 then return gems, count end
end

local function drawSockets(state, gems, count, rowAnchor, firstGap, rowY)
    if not count then hideSockets(state); return end
    local anchor, gap, y = rowAnchor or state.parent, firstGap or 8, rowY or 0
    for i = 1, count do
        state.sockets = state.sockets or {}
        local icon = state.sockets[i]
        if not icon then
            icon = state.parent:CreateTexture(nil, "OVERLAY", nil, 6)
            icon:SetSize(14, 14)
            state.sockets[i] = icon
        end
        icon:ClearAllPoints()
        anchorOutward(icon, state.characterSlot, anchor, i == 1 and gap or 0, y)
        if gems[i].art then
            icon:SetTexture(gems[i].art)
        else
            icon:SetAtlas(gems[i].atlas)
        end
        icon:Show()
        local gem = gems[i]
        local link = gem.link or (gem.itemID and "item:" .. gem.itemID)
        local socket = not link and (gem.name or _G[gem.socket] or EMPTY_SOCKET_PRISMATIC or EMPTY)
        bindDetail(state.parent, icon, link, socket or nil, gem.name)
        anchor, y = icon, 0
    end
    hideSockets(state, count + 1)
end

local function enchantTextLine(state, value, size, y)
    local line = state.enchantLine
    if not value then
        if line then line:Hide() end
        return
    end
    if not line then
        line = state.parent:CreateFontString(nil, "OVERLAY", nil, 7)
        state.enchantLine = line
    end
    local weapon = ns.Forever and state.characterSlot >= 16 and state.characterSlot <= 18
    if weapon then size = 12 end
    line:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
    line:ClearAllPoints()
    line:SetText(value)
    line:SetWordWrap(false)
    line:SetWidth(0)
    if weapon then
        -- Alternating rows let each label span two slot widths. Keep short
        -- labels at their natural width so their hover targets stay compact.
        local width = read(state.parent:GetWidth())
        local limit = type(width) == "number" and width > 0 and math.min(76, width * 2) or 76
        if line:GetStringWidth() > limit then line:SetWidth(limit) end
        line:SetJustifyH("CENTER")
        if state.characterSlot == 17 then
            line:SetPoint("BOTTOM", state.parent, "TOP", 0, 3)
        else
            line:SetPoint("TOP", state.parent, "BOTTOM", 0, -3)
        end
        line:Show()
        return line
    end
    local right = extendsRight(state.characterSlot)
    line:SetJustifyH(right and "LEFT" or "RIGHT")
    line:SetPoint(right and "LEFT" or "RIGHT", state.parent, right and "RIGHT" or "LEFT", right and 8 or -8, y)
    local measureWidth = line.GetUnboundedStringWidth or line.GetStringWidth
    if measureWidth(line) > 80 then line:SetWidth(80) end
    line:Show()
    return line
end

local function placeEnchantQuality(state, label, atlas)
    local badge = state.enchantBadge
    if badge then badge:Hide() end
    if not label or not atlas then return end
    if not badge then
        badge = state.parent:CreateTexture(nil, "OVERLAY", nil, 7)
        badge:SetSize(20, 20)
        state.enchantBadge = badge
    end
    if not pcall(badge.SetAtlas, badge, atlas) then return end
    badge:ClearAllPoints()
    anchorOutward(badge, state.characterSlot, label, -4, 2)
    badge:Show()
end

function Details.Draw(state, track, hue, enchant, missing, atlas)
    local style = styles[state.text]
    local size = math.min(13, style.size)
    local outside = style.outside
    local defaultRankSize = outside and style.size or size
    local rankSize = styleSize("Progress", nil, defaultRankSize)
    local progressAnchor = styleAnchor("Progress", nil, "AUTO")
    local gems, socketCount = socketInfo(state)
    -- Inside mode has no external item-level row. Gems therefore form or join the top row,
    -- center when shown alone, and move above the enchant row when both are visible.
    local hasTop = outside ~= nil or track ~= nil or socketCount ~= nil
    -- Outside mode always has an item-level row, so enchant drives the split.
    local rise = outside and style.rise or ((hasTop and enchant) and (rankSize / 2 + 1) or 0)
    local rank = detail(state, "trackLine", track, rise, rankSize, outside, nil, progressAnchor)
    if rank then rank:SetTextColor(hue[1], hue[2], hue[3]) end
    local socketAnchor, socketGap, socketY = nil, 8, rise
    if outside then
        socketAnchor, socketGap, socketY = state.text, 3, 0
    elseif track then
        socketAnchor, socketGap, socketY = state.trackLine, 3, 0
    end
    drawSockets(state, gems, socketCount, socketAnchor, socketGap, socketY)

    local weaponOffset = outside and state.characterSlot >= 16 and 8 or 0
    local line = enchantTextLine(state, enchant, math.min(12, size), -rise - weaponOffset)
    placeEnchantQuality(state, line, atlas)
    if line and not missing then
        local id = tonumber(state.link:match("item:%d+:(%d+)"))
        local item = not ns.Forever and enchantItems[id]
        local link = item and ("item:" .. item) or state.link
        local description = state.enchantLink == state.link and state.enchantName or enchant
        local caption = not item and description or nil
        bindDetail(state.parent, line, link, caption, description)
        if state.enchantBadge and state.enchantBadge:IsShown() then
            bindDetail(state.parent, state.enchantBadge, link, caption, description)
        else
            hideDetail(state.enchantBadge)
        end
    else
        hideDetail(state.enchantLine)
        hideDetail(state.enchantBadge)
    end
    if line then
        if missing then line:SetTextColor(1, 0, 0)
        else line:SetTextColor(0, 1, 0) end
    end
end

function Details.Hide(state)
    waitingSockets[state] = nil
    hideSockets(state)
    clearTooltip(state)
    if state.trackLine then state.trackLine:Hide() end
    hideDetail(state.enchantLine)
    hideDetail(state.enchantBadge)
    if state.enchantLine then state.enchantLine:Hide() end
    if state.enchantBadge then state.enchantBadge:Hide() end
end

function Details.Watch(player)
    events:attachEvent("ITEM_DATA_LOAD_RESULT, GET_ITEM_INFO_RECEIVED", function(_, id, success)
        if not next(waitingSockets) or not read(id) or read(success) == false then return end
        for _, ids in pairs(waitingSockets) do
            if ids[id] then player(); return end
        end
    end)
    events:attachEvent("TOOLTIP_DATA_UPDATE", function(_, id)
        if not next(waitingTooltips) or not read(id) then return end
        for _, pending in pairs(waitingTooltips) do
            if id == pending then player(); return end
        end
    end)
end
