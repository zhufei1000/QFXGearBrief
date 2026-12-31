-- Item-level overlays and chat links, based on TinyInspect-Remake (MIT, see LICENSE).
local _, ns = ...
local events = LibStub:GetLibrary("LibEvent.7000")
local read = ns.Readable
local displays = setmetatable({}, {__mode = "k"})
local dirty = setmetatable({}, {__mode = "k"})
local containers = setmetatable({}, {__mode = "k"})
local enabled, slotEnabled = ns.GearIcons.LevelEnabled, ns.GearIcons.SlotEnabled
local details = ns.CharacterDetails

-- Level text and the three details share a layout, but each has its own visibility.
local function characterEnabled()
    local db = QFXGearBriefDB
    return db and (enabled("PaperDoll") or (not ns.Forever and db.EnableUpgradeProgress and db.PaperDollOutsideTrack)
        or (db.EnableEnchants and db.PaperDollEnchant) or (not ns.Forever and db.EnableGems and db.PaperDollSockets))
end

-- Keep the entire item payload (including bonuses and scaling), never the display name.
local facts, storeFact = ns.NewGearItemCache()
local epoch = 0
local function itemKey(link)
    if type(link) ~= "string" then return end
    if link:sub(1,5) == "item:" then return link end
    return link:match("|H(item:[^|]+)|h")
end

function ns.CachedGearFacts(key)
    return facts[key]
end

function ns.RememberGearFacts(key, id, slot, classID, subclass, level)
    storeFact(key, {id=id, slot=slot, classID=classID, subclass=subclass, level=level})
end

local function resetFacts()
    facts, storeFact = ns.NewGearItemCache()
    epoch = epoch + 1
end
events:attachEvent("PLAYER_ENTERING_WORLD", resetFacts)
events:attachEvent("ITEM_CHANGED", function(_, previous, current)
    -- An upgraded item normally has a new payload. Also handle a reissued
    -- payload without leaving duplicate entries in the FIFO.
    local key = itemKey(read(current))
    if key and facts[key] then
        facts[key] = false
        epoch = epoch + 1
    end
end)

local function gearLevel(link)
    local key = itemKey(link)
    if not key then return end
    local cached = facts[key]
    if cached then return cached.level end
    local id = tonumber(key:match("^item:(%d+):"))
    if not id or id <= 0 or id > 2147483647 then return end
    local ok, itemID, _, _, slot, _, classID, subclass = pcall(C_Item.GetItemInfoInstant, link)
    if not ok or (issecretvalue and (issecretvalue(itemID) or issecretvalue(slot))) then return end
    if not itemID or not slot then return nil, true end
    classID, subclass = read(classID), read(subclass)
    if slot == "" or slot == "INVTYPE_NON_EQUIP_IGNORE" or slot == "INVTYPE_BAG"
        or slot == "INVTYPE_BODY" or slot == "INVTYPE_TABARD" then
        ns.RememberGearFacts(key, itemID, slot, classID, subclass, false)
        return false
    end
    local valid, level = pcall(C_Item.GetDetailedItemLevelInfo, link)
    if not valid or (issecretvalue and issecretvalue(level)) then return end
    if type(level) == "number" and level > 0 then
        ns.RememberGearFacts(key, itemID, slot, classID, subclass, level)
        return level
    end
    return nil, true
end

-- The item mixin throws for links that have disappeared or cannot resolve an ID.
local function waitForItem(link, callback)
    local item = Item:CreateFromItemLink(link)
    if not item or (item.IsItemEmpty and item:IsItemEmpty()) then return end
    item:ContinueOnItemLoad(callback)
    return true
end

local function bankLink(button)
    if InCombatLockdown() or button.isInitialized == false or
        not (C_Container and C_Container.GetContainerItemLink) then return end
    local tab, slot = read(button:GetBankTabID()), read(button:GetContainerSlotID())
    if type(tab) ~= "number" or tab <= 0 or type(slot) ~= "number" or slot <= 0 then return end
    local ok, link = pcall(C_Container.GetContainerItemLink, tab, slot)
    if ok then return read(link) end
