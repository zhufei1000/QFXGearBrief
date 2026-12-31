-- Run the real upgrade decision with the same stat difference in each location.
local ns,wear,link,decode,fixtures,data = ...
local R=ns.Recommendations
local instant,dual,oldSlots=C_Item.GetItemInfoInstant,CanDualWield,data.gearSlots
local previous={}
for k,v in pairs(wear) do previous[k]=v end
local function clear()
    for k in pairs(wear) do wear[k]=nil end
    data.gearSlots=nil
    R:InvalidateGearUpgrades(true)
end
local function location(id,kind,weapon,subclass)
    return id,nil,nil,"INVTYPE_"..kind,nil,weapon and 2 or 4,subclass or (weapon and 7 or 3)
end
CanDualWield=function() return true end
local cases={
    {1,"HEAD"},{3,"SHOULDER"},{5,"CHEST"},{5,"ROBE"},{6,"WAIST"},
    {7,"LEGS"},{8,"FEET"},{9,"WRIST"},{10,"HAND"},{15,"CLOAK"},
    {16,"WEAPONMAINHAND",true},{16,"WEAPON",true},{16,"2HWEAPON",true},
    {16,"RANGED",true},{16,"RANGEDRIGHT",true},{17,"WEAPONOFFHAND",true},
    {17,"SHIELD",false,6},{17,"HOLDABLE",false,0},
}
for _,case in ipairs(cases) do
    local slot,kind,weapon,subclass=unpack(case)
    C_Item.GetItemInfoInstant=function(value)
        local id=decode(value)
        if id==102 then return location(id,"WEAPONMAINHAND",true) end
        return location(id,kind,weapon,subclass)
    end
    clear()
    if slot==17 then wear[16]=link(102,12838) end
    local function check(enchant,gem,onWorn)
        wear[slot]=link(100,12838,onWorn and enchant or 0,onWorn and gem or 0)
        R:InvalidateEquipmentSlot(slot)
        return R:GearUpgradeReason(link(104,12838,not onWorn and enchant or 0,not onWorn and gem or 0))
    end
    assert(check(0,0,false)=="upgradeStats",kind.." baseline")
    for _,mod in ipairs({{99999,0},{0,99999},{0,240983},{7997,240967}}) do
        for _,worn in ipairs({false,true}) do
            local result=check(mod[1],mod[2],worn)
            assert(result=="upgradeStats",kind.." modifier "..(mod[1]+mod[2]).." worn="..tostring(worn))
        end
    end
    wear[slot]=link(100,12838,99999)
    R:InvalidateEquipmentSlot(slot)
    assert(not R:IsGearUpgrade(link(100,12838,7997,240890)),kind.." equal bases must tie")
    wear[slot]=link(100,12838)
    R:InvalidateEquipmentSlot(slot)
    assert(R:IsGearUpgrade(link(100,12838,7997,240983)),kind.." known enchant remains active")
    assert(not R:IsGearUpgrade(link(100,12838,0,240983)),kind.." primary stat alone")
    assert(not R:IsGearUpgrade(link(103,12838,99999)),kind.." do not bypass proc exclusions")
    assert(R:GearUpgradeReason(link(104,12846,99999))=="upgradeLevel",kind.." track still wins")
end
-- A layout change may combine four rating records. Unknown enhancements
-- on either side must not give the other side a one-sided bonus.
clear()
C_Item.GetItemInfoInstant=function(value)
    local id=decode(value)
    if id==104 then return location(id,"2HWEAPON",true) end
    return location(id,id==100 and "WEAPONMAINHAND" or "WEAPONOFFHAND",true)
end
local original=fixtures[104]
fixtures[104]={{240,60,80}} -- exactly the combined bases of 100 and 102
wear[16],wear[17]=link(100,12838),link(102,12838,99999)
local enhanced=link(104,12838,7997,240890)
assert(not R:IsGearUpgrade(enhanced),"unknown off-hand modifier must neutralize the two-hand bonus")
wear[17]=link(102,12838)
R:InvalidateEquipmentSlot(17)
assert(R:IsGearUpgrade(enhanced),"the cached known enhancement remains usable")
fixtures[104]={{310,60,80}}
R:InvalidateGearUpgrades(true)
assert(R:GearUpgradeReason(link(104,12838,99999))=="upgradeStats","a stronger bare two-hander can win")
fixtures[104]=original

-- Rankings take precedence over secondary ratings. Trinkets do not use the
-- rating path, even when the mock link contains an unfamiliar modifier.
clear()
wear[16]=link(104,12838)
C_Item.GetItemInfoInstant=function(value)
    return location(decode(value),"2HWEAPON",true)
end
data.gearSlots={[16]={rankedItems={100,104},rankValues={200,100},weaponMetric="DPS"}}
assert(R:GearUpgradeReason(link(100,12838,99999))=="upgradeDamage")
clear()
C_Item.GetItemInfoInstant=instant
wear[13],wear[14]=link(130,12838),link(132,12838)
data.gearSlots={[13]={rankedItems={131,130,132},rankValues={200,100,80},trinketMetric="HPS"}}
assert(R:GearUpgradeReason(link(131,12838,99999))=="upgradeHealing")
data.gearSlots=nil
R:InvalidateGearUpgrades()
assert(R:GearUpgradeReason(link(131,12846,99999))=="upgradeLevel")
clear()
C_Item.GetItemInfoInstant,CanDualWield,data.gearSlots=instant,dual,oldSlots
for k,v in pairs(previous) do wear[k]=v end
R:InvalidateGearUpgrades(true)
print("PASS retail modifier comparisons across "..#cases.." equipment types")
