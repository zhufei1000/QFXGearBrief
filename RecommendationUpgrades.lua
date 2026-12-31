local _, ns = ...
local R = ns.Recommendations
local C = R.C
local Item = C_Item

local Items, Scoring = ns.UpgradeItems, ns.UpgradeScoring
local GetItem, ItemString, GetRatings = Items.Get, Items.Key, Items.Ratings
local IsReadableTable, jewelryKinds = Items.IsReadableTable, Items.Jewelry
local ImprovesWeightedStats, ImprovesItemStats = Scoring.ImprovesWeightedStats, Scoring.ImprovesItemStats
local mainHand, offHand = 16, 17
local weaponSlots = {[mainHand] = true, [offHand] = true}
local weaponKinds = {onehand = true, twohand = true, ranged = true}
local offHandShieldKinds = {shield = true, held = true}
local offHandComparableKinds = {shield = true, held = true, onehand = true}
local armorSlots = {[1] = true, [3] = true, [5] = true, [6] = true,
    [7] = true, [8] = true, [9] = true, [10] = true}
local context, generation, bagRevision = nil, 0, 0
local catalyst = ns.upgradeCatalyst
local pairedSlots = {[12]=11, [14]=13, [17]=16}

-- Collect cross-slot dependencies while testing a candidate and its partners.
local function TrackGroup(profile, field)
    local groups = profile[field]
    if not groups then groups = {}; profile[field] = groups end
    groups[profile.checkGroup] = true
end

local function CanEquip(profile, item)
    if item.usabilityGeneration == profile.generation then return item.usable end

    local allowed = profile.level and item.requiredLevel and profile.level >= item.requiredLevel
        and (not armorSlots[item.slots[1]] or profile.armorSubclass == item.subclass)
    local playerInfo = C_PlayerInfo
    if allowed and playerInfo and playerInfo.CanUseItem then
        local usable = playerInfo.CanUseItem(item.id)
        allowed = C.Safe(usable) and usable == true
    end
    item.usabilityGeneration, item.usable = profile.generation, allowed == true
    return item.usable
end

local function SameLimit(candidate, id, category)
    local limitCategory = candidate.limitCategory
    return candidate.id == id or (limitCategory and limitCategory > 0 and limitCategory == category)
end

-- The same equipped uniqueness categories are shared by all candidates in a
-- profile. A numeric removal denotes one slot; weapon changes remove both hands.
local function FitsUniqueLimit(candidate, profile, removed, partner)
    local limit = candidate.limitMax
    if limit == nil then return false end
    if limit < 1 then return true end
    TrackGroup(profile, "uniqueGroups")
    if partner and SameLimit(candidate, partner.id, partner.limitCategory) then limit = limit - 1 end
    if limit <= 0 then return false end

    local limits = profile.uniqueLimits
    if not limits then
        limits = {}
        profile.uniqueLimits = limits
    end
    for slot, itemLink in pairs(profile.equipped) do
        if slot ~= removed and not (removed == weaponSlots and weaponSlots[slot]) then
            local entry = limits[slot]
            if not entry then
                entry = {id = tonumber(itemLink:match("^item:(%d+)")),
                    category = C.Number(Item.GetItemUniqueness(itemLink))}
                limits[slot] = entry
            end
            if SameLimit(candidate, entry.id, entry.category) then
                limit = limit - 1
                if limit <= 0 then return false end
            end
        end
    end
    return true
end

-- Only build a physical inventory when a comparison actually needs partners,
-- empty-slot candidates or conversion locations. Keep empty slots as false.
local function MarkChanged(profile, link)
    if not link then return end
    local group = Items.BagGroup(ItemString(link))
    if group then profile.groupRevision[group] = bagRevision
    elseif group == nil then profile.allRevision = bagRevision end
end

