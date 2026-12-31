-- Retail item-link, stat projection and shared bag/tooltip regression.
local ns = {}
local function load(name)
    assert(loadfile("Recommendation" .. name .. ".lua"))("QFXGearBrief", ns)
end
local onEvent
function CreateFrame()
    return {RegisterEvent = function() end, SetScript = function(_, _, handler) onEvent = handler end}
end
assert(loadfile("DisplayStyles.lua"))("QFXGearBrief", ns)
function GetLocale() return "zhCN" end
load("Locale")
load("Compat")
load("Core")
local R = ns.Recommendations

local combat = false
function GetTime() return 0 end
function InCombatLockdown() return combat end
function UnitLevel() return 90 end
function UnitClass() return "Hunter", "HUNTER", 3 end
C_SpecializationInfo = {
    GetSpecialization = function() return 1 end,
    GetSpecializationInfo = function() return 64, "Frost", nil, 123 end,
}
CR_CRIT_MELEE, CR_HASTE_MELEE, CR_MASTERY, CR_VERSATILITY_DAMAGE_DONE = 1, 2, 3, 4
local playerRatings = {930, 750, 300, 200}
function GetCombatRating(index) return playerRatings[index] end
local data = {
    statRanges = {crit = {median = 950}, haste = {median = 800}, mastery = {median = 600}, versatility = {median = 200}},
    statOrder = {"crit", "haste", "mastery", "versatility"},
}
function R:GetData() return data end

local function link(id, rankBonus, enchant, gem)
    return ("item:%d:%d:%d:0:0:0:0:0:90:64::16:2:6652:%d:1:28:3210:"):format(
        id, enchant or 0, gem or 0, rankBonus)
end
local oldCloak = "item:193763::::::::90:261::179:5:12835:42:13662:12699:11215:1:28:1279:::::"
local newCloak = "item:268253::::::::90:261::95:4:6652:13662:13334:12854:::::"
local wear = {
    [9] = link(100, 12846),
    [11] = link(110, 12846, 7964),
    [12] = link(120, 12846),
    [15] = oldCloak,
}
function GetInventoryItemLink(_, slot) return wear[slot] end
local fixtures = {
    [100] = {{160, 0, 80}, {160, 0, 80}},
    [101] = {{90, 45, 0}, {160, 85, 0}},
    [102] = {{80, 60, 0}, {115, 105, 0}},
    [103] = {{120, 50, 0}, {160, 85, 0}},
    [104] = {{210, 55, 0}}, [105] = {{155, 55, 0}}, [106] = {{155, 55, 0}},
    [107] = {{161, 0, 80}, {161, 0, 80}}, [108] = {{210, 100, 0}},
    [109] = {{100, 0, 0, 185}, {100, 0, 0, 185}},
    [110] = {{170, 0, 150}, {170, 0, 150}},
    [120] = {{110, 0, 120}, {110, 0, 120}},
    [121] = {{120, 40, 0}, {150, 100, 0}},
    [122] = {{120, 40, 0}, {150, 100, 0}},
    [123] = {{140, 100, 0}},
    [124] = {{50, 50, 0, 0}}, [125] = {{0, 0, 100, 100}},
    [126] = {{90, 90, 0, 0}}, [127] = {{0, 0, 101, 101}},
    [128] = {{80, 80, 0, 0}}, [145] = {{80, 80, 0, 0}},
    [130] = {}, [131] = {}, [132] = {},
    [140] = {{105, 35, 0}, {105, 35, 0}}, [141] = {{160, 100, 0}}, [142] = {{130, 20, 80}, {130, 20, 80}},
    [143] = {{50, 50, 0, 0}}, [144] = {{0, 0, 100, 100}},
    [160] = {}, [161] = {}, [162] = {}, [163] = {}, [164] = {}, [165] = {}, [166] = {},
    [167] = {{500, 0, 0, 0}, {500, 0, 0, 0}},
    [168] = {{0, 0, 0, 700}, {0, 0, 0, 700}},
    [169] = {{500, 0, 0, 0}, {500, 0, 0, 0}},
    [170] = {{0, 0, 0, 700}, {0, 0, 0, 700}},
    [171] = {{500, 0, 0, 0}, {500, 0, 0, 0}},
    [172] = {{0, 0, 0, 700}, {0, 0, 0, 700}},
    [301] = {}, [302] = {}, [303] = {}, [304] = {}, [305] = {}, [306] = {}, [307] = {},
    [193763] = {{36, 61, 0}, {40, 67, 0}},
    [268253] = {{0, 33, 80}, {0, 33, 80}},
}
local tokens = {"ITEM_MOD_CRIT_RATING_SHORT", "ITEM_MOD_HASTE_RATING_SHORT", "ITEM_MOD_MASTERY_RATING_SHORT", "ITEM_MOD_VERSATILITY"}
local function decode(value)
    local id = tonumber(value:match("^item:(%d+)"))
    local bonus = tonumber(value:match(":(128%d%d):"))
    return id, bonus
end
local function level(bonus)
    if bonus == 12841 then return 305, 1, 321 end
    if bonus == 12846 then return 321, 6, 321 end
    if bonus == 12833 then return 292, 1, 308 end
    if bonus == 12835 then return 298, 3, 308 end
    if bonus == 12838 then return 308, 6, 308 end
    if bonus == 12848 then return 328, 8, 0 end
    if bonus == 12849 then return 318, 1, 334 end
    if bonus == 12854 then return 334, 6, 334 end
    if bonus == 12855 then return 337, 7, 0 end
    if bonus == 12856 then return 341, 8, 0 end
end
local itemSets, requiredLevels = {}, {}
local blockedItems = {}
C_PlayerInfo = {CanUseItem = function(id) return not blockedItems[id] end}
C_TradeSkillUI = {GetItemCraftedQualityByItemInfo = function(value)
    if type(value) ~= "string" then return end
    local id, bonus = decode(value)
    if id == 141 and (bonus == 12807 or bonus == 12808) then return 2 end
    if bonus == 12802 and id == 141 then return 5 end
    if bonus == 12802 and (id == 104 or id == 105) then return 3 end
end}
local tierSlots = {[301] = "INVTYPE_LEGS", [302] = "INVTYPE_HEAD", [303] = "INVTYPE_SHOULDER",
    [304] = "INVTYPE_CHEST", [305] = "INVTYPE_HAND", [306] = "INVTYPE_LEGS", [307] = "INVTYPE_LEGS"}
C_Item = {
    GetItemInfoInstant = function(value)
        local id = decode(value)
        if id > 100000 then return id, nil, nil, "INVTYPE_CLOAK", nil, 4, 1 end
        if tierSlots[id] then return id, nil, nil, tierSlots[id], nil, 4, 3 end
        if id == 108 then return id, nil, nil, "INVTYPE_WRIST", nil, 4, 2 end
        if id == 163 or id == 166 or id == 169 or id == 170 then
            return id, nil, nil, "INVTYPE_HOLDABLE", nil, 4, 0
        end
        if id == 167 or id == 168 then return id, nil, nil, "INVTYPE_SHIELD", nil, 4, 6 end
        if id >= 160 then return id, nil, nil, id == 162 and "INVTYPE_2HWEAPON" or "INVTYPE_WEAPON", nil, 2, 7 end
        if id >= 140 then return id, nil, nil, "INVTYPE_NECK", nil, 4, 0 end
        if id >= 130 then return id, nil, nil, "INVTYPE_TRINKET", nil, 4, 0 end
        return id, nil, nil, id >= 110 and "INVTYPE_FINGER" or "INVTYPE_WRIST", nil, 4, 3
    end,
    GetItemInfo = function(value)
        local id = decode(value)
        return fixtures[id] and "Gear", nil, 4, nil, requiredLevels[id] or 1, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, itemSets[id]
    end,
    GetDetailedItemLevelInfo = function(value)
        local id, bonus = decode(value)
        if id == 193763 and bonus == 12838 then return nil end
        if not bonus and id == 123 then return 180 end
        if bonus == 12803 or bonus == 12805 then return 214 end
        if bonus == 12806 then return 204 end
        if bonus == 12809 then return 194 end
        if bonus == 12807 then return 318 end
        if bonus == 12808 then return 302 end
        if bonus == 12804 then return 130 end
        if bonus == 12801 then return 315 end
        if bonus == 12802 then return id == 104 and 318 or 331 end
        return level(bonus)
    end,
    GetItemUpgradeInfo = function(value)
        local id, bonus = decode(value)
        if bonus == 12803 then return {currentLevel = 6, maxLevel = 6, maxItemLevel = 214} end
        local _, rank, cap = level(bonus)
        if not rank then return end
        if id == 193763 or id == 268253 then cap = 0 end
        return {currentLevel = rank, maxLevel = 6, maxItemLevel = cap}
    end,
    GetItemStats = function(value)
        local id, bonus = decode(value)
        if value ~= "item:123" then
            assert(value:find(("item:%d:0:0:0:0:0:"):format(id), 1, true), "base stats exclude enchant and gems")
        end
        local preserved = id == 193763 and ":1:28:1279:"
            or (id == 268253 and ":13662:13334:" or ":1:28:3210:")
        assert(value == "item:123" or value:find(preserved, 1, true), "projected link retains its item modifiers")
        local stats, values = {}, fixtures[id][bonus == 12846 and 2 or 1]
        if not values then return end
        for i, token in ipairs(tokens) do stats[token] = values[i] end
        return stats
    end,
    GetItemSpecInfo = function(value)
        local id = decode(value)
        if id == 165 then return {62} end
        return {64}
    end,
    GetItemUniqueness = function(value)
        local id = decode(value)
        if id == 110 or id == 122 then return 27, 1 end
        if id == 121 or id == 130 then return 0, 1 end
    end,
}
Enum = {TooltipDataType = {Item = 0}, TooltipDataLineType = {
    ItemSpellTriggerOnUse = 44, ItemSpellTriggerOnEquip = 45, ItemSpellTriggerOnProc = 46, ErrorLine = 42,
}}
local tooltipScans = 0
C_TooltipInfo = {GetHyperlink = function(value)
    tooltipScans = tooltipScans + 1
    local id = decode(value)
    return {lines = {{type = id == 103 and 45 or 0}}}
end}

load("Stats")
load("Gear")
load("UpgradeData")
assert(loadfile("GearItemCache.lua"))("QFXGearBrief",ns)
load("UpgradeItems")
load("UpgradeScoring")
load("Upgrades")
assert(loadfile("tests/upgrade_modifiers_runtime.lua"))(ns,wear,link,decode,fixtures,data)
local goodWrist = link(101, 12841)
do
    local stats, tooltip, level = C_Item.GetItemStats, C_TooltipInfo.GetHyperlink, C_Item.GetDetailedItemLevelInfo
    local hidden, oldSecret = {}, issecretvalue
    function issecretvalue(v) return rawequal(v, hidden) end
    for _, failure in ipairs({"stats", "field", "tooltip"}) do
        R:InvalidateGearUpgrades(true)
        if failure == "stats" then C_Item.GetItemStats = function() return nil end
        elseif failure == "field" then C_Item.GetItemStats = function() return {[tokens[1]]=hidden} end
        else
            C_TooltipInfo.GetHyperlink = function() return {lines={}} end
        end
        assert(not R:IsGearUpgrade(goodWrist), failure .. " unavailable")
        C_Item.GetItemStats, C_TooltipInfo.GetHyperlink, C_Item.GetDetailedItemLevelInfo = stats, tooltip, level
        assert(R:IsGearUpgrade(goodWrist), failure .. " must recover on the next check of the same link")
    end
    R:InvalidateGearUpgrades(true)
    local projectionReads = 0
    C_Item.GetDetailedItemLevelInfo = function(value)
        local id, bonus = decode(value)
        if id == 101 and bonus == 12846 then
            projectionReads = projectionReads + 1
            return nil
        end
        return level(value)
    end
    local now, refreshes, clock = 0, 0, GetTime
    GetTime = function() return now end
    R.RequestGearUpgradeDisplay = function() refreshes = refreshes + 1 end
    assert(not R:IsGearUpgrade(goodWrist) and refreshes == 1, "missing projection requests a refresh")
    assert(not R:IsGearUpgrade(goodWrist) and not R:IsGearUpgrade(goodWrist))
    assert(projectionReads == 1, "same-frame draws do not exhaust the retries")
    local missingLevel = C_Item.GetDetailedItemLevelInfo
    C_Item.GetDetailedItemLevelInfo = level
    now = now + 0.2
    assert(R:IsGearUpgrade(goodWrist), "projection recovers on the same link without clearing the cache")
    R:InvalidateGearUpgrades(true)
    C_Item.GetDetailedItemLevelInfo = missingLevel
    projectionReads, refreshes = 0, 0
    for i=1,20 do
        now = now + 0.2
        assert(not R:IsGearUpgrade(goodWrist))
    end
    assert(projectionReads == 3 and refreshes == 2, "a missing projection stops after two retries")
    C_Item.GetItemStats, C_TooltipInfo.GetHyperlink, C_Item.GetDetailedItemLevelInfo = stats, tooltip, level
    now = now + 6
    R.RequestGearUpgradeDisplay = nil
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(goodWrist), "ordinary equipment refresh recovers a late projection")
    local upgradeInfo = C_Item.GetItemUpgradeInfo
    C_Item.GetItemUpgradeInfo = function(value)
        local id, bonus = decode(value)
        if id == 101 and bonus == 12846 then return {currentLevel=1, maxLevel=6, maxItemLevel=321} end
        return upgradeInfo(value)
    end
    R:InvalidateGearUpgrades(true)
    local pending = ns.UpgradeItems.pendingReads
    assert(not R:IsGearUpgrade(goodWrist) and ns.UpgradeItems.pendingReads == pending,
        "explicit projection contradictions are still definitive")
    GetTime, C_Item.GetItemUpgradeInfo = clock, upgradeInfo
    R:InvalidateGearUpgrades(true)
    issecretvalue = oldSecret
    local effect = link(103, 12841)
    assert(not R:IsGearUpgrade(effect))
    local scans = tooltipScans
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(effect) and tooltipScans == scans, "confirmed effect exclusions stay cached")
end
assert(R:IsGearUpgrade(goodWrist), "max-rank projection can mark the lower-rank candidate")
assert(R:GearUpgradeReason(goodWrist) == "upgradeStats" and R:IsGearUpgrade(goodWrist) == true)
assert(not R:IsGearUpgrade(link(102, 12841)), "a smaller median-weighted total is not an upgrade")
assert(not R:IsGearUpgrade(link(101, 12801)), "an untracked 315 item loses to equipped 321 based on current ilvl")
local originalWrist = wear[9]
local craftedHero, craftedMyth = link(104, 12802), link(105, 12802)
wear[9] = link(101, 12846)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(craftedHero), "a 318 crafted item can outscore an unlisted 321 Hero item")
wear[9] = craftedHero
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(101, 12846)), "a 321 Hero item with worse stats cannot replace 318 crafted gear")
assert(R:IsGearUpgrade(link(102, 12849)), "Myth has a higher track than 318 crafted gear at the same ilvl")
assert(R:GearUpgradeReason(link(102, 12849)) == "upgradeLevel")
wear[9] = craftedMyth
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(102, 12854)), "a 334 Myth item with worse stats cannot replace 331 crafted gear")
assert(R:IsGearUpgrade(link(100, 12854)), "a 334 Myth item with better stats can replace 331 crafted gear")
wear[9] = link(106, 12802)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(102, 12854)), "a 331 untracked drop still compares by current ilvl")
wear[9] = originalWrist
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(103, 12841)), "special-effect armor is skipped")
assert(not R:IsGearUpgrade(link(101, 12833)), "lower-cap armor does not get an arrow")
local beforeCloakScans = tooltipScans
assert(R:IsGearUpgrade(newCloak),
    "a 334 Myth cloak exceeds the equipped Champion cloak's verified ceiling even when the client reports zero")
