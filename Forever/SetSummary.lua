-- Forever equipment sets use the set ID from the existing inventory pass.
local _, ns = ...
local items = LibStub:GetLibrary("LibItemInfo.7000")
local events = LibStub:GetLibrary("LibEvent.7000")
local read = ns.Readable
local metadata, remember = ns.NewGearItemCache()
local waiting = setmetatable({}, {__mode = "k"})

function ns.ReadForeverSetSlot(unit, index, entry)
    -- LibItemInfo prepends the pending count and actual level to GetItemInfo.
    local missing, level, name, link, quality, _, _, _, _, _, _, _, _, _, _, _, _, id =
        items:GetUnitItemInfo(unit, index, nil, entry)
    id = read(id)
    entry.foreverSetID = type(id) == "number" and id > 0 and id or nil
    return missing, level, name, link, quality
end

local function accessible(value)
    return type(read(value)) == "table" and (not issecrettable or not issecrettable(value))
        and (not canaccesstable or canaccesstable(value))
end

local function members(id)
    if not C_LootJournal or not C_LootJournal.GetItemSetItems then return end
    local ok, list = pcall(C_LootJournal.GetItemSetItems, id)
    if not ok or not accessible(list) then return end
    local ids, total = {}, 0
    for _, piece in ipairs(list) do
        if not accessible(piece) then return end
        local itemID = read(piece.itemID)
        if type(itemID) ~= "number" or itemID <= 0 then return end
        -- Two different rings may occupy the same inventory type.
        if not ids[itemID] then
            ids[itemID] = true
            total = total + 1
        end
    end
    if total > 0 then return ids, total end
end

local function lookup(id)
    local data = metadata[id]
    if not data then
        data = {}
        remember(id, data)
    end
    if data.name and data.total then return data end
    local now = GetTime()
    if data.nextTry and now < data.nextTry then return data end
    data.nextTry = now + 1
    if not data.name and C_Item.GetItemSetInfo then
        local ok, name = pcall(C_Item.GetItemSetInfo, id)
        name = ok and read(name)
        if type(name) == "string" and name ~= "" then data.name = name end
    end
    if not data.total then data.ids, data.total = members(id) end
    return data
end

local function byCount(a, b)
    if a.count ~= b.count then return a.count > b.count end
    return a.id < b.id
end

local function collect(frame)
    local groups, ordered = {}, {}
    for _, slot in ipairs(ns.InspectItems.Slots) do
        local entry = frame.slotCache[slot.index]
        local id = entry and entry.foreverSetID
        if id and entry.link then
            local group = groups[id]
            if not group then
                local data = lookup(id)
                group = {id = id, count = 0, name = data.name, total = data.total, ids = data.ids}
                groups[id] = group
                if data.name then ordered[#ordered + 1] = group end
                if not data.name or not data.total then waiting[frame] = true end
            end
            group.count = group.count + 1
            if group.total then
                local itemID = tonumber(entry.link:match("item:(%d+)"))
                if not group.ids[itemID] or group.count > group.total then group.total = nil end
            end
        end
    end
    if #ordered > 1 then table.sort(ordered, byCount) end
    return ordered
end

local PAD, GAP, LINE = 15, 10, 18
local locale = GetLocale()
local tooltipTitle = locale == "zhCN" and "套装摘要" or locale == "zhTW" and "套裝摘要"
    or locale == "ruRU" and "Комплекты экипировки" or "Equipped sets"
local moreLabel = (locale == "zhCN" or locale == "zhTW") and "更多 +%d"
    or locale == "ruRU" and "Ещё +%d" or "More +%d"

local function makeLine(frame)
    local line = frame:CreateFontString(nil, "ARTWORK", "ChatFontNormal")
    line:SetFont(line:GetFont(), 12, "OUTLINE")
    ns.Skin.Font(line, "sidebarBody")
    line:SetWordWrap(false)
    line:SetJustifyH("LEFT")
    line:SetTextColor(0.38, 1, 0.45)
    line:Hide()
    return line
end

local function showAll(button)
    if GameTooltip:IsForbidden() then return end
    local frame = button:GetParent()
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(tooltipTitle)
    for i = 1, frame.setCount do
        GameTooltip:AddLine(frame.setLines[i]:GetText(), 0.38, 1, 0.45, true)
    end
    GameTooltip:Show()
end

local function hideAll(button)
    if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end

local function moreButton(frame)
    if frame.setMore then return frame.setMore end
    local button = CreateFrame("Button", nil, frame)
    button.label = makeLine(button)
    button.label:SetTextColor(1, 0.82, 0)
    button.label:SetPoint("LEFT")
    button.label:Show()
    button:SetScript("OnEnter", showAll)
    button:SetScript("OnLeave", hideAll)
    button:SetScript("OnHide", hideAll)
    frame.setMore = button
    return button
end

local function measure(text)
    return math.ceil((text.GetUnboundedStringWidth or text.GetStringWidth)(text))
end

local function place(region, frame, x, row)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", frame, "TOPLEFT", ns.Skin.Pixel(PAD + x, frame),
        -ns.Skin.Pixel(65 + (row-1)*LINE, frame))
    region:Show()
