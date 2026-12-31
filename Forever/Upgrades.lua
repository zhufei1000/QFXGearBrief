-- Camelot compares the player's active raid build, independent of the inspect target.
local _, ns = ...
local read, Item = ns.Readable, C_Item
local C = {}
function C.Safe(value) return not issecretvalue or not issecretvalue(value) end
function C.Number(value) return C.Safe(value) and type(value)=="number" and value or nil end
ns.RecommendationCompat = C
local R = {C=C, L=ns.RecommendationLocale}
ns.ForeverUpgrades = R

local slots = {
    INVTYPE_HEAD=1, INVTYPE_NECK=2, INVTYPE_SHOULDER=3, INVTYPE_CHEST=5, INVTYPE_ROBE=5,
    INVTYPE_WAIST=6, INVTYPE_LEGS=7, INVTYPE_FEET=8, INVTYPE_WRIST=9, INVTYPE_HAND=10,
    INVTYPE_FINGER=11, INVTYPE_TRINKET=13, INVTYPE_CLOAK=15,
    INVTYPE_WEAPON=16, INVTYPE_WEAPONMAINHAND=16, INVTYPE_2HWEAPON=16,
    INVTYPE_WEAPONOFFHAND=17, INVTYPE_SHIELD=17, INVTYPE_HOLDABLE=17,
    INVTYPE_RANGED=18, INVTYPE_RANGEDRIGHT=18, INVTYPE_THROWN=18, INVTYPE_RELIC=18,
}
local build, worn, pending = nil, {}, {}
local reasons, store = ns.NewGearItemCache()
local revisions = {}
local pairedSlots = {[12]=11, [14]=13, [17]=16}

function R:InvalidateGearUpgrades()
    build, worn, pending = nil, {}, {}
    revisions = {}
    reasons, store = ns.NewGearItemCache()
    self:RequestGearUpgradeDisplay()
end

function R:InvalidateEquipmentSlot(slot)
    local group = pairedSlots[slot] or slot
    worn[slot] = nil
    revisions[group] = (revisions[group] or 0) + 1
    self:RequestGearUpgradeDisplay(true)
end

function R:BagGroupRevision(group)
    return revisions[group] or 0
end

function R:InvalidateUpgradeBags(bags)
    self:RequestGearUpgradeDisplay(bags or true)
end

local function waitFor(id)
    if id and not pending[id] then
        pending[id] = true
        if Item.RequestLoadItemDataByID then Item.RequestLoadItemDataByID(id) end
    end
    return nil
end

local function equipped(slot)
    if worn[slot] ~= nil then return worn[slot] end
    local link = GetInventoryItemLink("player",slot)
    if not C.Safe(link) then return nil end
    if not link then
        local id = read(GetInventoryItemID("player",slot))
        if id then return waitFor(id) end
        worn[slot] = false
    else
        local id,_,_,kind = Item.GetItemInfoInstant(link)
        if not read(id) or not read(kind) then return waitFor(read(GetInventoryItemID("player",slot))) end
        worn[slot] = {id=id,link=link,kind=kind}
    end
    return worn[slot]
end

local function score(slot,id)
    local list = build.Gear[slot]
    if list then
        for _,row in ipairs(list) do
            if row[2]==id then return row[1] end
        end
    end
end

local function level(item)
    if not item.level then
        item.level = C.Number(Item.GetDetailedItemLevelInfo(item.link))
        if not item.level or item.level<=0 then
            item.level = nil
            return waitFor(item.id)
        end
    end
    return item.level
end

-- Only compare numeric values within a single slot's list. Equal observations
-- are ties even when one row sorts first by item ID.
local function compare(slot, candidate, current)
    if current==nil then return nil end
    if not current then return "upgradeEmpty" end
    if current.link==candidate.link then return false end
    local new, old = score(slot,candidate.id), score(slot,current.id)
    if new and old then
        if new<=old then return false end
        if build.metric=="USAGE" then return "upgradeUsage" end
        return build.metric=="HPS" and "upgradeHealing" or "upgradeDamage"
    end
    if new or old then return new and "upgradeRank" or false end
    local a,b = level(candidate),level(current)
    if not a or not b then return nil end
    return a>b and "upgradeLevel" or false
end