assert(tooltipScans == beforeCloakScans, "track comparisons do not scan equipment attributes")
assert(not R:IsGearUpgrade(link(108, 12854)), "a higher-track leather piece cannot replace a mail piece")
local getUpgradeInfo = C_Item.GetItemUpgradeInfo
C_Item.GetItemUpgradeInfo = function(value)
    local info = getUpgradeInfo(value)
    if decode(value) == 268253 then info.maxItemLevel = 340 end
    return info
end
R:InvalidateGearUpgrades(true)
assert(not R:IsGearUpgrade(newCloak), "a contradictory nonzero cap still rejects the projection")
C_Item.GetItemUpgradeInfo = getUpgradeInfo
R:InvalidateGearUpgrades(true)
local getData = R.GetData
R.GetData = function() end
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(newCloak), "the clear higher-cap armor upgrade works without sampled targets")
R.GetData = getData
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(101, 12841, 99999)), "unknown enchant still permits projected base comparison")
assert(R:IsGearUpgrade(link(121, 12841)), "the other ring is evaluated even if the first replacement loses")
assert(not R:IsGearUpgrade(link(122, 12841)), "the shared uniqueness category blocks replacing the other ring")
local oldWrist, oldFirstRing, oldSecondRing = wear[9], wear[11], wear[12]
wear[9], wear[11], wear[12] = link(100, 12838), link(110, 12838), nil
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(102, 12841)), "a lower-current-level armor item can win on its verified higher ceiling")
assert(not R:IsGearUpgrade(link(122, 12854)), "an unlisted Myth ring with a lower weighted score loses")
wear[11] = link(121, 12854)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(123, 12838)), "an unlisted Champion ring can outscore an unlisted Myth ring")
assert(R:IsGearUpgrade("item:123"), "stronger untracked ratings can displace a tracked ring")
wear[9], wear[11], wear[12] = oldWrist, oldFirstRing, oldSecondRing
R:InvalidateGearUpgrades()

local smallUpgrade = link(107, 12846)
assert(R:GetUpgradeTolerance() == 1 and not R:IsGearUpgrade(smallUpgrade), "default 1% treats a small rating gain as equal")
assert(R:SetUpgradeTolerance(0) and R:IsGearUpgrade(smallUpgrade), "changing tolerance invalidates upgrade decisions")
assert(not R:SetUpgradeTolerance(-1) and R:GetUpgradeTolerance() == 0, "out-of-range tolerance leaves the setting alone")
assert(R:SetUpgradeTolerance(1))

R:SetStatTarget(64, "mythic_plus", "haste", "750")
assert(R:IsGearUpgrade(goodWrist), "personal targets do not change median-weighted equipment scores")
R:SetStatTarget(64, "mythic_plus", "haste", "")
local hasteRange = data.statRanges.haste
data.statRanges.haste = {median = 300}
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(goodWrist), "changing the sampled median changes the dynamic armor score")
data.statRanges.haste = hasteRange
R:InvalidateGearUpgrades()
UnitLevel = function() return 40 end
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(goodWrist), "weighted comparison works below cap on equippable gear")
requiredLevels[101] = 50
R:InvalidateGearUpgrades(true)
assert(not R:IsGearUpgrade(goodWrist), "a level restriction prevents an upgrade marker")
requiredLevels[101] = nil
UnitLevel = function() return 90 end
blockedItems[101] = true
R:InvalidateGearUpgrades(true)
assert(not R:IsGearUpgrade(goodWrist), "the client rejects a weapon or armor type the character cannot use")
blockedItems[101] = nil
R:InvalidateGearUpgrades()

local function entry(id, bis)
    return {itemID = id, bis = bis}
end

data.gearSlots = {
    [9] = {top3 = {entry(101), entry(100), entry(102)}, bisItems = {[103] = true}},
    [13] = {top3 = {entry(130), entry(131), entry(132)}},
    [14] = {top3 = {entry(131), entry(132)}},
    [16] = {top3 = {entry(161), entry(160), entry(162)}},
}
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(goodWrist), "a lower current rank can win on projected armor stats")
data.gearSlots[9].top3 = {entry(102), entry(100), entry(101)}
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(goodWrist), "same-track TOP3 armor beats TOP2 on projected stats")
assert(not R:IsGearUpgrade(link(102, 12841)), "same-track TOP1 cannot override weaker armor stats")
assert(R:IsGearUpgrade(link(109, 12846)), "non-set armor retains the base value of less preferred stats")
itemSets[100],itemSets[102] = 2064,2064
R:InvalidateGearUpgrades(true)
assert(R:IsGearUpgrade(link(102, 12841)), "set pieces retain the existing same-track rank comparison")
itemSets[100],itemSets[102] = nil,nil
R:InvalidateGearUpgrades(true)
assert(not R:IsGearUpgrade(link(102, 12838)), "a lower track loses even when ranked first")
data.gearSlots[9].top3 = {entry(101), entry(100), entry(102)}
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(102, 12854)), "ordinary Myth TOP3 outranks Hero TOP2")
assert(R:UpgradeRank(data.gearSlots, 9, 103) == 13, "off-list BIS follows the highest published rank")
data.gearSlots[9].top3 = {entry(101), entry(102), entry(100, true)}
R:InvalidateGearUpgrades()
assert(R:UpgradeRank(data.gearSlots, 9, 100) == 3, "a BIS marked TOP3 is still third")
assert(R:IsGearUpgrade(goodWrist), "a BIS label does not override stronger same-track armor stats")
assert(R:UpgradeRank(data.gearSlots, 14, 131) == 2 and R:UpgradeRank(data.gearSlots, 14, 132) == 3,
    "the paired suffix cannot promote TOP2 or TOP3")
data.gearSlots[9].top3 = {entry(101), entry(102)}
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(goodWrist), "a stronger ranked item beats weaker unlisted armor")
wear[9] = link(101, 12841)
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(100, 12846)), "weaker unlisted armor loses despite its current ilvl")
assert(R:IsGearUpgrade(craftedHero), "a stronger unlisted craft beats a ranked Hero item")
assert(not R:IsGearUpgrade(link(101, 12846)), "identical projected stats are not a same-track upgrade")
wear[9] = craftedHero
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(goodWrist), "ranked Hero gear cannot override a stronger 318 craft")
local ranks = {501, 502, 503, 504, 505, 506, 507, 508, 101, 510, 511, 102}
data.gearSlots[9] = {top3 = {entry(501), entry(502), entry(503)}, rankedItems = ranks,
    bisItems = {[101] = true, [103] = true}}
assert(R:UpgradeRank(data.gearSlots, 9, 101) == 9, "a ranked BIS retains its TOP9 position")
assert(R:UpgradeRank(data.gearSlots, 9, 102) == 12, "the full list recognizes TOP12")
data.gearSlots[13].rankedItems = {130, 131, 501, 502, 503, 504, 505, 506, 132}
assert(R:UpgradeRank(data.gearSlots, 14, 132) == 9, "the shared list takes precedence over an older partner list")
data.gearSlots[13].rankedItems = nil
wear[9] = link(102, 12846)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(goodWrist), "higher weighted stats win even beyond the TOP3")
assert(not R:IsGearUpgrade(link(103, 12846)), "off-list BIS cannot bypass the special effect exclusion")
wear[9] = link(100, 12846)
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(102, 12841)), "weaker TOP12 armor loses to same-track unlisted armor")

-- Both pieces have no upgrade track. The 130 items are TOP1 and have
-- Mistweaver's two preferred stats, but only half the secondary budget.
do
    local oldSpec, oldSlots, old11, old12 = C_SpecializationInfo.GetSpecializationInfo, data.gearSlots, wear[11], wear[12]
    C_SpecializationInfo.GetSpecializationInfo = function() return 270, "Mistweaver" end
    local previousMode = R.mode
    local ranges = {
        raid = {haste={median=1605}, crit={median=1050}, mastery={median=294}, versatility={median=268}},
        mythic_plus = {haste={median=1273}, crit={median=672}, mastery={median=725}, versatility={median=291}},
    }
    function R:GetData(id, mode)
        if id ~= 270 then return {statRanges={mastery={median=1000}, versatility={median=500}}} end
        return {statRanges=ranges[mode], gearSlots=data.gearSlots}
    end
    R:SetRecommendationMode("raid")
    local low, high, close = link(124, 12804), link(125, 12805), link(126, 12806)
    local lowNeck, highNeck = link(143, 12804), link(144, 12805)
    local ring194, neck194 = link(128, 12809), link(145, 12809)
    data.gearSlots = {[11] = {rankedItems = {124}}, [2] = {rankedItems = {143}}}
    wear[11], wear[12], wear[2] = high, high, highNeck
    R:InvalidateGearUpgrades(true)
    assert(not R:IsGearUpgrade(low), "untracked TOP1 130 ring must not beat two untracked 214 rings")
    assert(not R:IsGearUpgrade(lowNeck), "untracked TOP1 130 necklace must not beat untracked 214")
    assert(R:IsGearUpgrade(close), "Mistweaver raid favors the 204 haste/crit ring over 214 mastery/vers")
    assert(R:IsGearUpgrade(ring194) and R:IsGearUpgrade(neck194),
        "Mistweaver raid prefers 194 with 80 haste/crit over 214 with 100 mastery/vers each")
    local profile = ns.UpgradeScoring.BuildProfile(1)
    assert(profile.dynamicWeights.haste == 1.50)
    assert(math.abs(profile.dynamicWeights.crit - (1 + 0.50 * 1050 / 1605)) < 1e-9)
    assert(math.abs(profile.weights.haste - 1605 / 3217) < 1e-9, "set and weapon fallback weights remain proportional")
    R:SetRecommendationMode("mythic_plus")
    assert(R:IsGearUpgrade(close), "the stronger 204 ring still wins in Mythic+")
    assert(not R:IsGearUpgrade(ring194) and not R:IsGearUpgrade(neck194),
        "Mythic+ weights favor the 214 pieces over the same 194 pieces")
    R:SetRecommendationMode("raid")
    assert(R:IsGearUpgrade(ring194), "restoring raid restores its preferences without a gear change")
    assert(not R:IsGearUpgrade(link(127, 12805)), "exactly 1% is within the jewelry tolerance")
    assert(R:SetUpgradeTolerance(0) and R:IsGearUpgrade(link(127, 12805)))
    assert(R:SetUpgradeTolerance(1))
    do
        local savedSlots = data.gearSlots
        data.gearSlots = {
            [11] = {rankedItems = {127, 125, 128}},
            [2] = {rankedItems = {144, 145}},
        }
        local worn, better = link(125, 12838), link(128, 12838)
        local wornNeck, betterNeck = link(144, 12838), link(145, 12838)
        wear[11], wear[12], wear[2] = worn, worn, wornNeck
        R:InvalidateGearUpgrades()
        assert(R:IsGearUpgrade(better) and R:IsGearUpgrade(betterNeck),
            "same-track lower-ranked haste/crit jewelry wins on raid weights")
        assert(R:GearUpgradeReason(better) == "upgradeStats" and R:GearUpgradeReason(betterNeck) == "upgradeStats")
        assert(not R:IsGearUpgrade(link(127, 12838)), "same-track TOP1 cannot bypass the 1% tolerance")
        assert(R:IsGearUpgrade(link(126, 12838)), "unlisted same-track ring wins on weighted stats")
        assert(R:IsGearUpgrade(ring194) and R:IsGearUpgrade(neck194),
            "stronger untracked jewelry can replace tracked jewelry using raid weights")
        local oldTooltip = C_TooltipInfo.GetHyperlink
        C_TooltipInfo.GetHyperlink = function() return {lines={{type=46}}} end
        R:InvalidateGearUpgrades(true)
        assert(R:IsGearUpgrade(better) and R:IsGearUpgrade(betterNeck),
            "jewelry with procs still compares its static secondary ratings")
        C_TooltipInfo.GetHyperlink = oldTooltip
        R:InvalidateGearUpgrades(true)
        R:SetRecommendationMode("mythic_plus")
        assert(not R:IsGearUpgrade(better) and not R:IsGearUpgrade(betterNeck),
            "same-track jewelry uses the selected mode even when both items are ranked")
        assert(not R:GearUpgradeReason(better), "mode changes clear the previous reason")
        assert(not R:IsGearUpgrade(ring194) and not R:IsGearUpgrade(neck194),
            "mixed-track comparisons follow the same mode-specific weights")
        R:SetRecommendationMode("raid")
        for _,slot in ipairs({11, 12}) do
            wear[11], wear[12] = link(126, 12838), link(126, 12838)
            wear[slot] = worn
            R:InvalidateGearUpgrades()
            assert(R:IsGearUpgrade(better), "a lower-ranked ring can replace the weaker ring in either slot")
        end
        wear[11], wear[12], wear[2] = better, better, betterNeck
        R:InvalidateGearUpgrades()
        assert(not R:IsGearUpgrade(worn) and not R:IsGearUpgrade(wornNeck),
            "higher rank cannot override lower same-track jewelry scores")
        itemSets[125], itemSets[145] = 2070, 2070
        R:InvalidateGearUpgrades(true)
        assert(not R:IsGearUpgrade(worn), "a set gain cannot promote a lower-scoring ring")
        wear[11] = worn
        R:InvalidateGearUpgrades(true)
        assert(not R:IsGearUpgrade(better), "higher weighted score cannot break an active set")
        itemSets[125], itemSets[145] = nil, nil
        data.gearSlots, wear[11], wear[12], wear[2] = savedSlots, high, high, highNeck
        R:InvalidateGearUpgrades(true)
    end
    local getStats = C_Item.GetItemStats
    C_Item.GetItemStats = function(value)
        if value ~= highNeck then return getStats(value) end
    end
    wear[2] = lowNeck
    R:InvalidateGearUpgrades(true)
    assert(not R:IsGearUpgrade(highNeck), "pending ratings must not fall back to ranking or ilvl")
    C_Item.GetItemStats = getStats
    assert(R:IsGearUpgrade(highNeck), "retry missing ratings even when the current item is TOP1")
    wear[12] = low
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(high) and R:IsGearUpgrade(highNeck), "unranked 214 replaces TOP1 130 in either slot")
    wear[12] = high
    C_SpecializationInfo.GetSpecializationInfo = oldSpec
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(close), "a specialization change switches to mastery and versatility")
    local partial = ns.UpgradeScoring.BuildProfile(1).dynamicWeights
    assert(partial.haste == 1 and partial.crit == 1 and partial.mastery == 1.50 and partial.versatility == 1.25)
    R.GetData = function() end
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(close), "without a profile all ratings have equal value")
    wear[12] = low
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(high), "without a profile the larger total still wins")
    R:SetRecommendationMode(previousMode)
    R.GetData, data.gearSlots, wear[11], wear[12], wear[2] = getData, oldSlots, old11, old12, nil