end

-- Lay out whole labels, keeping each count beside its name. Back up only
-- as far as necessary to fit the actual localized overflow button.
local function pack(frame, available, limit)
    local count, lines = frame.setCount or 0, frame.setLines
    local used, row, x = 0, 1, 0
    for i = 1, count do
        local line = lines[i]
        if not line.naturalWidth then line.naturalWidth = measure(line) end
        local width = line.naturalWidth
        if width > available then break end
        if x + width > available then
            if row == limit then break end
            row, x = row + 1, 0
        end
        line.packRow, line.packX = row, x
        x, used = x + width + GAP, i
    end
    if used < count then
        local more = moreButton(frame)
        while true do
            local last = lines[used]
            row = last and last.packRow or 1
            x = last and last.packX + last.naturalWidth + GAP or 0
            more.label:SetText(format(moreLabel, count - used))
            local w = measure(more.label)
            if x + w > available and row < limit then row, x = row + 1, 0 end
            if x + w <= available or used == 0 then
                more:SetSize(w, LINE)
                place(more, frame, x, row)
                if not GameTooltip:IsForbidden() and GameTooltip:IsOwned(more) then showAll(more) end
                break
            end
            used = used - 1
        end
    elseif frame.setMore then
        frame.setMore:Hide()
    end
    for i = 1, count do
        local line = lines[i]
        if i <= used then place(line, frame, line.packX, line.packRow) else line:Hide() end
    end
    return count > 0 and row or 0
end

function ns.LayoutForeverSets(frame, width, height, scale)
    if not width or not height or not scale or width <= 2*PAD or height <= 0 then return end
    if not frame.setDirty and frame.listWidth == width and frame.listHeight == height and frame.listScale == scale then return end
    if frame.listScale ~= scale then
        for i = 1, frame.setCount or 0 do frame.setLines[i].naturalWidth = nil end
    end
    frame.setDirty = nil
    frame.listWidth, frame.listHeight, frame.listScale = width, height, scale
    local n = #ns.InspectItems.Slots
    local limit = height >= 70 + 2*LINE + 10 + n*16 and 2 or 1
    local rows = pack(frame, width - 2*PAD, limit)
    local top = ns.Skin.Pixel(70 + rows*LINE, frame)
    local space = height - top - 10
    if space <= 0 then return end
    if frame.setRows == rows and frame.rowSpace == space and frame.rowScale == scale then return end
    frame.setRows, frame.rowSpace, frame.rowScale = rows, space, scale
    -- All three text columns use LEFT anchors on their row. Give every row
    -- the same panel origin and snap its center independently of its neighbors.
    local left = ns.Skin.Pixel(PAD, frame, nil, scale)
    local previous = 0
    for i = 1, n do
        local row = frame["item"..i]
        local bottom = ns.Skin.Pixel(space * i / n, frame, nil, scale)
        local center = ns.Skin.Pixel(top + space * (i - 0.5) / n, frame, nil, scale)
        row:ClearAllPoints()
        row:SetPoint("LEFT", frame, "TOPLEFT", left, -center)
        row:SetHeight(bottom - previous)
        previous = bottom
    end
end

function ns.UpdateForeverSets(frame, enabled)
    waiting[frame] = nil
    local groups = enabled and collect(frame)
    local count = groups and #groups or 0
    local previous = frame.setCount or 0
    local lines = frame.setLines
    if count > 0 and not lines then lines = {}; frame.setLines = lines end
    if count ~= previous then frame.setDirty = true end
    for i = 1, count do
        local group = groups[i]
        local line = lines[i] or makeLine(frame)
        lines[i] = line
        local amount = group.total and format("(%d/%d)", group.count, group.total) or format("×%d", group.count)
        local text = group.name .. "  |cffffd200" .. amount .. "|r"
        if line:GetText() ~= text then
            line:SetText(text)
            line.naturalWidth, frame.setDirty = nil, true
        end
    end
    for i = count + 1, previous do lines[i]:Hide() end
    frame.setCount = count
    -- Equipment and title alone determine the width of the sidebar.
    return 0, false
end

-- Missing journal data is optional. Retry only the summary when Blizzard
-- publishes new data, never poll the inventory or issue another inspection.
local queued
local function retry()
    if not next(waiting) or queued or InCombatLockdown() then return end
    queued = true
    C_Timer.After(1, function()
        if InCombatLockdown() then queued = nil; return end
        for frame in pairs(waiting) do
            if frame:IsVisible() and QFXGearBriefDB.ShowInspectItemSetSummary then
                ns.UpdateForeverSets(frame, true)
                ns.LayoutForeverSets(frame, read(frame:GetWidth()), read(frame:GetHeight()), read(frame:GetEffectiveScale()))
            else
                waiting[frame] = nil
            end
        end
        queued = nil
    end)
end
events:attachEvent("LOOT_JOURNAL_ITEM_UPDATE, PLAYER_REGEN_ENABLED", retry)
