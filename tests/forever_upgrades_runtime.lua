local ns,methods,link,idOf,setCombat,tick,tooltip = ...
local R,events=ns.ForeverUpgrades,LibStub:GetLibrary("LibEvent.7000")
local class,kind,equipment,levels="HUNTER","INVTYPE_HEAD",{},{}
local blocked,waiting,tooHigh,dual,unique
function UnitClass(unit) assert(unit=="player"); return class,class end
function GetInventoryItemLink(unit,slot) assert(unit=="player"); return equipment[slot] end
function GetInventoryItemID(unit,slot) return equipment[slot] and idOf(equipment[slot]) end
function CanDualWield() return dual end
C_PlayerInfo={CanUseItem=function(id) return id~=blocked end}
function C_Item.GetItemInfoInstant(value)
    local id=idOf(value)
    return id,nil,nil,id==99100 and "INVTYPE_2HWEAPON" or kind
end
function C_Item.GetItemInfo(value)
    if idOf(value)==waiting then return end
    return "gear",value,4,1,idOf(value)==tooHigh and 1000 or 1
end
function C_Item.GetDetailedItemLevelInfo(value) return levels[idOf(value)] end
function C_Item.GetItemUniqueness(value)
    if unique and unique[idOf(value)] then return 7,1 end
end
local function setup(c,index,loc)
    class,kind,equipment=c,loc,{}
    QFXGearBriefCharacterDB[c=="HUNTER" and "foreverHunterSpec" or "foreverSpec"..c]=index
    R:InvalidateGearUpgrades()
    local build=ns.GetForeverBuilds(class,true)[index]
    assert(ns.ForeverPlayerBuild()==build)
    return build.Gear