local function ReadBag(profile, bag)
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemLink) then
        profile.allRevision, profile.bagContents[bag] = bagRevision, nil
        return
    end
    local contents = profile.bagContents[bag]
    local count = C.Number(C_Container.GetContainerNumSlots(bag))
    if not count then profile.allRevision = bagRevision; count = 0 end
    local slots = contents or {}
    for i = 1, math.max(count, #slots) do
        local value
        if i <= count then
            local ok, link = pcall(C_Container.GetContainerItemLink, bag, i)
            if not ok or not C.Safe(link) or (link and link ~= slots[i] and not ItemString(link)) then
                profile.allRevision = bagRevision
                link = nil
            end
            value = link or false
        end
        if slots[i] ~= value then
            if contents then
                MarkChanged(profile, slots[i])
                MarkChanged(profile, value)
            end
            slots[i] = value
        end
    end
    profile.bagContents[bag] = slots
end

local function UpdateContents(profile)
    if not profile.bagContents then
        profile.bagContents, profile.groupRevision = {}, {}
        for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5) do ReadBag(profile, bag) end
    elseif profile.dirtyBags then
        for bag in pairs(profile.dirtyBags) do ReadBag(profile, bag) end
        profile.dirtyBags = nil
    end
end

local function GroupRevision(profile, group)
    -- Negative groups depend only on worn gear. Positive groups also
    -- depend on bag contents (partners, empty slots or conversions).
    local equipped = profile.equipmentRevision and profile.equipmentRevision[math.abs(group)] or 0
    if group < 0 then return equipped end
    if profile.dirtyBags then UpdateContents(profile) end
    return math.max(equipped, profile.allRevision or 0, profile.groupRevision and profile.groupRevision[group] or 0)
end

-- Only reuse reads for a delayed pass. Immediate host callbacks can precede BAG_UPDATE.
function R:SnapshotBagLink(bag, slot)
    if not context or not context.bagContents then return end
    if context.dirtyBags then UpdateContents(context) end
    local contents = context.bagContents[bag]
    if contents then return contents[slot] end
end

local function GetBagSlots(profile)
    if profile.bagSlots then return profile.bagSlots end
    UpdateContents(profile)
    local locations = {}
    for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5) do
        for bagSlot, link in ipairs(profile.bagContents[bag] or {}) do
            local key = link and ItemString(link)
            if key then
                local positions = locations[key]
                if not positions then positions = {}; locations[key] = positions end
                local n = #positions
                positions[n + 1], positions[n + 2] = bag, bagSlot
            end
        end
    end
    profile.bagSlots = locations
    return locations
end

local function CanConvertToSet(profile, link, slot, setID, item)
    if not (item.catalystBonus and catalyst.slots[slot] and catalyst.sets[setID]
        and C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and Item.IsItemConvertibleAndValidForPlayer
        and C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemLink
        and ItemLocation and ItemLocation.CreateFromBagAndSlot) then return false end
    local currency = C_CurrencyInfo.GetCurrencyInfo(catalyst.currencyID)
    local quantity = IsReadableTable(currency) and C.Number(currency.quantity)
    -- The verified Season 2 class conversion costs one charge.
    if not quantity or quantity < 1 then return false end

    local positions = GetBagSlots(profile)[link]
    if not positions then return false end
    for index = 1, #positions, 2 do
        local location = ItemLocation:CreateFromBagAndSlot(positions[index], positions[index + 1])
        local convertible = Item.IsItemConvertibleAndValidForPlayer(location)
        if C.Safe(convertible) and convertible then return true end
    end
    return false
end

local function GetSetCounts(profile)
    if profile.setCounts then return profile.setCounts end
    local counts = {}
    for slot, occupied in pairs(profile.occupied) do
        if occupied then
            local link = profile.equipped[slot]
            if not link then return end
            local name, _, _, _, _, _, _, _, _, _, _, _, _, _, _, setID = Item.GetItemInfo(link)
            if not C.Safe(name) or not C.Safe(setID) then return end
            if not name then
                R:RequestItem(tonumber(link:match("^item:(%d+)")), "upgrade")
                return
            end
            setID = C.Number(setID)
            if setID and setID > 0 then counts[setID] = (counts[setID] or 0) + 1 end
        end
    end
    profile.setCounts = counts
    return counts
end