end

-- The numeric track ID is stable across locales. Resolve older name-only results once per label.
local tierByID = { [970]=0, [971]=1, [972]=2, [973]=3, [974]=4, [978]=5 }
local tierByLabel = {}
local function indexTier(tier, labels)
    for label in labels:gmatch("[^|]+") do tierByLabel[label] = tier end
end
indexTier(0, "探索者|探險者|Explorer|Delve|Forscher|Explorateur|Explorador|Expedicionario|Esploratore|Исследователь|탐험가")
indexTier(1, "冒险者|冒險者|Adventurer|Aventurier|Abenteurer|Aventurero|Avventuriero|Искатель приключений|모험가")
indexTier(2, "老兵|精兵|Veteran|Veterano|Vétéran|Ветеран|노련가")
indexTier(3, "勇士|勇者|Champion|Campeón|Campeão|Campione|Защитник|챔피언")
indexTier(4, "英雄|Hero|Héroe|Héros|Held|Eroe|Herói|Герой|영웅")
indexTier(5, "神话|神話|Myth|Mythos|Mythe|Mito|Легенда|신화")

function ns.UpgradeTier(info)
    local id = read(info.trackStringID)
    return tierByID[id] or tierByLabel[read(info.trackString)]
end

-- Use a high-contrast variant for small outlined icon text.
local white, hero, myth = {1,1,1}, {1,.30,1}, {1,.50,0}
local iconHues = {[0]={.62,.62,.62}, white, {.12,1,0}, {0,.44,.87}, hero, myth}

local venom = {1, 59/255, 59/255, code="|cffff3b3b"}
venom.r, venom.g, venom.b = venom[1], venom[2], venom[3]
ns.VenomHue = venom
local venomIDs = {["12848"]=true, ["12856"]=true, ["13852"]=true}

local function bonusHue(key)
    if not key:find(":1[23]8") then return end
    -- Only count bonus fields. Venomforged takes priority over either crafted crest.
    local index, last, crest = 0, 13
    for field in (key:sub(6) .. ":"):gmatch("([^:]*):") do
        index = index + 1
        if index == 13 then last = index + (tonumber(field) or 0)
        elseif index > last then break
        elseif index > 13 then
            if venomIDs[field] then return venom end
            if not crest and field == "13835" then crest = hero end
            if not crest and field == "13836" then crest = myth end
        end
    end
    return crest
end

for _, hue in pairs(iconHues) do
    hue.r, hue.g, hue.b = hue[1], hue[2], hue[3]
end
function ns.TrackHue(link, info)
    local key = itemKey(link)
    local bonus = key and bonusHue(key)
    if bonus == venom then return venom end
    return (info and iconHues[ns.UpgradeTier(info)]) or bonus or white
end

function ns.LevelTrack(link)
    if ns.Forever then return white end
    local key = itemKey(link)
    if not key then return white end
    local cached = facts[key]
    if cached and cached.hue then return cached.hue, cached.track end
    if not C_Item.GetItemUpgradeInfo then return bonusHue(key) or white end
    local ok, info = pcall(C_Item.GetItemUpgradeInfo, link)
    if not ok or (issecretvalue and issecretvalue(info)) or
        (info ~= nil and (type(info) ~= "table" or (issecrettable and issecrettable(info))
            or (canaccesstable and not canaccesstable(info)))) then
        return bonusHue(key) or white, nil, true
    end
    if info == nil then
        -- The client has no upgrade track for this cached item; reuse its resolved color on repaint.
        local hue = bonusHue(key) or white
        if cached then cached.hue, cached.track = hue, nil end
        return hue
    end
    local current, maximum = read(info.currentLevel), read(info.maxLevel)
    local label
    if type(current) == "number" and type(maximum) == "number" and maximum > 0 then
        label = string.format("[%d/%d]", current, maximum)
    end
    local hue = ns.TrackHue(key, info)
    -- Keep both the item and the button eligible for a retry after a partial read.
    if not label or (issecretvalue and (issecretvalue(info.trackStringID) or issecretvalue(info.trackString))) then
        return hue, label, true
    end
    if cached then cached.hue, cached.track = hue, label end
    return hue, label
