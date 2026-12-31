-- Lua 5.1 contract tests. Test fixtures never enter the game database or release.
local locale, skin = ...
function GetLocale() return locale end
local combat=false
function InCombatLockdown() return combat end
local secret={}
function issecretvalue(v) return v==secret end
local created=0
local frames={}
local methods={}
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width or 560 end
function methods:GetHeight() return self.height or 600 end
function methods:GetRight() return 700 end
function methods:GetParent() return self.parent end
function methods:SetText(t) assert(t~=nil);self.text=t end
function methods:GetText() return self.text end
function methods:SetTexture(t) self.texture=t end
function methods:SetTextColor(...) self.color={...} end
function methods:SetColorTexture(...) self.color={...} end
function methods:SetPoint(...) self.anchor={...} end
function methods:SetShown(shown) if shown then self:Show() else self:Hide() end end
function methods:SetMaxLetters(n) self.maxLetters=n end
function methods:SetCursorPosition(n) self.cursorPosition=n end
function methods:HasFocus() return self.focused end
function methods:SetFocus()
    self.focused=true
    self.scripts.OnEditFocusGained(self)
end
function methods:ClearFocus()
    if not self.focused then return end
    self.focused=false
    self.scripts.OnEditFocusLost(self)
end
function methods:SetScript(key,fn) self.scripts[key]=fn end
function methods:HookScript(key,fn)
    local old=self.scripts[key]
    self.scripts[key]=function(...) if old then old(...) end;fn(...) end