local function ChangeSet(changes, id, amount)
    if id and id ~= 0 then changes[id] = (changes[id] or 0) + amount end
end

local function EvaluateSetChanges(profile, changes)
    local gain = false
    for id, difference in pairs(changes) do
        if difference ~= 0 then
            TrackGroup(profile, "setGroups")
            local counts = GetSetCounts(profile)
            local thresholds = ns.upgradeSetThresholds[id]
            if not counts or (not thresholds and difference < 0) then return false, false end
            local before = counts[id] or 0
            local after = before + difference
            for _, threshold in ipairs(thresholds or {}) do
                if before >= threshold and after < threshold then return false, false end
                if after >= threshold and before < threshold then gain = true end
            end
        end
    end
    return true, gain
end

-- A successful comparison returns its locale key. Keep the verdict and reason together.
local function SlotUpgradeReason(profile, link, slot, current, candidate, improvement)
    -- Jewelry must improve its weighted score even when it would complete a set.
    if jewelryKinds[candidate.kind] and not improvement then return false end
    local currentSet = current and current.setID or 0
    if currentSet == candidate.setID and (currentSet ~= 0 or not candidate.catalystBonus) then return improvement end
    local changes = {}
    ChangeSet(changes, currentSet, -1)
    ChangeSet(changes, candidate.setID, 1)
    local preserves, gains = EvaluateSetChanges(profile, changes)
    if preserves and (gains or improvement) then return gains and "upgradeSet" or improvement end
    if candidate.setID ~= 0 or not candidate.catalystBonus or not catalyst.slots[slot] then return false end

    TrackGroup(profile, "setGroups")
    local counts = GetSetCounts(profile)
    for id in pairs(counts or {}) do
        if catalyst.sets[id] then
            ChangeSet(changes, id, 1)
            preserves, gains = EvaluateSetChanges(profile, changes)
            if preserves and (gains or improvement) and CanConvertToSet(profile, link, slot, id, candidate) then
                return "upgradeCatalyst"
            end
            ChangeSet(changes, id, -1)
        end
    end
    return false
end