end

wear[2] = link(140, 12854)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(141, 12838)), "the stronger weighted N/R necklace can beat a higher track")
assert(R:IsGearUpgrade(link(141, 12801)), "an untracked necklace wins on better secondary stats")
assert(R:IsGearUpgrade(link(141, 12802)), "recognized crafted jewelry retains its equivalent track")
wear[2] = link(141, 12801)
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(140, 12838)), "a tracked necklace loses on lower weighted stats")
wear[2] = link(140, 12801)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(141, 12801)), "two untracked necklaces still compare ratings")
wear[2] = link(141, 12838)
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(140, 12854)), "a higher track does not rescue a weaker N/R necklace")
assert(not R:IsGearUpgrade(link(140, 12801)), "weaker untracked necklace loses on stats")
wear[2] = link(141, 12854)
data.gearSlots[2] = {top3 = {entry(140), entry(142)}}
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(140, 12838)), "TOP1 cannot override a lower necklace score")
assert(not R:IsGearUpgrade(link(140, 12804)), "even TOP1 without a track loses to a tracked necklace")
wear[2] = link(140, 12804)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(141, 12854)), "an unlisted tracked necklace beats untracked TOP1")
wear[2] = link(140, 12838)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(142, 12854)), "a stronger TOP2 necklace beats TOP1 on projected ratings")
assert(R:IsGearUpgrade(link(142, 12846)), "adjacent Hero TOP2 beats Champion TOP1 on dynamic score")
assert(R:IsGearUpgrade(link(142, 12838)), "same-tier TOP2 displaces TOP1 on better stats")
assert(R:IsGearUpgrade(link(141, 12838)), "stronger unlisted necklace beats TOP1 within one track")
assert(R:IsGearUpgrade(link(141, 12854)), "unlisted Myth vs Champion TOP1 uses dynamic weights")
assert(R:IsGearUpgrade(link(141, 12802)), "331 craft counts as Myth against Champion TOP1")
do
    local function withCrest(crest)
        return (link(141, 12807):gsub(":2:6652:", ":3:6652:" .. crest .. ":", 1))
    end
    local hero, myth = withCrest(13835), withCrest(13836)
    assert(R:IsGearUpgrade(hero), "318 Hero craft beats adjacent Champion TOP1 on dynamic score")
    assert(R:IsGearUpgrade(myth), "318 Myth craft is two tracks above Champion and wins on stats")
    assert(R:IsGearUpgrade(link(141, 12807)), "318 without a crest retains the Hero fallback")
    assert(ns.UpgradeItems.Get(myth).trackTier == 5, "lower-quality Myth crest craft at 318 is not a max Hero craft")
    assert(R:IsGearUpgrade(link(141, 12808)), "mid-quality Champion craft beats same-track TOP1 on stats")
    assert(ns.UpgradeItems.Get(link(141, 12808)).trackTier == 3)
    assert(ns.UpgradeItems.Get(link(140, 12807)).hasTrack == false, "untracked 318 drop is not crafted")
    assert(ns.UpgradeItems.Get(link(141, 12807) .. "13836:").trackTier == 4, "ignore crest outside bonus list")
    assert(ns.UpgradeItems.Ratings(ns.UpgradeItems.Get(myth)).crit == 160, "craft scores actual ratings")
end
do
    local getQuality, getLevel = C_TradeSkillUI.GetItemCraftedQualityByItemInfo, C_Item.GetDetailedItemLevelInfo
    local craftLevel, craftQuality
    C_TradeSkillUI.GetItemCraftedQualityByItemInfo = function() return craftQuality end
    C_Item.GetDetailedItemLevelInfo = function() return craftLevel end
    for _, id in ipairs({123, 141}) do
        for tier, level in ipairs({279, 292, 305, 318, 331, 325, 337}) do
            craftLevel, craftQuality = level, 5
            R:InvalidateGearUpgrades(true)
            local item = ns.UpgradeItems.Get(link(id, 12807))
            if id == 123 and tier > 5 then
                assert(not item.hasTrack, "rings cannot use ascended necklace caps")
            else
                local expected = tier > 5 and tier - 2 or tier
                assert(item.trackTier == expected and item.trackLevel == level + (level == 337 and 4 or 3),
                    "maximum quality jewelry maps to its exact cap at " .. level)
                assert(item.itemLevel == level, "track equivalence must leave the actual level unchanged")
            end
        end
    end
    craftLevel, craftQuality = 337, nil
    R:InvalidateGearUpgrades(true)
    assert(not ns.UpgradeItems.Get(link(141, 12807)).hasTrack, "ordinary 337 necklace cannot gain a crafted cap")
    C_TradeSkillUI.GetItemCraftedQualityByItemInfo, C_Item.GetDetailedItemLevelInfo = getQuality, getLevel
    R:InvalidateGearUpgrades(true)
end
wear[2] = link(142, 12846)
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(140, 12838)), "weaker TOP1 loses to adjacent TOP2")
assert(not R:IsGearUpgrade(link(140, 12841)), "same track at different ranks uses projected stats over TOP1")
wear[2] = link(142, 12854)
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(140, 12838)), "two tiers apart TOP1 cannot override lower dynamic score")
assert(not R:IsGearUpgrade(link(140, 12833)), "a rank within Champion does not change its tier")
data.gearSlots[2] = nil
wear[2] = link(140, 12846)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(141, 12838)), "two unlisted items on adjacent tiers compare by dynamic weights")
wear[2] = link(140, 12803)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(141, 12803)), "client-only tracks without a projection compare actual ratings")
wear[2], data.gearSlots[2] = nil, nil
R:InvalidateGearUpgrades()

local previousRing, previousOtherRing = wear[11], wear[12]
data.gearSlots[11] = {top3 = {entry(121), entry(122)}, bisItems = {[123] = true}}
data.gearSlots[12] = {top3 = {entry(122)}}
do
    local tracked, legacy = link(120, 12803), link(121, 12804)
    wear[11], wear[12] = tracked, link(110, 12846)
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(legacy), "TOP1 ilvl 130 cannot displace a client-confirmed 214 track")
    assert(R:IsGearUpgrade(link(123, 12804)), "stronger untracked ring can displace the weaker tracked ring")
    wear[11], wear[12] = link(122, 12846), legacy
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(tracked), "tracked 214 beats untracked TOP1 in the second slot")
    assert(not R:IsGearUpgrade(link(121, 12803)), "track alone cannot upgrade an equal-score unique ring")
    local hidden, oldSecret = {}, issecretvalue
    function issecretvalue(v) return rawequal(v, hidden) end
    C_Item.GetItemUpgradeInfo = function(value)
        if value == legacy then return {currentLevel = hidden, maxLevel = 6} end
        return getUpgradeInfo(value)
    end
    R:InvalidateGearUpgrades(true)
    assert(not R:IsGearUpgrade(tracked), "unreadable progress is not evidence of an untracked ring")
    C_Item.GetItemUpgradeInfo, issecretvalue = getUpgradeInfo, oldSecret
    assert(R:IsGearUpgrade(tracked), "a pending comparison retries when track data becomes readable")
end
wear[11], wear[12] = link(120, 12854), nil
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(121, 12838)), "a listed ring loses to a stronger unlisted ring")
assert(R:IsGearUpgrade(link(123, 12838)), "preferred ratings can make a lower-track ring stronger")
data.gearSlots[11].bisItems[124] = true
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(124, 12838)), "BIS cannot override a lower jewelry score")
data.gearSlots[11].bisItems[124] = nil
wear[11] = link(121, 12848)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(120, 12854)), "unlisted Myth can outscore adjacent Hero TOP1")
assert(not R:IsGearUpgrade(link(122, 12854)), "equal dynamic scores give no cross-tier upgrade")
assert(not R:IsGearUpgrade(link(121, 12849)), "same unique ring on a higher tier still needs a weighted gain")
wear[11], wear[12] = link(121, 12841), link(120, 12854)
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(121, 12846)), "same unique ring at a higher rank cannot use either slot")
assert(not R:IsGearUpgrade(link(121, 12849)), "a weaker projection cannot bypass dynamic scoring via the unique ring rule")
local oldUniqueRatings = fixtures[121][1]
fixtures[121][1] = {180, 135, 0}
R:InvalidateGearUpgrades(true)
assert(R:IsGearUpgrade(link(121, 12849)), "a stronger projection can replace the worn unique copy")
fixtures[121][1] = oldUniqueRatings
R:InvalidateGearUpgrades(true)
wear[11], wear[12] = previousRing, previousOtherRing
R:InvalidateGearUpgrades()

do
    local stored = data.gearSlots[13]
    local trinkets = {rankedItems={130,131,132},rankValues={100,90,80}}
    data.gearSlots[13] = trinkets
    wear[13],wear[14] = link(130,12846),link(132,12846)
    local candidate = link(131,12838)
    for _,case in ipairs({{"DPS","upgradeDamage"},{"HPS","upgradeHealing"},{nil,"upgradeUsage"}}) do
        trinkets.trinketMetric = case[1]
        R:InvalidateGearUpgrades()
        assert(R:IsGearUpgrade(candidate) == true and R:GearUpgradeReason(candidate) == case[2],
            "the second slot shares the first trinket's metric, even across tracks")
    end
    trinkets.trinketMetric = "HPS"
    for _,value in ipairs({90,0}) do
        trinkets.rankValues[3] = value
        R:InvalidateGearUpgrades()
        assert(R:GearUpgradeReason(candidate) == "upgradeRank", "ties or missing data cannot imply more healing")
    end
    data.gearSlots[13] = stored
end
wear[13], wear[14] = link(130, 12848), nil
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(131, 12856)), "TOP2 Myth trinket loses to TOP1 Hero")
assert(R:IsGearUpgrade(link(130, 12849)), "on equal trinket rank, Myth beats Venomforged Hero")
wear[13], wear[14] = link(130, 12855), link(132, 12841)
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(130, 12856)) and not R:IsGearUpgrade(link(130, 12854)),
    "a same-track copy of a unique trinket cannot replace either equipped trinket")
data.gearSlots[13].top3, data.gearSlots[14].top3 = {entry(132)}, {}
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(131, 12856)), "different unlisted trinkets are not compared when ranking exists")
wear[13], wear[14] = link(130, 12848), nil
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(130, 12849)), "same unlisted unique trinket improves on a higher track")
data.gearSlots[13], data.gearSlots[14] = nil, nil
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(131, 12856)), "missing trinket ranking uses verified tracks and ilvl")
data.gearSlots[13] = {top3 = {entry(131)}}
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(131, 12841)), "a ranked trinket outranks N/R from a higher track")

wear[16] = link(160, 12846)
itemSets[130], itemSets[160] = 2070, 2070
R:InvalidateGearUpgrades(true)
assert(not R:IsGearUpgrade(link(131, 12856)), "a trinket change cannot break an active weapon-trinket set")
itemSets[130], itemSets[160] = nil, nil
R:InvalidateGearUpgrades(true)
data.gearSlots[16].weaponMetric = "DPS"
data.gearSlots[16].rankedItems = {161, 160, 162}
data.gearSlots[16].rankValues = {300,200,100}
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(161, 12841)), "same-track main hand follows the DPS leaderboard")
assert(R:GearUpgradeReason(link(161,12841)) == "upgradeDamage")
assert(not R:IsGearUpgrade(link(161, 12838)), "a lower track loses even with the highest DPS")
wear[16] = link(161, 12846)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(160, 12849)), "higher track wins even with lower DPS")
assert(R:GearUpgradeReason(link(160,12849)) == "upgradeLevel")
assert(not R:IsGearUpgrade(link(160, 12846)), "same-track lower DPS cannot replace first place")
wear[16] = link(160, 12846)
data.gearSlots[16].rankedItems, data.gearSlots[16].rankValues = nil, nil
data.gearSlots[16].top3 = {entry(162), entry(160)}
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(link(162, 12854)), "the old one-handed layout must be complete")
wear[17] = link(163, 12846)
data.gearSlots[17] = {weaponMetric="HPS", rankedItems={166,163},rankValues={520000,490000}}
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(166, 12841)), "same-track off-hand uses its own HPS ranking")
assert(R:GearUpgradeReason(link(166,12841)) == "upgradeHealing")
assert(not R:IsGearUpgrade(link(166, 12838)), "off-hand HPS cannot override a lower track")
data.gearSlots[17] = nil
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(162, 12854)), "a Myth two-hander beats the completed Hero main-hand and off-hand")
assert(not R:IsGearUpgrade(link(162, 12838)), "a Champion two-hander cannot displace a Hero pair just by ranking")
itemSets[163], itemSets[130] = 2070, 2070
R:InvalidateGearUpgrades(true)
assert(not R:IsGearUpgrade(link(162, 12854)), "weapon switch cannot break an active set by removing the off-hand")
itemSets[163], itemSets[130] = nil, nil
wear[16], wear[17] = link(162, 12846), nil
local bagGear = {link(164, 12854)}
C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and #bagGear or 0 end,
    GetContainerItemLink = function(bag, slot) if bag == 0 then return bagGear[slot] end end,
}
R:InvalidateGearUpgrades(true)
assert(not R:IsGearUpgrade(link(164, 12854)), "standalone one-hander does not displace a complete weapon layout")
bagGear[2] = link(163, 12854)
R:InvalidateUpgradeBags()
assert(R:IsGearUpgrade(link(164, 12854)) and R:IsGearUpgrade(link(163, 12854)),
    "a complete, available pair can beat an equipped two-hander")