end

-- Reuse the cached inventory type. Character and inspect slots already have fixed positions.
local function updateSlotName(state, info)
    local line = state.slotLine
    local label = info and info.slot and _G[info.slot]
    if type(label) ~= "string" or label == "" then
        if state.slotLabel then line:Hide(); state.slotLabel = nil end
        return
    end
    if not line then
        line = state.parent:CreateFontString(nil, "OVERLAY", nil, 7)
        state.slotLine = line
    end
    ns.StyleSlot(line, state.parent, state.kind)
    if state.slotLabel ~= label then
        line:SetText(label)
        if not state.slotLabel then line:Show() end
        state.slotLabel = label
    end
end

local function hide(button, state)
    if state.slotLabel then state.slotLine:Hide(); state.slotLabel = nil end
    if state.characterSlot then details.Hide(state) end
    if state.shown then state.text:Hide(); state.shown = nil end
    containers[button] = nil
end

local function render(button, state, fromLoad)
    if button.IsForbidden and button:IsForbidden() then return end
    if state.parent ~= button and state.parent.IsForbidden and state.parent:IsForbidden() then return end
    local text = state.text
    state.epoch = nil
    if not state.characterSlot and InCombatLockdown() then
        dirty[button] = true
        hide(button, state)
        return
    end
    dirty[button] = nil
    local showLevel = enabled(state.kind)
    local showSlot = slotEnabled(state.kind)
    if not state.link or not (showLevel or showSlot or (state.characterSlot and characterEnabled())) then
        state.epoch = epoch
        state.waiting = nil
        hide(button, state)
        return
    end
    local level, pending = gearLevel(state.link)
    if level == false then state.epoch = epoch end
    if not level then hide(button, state) end
    if level and state.auctionLevel then level = state.auctionLevel end
    if pending and not fromLoad and not state.waiting and Item and Item.CreateFromItemLink then
        local link = state.link
        local function loaded()
            if state.waiting ~= loaded or state.link ~= link then return end
            state.waiting = nil
            if button.IsForbidden and button:IsForbidden() then return end
            -- A pooled bank button may have changed tabs before data arrived.
            if state.kind == "Bank" and button.GetBankTabID and bankLink(button) ~= link then return end
            render(button, state, true)
        end
        -- ContinueOnItemLoad may run synchronously. Mark first to avoid recursion.
        state.waiting = loaded
        local ok, queued = pcall(waitForItem, link, loaded)
        if not ok or not queued then state.waiting = nil end
    end
    if not level then return end
    state.waiting = nil
    state.epoch = epoch
    local qualityMode = ns.Forever or QFXGearBriefDB.ShowColoredItemLevelString
    local fact = (showSlot or qualityMode or state.characterSlot) and facts[itemKey(state.link)]
    updateSlotName(state, showSlot and fact)
    if state.kind == "Bag" or state.kind == "Bank" then containers[button] = true end
    if not showLevel and not state.characterSlot then
        if state.shown then text:Hide(); state.shown = nil end
        return
    end
    if not text then
        text = state.parent:CreateFontString(nil, "OVERLAY", nil, 7)
        state.text = text
        text:Hide()
    end
    local enchant, missing, atlas
    if state.characterSlot then
        enchant, missing, atlas = details.Enchant(state, level, fact and fact.slot)
    end
    -- The rank always sits beside the icon, independent of the level's anchor.
    local showTrack = not ns.Forever and state.characterSlot and QFXGearBriefDB.EnableUpgradeProgress and QFXGearBriefDB.PaperDollOutsideTrack
    local color, track, retryTrack
    if not qualityMode or showTrack then
        color, track, retryTrack = ns.LevelTrack(state.link)
        if retryTrack then state.epoch = nil end
    end
    ns.StyleLevel(text, state.parent, state.characterSlot, enchant, showTrack and track, state.kind)
    if state.level ~= level then text:SetText(level); state.level = level end
    if state.characterSlot then
        details.Draw(state, showTrack and track, color, enchant, missing, atlas)
    end
    if not showLevel then
        if state.shown then text:Hide(); state.shown = nil end
        return
    end
    if qualityMode then
        color = fact and fact.quality or false
        if not color then
            local ok, _, _, quality = pcall(C_Item.GetItemInfo, state.link)
            if ok and type(read(quality)) == "number" then
                color = quality
                if fact then fact.quality = quality end
            else
                state.epoch = nil
            end
        end
    end
    if state.color ~= color then
        local valid, r, g, b
        if type(color) == "table" then
            valid, r, g, b = true, color[1], color[2], color[3]
        elseif color then
            valid, r, g, b = pcall(C_Item.GetItemQualityColor, color)
        end
        if valid and read(r) and read(g) and read(b) then
            text:SetTextColor(r, g, b)
        else
            text:SetTextColor(1, 0.82, 0)
            if color then color, state.epoch = false, nil end
        end
        state.color = color
    end
    if not state.shown then text:Show(); state.shown = true end
