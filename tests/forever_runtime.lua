local ns, methods, inventory, itemLink, enchantNames, idOf, setCombat = ...
assert(WOW_PROJECT_ID == 18 and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT)
Enum.ItemWeaponSubclass={Bows=2,Guns=3,Crossbow=18}
Enum.ItemClass={Weapon=2}
RANGEDSLOT, STANDARD_TEXT_FONT, SlashCmdList = "Ranged", "stock.ttf", {}
QFXGearBriefDB = {EnableUpgradeProgress=true,EnableGems=true,ShowInspectItemSetSummary=false,
    ShowPluginGreenState=true,ShowColoredItemLevelString=false,EnableSlotText=true}
local rawLink, reads = GetInventoryItemLink, 0
function GetInventoryItemLink(unit,slot)
    reads = reads + 1
    return rawLink(unit,slot)
end
methods.IsVisible = methods.IsShown
function methods:GetID() return self.id end
function methods:GetSize() return 38,38 end
function methods:SetFormattedText(...) self.text = format(...) end
function GameTooltip:IsForbidden() return false end
function GameTooltip:IsOwned() return false end
function UnitExists(unit) return inventory[unit] ~= nil end
function GetInventoryItemID(unit,slot)
    local link = rawLink(unit, slot)
    return link and idOf(link)
end
function GetInventoryItemDurability(id) if id == 18 then return 20, 80 end end
function GetAverageItemLevel() return 65, 53 end
local average, loading = 0, false
C_PaperDollInfo = {GetInspectItemLevel=function() return average end, IsRangedSlotShown=function() return TEST_RANGED end}
function C_Item.GetDetailedItemLevelInfo(link)
    if loading and idOf(link)==104 then return end
    return idOf(link)==105 and 37 or 51,false,45
end
function C_Item.GetItemInfoInstant(link)
    local id=idOf(link)
    if id==102 then return id,nil,nil,"INVTYPE_2HWEAPON",1,2,6 end
    if id==105 then return id,nil,nil,"INVTYPE_WEAPON",1,2,7 end
    return id,nil,nil,"INVTYPE_RANGED",1,2,2
end
local forbiddenCalls = 0
local function forbidden()
    forbiddenCalls = forbiddenCalls + 1
    error("unexpected retail query")
end
C_Item.GetItemUpgradeInfo, C_Item.GetItemGem, C_Item.GetItemGemID = forbidden, forbidden, forbidden
local names, journal = 0, 0
local sets = {[100]=81, [101]=82, [103]=83, [105]=81}
local journalReady = false
local longName = "Vestments of the Ancient Guardians of the Forest"
function C_Item.GetItemSetInfo(id)
    names = names + 1
    if id==84 then return longName end
    if id>=90 then return "Ancient Armor "..id end
    return ({[81]="Valor",[82]="Might",[83]="Wildheart"})[id]
end
function C_LootJournal.GetItemSetItems(id)
    journal = journal + 1
    if id==84 then return {{itemID=0}} end
    if id==81 then return {{itemID=100},{itemID=105},{itemID=105},{itemID=106}} end
    if id==83 then return {{itemID=103},{itemID=107}} end
    if journalReady and id==82 then return {{itemID=101},{itemID=108}} end
end
local originalInfo = C_Item.GetItemInfo
function C_Item.GetItemInfo(link)
    if idOf(link)==102 then return "Main",link,6,51 end
    local id = idOf(link)
    if sets[id] then
        return "Set "..id,link,4,51,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,sets[id]
    end
    return originalInfo(link)
end
local timers = {}
C_Timer = {After=function(_,callback) table.insert(timers, callback) end}
function C_Timer.NewTimer(delay,callback) C_Timer.After(delay,callback); return {} end
local upgradeTooltip
if TEST_RANGED then
    Enum.TooltipDataType={Item=0}
    TooltipDataProcessor={AddTooltipPostCall=function(kind,fn) assert(kind==0); upgradeTooltip=fn end}
else
    function GameTooltip:HookScript(key,fn) assert(key=="OnTooltipSetItem"); upgradeTooltip=fn end
end
local function tick()
    local current = timers
    timers = {}
    for _,f in ipairs(current) do f() end
end
local function buttons(prefix)
    for id,slot in ipairs({"Head","Neck","Shoulder","Shirt","Chest","Waist","Legs","Feet","Wrist","Hands","Finger0","Finger1","Trinket0","Trinket1","Back","MainHand","SecondaryHand","Ranged"}) do
        CreateFrame("Button",prefix..slot.."Slot").id=id
    end
end
buttons("Character")
local globalHook = hooksecurefunc
function hooksecurefunc(object, key, callback)
    if type(object) ~= "table" then return globalHook(object, key) end
    local original = object[key]
    object[key] = function(...)
        original(...)
        callback(...)
    end
end
-- Resolve paired vertical anchors like the native frame, independent of SetSize.
local oldPoint, oldHeight = methods.SetPoint, methods.GetHeight
function methods:SetPoint(point,...)
    if point=="BOTTOMLEFT" then self.bottomAnchor={point,...} end
    oldPoint(self,point,...)
end
function methods:ClearAllPoints() self.bottomAnchor,self.point=nil,nil end
function methods:GetHeight()
    local a,b=self.point,self.bottomAnchor
    if a and a[1]=="TOPLEFT" and b and b[2]==a[2] and b[3]=="BOTTOMRIGHT" then
        return a[2]:GetHeight()*a[2]:GetEffectiveScale()/self:GetEffectiveScale()+a[5]-b[5]
    end
    return oldHeight(self)
end
local function checkBounds(panel,host)
    local a,b=panel.point,panel.bottomAnchor
    assert(a[2]==host and a[3]=="TOPRIGHT" and a[5]==0)
    assert(b and b[2]==host and b[3]=="BOTTOMRIGHT" and b[4]==a[4] and b[5]==0)
    local h=host:GetHeight()*host:GetEffectiveScale()/panel:GetEffectiveScale()
    assert(math.abs(panel:GetHeight()-h)<0.01 and panel.setRows<=2)
    local n=#ns.InspectItems.Slots
    local top=ns.Skin.Pixel(70+panel.setRows*18,panel)
    local pitch=(h-top-10)/n
    for i=1,n do
        local row=panel["item"..i]
        local p=row.point
        assert(row:GetHeight()>=16)
        assert(p[1]=="LEFT" and p[2]==panel and p[3]=="TOPLEFT" and p[4]==panel.item1.point[4])
        assert(-p[5]==ns.Skin.Pixel(top+pitch*(i-0.5),panel))
        if i==n then assert(math.abs(-p[5]+row:GetHeight()/2+10-h)<=1,"equipment rows must fit above the bottom edge") end
    end
end
local measures = 0
function methods:GetRect()
    measures = measures + 1
    return self.x, self.y, self.width, self.height
end
function methods:SetScale(scale) self.scale = scale end
function methods:GetEffectiveScale() return self.scale or 0.8 end
function methods:GetEffectiveAlpha() return self.alpha or 1 end
function methods:SetAlpha(value) self.alpha = value end
local function place(tab, x, y, width, height)
    tab.x, tab.y, tab.width, tab.height = x, y, width, height
    tab:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
end
local function nativeTabs(host, count, width)
    place(host,100,100,400,500)
    local bar = CreateFrame("Frame",nil,host)
    host.ModeTabs = bar
    bar:SetWidth(width)
    bar.Tabs = {}
    for i=1,count do
        local tab=CreateFrame("Frame",nil,bar)
        place(tab,500,550-i*60,width,60)
        bar.Tabs[i]=tab
    end
end
nativeTabs(CharacterFrame,6,64)
local buildRequests = 0
local function loadModule(file)
    if file:find("Recommendation") then
        assert(file=="RecommendationLocale.lua" or file=="RecommendationUpgradeDisplay.lua")
    end
    assert(not file:find("GearData") and file~="ItemLevel.lua")
    assert(loadfile(file))("QFXGearBrief",ns)
    if file=="Forever/BuildLoader.lua" then
        local resolve=ns.GetForeverBuilds
        ns.GetForeverBuilds=function(...)
            buildRequests=buildRequests+1
            return resolve(...)
        end
    end
end
for _, file in ipairs(TEST_TOC) do
    if file:match("%.xml$") then
        for xml in io.lines(file) do
            local script = xml:match('<Script file="([^"]+)"')
            if script then loadModule(file:match("^.*/")..script) end
        end
    elseif file:match("%.lua$") then loadModule(file) end
