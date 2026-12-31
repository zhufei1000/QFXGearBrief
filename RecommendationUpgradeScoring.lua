-- One snapshot per equipment, specialization or recommendation mode change.
local _, ns = ...
local R = ns.Recommendations
local C = R.C
local Scoring = {}
ns.UpgradeScoring = Scoring
local ItemString, GetRatings = ns.UpgradeItems.Key, ns.UpgradeItems.Ratings
local neutralWeights = {crit = 1, haste = 1, mastery = 1, versatility = 1}
local statPreference = 0.50
local preferredArmor = {
    MAGE = 1, PRIEST = 1, WARLOCK = 1,
    ROGUE = 2, MONK = 2, DRUID = 2, DEMONHUNTER = 2,
    HUNTER = 3, SHAMAN = 3, EVOKER = 3,
    WARRIOR = 4, PALADIN = 4, DEATHKNIGHT = 4,
}

function Scoring.BuildProfile(generation)
    local equipped, occupied = {}, {}
    for _, slotInfo in ipairs(R.slots) do
        local slot = slotInfo[1]
        local link = GetInventoryItemLink("player", slot)
        equipped[slot] = ItemString(link)
        occupied[slot] = not C.Safe(link) or link ~= nil
    end
    local specID = C.Spec("player")
    local _, classFile = UnitClass("player")
    local profile = {
        equipped = equipped, occupied = occupied, specID = specID,
        level = C.Number(UnitLevel("player")), tolerance = R:GetUpgradeTolerance() / 100,
        armorSubclass = C.Safe(classFile) and preferredArmor[classFile] or nil,
        generation = generation, dynamicWeights = neutralWeights,
    }
    local dualWield = CanDualWield and CanDualWield()
    profile.dualWield = C.Safe(dualWield) and dualWield == true
    local spellBook = C_SpellBook
    local titanGrip = spellBook and spellBook.IsSpellKnown and spellBook.IsSpellKnown(46917)
    profile.titanGrip = C.Safe(titanGrip) and titanGrip == true
    local data = specID and R:GetData(specID, R.mode)
    if data then
        profile.gearSlots = data.gearSlots
        local weights, total, peak = {}, 0, 0
        for _, key in ipairs(R.statKeys) do
            local range = data.statRanges and data.statRanges[key]
            local median = range and C.Number(range.median)
            if median and median > 0 then
                weights[key] = median
                total = total + median
                if median > peak then peak = median end
            end
        end
        if total > 0 then
            -- Ordinary armor and jewelry share the same 1.00–1.50 scale.
            local dynamic = {}
            for _, key in ipairs(R.statKeys) do
                dynamic[key] = 1 + statPreference * ((weights[key] or 0) / peak)
            end
            profile.dynamicWeights = dynamic
            for key, weight in pairs(weights) do weights[key] = weight / total end
            profile.weights = weights
        end
    end
    return profile
end

function Scoring.ImprovesWeightedStats(weights, tolerance, oldRatings, newRatings, oldOff, newOff)
    if not (oldRatings and newRatings) then return false end
    -- If any enhancement is unknown, compare the whole layout on base stats.
    -- Keep the cached enhanced scores intact for subsequent comparisons.
    if oldRatings.unknown or newRatings.unknown or (oldOff and oldOff.unknown) or (newOff and newOff.unknown) then
        oldRatings, newRatings = oldRatings.base or oldRatings, newRatings.base or newRatings
        if oldOff then oldOff = oldOff.base or oldOff end
        if newOff then newOff = newOff.base or newOff end
    end
    local oldScore, difference = 0, 0
    for key, weight in pairs(weights) do
        local previous = oldRatings[key] + (oldOff and oldOff[key] or 0)
        local proposed = newRatings[key] + (newOff and newOff[key] or 0)
        oldScore = oldScore + previous * weight
        difference = difference + (proposed - previous) * weight
    end
    return difference > oldScore * tolerance + 1e-9
end

function Scoring.ImprovesItemStats(weights, tolerance, current, candidate)
    if not weights then return false end
    return Scoring.ImprovesWeightedStats(weights, tolerance, GetRatings(current), GetRatings(candidate))
end