end

function ns.PaintGearLevel(button, kind, link, parent, auctionLevel, characterSlot)
    if not button or (button.IsForbidden and button:IsForbidden()) then return end
    link = read(link)
    local state = displays[button]
    if not state then
        -- Occupied bank buttons need tracking even if first seen in combat or while disabled.
        if type(link) ~= "string" and not (kind == "Bank" and button.GetBankTabID) then return end
        state = {parent = parent or button}
        displays[button] = state
    end
    state.deferred = nil
    if state.parent ~= (parent or button) then
        hide(button, state)
        state.trackLine, state.enchantLine, state.sockets, state.enchantBadge = nil, nil, nil, nil
        state.slotLine = nil
        state.parent, state.text = parent or button, nil
        state.level, state.color, state.epoch = nil, nil, nil
    end
    if state.link == link and state.kind == kind and state.auctionLevel == auctionLevel
        and state.characterSlot == characterSlot and (characterSlot or not InCombatLockdown())
        and state.epoch == epoch then return end
    if state.link ~= link or state.kind ~= kind then
        state.waiting = nil
        containers[button] = nil
    end
    state.kind, state.link, state.auctionLevel = kind, link, auctionLevel
    state.characterSlot = characterSlot
    render(button, state)
end

-- Baganator decides whether to show its corner frame from this callback. Report
-- pending data as active so text appears as soon as the item load completes.
function ns.HasGearLevelText(button)
    local state = displays[button]
    if not state then return false end
    if state.shown or (state.slotLine and state.slotLine:IsShown()) then return true end
    return state.waiting ~= nil and not InCombatLockdown()
end