local function conflicts(candidate,other)
    if not other then return false end
    if Item.GetItemUniqueness then
        local category,limit = Item.GetItemUniqueness(candidate.link)
        if C.Number(limit)==1 then
            return other.id==candidate.id or (C.Number(category) and category>0
                and category==C.Number(Item.GetItemUniqueness(other.link)))
        end
    end
    return false
end

local function paired(slot,candidate)
    local first,second = equipped(slot),equipped(slot+1)
    if first==nil or second==nil then return nil end
    -- A ranked pair uses two distinct picks, as in the character panel.
    local ranked = score(slot,candidate.id)
    if (first and first.id==candidate.id and (ranked or first.link==candidate.link))
        or (second and second.id==candidate.id and (ranked or second.link==candidate.link)) then return false end
    if conflicts(candidate,first) then return compare(slot,candidate,first) end
    if conflicts(candidate,second) then return compare(slot,candidate,second) end
    if not first or not second then return "upgradeEmpty" end
    if ranked and (not score(slot,first.id) or not score(slot,second.id)) then return "upgradeRank" end
    -- Target the weaker piece, so the displayed reason matches that replacement.
    local better = compare(slot,first,second)
    if better==nil then return nil end
    return compare(slot,candidate,better and second or first)
end

local function evaluate(link,id,kind,slot)
    if not slot or (slot==18 and not ns.HasRangedSlot) then return false end
    local name,_,_,_,required = Item.GetItemInfo(link)
    if not read(name) then return waitFor(id) end
    if C.Number(required) and required>(C.Number(UnitLevel("player")) or 0) then return false end
    if C_PlayerInfo and C_PlayerInfo.CanUseItem then
        if not read(C_PlayerInfo.CanUseItem(id)) then return false end
    elseif Item.IsEquippableItem and not read(Item.IsEquippableItem(link)) then return false end
    if build==nil then build = ns.ForeverPlayerBuild() or false end
    if not build then return false end
    local candidate = {id=id,link=link}
    if slot==11 or slot==13 then return paired(slot,candidate) end
    if slot~=16 and slot~=17 then return compare(slot,candidate,equipped(slot)) end

    local main = equipped(16)
    if main==nil then return nil end
    local dual = CanDualWield and read(CanDualWield())
    local offAllowed = main and main.kind~="INVTYPE_2HWEAPON"
    if slot==17 then
        if not offAllowed or (kind=="INVTYPE_WEAPONOFFHAND" and not dual)
            or conflicts(candidate,main) then return false end
        return compare(17,candidate,equipped(17))
    end
    local off = equipped(17)
    if off==nil then return nil end
    if kind=="INVTYPE_2HWEAPON" or not conflicts(candidate,off) then
        local reason = compare(16,candidate,main)
        if reason~=false then return reason end
    end
    if kind=="INVTYPE_WEAPON" and dual and offAllowed and not conflicts(candidate,main) then
        return compare(17,candidate,off)
    end
    return false
end

function R:GearUpgradeReason(link)
    if InCombatLockdown() or not C.Safe(link) or type(link)~="string" or link=="" then return false end
    local entry = reasons[link]
    if entry and entry.revision == self:BagGroupRevision(entry.group) then return entry.reason end
    local id,_,_,kind = Item.GetItemInfoInstant(link)
    if not read(id) then waitFor(tonumber(link:match("item:(%d+)"))); return false end
    local slot = slots[read(kind)]
    local group = pairedSlots[slot] or slot or 0
    local reason = evaluate(link,id,kind,slot)
    if reason~=nil then store(link,{reason=reason,group=group,revision=self:BagGroupRevision(group)}) end
    return reason or false
end

function R:IsGearUpgrade(link)
    return not not self:GearUpgradeReason(link)
end

function R:BagDisplayState(link)
    local entry = reasons[link]
    if not entry or entry.revision ~= self:BagGroupRevision(entry.group) then return false end
    return true, entry.group, entry.revision
end

local events = LibStub:GetLibrary("LibEvent.7000")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LEVEL_UP","PLAYER_EQUIPMENT_CHANGED",
    "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","BAG_UPDATE","BAG_UPDATE_DELAYED","ADDON_LOADED","PLAYER_TALENT_UPDATE"}) do
    events:attachEvent(event,function(_,arg) R:GearUpgradeOnEvent(event,arg) end)
end
events:attachEvent("ITEM_DATA_LOAD_RESULT",function(_,id,success)
    if read(id) and pending[id] then
        pending[id]=nil
        if read(success) then R:InvalidateGearUpgrades() end
    end
end)