end
function methods:RegisterEvent(e) self.events[e]=true end
function methods:IsShown() return self.shown and (not self.parent or self.parent:IsShown()) end
function methods:Show() local was=self.shown;self.shown=true;if not was and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local was=self.shown;self.shown=false;if was and self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsForbidden() return false end
function methods:CreateFontString() return setmetatable({scripts={},events={},shown=true},{__index=methods}) end
function methods:CreateTexture() return self:CreateFontString() end
for _,key in ipairs({"SetFontObject","SetAutoFocus","SetNumeric","SetTextInsets","HighlightText","ClearAllPoints","SetScale","SetTexCoord","SetClampedToScreen","SetFrameStrata","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetJustifyH","SetJustifyV","SetEnabled","LockHighlight","UnlockHighlight","EnableMouseWheel","EnableMouse","SetNormalTexture","SetHighlightTexture","SetDesaturated","SetAllPoints","SetVertexColor","SetDrawLayer","SetShadowOffset","SetAtlas"}) do methods[key]=function() end end
function CreateFrame(kind,name,parent,template)
    created=created+1
    local f=setmetatable({parent=parent,scripts={},events={},shown=true},{__index=methods})
    frames[#frames+1]=f
    if name then _G[name]=f end
    return f
end
UIParent=CreateFrame("Frame");UIParent:SetSize(1920,1080)
UISpecialFrames={}
GameTooltip=setmetatable({lines={}},{__index=function(t,k)
    if k=="AddLine" or k=="AddDoubleLine" then return function(self,...) self.lines[#self.lines+1]={...} end end
    return function() end
end})
local tasks={}
C_Timer={NewTimer=function(_,fn)
    local timer={fn=fn};function timer:Cancel() self.cancelled=true end
    tasks[#tasks+1]=timer;return timer
end}
local function tick() local queue=tasks;tasks={};for _,t in ipairs(queue) do if not t.cancelled then t.fn() end end end
local event={listeners={}}
function event:attachTrigger(name,fn) self.listeners[name]=fn end
LibStub={GetLibrary=function() return event end}
local function trigger(name,...) event.listeners[name](nil,...) end
HEADSLOT="Head";NECKSLOT="Neck";SHOULDERSLOT="Shoulder";CHESTSLOT="Chest";WAISTSLOT="Waist";LEGSSLOT="Legs";FEETSLOT="Feet";WRISTSLOT="Wrist";HANDSSLOT="Hands";FINGER0SLOT="Ring 1";FINGER1SLOT="Ring 2";TRINKET0SLOT="Trinket 1";TRINKET1SLOT="Trinket 2";BACKSLOT="Back";MAINHANDSLOT="Main hand";SECONDARYHANDSLOT="Off-hand"
function time() return 100 end
C_SpecializationInfo={GetSpecialization=function() return 1 end,GetSpecializationInfo=function() return 71,"Arms",nil,123 end,GetInspectSpecialization=function() return 71 end}
function GetSpecializationInfoByID() return 71,"Arms",nil,123 end
function UnitClass() return "Warrior","WARRIOR",1 end
CLASS_ICON_TCOORDS={WARRIOR={0,0.25,0,0.25}}
local loaded=true
local requests=0
local link="|Hitem:100:8017:0:0:0:0:0:0:80:71:0:16:1:900|h[Test]|h"
C_Item={GetItemInfo=function(id) if loaded then return "Localized item",link,4,300,nil,nil,nil,nil,nil,123 end end,
    RequestLoadItemDataByID=function() requests=requests+1 end,
    GetItemCount=function() return 1 end}
C_TradeSkillUI={GetItemCraftedQualityByItemInfo=function() return 3 end,
    GetItemCraftedQualityInfo=function() return {quality=3,icon="Professions-ChatIcon-Quality-Tier3"} end}
function IsPlayerSpell() return true end
CR_CRIT_MELEE=1;CR_HASTE_MELEE=2;CR_MASTERY=3;CR_VERSATILITY_DAMAGE_DONE=4
function GetCombatRating() return 100 end
function GetInventoryItemLink() return nil end
function IsShiftKeyDown() return true end
local inserted=0
function ChatEdit_InsertLink() inserted=inserted+1 end
local ns={}
for _,lang in ipairs({"enUS","zhTW","zhCN","ruRU"}) do
    assert(loadfile("locales/"..lang..".lua"))("QFXGearBrief",ns)
end
assert(ns.L.Other and ns.L.ShowInspectItemSetSummary and ns.L.LoadingGemInfo)
if locale=="zhCN" then assert(ns.L.Other=="其他界面")
elseif locale=="zhTW" then assert(ns.L.Other=="其他介面")
elseif locale=="ruRU" then assert(ns.L.Other=="Прочие окна")
else assert(ns.L.Other=="Other frames") end
local skinnedButtons=0
if skin then EllesmereUI={RegisterSkin=function(_,fn) fn({Shell=function() end,Inset=function() end,Panel=function() end,CloseButton=function() end,Font=function() end,OnLooksChanged=function() end,Button=function() skinnedButtons=skinnedButtons+1 end,SquareIcon=function() end}) end} end
assert(loadfile("EllesmereSkin.lua"))("QFXGearBrief",ns)
for _,file in ipairs({"Locale","Compat","Core","Stats","Sources","Gear","Consumables","Panel","PanelRefresh"}) do assert(loadfile("Recommendation"..file..".lua"))("QFXGearBrief",ns) end
local R=ns.Recommendations
local function topLabel(rank)
    return ("TOP|cff00e6e6%d|r"):format(rank)
end
assert(R.C.Number(secret)==nil)
local originalInventoryLink=GetInventoryItemLink
GetInventoryItemLink=function() return link end
assert(R.C.EquippedID(1)==100 and R.C.EquippedEnchantID(1)==8017)
assert(R.C.EnchantID(link)==8017)
assert(R.C.EnchantID("|cffa335ee|Hitem:100|h[Test]|h|r")==0,
    "Links without an enchant field are treated as unenchanted")
assert(R.C.EnchantID(nil)==nil and R.C.EnchantID(secret)==nil)
assert(R:EnchantState({enchantID=8017},0)=="missing")
assert(R:EnchantState({enchantID=8017},nil)=="unknown")
assert(R:EnchantState({enchantID=8017},secret)=="unknown")
assert(R:EnchantState({enchantID=8017},8017)=="match")
assert(R:EnchantState({enchantID=8017},8020)=="mismatch")
local red,green,blue=R:EnchantColor("missing")
assert(red==1 and green==0.3 and blue==0.3,"Missing enchant uses red")
red,green,blue=R:EnchantColor("mismatch")
assert(red==1 and green==0.85 and blue==0.2,"Mismatched enchant uses yellow")
red,green,blue=R:EnchantColor("match")
assert(red==0.25 and green==1 and blue==0.35,"Matching enchant keeps green")
for _,cache in ipairs({{[1]={}}, {}}) do
    assert(R.C.EquippedID(1,cache)==nil and R.C.EquippedEnchantID(1,cache)==nil,
        "target empty or missing snapshot entries never fall back to player equipment")
end
assert(R.C.EquippedID(1,{[1]={link=secret}})==nil and R.C.EquippedEnchantID(1,{[1]={link=secret}})==nil)
GetInventoryItemLink=originalInventoryLink
local originalSpecInfo=GetSpecializationInfoByID
GetSpecializationInfoByID=function() return 71,secret,nil,secret end
local safeSpec,safeSpecName,safeSpecIcon=R.C.Spec("target")
assert(safeSpec==71 and safeSpecName==nil and safeSpecIcon==nil,"restricted specialization display values are filtered")
GetSpecializationInfoByID=originalSpecInfo
C_Spell={GetSpellInfo=function(id)
    if id==1279599 then return {name="Localized trait name"} end
    if id==1286970 then return {name="Scraped effect spell"} end
end}
assert(R.C.OmniumName(1286970,"Scraped rune")=="Localized trait name")
C_Spell=nil
assert(R:ItemLabel(100,"Scraped English name")=="Localized item")
local tooltipLink
GameTooltip.SetHyperlink=function(_,value) tooltipLink=value end
R:GearTooltip({choices={{itemID=100}},slotName="Head"})
assert(tooltipLink==link,"Gear tooltip must receive the actual localized item link")
local owner=CreateFrame("Frame",nil,UIParent);owner.unit="player";owner.slotCache={[1]={link=link}}
owner.statsFrame=CreateFrame("Frame",nil,owner)
trigger("INSPECT_FRAME_CREATED",owner)
local count=created
trigger("INSPECT_FRAME_CREATED",owner)
assert(created==count,"duplicate button")
R:Open(owner)
assert(R.panel:IsShown() and R.reason==R.L.missing)
assert(R.panel.status:GetText()==R.L.missing and R.panel.status:IsShown(),"missing-data reason is visible")
assert(not owner.statsFrame:IsShown())
R.panel:Hide()
assert(owner.statsFrame:IsShown(),"stats panel not restored")
local range={median=100}
local item={itemID=100,usage=.8,count=40,sampleCount=50,bis=true}
local data={schemaVersion=1,seasonID=18,version="test only",sampleCount=50,updatedAt="test",statRanges={crit=range,haste=range,mastery=range,versatility=range},statOrder={"crit","haste","mastery","versatility"},gearSlots={},gems={{itemID=100,name="Test Gem"}},gemTables={primaryGems={{itemID=100,name="Gem A",usage=.56},{itemID=101,name="Gem B",usage=.25}},secondaryGems={{itemID=102,name="Gem C",usage=.55}}},omnium={talents={{spellId=100,name="Test Rune",row=0,selected=true,pickRate=.88,icon="test_icon.jpg"}}},embellishments={{itemID=100,name="Test Embellishment",usage=.5,count=25,sampleCount=50}}}
for _,slot in ipairs(R.slots) do data.gearSlots[slot[1]]={top3={item}} end
data.gearSlots[1].enchant={itemID=100,name="Test Enchant",enchantID=8017}
data.gearSlots[1].enchantList={{itemID=100,name="Ench A",usage=.53},{itemID=101,name="Ench B",usage=.29}}
local secondLink="|Hitem:101:0:0:0:0:0:0:0:80:71:0:16:1:900|h[Second]|h"
owner.slotCache[2]={link=secondLink}
data.gearSlots[2]={top3={{itemID=102,usage=.7,bis=true},{itemID=101,usage=.5,count=25,sampleCount=50}},enchant={itemID=100,name="Test Enchant",enchantID=8017}}
local label,median,current,diff=R:StatDisplay("crit",data,150)
assert(label and median==100 and current==150 and diff==50)
QFXGearData={schemaVersion=1,GetRecommendation=function() return data end,itemSources={}}
QFXGearData.itemSources[100]={{seasonID=18,sourceType="tier",sourceName="Scraped English set name"}}
assert(R:Source(100,data)==R.L.tier,"Class-set sources must use the selected locale")
QFXConsumableData={schemaVersion=1,GetRecommendation=function() return {seasonID=18,sampleCount=50,consumables={flask={{itemID=100,spellID=1,usage=1,count=50,sampleCount=50}},weaponOil={{itemID=100,usage=.85,count=42,sampleCount=50}}}} end}
R:Open(owner)
assert(R.data==data)
assert(not R.panel.status:IsShown() and R.panel.stats[1]:IsShown(),"loaded data clears the empty state")
assert(R.panel.gear[1].state:GetText()==R.L.bis)
assert(R.panel.updated:GetText()~="")
assert(R.panel.gear[1].enchantState=="match")
assert(R.panel.gear[1].star:GetWidth()==22,"Enchant stars use the enlarged size")
local row2
for _,r in ipairs(R.panel.gear) do if r.slot==2 then row2=r end end
--主图标显示推荐，当前已装备不同则放在副图标并按自己的名次标注。
assert(row2 and row2.state:GetText()==R.L.bis,"recommendation owns the main slot")
assert(row2.extra:IsShown() and row2.extra.state:GetText()==topLabel(2),
    "equipped item shows in the extra slot with its rank")
assert(row2.enchantState=="missing","An unenchanted recommendation is marked missing")
--成对槽位：推荐的戒指/饰品戴在另一格也算已装备（交换佩戴两行都应达标）。
local function ringLink(id) return "|Hitem:"..id..":0:0:0:0:0:0:0:80:71:0:16:1:900|h[Ring "..id.."]|h" end
data.gearSlots[11]={top3={{itemID=200,usage=.6,bis=true},{itemID=202,usage=.2}}}
data.gearSlots[12]={top3={{itemID=201,usage=.5},{itemID=202,usage=.2}}}
owner.slotCache[11]={link=ringLink(201)}
owner.slotCache[12]={link=ringLink(200)}
R:Refresh()
local row11,row12
for _,r in ipairs(R.panel.gear) do
    if r.slot==11 then row11=r elseif r.slot==12 then row12=r end
end
assert(row11 and row12,"ring rows exist")
assert(row11.state:GetText()==topLabel(3) and row12.state:GetText()==R.L.bis,
    "swapped rings count as equipped on both rows")
assert(not row11.extra:IsShown() and not row12.extra:IsShown(),
    "swapped optimal rings do not repeat the equipped items in extra slots")
assert(row11.choices==data.gearSlots[12].top3 and row12.choices==data.gearSlots[11].top3,
    "swapped recommendations keep the matching tooltip choices")
GameTooltip.lines={}
R:GearTooltip({slot=11,choices={{itemID=200},{itemID=201}},equippedID=201,equippedPairID=200})
assert(GameTooltip.lines[3][2]==0.25 and GameTooltip.lines[4][2]==0.25,
    "both worn rings are highlighted even when their positions are swapped")
--戒指、饰品、主副手均按两格整体匹配；已达标的一格不遮掉另一格仍需替换的装备。
local originalItem=R.Item
function R:Item(id) return "Item "..id,ringLink(id),id end
do
    local old13,old14,combos=data.gearSlots[13],data.gearSlots[14],data.combinations
    local ranking={rankedItems={300,301,302},top3={
        {itemID=300,usage=.5,throughput=555424},
        {itemID=301,usage=.3,throughput=499690},
        {itemID=302,usage=.2},
    }}
    data.gearSlots[13],data.gearSlots[14]=ranking,{top3={ranking.top3[2],ranking.top3[3]}}
    data.combinations={trinkets={{items={300,301},usage=.25}}}
    local formatNumber=BreakUpLargeNumbers
    BreakUpLargeNumbers=function(value) return value==555424 and "555,424" or "499,690" end
    for _,slot in ipairs({13,14}) do
        local row={slot=slot,choices=data.gearSlots[slot].top3,equippedID=301}
        for _,metric in ipairs({"DPS","HPS"}) do
            ranking.trinketMetric=metric
            GameTooltip.lines={}
            R:GearTooltip(row,{link=ringLink(301)})
            local lines=GameTooltip.lines
            assert(lines[4][1]:find(metric.." 555,424",1,true))
            assert(lines[5][1]:find(metric.." 499,690",1,true) and lines[5][2]==0.25)
            assert(lines[6][1]:find(metric.." —",1,true))
            for i=4,7 do assert(not lines[i][1]:find("%",1,true)) end
        end
        ranking.trinketMetric=nil
        GameTooltip.lines={}
        R:GearTooltip(row)
        assert(GameTooltip.lines[3][1]:find("50.0%",1,true) and GameTooltip.lines[6][1]:find("25.0%",1,true),
            "tank and legacy trinkets keep individual and combination usage")
    end
    for _,slot in ipairs({16,17}) do
        local saved=data.gearSlots[slot]
        data.gearSlots[slot]=ranking
        for _,metric in ipairs({"DPS","HPS"}) do
            ranking.weaponMetric=metric
            GameTooltip.lines={}
            R:GearTooltip({slot=slot,choices=ranking.top3,equippedID=301})
            assert(GameTooltip.lines[3][1]:find(metric.." 555,424",1,true))
            assert(GameTooltip.lines[4][1]:find(metric.." 499,690",1,true))
            assert(GameTooltip.lines[5][1]:find(metric.." —",1,true))
            for i=3,5 do assert(not GameTooltip.lines[i][1]:find("%",1,true)) end
        end
        data.gearSlots[slot]=saved
    end
    BreakUpLargeNumbers=formatNumber
    data.gearSlots[13],data.gearSlots[14],data.combinations=old13,old14,combos
end
for _,pair in ipairs({{11,12},{13,14},{16,17}}) do
    local first,second=pair[1],pair[2]
    local a,b=300+first,300+second
    local firstData={top3={{itemID=a,usage=.8,bis=true}}}
    local secondData={top3={{itemID=b,usage=.7,bis=true}}}
    local savedFirst,savedSecond=data.gearSlots[first],data.gearSlots[second]
    local savedEquipFirst,savedEquipSecond=owner.slotCache[first],owner.slotCache[second]
    data.gearSlots[first],data.gearSlots[second]=firstData,secondData
    local firstRow,secondRow
    for _,row in ipairs(R.panel.gear) do
        if row.slot==first then firstRow=row elseif row.slot==second then secondRow=row end
    end
    for _,swapped in ipairs({false,true}) do
        owner.slotCache[first]={link=ringLink(swapped and b or a)}
        owner.slotCache[second]={link=ringLink(swapped and a or b)}
        R:Refresh()
        assert(firstRow.link==owner.slotCache[first].link and secondRow.link==owner.slotCache[second].link,
            "paired main icons follow the equipped order")
        assert(firstRow.state:GetText()==R.L.bis and secondRow.state:GetText()==R.L.bis,
            "both flagged leading items display BIS even when worn in reverse order")
        assert(not firstRow.extra:IsShown() and not secondRow.extra:IsShown(),
            "both optimal items hide their extra slots in either order")
        tooltipLink=nil;R:GearTooltip(firstRow)
        assert(tooltipLink==firstRow.link,"paired tooltip follows the displayed item")
    end
    owner.slotCache[first]={link=ringLink(999)}
    owner.slotCache[second]={link=ringLink(a)}
    R:Refresh()
    assert(firstRow.link==ringLink(b) and firstRow.extra.link==ringLink(999) and firstRow.extra:IsShown(),
        "the remaining recommendation compares against the nonoptimal equipped item")
    assert(secondRow.link==ringLink(a) and not secondRow.extra:IsShown(),
        "one optimal item in the opposite slot satisfies only its matched row")
    local savedCount=C_Item.GetItemCount
    C_Item.GetItemCount=function() return 0 end
    R:Refresh()
    assert(firstRow.state:GetText()==R.L.notOwned and secondRow.state:GetText()==R.L.bis,
        "swapped matching still marks only the missing recommendation as not owned")
    C_Item.GetItemCount=savedCount
    owner.slotCache[first]=nil
    R:Refresh()
    assert(firstRow.link==ringLink(b) and not firstRow.extra:IsShown(),
        "an empty partner slot has no phantom equipped item")
    --BIS 保留实际名次，主推荐继续使用榜单顺序。
    firstData.top3={{itemID=a+100,usage=.9},{itemID=a,usage=.8,bis=true}}
    owner.slotCache[first]={link=ringLink(a)}
    owner.slotCache[second]={link=ringLink(b)}
    R:Refresh()
    local secondLabel=first==16 and topLabel(2) or R.L.bis
    assert(firstRow.link==ringLink(a+100) and firstRow.state:GetText()==R.L.bis
        and firstRow.extra.link==ringLink(a) and firstRow.extra.state:GetText()==secondLabel,
        "an equipped BIS stays below the leading recommendation with the appropriate label")
    --两格都推荐同一件时，一件已装备物品不能同时隐藏另一格的对照。
    secondData.top3=firstData.top3
    owner.slotCache[first]={link=ringLink(a+100)}
    owner.slotCache[second]={link=ringLink(999)}
    R:Refresh()
    assert(not firstRow.extra:IsShown() and secondRow.extra:IsShown(),
        "duplicate recommendation IDs still require a separate equipped copy per row")
    assert(data.gearSlots[first]==firstData and data.gearSlots[second]==secondData,
        "matching never rewrites source slot data")
    --换推荐顺序不换物理附魔栏位；隐藏副图标后星号跟回主图标。
    firstData.top3={{itemID=a,bis=true}}
    secondData.top3={{itemID=b,bis=true}}
    firstData.enchant={itemID=100,enchantID=8017}
    secondData.enchant={itemID=101,enchantID=8020}
    owner.slotCache[first]={link=ringLink(b):gsub(":0:",":8020:",1)}
    owner.slotCache[second]={link=ringLink(a):gsub(":0:",":8017:",1)}
    local firstAnchor
    local savedSetPoint=firstRow.star.SetPoint
    firstRow.star.SetPoint=function(_,_,anchor) firstAnchor=anchor end
    R:Refresh()
    firstRow.star.SetPoint=savedSetPoint
    assert(firstRow.enchant==firstData.enchant and secondRow.enchant==secondData.enchant
        and firstRow.enchantState=="mismatch" and secondRow.enchantState=="mismatch",
        "enchant checks remain attached to the physical equipment slots")
    assert(firstAnchor==firstRow,"the enchant star follows the main icon when the extra icon is hidden")
    data.gearSlots[second]=nil
    R:Refresh()
    assert(firstRow.choices==firstData.top3 and #secondRow.choices==0,
        "a missing partner recommendation never borrows a main-hand-only list")
    data.gearSlots[first],data.gearSlots[second]=savedFirst,savedSecond
    owner.slotCache[first],owner.slotCache[second]=savedEquipFirst,savedEquipSecond
end
R.Item=originalItem
--同一饰品推荐两格但只戴一个：只有真正戴着的那格算达标。
data.gearSlots[13]={top3={{itemID=203,usage=.7,bis=true}}}
data.gearSlots[14]={top3={{itemID=203,usage=.7,bis=true}}}
owner.slotCache[13]={link=ringLink(203)}
owner.slotCache[14]={link=ringLink(999)}
R:Refresh()
local row13,row14
for _,r in ipairs(R.panel.gear) do
    if r.slot==13 then row13=r elseif r.slot==14 then row14=r end
end
assert(row13.state:GetText()==R.L.bis,"worn copy matches its own slot")
assert(row14.state:GetText()==R.L.bis,
    "the recommendation worn in the partner slot is not reported as missing")
assert(row14.extra:IsShown() and row14.extra.state:GetText()==R.L.unlisted,
    "the actually worn item stays in the extra slot")
--推荐物品既不在身上也不在背包时，未获取标在主图标（推荐），装备放在副图标。
local originalCount=C_Item.GetItemCount
local ownsChest = false
C_Item.GetItemCount=function(id) return id==204 and not ownsChest and 0 or 1 end
data.gearSlots[5]={top3={{itemID=204,usage=.8,bis=true}}}
owner.slotCache[5]={link=ringLink(205)}
R:Refresh()
local row5
for _,r in ipairs(R.panel.gear) do if r.slot==5 then row5=r end end
assert(row5 and row5.state:GetText()==R.L.notOwned,"not-owned recommendation marks the main slot")
assert(row5.extra:IsShown() and row5.extra.state:GetText()==R.L.unlisted,
    "the equipped item stays in the extra slot")
ownsChest = true
local bagEvents
for _, frame in ipairs(frames) do if frame.events.BAG_UPDATE_DELAYED then bagEvents = frame end end
local fullRefreshes = 0
local getData = R.GetData
R.GetData = function(self, ...)
    fullRefreshes = fullRefreshes + 1
    return getData(self, ...)
end
bagEvents.scripts.OnEvent(bagEvents, "BAG_UPDATE_DELAYED")
tick()
assert(row5.state:GetText() ~= R.L.notOwned and fullRefreshes == 0,
    "Picking up the item updates ownership without rebuilding the rest of the open panel")
R.GetData = getData
C_Item.GetItemCount=originalCount
owner.slotCache[5]=nil
local savedLegData,savedLegItem=data.gearSlots[7],owner.slotCache[7]
data.gearSlots[7]={top3={{itemID=301,usage=.9},{itemID=302,usage=.8,bis=true}}}
owner.slotCache[7]={link=ringLink(302)}
R:Refresh()
local legRow
for _,row in ipairs(R.panel.gear) do if row.slot==7 then legRow=row end end
assert(legRow.state:GetText()==R.L.bis and legRow.extra:IsShown()
    and legRow.extra.state:GetText()==topLabel(2),
    "BIS keeps its place without replacing the TOP1 recommendation")
GameTooltip.lines={}
legRow.scripts.OnEnter(legRow)
local unwornLine,wornLine=GameTooltip.lines[3],GameTooltip.lines[4]
assert(unwornLine[2]==1 and unwornLine[3]==1 and unwornLine[4]==1,
    "the unworn recommendation keeps its standard tooltip color")
assert(wornLine[1]:sub(1,6)=="TOP2. " and wornLine[1]:find(R.L.equipped,1,true)
    and wornLine[2]==0.25 and wornLine[3]==1 and wornLine[4]==0.35,
    "the worn recommendation uses green across the whole line, including its rank")
local ranks={301,302,303,304,305,306,307,308,309,310,311,312}
data.gearSlots[7]={top3={{itemID=301},{itemID=302},{itemID=303}},rankedItems=ranks,bisItems={[309]=true}}
owner.slotCache[7]={link=ringLink(309)}
R:Refresh()
assert(legRow.extra:IsShown() and legRow.extra.state:GetText()==topLabel(9),
    "the worn item displays TOP9, even when flagged BIS")
GameTooltip.lines={}
legRow.extra.scripts.OnEnter(legRow.extra)
assert(GameTooltip.lines[1][1]==R.L.equipped.." · "..topLabel(9), "hover retains the equipped item rank")
assert(GameTooltip.lines[4][1]:sub(1,#R.L.bis+2)==R.L.bis..". ", "hover labels TOP1 BIS")
for i=2,3 do
    assert(GameTooltip.lines[i+3][1]:sub(1,#topLabel(i)+2)==topLabel(i)..". ", "hover keeps the next two ranks in order")
end
assert(#GameTooltip.lines==6, "hover only includes three recommended items")
data.gearSlots[7],owner.slotCache[7]=savedLegData,savedLegItem
assert(R:Source(100,nil)==R.L.unknownSource,"missing source data uses the unknown label")
assert(R:StatDisplay("future_stat",nil)=="future_stat  —","unknown statistic keys have a safe label")
local savedStatOrder=data.statOrder
data.statOrder={"crit","future_stat","haste"}
R:Refresh()
assert(R.panel.statOrder:GetText()==R.L.crit..">"..R.L.haste,"unknown stat-order entries are skipped")
data.statOrder={"mastery","crit","haste","versatility"}
R:Refresh()
local critInput, masteryInput=R.panel.statInputs.crit,R.panel.statInputs.mastery
assert(masteryInput.anchor[4] < critInput.anchor[4],"the input follows its attribute when priority order changes")
local note=R.panel.referenceNote
assert(note:GetText()==R.L.referenceNote and note.color[1]==1 and note.color[2]<0.4 and note.color[3]<0.4,
    "the recommendation note is localized and red")
if locale=="zhCN" then assert(note:GetText()=="装备推荐，只作参考！") end
assert(note.anchor[2]+note:GetWidth()/2==R.panel:GetWidth()/2
    and critInput.anchor[5]<note.anchor[3]-note:GetHeight(),
    "the note is centered with clearance above the attribute inputs")
for _,row in ipairs(R.panel.gear) do
    if row.slot==16 or row.slot==17 then
        assert(-row.anchor[3]+row:GetHeight()<R.panel:GetHeight(),"the shifted weapon row fits inside the panel")
    end
end
local critRow, hasteRow, masteryRow, versatilityRow=unpack(R.panel.stats)
assert(masteryRow.anchor[3] > critRow.anchor[3] and critRow.anchor[3] > hasteRow.anchor[3]
    and hasteRow.anchor[3] > versatilityRow.anchor[3],"attribute bars follow the order of the input columns")
local firstSeparator=R.panel.statSeparators[1]
firstSeparator.scripts.OnClick(firstSeparator)
assert(firstSeparator.label:GetText()=="≈" and R:StatPrioritiesTied(71,"mythic_plus","mastery","crit"))
firstSeparator.scripts.OnClick(firstSeparator)
assert(firstSeparator.label:GetText()==">" and not R:StatPrioritiesTied(71,"mythic_plus","mastery","crit"))
data.statOrder=savedStatOrder
R:Refresh()
assert(critRow.anchor[3] > hasteRow.anchor[3] and hasteRow.anchor[3] > masteryRow.anchor[3],
    "attribute bars move back when the current priority changes")
assert(critInput:IsShown() and critInput.maxLetters==4 and critInput.statValue:GetText()=="100")
assert(critRow.target==100 and critRow.barMarker.color[1]==1 and not critRow.barMarkerOutline:IsShown())
critInput:SetFocus()
critInput:SetText("1333")
R:Refresh()
assert(critInput:GetText()=="1333" and not critInput.statValue:IsShown(),"refresh preserves a pending edit")
critInput.scripts.OnEnterPressed(critInput)
assert(R:GetStatTarget(71,"mythic_plus","crit")==1333 and critRow.target==1333 and critRow.median==100)
assert(critInput.statValue:IsShown() and critInput.statValue:GetText()=="1333" and critInput:GetText()=="",
    "all four saved digits are displayed by the centered font string")
assert(critInput.statValue.color[1]==R.customStatTargetColor[1] and critRow.barMarker.color[1]==R.customStatTargetColor[1])
assert(critRow.barMarker.anchor[4] > 190 and critRow.barMarkerOutline:IsShown())
assert(R.panel.stats[2].barMarker.color[1]==1,"another stat keeps its white median line")
R:StatTooltip(critRow)
assert(GameTooltip.lines[#GameTooltip.lines-3][1]==R.L.customStatTarget)
assert(GameTooltip.lines[#GameTooltip.lines][1]==R.L.statCompletion
    and GameTooltip.lines[#GameTooltip.lines][2]=="7.5%","the tooltip displays the actual completion percentage")
critInput:SetFocus()
assert(critInput:GetText()=="1333" and critInput.cursorPosition==0 and not critInput.statValue:IsShown(),
    "refocusing restores the full value into the edit box")
critInput:SetText("30")
critInput.scripts.OnEscapePressed(critInput)
assert(critInput.statValue:GetText()=="1333","Escape restores the committed target")
R.mode="raid";R:Refresh()
assert(critInput.statValue:GetText()=="100" and critRow.target==100,"each mode has its own targets")
R.mode="mythic_plus";R:Refresh()
assert(critInput.statValue:GetText()=="1333")
local getSpecInfo=C_SpecializationInfo.GetSpecializationInfo
C_SpecializationInfo.GetSpecializationInfo=function() return 72,"Fury",nil,123 end
R:Refresh()
assert(critInput.statValue:GetText()=="100" and critRow.target==100,"each specialization has its own targets")
C_SpecializationInfo.GetSpecializationInfo=getSpecInfo
R:Refresh()
R:SetStatTarget(71,"mythic_plus","crit","10000")
assert(R:GetStatTarget(71,"mythic_plus","crit")==1333,"oversized input cannot replace a target")
critInput:SetFocus()
critInput:SetText("")
critInput.scripts.OnEnterPressed(critInput)
assert(R:GetStatTarget(71,"mythic_plus","crit")==nil and critInput.statValue:GetText()=="100")
assert(critRow.target==100 and critRow.barMarker.color[1]==1 and not critRow.barMarkerOutline:IsShown())
local savedRatings=R.C.Ratings
R.C.Ratings=function() return {crit=95,haste=108,mastery=180,versatility=0} end
R:Refresh()
for _,row in ipairs(R.panel.stats) do
    assert(math.abs(row.barMarker.anchor[4]-200)<0.01,"each positive target uses the same fixed marker position")
end
assert(math.abs(critRow.barFill:GetWidth()-190)<0.01 and math.abs(hasteRow.barFill:GetWidth()-216)<0.01
    and math.abs(masteryRow.barFill:GetWidth()-260)<0.01 and not versatilityRow.barFill:IsShown(),
    "the bars represent completion and cap overflow at the right edge")
GameTooltip.lines={}
R:StatTooltip(masteryRow)
assert(GameTooltip.lines[#GameTooltip.lines][2]=="180.0%","the tooltip is not capped at 130 percent")
R:SetStatTarget(71,"mythic_plus","crit","0")
R:Refresh()
assert(R:GetStatTarget(71, "mythic_plus", "crit") == nil and critRow.target == 100
    and critRow.completion == 0.95 and critRow.barMarker:IsShown(),
    "a zero target clears the override and restores the recommendation")
R:SetStatTarget(71,"mythic_plus","crit","")
R.C.Ratings=savedRatings
R:Refresh()
--侧栏徽章同样按成对槽位查找名次。
local badge,ranked=R:GearBadge(data.gearSlots,12,ringLink(200))
assert(badge==R.L.bis and ranked,"a TOP1 BIS has the BIS badge on either ring slot")
local sharedRanks={
    [11]={top3={{itemID=200,bis=true},{itemID=201,bis=true},{itemID=202,bis=true}},
        rankedItems={200,201,202}},
    [12]={top3={{itemID=201,bis=true},{itemID=202,bis=true}}},
}
assert(R:GearBadge(sharedRanks,11,ringLink(200))==R.L.bis
    and R:GearBadge(sharedRanks,12,ringLink(201))==R.L.bis
    and R:GearBadge(sharedRanks,12,ringLink(202))==topLabel(3),
    "in a shared ranking, only the flagged first two entries can both display BIS")
assert(R:UpgradeRank(sharedRanks,11,200)==1 and R:UpgradeRank(sharedRanks,12,201)==2,
    "two BIS badges still have distinct upgrade ranks")
sharedRanks[11].top3[1].bis=nil
sharedRanks[11].top3[3].bis=nil
sharedRanks[12].top3[2].bis=nil
assert(R:GearBadge(sharedRanks,11,ringLink(200))==topLabel(1)
    and R:GearBadge(sharedRanks,11,ringLink(201))==R.L.bis,
    "the shared TOP2 can display BIS independently if there is no BIS below it")
sharedRanks[11].rankedItems[4]=204
sharedRanks[11].bisItems={[204]=true}
assert(R:GearBadge(sharedRanks,11,ringLink(200))==R.L.bis
    and R:GearBadge(sharedRanks,12,ringLink(201))==R.L.bis
    and R:GearBadge(sharedRanks,12,ringLink(204))==topLabel(4),
    "when a confirmed BIS falls below the first two, both leading badges show BIS and TOP4 keeps its rank")
badge,ranked=R:GearBadge(data.gearSlots,11,ringLink(999))
assert(badge==R.L.unrankedShort and not ranked,"unlisted items stay gray")
owner.slotCache[11]=nil;owner.slotCache[12]=nil;owner.slotCache[13]=nil;owner.slotCache[14]=nil
assert(R.panel.stats[1].current==100 and R.panel.stats[1].median==100)
assert(R.panel.consumableColumns[1].rows[1].quality:IsShown())
assert(R.panel.gear[1].star:IsShown())
assert(R.panel.gear[1].star.enchantList and R.panel.gear[1].star.enchantList[1])
assert(row2.star:IsShown())
assert(R.panel.gems[1]:IsShown() and not R.panel.gems[4]:IsShown())
assert(R.panel.omniumIcons[1]:IsShown() and not R.panel.omniumIcons[2]:IsShown())
assert(R.panel.omniumIcons[1].mark:GetText()==R.L.spellOn)
assert(R.panel.weaponBuff:IsShown())
R:EnchantTooltip(R.panel.gear[1].star)
assert(R.panel.statOrder:GetText()==(R.L.crit..">"..R.L.haste..">"..R.L.mastery..">"..R.L.versatility))
R:StatTooltip(R.panel.stats[1])
R:GearTooltip(R.panel.gear[1])
R:ConsumableTooltip(R.panel.consumableColumns[1].rows[1])
local sidebarRefreshes=0
function ShowInspectItemListFrame(unit,parent)
    assert(unit==owner.unit and parent==UIParent,"Refresh the visible sidebar's own unit and parent")
    sidebarRefreshes=sidebarRefreshes+1
end
R.panel.tabs.raid.scripts.OnClick()
assert(R.mode=="raid" and sidebarRefreshes==1,"Changing recommendation mode also refreshes sidebars")
local coreEvents
for _,frame in ipairs(frames) do if frame.events.PLAYER_SPECIALIZATION_CHANGED then coreEvents=frame end end
assert(coreEvents)
local originalRating=GetCombatRating
GetCombatRating=function() return 150 end
coreEvents.scripts.OnEvent(coreEvents,"COMBAT_RATING_UPDATE")
tick()
assert(R.panel.stats[1].current==150,"a rating event refreshes the open personal comparison")
GetCombatRating=originalRating
coreEvents.scripts.OnEvent(coreEvents,"PLAYER_EQUIPMENT_CHANGED",1)
tick()
assert(R.panel.stats[1].current==100,"equipment updates recalculate the comparison")
combat=true
coreEvents.scripts.OnEvent(coreEvents,"PLAYER_SPECIALIZATION_CHANGED","player")
assert(R.sidebarDirty and sidebarRefreshes==1,"Specialization refresh is deferred during combat")
combat=false
coreEvents.scripts.OnEvent(coreEvents,"PLAYER_REGEN_ENABLED")
assert(not R.sidebarDirty and sidebarRefreshes==2,"Deferred sidebar refresh runs after combat")
tick()
assert(R.panel:IsShown() and #tasks==0 and not R.dirty and not R.pending)
combat=true
coreEvents.scripts.OnEvent(coreEvents,"PLAYER_REGEN_DISABLED")
combat=false
coreEvents.scripts.OnEvent(coreEvents,"PLAYER_REGEN_ENABLED")
assert(#tasks==0 and not R.pending and not R.dirty,
    "a clean combat exit leaves the unchanged panel untouched")
combat=true
coreEvents.scripts.OnEvent(coreEvents,"COMBAT_RATING_UPDATE")
assert(R.dirty and #tasks==0,"combat rating updates only mark the panel dirty")
combat=false
coreEvents.scripts.OnEvent(coreEvents,"PLAYER_REGEN_ENABLED")
assert(R.dirty and R.pending and #tasks==1,"a dirty panel schedules one refresh on combat exit")
tick()
assert(not R.pending and not R.dirty)
coreEvents.scripts.OnEvent(coreEvents,"COMBAT_RATING_UPDATE")
assert(R.pending and R.refreshAreas and #tasks==1)
combat=true
coreEvents.scripts.OnEvent(coreEvents,"PLAYER_REGEN_DISABLED")
assert(not R.pending and not R.refreshAreas and R.dirty,
    "an interrupted pending refresh stays dirty across combat")
tick()
assert(#tasks==0 and not R.pending and R.dirty)
combat=false
coreEvents.scripts.OnEvent(coreEvents,"PLAYER_REGEN_ENABLED")
assert(R.dirty and R.pending and #tasks==1,"the preserved dirty state schedules one refresh")
tick()
assert(not R.pending and not R.dirty and #tasks==0)
ShowInspectItemListFrame=nil
R.panel.gear[1].scripts.OnClick(R.panel.gear[1]);assert(inserted==1)
local before=created
for i=1,20 do R:Refresh();R:RequestRefresh() end
assert(#tasks==1,"refresh not coalesced")
tick();assert(created==before,"refresh allocated new frames")
loaded=false
assert(R:ItemLabel(100,"Scraped English name")==string.format(R.L.itemLoading,100))
assert(R:EffectLabel({itemID=100,name="Scraped effect"})==string.format(R.L.itemLoading,100))
local combination=R:EmbellishmentName({itemID=100,itemID2=101,name="English A",name2="English B"})
assert(combination==string.format(R.L.itemLoading,100).." / "..string.format(R.L.itemLoading,101))
R:StopRefresh();R:Refresh();local requested=requests
R:Refresh();assert(requests==requested,"repeated item loads")
assert(requested>0)
R:RequestRefresh();R.panel:Hide();tick();assert(not R.pending)
assert(not R.owner and not R.data and not R.panel.renderedOwner and not R.panel.anchorFrame)
for _,row in ipairs(R.panel.gear) do
    assert(not row.choices and not row.enchant and not row.star.enchantList
        and not row.star.enchant and not row.star.equippedRow)
end
for _,gem in ipairs(R.panel.gems) do assert(not gem.list) end
for _,icon in ipairs(R.panel.omniumIcons) do assert(not icon.spell) end
for _,col in ipairs(R.panel.consumableColumns) do
    for _,row in ipairs(col.rows) do assert(not row.choices) end
end
assert(not R.panel.weaponBuff.choices)
loaded=true
R:Open(owner)
assert(created==before and R.owner==owner and R.data==data and R.panel.gear[1].choices,
    "reopen reuses the controls and restores the current recommendation")
combat=true
before=created
R:RequestRefresh();R:Refresh()
assert(created==before and R.dirty)
critInput:SetFocus()
critInput:SetText("977")
critInput.scripts.OnEnterPressed(critInput)
assert(R:GetStatTarget(71, R.mode, "crit") ~= 977, "Combat cannot save an edit against the last visible specialization")
combat=false
owner:Hide();assert(not R.panel:IsShown())
R:SetStatTarget(71,R.mode,"crit","900")
owner:Show();owner.unit="target";R:Open(owner);assert(not R.personal)
assert(not critInput:IsShown() and critRow.target==100,"inspection uses the sample median and hides personal inputs")
data.expiresAt=99;R:Refresh();assert(not R.data and R.reason==R.L.expired)
assert(R.panel.status:GetText()==R.L.expired and not R.panel.stats[1]:IsShown(),"expired-data reason is visible")
data.expiresAt=nil;QFXGearData.schemaVersion=999;R:Refresh();assert(R.reason==R.L.incompatible)
assert(R.panel.status:GetText()==R.L.incompatible,"incompatible-data reason is visible")
local traitLookups=0
C_Traits={GetConfigIDBySystemID=function(system)
    traitLookups=traitLookups+1
    if system==1 then return 1 end
end,GetConfigInfo=function() return {treeIDs={1}} end,GetTreeNodes=function() return {1} end,
    GetNodeInfo=function() return {entryIDs={1},entryIDsWithCommittedRanks={1}} end,
    GetEntryInfo=function() return {definitionID=1} end,GetDefinitionInfo=function() return {spellID=555} end}
R.C.InvalidateTraitSelection()
assert(R.C.TraitSelection({[555]=true})[555])
local cachedLookups=traitLookups
assert(R.C.TraitSelection({[555]=true})[555] and traitLookups==cachedLookups,
    "unchanged talent selection uses the cached result")
coreEvents.scripts.OnEvent(coreEvents,"TRAIT_CONFIG_UPDATED",1)
assert(R.C.TraitSelection({[555]=true})[555] and traitLookups>cachedLookups,
    "trait updates invalidate the selection cache")
assert(R.C.TraitSelection({[556]=true})==nil)
cachedLookups=traitLookups
assert(R.C.TraitSelection({[556]=true})==nil and traitLookups==cachedLookups,
    "a missing trait system is not scanned again on every refresh")
C_Traits=nil;R.C.InvalidateTraitSelection()
if TEST_READ_ADDON then
    R.panel:Hide()
    local realLike=TEST_REAL_DATA or TEST_AGGREGATE_DATA
    local function loadAddon(addon)
        assert(loadstring(TEST_READ_ADDON(addon),addon))()
        return true
    end
    C_AddOns={LoadAddOn=loadAddon}
    loadAddon("QFXGearData");loadAddon("QFXConsumableData")
    local manifest=QFXGearData:GetMetadata()
    assert(manifest.internalTest == false, "public recommendation data must not be marked internal test")
    assert(realLike and not manifest.testData or not realLike and manifest.testData)
    local datasetCount,sampleCount=0,0
    before=created
    owner.unit="player"
    for key in pairs(manifest.modules) do
        local spec,mode=key:match("^(%d+):(.+)$")
        spec=tonumber(spec)
        C_SpecializationInfo.GetSpecializationInfo=function() return spec,"Mock specialization",nil,123 end
        R.mode=mode
        if not R.panel:IsShown() then R:Open(owner) else R:Refresh() end
        assert(R.data and R.data.sampleCount>0 and (realLike or R.data.sampleCount<=50),key)
        assert(realLike and not R.data.testData or not realLike and R.data.testData)
        local consumables=R:GetConsumables(spec,mode,R.data.seasonID)
        assert(consumables and consumables.sampleCount==R.data.sampleCount)
        R:Refresh()
        for _,row in ipairs(R.panel.gear) do R:GearTooltip(row) end
        for _,row in ipairs(R.panel.stats) do R:StatTooltip(row) end
        for _,col in ipairs(R.panel.consumableColumns) do
            for _,row in ipairs(col.rows) do R[row.tooltip](R,row) end
        end
        datasetCount=datasetCount+1;sampleCount=sampleCount+R.data.sampleCount
    end
    if not TEST_REAL_DATA then assert(datasetCount==80) end
    if not realLike then assert(sampleCount==4000) end
    assert(created==before,"dataset changes allocated frames")
    if QFXGearData.GetItemSources then
        assert(not rawget(QFXGearData,"itemSources"), "tooltips must not expand the legacy catalog")
    end
    R.panel:Hide();tick()
    print("PASS generated Lua databases: "..datasetCount.." datasets / "..sampleCount..(TEST_REAL_DATA and " real" or TEST_AGGREGATE_DATA and " aggregate" or " synthetic").." samples; zero added UI frames")
end
if skin then assert(skinnedButtons>=3,"recommendation buttons missed EllesmereUI bridge") end
print("PASS "..locale.." "..(skin and "EllesmereUI" or "native").."; "..created.." frames, bounded allocations")

-- Cache verified projection mismatches. Jewelry only needs readable static stats.
if locale=="enUS" and not skin then
    assert(loadfile("GearItemCache.lua"))("QFXGearBrief",ns)
    assert(loadfile("RecommendationUpgradeData.lua"))("QFXGearBrief",ns)
    assert(loadfile("RecommendationUpgradeItems.lua"))("QFXGearBrief",ns)
    local Items = ns.UpgradeItems
    local scans, statsCalls, levelCalls, ready = 0, 0, 0, false
    local savedInstant, savedInfo, savedLevel = C_Item.GetItemInfoInstant, C_Item.GetItemInfo, C_Item.GetDetailedItemLevelInfo
    local savedUpgrade, savedStats = C_Item.GetItemUpgradeInfo, C_Item.GetItemStats
    local savedTooltip, savedEnum = C_TooltipInfo, Enum
    local function probeID(value) return tonumber(type(value)=="string" and value:match("^item:(%d+)")) end
    C_Item.GetItemInfoInstant = function(value)
        local id = probeID(value)
        return id, nil, nil, id >= 123 and "INVTYPE_NECK" or "INVTYPE_WRIST", nil, 4, id >= 123 and 0 or 2
    end
    C_Item.GetItemInfo = function(value)
        local id = probeID(value)
        return "Probe "..id, value, 4, id >= 123 and 180 or 305, 1, nil, nil, nil, nil, 134400, nil, nil, nil, nil, nil, nil
    end
    C_Item.GetDetailedItemLevelInfo = function(value)
        levelCalls = levelCalls + 1
        local id = probeID(value)
        if id == 101 then return 305 end
        if id == 123 or id == 124 then return 180 end
    end
    C_Item.GetItemUpgradeInfo = function(value)
        if probeID(value) == 101 then return {currentLevel=1, maxLevel=6, maxItemLevel=321} end
    end
    C_Item.GetItemStats = function(value)
        statsCalls = statsCalls + 1
        if not ready and probeID(value) == 124 then return end
        return {ITEM_MOD_CRIT_RATING_SHORT=10, ITEM_MOD_HASTE_RATING_SHORT=0,
            ITEM_MOD_MASTERY_RATING_SHORT=0, ITEM_MOD_VERSATILITY=0}
    end
    C_TooltipInfo = {GetHyperlink=function(value)
        scans = scans + 1
        if not ready and value:match("^item:123") then return end
        return {lines={{type=0}}}
    end}
    Enum = {TooltipDataLineType={ItemSpellTriggerOnUse=44, ItemSpellTriggerOnEquip=45,
        ItemSpellTriggerOnProc=46, ErrorLine=42}}
    local function assertCachedNegative(link, label)
        local item = assert(Items.Get(link), label.." probe item is parsed")
        assert(Items.Ratings(item) == nil, label.." has no usable ratings")
        local beforeScans, beforeStats, beforeLevels = scans, statsCalls, levelCalls
        assert(Items.Ratings(item) == nil, label.." remains unusable on a repeat lookup")
        assert(scans == beforeScans and statsCalls == beforeStats and levelCalls == beforeLevels,
            label.." must not rescan tooltip, stats or item level on repeat rating lookups")
    end
    assertCachedNegative("item:101:0:0:0:0:0:0:0:90:64::16:2:6652:12841:1:28:3210:",
        "failed max-rank projection")
    for id=123,124 do
        ready = false
        local item = assert(Items.Get("item:"..id..":0:0:0:0:0:0:0:90:64::16:0:"))
        local priorScans=scans
        local first=Items.Ratings(item)
        assert(scans==priorScans, "necklaces must not wait for a tooltip")
        if id==123 then
            assert(first and first.crit==10, "readable necklace stats are sufficient")
        else
            assert(not first, "missing necklace stats cannot be scored")
        end
        ready = true
        local ratings = assert(Items.Ratings(item), "retry after necklace stats become available")
        local beforeScans, beforeStats = scans, statsCalls
        assert(ratings.crit == 10 and Items.Ratings(item) == ratings)
        assert(scans == beforeScans and statsCalls == beforeStats, "recovered ratings stay cached")
    end
    C_Item.GetItemInfoInstant, C_Item.GetItemInfo, C_Item.GetDetailedItemLevelInfo = savedInstant, savedInfo, savedLevel
    C_Item.GetItemUpgradeInfo, C_Item.GetItemStats = savedUpgrade, savedStats
    C_TooltipInfo, Enum = savedTooltip, savedEnum
end

-- Existing character saves must not rescan both legacy tables on every stat
-- target read or write; only an absent character table migrates once.
do
    local calls, realMigrate = 0, ns.MigrateLegacyDatabases
    ns.MigrateLegacyDatabases = function(...)
        calls = calls + 1
        if realMigrate then return realMigrate(...) end
    end
    QFXGearBriefCharacterDB = {}
    R:SetStatTarget(71, "mythic_plus", "crit", "1200")
    assert(R:GetStatTarget(71, "mythic_plus", "crit") == 1200 and calls == 0,
        "an existing character table must not rescan legacy migration on stat target access")
    QFXGearBriefCharacterDB = nil
    R:SetStatTarget(71, "mythic_plus", "crit", "1300")
    assert(calls == 1 and R:GetStatTarget(71, "mythic_plus", "crit") == 1300,
        "a missing character table migrates once before creating itself")
    QFXGearBriefCharacterDB = nil
    ns.MigrateLegacyDatabases = realMigrate
end

-- Upgrade-arrow display defers invalidation during combat and refreshes
-- without clearing cached verdicts on a clean combat exit.
do
    ns.DisplayStyles = ns.DisplayStyles or {
        ArrowValue = function(key)
            return key == "UpgradeArrowSize" and 12 or key == "UpgradeArrowLevel" and 2 or "TOPLEFT"
        end,
    }
    ns.BagSlots = ns.BagSlots or {}
    ns.BagSlots.IsPlayerBag = ns.BagSlots.IsPlayerBag or function() return true end
    ns.BagSlots.Register = ns.BagSlots.Register or function() end
    ns.BagSlots.Refresh = ns.BagSlots.Refresh or function() end
    ns.upgradeCatalyst = {currencyID=123}
    assert(loadfile("RecommendationUpgradeDisplay.lua"))("QFXGearBrief", ns)
    local invalidations, clearFlags, displayRequests = 0, {}, 0
    R.InvalidateGearUpgrades = function(self, clear)
        invalidations = invalidations + 1
        clearFlags[#clearFlags + 1] = clear
    end
    R.RequestGearUpgradeDisplay = function() displayRequests = displayRequests + 1 end
    combat = false
    R:GearUpgradeOnEvent("PLAYER_REGEN_ENABLED")
    assert(invalidations == 0 and displayRequests == 1,
        "clean combat exit restores arrows without invalidating cached verdicts")
    combat = true
    R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
    R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED", 1)
    R:GearUpgradeOnEvent("TRAIT_CONFIG_UPDATED", 1)
    R:GearUpgradeOnEvent("PLAYER_TALENT_UPDATE")
    R:GearUpgradeOnEvent("PLAYER_SPECIALIZATION_CHANGED", "target")
    R:GearUpgradeOnEvent("CURRENCY_DISPLAY_UPDATE", 999)
    assert(invalidations == 0 and displayRequests == 1,
        "combat change events and unmatched currency wait for combat exit")
    R:GearUpgradeOnEvent("PLAYER_SPECIALIZATION_CHANGED", "player")
    R:GearUpgradeOnEvent("CURRENCY_DISPLAY_UPDATE", 123)
    R:GearUpgradeOnEvent("ITEM_CONVERSION_DATA_READY")
    combat = false
    R:GearUpgradeOnEvent("PLAYER_REGEN_ENABLED")
    assert(invalidations == 1 and clearFlags[1] == nil,
        "deferred combat invalidation runs once on combat exit")
    invalidations, clearFlags = 0, {}
    combat = true
    R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
    R:GearUpgradeOnEvent("PLAYER_EQUIPMENT_CHANGED", 1)
    R:GearUpgradeOnEvent("PLAYER_LEVEL_UP", 80)
    assert(invalidations == 0, "level-up reset is deferred during combat")
    combat = false
    R:GearUpgradeOnEvent("PLAYER_REGEN_ENABLED")
    assert(invalidations == 1 and clearFlags[1] == true,
        "deferred clearItems is remembered until combat exit")
    invalidations, clearFlags = 0, {}
    R:GearUpgradeOnEvent("PLAYER_REGEN_ENABLED")
    assert(invalidations == 0 and displayRequests == 2,
        "a clean regen only requests arrow display again")
end