end
local e = LibStub:GetLibrary("LibEvent.7000")
e:event("ADDON_LOADED","QFXGearBrief")
e:event("VARIABLES_LOADED")
assert(buildRequests==0, "loading modules and the loot index must not expand any class")
do
    local count=0
    for _,raw in pairs(ns.ForeverClassData) do
        assert(type(raw)=="string")
        count=count+1
    end
    assert(count==9 and not ns.GetForeverBuilds("UNKNOWN",false))
    local builds=ns.GetForeverBuilds
    local druid=builds("DRUID",false)
    assert(#druid==4 and not rawget(druid[1],"Gear") and not rawget(druid[4],"Gear"))
    local tank=druid[4]
    assert(tank.Gear[1][1] and tank.metric=="USAGE" and getmetatable(tank)==nil)
    for i=1,3 do assert(not rawget(druid[i],"Gear"),"untouched specs stay packed") end
    local mage=builds("MAGE",false)
    assert(builds("DRUID",false)[4]==tank)
    local hunter=builds("HUNTER",true)
    assert(builds("HUNTER",false)==hunter)
    local rogue=builds("ROGUE",false)
    assert(builds("DRUID",false)==druid and builds("ROGUE",false)==rogue)
    assert(builds("MAGE",false)~=mage, "least recently inspected class was evicted")
    assert(builds("HUNTER",true)==hunter, "inspect rotation must not evict player builds")
end
assert(not ns.Recommendations and ns.GetSetting("EnableUpgradeProgress")==false)
for key, expected in pairs(ns.FixedSettings) do
    local previous = QFXGearBriefDB[key]
    assert(ns.GetSetting(key)==expected and ns.SetSetting(key,not expected)==false, key)
    assert(QFXGearBriefDB[key]==previous and ns.GetSetting(key)==expected, key)
end
assert(QFXGearBriefDB.EnableUpgradeProgress and QFXGearBriefDB.EnableGems)
assert(ns.GearIcons.SlotEnabled("Bag") and ns.GearIcons.LevelEnabled("Bag"))
assert(not ns.GearIcons.SlotEnabled("Bank") and not ns.GearIcons.LevelEnabled("Bank"))
assert(not ns.RouteGearButton({},itemLink(101),4))
local tabs = ns.GetSettingsDefinition().tabs
assert(#tabs==5 and tabs[3].key=="durability" and tabs[4].key=="enchants")
local setToggle
local section = {Check=function(_,label,get,set)
        assert(label and get()~=nil)
        if label==ns.L.ShowInspectItemSetSummary then setToggle=set end
    end,
    Dropdown=function(_,label,get) assert(label and get()~=nil) end}
local page = {NewSection=function() return section end, AddSection=function() end}
for _, tab in ipairs(tabs) do tab.build(page) end
assert(setToggle and ns.GetSetting("ShowInspectItemSetSummary"))
enchantNames[9001]="TestEnchant"
inventory.player[16]=itemLink(102):gsub("item:102:0:","item:102:9001:")
inventory.player[17]=itemLink(105)
inventory.player[18]=itemLink(104)
PaperDollFrame.scripts.OnShow(PaperDollFrame)
tick()
local own=PaperDollFrame.inspectFrame
assert(own.point[2]==CharacterFrame and own.point[3]=="TOPRIGHT" and own.point[4]==70 and own.point[5]==0)
assert(own.itemLevel==53 and own.slotCache[16].row.enchantFrame.currentEnchantText=="TestEnchant")
do
    for slot=15,18 do
        local button=CreateFrame("Button",nil,CharacterFrame)
        button:SetSize(38,38)
        local link=inventory.player[16]
        local state={parent=button,text=button:CreateFontString(),characterSlot=slot,link=link,
            enchantLink=link,enchantUnit="player",enchantName="双手武器－敏捷"}
        ns.StyleLevel(state.text,button,slot,true,false,"PaperDoll")
        local caption=ns.CharacterDetails.Enchant(state,60)
        ns.CharacterDetails.Draw(state,nil,nil,caption,false)
        local line=state.enchantLine
        if slot==15 then
            assert(line.point[1]=="LEFT" and line.point[3]=="RIGHT")
        else
            local above=slot==17
            assert(line.point[1]==(above and "BOTTOM" or "TOP") and line.point[2]==button)
            assert(line.point[3]==(above and "TOP" or "BOTTOM"))
            assert(line.point[4]==0 and line.point[5]==(above and 3 or -3) and line.justifyH=="CENTER")
            assert(line.text=="敏捷" and line.detailTarget.caption==state.enchantName)
            assert(line.width==0 and not line.wordWrap and line.fontSize==12)
            assert(line.flags=="OUTLINE" and line.textColor[2]==1)
            ns.CharacterDetails.Draw(state,nil,nil,"Very long weapon enchant",false)
            assert(line.width==76 and line.fontSize==12)
            ns.CharacterDetails.Draw(state,nil,nil,ns.L.PaperDollNoEnchant,true)
            assert(line.textColor[1]==1 and line.textColor[2]==0 and line.point[5]==(above and 3 or -3))
            assert(line.text==ns.L.PaperDollNoEnchant and line:GetWidth()>=line:GetStringWidth())
            assert(not line.detailTarget:IsShown())
            ns.CharacterDetails.Draw(state,nil,nil,nil)
            assert(not line:IsShown())
        end
    end
end
do
    local blank=itemLink(100)
    for _,slot in ipairs({1,2,3,5,7,8,9,10,15}) do
        local caption,missing=ns.CharacterDetails.Enchant({characterSlot=slot,link=blank},51)
        assert(caption==ns.L.PaperDollNoEnchant and missing,slot)
    end
    for _,slot in ipairs({4,6,11,12,13,14,19}) do
        assert(not ns.CharacterDetails.Enchant({characterSlot=slot,link=blank},51),slot)
    end
    assert(not ns.ForeverEnchantEffect("item:100") and ns.ForeverEnchantEffect("item:100::0")==0)
    local instant=C_Item.GetItemInfoInstant
    function C_Item.GetItemInfoInstant() return 100,nil,nil,"INVTYPE_HOLDABLE",1,4,0 end
    assert(ns.ForeverEnchantSlot(17,blank)=="held")
    function C_Item.GetItemInfoInstant() return 100,nil,nil,"INVTYPE_SHIELD",1,4,6 end
    assert(ns.ForeverEnchantSlot(17,blank)=="shield")
    function C_Item.GetItemInfoInstant() return 100,nil,nil,"INVTYPE_RANGEDRIGHT",1,2,19 end
    assert(not ns.ForeverEnchantSlot(18,blank))
    C_Item.GetItemInfoInstant=instant
    assert(own.slotCache[17].row.enchantFrame.enchantState=="missing")
end
assert((own.slotCache[18]~=nil)==TEST_RANGED)
if TEST_RANGED then
    assert(CharacterRangedSlot.QFXGearBriefDurabilityFrame.text.text=="25%")
    assert(ns.HasGearLevelText(CharacterRangedSlot))
end
assert(own.item15.levelString.text=="51" and own.item16.levelString.text=="37")
assert(not own.green and not own.xicon1 and not own.recommendationData)
assert(not ns.PaperDollSocketInfo(inventory.player[1]))
ns.LevelTrack(inventory.player[1])
assert(ns.InspectItems.Format(inventory.player[1], "Test", 4) == inventory.player[1])
assert(own.setCount==2 and own.setSummary.text:find("53.0",1,true))
assert(own.setLines[1].text:find("Valor",1,true) and own.setLines[1].text:find("(2/3)",1,true))
assert(own.setLines[2].text:find("Might",1,true) and own.setLines[2].text:find("×1",1,true))
assert(own.setRows==1 and names==2 and journal==2)
assert(own.setLines[1].point[5]==own.setLines[2].point[5])
checkBounds(own,CharacterFrame)
local firstLine = own.setLines[1]
assert(#e.events.UNIT_INVENTORY_CHANGED==1 and #e.events.INSPECT_READY==1)
assert(forbiddenCalls==0)
tick()
local slots = TEST_RANGED and 17 or 16
reads=0
inventory.player[17]=nil
e:event("PLAYER_EQUIPMENT_CHANGED",17,false)
e:event("UNIT_INVENTORY_CHANGED","player")
assert(reads==0)
tick()
assert(reads==slots and not ns.HasGearLevelText(CharacterSecondaryHandSlot), "single pass on swap: "..reads)
tick()
assert(reads==slots, "idle rescan")
assert(own.setLines[1]==firstLine and firstLine.text:find("(1/3)",1,true))
assert(names==2 and journal==2, "warm cache")
ns.SetSetting("EnableEnchants",false)
tick()
assert(not own.item15.enchantFrame:IsShown())
assert(not own.slotCache[1].row.enchantFrame:IsShown())
ns.SetSetting("EnableEnchants",true)
tick()
assert(own.item15.enchantFrame:IsShown())
assert(own.slotCache[1].row.enchantFrame:IsShown())
InspectFrame=CreateFrame("Frame")
buttons("Inspect")
nativeTabs(InspectFrame,3,72)
InspectFrame.unit="target"
e:event("ADDON_LOADED","Blizzard_InspectUI")
inventory.target[18]=itemLink(104)
loading=true
e:event("INSPECT_READY","wrong")
tick()
assert(not InspectFrame.inspectFrame)
e:event("INSPECT_READY","target")
tick()
local target=InspectFrame.inspectFrame
assert(target.point[2]==InspectFrame and target.point[3]=="TOPRIGHT" and target.point[4]==78 and target.point[5]==0)
assert(target.slotCache[1].level==51 and not target.itemLevel)
loading,average=false,49
tick()
assert(target.itemLevel==49)
assert(target.setCount==1 and target.setLines[1].text:find("Wildheart",1,true))
assert(not target.setLines[1].text:find("Valor",1,true))
inventory.target[2]=itemLink(101)
e:event("UNIT_INVENTORY_CHANGED","target")
tick()
assert(target.setCount==2 and target.setLines[1].text:find("Might",1,true))
local n,j=names,journal
setToggle(false)
tick()
assert(own.setCount==0 and target.setCount==0 and not firstLine:IsShown())
assert(own.setRows==0 and target.setRows==0)
checkBounds(own,CharacterFrame)
checkBounds(target,InspectFrame)
assert(own.setSummary:IsShown() and target.setSummary:IsShown())
assert(names==n and journal==j)
e:event("VARIABLES_LOADED")
assert(not ns.GetSetting("ShowInspectItemSetSummary"), "user opt-out survives reload")
setToggle(true)
tick()
assert(own.setCount==2 and target.setCount==2 and firstLine:IsShown())
journalReady = true
local oldTime = GetTime
GetTime = function() return oldTime()+2 end
reads=0
e:event("LOOT_JOURNAL_ITEM_UPDATE")
tick()
assert(reads==0 and journal==j+1 and own.setLines[2].text:find("(1/2)",1,true))
assert(target.setLines[1].text:find("(1/2)",1,true))
inventory.target[2]=nil
sets[106]=84
inventory.target[5]=itemLink(106)
e:event("UNIT_INVENTORY_CHANGED","target")
tick()
assert(target.setCount==2 and target.setLines[2].text:find(longName,1,true))
assert(target.setLines[2].text:find("×1",1,true) and target:GetWidth()<target.setLines[2]:GetStringWidth()+30)
assert(not target.setLines[2]:IsShown() and target.setMore:IsShown())
GameTooltip.lines={}
target.setMore.scripts.OnEnter(target.setMore)
assert(#GameTooltip.lines==2 and GameTooltip.lines[2]:find(longName,1,true))
target.setMore.scripts.OnLeave(target.setMore)
checkBounds(target,InspectFrame)
inventory.target[5]=nil
-- Exercise wrapping and the tooltip on both lists, including a return to
-- the original contents while reusing the same labels and button.
local function manySets(unit,host,panel)
    local old=inventory[unit]
    local extra={}
    inventory[unit]=extra
    for i=1,7 do
        sets[106+i]=90+i
        extra[i<4 and i or i+1]=itemLink(106+i)
    end
    e:event("UNIT_INVENTORY_CHANGED",unit)
    tick()
    checkBounds(panel,host)
    assert(panel.setCount==7 and panel.setRows==2 and panel.setMore:IsShown())
    local shown=0
    for i=1,7 do
        local line=panel.setLines[i]
        if line:IsShown() then
            shown=shown+1
            assert(line.point[4]+line.naturalWidth<=panel:GetWidth()-14)
        end
    end
    assert(shown>0 and shown<7)
    assert(panel.setMore.label.text:find("+"..(7-shown),1,true))
    assert(panel.setMore.point[4]+panel.setMore:GetWidth()<=panel:GetWidth()-14)
    GameTooltip.lines={}
    panel.setMore.scripts.OnEnter(panel.setMore)
    assert(#GameTooltip.lines==7)
    for i=1,7 do assert(GameTooltip.lines[i]:find("Ancient Armor "..(90+i),1,true)) end
    panel.setMore.scripts.OnLeave(panel.setMore)
    local cached=panel.setLines[1]
    inventory[unit]=old
    for i=1,7 do sets[106+i]=nil end
    e:event("UNIT_INVENTORY_CHANGED",unit)
    tick()
    assert(not panel.setMore:IsShown() and panel.setLines[1]==cached)
    checkBounds(panel,host)
end
manySets("player",CharacterFrame,own)
manySets("target",InspectFrame,target)
reads=0
e:event("UNIT_INVENTORY_CHANGED","target")
e:event("UNIT_INVENTORY_CHANGED","target")
tick()
assert(reads==slots, "one inspect pass per event burst")
tick()
assert(reads==slots, "no rescan after a settled inspect update")
if TEST_RANGED then assert(target.slotCache[18].level==51 and ns.HasGearLevelText(InspectRangedSlot)) end
tick()
local function layoutCases(host, panel)
    local tabs = host.ModeTabs.Tabs
    local function check(offset)
        tick()
        assert(panel.point[2]==host and panel.point[4]==offset, "expected "..offset.." got "..panel.point[4])
    end
    checkBounds(panel,host)
    local before=reads
    host.height=412
    host.scripts.OnSizeChanged()
    tick()
    checkBounds(panel,host)
    host.height=500
    host.scripts.OnSizeChanged()
    tick()
    checkBounds(panel,host)
    assert(reads==before,"resize must not read inventory")
    for i,t in ipairs(tabs) do place(t,100+i*60,40,60,60) end
    check(6)
    place(tabs[1],40,300,60,60)
    place(tabs[2],440,300,60,60)
    place(tabs[3],1000,300,60,60)
    check(6)
    local w = panel:GetWidth()
    place(tabs[1],510+w,300,20,60)
    place(tabs[2],500,300,40,60)
    check(w+36)
    measures=0
    for i=1,15 do place(tabs[1],490,300,50,60) end
    place(tabs[2],510,200,65,60)
    check(81)
    assert(measures<=#tabs+1, "movement should coalesce")
    measures=0
    tick()
    assert(measures==0, "idle layout")
    tabs[2]:Hide()
    check(46)
    tabs[1]:SetAlpha(0)
    check(6)
    tabs[1]:SetAlpha(1)
    tabs[1]:SetScale(0.4)
    place(tabs[1],1000,600,72,120)
    check(42)
    tabs[1].width=88
    tabs[1].scripts.OnSizeChanged()
    check(50)
    host.width=450
    host.scripts.OnSizeChanged()
    check(6)
    host.width=400
    e:event("UI_SCALE_CHANGED")
    check(50)
    setCombat(true)
    place(tabs[1],120,40,60,60)
    check(50)
    setCombat(false)
    e:event("PLAYER_REGEN_ENABLED")
    check(6)
end
layoutCases(CharacterFrame, own)
layoutCases(InspectFrame, target)
journalReady = true
setCombat(true)
inventory.target[1]=nil
e:event("UNIT_INVENTORY_CHANGED","target")
tick()
assert(target.slotCache[1].level==51)
setCombat(false)
e:event("PLAYER_REGEN_ENABLED")
tick()
assert(target.slotCache[1].level==0)
assert(target.setCount==0 and not target.setLines[1]:IsShown() and target.setRows==0)
checkBounds(target,InspectFrame)
InspectFrame.scripts.OnHide(InspectFrame)
InspectFrame.unit="party1"
inventory.party1={[2]=itemLink(101)}
InspectFrame.scripts.OnShow(InspectFrame)
e:event("INSPECT_READY","target")
tick()
assert(not target:IsShown())
e:event("INSPECT_READY","party1")
tick()
assert(target:IsShown() and target.guid=="party1" and target.slotCache[2].level==51)
assert(not target.slotCache[18] or not target.slotCache[18].link)
-- Hunter build selection uses the live event paths, with a stub only for menu rendering.
local hunter, inspected = {31,0,20}, {0,31,20}
local calls, picks = 0, 0
function UnitClass() return "Hunter","HUNTER" end
C_SpecializationInfo = {GetSpecializationInfo=function(i,inspect,pet,token)
    calls = calls + 1
    assert(not pet and ((inspect and token==InspectFrame.unit) or (not inspect and not token)))
    return 0,nil,nil,nil,nil,nil,(inspect and inspected or hunter)[i]
end}
assert(type(ns.QFXWidgets.EditorDropdown)=="function")
function ns.QFXWidgets:EditorDropdown(parent,opts)
    picks = picks+1
    local button=CreateFrame("Button",nil,parent)
    button.opts=opts
    return button
end
local requests, oldRequest, oldCached = {}, C_Item.RequestLoadItemDataByID, C_Item.IsItemDataCachedByID
C_Item.IsItemDataCachedByID=function() return false end
C_Item.RequestLoadItemDataByID=function(id)
    assert(id>0 and not requests[id], "only one cold request per visible item")
    requests[id]=true
end
local hunterBuilds=ns.GetForeverBuilds("HUNTER",true)
for i=1,3 do
    local build=hunterBuilds[i]
    for _,items in pairs(build.Gear) do
        for i=2,#items do
            local a,b=items[i-1],items[i]
            assert(a[1]>b[1] or (a[1]==b[1] and a[2]<b[2]))
        end
    end
    assert(build.samples>0 and #build.Gear[18]>=10 and #build.Consumable==5)
    assert(build.Enchant[16][1][2]<0 and build.Enchant[1][1][2]>0)
end
PaperDollFrame.scripts.OnShow(PaperDollFrame)
e:event("INSPECT_READY","party1")
tick()
local a,b=own.raidBuild,target.raidBuild
assert(a.detected==1 and b.detected==2 and a.spec==1 and b.spec==2)
assert(target.rowLayout.badgeWidth>0 and own.rowLayout.badgeWidth>0)
assert(target.slotCache[2].row.badgeRanked==false and target.slotCache[1].row.badgeString.text=="")
assert(target.slotCache[2].row.badgeString.text=="[N/R]")
local rankLayout=target.rowLayout
local function checkRankSpacing(frame)
    local layout=frame.rowLayout
    local pixel,scale=ns.Skin.Pixel,frame:GetEffectiveScale()
    local maxWidth=0
    for _,entry in pairs(frame.slotCache) do
        local row=entry.row
        local badge=row.badgeString
        assert(row.width==row.itemString.point[4]+row.itemString:GetWidth())
        local label=row.label.text
        assert(label.justifyH==nil and label.point[1]=="CENTER" and label.point[2]==0 and label.point[3]==0,
            "Forever slot labels stay centered like the retail sidebar")
        assert(ns.ForeverLevelFont==nil)
        assert(row.levelString:GetFont()==row.itemString:GetFont()
            and badge:GetFont()==row.itemString:GetFont(), "Forever rows keep the retail sidebar font")
        for _,text in ipairs({row.levelString,badge,row.itemString}) do
            local p=text.point
            assert(text.justifyH=="LEFT" and p[1]=="LEFT" and p[2]==row and p[3]=="LEFT" and p[5]==0)
        end
        assert(row.levelString.point[4]==layout.levelX and badge.point[4]==layout.badgeX)
        assert(row.itemString.point[4]==layout.nameX)
        if frame.showLevel then
            local level=entry.row.levelString
            assert(level:GetStringWidth()<=layout.levelWidth)
            assert(layout.badgeX==pixel(level.point[4]+layout.levelWidth+3,frame,nil,scale))
        end
        maxWidth=math.max(maxWidth,badge:GetStringWidth())
    end
    assert(layout.badgeWidth>=pixel(maxWidth,frame,"ceil",scale))
    if maxWidth==0 then assert(layout.badgeWidth==0) end
    assert(layout.nameX==pixel(layout.badgeX+layout.badgeWidth+(maxWidth>0 and 4 or 0),frame,nil,scale))
end
checkRankSpacing(target)
checkRankSpacing(own)
do
    local level=target.item1.levelString
    local saved,initial=level:GetText(),target.rowLayout
    local function sameLayout(a,b)
        return a.labelWidth==b.labelWidth and a.levelX==b.levelX and a.badgeX==b.badgeX
            and a.badgeWidth==b.badgeWidth and a.levelWidth==b.levelWidth and a.nameX==b.nameX
    end
    local function measure999()
        local text=level:GetText()
        level:SetText("999")
        local width=ns.Skin.Pixel(level:GetStringWidth(),target,"ceil",target:GetEffectiveScale())
        level:SetText(text)
        return width
    end
    -- Retail reserves three digits for the shared item-level column.
    local minimum=measure999()
    assert(initial.levelWidth==minimum)
    level:SetText("111")
    ns.RelayoutForeverRanks(target)
    assert(target.rowLayout==initial and level:GetText()=="111")
    -- The test renderer has proportional digits: 4 is wider than 0, 8 and 9.
    level:SetText("444")
    ns.RelayoutForeverRanks(target)
    assert(target.rowLayout.levelWidth==math.max(minimum,
        ns.Skin.Pixel(level:GetStringWidth(),target,"ceil",target:GetEffectiveScale())))
    checkRankSpacing(target)
    assert(level.point[4]==initial.levelX and target.item1.badgeString.point[4]==target.rowLayout.badgeX
        and target.item1.itemString.point[4]==target.rowLayout.nameX)
    level:SetText("9999")
    ns.RelayoutForeverRanks(target)
    checkRankSpacing(target)
    assert(target.rowLayout.levelWidth>initial.levelWidth)
    level:SetText(saved)
    ns.RelayoutForeverRanks(target)
    assert(sameLayout(target.rowLayout,initial))
    local path,size,flags=level:GetFont()
    level:SetFont(path,size+1,flags)
    ns.RelayoutForeverRanks(target)
    local current=level:GetFont()
    assert(current==path and select(2,level:GetFont())==size+1)
    level:SetFont(path,size,flags)
    ns.RelayoutForeverRanks(target)
    checkRankSpacing(target)
    assert(sameLayout(target.rowLayout,initial))
end
assert(a.points=="31 / 0 / 20" and b.points=="0 / 31 / 20")
assert(a.entry:IsShown() and b.entry:IsShown() and picks==0 and not a.button and not b.button)
assert(a.entry.point[2]==own and a.entry.point[3]=="BOTTOMRIGHT")
UISpecialFrames={}
function wipe(tbl) for k in pairs(tbl) do tbl[k]=nil end end
function methods:UnregisterEvent() end
function methods:SetFrameStrata() end
function methods:SetClampedToScreen() end
function methods:SetHighlightTexture() end
function methods:SetColorTexture(...) self.fill={...} end
function methods:SetDesaturated(value) self.gray=value end
function C_Item.GetItemCount(_,bank) assert(bank); return 1 end
function methods:GetRight() return 500 end
UIParent:SetSize(1600,900)
function GameTooltip:AddDoubleLine(left,right) self:AddLine(left.." "..right) end
function GameTooltip:SetInventoryItem() end
function GameTooltip:SetHyperlink(link) self.lastLink=link end
local savedInfo=C_Item.GetItemInfo
local uncached,shift,inserted,cold
function C_Item.GetItemInfo(id)
    if type(id)~="number" or id<200 then return savedInfo(id) end
    if cold or id==uncached then return end
    return "Item"..id,itemLink(id),3,nil,nil,nil,nil,nil,nil,1234
end
C_Spell={
    GetSpellName=function(id) return "Spell"..id end,
    GetSpellTexture=function(id) return 3000+id end,
    GetSpellLink=function(id) return "|cff71d5ff|Hspell:"..id.."|h[Spell"..id.."]|h|r" end,
}
function IsShiftKeyDown() return shift end
function ChatEdit_InsertLink(link) inserted=link end
local function press(button) button.scripts.OnClick(button) end
do
    local neck=target.slotCache[2].row
    local mark=neck.enchantFrame
    assert(mark:IsShown() and mark.enchantState=="missing" and mark.tex.vertexColor[2]==.32)
    assert(mark.enchantList==hunterBuilds[2].Enchant[2])
    GameTooltip.lines={}
    mark.scripts.OnEnter(mark)
    local text=table.concat(GameTooltip.lines)
    assert(text:find("Spell1249059") and text:find(format("%.1f%%",mark.enchantList[1][1]),1,true) and not text:find("Item278980"))
    local raidPrefix=({zhCN="20人团本",zhTW="20人團隊"})[GetLocale()] or "20-player raid"
    assert(not text:find(raidPrefix,1,true))
    GameTooltip.lines={}
    neck.scripts.OnEnter(neck)
    text=table.concat(GameTooltip.lines)
    local most=1
    for i,value in ipairs(hunterBuilds[2].USAGE[2]) do
        if value>hunterBuilds[2].USAGE[2][most] then most=i end
    end
    assert(text:find("Item"..hunterBuilds[2].Gear[2][most][2]) and text:find("%%") and not text:find("Spell1249059"))
    local heading=({zhCN="射击 · 推荐装备",zhTW="射擊 · 推薦裝備"})[GetLocale()] or "Marksmanship · Recommended gear"
    assert(text:find(heading,1,true) and not text:find(raidPrefix,1,true))
    local head=own.slotCache[1].row
    local test={}
    test.itemLink="item:100:1510:0"
    test.tex=head.enchantFrame.tex
    ns.UpdateForeverEnchantStar(test,head,own,"armor")
    assert(test.enchantState=="match" and test.currentChoice==11649 and test.tex.vertexColor[2]==1)
    ns.UpdateForeverEnchantStar(head.enchantFrame,head,own,"armor")
    test.itemLink="item:105:2564:0"
    ns.UpdateForeverEnchantStar(test,own.slotCache[16].row,own,"oneHand")
    assert(test.enchantList[1][2]==-23800 and test.enchantState=="match")
    ns.UpdateForeverEnchantStar(head.enchantFrame,head,own,"armor")
    if TEST_RANGED then
        local scope=own.slotCache[18].row.enchantFrame
        assert(scope.enchantState=="missing" and scope.enchantList[1][1]==nil)
        GameTooltip.lines={}
        scope.scripts.OnEnter(scope)
        text=table.concat(GameTooltip.lines)
        assert(text:find("Item10548") and not text:find("%%"))
    end
end
local before,queries=reads,calls
setCombat(true)
press(a.entry)
assert(picks==0)
setCombat(false)
uncached=hunterBuilds[1].Gear[1][1][2]
assert(requests[uncached] and not QFXGearBriefForeverRecommendationPanel,
    "the player's first recommendations should load before creating the panel")
cold=true
local oldIcon,oldInstant=C_Item.GetItemIconByID,C_Item.GetItemInfoInstant
local delayed=hunterBuilds[1].Consumable[1][1][2]
C_Item.GetItemInfoInstant=function(id)
    if id~=delayed then return oldInstant(id) end
end
C_Item.GetItemIconByID=function(id)
    if id==delayed then return end
    if id==uncached then return 134400 end
    return oldIcon(id)
end
press(a.entry)
local win=QFXGearBriefForeverRecommendationPanel
assert(win.owner==own and win:GetWidth()==560 and win:GetHeight()==640 and win.scale==1)
assert(win.menu:GetParent()==win and win.menu.point[1]=="TOPLEFT" and picks==4)
local menu=win.menu.opts
local function usageMatches(build,slot)
    local expected={}
    for i,row in ipairs(build.Gear[slot]) do
        expected[row[2]]=build.metric=="USAGE" and row[1] or build.USAGE[slot][i]
    end
    local list=win.gear[slot].list
    if win.recommendedMetric~="USAGE" or #list~=#build.Gear[slot] then return false end
    for i,row in ipairs(list) do
        if expected[row[2]]~=row[1] or i>1 and list[i-1][1]<row[1] then return false end
    end
    return true
end
assert(usageMatches(hunterBuilds[1],16))
assert(#menu.items()==4 and menu.checked(0))
assert(win.waiting[uncached] and win.gear[1].icon.art==1, "instant lookup replaces a question mark")
for _,button in pairs(win.gear) do
    if button.list then
        assert(requests[button.itemID] and button.icon.art~=134400 and button.icon.art~=nil)
    end
end
for _,row in ipairs(win.ranks) do
    if row.choice then assert(row.icon.art==1000+row.choice[2]) end
end
assert(win.buffs[1].icon.art==134400 and win.iconTimer)
C_Item.GetItemIconByID,C_Item.GetItemInfoInstant=oldIcon,oldInstant
tick()
assert(win.buffs[1].icon.art==1000+delayed and not win.iconTimer,
    "recover a delayed icon without a second click or load event")
for _,buff in ipairs(win.buffs) do
    if buff:IsShown() and buff.list[buff.index] then assert(buff.icon.art~=134400) end
end
cold=false
C_Item.RequestLoadItemDataByID,C_Item.IsItemDataCachedByID=oldRequest,oldCached
local hydrated=uncached
local previousSlot=win.selected
press(win.gear[1])
local expected=({zhCN="黑龙鳞片头盔",zhTW="黑色龍鱗頭盔"})[GetLocale()] or "Black Dragonscale Helm"
assert(win.ranks[1].name.text:find(expected,1,true))
assert(win.ranks[1].icon.art==1000+hydrated and not win.ranks[1].link,
    "instant artwork must not cache an incomplete link")
uncached=nil
win.scripts.OnEvent(win,"ITEM_DATA_LOAD_RESULT",hydrated,true)
tick()
assert(not win.waiting[hydrated] and win.gear[1].icon.art==1234)
assert(win.ranks[1].name.text:find("Item"..hydrated,1,true), "hydrated name replaces fallback")
press(previousSlot)
do
    local b=win.gear[1]
    local count,legacy,bags=C_Item.GetItemCount,GetItemCount,C_Container
    local label=({zhCN="未获取",zhTW="未取得"})[GetLocale()] or "Missing"
    local function refresh()
        win.scripts.OnEvent(win,"BAG_UPDATE_DELAYED")
        tick()
    end
    local saved=own.slotCache[1].link
    own.slotCache[1].link=itemLink(b.list[3][2])
    local inBank=false
    C_Item.GetItemCount=function(id,bank,charges,reagents)
        assert(bank and charges==false and reagents==true)
        return inBank and id==hydrated and 1 or 0
    end
    refresh()
    assert(b.icon.gray and b.state.text==label and b.icon.vertexColor[1]<1)
    assert(b.extra:IsShown() and not b.extra.icon.gray and b.extra.state.text=="TOP3")
    assert(b.icon.art==b.extra.icon.art and b.itemID~=b.extra.itemID)
    inBank=true
    win.scripts.OnEvent(win,"BANKFRAME_OPENED")
    tick()
    assert(not b.icon.gray and b.state.text=="BIS")
    inBank=false
    win.scripts.OnEvent(win,"BANKFRAME_CLOSED")
    tick()
    assert(b.icon.gray and b.state.text==label)
    own.slotCache[1].link=saved
    C_Item.GetItemCount=nil
    GetItemCount=function(id,bank) assert(bank); return id==hydrated and 1 or 0 end
    refresh()
    assert(not b.icon.gray and b.state.text=="BIS" and b.icon.vertexColor[1]==1)
    C_Item.GetItemCount=function() return nil end
    GetItemCount=nil
    local scans,stored=0,nil
    C_Container={GetContainerNumSlots=function(bag) return bag==0 and 1 or 0 end,
        GetContainerItemID=function() scans=scans+1; return stored end}
    refresh()
    assert(scans==1 and b.icon.gray and b.state.text==label)
    stored=hydrated
    refresh()
    assert(scans==2 and not b.icon.gray and b.state.text=="BIS")
    C_Container=nil
    refresh()
    assert(win.waiting[hydrated] and b.state.text~="BIS" and b.state.text~=label)
    C_Item.GetItemCount=function() return 0 end
    win.scripts.OnEvent(win,"ITEM_DATA_LOAD_RESULT",hydrated,true)
    tick()
    assert(not win.waiting[hydrated] and b.icon.gray and b.state.text==label)
    C_Item.GetItemCount,GetItemCount,C_Container=count,legacy,bags
    refresh()
    assert(not b.icon.gray and b.state.text=="BIS")
end
assert((not not win.gear[18])==TEST_RANGED)
do
    local slots,view,pref=win.slotMenu.opts,win.usage.opts,win.recommendMenu.opts
    assert(slots.checked(TEST_RANGED and 18 or 16) and view.checked("DPS") and pref.checked(0))
    assert(#slots.items()>0 and #view.items()==2)
end
if TEST_RANGED then
    press(win.gear[18].star)
    assert(not win.usage:IsShown() and win.fixedMetric.text=="" and win.ranks[1].rate.text=="" and not win.ranks[1].bar:IsShown())
    press(win.gear[18])
    assert(win.usage.text=="DPS" and win.ranks[1].rate.text==tostring(hunterBuilds[1].Gear[18][1][1]) and win.ranks[1].bar:IsShown())
end
assert(win.gear[16].star:IsShown() and win.gear[16].extra:IsShown())
-- In-game enchant IDs, localized fallbacks and drop sources are data-driven.
assert(ns.ForeverData.enchantIDs[27837]==2646 and ns.ForeverData.enchantIDs[1248510]==2618)
assert(ns.ForeverData.enchantIDs[20034]==1900 and ns.ForeverData.enchantIDs[1328948]==8737)
assert(ns.ForeverData.localizedNames[-1248510].zhCN=="附魔双手武器 - 次级敏捷")
assert(ns.ForeverData.sources[278614].enUS=="Amethrax" and ns.ForeverData.sources[11626].zhCN=="审讯官格斯塔恩")
local function spikeSource()
    return GetLocale():sub(1,2)=="zh" and "掉落：深穴 · 阿梅斯拉克斯" or "Drop: The Barrow Deeps · Amethrax"
end
assert(win.gear[16].star.state=="mismatch" and win.gear[16].star.currentText:find("TestEnchant",1,true))
GameTooltip.lines={}
win.gear[16].scripts.OnEnter(win.gear[16])
local gearTip=table.concat(GameTooltip.lines,"\n")
assert(gearTip:find(spikeSource(),1,true))
win.gear[16].scripts.OnLeave(win.gear[16])
local function checkWeapons()
    local last=TEST_RANGED and 18 or 17
    local y=win.gear[16].point[5]
    local firstX=win.gear[16].point[4]
    assert(firstX==(TEST_RANGED and 186 or 222))
    for slot=16,last do
        local w=win.gear[slot]
        assert(w.point[4]==firstX+(slot-16)*72)
        assert(w.point[5]==y and w.extra.point[4]==w.point[4] and w.extra.point[5]==y+48)
        assert(y-44>=-640 and w.extra.point[5]<win.ranks[12].point[5]-win.ranks[12].height)
        if slot<last then assert(win.gear[slot+1].point[4]-w.point[4]>=44+2+22) end
        if w.star:IsShown() then
            assert(w.star.point[1]=="LEFT" and w.star.point[2]==w and w.star.point[3]=="RIGHT")
        end
    end
    local wb=win.weaponBuff
    assert(wb.point[4]==267 and wb.point[5]==-509 and wb.width==26 and wb.height==26)
    assert(wb.point[5]-wb.height<=win.gear[16].extra.point[5])
    assert(wb.point[5]<win.ranks[12].point[5]-win.ranks[12].height)
end
checkWeapons()
assert(#win.buffs==12)
local topKeys={1,5,3,2}
for i,b in ipairs(win.buffs) do
    local col=math.floor((i-1)/3)+1
    assert(b.key==topKeys[col] and b.key~=4 and b.point[4]==14+(col-1)*133 and b.point[5]==-100-((i-1)%3)*42)
    assert(b.width==129 and b.height==40 and b.name:GetWidth()==100 and b.rate:GetWidth()==100)
end
assert(win.buffs[10].point[4]+129<=560)
local wb=win.weaponBuff
local wbCaption=({zhCN="临时附魔",zhTW="暫時附魔"})[GetLocale()] or "Weapon buff"
assert(wb and wb:IsShown() and wb.list==hunterBuilds[1].Consumable[4] and wb.caption==wbCaption)
assert(wb.icon.art==1234 and not wb.icon2:IsShown())
GameTooltip.lines={}
wb.scripts.OnEnter(wb)
assert(#GameTooltip.lines==6 and GameTooltip.lines[1]==wbCaption)
local wbTip=table.concat(GameTooltip.lines,"\n")
assert(wbTip:find("Item20747",1,true) and wbTip:find("Item287980",1,true) and wbTip:find(format("%.1f%%",wb.list[5][1]),1,true))
wb.scripts.OnLeave(wb)
press(wb)
assert(win.ranks[1].choice==hunterBuilds[1].Consumable[4][1])
assert(win.ranks[5].choice==hunterBuilds[1].Consumable[4][5] and not win.ranks[6]:IsShown())
shift=true
press(wb)
assert(inserted==itemLink(hunterBuilds[1].Consumable[4][1][2]))
shift=false
local star=win.gear[16].star
local function linkWithEnchant(id,enchant)
    return (itemLink(id):gsub("item:"..id..":0:","item:"..id..":"..enchant..":"))
end
local savedWeaponLink=own.slotCache[16].link
own.slotCache[16].link=linkWithEnchant(102,2646)
menu.onPick(0)
assert(star.state=="match" and star.current==hunterBuilds[1].Enchant[16][1][2] and star.tex.vertexColor[3]==0.35)
own.slotCache[16].link=itemLink(102)
menu.onPick(0)
assert(star.state=="missing" and star.tex.vertexColor[2]==0.32)
own.slotCache[16].link=nil
menu.onPick(0)
assert(star.state=="unknown")
own.slotCache[16].link=savedWeaponLink
menu.onPick(0)
assert(star.state=="mismatch")
win.recommendMenu.opts.onPick("DPS")
local oldWeapon=own.slotCache[16].link
press(win.gear[16].extra)
own.slotCache[16].link=itemLink(hunterBuilds[1].Gear[16][1][2])
menu.onPick(0)
assert(not win.gear[16].extra:IsShown() and win.gear[16].state.text=="BIS")
assert(win.selected==win.gear[16])
for slot=17,(TEST_RANGED and 18 or 17) do
    local saved=own.slotCache[slot].link
    local list=hunterBuilds[1].Gear[slot]
    own.slotCache[slot].link=itemLink(list[1][2])
    menu.onPick(0)
    assert(not win.gear[slot].extra:IsShown() and win.gear[slot].state.text=="BIS")
    own.slotCache[slot].link=itemLink(list[2][2])
    menu.onPick(0)
    assert(win.gear[slot].extra:IsShown() and win.gear[slot].extra.itemID==list[2][2])
    own.slotCache[slot].link=saved
end
own.slotCache[16].link=nil
menu.onPick(0)
assert(not win.gear[16].extra:IsShown())
checkWeapons()
own.slotCache[16].link=oldWeapon
menu.onPick(0)
assert(win.gear[12].itemID~=win.gear[11].itemID and win.gear[13].itemID~=win.gear[14].itemID)
press(win.gear[17])
assert(win.ranks[4]:IsShown() and not win.ranks[5]:IsShown() and not win.ranks[12]:IsShown())
press(win.gear[1])
assert(#win.ranks==12)
for i=1,12 do
    assert(win.ranks[i]:IsShown() and win.ranks[i].choice==hunterBuilds[1].Gear[1][i])
    assert(win.ranks[i].rate.text==tostring(hunterBuilds[1].Gear[1][i][1]))
end
assert(win.ranks[1].choice==hunterBuilds[1].Gear[1][1])
assert(loadfile("tests/forever_sources_runtime.lua"))(ns, e, win, tick, setCombat)
shift=true
press(win.gear[1])
assert(inserted==itemLink(hydrated))
shift=false
press(win.gear[16].star)
assert(win.ranks[1].choice==hunterBuilds[1].Enchant[16][1])
assert(win.ranks[1].link=="|cff71d5ff|Hspell:27837|h[Spell27837]|h|r")
assert(win.ranks[2].choice[2]==-1248510 and win.ranks[2].link:find("Hspell:1248510",1,true))
local enchantName=({zhCN="附魔双手武器 - 次级敏捷",zhTW="附魔雙手武器 - 次級敏捷"})[GetLocale()] or "Spell1248510"
assert(win.ranks[2].name.text==enchantName)
GameTooltip.lastLink=nil
win.ranks[2].scripts.OnEnter(win.ranks[2])
assert(GameTooltip.lastLink==win.ranks[2].link)
shift=true
press(win.ranks[2])
assert(inserted==win.ranks[2].link)
shift=false
do
    local slots,view,pref=win.slotMenu.opts,win.usage.opts,win.recommendMenu.opts
    menu.onPick(1) -- keep the talent query budget independent of explicit player lookups
    local R=ns.ForeverUpgrades
    local original=R.InvalidateGearUpgrades
    local resets=0
    function R:InvalidateGearUpgrades() resets=resets+1; original(self) end
    slots.onPick(1)
    view.onPick("USAGE")
    local best=win.ranks[1].choice
    local firstTag=best[2]==hunterBuilds[1].Gear[1][1][2] and "[BIS]" or "[TOP1]"
    assert(win.ranks[1].preview and win.ranks[1].name.text:find(firstTag,1,true))
    assert(resets==0 and win.gear[1].list==hunterBuilds[1].Gear[1])
    assert(ns.ForeverPlayerBuild()==hunterBuilds[1] and slots.checked(1))
    pref.onPick("USAGE")
    assert(resets==0 and pref.checked("USAGE") and not win.ranks[1].preview)
    assert(ns.ForeverPlayerBuild()==hunterBuilds[1] and win.gear[1].itemID==best[2])
    local key,icon
    for _,k in ipairs({1,2,3,5,6,7,8,9,10,15,16}) do
        if win.gear[k].itemID~=hunterBuilds[1].Gear[k][1][2] then
            key,icon=k,win.gear[k]
            break
        end
    end
    local slot=own.slotCache[key]
    local oldLink,oldLevel,oldCount=slot.link,slot.level,C_Item.GetItemCount
    local bisID=hunterBuilds[1].Gear[key][1][2]
    slot.link,slot.level=itemLink(icon.itemID),51
    C_Item.GetItemCount=function() return 0 end
    pref.onPick("USAGE")
    assert(not icon.extra:IsShown() and not icon.icon.gray)
    assert(icon.state.text=="TOP1" and slot.row.badgeString.text=="[TOP|cff00e6e61|r]")
    slot.link=itemLink(icon.list[3][2])
    pref.onPick("USAGE")
    assert(icon.icon.gray and icon.extra:IsShown() and not icon.extra.icon.gray)
    assert(icon.icon.art==icon.extra.icon.art and icon.itemID~=icon.extra.itemID)
    assert(icon.state.text==(({zhCN="未获取",zhTW="未取得"})[GetLocale()] or "Missing"))
    assert(icon.extra.state.text==(icon.extra.itemID==bisID and "BIS" or "TOP3"))
    slot.link=itemLink(bisID)
    pref.onPick("USAGE")
    assert(icon.extra:IsShown() and icon.extra.state.text=="BIS")
    assert(icon.icon.gray and slot.row.badgeString.text=="[BIS]")
    GameTooltip.lines={}
    icon.scripts.OnEnter(icon)
    local labels=table.concat(GameTooltip.lines)
    assert(labels:find("[TOP1]",1,true) and labels:find("[BIS]",1,true) and labels:find("DPS",1,true))
    slot.link,slot.level,C_Item.GetItemCount=oldLink,oldLevel,oldCount
    pref.onPick("USAGE")
    assert(icon.state.text=="TOP1" and not icon.icon.gray)
    view.onPick("DPS")
    assert(resets==0 and win.ranks[1].preview and ns.ForeverPlayerBuild().metric=="DPS")
    view.onPick("HPS")
    assert(view.checked("DPS"))
    menu.onPick(2)
    assert(pref.checked(0) and ns.ForeverPlayerBuild()==hunterBuilds[2])
    menu.onPick(1)
    assert(pref.checked("USAGE") and win.gear[1].list[1]==best and ns.ForeverPlayerBuild()==hunterBuilds[1])
    pref.onPick(0)
    assert(ns.ForeverPlayerBuild()==hunterBuilds[1] and not QFXGearBriefCharacterDB.foreverMetrics.HUNTER1)
    R.InvalidateGearUpgrades=original
end
press(win.buffs[1])
assert(win.ranks[1].choice==hunterBuilds[1].Consumable[1][1])
menu.onPick(3)
assert(win.ranks[1].choice==hunterBuilds[3].Consumable[1][1])
assert(ns.ForeverPlayerBuild()==hunterBuilds[3])
assert(wb.list==hunterBuilds[3].Consumable[4] and wb.icon2:IsShown() and wb.icon2.art==1234)
press(b.entry)
checkWeapons()
assert(win.owner==target and menu.checked(0) and usageMatches(hunterBuilds[2],1))
assert(ns.ForeverPlayerBuild()==hunterBuilds[3])
assert(wb.list==hunterBuilds[2].Consumable[4] and not wb.icon2:IsShown())
do
    local head,ring,trinket=target.slotCache[1],target.slotCache[12],target.slotCache[14]
    local oldOwn=own.item1.badgeString.text
    local saved={}
    for _,entry in ipairs({head,ring,trinket}) do
        saved[entry]={entry.link,entry.level}
        entry.level=60
    end
    win.recommendMenu.opts.onPick("DPS")
    head.link=itemLink(278302)
    ring.link=itemLink(hunterBuilds[2].Gear[11][10][2])
    trinket.link=itemLink(hunterBuilds[2].Gear[13][1][2])
    menu.onPick(0)
    assert(head.row.badgeString.text=="[TOP|cff00e6e63|r]")
    assert(ring.row.badgeString.text=="[TOP|cff00e6e610|r]" and ring.row.badgeRanked)
    checkRankSpacing(target)
    assert(target.rowLayout.badgeX==rankLayout.badgeX)
    assert(trinket.row.badgeString.text=="[BIS]")
    assert(trinket.row.badgeString.textColor[1]==0.25 and trinket.row.badgeString.textColor[2]==1
        and trinket.row.badgeString.textColor[3]==0.35, "BIS uses the retail ranked badge color")
    for i=11,12 do
        ring.link=itemLink(hunterBuilds[2].Gear[11][i][2])
        menu.onPick(0)
        assert(ring.row.badgeString.text=="[TOP|cff00e6e6"..i.."|r]" and ring.row.badgeRanked)
        checkRankSpacing(target)
        assert(target.rowLayout.badgeX==rankLayout.badgeX)
    end
    menu.onPick(1)
    win.recommendMenu.opts.onPick("DPS")
    assert(head.row.badgeString.text=="[TOP|cff00e6e63|r]" and own.item1.badgeString.text==oldOwn)
    for entry,old in pairs(saved) do entry.link,entry.level=old[1],old[2] end
end
menu.onPick(1)
assert(target.item1.badgeString.text=="")
checkRankSpacing(target)
assert(target.rowLayout.badgeX==rankLayout.badgeX)
assert(a.spec==3 and b.spec==1 and QFXGearBriefCharacterDB.foreverHunterSpec==3)
assert(target.slotCache[2].row.enchantFrame.enchantList==hunterBuilds[1].Enchant[2])
press(a.entry)
assert(menu.checked(3) and win.owner==own and picks==4)
assert(reads==before and calls==queries)
hunter={25,25,0}
e:event("PLAYER_TALENT_UPDATE")
assert(a.spec==3 and not a.detected and reads==before)
menu.onPick(0)
assert(not a.spec and not QFXGearBriefCharacterDB.foreverHunterSpec and win.prompt:IsShown() and not win.body:IsShown())
for _,entry in pairs(own.slotCache) do assert(entry.row.badgeString.text=="") end
checkRankSpacing(own)
hunter={0,0,0}
e:event("PLAYER_TALENT_UPDATE")
assert(not a.spec)
hunter={12,0,39}
e:event("PLAYER_TALENT_UPDATE")
tick()
assert(a.spec==3 and win.body:IsShown() and not win.prompt:IsShown())
assert(win.talentPoints.text=="12 / 0 / 39" and not win.sampleCount)
assert(win.talentPoints:GetStringWidth()<=win.talentPoints:GetWidth())
local oldSecret=issecretvalue
local hidden={}
function issecretvalue(value) return value==hidden end
hunter={0,hidden,10}
e:event("PLAYER_TALENT_UPDATE")
assert(not a.spec and not a.points)
issecretvalue=oldSecret
hunter={0,nil,10}
e:event("PLAYER_TALENT_UPDATE")
assert(not a.spec)
do
    -- A level 20 hunter has a single combat config with three display groups.
    -- The old API has no usable points, and zero-spend groups can be omitted.
    local savedLevel, savedTraits, savedSpec, savedClassTalents=UnitLevel,C_Traits,C_SpecializationInfo,C_ClassTalents
    local group,reads=1,0
    local function spending(id,n) return {traitNodeGroupID=id,currencyInfos={{spent=n}}} end
    local rows={spending(90,11)}
    UnitLevel=function() return 20 end
    C_SpecializationInfo={
        GetActiveSpecGroup=function() return group end,
        GetCombatConfigIDForSpecGroup=function(index) return index+500 end,
        GetSpecializationInfo=function(i,inspect,...) if inspect then return savedSpec.GetSpecializationInfo(i,inspect,...) end end
    }
    C_Traits={
        GetConfigInfo=function(id) assert(id==500+group); return {treeIDs={800}} end,
        GetGroupDisplayInfoByTreeID=function(id)
            assert(id==800)
            return {{groupID=90},{groupID=20},{groupID=10}}
        end,
        GetGroupCurrencyInfo=function(id,ids)
            assert(id==500+group and table.concat(ids,",")=="90,20,10")
            reads=reads+1
            return rows
        end,
    }
    menu.onPick(2)
    menu.onPick(0)
    assert(a.spec==1 and a.detected==1 and a.points=="11 / 0 / 0" and not a.manual)
    assert(win.menu.text==menu.items()[1].label.." · "..a.labels[1])
    assert(win.body:IsShown() and usageMatches(hunterBuilds[1],1))
    assert(ns.ForeverPlayerBuild()==hunterBuilds[1])
    local prev=reads
    group=2
    rows={spending(10,1),spending(90,2),spending(20,8)}
    e:event("ACTIVE_TALENT_GROUP_CHANGED")
    e:event("TRAIT_CONFIG_UPDATED",502)
    e:event("TRAIT_TREE_CURRENCY_INFO_UPDATED",502,800)
    tick()
    tick()
    assert(reads==prev+1 and a.spec==2 and a.points=="2 / 8 / 1")
    assert(usageMatches(hunterBuilds[2],1))
    menu.onPick(3)
    rows={spending(90,11)}
    e:event("TRAIT_CONFIG_UPDATED",502)
    tick()
    assert(a.detected==1 and a.spec==3 and ns.ForeverPlayerBuild()==hunterBuilds[3])
    rows={}
    menu.onPick(0)
    assert(not a.spec and a.points=="0 / 0 / 0")
    assert(win.talentPoints.text=="0 / 0 / 0")
    rows={spending(90,5),spending(10,5)}
    menu.onPick(0)
    assert(not a.spec and a.points=="5 / 0 / 5")
    rows=nil
    menu.onPick(0)
    assert(not a.spec and not a.points)
    press(a.entry)
    rows={spending(90,11)}
    C_SpecializationInfo.GetCombatConfigIDForSpecGroup=nil
    C_ClassTalents={GetActiveConfigID=function() return 502 end}
    press(a.entry)
    assert(a.spec==1 and a.points=="11 / 0 / 0" and win.body:IsShown())
    assert(b.detected==2 and b.spec==1 and b.points=="0 / 31 / 20")
    UnitLevel,C_Traits,C_SpecializationInfo,C_ClassTalents=savedLevel,savedTraits,savedSpec,savedClassTalents
end
menu.onPick(2)
win.recommendMenu.opts.onPick("DPS")
local ring=hunterBuilds[2].Gear[11]
local old11,old12=own.slotCache[11].link,own.slotCache[12].link
own.slotCache[11].link,own.slotCache[12].link=itemLink(ring[2][2]),itemLink(ring[1][2])
menu.onPick(2)
assert(win.gear[11].itemID==ring[2][2] and not win.gear[11].extra:IsShown() and not win.gear[12].extra:IsShown())
own.slotCache[11].link,own.slotCache[12].link=old11,old12
do
    local left,right=own.slotCache[13],own.slotCache[14]
    local a,b=left.link,right.link
    local pair=hunterBuilds[2].Gear[13]
    for i=1,2 do
        left.link,right.link=itemLink(pair[i][2]),itemLink(pair[3-i][2])
        menu.onPick(2)
        assert(win.gear[13].itemID==pair[i][2] and win.gear[14].itemID==pair[3-i][2])
        assert(not win.gear[13].extra:IsShown() and not win.gear[14].extra:IsShown())
    end
    left.link,right.link=a,b
    menu.onPick(2)
end
press(b.entry)
PaperDollFrame.scripts.OnShow(PaperDollFrame)
InspectFrame.unit="target"
e:event("INSPECT_READY","target")
tick()
assert(not win:IsShown() and a.spec==2 and a.manual==2 and not b.manual and b.spec==2 and picks==4)
checkBounds(own,CharacterFrame)
checkBounds(target,InspectFrame)
GameTooltip.lines={}
local row=own.slotCache[16].row
shift=true
row.scripts.OnEnter(row)
local lines=table.concat(GameTooltip.lines)
assert(lines:find("Item") and not lines:find("Spell") and lines:find(hunterBuilds[2].Gear[16][1][1].." DPS",1,true) and lines:find("[BIS]",1,true) and not lines:find("%%"))
assert(lines:find(spikeSource(),1,true))
assert(select(2,lines:gsub(" %d+ DPS",""))==#hunterBuilds[2].Gear[16])
GameTooltip.lines={}
shift=false
row.scripts.OnEnter(row)
assert(select(2,table.concat(GameTooltip.lines):gsub(" %d+ DPS",""))==3)
press(b.entry)
assert(win.owner==target and usageMatches(hunterBuilds[2],1))
press(b.entry)
assert(not win:IsShown() and not win.owner)
do
    local savedConstants,savedTraits,savedSpec=Constants,C_Traits,C_SpecializationInfo
    local reads,playerReads,tabReads,rows,tabPoints=0,0,0,nil,nil
    local function spent(id,n) return {traitNodeGroupID=id,currencyInfos={{spent=n}}} end
    Constants={TraitConsts={INSPECT_TRAIT_CONFIG_ID=-12}}
    C_SpecializationInfo={
        GetActiveSpecGroup=function() playerReads=playerReads+1; return 1 end,
        GetSpecializationInfo=function(i,inspect,pet,token)
            tabReads=tabReads+1
            assert(inspect and pet==false and token~=nil)
            return 0,nil,nil,nil,nil,nil,tabPoints and tabPoints[i]
        end,
    }
    C_Traits={
        GetConfigInfo=function(id)
            assert(id==-12)
            reads=reads+1
            return {treeIDs={700}}
        end,
        GetGroupDisplayInfoByTreeID=function(tree)
            assert(tree==700)
            return {{groupID=8},{groupID=6},{groupID=2}}
        end,
        GetGroupCurrencyInfo=function(id,ids)
            assert(id==-12 and table.concat(ids,",")=="8,6,2")
            return rows
        end,
    }
    rows={spent(8,11)}
    e:event("INSPECT_READY","target")
    assert(reads==1)
    -- A different inspect request can replace the shared config before the next frame.
    rows[1].currencyInfos[1].spent=0
    rows={spent(2,20)}
    e:event("INSPECT_READY","party1")
    tick()
    assert(reads==1 and b.spec==1 and b.points=="11 / 0 / 0")
    press(b.entry)
    assert(win.owner==target and usageMatches(hunterBuilds[1],1))
    assert(win.menu.text==menu.items()[1].label.." · "..b.labels[1])
    menu.onPick(2)
    rows={spent(2,9),spent(8,2)}
    e:event("INSPECT_READY","target")
    tick()
    assert(b.manual==2 and b.spec==2 and b.detected==3 and b.points=="2 / 0 / 9")
    menu.onPick(0)
    assert(b.spec==3 and usageMatches(hunterBuilds[3],1))
    assert(a.spec==2 and QFXGearBriefCharacterDB.foreverHunterSpec==2 and ns.ForeverPlayerBuild()==hunterBuilds[2])
    menu.onPick(1)
    InspectFrame.unit="party1"
    rows=nil
    e:event("INSPECT_READY","party1")
    tick()
    assert(not b.manual and not b.detected and not b.spec and not b.points and not win:IsShown())
    assert(not target.slotCache[2].row.badgeRanked)
    rows={spent(8,5),spent(6,5)}
    e:event("INSPECT_READY","party1")
    tick()
    assert(not b.spec and b.points=="5 / 5 / 0")
    -- A combat-delayed redraw must use the snapshot for the last matching GUID.
    setCombat(true)
    InspectFrame.unit="target"
    rows={spent(6,7)}
    e:event("INSPECT_READY","target")
    tick()
    rows={spent(8,11)}
    e:event("INSPECT_READY","party1")
    setCombat(false)
    e:event("PLAYER_REGEN_ENABLED")
    tick()
    assert(b.guid=="target" and b.spec==2 and b.points=="0 / 7 / 0")
    assert(playerReads==0 and reads==5)
    -- Missing group data falls through to the specialization tabs.
    local fallbackReads=tabReads
    rows=nil
    tabPoints={2,0,9}
    e:event("INSPECT_READY","target")
    tick()
    assert(tabReads==fallbackReads+3 and b.detected==3 and b.spec==3 and b.points=="2 / 0 / 9")
    -- A trait-currency error also falls through to the specialization tabs.
    fallbackReads=tabReads
    C_Traits.GetGroupCurrencyInfo=function() error("trait currency unavailable") end
    tabPoints={0,9,2}
    e:event("INSPECT_READY","target")
    tick()
    assert(tabReads==fallbackReads+3 and b.detected==2 and b.spec==2 and b.points=="0 / 9 / 2")
    -- Without an inspect configID the tab reader is called once, not twice.
    fallbackReads=tabReads
    local configReads=reads
    Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID=nil
    local points=ns.ForeverInspectPoints("target")
    assert(points and table.concat(points,",")=="0,9,2")
    assert(tabReads==fallbackReads+3 and reads==configReads)
    Constants,C_Traits,C_SpecializationInfo=savedConstants,savedTraits,savedSpec
end
press(b.entry)
C_Item.GetItemInfo=savedInfo
function UnitClass() return "Warrior","WARRIOR" end
InspectFrame.unit="party1"
e:event("INSPECT_READY","party1")
tick()
assert(b.enabled and b.entry:IsShown() and not win:IsShown())
do
    local n,gears,heals=0,0,0
    local recent, previous
    local released=setmetatable({}, {__mode="v"})
    for class in pairs(ns.ForeverClassData) do
        local builds=ns.GetForeverBuilds(class,false)
        if class=="HUNTER" then
            assert(builds==hunterBuilds, "same-class inspection shares player data")
        else
            previous,recent=recent,class
            released[class]=builds[1]
        end
        function UnitClass(unit)
            if unit=="player" then return "Hunter","HUNTER" end
            return class,class
        end
        ns.UpdateRaidBuild(target,{newSession=true})
        press(b.entry)
        assert(#menu.items()==#builds+1 and b.class==class)
        if b.spec then assert(win.slotMenu.opts.checked(class=="HUNTER" and TEST_RANGED and 18 or 16)) end
        for index,build in ipairs(builds) do
            n=n+1
            menu.onPick(index)
            local heal=(class=="DRUID" or class=="SHAMAN") and index==3 or class=="PRIEST" and index<=2 or class=="PALADIN" and index==1
            if heal then heals=heals+1 end
            local tank=(class=="DRUID" and index==4) or (class=="PALADIN" and index==2) or (class=="WARRIOR" and index==3)
            assert(build.metric==(tank and "USAGE" or heal and "HPS" or "DPS"))
            local label=({zhCN="使用率",zhTW="使用率"})[GetLocale()] or "Usage"
            local shownMetric=tank and label or build.metric
            local slots,view,pref=win.slotMenu.opts,win.usage.opts,win.recommendMenu.opts
            assert(#view.items()==(heal and 3 or 2) and #pref.items()==#view.items()+1)
            assert(view.checked(build.metric) and pref.checked(0) and pref.items()[1].label:find(label,1,true))
            local player=ns.ForeverPlayerBuild()
            for _,item in ipairs(slots.items()) do
                local slot=item.key
                assert(slot~=12 and slot~=14 and build.Gear[slot] and win.gear[slot])
                slots.onPick(slot)
                for _,option in ipairs(view.items()) do
                    local key=option.key
                    view.onPick(key)
                    assert(slots.checked(slot) and view.checked(key))
                    assert(usageMatches(build,slot))
                    local values={}
                    for i,row in ipairs(build.Gear[slot]) do
                        values[row[2]]=key==build.metric and row[1] or build[key][slot][i]
                    end
                    for i=1,#build.Gear[slot] do
                        local row=win.ranks[i].choice
                        assert(row[1]==values[row[2]])
                        local name=win.ranks[i].name.text
                        local bis=row[2]==build.Gear[slot][1][2]
                        assert((not not name:find("[BIS]",1,true))==bis)
                        if not bis or i~=1 then assert(name:find("[TOP"..i.."]",1,true)) end
                        local prior=i>1 and win.ranks[i-1].choice
                        assert(not prior or prior[1]>row[1] or prior[1]==row[1] and prior[2]<row[2])
                    end
                end
            end
            view.onPick(build.metric)
            pref.onPick(tank and "DPS" or "USAGE")
            assert(win.gear[1].list~=build.Gear[1] and ns.ForeverPlayerBuild()==player)
            local head=win.gear[1]
            local original=build.Gear[1][1][2]
            assert(head.state.text==(head.itemID==original and "BIS" or "TOP1"))
            local oldHead=target.slotCache[1].link
            for _,option in ipairs(view.items()) do
                pref.onPick(option.key)
                target.slotCache[1].link=itemLink(head.itemID)
                pref.onPick(option.key)
                assert(not head.extra:IsShown() and not head.icon.gray)
                assert(head.state.text==(head.itemID==original and "BIS" or "TOP1"))
            end
            target.slotCache[1].link=oldHead
            pref.onPick(0)
            for slot=13,14 do
                press(win.gear[slot])
                local value=build.Gear[13][1][1]
                assert(win.usage.text==(tank and label or build.metric))
                assert(win.ranks[1].rate.text==(tank and format("%.1f%%",value) or tostring(value)))
                if tank then
                    assert(value>0 and value<=100)
                    GameTooltip.lines={}
                    local row=target.slotCache[slot].row
                    row.scripts.OnEnter(row)
                    local body=table.concat(GameTooltip.lines)
                    assert(body:find(label,1,true) and body:find(format("%.1f%%",value),1,true))
                end
            end
            assert(win.updated.text==build.date and win.gear[17]:IsShown()==(build.Gear[17]~=nil))
            assert(win.talentPoints.text==(b.points or "—"))
            assert(win.talentPoints:GetStringWidth()<=win.talentPoints:GetWidth())
            press(win.gear[1])
            assert(win.usage.text==shownMetric and win.ranks[1].choice==build.Gear[1][1])
            GameTooltip.lines={}
            target.slotCache[2].row.scripts.OnEnter(target.slotCache[2].row)
            local text=table.concat(GameTooltip.lines)
            assert(text:find(format("%.1f%%",win.gear[2].list[1][1]),1,true) and text:find(shownMetric) and not text:find("P95"))
            for slot,list in pairs(build.Gear) do
                if tank and win.gear[slot] then
                    press(win.gear[slot])
                    assert(win.usage.text==label and win.ranks[1].rate.text==format("%.1f%%",list[1][1]))
                end
                gears=gears+#list
                assert(#list>=1 and #list<=12)
                for i,row in ipairs(list) do
                    assert(ns.ForeverSourceCandidates[row[2]])
                    assert(i==1 or list[i-1][1]>row[1] or list[i-1][1]==row[1] and list[i-1][2]<row[2])
                end
            end
            for _,list in pairs(build.Enchant) do
                for _,row in ipairs(list) do
                    assert(ns.ForeverData.itemEnchantIDs[row[2]] or ns.ForeverData.enchantIDs[-row[2]])
                end
            end
        end
        press(b.entry)
    end
    local packedRows=0
    for _,raw in pairs(ns.ForeverClassData) do
        for row in raw:gmatch("\nGear %d+ ([^\n]+)") do
            for _ in row:gmatch("%S+") do packedRows=packedRows+1 end
        end
    end
    assert(n==28 and heals==5 and gears==packedRows, "all packed gear rows must be decoded")
    assert(ns.GetForeverBuilds("HUNTER",true)==hunterBuilds)
    collectgarbage("collect")
    collectgarbage("collect")
    assert(released[recent] and released[previous], "keep the last two inspected classes")
    for class in pairs(released) do
        assert(class==recent or class==previous, "ranking cache retained old inspect class "..class)
    end
    local oldRole=UnitGroupRolesAssigned
    function UnitClass() return "Druid","DRUID" end
    function UnitGroupRolesAssigned() return "TANK" end
    e:event("INSPECT_READY",InspectFrame.unit)
    tick()
    assert(b.spec==4 and b.builds[b.spec].metric=="USAGE")
    function UnitGroupRolesAssigned() return "DAMAGER" end
    e:event("INSPECT_READY",InspectFrame.unit)
    tick()
    assert(b.spec==2)
    UnitGroupRolesAssigned=oldRole
    function UnitClass() return "Paladin","PALADIN" end
    ns.UpdateRaidBuild(target,{newSession=true})
    b.spec=1
    local mark={itemLink=itemLink(100),tex=CreateFrame("Frame"):CreateTexture()}
    ns.UpdateForeverEnchantStar(mark,{index=17},target,"held")
    assert(#mark.enchantList==1 and mark.enchantList[1][2]==-1219579)
    ns.UpdateForeverEnchantStar(mark,{index=17},target,"shield")
    assert(#mark.enchantList==4 and mark.enchantList[1][2]==-1220623)
end
ns.SetSetting("EnableGearLists",false)
tick()
assert(not target:IsShown() and not own:IsShown())
tick()
measures=0
place(CharacterFrame.ModeTabs.Tabs[1],500,200,40,40)
place(InspectFrame.ModeTabs.Tabs[1],500,200,40,40)
tick()
assert(measures==0, "hidden lists do not measure tabs")
reads=0
ns.SetSetting("EnableItemLevelInspect",false)
tick()
assert(not ns.HasGearLevelText(InspectNeckSlot) and not target:IsShown())
ns.SetSetting("EnableItemLevelInspect",true)
tick()
assert(ns.HasGearLevelText(InspectNeckSlot) and not target:IsShown())
assert(loadfile("tests/forever_upgrades_runtime.lua"))(ns,methods,itemLink,idOf,setCombat,tick,upgradeTooltip)
assert(forbiddenCalls==0)
print("PASS Forever",GetLocale(),#ns.InspectItems.Slots,"swap reads",slots)