assert(R:GearUpgradeReason(link(164,12854)) == "upgradeLevel", "a pair retains the deciding track comparison")
bagGear[2] = nil
R:InvalidateUpgradeBags()
assert(not R:IsGearUpgrade(link(164, 12854)), "removing a weapon partner invalidates the previous pair")
bagGear[2] = link(163,12854)
R:InvalidateUpgradeBags()
assert(not R:IsGearUpgrade(link(165, 12854)), "weapon for another specialization cannot trigger a layout switch")
do
    local original = C_Container
    local one, off = link(164,12854), link(163,12854)
    local neck, stronger = link(140,12804), link(141,12803)
    local contents = {[0]={one,neck}, [1]={link(102,12841)}}
    local reads = {[0]=0,[1]=0}
    C_Container = {
        GetContainerNumSlots=function(bag) return contents[bag] and #contents[bag] or 0 end,
        GetContainerItemLink=function(bag,slot)
            reads[bag]=reads[bag]+1
            return contents[bag][slot]
        end,
    }
    R:InvalidateGearUpgrades(true)
    assert(not R:IsGearUpgrade(one) and R:IsGearUpgrade(neck))
    local _, hands, firstRevision = R:BagDisplayState(one)
    local _, jewelry, neckRevision = R:BagDisplayState(neck)
    assert(hands==16 and jewelry==2)
    contents[1][1]=link(101,12841)
    R:InvalidateUpgradeBags({[1]=true})
    assert(R:BagGroupRevision(hands)==firstRevision and R:BagGroupRevision(jewelry)==neckRevision)
    assert(reads[0]==2 and reads[1]==2, "unrelated bag changes must not rescan other bags")
    contents[1][1]=off
    R:InvalidateUpgradeBags({[1]=true})
    assert(R:IsGearUpgrade(one) and R:IsGearUpgrade(off), "a partner in another bag updates both hands")
    assert(R:BagGroupRevision(jewelry)==neckRevision and R:SnapshotBagLink(1,1)==off)
    contents[1][1]=stronger
    R:InvalidateUpgradeBags({[1]=true})
    assert(not R:IsGearUpgrade(one) and not R:IsGearUpgrade(neck) and R:IsGearUpgrade(stronger),
        "both old and new groups must change when replacing a weapon with a necklace")
    contents[1]={}
    R:InvalidateUpgradeBags({[1]=true})
    assert(R:IsGearUpgrade(neck) and reads[0]==2 and reads[1]==4,
        "bag removal restores the next empty-slot choice and keeps unaffected locations")
    C_Container=original
    R:InvalidateGearUpgrades(true)
end
do
    local oldBag = bagGear
    bagGear = {link(140, 12804), link(141, 12803)}
    data.gearSlots[2] = {top3 = {entry(140)}}
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(bagGear[1]) and R:IsGearUpgrade(bagGear[2]),
        "empty neck selects the stronger tracked item over an untracked TOP1")
    bagGear = {link(140, 12803), link(141, 12801)}
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(bagGear[1]) and R:IsGearUpgrade(bagGear[2]),
        "empty neck selects stronger untracked gear over a tracked TOP1")
    bagGear = {link(143, 12804), link(144, 12805)}
    data.gearSlots[2] = {rankedItems = {143}}
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(bagGear[1]) and R:IsGearUpgrade(bagGear[2]),
        "empty neck chooses the stronger of two untracked items regardless of rank")
    bagGear, data.gearSlots[2] = oldBag, nil
end
local savedWrist = wear[9]
wear[9], bagGear[1], bagGear[2], bagGear[3] = nil, link(104, 12802), link(101, 12846), link(108, 12854)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(bagGear[1]) and not R:IsGearUpgrade(bagGear[2]),
    "empty armor slot chooses the higher weighted craft even against ranked gear")
assert(R:GearUpgradeReason(bagGear[1]) == "upgradeEmpty")
assert(not R:IsGearUpgrade(bagGear[3]), "a hunter's empty wrist ignores higher-track leather gear")
local bestWrist = table.remove(bagGear, 1)
R:InvalidateUpgradeBags()
assert(R:IsGearUpgrade(bagGear[1]), "an empty slot selects a new best item on bag changes")
table.insert(bagGear,1,bestWrist)
R:InvalidateUpgradeBags()
assert(R:IsGearUpgrade(bestWrist) and not R:IsGearUpgrade(bagGear[2]))
local actualLevel = UnitLevel
UnitLevel = function() return 40 end
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(bagGear[1]) and not R:IsGearUpgrade(bagGear[3]), "armor rules also apply when leveling")
UnitLevel = actualLevel
wear[9] = savedWrist
wear[13], wear[16], data.gearSlots = nil, nil, nil
R:InvalidateGearUpgrades(true)

do
    local oldMain, oldOff, oldSlots = wear[16], wear[17], data.gearSlots
    data.gearSlots = nil
    wear[16], wear[17] = link(160, 12846), link(167, 12846)
    R:InvalidateGearUpgrades(true)
    local betterShield, weakerShield = link(168, 12846), link(167, 12846)
    assert(R:IsGearUpgrade(betterShield) and R:GearUpgradeReason(betterShield) == "upgradeStats",
        "an unranked same-track shield uses the dynamic 1.00-1.50 weights")
    wear[17] = link(168, 12846)
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(weakerShield),
        "dynamic shield weights reject a candidate that only wins under raw profile.weights")
    wear[16], wear[17], data.gearSlots = oldMain, oldOff, oldSlots
    R:InvalidateGearUpgrades(true)
end

do
    local oldMain, oldOff, oldSlots = wear[16], wear[17], data.gearSlots
    local mainHandLink = link(160, 12846)
    local holdCrit, holdVers = link(169, 12846), link(170, 12846)
    local shieldCrit, shieldVers = link(167, 12846), link(168, 12846)
    local onehandCrit = link(171, 12846)
    data.gearSlots = nil
    R:InvalidateGearUpgrades(true)

    wear[16], wear[17] = mainHandLink, holdCrit
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(shieldVers) and R:GearUpgradeReason(shieldVers) == "upgradeStats",
        "an unranked same-track shield replaces a holdable using dynamic weights")
    wear[16], wear[17] = mainHandLink, shieldCrit
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(holdVers) and R:GearUpgradeReason(holdVers) == "upgradeStats",
        "an unranked same-track holdable replaces a shield using dynamic weights")
    wear[16], wear[17] = mainHandLink, holdVers
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(shieldCrit),
        "dynamic weights reject a shield that only wins under raw weights against a holdable")
    wear[16], wear[17] = mainHandLink, shieldVers
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(holdCrit),
        "dynamic weights reject a holdable that only wins under raw weights against a shield")

    wear[16], wear[17] = mainHandLink, onehandCrit
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(shieldVers) and R:GearUpgradeReason(shieldVers) == "upgradeStats",
        "a shield can replace an off-hand one-hand weapon using dynamic weights")
    assert(R:IsGearUpgrade(holdVers) and R:GearUpgradeReason(holdVers) == "upgradeStats",
        "a holdable can replace an off-hand one-hand weapon using dynamic weights")

    data.gearSlots = {[17] = {weaponMetric = "HPS", rankedItems = {168, 169}, rankValues = {520000, 490000}}}
    wear[16], wear[17] = mainHandLink, holdCrit
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(shieldVers) and R:GearUpgradeReason(shieldVers) == "upgradeHealing",
        "a ranked shield replaces a holdable using the off-hand ranking")
    data.gearSlots = {[17] = {weaponMetric = "DPS", rankedItems = {170, 167}, rankValues = {300, 200}}}
    wear[16], wear[17] = mainHandLink, shieldCrit
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(holdVers) and R:GearUpgradeReason(holdVers) == "upgradeDamage",
        "a ranked holdable replaces a shield using the off-hand ranking")
    data.gearSlots = {[17] = {weaponMetric = "DPS", rankedItems = {168, 171}, rankValues = {300, 200}}}
    wear[16], wear[17] = mainHandLink, onehandCrit
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(shieldVers) and R:GearUpgradeReason(shieldVers) == "upgradeDamage",
        "a ranked shield replaces an off-hand one-hand weapon using the off-hand ranking")
    data.gearSlots = {[17] = {weaponMetric = "HPS", rankedItems = {170, 171}, rankValues = {520000, 490000}}}
    wear[16], wear[17] = mainHandLink, onehandCrit
    R:InvalidateGearUpgrades()
    assert(R:IsGearUpgrade(holdVers) and R:GearUpgradeReason(holdVers) == "upgradeHealing",
        "a ranked holdable replaces an off-hand one-hand weapon using the off-hand ranking")
    data.gearSlots = {[17] = {weaponMetric = "HPS", rankedItems = {169, 168}, rankValues = {520000, 490000}}}
    wear[16], wear[17] = mainHandLink, holdCrit
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(shieldVers),
        "an off-hand ranking still rejects a lower-ranked shield against a holdable")

    wear[16], wear[17], data.gearSlots = oldMain, oldOff, oldSlots
    R:InvalidateGearUpgrades(true)
end

do
    local oldMain, oldOff, oldSlots = wear[16], wear[17], data.gearSlots
    data.gearSlots = nil
    wear[16], wear[17] = link(162, 12846), link(171, 12846)
    R:InvalidateGearUpgrades(true)
    assert(not R:IsGearUpgrade(link(168, 12846)),
        "a shield cannot replace the off-hand while a two-hander occupies the main hand")
    assert(not R:IsGearUpgrade(link(170, 12846)),
        "a holdable cannot replace the off-hand while a two-hander occupies the main hand")
    wear[16], wear[17], data.gearSlots = oldMain, oldOff, oldSlots
    R:InvalidateGearUpgrades(true)
end

do
    local oldMain, oldOff, oldSlots, oldBag = wear[16], wear[17], data.gearSlots, bagGear
    local shield, hold = link(168, 12846), link(170, 12846)
    data.gearSlots = nil
    wear[16], wear[17] = link(162, 12846), nil
    bagGear = {shield}
    R:InvalidateGearUpgrades(true)
    assert(not R:IsGearUpgrade(shield),
        "an empty off-hand ignores a shield that cannot coexist with a two-hander")
    bagGear = {hold}
    R:InvalidateGearUpgrades(true)
    assert(not R:IsGearUpgrade(hold),
        "an empty off-hand ignores a holdable that cannot coexist with a two-hander")
    bagGear = {shield, hold}
    R:InvalidateGearUpgrades(true)
    assert(not R:IsGearUpgrade(shield) and not R:IsGearUpgrade(hold),
        "empty off-hand candidates never select a shield or holdable beside a two-hander")
    local oldSpec, oldItemSpec = C_SpecializationInfo.GetSpecializationInfo, C_Item.GetItemSpecInfo
    C_SpecializationInfo.GetSpecializationInfo = function() return 263, "Enhancement" end
    C_Item.GetItemSpecInfo = function(value)
        local id = decode(value)
        if id == 168 or id == 170 then return {262,264} end
        return {263}
    end
    wear[16], wear[17] = link(160,12846), link(171,12846)
    R:InvalidateGearUpgrades(true)
    assert(not R:IsGearUpgrade(shield) and not R:IsGearUpgrade(hold),
        "a stronger shield or holdable for another spec cannot replace an off-hand weapon")
    wear[17] = nil
    local valid = link(167,12846)
    bagGear = {shield, hold, valid}
    R:InvalidateGearUpgrades()
    assert(not R:IsGearUpgrade(shield) and not R:IsGearUpgrade(hold)
        and R:GearUpgradeReason(valid) == "upgradeEmpty", "mismatched pieces cannot crowd out a valid empty-slot pick")
    C_Item.GetItemSpecInfo = function() return {} end
    wear[17] = valid
    R:InvalidateGearUpgrades()
    assert(R:GearUpgradeReason(shield) == "upgradeStats", "missing spec information still allows stat comparisons")
    C_SpecializationInfo.GetSpecializationInfo, C_Item.GetItemSpecInfo = oldSpec, oldItemSpec
    wear[16], wear[17], data.gearSlots, bagGear = oldMain, oldOff, oldSlots, oldBag
    R:InvalidateGearUpgrades(true)
end

local charge, canConvert = 0, true
local catalystItem = link(306, 12854):gsub(":2:6652:", ":3:6652:13662:", 1)
C_CurrencyInfo = {GetCurrencyInfo = function(id)
    assert(id == 3465)
    return {quantity = charge}
end}
C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
    GetContainerItemLink = function(bag, slot) if bag == 0 and slot == 1 then return catalystItem end end,
}
ItemLocation = {CreateFromBagAndSlot = function(_, bag, slot) return {bag, slot} end}
C_Item.IsItemConvertibleAndValidForPlayer = function(location)
    assert(location[1] == 0 and location[2] == 1)
    return canConvert
end
for id = 301, 305 do itemSets[id] = 2064 end
wear[7], wear[1] = link(301, 12846), link(302, 12846)
R:InvalidateGearUpgrades()
assert(not R:IsGearUpgrade(catalystItem), "with 2 pieces and no charge, the replacement would break the bonus")
charge = 1
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(catalystItem), "one charge preserves the 2-piece threshold")
wear[3] = link(303, 12846)
charge = 0
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(catalystItem), "from 3 pieces a direct replacement leaves 2")
wear[5] = link(304, 12846)
R:InvalidateEquipmentSlot(5)
assert(not R:IsGearUpgrade(catalystItem), "with 4 pieces and no charge, the replacement would break the bonus")
charge = 1
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(catalystItem), "one charge preserves the 4-piece threshold")
do
    local previous = C_Container.GetContainerItemLink
    C_Container.GetContainerItemLink = function() return nil end
    R:InvalidateUpgradeBags({[0]=true})
    assert(not R:IsGearUpgrade(catalystItem), "removing the convertible copy invalidates its location")
    C_Container.GetContainerItemLink = previous
    R:InvalidateUpgradeBags({[0]=true})
    assert(R:IsGearUpgrade(catalystItem), "putting the copy back restores the conversion")
end
canConvert = false
R:InvalidateUpgradeBags()
assert(not R:IsGearUpgrade(catalystItem), "charges do not make an ineligible bag item convertible")
charge, canConvert = 0, true
wear[10] = link(305, 12846)
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(catalystItem), "from 5 pieces a direct replacement leaves 4")

wear[7], wear[1] = link(307, 12854), link(302, 12846)
wear[3], wear[5], wear[10] = nil, nil, nil
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(link(301, 12838)), "one lower-track piece can activate the two-piece set bonus")
assert(R:GearUpgradeReason(link(301,12838)) == "upgradeSet")
wear[3], wear[5] = link(303, 12846), link(304, 12846)
R:InvalidateEquipmentSlot(3)
R:InvalidateEquipmentSlot(5)
assert(R:IsGearUpgrade(link(301, 12838)), "one lower-track piece can activate the four-piece set bonus")
assert(not R:IsGearUpgrade(catalystItem), "an equal item without a charge cannot activate the fourth piece")
charge = 1
R:InvalidateGearUpgrades()
assert(R:IsGearUpgrade(catalystItem), "an eligible equal item can activate the fourth piece with a charge")
assert(R:GearUpgradeReason(catalystItem) == "upgradeCatalyst")
wear[1], wear[3], wear[5], wear[7], wear[10] = nil, nil, nil, nil, nil
R:InvalidateGearUpgrades(true)