-- Route these before the legacy generic hook, including empty/recycled buttons.
function ns.RouteGearButton(button, link, quality)
    if ns.Forever then return false end
    if ns.BagSlots and ns.BagSlots.Route(button, link) then return true end
    local kind, auctionLevel
    if button.GetBankTabID and button.GetContainerSlotID then
        kind = "Bank"
        -- Blizzard passes an ID here, or nil for an empty slot. Never use the
        -- generic ID link: two copies of an item can have different upgrades.
        if not link and not displays[button] then return true end
        if link and (enabled(kind) or slotEnabled(kind)) and not InCombatLockdown() and button.isInitialized ~= false then
            -- The native Refresh has just populated itemInfo for this tab and slot.
            local info = read(button.itemInfo)
            local fresh = type(info) == "table" and (not canaccesstable or canaccesstable(info))
                and read(info.itemID) == link and read(info.hyperlink)
            link = fresh or bankLink(button)
        else
            link = nil
        end
    elseif button.containerFrame and button.GetBagID then
        -- GetBagID alone is inherited by *all* ItemButtons, including trades.
        -- Only actual container slots are painted by ContainerFrame.UpdateItems.
        if InCombatLockdown() then
            -- A hidden bag can reopen with recycled buttons during combat.
            local state = displays[button]
            if state then
                hide(button, state)
                state.link, state.waiting, state.epoch = nil, nil, nil
            end
        elseif ns.RecordBagLink then
            ns.RecordBagLink(button, link)
        end
        return true
    else
        local name = button.GetName and read(button:GetName()) or ""
        local parent = button.GetParent and button:GetParent()
        if parent and parent.IsForbidden and parent:IsForbidden() then return true end
        if name:match("^TradePlayerItem") or name:match("^TradeRecipientItem") then
            kind = "Trade"
        elseif name:match("^Merchant") then
            kind = "Merchant"
        elseif parent and parent.Item == button and parent.GetSlotIndex then
            kind = "Loot"
        elseif parent and parent.ItemButton == button and parent.GetItemSource then
            kind = "Auction"
            local key = read(parent.itemKey)
            if key and (link or read(quality)) then
                link = link or read(parent.itemLink)
                local level = read(key.itemLevel)
                if type(level) == "number" and level > 0 then auctionLevel = level end
            end
        elseif GuildBankFrame and parent and (parent == GuildBankFrame or
            (parent.GetParent and parent:GetParent() == GuildBankFrame)) then
            kind = "GuildBank"
        elseif (name:match("^Character%a+%d*Slot$") or name:match("^Inspect%a+%d*Slot$")) then
            return true
        end
    end
    if not kind then return false end
    ns.PaintGearLevel(button, kind, link, nil, auctionLevel)
    return true
end

if not ns.Forever and MerchantFrameItem_UpdateQuality then
    hooksecurefunc("MerchantFrameItem_UpdateQuality", function(row, link)
        ns.PaintGearLevel(row.ItemButton, "Merchant", link)
    end)
end

local slots = {"Head","Neck","Shoulder","Shirt","Chest","Waist","Legs","Feet","Wrist",
    "Hands","Finger0","Finger1","Trinket0","Trinket1","Back","MainHand","SecondaryHand"}
if ns.HasRangedSlot then slots[18] = "Ranged" end
local equipmentDirty
local function equipment(prefix, unit, kind, snapshot)
    -- Only the player's fixed slots can be repainted during combat.
    local combat = InCombatLockdown()
    if combat then equipmentDirty = true end
    local active = unit and (not combat or kind == "PaperDoll")
        and (enabled(kind) or (kind == "PaperDoll" and characterEnabled()))
    for id, slot in ipairs(slots) do
        local button = _G[prefix .. slot .. "Slot"]
        if id ~= 4 and button and (active or displays[button]) then
            local link
            if active then
                if snapshot then
                    local entry = snapshot[id]
                    link = entry and entry.link
                else
                    link = GetInventoryItemLink(unit, id)
                end
            end
            ns.PaintGearLevel(button, kind, link, nil, nil, kind == "PaperDoll" and id)
        end
    end
end

-- Forever/Panels owns inspection readiness and equipment events. Reuse the
-- sidebar snapshot (including empty slots) when it has already been read.
if ns.Forever then
    function ns.RefreshEquipmentIcons(own, unit, snapshot)
        if own then equipment("Character", unit, "PaperDoll", snapshot)
        else equipment("Inspect", unit, "Inspect", snapshot) end
    end
    events:attachEvent("PLAYER_LEVEL_UP", resetFacts)
    events:attachTrigger("ITEMLEVEL_DISPLAY_CHANGED", function(_,changed)
        epoch = epoch + 1
        local scope=ns.DisplayStyles.Scope(changed)
        if ns.ForeverUpgrades and (not scope or scope=="Bag") then
            ns.ForeverUpgrades:RequestGearUpgradeDisplay()
        end
    end)
    events:attachEvent("PLAYER_REGEN_DISABLED",function()
        for button in pairs(containers) do
            local state=displays[button]
            if state and not (button.IsForbidden and button:IsForbidden()) then
                hide(button,state)
                state.link,state.epoch,state.waiting=nil,nil,nil
            end
        end
    end)
    return