local function hasRanking(record)
    if not record then return false end
    local entries = record.rankedItems or record.top3
    return (entries and #entries > 0) or (record.bisItems and next(record.bisItems))
end

local function HasSlotRanking(gearSlots, slot)
    if not gearSlots then return false end
    if hasRanking(gearSlots[slot]) then return true end
    if slot == 11 or slot == 13 then return hasRanking(gearSlots[slot + 1]) end
    if slot == 12 or slot == 14 then return hasRanking(gearSlots[slot - 1]) end
end

local function RankingReason(gearSlots, slot, oldRank, newRank)
    local ranking = gearSlots and gearSlots[slot == 14 and 13 or slot]
    local values = ranking and ranking.rankValues
    local old, new = values and values[oldRank], values and values[newRank]
    if not old or not new or old <= 0 or new <= old then return "upgradeRank" end
    local metric = ranking.weaponMetric or ranking.trinketMetric
    if metric == "DPS" then return "upgradeDamage" end
    if metric == "HPS" then return "upgradeHealing" end
    return "upgradeUsage"
end

local function ImprovesSlot(profile, slot, current, candidate, exact)
    local currentTrack, candidateTrack = current.trackLevel, candidate.trackLevel
    local kind = candidate.kind
    local oldRank, newRank
    local tolerance = exact and 0 or profile.tolerance
    if jewelryKinds[kind] then
        -- Tracks affect projected ratings only. Rankings never decide jewelry upgrades.
        return ImprovesItemStats(profile.dynamicWeights, tolerance, current, candidate) and "upgradeStats"
    end
    if kind == "trinket" and candidate.limitMax == 1 and current.id == candidate.id then
        return currentTrack ~= nil and candidateTrack ~= nil and candidateTrack > currentTrack and "upgradeLevel"
    end

    if kind ~= "trinket" then
        if current.unknownTrack or candidate.unknownTrack then return false end
        if not currentTrack or not candidateTrack then return candidate.itemLevel > current.itemLevel and "upgradeLevel" end
        if currentTrack ~= candidateTrack then return candidateTrack > currentTrack and "upgradeLevel" end
        if not weaponKinds[kind] then
            if kind == "shield" or kind == "held" then
                oldRank = R:UpgradeRank(profile.gearSlots, slot, current.id) or math.huge
                newRank = R:UpgradeRank(profile.gearSlots, slot, candidate.id) or math.huge
                if oldRank ~= newRank then
                    return newRank < oldRank and RankingReason(profile.gearSlots, slot, oldRank, newRank)
                end
            end
            if current.setID == 0 and candidate.setID == 0 then
                return ImprovesItemStats(profile.dynamicWeights, tolerance, current, candidate) and "upgradeStats"
            end
        end
    end
    oldRank = oldRank or R:UpgradeRank(profile.gearSlots, slot, current.id) or math.huge
    newRank = newRank or R:UpgradeRank(profile.gearSlots, slot, candidate.id) or math.huge
    if oldRank ~= newRank then
        return newRank < oldRank and RankingReason(profile.gearSlots, slot, oldRank, newRank)
    end
    if kind == "trinket" then
        if newRank == math.huge and (HasSlotRanking(profile.gearSlots, slot)
            or current.unknownTrack or candidate.unknownTrack) then return false end
        if currentTrack and candidateTrack and currentTrack ~= candidateTrack then
            return candidateTrack > currentTrack and "upgradeLevel"
        end
        return candidate.itemLevel > current.itemLevel and "upgradeLevel"
    end

    if newRank < math.huge then return candidate.itemLevel > current.itemLevel and "upgradeLevel" end
    if ImprovesItemStats(profile.weights, tolerance, current, candidate) then return "upgradeStats" end
    if profile.weights or HasSlotRanking(profile.gearSlots, slot) then return false end
    return candidate.itemLevel > current.itemLevel and "upgradeLevel"
end

local function FitsSlot(profile, item, slot)
    for _, allowed in ipairs(item.slots) do
        if slot == allowed then
            if slot == mainHand or item.classID ~= 2 then return true end
            if not (profile.dualWield or profile.titanGrip) then return false end
            if item.kind ~= "twohand" then return true end
            local subclass = item.subclass
            return profile.titanGrip and (subclass == 1 or subclass == 5 or subclass == 6 or subclass == 8)
        end
    end
    return false
end

local function WeaponSpecMatches(profile, link, item, slot)
    if not profile.specID then return end
    if item.specGeneration == profile.generation then return item.specMatch end
    local specs = Item.GetItemSpecInfo and Item.GetItemSpecInfo(link)
    if IsReadableTable(specs) and #specs > 0 then
        local match = false
        for _, spec in ipairs(specs) do
            if C.Number(spec) == profile.specID then match = true; break end
        end
        item.specGeneration, item.specMatch = profile.generation, match
        return match
    end
    if R:UpgradeRank(profile.gearSlots, slot, item.id) then return true end
end

local function GetWeaponPartners(profile, slot)
    profile.weaponPartners = profile.weaponPartners or {}
    local partners = profile.weaponPartners[slot]
    if not partners then
        partners = {}
        for link, copies in pairs(GetBagSlots(profile)) do
            local item = GetItem(link)
            if item and FitsSlot(profile, item, slot) and CanEquip(profile, item)
                and WeaponSpecMatches(profile, link, item, slot) then
                partners[#partners + 1] = {link = link, count = #copies / 2, item = item}
            end
        end
        profile.weaponPartners[slot] = partners
    end
    return partners
end

local function WeaponStyle(profile, main, off)
    if not main then return end
    if main.kind == "ranged" then return not off and "single" or nil end
    if main.kind == "twohand" then
        if not off then return profile.titanGrip and "partial" or "single" end
        if not FitsSlot(profile, main, offHand) or off.classID ~= 2 then return end
    end
    return off and "pair" or "partial"
end

local function OffHandLayoutFits(profile, slot, item)
    if slot ~= offHand or not offHandShieldKinds[item.kind] then return true end
    local main = GetItem(profile.equipped[mainHand])
    return main ~= nil and WeaponStyle(profile, main, item) ~= nil
end

local function EmptySlotChoice(profile, slot)
    profile.emptyChoices = profile.emptyChoices or {}
    if profile.emptyChoices[slot] ~= nil then return profile.emptyChoices[slot] end
    local bestLink, best, bestGains
    if not profile.sortedBagLinks then
        local links = {}
        for link in pairs(GetBagSlots(profile)) do links[#links + 1] = link end
        table.sort(links)
        profile.sortedBagLinks = links
    end
    local before = Items.pendingReads
    for _, link in ipairs(profile.sortedBagLinks) do
        local item = GetItem(link)
        if item and FitsSlot(profile, item, slot) and CanEquip(profile, item)
            and FitsUniqueLimit(item, profile, slot)
            and OffHandLayoutFits(profile, slot, item)
            and (not weaponSlots[slot] or WeaponSpecMatches(profile, link, item, slot) ~= false) then
            local gains = not not SlotUpgradeReason(profile, link, slot, nil, item, false)
            local better = not best or (gains and not bestGains)
            if best and gains == bestGains then
                better = ImprovesSlot(profile, slot, best, item, true)
            end
            if better then bestLink, best, bestGains = link, item, gains end
        end
    end
    if Items.pendingReads == before then profile.emptyChoices[slot] = bestLink or false end
    return bestLink or false
end

local function WeaponLevels(main, off)
    if main.unknownTrack or (off and off.unknownTrack) then return end
    local mainLevel = main.trackLevel or main.itemLevel
    if not off then return 2 * mainLevel, 2 * main.itemLevel end
    return mainLevel + (off.trackLevel or off.itemLevel), main.itemLevel + off.itemLevel
end

local function CompareWeaponLayout(profile, previousMain, previousOff, oldStyle, main, off, slot)
    local style = WeaponStyle(profile, main, off)
    if not style or not FitsUniqueLimit(main, profile, weaponSlots, off)
        or (off and not FitsUniqueLimit(off, profile, weaponSlots, main)) then return false end

    local changes = {}
    ChangeSet(changes, previousMain and previousMain.setID, -1)
    ChangeSet(changes, previousOff and previousOff.setID, -1)
    ChangeSet(changes, main.setID, 1)
    ChangeSet(changes, off and off.setID, 1)
    local preserves, gains = EvaluateSetChanges(profile, changes)
    if not preserves then return false end
    if gains then return "upgradeSet" end
    if not oldStyle then return not profile.occupied[mainHand] and "upgradeEmpty" end

    local current, candidate = previousMain, main
    if slot == offHand then current, candidate = previousOff, off end
    local sameOtherHand = (slot == mainHand and off == previousOff) or (slot == offHand and main == previousMain)
    if sameOtherHand and style == oldStyle and current and current.kind == candidate.kind then
        return ImprovesSlot(profile, slot, current, candidate)
    end
    if not current and style == "pair" and oldStyle == "partial" and main == previousMain then return "upgradeEmpty" end
    if style == "partial" or oldStyle == "partial" then return false end

    local oldCap, oldLevel = WeaponLevels(previousMain, previousOff)
    local newCap, newLevel = WeaponLevels(main, off)
    if oldCap == nil or newCap == nil then return false end
    if newCap ~= oldCap then return newCap > oldCap and "upgradeLevel" end
    if newLevel ~= oldLevel then return newLevel > oldLevel and "upgradeLevel" end
    if not profile.weights then return false end
    local oldMainRatings, newMainRatings = GetRatings(previousMain), GetRatings(main)
    local oldOffRatings = previousOff and GetRatings(previousOff)
    local newOffRatings = off and GetRatings(off)
    if not (oldMainRatings and newMainRatings and (not previousOff or oldOffRatings)
        and (not off or newOffRatings)) then return false end

    return ImprovesWeightedStats(profile.weights, profile.tolerance, oldMainRatings, newMainRatings,
        oldOffRatings, newOffRatings) and "upgradeStats"
end

local function WeaponUpgradeReason(profile, link, candidate)
    local main = GetItem(profile.equipped[mainHand])
    local off = GetItem(profile.equipped[offHand])
    if (profile.occupied[mainHand] and not main) or (profile.occupied[offHand] and not off) then return false end
    local oldStyle = WeaponStyle(profile, main, off)

    for _, slot in ipairs(candidate.slots) do
        if FitsSlot(profile, candidate, slot) then
            local matches = WeaponSpecMatches(profile, link, candidate, slot)
            local current = main
            if slot == offHand then current = off end
            local sameType = current and current.kind == candidate.kind and current.subclass == candidate.subclass
            if matches or (matches == nil and sameType) then
                local newMain, newOff = main, off
                if slot == mainHand then
                    newMain = candidate
                    if candidate.kind == "ranged"
                        or (candidate.kind == "twohand" and not FitsSlot(profile, candidate, offHand)) then
                        newOff = nil
                    end
                else
                    newOff = candidate
                end
                local fill = not profile.occupied[slot] and (slot == mainHand or oldStyle == "partial")
                if (not fill or EmptySlotChoice(profile, slot) == link) and newMain then
                    local reason = CompareWeaponLayout(profile, main, off, oldStyle, newMain, newOff, slot)
                    if reason then return reason end
                end

                -- A layout switch may require a compatible piece already in the bags.
                if matches and oldStyle == "single" and candidate.kind ~= "ranged"
                    and (slot == offHand or candidate.kind == "onehand") then
                    local partnerSlot = slot == mainHand and offHand or mainHand
                    for _, partner in ipairs(GetWeaponPartners(profile, partnerSlot)) do
                        if partner.link ~= link or partner.count >= 2 then
                            local pairMain, pairOff = candidate, partner.item
                            if slot == offHand then pairMain, pairOff = partner.item, candidate end
                            if WeaponStyle(profile, pairMain, pairOff) == "pair" then
                                local reason = CompareWeaponLayout(profile, main, off, oldStyle, pairMain, pairOff, slot)
                                if reason then return reason end
                            end
                        end
                    end
                end
            end
        end
    end
    return false
end

local function CandidateUpgradeReason(profile, link, candidate)
    if not CanEquip(profile, candidate) then return false end
    if weaponKinds[candidate.kind] then return WeaponUpgradeReason(profile, link, candidate) end
    if offHandShieldKinds[candidate.kind] then
        if WeaponSpecMatches(profile, link, candidate, offHand) == false then return false end
        if not OffHandLayoutFits(profile, offHand, candidate) then
            return WeaponUpgradeReason(profile, link, candidate)
        end
    end

    for _, slot in ipairs(candidate.slots) do
        local current = GetItem(profile.equipped[slot])
        local layoutFits = OffHandLayoutFits(profile, slot, candidate)
        local offHandShield = slot == offHand and offHandShieldKinds[candidate.kind]
        local comparable = layoutFits and current and (current.classID == candidate.classID
            and current.subclass == candidate.subclass and current.kind == candidate.kind
            or offHandShield and offHandComparableKinds[current.kind])
        if comparable and FitsUniqueLimit(candidate, profile, slot) then
            local improvement = ImprovesSlot(profile, slot, current, candidate)
            local reason = SlotUpgradeReason(profile, link, slot, current, candidate, improvement)
            if reason then return reason end
        end
        if layoutFits and not profile.occupied[slot] and EmptySlotChoice(profile, slot) == link then
            return "upgradeEmpty"
        end
    end
    return false
end

function R:GearUpgradeReason(itemLink)
    if InCombatLockdown() then return false end
    local link = ItemString(itemLink)
    local candidate = GetItem(link)
    if not candidate then return false end
    if candidate.upgradeGeneration ~= generation
        or (candidate.bagGroup and candidate.bagRevision ~= GroupRevision(context, candidate.bagGroup)) then
        if not context then context = Scoring.BuildProfile(generation) end
        -- Either side of the comparison can have temporarily unavailable ratings.
        local before = Items.pendingReads
        local group = pairedSlots[candidate.slots[1]] or candidate.slots[1]
        context.checkGroup = group
        candidate.upgradeReason = CandidateUpgradeReason(context, link, candidate)
        context.checkGroup = nil
        candidate.upgradeGeneration = Items.pendingReads == before and context.generation or nil
        -- Only pair selection, filling an empty slot and Catalyst conversion
        -- can depend on other bag contents or the location of this copy.
        local slots = candidate.slots
        local depends = weaponKinds[candidate.kind] or candidate.catalystBonus
            or not context.occupied[slots[1]] or (slots[2] and not context.occupied[slots[2]])
        candidate.bagGroup = depends and group or -group
        candidate.bagRevision = GroupRevision(context, candidate.bagGroup)
    end
    return candidate.upgradeReason
end

function R:IsGearUpgrade(itemLink)
    return not not self:GearUpgradeReason(itemLink)
end

function R:BagDisplayState(link, key)
    local item = Items.Cached(key or ItemString(link))
    if item == false then return true end
    if not item or item.upgradeGeneration ~= generation then return false end
    return true, item.bagGroup, item.bagRevision
end

function R:BagGroupRevision(group)
    if context then return GroupRevision(context, group) end
end

function R:HasBagComparisons()
    return context and context.bagContents ~= nil
end

local function EquipmentRules(link, occupied)
    if not occupied then return 0, 0 end
    if not link then return end
    local name, _, _, _, _, _, _, _, _, _, _, _, _, _, _, setID = Item.GetItemInfo(link)
    if not C.Safe(name) or not name or not C.Safe(setID) then return end
    local category = Item.GetItemUniqueness and Item.GetItemUniqueness(link)
    if not C.Safe(category) then return end
    return C.Number(setID) or 0, C.Number(category) or 0
end

function R:InvalidateEquipmentSlot(slot)
    local profile = context
    if not profile or profile.occupied[slot] == nil then return end
    local raw = GetInventoryItemLink("player", slot)
    local link = ItemString(raw)
    if not C.Safe(raw) or (raw and not link) then return self:InvalidateGearUpgrades() end
    local oldSet, oldCategory = EquipmentRules(profile.equipped[slot], profile.occupied[slot])
    local newSet, newCategory = EquipmentRules(link, raw ~= nil)
    if not oldSet or not newSet then return self:InvalidateGearUpgrades() end
    profile.equipped[slot], profile.occupied[slot] = link, raw ~= nil
    profile.uniqueLimits, profile.setCounts, profile.emptyChoices = nil, nil, nil
    bagRevision = bagRevision + 1
    local revisions = profile.equipmentRevision or {}
    profile.equipmentRevision = revisions
    revisions[pairedSlots[slot] or slot] = bagRevision
    if oldSet ~= newSet and profile.setGroups then
        for group in pairs(profile.setGroups) do revisions[group] = bagRevision end
    end
    if oldCategory ~= newCategory and profile.uniqueGroups then
        for group in pairs(profile.uniqueGroups) do revisions[group] = bagRevision end
    end
    if self.RequestGearUpgradeDisplay then self:RequestGearUpgradeDisplay(true) end
end

function R:InvalidateUpgradeBags(bags)
    if context then
        bagRevision = bagRevision + 1
        if not bags then
            context.allRevision = bagRevision
            context.bagContents, context.dirtyBags = nil, nil
        elseif context.bagContents then
            context.dirtyBags = context.dirtyBags or {}
            for bag in pairs(bags) do context.dirtyBags[bag] = true end
        end
        context.bagSlots, context.sortedBagLinks, context.weaponPartners = nil, nil, nil
        context.emptyChoices = nil
    end
    if self.RequestGearUpgradeDisplay then self:RequestGearUpgradeDisplay(bags or true) end
end

function R:InvalidateGearUpgrades(clearItems)
    if clearItems then Items.Clear() end
    if context then generation, context = generation + 1, nil end
    if self.RequestGearUpgradeDisplay then self:RequestGearUpgradeDisplay() end
end