local queued, tooltipCallback
C_Timer = {NewTimer = function(_, callback) queued = callback; return {} end}
TooltipDataProcessor = {AddTooltipPostCall = function(_, fn) tooltipCallback = fn end}
local primary, text = {}, {}
GameTooltip = {
    IsForbidden = function() return false end,
    GetPrimaryTooltipData = function() return primary end,
    GetOwner = function() return nil end,
    GetItem = function() return "Candidate", newCloak end,
    AddLine = function(_, ...) text[#text + 1] = {...} end,
}
local button = {
    GetBagID = function() return 0 end, GetID = function() return 1 end,
    IsForbidden = function() return false end,
    CreateTexture = function(self, _, _, _, sublevel)
        local arrow = {
            SetAtlas = function(tex, atlas) tex.atlas = atlas end,
            SetVertexColor = function(tex, r, g, b, a) tex.vertexColor = {r, g, b, a} end,
            SetSize = function(tex, width, height) tex.width, tex.height = width, height end,
            SetBlendMode = function(tex, mode) tex.blendMode = mode end,
            ClearAllPoints = function(tex) tex.anchor, tex.fillParent, tex.relative = nil, nil, nil end,
            SetPoint = function(tex, anchor, relative, _, x, y)
                tex.anchor, tex.relative, tex.x, tex.y = anchor, relative, x, y
            end,
            SetShown = function(tex, shown) tex.shown = shown end,
            Hide = function(tex) tex.shown = false end,
        }
        arrow.SetAllPoints = function(tex) tex.fillParent = true end
        if sublevel == 7 then self.texture = arrow end
        return arrow
    end,
}
local function frameLevel(frame) return frame.frameLevel or 10 end
button.GetFrameLevel = frameLevel
local function checkArrowLayer(parent, layer)
    assert(layer ~= parent and layer:GetParent() == parent and layer.texture.shown
        and layer.texture.shadow.shown and layer:GetFrameLevel() > parent:GetFrameLevel(),
        "the visible arrow and shadow must use a dedicated layer above the current text parent")
end
local createFrame = CreateFrame
function CreateFrame(kind, name, parent)
    if not parent then return createFrame(kind, name, parent) end
    assert(kind == "Frame" and not parent.arrowLayer)
    local layer = {CreateTexture = button.CreateTexture, GetParent = function() return parent end,
        GetFrameLevel = frameLevel,
        SetFrameLevel = function(self, value) self.frameLevel = value end,
        SetParent = function(_, target) parent = target end,
        ClearAllPoints = function(self) self.anchor = nil end,
        SetAllPoints = function(self, target) assert(target == parent); self.anchor = target end}
    parent.arrowLayer = layer
    return layer
end
local bagItem = newCloak
C_Container = {GetContainerItemLink = function() return bagItem end}
local nativeUpdate, overlay, bagnonUpdate, arkUpdate
local betterHooks = {}
ContainerFrameCombinedBags = {
    IsShown = function() return true end,
    HookScript = function(self,event,fn)
        assert(event=="OnShow" and not self.onShow)
        self.onShow=fn
    end,
    UpdateItems = function() end,
    EnumerateValidItems = function() return ipairs({button}) end,
}
function hooksecurefunc(target, method, fn)
    if type(target) == "table" and method == "Update" then
        bagnonUpdate = fn
        return
    elseif method == "Frame_Item_Update_Level" then
        assert(target == ArkInventory and not arkUpdate, "duplicate ArkInventory hook")
        arkUpdate = fn
        return
    elseif method == "SetItemFromData" or method == "ResetVisuals" or method == "SetFreeSlots" then
        assert(not betterHooks[method], "duplicate BetterBags hook")
        betterHooks[method] = fn
        return
    end
    assert(method == "UpdateItems")
    nativeUpdate = fn
end
EUI_Bags = {
    RegisterItemOverlayIcon = function(_, fn) overlay = fn end,
    IsVisible = function() return false end,
}

local gearBriefEvents = {}
LibStub = {GetLibrary = function(_, name)
    assert(name == "LibEvent.7000")
    local function register(_, event, callback) gearBriefEvents[event] = callback end
    return {attachTrigger=register, attachEvent=register}
end}
assert(loadfile("BagSlotAdapters.lua"))("QFXGearBrief", ns)
load("UpgradeDisplay")
R:GearUpgradeOnEvent("PLAYER_LOGIN")
queued()
checkArrowLayer(button, button.arrowLayer)
button.frameLevel = 35
nativeUpdate(ContainerFrameCombinedBags)
checkArrowLayer(button, button.arrowLayer)
assert(button.arrowLayer.texture.shown and nativeUpdate and overlay, "visible native bags and the EllesmereUI provider are wired")
assert(button.arrowLayer.texture.width == 20 and button.arrowLayer.texture.height == 22 and button.arrowLayer.texture.blendMode == "BLEND"
    and button.arrowLayer.texture.atlas == "bags-greenarrow", "the bag arrow uses the native green atlas")
assert(button.arrowLayer.texture.shadow.shown and button.arrowLayer.texture.shadow.atlas == "bags-greenarrow"
    and button.arrowLayer.texture.shadow.vertexColor[1] == 0 and button.arrowLayer.texture.shadow.vertexColor[4] == 0.9,
    "a dark silhouette follows the native arrow")
do
    local clock, now, original, calls = GetTime, 0, C_Item.GetDetailedItemLevelInfo, 0
    GetTime = function() return now end
    C_Item.GetDetailedItemLevelInfo = function(value)
        local id, bonus = decode(value)
        if id == 101 and bonus == 12846 then
            calls = calls + 1
            if calls < 3 then return nil end
        end
        return original(value)
    end
    bagItem = goodWrist
    R:InvalidateGearUpgrades(true)
    for pass=1,3 do
        local fire = assert(queued,"the shared display timer must schedule the next projection attempt")
        queued = nil
        now = now + 0.2
        fire()
        assert(calls == pass and button.arrowLayer.texture.shown == (pass == 3))
    end
    checkArrowLayer(button,button.arrowLayer)
    assert(not queued, "visible bag projection recovers automatically and stops scheduling")
    GetTime, C_Item.GetDetailedItemLevelInfo, bagItem = clock, original, newCloak
    R:InvalidateGearUpgrades(true)
    queued()
end
-- An unknown modifier must not hide a genuine same-track armor upgrade.
do
    local previous,oldGet=bagItem,GameTooltip.GetItem
    GameTooltip.GetItem=function() return "Wrist",bagItem end
    for _,candidate in ipairs({link(101,12841,99999),link(101,12841,0,99999),link(101,12841,0,240983)}) do
        bagItem=candidate
        R:InvalidateGearUpgrades(true)
        queued()
        assert(button.arrowLayer.texture.shown)
        checkArrowLayer(button,button.arrowLayer)
        tooltipCallback(GameTooltip,primary)
        assert(#text==2 and text[2][1]:find("属性更优",1,true))
        text={}
    end
    bagItem,GameTooltip.GetItem=previous,oldGet
end
-- Move enhanced jewelry back into a visible bag. A cached negative result
-- must flip for the neck or either ring slot, including delayed stats.
do
    local saved2,saved11,saved12,oldBag,oldGet=wear[2],wear[11],wear[12],bagItem,GameTooltip.GetItem
    local stats,clock,now=C_Item.GetItemStats,GetTime,1
    GetTime=function() return now end
    local function flush()
        local fire=assert(queued)
        queued=nil
        now=now+.2
        fire()
    end
    GameTooltip.GetItem=function() return "Jewelry",bagItem end
    for _,slot in ipairs({2,11,12}) do
        local neck=slot==2
        local weakID=neck and 143 or 124
        for _,gem in ipairs({240983,240967,240969,240971,213743,240890}) do
            local strong=link(neck and 145 or 126,12838,neck and 0 or 7997,gem)
            local weak=link(weakID,12804)
            bagItem=strong
            wear[slot]=strong
            if not neck then wear[23-slot]=link(110,12846,7964) end
            R:InvalidateGearUpgrades(true)
            flush()
            assert(not button.arrowLayer.texture.shown)
            wear[slot]=weak
            R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",slot)
            local delayed=gem==240890
            C_Item.GetItemStats=function(v)
                if delayed and decode(v)==weakID then return {} end
                return stats(v)
            end
            flush()
            if delayed then
                assert(not button.arrowLayer.texture.shown and queued)
                delayed=false
                flush()
            end
            assert(button.arrowLayer.texture.shown and not queued)
            checkArrowLayer(button,button.arrowLayer)
            tooltipCallback(GameTooltip,primary)
            assert(#text==2 and text[2][1]:find("属性更优",1,true))
            text={}
            C_Item.GetItemStats=stats
            wear[slot]=strong
            R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",slot)
            flush()
            assert(not button.arrowLayer.texture.shown)
        end
    end
    -- A stamina-only ring with unusual gems must not hide a better bag ring.
    -- The other equipped ring wins the comparison against the candidate.
    do
        local oldLevel, oldSecret = C_Item.GetDetailedItemLevelInfo, issecretvalue
        local hidden, currentStats = {}
        local special = link(124, 0, 99999, 228638):gsub("228638:0:0:0", "228638:228639:228640:0")
        local crafted = link(125, 12802, 0, 240890)
        local hero = link(126, 12846, 0, 240890)
        issecretvalue = function(v) return rawequal(v, hidden) end
        C_Item.GetDetailedItemLevelInfo = function(v)
            if decode(v) == 124 then return 103 end
            return oldLevel(v)
        end
        C_Item.GetItemStats = function(v)
            local id = decode(v)
            if id == 124 then return currentStats end
            if id == 125 then return {[tokens[1]]=199, [tokens[2]]=199} end
            if id == 126 then return {[tokens[1]]=136, [tokens[2]]=239} end
            return stats(v)
        end
        bagItem = hero
        for _, slot in ipairs({11, 12}) do
            wear[slot], wear[23-slot] = special, crafted
            for _, pending in ipairs({false, {}, {ITEM_MOD_STAMINA_SHORT=hidden},
                    {ITEM_MOD_STAMINA_SHORT=57, [tokens[1]]=hidden}}) do
                currentStats = pending or nil
                R:InvalidateGearUpgrades(true)
                flush()
                assert(not button.arrowLayer.texture.shown and queued, "unreadable ring must wait")
                currentStats = {ITEM_MOD_STAMINA_SHORT=57}
                flush()
                assert(R:GearUpgradeReason(hero) == "upgradeStats", "stamina-only ring in slot " .. slot)
                checkArrowLayer(button, button.arrowLayer)
                tooltipCallback(GameTooltip, primary)
                assert(#text == 2 and text[2][1]:find("属性更优", 1, true))
                text = {}
            end
            wear[slot] = hero
            R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED", slot)
            flush()
            assert(not button.arrowLayer.texture.shown and not R:IsGearUpgrade(special))
            wear[slot] = special
            R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED", slot)
            flush()
            checkArrowLayer(button, button.arrowLayer)
        end
        C_Item.GetItemStats, C_Item.GetDetailedItemLevelInfo, issecretvalue = stats, oldLevel, oldSecret
    end
    wear[11],wear[12]=link(124,12804,99999),link(110,12846)
    R:InvalidateGearUpgrades(true)
    assert(R:IsGearUpgrade(link(126,12838,7997)))
    assert(not R:IsGearUpgrade(link(124,12804,7997)), "unknown enchant requires a symmetric base comparison")
    assert(R:IsGearUpgrade(link(126,12838,0,99999)), "unknown gems cannot block the whole comparison")
    wear[11],wear[12]=link(126,12838),link(110,12846)
    R:InvalidateGearUpgrades(true)
    assert(R:IsGearUpgrade(link(126,12838,7997,240983)), "primary gem must not discard a known enchant")
    assert(not R:IsGearUpgrade(link(126,12838,0,240983)), "primary gem is not a secondary stat")
    wear[2]=link(143,12804,99999)
    R:InvalidateGearUpgrades(true)
    assert(R:IsGearUpgrade(link(145,12838,0,240983)), "unknown neck enchant must not suppress a stronger base")
    assert(not R:IsGearUpgrade(link(143,12804,0,240890)), "unknown enhancement compares both bare necklaces")
    wear[2]=link(143,12804)
    R:InvalidateGearUpgrades(true)
    assert(R:IsGearUpgrade(link(145,12838,0,99999)), "unknown neck gem allows a symmetric comparison")
    assert(not R:IsGearUpgrade(link(143,12804,0,240983)), "a primary gem alone is not a secondary stat gain")
    assert(R:IsGearUpgrade(link(143,12804,0,240890)), "known secondary gems retain their ratings")
    wear[2],wear[11],wear[12],bagItem,GameTooltip.GetItem=saved2,saved11,saved12,oldBag,oldGet
    GetTime=clock
    R:InvalidateGearUpgrades(true)
    flush()
end
tooltipCallback(GameTooltip, primary)
tooltipCallback(GameTooltip, {})
assert(#text == 2 and text[1][1] == " ", "only the primary tooltip adds the separated upgrade line")
assert(text[2][1] == "|A:bags-greenarrow:18:18|a 装备提升 · 装等更优"
    and text[2][2] == 1 and text[2][3] == 1 and text[2][4] == 1,
    "tooltip uses the native arrow and adds the actual reason on the same white line")
local tooltipGetItem = GameTooltip.GetItem
GameTooltip.GetItem = function() return "Equipped", oldCloak end
tooltipCallback(GameTooltip, primary)
assert(#text == 2, "a non-upgrade tooltip adds no blank line or badge")
do
    local saved = wear[9]
    wear[9] = link(101, 12846) -- Hero 321, stronger secondary stats
    local higherTrack = link(102, 12849) -- Myth 318, projects to 334
    R:InvalidateGearUpgrades(true)
    local scans = tooltipScans
    assert(R:IsGearUpgrade(higherTrack) == true)
    GameTooltip.GetItem = function() return "Myth wrist", higherTrack end
    tooltipCallback(GameTooltip, primary)
    assert(#text == 4 and text[4][1] == "|A:bags-greenarrow:18:18|a 装备提升 · 装等更优",
        "higher track is the sole reason even with lower current ilvl and weaker stats")
    assert(scans == tooltipScans, "the tooltip must not re-evaluate stats after the track decision")
    wear[9] = saved
    R:InvalidateGearUpgrades()
    GameTooltip.GetItem = function() return "Hero wrist", goodWrist end
    tooltipCallback(GameTooltip, primary)
    assert(#text == 6 and text[6][1] == "|A:bags-greenarrow:18:18|a 装备提升 · 属性更优")
end
GameTooltip.GetItem = tooltipGetItem
bagItem = nil
nativeUpdate(ContainerFrameCombinedBags)
assert(not button.arrowLayer.texture.shown and not button.arrowLayer.texture.shadow.shown,
    "a reused empty bag button loses both layers of its arrow")
local ellesmereButton = {IsForbidden = button.IsForbidden, _textOverlay = {CreateTexture = button.CreateTexture, GetFrameLevel = frameLevel}}
overlay(ellesmereButton, {bag = 0, slot = 1, itemLink = newCloak})
local ellesmereArrow = ellesmereButton._textOverlay.arrowLayer.texture
assert(ellesmereArrow.shown and ellesmereArrow.anchor == "BOTTOMRIGHT",
    "EllesmereUI shows the same decision away from the item level in the top-left corner")

do
    local layer = ellesmereButton._textOverlay.arrowLayer
    checkArrowLayer(ellesmereButton._textOverlay, layer)
    ellesmereButton._textOverlay.frameLevel = 50
    overlay(ellesmereButton, {bag = 0, slot = 1, itemLink = newCloak})
    checkArrowLayer(ellesmereButton._textOverlay, layer)
    ellesmereButton._textOverlay = {GetFrameLevel = frameLevel, frameLevel = 88}
    overlay(ellesmereButton, {bag = 0, slot = 1, itemLink = newCloak})
    checkArrowLayer(ellesmereButton._textOverlay, layer)
    assert(layer.anchor == ellesmereButton._textOverlay)
end
local getLink=C_Container.GetContainerItemLink
button.containerFrame=ContainerFrameCombinedBags
local reads=0
C_Container.GetContainerItemLink=function() reads=reads+1 end
ns.RecordBagLink(button,newCloak)
nativeUpdate(ContainerFrameCombinedBags)
assert(reads==0 and button.arrowLayer.texture.shown,"reuse the link supplied to UpdateItems")
ns.RecordBagLink(button,nil)
nativeUpdate(ContainerFrameCombinedBags)
assert(reads==0 and not button.arrowLayer.texture.shown,"empty slot snapshots clear arrows without a lookup")
nativeUpdate(ContainerFrameCombinedBags)
assert(reads==1,"a snapshot can never outlive its update")
C_Container.GetContainerItemLink=function() error("stale bag index") end
nativeUpdate(ContainerFrameCombinedBags)
assert(not button.arrowLayer.texture.shown)
C_Container.GetContainerItemLink=getLink
do
    local frame=ContainerFrameCombinedBags
    frame.IsVisible=function() return false end
    ns.RecordBagLink(button,newCloak)
    nativeUpdate(frame)
    bagItem=oldCloak
    frame.IsVisible=function() return true end
    frame.onShow(frame)
    assert(not button.arrowLayer.texture.shown, "a hidden native quality snapshot cannot override a recycled slot")
    frame.IsVisible=nil
    bagItem=nil
end
overlay(ellesmereButton,nil)
assert(not ellesmereArrow.shown,"recycled provider slots clear their arrows")
local widgetUpdate, widgetInit, baganatorFilter, lastBaganatorRefresh
local widgetCount, filterCount = 0, 0
local filterActive, widgetActive = false, true
local providerID = "QFXGearBrief"
Baganator = {
    Constants = {RefreshReason = {ItemWidgets = "widgets", Searches = "searches"}},
    API = {
        RegisterUpgradePlugin = function(_, id, filter)
            assert(id == providerID)
            baganatorFilter = filter
            filterCount = filterCount + 1
        end,
        RegisterCornerWidget = function(_, id, update, init, position)
            assert(id == providerID and position.corner == "bottom_right" and position.priority == 2)
            widgetUpdate, widgetInit = update, init
            widgetCount = widgetCount + 1
        end,
        IsUpgradePluginActive = function(id) return id == providerID and filterActive end,
        IsCornerWidgetActive = function(id) return id == providerID and widgetActive end,
        RequestItemButtonsRefresh = function(reasons) lastBaganatorRefresh = table.concat(reasons, ",") end,
    },
}
CreateFrame = function(kind, _, parent)
    assert(kind == "Frame" and parent)
    local frame = {
        CreateTexture = parent.CreateTexture or button.CreateTexture,
        CreateFontString = parent.CreateFontString,
        SetSize = function(frame, width, height) frame.width, frame.height = width, height end,
        GetParent = function() return parent end,
        SetAllPoints = function(frame, target) frame.fillParent = target end,
        GetFrameLevel = function(frame) return frame.frameLevel or 10 end,
        SetFrameLevel = function(frame, level) frame.frameLevel = level end,
        Show = function(frame) frame.shown = true end,
        Hide = function(frame) frame.shown = false end,
    }
    frame.parent = parent
    if not parent.arrowLayer then parent.arrowLayer = frame end
    return frame
end
R:GearUpgradeOnEvent("ADDON_LOADED", "Baganator")
queued()
assert(widgetCount == 1 and filterCount == 1 and lastBaganatorRefresh == "widgets",
    "Baganator registers the corner and refreshes it independently of its selected upgrade filter")
local corner = widgetInit(button)
local baganatorItem = {itemLink = newCloak, itemLocation = {bagID = 0, slotIndex = 1}}
assert(corner.arrowLayer.texture.atlas == "bags-greenarrow" and corner.upgradeArrow == corner.arrowLayer.texture
    and corner.arrowLayer.texture.fillParent and corner.arrowLayer.texture.shadow
    and corner.arrowLayer.fillParent == corner and corner.overlay.fillParent == button
    and corner.arrowLayer:GetParent() == corner.overlay
    and corner.arrowLayer:GetFrameLevel() > corner.overlay:GetFrameLevel(),
    "mandatory layering rule: the upgrade arrow stays above all QFX icon text in a higher frame layer")
assert(widgetUpdate(corner, baganatorItem) and baganatorFilter(newCloak),
    "the Baganator icon and filter use the same upgrade rule")
corner.overlay:SetFrameLevel(70)
assert(widgetUpdate(corner, baganatorItem))
checkArrowLayer(corner.overlay, corner.arrowLayer)
assert(not widgetUpdate(corner, {itemLink = newCloak})
    and not widgetUpdate(corner, {itemLink = newCloak, itemLocation = {bagID = 12, slotIndex = 1}})
    and not widgetUpdate(corner, {itemLink = oldCloak, itemLocation = {bagID = 0, slotIndex = 1}}),
    "cached, bank and non-upgrade items have no corner arrow")
filterActive = true
R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED")
queued()
assert(lastBaganatorRefresh == "widgets,searches" and widgetCount == 1 and filterCount == 1,
    "gear changes refresh both Baganator surfaces without duplicate registration")
lastBaganatorRefresh = nil
gearBriefEvents.ITEMLEVEL_DISPLAY_CHANGED(nil, "SlotTextFontSizeBank")
assert(not lastBaganatorRefresh, "bank styles do not touch bag widgets or searches")
gearBriefEvents.ITEMLEVEL_DISPLAY_CHANGED(nil, "SlotTextFontSizeBag")
assert(lastBaganatorRefresh == "widgets",
    "bag text settings refresh only the Baganator item widgets")
do
    local calls = 0
    EUI_Bags.IsVisible = function() return true end
    EUI_Bags.RefreshInventory = function() calls = calls + 1 end
    lastBaganatorRefresh = nil
    R:InvalidateGearUpgrades(true)
    queued()
    assert(calls == 1 and lastBaganatorRefresh, "full changes refresh both inventory providers")
    lastBaganatorRefresh = nil
    R:GearUpgradeOnEvent("BAG_UPDATE", 0)
    R:GearUpgradeOnEvent("BAG_UPDATE_DELAYED")
    queued()
    assert(calls == 1 and not lastBaganatorRefresh, "ordinary item changes are already handled by both providers")
    EUI_Bags.IsVisible = function() return false end
    EUI_Bags.RefreshInventory = nil
end
corner:Show()
combat = true
R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
assert(not ellesmereArrow.shown and not ellesmereArrow.shadow.shown and not R:IsGearUpgrade(goodWrist), "combat hides stale marks and pauses decisions")
assert(not corner.shown and not widgetUpdate(corner, baganatorItem),
    "Baganator hides stale widgets and pauses their evaluation in combat")
QFXGearBriefDB = {UpgradeArrowSize = 27}
gearBriefEvents.UPGRADE_ARROW_STYLE_CHANGED()
assert(ellesmereArrow.height == 22)
combat = false
widgetActive = false
R:GearUpgradeOnEvent("PLAYER_REGEN_ENABLED")
assert(ellesmereArrow.height == 27)
QFXGearBriefDB = nil
gearBriefEvents.UPGRADE_ARROW_STYLE_CHANGED()
queued()
assert(lastBaganatorRefresh == "searches", "the Baganator filter still refreshes with the corner disabled")

do
    local original, main, off = C_Container, wear[16], wear[17]
    local one, partner = link(164,12854), link(163,12854)
    local contents = {[0]=one}
    wear[16],wear[17] = link(162,12846), nil
    C_Container = {
        GetContainerNumSlots=function(id) return contents[id] and 1 or 0 end,
        GetContainerItemLink=function(id) return contents[id] end,
    }
    R:InvalidateGearUpgrades(true)
    assert(not baganatorFilter(one) and not baganatorFilter(one))
    contents[1]=partner
    R:InvalidateUpgradeBags({[1]=true})
    assert(baganatorFilter(one) and baganatorFilter(partner), "search follows a new partner across bags")
    contents[1]=nil
    R:InvalidateUpgradeBags({[1]=true})
    assert(not baganatorFilter(one), "search drops the pair when the partner is removed")
    C_Container,wear[16],wear[17] = original,main,off
end

R:InvalidateGearUpgrades(true)
queued()
assert(baganatorFilter(goodWrist) and R:IsGearUpgrade(goodWrist), "same-track gear loads its weighted ratings on demand")
do
    local wrist, cloak, unique = wear[9], wear[15], C_Item.GetItemUniqueness
    local original, calls = R.IsGearUpgrade, 0
    function R:IsGearUpgrade(v) calls=calls+1; return original(self,v) end
    assert(baganatorFilter(newCloak))
    calls=0
    wear[9]=link(101,12846)
    R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",9)
    assert(not baganatorFilter(goodWrist) and not R:GearUpgradeReason(goodWrist))
    assert(baganatorFilter(newCloak) and calls==1,"changing wrists keeps the cloak decision")
    wear[9]=wrist
    R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",9)
    assert(baganatorFilter(goodWrist) and calls==2,"a second change restores the upgrade before repaint")
    R.IsGearUpgrade=original
    for _,pair in ipairs({{12,link(121,12846),11},{14,link(131,12846),13},{17,link(164,12854),16}}) do
        local slot, candidate, expected = unpack(pair)
        R:IsGearUpgrade(candidate)
        local ready, group, revision = R:BagDisplayState(candidate)
        assert(ready and math.abs(group)==expected,"paired slots share a group")
        R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",slot)
        assert(R:BagGroupRevision(group)~=revision,"second slot refreshes first-slot candidates")
    end
    queued()
    combat=true
    R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
    wear[9]=link(101,12846)
    R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",9)
    R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",9)
    R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",12)
    combat=false
    R:GearUpgradeOnEvent("PLAYER_REGEN_ENABLED")
    queued()
    assert(not baganatorFilter(goodWrist) and baganatorFilter(newCloak),"combat changes use final equipment")
    wear[9]=wrist
    C_Item.GetItemUniqueness=function(v)
        local id=decode(v)
        if id==101 or id==268253 then return 92,1 end
        return unique(v)
    end
    R:InvalidateGearUpgrades(true)
    assert(baganatorFilter(goodWrist))
    wear[15]=newCloak
    R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",15)
    assert(not baganatorFilter(goodWrist),"a newly worn unique category blocks a different slot")
    wear[15]=cloak
    R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED",15)
    assert(baganatorFilter(goodWrist),"removing a unique category frees another slot")
    C_Item.GetItemUniqueness=unique
    R:InvalidateGearUpgrades(true)
    queued()
    assert(baganatorFilter(goodWrist))
end
requiredLevels[101] = 1000
gearBriefEvents.ITEM_CHANGED(nil, goodWrist, goodWrist)
queued()
assert(not baganatorFilter(goodWrist) and not R:IsGearUpgrade(goodWrist), "changed metadata must invalidate even an identical link")
requiredLevels[101] = nil
gearBriefEvents.ITEM_CHANGED(nil, goodWrist, goodWrist)
queued()
assert(baganatorFilter(goodWrist) and R:IsGearUpgrade(goodWrist), "a changed item can be read again with the same link")
local beforeBagScans = tooltipScans
R:GearUpgradeOnEvent("BAG_UPDATE_DELAYED")
queued()
assert(R:IsGearUpgrade(goodWrist) and tooltipScans == beforeBagScans,
    "a bag update refreshes the verdict but reuses the same link's ratings")

assert(loadfile("tests/bag_benchmark.lua"))(R,link,ns)
queued()
local readItemInfo = C_Item.GetItemInfo
local loaded, requests = false, 0
C_Item.GetItemInfo = function(value)
    if decode(value) == 101 and not loaded then return end
    return readItemInfo(value)
end
C_Item.RequestLoadItemDataByID = function(id)
    assert(id == 101)
    requests = requests + 1
end
R:InvalidateGearUpgrades(true)
queued()
assert(not R:IsGearUpgrade(goodWrist) and not R:IsGearUpgrade(goodWrist) and requests == 1,
    "pending metadata is requested only once")
loaded = true
onEvent(nil, "ITEM_DATA_LOAD_RESULT", 101, true)
queued()
assert(R:IsGearUpgrade(goodWrist), "loaded metadata triggers a fresh calculation")

-- Load the real icon cache and verify sharing in both directions.
local noop=function() end
local gearLevelEvents = {}
LibStub={GetLibrary=function() return {attachEvent=function(_,event,callback)
    gearLevelEvents[event] = callback
end,attachTrigger=function(_, event, callback)
    gearLevelEvents[event] = gearLevelEvents[event] or {}
    gearLevelEvents[event][#gearLevelEvents[event] + 1] = callback
end} end}
ns.Readable=function(v) return v end
PaperDollFrame={HookScript=noop}
QFXGearBriefDB={EnableItemLevel=true,EnableItemLevelBag=true,EnableSlotText=true,EnableSlotTextBag=true}
local label={SetPoint=noop,ClearAllPoints=noop,SetText=noop,SetTextColor=noop,SetFont=noop,Show=noop,Hide=noop}
local icon={IsShown=function() return true end,CreateFontString=function() return label end}
assert(loadfile("GearIcons.lua"))("QFXGearBrief",ns)
assert(loadfile("GearIconLayout.lua"))("QFXGearBrief",ns)
assert(loadfile("GearLevels.lua"))("QFXGearBrief",ns)
local instant, detailed=C_Item.GetItemInfoInstant,C_Item.GetDetailedItemLevelInfo
local counts={}
local function counted(fn)
    return function(value)
        counts[value]=(counts[value] or 0)+1
        return fn(value)
    end
end
C_Item.GetItemInfoInstant=counted(instant)
C_Item.GetDetailedItemLevelInfo=counted(detailed)
R:InvalidateGearUpgrades(true)
ns.PaintGearLevel(icon,"Bag",goodWrist)
assert(R:IsGearUpgrade(goodWrist) and counts[goodWrist]==2,"upgrade verdict reuses icon facts")
local reverse=link(102,12841)
assert(not R:IsGearUpgrade(reverse))
local before=counts[reverse]
ns.PaintGearLevel(icon,"Bag",reverse)
assert(counts[reverse]==before,"icon reuses upgrade facts")

-- Real GearLevels painting through the Baganator corner widget frame.
INVTYPE_CLOAK = "Cloak"
local function newFontString()
    local fs = {shown = false, text = ""}
    function fs:SetPoint(...) self.point = {...} end
    function fs:ClearAllPoints() self.point = nil end
    function fs:SetFont(...) self.font = {...} end
    function fs:SetWordWrap(value) self.wordWrap = value end
    function fs:SetJustifyH(value) self.justifyH = value end
    function fs:SetWidth(width) self.width = width end
    function fs:SetText(value) self.text = value end
    function fs:SetTextColor(...) self.color = {...} end
    function fs:Show() self.shown = true end
    function fs:Hide() self.shown = false end
    function fs:IsShown() return self.shown end
    return fs
end
local baganatorButton = {
    IsForbidden = function() return false end,
    IsShown = function() return true end,
    CreateTexture = button.CreateTexture,
    CreateFontString = function(self)
        self.fontStrings = self.fontStrings or {}
        local fs = newFontString()
        self.fontStrings[#self.fontStrings + 1] = fs
        return fs
    end,
}
local textCorner = widgetInit(baganatorButton)
local oldBagItem = {itemLink = oldCloak, itemLocation = {bagID = 0, slotIndex = 1}}
assert(widgetUpdate(textCorner, oldBagItem),
    "a non-upgrade Baganator backpack item shows QFX text instead of returning false")
local function visibleTexts()
    local result = {}
    for _, fs in ipairs(textCorner.overlay.fontStrings or {}) do
        if fs.shown then result[#result + 1] = tostring(fs.text) end
    end
    return table.concat(result, "|")
end
local oldText = visibleTexts()
assert(oldText:find("298", 1, true) and oldText:find("Cloak", 1, true),
    "the Baganator widget paints the item level and equipment slot text into the shared overlay")
assert(textCorner.upgradeArrow.shown == false and textCorner.upgradeArrow.shadow.shown == false,
    "text visibility never leaves the upgrade arrow visible on a non-upgrade item")
local upgradeBagItem = {itemLink = newCloak, itemLocation = {bagID = 0, slotIndex = 1}}
assert(widgetUpdate(textCorner, upgradeBagItem) and visibleTexts():find("334", 1, true)
    and textCorner.upgradeArrow.shown == true,
    "a Baganator upgrade item shows both its painted text and green arrow")
assert(not widgetUpdate(textCorner, {itemLink = oldCloak, itemLocation = {bagID = 12, slotIndex = 1}})
    and not textCorner.upgradeArrow.shown,
    "non-player containers clear both text and arrow from the recycled corner widget")
assert(widgetUpdate(textCorner, oldBagItem),
    "reusing the same button restores the QFX text when it returns to a player bag")
QFXGearBriefDB.EnableItemLevelBag = false
QFXGearBriefDB.EnableSlotTextBag = false
for _, callback in ipairs(gearLevelEvents.ITEMLEVEL_DISPLAY_CHANGED) do callback(nil, "EnableItemLevelBag") end
assert(not widgetUpdate(textCorner, oldBagItem) and textCorner.upgradeArrow.shown == false,
    "the Baganator widget respects the bag item-level and slot-text switches")
QFXGearBriefDB.EnableItemLevelBag = true
QFXGearBriefDB.EnableSlotTextBag = true
for _, callback in ipairs(gearLevelEvents.ITEMLEVEL_DISPLAY_CHANGED) do callback(nil, "EnableItemLevelBag") end
assert(widgetUpdate(textCorner, oldBagItem) and visibleTexts():find("298", 1, true),
    "the corner widget refreshes after the bag text switches are enabled again")

-- Bagnon: native SetItemButtonQuality reaches custom BagBrother buttons, so
-- route player bags into GearLevels and hook its ContainerItem.Update for arrows.
local bagnonBag = 0
local bagnonClass = {Update = function() end}
Bagnon = {ContainerItem = bagnonClass}
local bagnonButton = setmetatable({
    GetFrameLevel = frameLevel,
    IsForbidden = function() return false end,
    IsShown = function() return true end,
    GetBag = function() return bagnonBag end,
    GetID = function() return 1 end,
    CreateTexture = button.CreateTexture,
    CreateFontString = function(self)
        self.fontStrings = self.fontStrings or {}
        local fs = newFontString()
        self.fontStrings[#self.fontStrings + 1] = fs
        return fs
    end,
    info = {hyperlink = oldCloak},
}, bagnonClass)
queued()
assert(bagnonUpdate, "the Bagnon ContainerItem.Update post-hook is installed once loaded")
QFXGearBriefDB.EnableItemLevelOther = false
QFXGearBriefDB.EnableSlotTextOther = false
assert(ns.RouteGearButton(bagnonButton, oldCloak, 4),
    "Bagnon player bag buttons route to the dedicated Bag category before the legacy Other path")
local function visibleBagnonTexts()
    local result = {}
    for _, fs in ipairs(bagnonButton.fontStrings or {}) do
        if fs.shown then result[#result + 1] = tostring(fs.text) end
    end
    return table.concat(result, "|")
end
local bagnonText = visibleBagnonTexts()
assert(bagnonText:find("298", 1, true) and bagnonText:find("Cloak", 1, true),
    "Bagnon backpack text is painted from the Bag settings even with Other disabled")
bagnonBag = 12
assert(not ns.RouteGearButton(bagnonButton, oldCloak, 4),
    "Bagnon non-player containers keep their existing fallback instead of being mislabelled as a backpack")
bagnonBag = 0
bagnonButton.info.hyperlink = newCloak
bagnonUpdate(bagnonButton)
checkArrowLayer(bagnonButton, bagnonButton.arrowLayer)
bagnonButton.frameLevel = 95
bagnonUpdate(bagnonButton)
checkArrowLayer(bagnonButton, bagnonButton.arrowLayer)
assert(bagnonButton.arrowLayer and bagnonButton.arrowLayer.texture.atlas == "bags-greenarrow"
    and bagnonButton.arrowLayer.texture.shown,
    "an upgrade Bagnon item shows the green QFX arrow using the shared native atlas")
bagnonButton.info.hyperlink = oldCloak
bagnonUpdate(bagnonButton)
assert(bagnonButton.arrowLayer.texture.shown == false,
    "a non-upgrade Bagnon item hides the QFX arrow")
bagnonButton.info.hyperlink = oldCloak
R:InvalidateGearUpgrades()
queued()
assert(not bagnonButton.arrowLayer.texture.shown,
    "equipment context refresh hides a stale Bagnon arrow without another Bagnon update")
bagnonButton.info.hyperlink = newCloak
R:InvalidateGearUpgrades()
queued()
assert(bagnonButton.arrowLayer.texture.shown,
    "equipment context refresh shows the Bagnon arrow on an existing button")
assert(visibleBagnonTexts():find("334",1,true), "Bagnon re-reads text from the current link")
combat = true
R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
gearLevelEvents.PLAYER_REGEN_DISABLED()
assert(visibleBagnonTexts()=="", "combat clears Bagnon text")
assert(not bagnonButton.arrowLayer.texture.shown,
    "combat hides the Bagnon arrow together with the shared arrow pool")
combat = false
gearLevelEvents.PLAYER_REGEN_ENABLED()
R:GearUpgradeOnEvent("PLAYER_REGEN_ENABLED")
queued()
checkArrowLayer(bagnonButton, bagnonButton.arrowLayer)
assert(visibleBagnonTexts():find("334",1,true) and visibleBagnonTexts():find("Cloak",1,true),
    "leaving combat restores Bagnon text and arrow without a host quality update")
bagnonButton.info.hyperlink = nil
bagnonUpdate(bagnonButton)
assert(not bagnonButton.arrowLayer.texture.shown and visibleBagnonTexts()=="")
combat = true
gearLevelEvents.PLAYER_REGEN_DISABLED()
R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
bagnonButton.info.hyperlink = oldCloak
bagnonUpdate(bagnonButton)
bagnonButton.info.hyperlink = newCloak
R:GearUpgradeOnEvent("BAG_UPDATE_DELAYED")
assert(not bagnonButton.arrowLayer.texture.shown and visibleBagnonTexts()=="")
combat = false
R:GearUpgradeOnEvent("PLAYER_REGEN_ENABLED")
gearLevelEvents.PLAYER_REGEN_ENABLED()
queued()
checkArrowLayer(bagnonButton, bagnonButton.arrowLayer)
assert(visibleBagnonTexts():find("334",1,true), "an empty Bagnon slot filled during combat reads the final item")

-- ArkInventory and BetterBags: live player bag mapping, text, dedicated arrow
-- layer, slot recycling, empty slots, layer changes and post-combat recovery.
do
    local function providerButton(name)
        return {
            HookScript = function(self, event, handler)
                assert(event=="OnShow" and not combat)
                self.hooks = self.hooks or {}
                assert(not self.hooks[handler], "each visibility handler is installed only once")
                self.hooks[handler] = true
                local previous = self.onShow
                self.onShow = function(b)
                    if previous then previous(b) end
                    handler(b)
                end
            end,
            GetFrameLevel = frameLevel,
            GetName = function() return name end,
            IsForbidden = button.IsForbidden,
            IsShown = bagnonButton.IsShown,
            CreateTexture = button.CreateTexture,
            CreateFontString = function(self)
                self.fontStrings = self.fontStrings or {}
                local fs = newFontString()
                self.fontStrings[#self.fontStrings + 1] = fs
                return fs
            end,
        }
    end
    local function hasBagText(b, expectedLevel)
        local texts = {}
        for _, fs in ipairs(b.fontStrings or {}) do
            if fs.shown then texts[tostring(fs.text)] = true end
        end
        return texts[tostring(expectedLevel or 334)] and texts.Cloak and true or false
    end

    -- ArkInventory: map only the live player Bag window, never bank/offline/locked windows.
    local bagLocation, bankLocation = 1, 2
    local arkWindow = {isOffline = false, isLocked = false}
    local arkRecord
    local arkMainMode, arkMainCalls, arkMainLoc = "shown", 0, nil
    local arkNumSlotsCalls, arkNameGetCalls = 0, 0
    local arkMainFrame = {IsShown = function() return arkMainMode == "shown" end}
    local arkButton = providerButton("ArkInventoryFrame1ScrollContainerBag1Item1")
    arkButton.ARK_Data = {loc_id = bagLocation, blizzard_id = 0, slot_id = 1}
    local arkBankButton = providerButton("ArkInventoryFrame2ScrollContainerBag1Item1")
    arkBankButton.ARK_Data = {loc_id = bankLocation, blizzard_id = 0, slot_id = 1}
    ArkInventory = {
        Const = {Location = {Bag = bagLocation, Bank = bankLocation}},
        Global = {
            Location = {[bagLocation] = arkWindow, [bankLocation] = {isOffline = false, isLocked = false}},
            Map = {Blizzard = {[0] = {loc_id_window = bagLocation, bag_id_window = 1}}},
        },
        ContainerItemNameGet = function(loc, bag, slot)
            arkNameGetCalls = arkNameGetCalls + 1
            assert(loc == bagLocation and bag == 1 and slot == 1)
            return "ArkInventoryFrame1ScrollContainerBag1Item1", arkButton
        end,
        Frame_Main_Get = function(loc)
            arkMainCalls = arkMainCalls + 1
            arkMainLoc = loc
            assert(loc == bagLocation, "ArkInventory main window lookup uses the Bag location")
            if arkMainMode == "error" then error("main window unavailable") end
            if arkMainMode == "nil" then return nil end
            if arkMainMode == "no_shown" then return {} end
            return arkMainFrame
        end,
        Frame_Item_Update_Level = noop,
        Frame_Item_GetDB = function(frame)
            assert(frame == arkButton, "only the mapped player bag frame is queried")
            return arkRecord
        end,
    }
    local originalNumSlots = C_Container.GetContainerNumSlots
    C_Container.GetContainerNumSlots = function(bag)
        arkNumSlotsCalls = arkNumSlotsCalls + 1
        return bag == 0 and 1 or 0
    end
    R:GearUpgradeOnEvent("ADDON_LOADED", "ArkInventory")
    queued()
    assert(arkUpdate, "ArkInventory Frame_Item_Update_Level hook is installed once")
    assert(ns.RouteGearButton(arkButton, newCloak, 4),
        "ArkInventory buttons are claimed before the generic Other path")
    arkRecord = {h = newCloak}
    arkUpdate(arkButton)
    checkArrowLayer(arkButton, arkButton.arrowLayer)
    assert(hasBagText(arkButton) and arkButton.arrowLayer.texture.atlas == "bags-greenarrow",
        "ArkInventory shows Bag text and the native green arrow on an upgrade")
    arkButton.frameLevel = 73
    arkUpdate(arkButton)
    checkArrowLayer(arkButton, arkButton.arrowLayer)
    arkRecord = {h = oldCloak}
    arkUpdate(arkButton)
    assert(not arkButton.arrowLayer.texture.shown and not arkButton.arrowLayer.texture.shadow.shown
        and hasBagText(arkButton, 298), "recycling an ArkInventory slot hides the arrow but keeps Bag text")
    arkUpdate(arkBankButton)
    assert(not arkBankButton.arrowLayer and not ns.HasGearLevelText(arkBankButton),
        "ArkInventory bank windows must not be treated as the player backpack")
    arkRecord = {h = newCloak}
    arkWindow.isOffline = true
    arkUpdate(arkButton)
    assert(not arkButton.arrowLayer.texture.shown and not ns.HasGearLevelText(arkButton),
        "an offline ArkInventory Bag window clears both text and arrow")
    arkWindow.isOffline, arkWindow.isLocked = false, true
    arkUpdate(arkButton)
    assert(not ns.HasGearLevelText(arkButton), "a locked ArkInventory window clears the slot text")
    arkWindow.isLocked = false
    ns.BagSlots.Refresh()
    checkArrowLayer(arkButton, arkButton.arrowLayer)
    assert(hasBagText(arkButton), "ArkInventory refresh repaints prepopulated player bag slots")
    combat = true
    R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
    assert(not arkButton.arrowLayer.texture.shown, "combat hides the ArkInventory arrow")
    arkUpdate(arkButton)
    assert(not arkButton.arrowLayer.texture.shown, "ArkInventory does not show arrows during combat")
    combat = false
    R:InvalidateGearUpgrades()
    queued()
    checkArrowLayer(arkButton, arkButton.arrowLayer)
    assert(hasBagText(arkButton), "leaving combat restores ArkInventory text and arrow")
    -- Hidden Ark main window skips map enumeration but still updates visible buttons.
    arkMainMode, arkRecord = "hidden", {h = oldCloak}
    arkMainCalls, arkNumSlotsCalls, arkNameGetCalls = 0, 0, 0
    ns.BagSlots.Refresh()
    assert(arkMainCalls == 1 and arkMainLoc == bagLocation,
        "RefreshArk queries Frame_Main_Get with the Bag location id")
    assert(arkNumSlotsCalls == 0 and arkNameGetCalls == 0,
        "a hidden Ark main window skips GetContainerNumSlots and ContainerItemNameGet map enumeration")
    assert(not arkButton.arrowLayer.texture.shown and hasBagText(arkButton, 298),
        "a hidden Ark main window still refreshes already registered visible buttons")
    arkButton.IsVisible = function() return false end
    local readArk = ArkInventory.Frame_Item_GetDB
    ArkInventory.Frame_Item_GetDB = function() error("a hidden child must not read the Ark slot") end
    arkUpdate(arkButton)
    ns.BagSlots.Refresh()
    ns.BagSlots.Refresh()
    ArkInventory.Frame_Item_GetDB = readArk
    arkRecord = {h=newCloak}
    arkButton.IsVisible = function() return true end
    arkButton.onShow(arkButton)
    assert(hasBagText(arkButton), "Ark re-reads current data on parent show without a host update")
    checkArrowLayer(arkButton, arkButton.arrowLayer)
    arkMainMode, arkRecord = "shown", {h = newCloak}
    arkMainCalls, arkNumSlotsCalls, arkNameGetCalls = 0, 0, 0
    ns.BagSlots.Refresh()
    assert(arkMainCalls == 1 and arkMainLoc == bagLocation
        and arkNumSlotsCalls == 1 and arkNameGetCalls == 1
        and arkButton.arrowLayer.texture.shown and hasBagText(arkButton),
        "a visible Ark main window enumerates the mapped player bag and repaints it")
    for _, mode in ipairs({"error", "nil", "no_shown"}) do
        arkMainMode = mode
        arkNumSlotsCalls, arkNameGetCalls = 0, 0
        ns.BagSlots.Refresh()
        assert(arkNumSlotsCalls == 1 and arkNameGetCalls == 1,
            "Ark Frame_Main_Get " .. mode .. " falls back to the map enumeration")
    end
    arkMainMode = "shown"
    local savedMainGet = ArkInventory.Frame_Main_Get
    ArkInventory.Frame_Main_Get = nil
    arkNumSlotsCalls, arkNameGetCalls = 0, 0
    ns.BagSlots.Refresh()
    assert(arkNumSlotsCalls == 1 and arkNameGetCalls == 1,
        "a missing Ark Frame_Main_Get keeps the map enumeration fallback")
    ArkInventory.Frame_Main_Get = savedMainGet
    C_Container.GetContainerNumSlots = originalNumSlots

    -- BetterBags: the visible icon and QFX text live on the decoration frame.
    local betterButton = providerButton("BetterBagsItemButton7Decoration")
    local hiddenBetterButton = providerButton("BetterBagsItemButton8Decoration")
    hiddenBetterButton.IsShown = function() return false end
    local visibleBetterButton = providerButton("BetterBagsItemButton9Decoration")
    visibleBetterButton.IsShown = function() return true end
    local plainBetterButton = providerButton("BetterBagsItemButton10Decoration")
    plainBetterButton.IsShown = nil
    local betterData = {bagid = 0, slotid = 1, isItemEmpty = false, itemInfo = {itemLink = newCloak}}
    local betterItem = {drawnAs = "item", released = false, currentData = betterData, _decoration = betterButton}
    local function betterRefreshItem(button, slot)
        return {drawnAs = "item", released = false,
            currentData = {bagid = 0, slotid = slot, isItemEmpty = false, itemInfo = {itemLink = newCloak}},
            _decoration = button}
    end
    local betterFrames = {
        itemProto = {SetItemFromData = noop, ResetVisuals = noop, SetFreeSlots = noop},
        buttonsBySlotkey = {
            ["0_1"] = betterItem,
            ["0_8"] = betterRefreshItem(hiddenBetterButton, 8),
            ["0_9"] = betterRefreshItem(visibleBetterButton, 9),
            ["0_10"] = betterRefreshItem(plainBetterButton, 10),
        },
    }
    local betterAddon = {
        GetModule = function(_, name, silent)
            assert(name == "ItemFrame" and silent)
            return betterFrames
        end,
    }
    local previousLibStub = LibStub
    LibStub = {
        libs = {},
        GetLibrary = function(_, name, silent)
            assert(name == "AceAddon-3.0" and silent)
            return {GetAddon = function(_, addonName, silentAddon)
                assert(addonName == "BetterBags" and silentAddon)
                return betterAddon
            end}
        end,
    }
    R:GearUpgradeOnEvent("ADDON_LOADED", "BetterBags")
    queued()
    LibStub = previousLibStub
    assert(betterHooks.SetItemFromData and betterHooks.ResetVisuals and betterHooks.SetFreeSlots,
        "BetterBags itemProto hooks are installed once")
    assert(ns.RouteGearButton(betterButton, newCloak, 4),
        "BetterBags decorations are claimed before the generic Other path")
    checkArrowLayer(betterButton, betterButton.arrowLayer)
    assert(hasBagText(betterButton) and betterButton.arrowLayer.texture.atlas == "bags-greenarrow",
        "BetterBags shows Bag text and the native green arrow on an upgrade")
    betterButton.frameLevel = 81
    betterHooks.SetItemFromData(betterItem)
    checkArrowLayer(betterButton, betterButton.arrowLayer)
    betterData.itemInfo.itemLink = oldCloak
    betterHooks.SetItemFromData(betterItem)
    assert(not betterButton.arrowLayer.texture.shown and not betterButton.arrowLayer.texture.shadow.shown
        and hasBagText(betterButton, 298), "recycling a BetterBags slot hides the arrow but keeps Bag text")
    betterItem.drawnAs = nil
    betterItem.currentData = nil
    betterHooks.ResetVisuals(betterItem)
    assert(not betterButton.arrowLayer.texture.shown and not ns.HasGearLevelText(betterButton),
        "an emptied BetterBags decoration clears both text and arrow")
    betterItem.drawnAs, betterItem.currentData = "item", betterData
    betterData.itemInfo.itemLink = newCloak
    betterHooks.SetItemFromData(betterItem)
    assert(betterButton.arrowLayer.texture.shown and hasBagText(betterButton))
    betterItem.drawnAs = "free"
    betterHooks.SetFreeSlots(betterItem)
    assert(not betterButton.arrowLayer.texture.shown and not ns.HasGearLevelText(betterButton),
        "a BetterBags free-slot decoration is cleared")
    betterItem.drawnAs = "item"
    betterData.bagid = 12
    betterHooks.SetItemFromData(betterItem)
    assert(not betterButton.arrowLayer.texture.shown and not ns.HasGearLevelText(betterButton),
        "BetterBags non-player containers must not be adapted")
    betterData.bagid = 0
    local betterPaints = {}
    local originalPaintGearLevel = ns.PaintGearLevel
    ns.PaintGearLevel = function(button, location, link, ...)
        local name = button and button.GetName and button:GetName()
        if type(name) == "string" and name:match("^BetterBagsItemButton") then
            betterPaints[name] = (betterPaints[name] or 0) + 1
        end
        return originalPaintGearLevel(button, location, link, ...)
    end
    R:RequestGearUpgradeDisplay()
    queued()
    ns.PaintGearLevel = originalPaintGearLevel
    checkArrowLayer(betterButton, betterButton.arrowLayer)
    assert(hasBagText(betterButton), "BetterBags refresh repaints prepopulated player bag slots")
    assert(betterPaints["BetterBagsItemButton7Decoration"] == 1
        and betterPaints["BetterBagsItemButton9Decoration"] == 1
        and betterPaints["BetterBagsItemButton10Decoration"] == 1
        and not betterPaints["BetterBagsItemButton8Decoration"],
        "BetterBags refresh skips hidden decorations but repaints visible and IsShown-less ones")
    -- The IsShown-less mock is proven above; real frames always have IsShown.
    -- Keep later unrelated GearLevels style refreshes able to inspect the display.
    plainBetterButton.IsShown = function() return true end
    betterButton.IsVisible = function() return false end
    betterData.itemInfo.itemLink = oldCloak
    betterHooks.SetItemFromData(betterItem)
    ns.BagSlots.Refresh()
    assert(hasBagText(betterButton), "a hidden BetterBags decoration skips both host and provider painting")
    betterButton.IsVisible = function() return true end
    betterButton.onShow(betterButton)
    assert(hasBagText(betterButton,298) and not betterButton.arrowLayer.texture.shown,
        "showing a recycled decoration refreshes the text and hides its previous arrow")
    betterButton.IsVisible = function() return false end
    ns.BagSlots.Refresh()
    betterData.itemInfo.itemLink = newCloak
    betterButton.IsVisible = function() return true end
    betterButton.onShow(betterButton)
    checkArrowLayer(betterButton, betterButton.arrowLayer)
    assert(hasBagText(betterButton), "the same BetterBags hook can refresh later reopenings")
    assert(loadfile("tests/bag_display_benchmark.lua"))(ns, R, betterFrames, providerButton, betterRefreshItem)
    combat = true
    R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
    assert(not betterButton.arrowLayer.texture.shown, "combat hides the BetterBags arrow")
    betterHooks.SetItemFromData(betterItem)
    assert(not betterButton.arrowLayer.texture.shown, "BetterBags does not show arrows during combat")
    combat = false
    R:InvalidateGearUpgrades()
    queued()
    checkArrowLayer(betterButton, betterButton.arrowLayer)
    assert(hasBagText(betterButton), "leaving combat restores BetterBags text and arrow")
    ArkInventory = nil
    print("PASS ArkInventory and BetterBags: live bag mapping, decoration text, arrow layer, recycling and combat")
end
-- Local NDui cargBags and ElvUI Bags contracts, including already-populated slots.
do
    local originalHook = hooksecurefunc
    local callbacks = {}
    local class = {OnUpdateButton = noop}
    local function slotButton()
        return {GetFrameLevel=frameLevel, IsForbidden=button.IsForbidden, IsShown=bagnonButton.IsShown,
            CreateTexture=button.CreateTexture, CreateFontString=bagnonButton.CreateFontString}
    end
    local nd, elv = slotButton(), slotButton()
    nd.bagId, nd.slotId = 0, 2
    NDui_Backpack = {buttons={nd}, GetClass=function(_, name)
        assert(name=="ItemButton")
        return class
    end}
    ElvUI_ContainerFrame = {Bags={[0]={elv, numSlots=1}}}
    elv.bagFrame, elv.BagID, elv.SlotID, elv.itemLink = ElvUI_ContainerFrame, 0, 1, newCloak
    local module = {BagFrame=ElvUI_ContainerFrame, UpdateSlot=noop}
    ElvUI = {{GetModule=function(_, name, silent) assert(name=="Bags" and silent); return module end}}
    hooksecurefunc = function(owner, name, fn)
        if owner ~= class and owner ~= module then return originalHook(owner, name, fn) end
        assert(not callbacks[name], "duplicate host hook")
        callbacks[name] = fn
    end
    local originalRead = C_Container.GetContainerItemLink
    local ndLink = newCloak
    C_Container.GetContainerItemLink = function(bag, slot)
        if bag==0 and slot==2 then return ndLink end
        return originalRead(bag, slot)
    end
    R:GearUpgradeOnEvent("ADDON_LOADED", "NDui")
    R:GearUpgradeOnEvent("ADDON_LOADED", "ElvUI")
    queued()
    assert(callbacks.OnUpdateButton and callbacks.UpdateSlot)
    assert(ns.RouteGearButton(elv,newCloak,4), "claim ElvUI before the generic Other path")
    local function verify(b)
        checkArrowLayer(b, b.arrowLayer)
        local texts={}
        for _, fs in ipairs(b.fontStrings or {}) do
            if fs.shown then texts[tostring(fs.text)] = true end
        end
        assert(texts["334"] and texts.Cloak, "both QFX labels must use the Bag category")
    end
    verify(nd)
    verify(elv)
    do
        local db = QFXGearBriefDB
        local refresh = gearBriefEvents.UPGRADE_ARROW_STYLE_CHANGED
        db.UpgradeArrowPoint, db.UpgradeArrowSize, db.UpgradeArrowLevel = "TOPRIGHT", 32, 5
        refresh()
        for _, layer in ipairs({nd.arrowLayer, elv.arrowLayer, corner.arrowLayer, button.arrowLayer}) do
            local icon = layer.texture
            assert(icon.anchor == "TOPRIGHT" and icon.x == -1 and icon.y == -1)
            assert(icon.width == 29 and icon.height == 32 and icon.shadow.height == 34)
            assert(layer:GetFrameLevel() == layer:GetParent():GetFrameLevel() + 5)
        end
        assert(corner.upgradeArrow.relative == corner.overlay and not corner.upgradeArrow.fillParent)
        assert(ellesmereArrow.anchor == "TOPRIGHT")
        verify(nd)
        verify(elv)
        db.UpgradeArrowPoint, db.UpgradeArrowSize, db.UpgradeArrowLevel = "invalid", -3, 0
        refresh()
        assert(nd.arrowLayer.texture.height == 12 and nd.arrowLayer.texture.anchor == "TOPLEFT")
        assert(ellesmereArrow.anchor == "BOTTOMRIGHT" and corner.upgradeArrow.fillParent)
        assert(corner.arrowLayer:GetFrameLevel() == corner.overlay:GetFrameLevel() + 1)
        db.UpgradeArrowPoint, db.UpgradeArrowSize, db.UpgradeArrowLevel = nil, nil, nil
        refresh()
        assert(corner.width == 20 and corner.height == 22)
        assert(corner.arrowLayer:GetFrameLevel() > corner.overlay:GetFrameLevel())
    end
    NDui_Backpack.buttonClass = class
    local function repaint(b, link)
        if b == nd then
            ndLink = link
            callbacks.OnUpdateButton(nd, {link=link})
        else
            elv.itemLink = link
            callbacks.UpdateSlot(module, elv.bagFrame, 0, 1)
        end
    end
    QFXGearBriefDB.UpgradeArrowLevel = 4
    gearBriefEvents.UPGRADE_ARROW_STYLE_CHANGED()
    for _, b in ipairs({nd, elv}) do
        local layer = b.arrowLayer
        b.frameLevel=142
        repaint(b, newCloak)
        verify(b)
        repaint(b, oldCloak)
        assert(not layer.texture.shown and not layer.texture.shadow.shown and ns.HasGearLevelText(b))
        repaint(b, nil)
        assert(not layer.texture.shown and not ns.HasGearLevelText(b))
        repaint(b, newCloak)
        assert(layer==b.arrowLayer and layer:GetFrameLevel()==146)
        verify(b)
    end
    QFXGearBriefDB.UpgradeArrowLevel = nil
    gearBriefEvents.UPGRADE_ARROW_STYLE_CHANGED()
    for _, enabled in ipairs({false,true}) do
        QFXGearBriefDB.EnableItemLevelBag = enabled
        QFXGearBriefDB.EnableSlotTextBag = enabled
        for _, callback in ipairs(gearLevelEvents.ITEMLEVEL_DISPLAY_CHANGED) do callback(nil, "EnableItemLevelBag") end
        for _, b in ipairs({nd,elv}) do
            assert(ns.HasGearLevelText(b)==enabled, "both adapters follow Bag settings without a host update")
            checkArrowLayer(b, b.arrowLayer)
        end
    end
    nd.bagId=12
    repaint(nd, newCloak)
    assert(not nd.arrowLayer.texture.shown and not ns.HasGearLevelText(nd))
    nd.bagId=0
    local bank = slotButton()
    bank.itemLink=newCloak
    callbacks.UpdateSlot(module,{Bags={[0]={bank}}},0,1)
    assert(not bank.arrowLayer and not bank.fontStrings, "bank is not a player backpack")
    combat=true
    R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
    repaint(nd,newCloak)
    repaint(elv,newCloak)
    assert(not nd.arrowLayer.texture.shown and not elv.arrowLayer.texture.shown)
    combat=false
    R:GearUpgradeOnEvent("PLAYER_REGEN_ENABLED")
    queued()
    verify(nd)
    verify(elv)
    hooksecurefunc, C_Container.GetContainerItemLink = originalHook, originalRead
end
print("PASS NDui and ElvUI: startup, hooks, bag text, arrow layer, recycling and combat")
print("PASS upgrade display: item links, two-ring replacement, track, weapon rankings, dynamic jewelry and armor weights, Catalyst and bag/tooltip integration")