end

local function player()
    if PaperDollFrame:IsShown() and (not PaperDollFrame.IsVisible or PaperDollFrame:IsVisible()) then
        equipment("Character", "player", "PaperDoll")
    end
end
details.Watch(player)

local readyGUID
local function inspect()
    if not InspectFrame or not InspectFrame:IsShown() then return end
    local unit = read(InspectFrame.unit)
    equipment("Inspect", readyGUID and unit and read(UnitGUID(unit)) == readyGUID and unit, "Inspect")
end
local hookedInspect
local function watchInspect()
    if not InspectFrame or hookedInspect then return end
    hookedInspect = true
    InspectFrame:HookScript("OnShow", inspect)
    InspectFrame:HookScript("OnHide", function() readyGUID = nil end)
end
watchInspect()
events:attachEvent("ADDON_LOADED", function(_, name)
    if read(name) == "Blizzard_InspectUI" then watchInspect() end
end)
PaperDollFrame:HookScript("OnShow", player)
events:attachEvent("PLAYER_EQUIPMENT_CHANGED", player)
events:attachEvent("UNIT_INVENTORY_CHANGED", function(_, unit)
    if read(unit) == "player" and characterEnabled() then player() end
end)
events:attachTrigger("UNIT_INSPECT_STARTED", function(_, data)
    local requested = data and read(data.guid)
    if requested and readyGUID and requested ~= readyGUID and InspectFrame and InspectFrame:IsShown()
        and read(InspectFrame.unit) and read(UnitGUID(InspectFrame.unit)) == readyGUID then return end
    readyGUID = nil
    inspect()
end)
local function inspectReady(guid)
    -- Blizzard may show InspectFrame later in the very same INSPECT_READY dispatch.
    local unit = InspectFrame and read(InspectFrame.unit)
    if unit and read(guid) and read(UnitGUID(unit)) == guid then
        readyGUID = guid
        inspect()
    end
end
events:attachEvent("INSPECT_READY", function(_, guid) inspectReady(guid) end)
events:attachTrigger("UNIT_INSPECT_READY, UNIT_REINSPECT_READY", function(_, data)
    if data then inspectReady(data.guid) end
end)

local function visible(button)
    return button:IsShown() and (not button.IsVisible or button:IsVisible())
end

local function refreshButton(button)
    local state = displays[button]
    if not state or (button.IsForbidden and button:IsForbidden()) then return end
    state.epoch = nil
    if not visible(button) then
        -- Some merchant/loot frames are only hidden and reused, without a new quality event.
        state.deferred = true
        if not state.watched and button.HookScript then
            button:HookScript("OnShow", function(self)
                local current = displays[self]
                if current and current.deferred then refreshButton(self) end
            end)
            state.watched = true
        end
        return
    end
    state.deferred = nil
    if state.kind == "Bank" and button.GetBankTabID then
        ns.PaintGearLevel(button, "Bank", (enabled("Bank") or slotEnabled("Bank")) and bankLink(button))
    else
        render(button, state)
    end
end

local pendingSettings
local function refresh(_, changed)
    local kind = ns.DisplayStyles.Scope(changed)
    if kind == "Chat" or kind == "Other" or kind == "GuildNews" or kind == "AltEquipment" then return end
    if InCombatLockdown() then pendingSettings = true; return end
    if changed == "EnableSlotText" or changed == "SlotTextAnchorPoint" or changed == "SlotTextFontSize" then
        for button, state in pairs(displays) do
            if state.kind ~= "PaperDoll" and state.kind ~= "Inspect" then refreshButton(button) end
        end
        return
    end
    for button, state in pairs(displays) do
        if not kind or state.kind == kind then
            state.epoch = nil
            if state.kind ~= "Inspect" and state.kind ~= "PaperDoll" then refreshButton(button) end
        end
    end
    if not kind or kind == "PaperDoll" then player() end
    if not kind or kind == "Inspect" then inspect() end