end
local function expect(id,reason)
    local actual=R:GearUpgradeReason(link(id))
    assert(actual==reason,tostring(id)..": "..tostring(actual).." expected "..tostring(reason))
    assert(R:IsGearUpgrade(link(id))==not not reason)
    GameTooltip.lines={}
    function GameTooltip:GetItem() return "gear",link(id) end
    function GameTooltip:GetOwner() return nil end
    tooltip(GameTooltip)
    if reason then
        assert(GameTooltip.lines[2]:find(R.L.gearUpgrade.." · "..R.L[reason],1,true))
    else
        assert(#GameTooltip.lines==0)
    end
end

-- Exercise every loaded specialization against its actual observed values.
for c in pairs(ns.ForeverClassData) do
    local builds=ns.GetForeverBuilds(c,true)
    for index,b in ipairs(builds) do
        for _,slot in ipairs({1,11,13,16}) do
            local loc=({[1]="INVTYPE_HEAD",[11]="INVTYPE_FINGER",[13]="INVTYPE_TRINKET",[16]="INVTYPE_WEAPONMAINHAND"})[slot]
            local list=setup(c,index,loc)[slot]
            local best,last=list[1],list[#list]
            assert(best[1]>last[1])
            equipment[slot]=link(last[2])
            if slot==11 or slot==13 then equipment[slot+1]=link(list[2][2]) end
            expect(best[2],b.metric=="USAGE" and "upgradeUsage" or
                b.metric=="HPS" and "upgradeHealing" or "upgradeDamage")
            expect(last[2],false)
        end
    end
end
-- Neither saved recommendations nor preview choices may change upgrade scoring.
for c in pairs(ns.ForeverClassData) do
    local builds=ns.GetForeverBuilds(c,true)
    for index,b in ipairs(builds) do
        setup(c,index,"INVTYPE_HEAD")
        for _,key in ipairs({"DPS","USAGE"}) do
            if b[key] then
                QFXGearBriefCharacterDB.foreverMetrics[c..index]=key
                R:InvalidateGearUpgrades()
                assert(ns.ForeverPlayerBuild()==b)
                local list=b.Gear[1]
                equipment[1]=link(list[#list][2])
                expect(list[1][2],b.metric=="USAGE" and "upgradeUsage" or
                    b.metric=="HPS" and "upgradeHealing" or "upgradeDamage")
                QFXGearBriefCharacterDB.foreverMetrics[c..index]=nil
            end
        end
    end
end
local head=setup("HUNTER",1,"INVTYPE_HEAD")[1]
local best,worst=head[1][2],head[#head][2]
levels[99001],levels[99002],levels[99003]=130,214,214
equipment[1]=link(99002)
expect(worst,"upgradeRank")
expect(99001,false)
expect(99003,false)
equipment[1]=link(worst)
R:InvalidateGearUpgrades()
expect(99002,false)
local original=head[1][1]
head[1][1]=head[#head][1]
expect(best,false)
head[1][1]=original
equipment[1]=link(99001)
R:InvalidateGearUpgrades()
expect(99002,"upgradeLevel")
blocked,tooHigh,waiting=99003,worst,best
expect(99003,false)
expect(worst,false)
expect(best,false)
waiting=nil
events:event("ITEM_DATA_LOAD_RESULT",best,true)
expect(best,"upgradeRank")
blocked,tooHigh=nil,nil
local rings=setup("HUNTER",1,"INVTYPE_FINGER")[11]
equipment[12]=link(rings[1][2])
expect(rings[1][2],false)
expect(rings[2][2],"upgradeEmpty")
equipment[11]=link(99002)
R:InvalidateGearUpgrades()
expect(rings[2][2],"upgradeRank")
unique={[rings[1][2]]=true,[rings[2][2]]=true}
R:InvalidateGearUpgrades()
expect(rings[2][2],false)
unique=nil
equipment[11],equipment[12]=link(99004),link(99005)
R:InvalidateGearUpgrades()
expect(rings[1][2],"upgradeRank")
expect(99002,false)
levels[99004],levels[99005]=220,130
events:event("ITEM_DATA_LOAD_RESULT",99004,true)
expect(99002,"upgradeLevel")
local role="TANK"
function UnitGroupRolesAssigned() return role end
function C_SpecializationInfo.GetSpecializationInfo(i) return nil,nil,nil,nil,nil,nil,i==2 and 51 or 0 end
local tank=setup("DRUID",4,"INVTYPE_TRINKET")[13]
QFXGearBriefCharacterDB.foreverSpecDRUID=nil
equipment[13],equipment[14]=link(tank[2][2]),link(tank[3][2])
events:event("PLAYER_ROLES_ASSIGNED")
expect(tank[1][2],"upgradeUsage")
role="DAMAGER"
events:event("GROUP_ROSTER_UPDATE")
assert(ns.ForeverPlayerBuild()==ns.GetForeverBuilds("DRUID",true)[2])
assert(R:GearUpgradeReason(link(tank[1][2]))~="upgradeUsage")
local off=setup("HUNTER",1,"INVTYPE_WEAPONOFFHAND")[17][1][2]
equipment[16]=link(99100)
dual=true
expect(off,false)
equipment[16]=link(99001)
R:InvalidateGearUpgrades()
expect(off,"upgradeEmpty")
dual=false
R:InvalidateGearUpgrades()
expect(off,false)
local ranged=setup("HUNTER",1,"INVTYPE_RANGEDRIGHT")[18][1][2]
expect(ranged,TEST_RANGED and "upgradeEmpty" or false)

-- Actual shared native bag paint path, including classic button enumeration.
setup("HUNTER",1,"INVTYPE_HEAD")
equipment[1]=link(worst)
local current=link(best)
function methods:GetFrameLevel() return self.frameLevel or 0 end
function methods:SetFrameLevel(level) self.frameLevel=level end
function methods:SetBlendMode() end
function methods:SetShown(value) self.shown=value end
local bag=CreateFrame("Frame","ContainerFrame1")
local button=CreateFrame("Button","ContainerFrame1Item1",bag)
function bag:GetName() return "ContainerFrame1" end
function bag:UpdateItems() end
function bag:GetID() return 0 end
button.id=1
if TEST_RANGED then
    function bag:EnumerateValidItems() return ipairs({button}) end
    function button:GetBagID() return 0 end
end
NUM_CONTAINER_FRAMES=1
C_Container={GetContainerNumSlots=function() return 1 end,
    GetContainerItemLink=function(b,s) assert(b==0 and s==1); return current end}
local create=CreateFrame
local layer,arrow
function CreateFrame(kind,name,parent,...)
    local f=create(kind,name,parent,...)
    if parent==button and kind=="Frame" then layer=f
    elseif layer and parent==layer and kind=="Texture" and not arrow then arrow=f end
    return f
end
button:SetFrameLevel(38)
events:event("PLAYER_LOGIN")
tick()
assert(arrow and arrow:GetParent()==layer and layer:GetParent()==button)
assert(arrow.shown and arrow.shadow.shown and layer:GetFrameLevel()>button:GetFrameLevel())
do
    local getSlots,getLink=C_Container.GetContainerNumSlots,C_Container.GetContainerItemLink
    bag:Hide()
    C_Container.GetContainerNumSlots=function() error("closed Forever bag enumerated slots") end
    C_Container.GetContainerItemLink=function() error("closed Forever bag queried items") end
    bag:UpdateItems()
    events:event("BAG_UPDATE_DELAYED")
    tick()
    C_Container.GetContainerNumSlots,C_Container.GetContainerItemLink=getSlots,getLink
    current=link(worst)
    bag:Show()
    bag.scripts.OnShow(bag)
    assert(not arrow.shown and not arrow.shadow.shown, "reopening must read the current Forever slot")
end
current=link(worst)
bag:UpdateItems()
assert(not arrow.shown and not arrow.shadow.shown)
button:SetFrameLevel(60)
current=link(best)
bag:UpdateItems()
assert(arrow.shown and layer:GetFrameLevel()>button:GetFrameLevel())
current=nil
bag:UpdateItems()
assert(not arrow.shown)
current=link(best)
bag:UpdateItems()
setCombat(true)
events:event("PLAYER_REGEN_DISABLED")
assert(not arrow.shown and not R:IsGearUpgrade(current))
setCombat(false)
events:event("PLAYER_REGEN_ENABLED")
tick()
assert(arrow.shown)
do
    local b = CreateFrame("Button",nil,bag)
    b.info = {}
    b:SetFrameLevel(43)
    function b:GetBag() return 0 end
    Bagnon = {ContainerItem={Update=function() end}}
    local createFrame, bLayer, bArrow = CreateFrame
    function CreateFrame(kind,name,parent,...)
        local f = createFrame(kind,name,parent,...)
        if parent == b and kind == "Frame" then bLayer = f
        elseif bLayer and parent == bLayer and kind == "Texture" and not bArrow then bArrow = f end
        return f
    end
    levels[best],levels[worst] = 82,71
    QFXGearBriefDB.EnableItemLevelBag = true
    events:event("ADDON_LOADED","Bagnon")
    tick()
    Bagnon.ContainerItem.Update(b)
    setCombat(true)
    events:event("PLAYER_REGEN_DISABLED")
    b.info.hyperlink = current
    Bagnon.ContainerItem.Update(b)
    events:event("BAG_UPDATE_DELAYED")
    assert(not bLayer and not ns.HasGearLevelText(b))
    setCombat(false)
    events:event("PLAYER_REGEN_ENABLED")
    tick()
    assert(bArrow and bArrow.shown and bArrow.shadow.shown and ns.HasGearLevelText(b))
    assert(bArrow:GetParent()==bLayer and bLayer:GetParent()==b and bLayer:GetFrameLevel()>b:GetFrameLevel())
    setCombat(true)
    events:event("PLAYER_REGEN_DISABLED")
    assert(not bArrow.shown and not ns.HasGearLevelText(b))
    setCombat(false)
    events:event("PLAYER_REGEN_ENABLED")
    tick()
    assert(bArrow.shown and ns.HasGearLevelText(b))
    b.info.hyperlink = link(worst)
    Bagnon.ContainerItem.Update(b)
    assert(not bArrow.shown and ns.HasGearLevelText(b))
    b.info.hyperlink = nil
    Bagnon.ContainerItem.Update(b)
    assert(not ns.HasGearLevelText(b))
    CreateFrame = createFrame
end
do
    local check,calls=R.IsGearUpgrade,0
    function R:IsGearUpgrade(value) calls=calls+1; return check(self,value) end
    events:event("PLAYER_EQUIPMENT_CHANGED",9,true)
    tick()
    assert(calls==0 and arrow.shown,"a wrist change must not rescore headgear")
    for second,first in pairs({[12]=11,[14]=13,[17]=16}) do
        local revision=R:BagGroupRevision(first)
        events:event("PLAYER_EQUIPMENT_CHANGED",second,true)
        assert(R:BagGroupRevision(first)~=revision,"paired slots invalidate together")
    end
    tick()
    assert(calls==0 and arrow.shown,"coalesced pair changes preserve unrelated decisions")
    R.IsGearUpgrade=check
end
equipment[1]=current
events:event("PLAYER_EQUIPMENT_CHANGED",1,true)
tick()
assert(not arrow.shown)
-- With the lists closed, changing the active talent group alone must repaint
-- the same button. Use reversed rankings so this survives new Archon snapshots.
local previous=ns.GetForeverBuilds("HUNTER",true)[2].Gear[1]
ns.GetForeverBuilds("HUNTER",true)[2].Gear[1]={{900,worst},{800,best}}
equipment[1]=link(worst)
QFXGearBriefCharacterDB.foreverHunterSpec=nil
local activeGroup=1
function C_SpecializationInfo.GetActiveSpecGroup() return activeGroup end
function C_SpecializationInfo.GetCombatConfigIDForSpecGroup(index) return index+100 end
C_Traits={
    GetConfigInfo=function() return {treeIDs={501}} end,
    GetGroupDisplayInfoByTreeID=function() return {{groupID=101},{groupID=102},{groupID=103}} end,
    GetGroupCurrencyInfo=function(id) return {{traitNodeGroupID=id,currencyInfos={{spent=11}}}} end,
}
events:event("TRAIT_CONFIG_UPDATED",101)
tick()
tick()
assert(arrow.shown)
expect(best,"upgradeDamage")
activeGroup=2
events:event("ACTIVE_TALENT_GROUP_CHANGED")
tick()
tick()
assert(not arrow.shown)
expect(best,false)
ns.GetForeverBuilds("HUNTER",true)[2].Gear[1]=previous
print("PASS Forever upgrade rules, reasons, bag layers and slot reuse",GetLocale(),TEST_RANGED)