end
events:attachTrigger("ITEMLEVEL_DISPLAY_CHANGED", refresh)
events:attachEvent("PLAYER_LEVEL_UP", function()
    resetFacts()
    refresh()
end)
events:attachEvent("PLAYER_REGEN_ENABLED", function()
    if pendingSettings then
        pendingSettings, equipmentDirty = nil, nil
        refresh()
    elseif equipmentDirty then
        equipmentDirty = nil
        player()
        inspect()
    end
    for button in pairs(dirty) do
        dirty[button] = nil
        local state = displays[button]
        if state and state.kind ~= "Inspect" and state.kind ~= "PaperDoll" then refreshButton(button) end
    end
end)
events:attachEvent("PLAYER_REGEN_DISABLED", function()
    -- Visit only containers with a live label, never every button seen this session.
    for button in pairs(containers) do
        local state = displays[button]
        if state and not (button.IsForbidden and button:IsForbidden()) and visible(button) then
            hide(button, state)
            state.epoch, state.waiting = nil, nil
            if state.kind == "Bag" then
                -- The existing coalesced bag provider pass reads the current slots after combat.
                state.link = nil
            else
                dirty[button] = true
            end
        end
    end
end)

local addFilter = ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
local function decorate(link, name, message, pos)
    if name:match("^%d+:%s") or link:find("[%s%c]") then return end
    local level = gearLevel(link)
    if not level then return end
    if not QFXGearBriefDB.ShowColoredItemLevelString and bonusHue(link) == venom then
        -- Restore the original link color immediately after the number.
        local before = message:sub(1, pos - 1)
        local color = before:match("(|c%x%x%x%x%x%x%x%x)$") or before:match("(|cn[%w_]+:)$") or ""
        level = venom.code .. level .. "|r" .. color
    end
    return "|H" .. link .. "|h[" .. level .. ": " .. name .. "]|h"
end
local function filter(_, _, message, ...)
    if not enabled("Chat") or not read(message) or type(message) ~= "string" then return false end
    if not message:find("|Hitem:", 1, true) then return false end
    -- Do not rewrite escaped examples, link payloads, names or sender metadata.
    local result = message:gsub("()|H(item:%d+:[^|]*)|h%[([^|]-)%]|h", function(pos, link, name)
        if pos > 1 and message:sub(pos - 1, pos - 1) == "|" then return end
        return decorate(link, name, message, pos)
    end)
    if result == message then return false end
    return false, result, ...
end
local removeFilter = ChatFrameUtil and ChatFrameUtil.RemoveMessageEventFilter or ChatFrame_RemoveMessageEventFilter
local registered = false
local function updateChat(_, key)
    if key and key ~= "EnableItemLevel" and key ~= "EnableItemLevelChat" then return end
    local wanted = not not enabled("Chat")
    if wanted == registered then return end
    if wanted and not addFilter then return end
    local change = wanted and addFilter or removeFilter
    if not change then return end
    for event in ("CHANNEL SAY YELL WHISPER WHISPER_INFORM BN_WHISPER BN_WHISPER_INFORM RAID RAID_LEADER PARTY PARTY_LEADER INSTANCE_CHAT INSTANCE_CHAT_LEADER GUILD OFFICER LOOT"):gmatch("%S+") do
        change("CHAT_MSG_" .. event, filter)
    end
    registered = wanted
end
events:attachEvent("VARIABLES_LOADED", function() updateChat() end)
events:attachTrigger("ITEMLEVEL_DISPLAY_CHANGED", updateChat)
