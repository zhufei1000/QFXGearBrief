-- Regression coverage for item prefixes, socket hydration and pooled gem frames.
local locale, useSkin = ...
local greenState = TEST_GREEN_STATE and locale:sub(1,2) == "zh"
local ns = {Readable = function(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end}
local clock, combat, created = 0, false, 0
function GetLocale() return locale end
function GetTime() return clock end
function time() return 100 end
function InCombatLockdown() return combat end
function UnitGUID(unit) return unit end
function issecretvalue() return false end
strmatch = string.match
strlen, strsub = string.len, string.sub
format = string.format
tinsert, tremove = table.insert, table.remove
min, max, floor, abs = math.min, math.max, math.floor, math.abs
UNIT_NAME_FONT = "stock.ttf"
EMPTY, EMPTY_SOCKET_PRISMATIC = "Empty", "Prismatic socket"
ENCHANTED_TOOLTIP_LINE = locale=="zhCN" and "附魔：%s" or locale=="zhTW" and "附魔：%s" or "Enchanted: %s"
Enum={TooltipDataLineType={ItemEnchantmentPermanent=15}}
RAID_CLASS_COLORS = {WARRIOR = {r=1, g=0.8, b=0.5}}
NORMAL_FONT_COLOR = {r=1, g=1, b=1}
for _, slot in ipairs({"HEAD","NECK","SHOULDERS","CHEST","WAIST","LEGS","FEET","WRIST","HANDS","FINGER0","FINGER1","TRINKET0","TRINKET1","BACK","MAINHAND","SECONDARYHAND"}) do
    _G[slot .. "SLOT"] = slot
end
local frames, methods = {}, {}
function methods:SetSize(w,h) self.width=w; self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return (self.width and self.width>0) and self.width or self:GetStringWidth() end
function methods:GetHeight() return self.height or 500 end
function methods:GetEffectiveScale() return 0.8 end
function methods:GetStringWidth()
    local text=(self.text or ""):gsub("|H.-|h",""):gsub("|h",""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|A:.-|a","Q")
    local width=0
    for character in text:gmatch(".") do width=width+(character=="1" and 2 or character=="4" and 6 or 5) end
    return text~="" and width+2 or 0
end
function methods:SetText(t) self.text=t end
function methods:GetText() return self.text end
function methods:SetFont(path,size,flags) self.font=path; self.fontSize=size; self.flags=flags end
function methods:GetFont() return self.font or "stock.ttf", self.fontSize or 14, self.flags or "" end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:HookScript(event,fn)
    local old=self.scripts[event]
    self.scripts[event]=function(...) if old then old(...) end; fn(...) end
end
function methods:IsShown() return self.shown and (not self.parent or self.parent:IsShown()) end
function methods:Show() self.shown=true end
function methods:Hide()
    self.shown=false
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:SetTexture(t) self.art=t; self.atlas=nil end
function methods:SetAtlas(atlas) self.atlas=atlas end
function methods:SetBackdrop(backdrop) self.backdrop=backdrop end
function methods:SetBackdropColor(...) self.bgColor={...} end
function methods:SetBackdropBorderColor(...) self.borderColor={...} end
function methods:GetBackdrop() return self.backdrop end
function methods:GetBackdropColor() return 0,0,0,0.2 end
function methods:GetParent() return self.parent end
function methods:IsForbidden() return false end
function methods:GetFrameLevel() return 0 end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:SetNormalTexture(art) self.normal=self:CreateTexture(); self.normal:SetTexture(art) end
function methods:GetNormalTexture() return self.normal end
function methods:SetPoint(...) self.point={...} end
function methods:SetJustifyV(value) self.justifyV=value end
function methods:SetJustifyH(value) self.justifyH=value end
function methods:SetTextColor(...) self.textColor={...} end
function methods:SetWordWrap(value) self.wordWrap=value end
function methods:SetVertexColor(...) self.vertexColor={...} end
for _, method in ipairs({"SetFrameLevel","SetScale","ClearAllPoints","SetTexCoord","SetAllPoints","SetAlpha","SetLevel","RegisterEvent","EnableMouse","SetShadowOffset","SetShadowColor"}) do
    methods[method]=function() end
end
function methods:RegisterEvent(name)
    self.registered=self.registered or {}
    self.registered[name]=true
end
function CreateFrame(kind,name,parent,template)
    created=created+1
    local frame=setmetatable({parent=parent,shown=true,scripts={}}, {__index=methods})
    frames[#frames+1]=frame
    if name then _G[name]=frame end
    if template=="CharacterStatFrameTemplate" then
        frame.Label,frame.Value,frame.Background=frame:CreateFontString(),frame:CreateFontString(),frame:CreateTexture()
    end
    if template=="GarrisonFollowerPortraitTemplate" then
        frame.PortraitRingQuality=frame:CreateTexture()
        frame.LevelBorder=frame:CreateTexture()
        frame.Portrait=frame:CreateTexture()
    end
    return frame
end
function hooksecurefunc(name,fn)
    local old=_G[name]
    _G[name]=function(...)
        local result=old(...)
        fn(...)
        return result
    end
end
function SetPortraitTexture() end
function UnitClass() return "Warrior","WARRIOR" end
function UnitLevel() return 90 end
function UnitName() return "Tester" end
UIParent=CreateFrame("Frame")
PaperDollFrame=CreateFrame("Frame")
CharacterFrame=CreateFrame("Frame")
GameTooltip={lines={}, colors={}, SetOwner=function() end, SetText=function(self,text) self.title=text end, SetHyperlink=function() end, Show=function() end, Hide=function() end,
    AddLine=function(self,text,r,g,b)
        self.lines[#self.lines+1]=text
        self.colors[#self.lines]={r,g,b}
    end}
local function itemLink(id, suffix) return "|cffa335ee|Hitem:"..id..":0:"..(suffix or "0:0:0:0").."|h[Item "..id.."]|h|r" end
local function upgradeLink(id, bonuses, modifiers)
    return itemLink(id, "0:0:0:0:0::90:71:0:16:"..#bonuses..":"..table.concat(bonuses, ":")..(modifiers or ""))
end
local inventory={player={[1]=itemLink(100,"201:202:0:0"),[2]=itemLink(101),[16]=itemLink(102)},
    target={[1]=itemLink(103,"0:203:0:0")}}
function GetInventoryItemLink(unit,slot) return inventory[unit] and inventory[unit][slot] end
local equipment={
    [100]={sockets=2, gems={201,202}, track="Hero",current=6,maximum=6},
    [101]={sockets=0,level=334}, [102]={sockets=0,crafted=2,level=331},
    [103]={sockets=2,gems={0,203}}, [104]={sockets=0},
    [105]={sockets=1,gems={204}}, [106]={sockets=0,track="Myth"},
    [107]={sockets=0,track="Myth",current=8,maximum=6},
    [108]={sockets=0,track="Hero",current=8,maximum=6},
    [109]={sockets=0,track="Myth",current=9,maximum=6},
    [110]={sockets=0,track="Mythic+",trackID=973,current=2,maximum=6},
    [111]={sockets=0,track="Veteran",trackID=972,current=3,maximum=6},
    [112]={sockets=0,track="Explorer",trackID=970,current=1,maximum=6},
    [113]={sockets=0,track="Myth",trackID=978,current=4,maximum=6},
}
local loaded, requested = {}, {}
local enchantNames={}
C_TooltipInfo={GetInventoryItem=function(unit,slot)
    local link=GetInventoryItemLink(unit,slot)
    local id=link and tonumber(link:match("item:%d+:(%d+)"))
    local text=enchantNames[id]
    return {dataInstanceID=7001, lines=text and {{type=1,leftText="|cff00ff00"..format(ENCHANTED_TOOLTIP_LINE,text).."|r"}} or {}}
end}
local function idOf(item) return type(item)=="number" and item or tonumber(item:match("item:(%d+)")) end
C_Item={}
C_LootJournal={GetItemSetItems=function() return {{invType=1},{invType=2}} end}
function C_Item.GetItemSetInfo(id) if id==81 then return "Test set" end end
function C_Item.GetItemInfo(item)
    local id=idOf(item)
    if not equipment[id] and not loaded[id] then return end
    return "Item "..id,itemLink(id),4,321,nil,nil,nil,nil,nil,1000+id,nil,nil,nil,nil,nil,id==106 and 81 or nil
end
function C_Item.GetItemStats(link)
    local item=equipment[idOf(link)]
    if item.missingStats then return end
    if not (item.sockets>0) then return {} end
    return {[item.socketKey or EMPTY_SOCKET_PRISMATIC]=item.sockets}
end
function C_Item.GetItemGemID(link,index)
    local id=idOf(link)
    local item=equipment[id]
    -- Generic GetItemInfo links deliberately lack instance gem data.
    if link==itemLink(id) then return end
    return item.gems and item.gems[index]
end
function C_Item.GetItemGem(link,index)
    local id=C_Item.GetItemGemID(link,index)
    if id and id>0 and loaded[id] then return "Gem "..id,itemLink(id) end
end
function C_Item.GetItemIconByID(item) return 1000+idOf(item) end
function C_Item.RequestLoadItemDataByID(id) requested[id]=(requested[id] or 0)+1 end
function C_Item.GetItemUpgradeInfo(link)
    local item=equipment[idOf(link)]
    if item.track then return {trackString=item.track,trackStringID=item.trackID,currentLevel=item.current,maxLevel=item.maximum} end
end
function C_Item.GetItemQualityColor() return 1,0.82,0 end
C_TradeSkillUI={GetItemCraftedQualityInfo=function(link)
    local quality=equipment[idOf(link)].crafted
    if quality then return {quality=quality,iconChat="Professions-ChatIcon-Quality-Tier"..quality} end
end}
QFXGearBriefDB={ShowGemAndEnchant=true, ShowUpgradeInfo=true, ShowPluginGreenState=greenState,
    EnableGems=true, EnableEnchants=true, CharacterListGems=true, CharacterListEnchants=true,
    InspectListGems=true, InspectListEnchants=true}
if TEST_FOREVER then
    return assert(loadfile("tests/forever_runtime.lua"))(ns, methods, inventory, itemLink, enchantNames, idOf,
        function(value) combat = value end)
end
assert(loadfile("libs/LibStub.lua"))()
assert(loadfile("libs/LibEvent.lua"))()
assert(loadfile("libs/LibSchedule.lua"))()
assert(loadfile("libs/LibItemGem.lua"))()
local itemInfo=LibStub:NewLibrary("LibItemInfo.7000",8)
function itemInfo:GetUnitItemInfo(unit,slot)
    local link=inventory[unit] and inventory[unit][slot]
    if link then return 0,equipment[idOf(link)].level or 321,C_Item.GetItemInfo(link) end
    return 0,0
end
local event=LibStub:GetLibrary("LibEvent.7000")
local schedule=LibStub:GetLibrary("LibSchedule.7000")
local function HasTask(key)
    local tasks=schedule:SearchTask(key)
    return tasks and #tasks>0
end
local gems=LibStub:GetLibrary("LibItemGem.7000")
if useSkin then
    EllesmereUI={RegisterSkin=function(_,fn)
        fn({Shell=function() end,Inset=function() end,Panel=function() end,CloseButton=function() end,
            Font=function(fs) fs:SetFont("eui.ttf",select(2,fs:GetFont()),"") end})
    end,PP={
        perfect=1,
        SnapForES=function(value,scale) return math.floor(value*scale+0.5+0.001)/scale end,
    },PanelPP={
        CreateBorder=function(frame,...) frame.ppBorder=frame.ppBorder or {...} end,
        SetBorderColor=function(frame,...) frame.ppColor={...} end,
    }}
end
for _,lang in ipairs({"enUS","zhTW","zhCN","ruRU"}) do
    assert(loadfile("locales/"..lang..".lua"))("QFXGearBrief",ns)
end
assert(loadfile("EllesmereSkin.lua"))("QFXGearBrief",ns)
assert(loadfile("InspectFonts.lua"))("QFXGearBrief",ns)
assert(loadfile("DisplayStyles.lua"))("QFXGearBrief",ns)
assert(loadfile("GearItemCache.lua"))("QFXGearBrief",ns)
assert(loadfile("GearIcons.lua"))("QFXGearBrief",ns)
assert(loadfile("GearIconLayout.lua"))("QFXGearBrief",ns)
assert(loadfile("GearLevels.lua"))("QFXGearBrief",ns)
assert(loadfile("InspectItems.lua"))("QFXGearBrief",ns)
assert(WOW_PROJECT_ID and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and #ns.InspectItems.Slots == 16)
assert(not ns.Forever and not ns.FixedSettings)
assert(loadfile("InspectUnit.lua"))("QFXGearBrief",ns)
assert(loadfile("InspectUnitGemAndEnchant.lua"))("QFXGearBrief",ns)
local greenStatReads, testGreenStats = 0, nil
local originalGetItemStats = C_Item.GetItemStats
C_Item.GetItemStats = function(...) greenStatReads = greenStatReads + 1; return testGreenStats or originalGetItemStats(...) end
assert(loadfile("PluginGreenState.lua"))("QFXGearBrief",ns)
C_Item.GetItemStats = originalGetItemStats
C_SpecializationInfo={GetSpecialization=function() return 1 end,GetSpecializationInfo=function() return 71,"Arms",nil,123 end,
    GetInspectSpecialization=function() return 72 end}
function GetSpecializationInfoByID() return 72,"Fury",nil,123 end
for _,module in ipairs({"Locale","Compat","Core","Gear"}) do assert(loadfile("Recommendation"..module..".lua"))("QFXGearBrief",ns) end
local recommendations=ns.Recommendations
local function tick(delta)
    clock=clock+delta
    local count=#frames
    for i=1,count do
        local fn=frames[i].scripts.OnUpdate
        if fn then fn(frames[i],delta) end
    end
end
local parent=CreateFrame("Frame")
local panel=ShowInspectItemListFrame("player",parent,321,321)
for row, slot in ipairs({1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17}) do
    assert(panel["item"..row].index == slot, "Paper doll order: left, right, weapons")
end
assert(panel.item1.link==inventory.player[1],"Inventory instance link must survive GetItemInfo")
assert(panel.item1.itemString.text:find("|cffa335ee[Hero 6/6]|r",1,true),"Hero track prefix uses the epic quality color")
local heroColor=panel.item1.levelString.textColor
assert(abs(heroColor[1]-1)<1e-6 and abs(heroColor[2]-.30)<1e-6 and abs(heroColor[3]-1)<1e-6,"Hero level uses the same pink as the icon")
assert(panel.item2.itemString.text:find((ns.L and ns.L.NoUpgradeTrack) or "No upgrade track",1,true))
local qualityColor=panel.item2.levelString.textColor
assert(qualityColor[1]==1 and qualityColor[2]==1 and qualityColor[3]==1,"Untracked gear uses the same white as the icon")
assert(panel.item15.itemString.text:find((ns.L and ns.L.CraftedEquipment) or "Crafted",1,true))
local paletteParent=CreateFrame("Frame")
local paletteInventory=inventory.player
local trackCases={
    {110,"|cff0070dd","Mythic+ 2/6",0,.44,.87},
    {111,"|cff1eff00","Veteran 3/6",.12,1,0},
    {112,"|cffffffff","Explorer 1/6",.62,.62,.62},
    {113,"|cffff7d00","Myth 4/6",1,.50,0},
}
for _,case in ipairs(trackCases) do
    inventory.player={[1]=itemLink(101),[2]=itemLink(case[1])}
    local palettePanel=ShowInspectItemListFrame("player",paletteParent,321,321)
    assert(palettePanel.item2.itemString.text:find(case[2].."["..case[3].."]|r",1,true),"A known track ID takes priority over its localized label")
    local color=palettePanel.item2.levelString.textColor
    assert(abs(color[1]-case[4])<1e-6 and abs(color[2]-case[5])<1e-6 and abs(color[3]-case[6])<1e-6,"Track-colored item levels follow the same palette")
end
inventory.player=paletteInventory
paletteParent:Hide()
panel=ShowInspectItemListFrame("player",parent,321,321)
local stickyWidth = panel.gemBaseWidth
local savedInventory = inventory.player
local savedRequested = {}
for k, v in pairs(requested) do savedRequested[k] = v end
inventory.player = {}
panel = ShowInspectItemListFrame("player",parent,321,321)
assert(panel:GetWidth()==stickyWidth,"A same-target rebuild retains the content width and releases the old socket width")
inventory.player = savedInventory
panel = ShowInspectItemListFrame("player",parent,321,321)
for k in pairs(requested) do requested[k] = nil end
for k, v in pairs(savedRequested) do requested[k] = v end
local qualitySize=useSkin and 11 or 14
assert(panel.item15.itemString.text:find("|A:Professions-ChatIcon-Quality-Tier2:"..qualitySize..":"..qualitySize.."|a",1,true))
assert(panel.item1.levelString.text=="321" and panel.item2.levelString.text=="334","Item levels render as complete continuous strings")
assert(panel.item1.levelDigits==nil and panel.item2.levelDigits==nil,"Item levels no longer use separate per-digit font strings")
assert(panel.item1.levelString:GetStringWidth()~=panel.item2.levelString:GetStringWidth(),"Fixture reproduces the proportional-font width mismatch")
local levelGap=panel.item1.badgeString.point[4]-panel.item1.levelString.point[4]-panel.item1.levelString:GetWidth()
assert(levelGap<=3.5,"Original compact gap between item level and recommendation badge remains unchanged")
local rowPixels=panel.item1:GetHeight()*(useSkin and panel:GetEffectiveScale() or 1)
assert(rowPixels%2==0,"Row centers stay on the same physical pixel grid")
for i=1,16 do
    local row=panel["item"..i]
    assert(row:GetHeight()==panel.item1:GetHeight(),"Uniform row spacing")
    assert(row.levelString:GetWidth()==panel.item1.levelString:GetWidth(),"Shared item-level column")
    assert(row.levelString.justifyH=="LEFT" and row.levelString.justifyV=="MIDDLE","Item levels use continuous left-aligned text")
    assert(row.label.text.wordWrap==false and row.label.text:GetWidth()>=row.label.text:GetStringWidth(),
        "slot labels fit on one line using their measured text widths")
    assert(row.label:GetWidth()==panel.item1.label:GetWidth(),"Slot labels share the same column width")
    if greenState then
        for _, key in ipairs({"ITEM_MOD_HASTE_RATING_SHORT","ITEM_MOD_MASTERY_RATING_SHORT","ITEM_MOD_CRIT_RATING_SHORT","ITEM_MOD_VERSATILITY"}) do
            local prefix = assert(row[key], "Enabled stat prefixes exist")
            local right = prefix.point[2] + prefix:GetWidth()
            assert(row.label:GetWidth() >= right, "Prefix column contains every stat box")
            assert(row.levelString.point[4] >= right + 3, "Item level starts after every stat box with a gap")
        end
    else
        assert(not row.ITEM_MOD_HASTE_RATING_SHORT, "Disabled or unsupported stat prefixes leave slot labels intact")
    end
    assert(row.width==row.itemString.point[4]+row.itemString:GetWidth(),"Each row reserves only its own displayed name width")
    assert(row.itemString.point[4]==panel.item1.itemString.point[4],"Names start in the same column")
    assert(row.itemString.justifyV=="MIDDLE" and row.levelString.justifyV=="MIDDLE" and row.label.text.justifyV=="MIDDLE","Shared vertical text alignment")
end
assert(panel.xicon1.texture.art==1201 and panel.xicon2.texture.art==1202,"Uncached gems render through gem IDs")
assert(panel.xicon1.itemLink=="item:201" and requested[201]==1)
local gemDeadline,gemRequests=panel.gemRetryUntil,requested[201]
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.gemRetryUntil==gemDeadline and requested[201]==gemRequests,
    "unchanged equipment refreshes preserve the gem retry window and pending requests")
assert(panel:GetWidth()>=panel.item1.width+4+16*2+2+36,"All filled gems reserve width")
assert(not panel.xicon1.ppBorder and not panel.xicon1.backdrop,
    "Socketed gems display their icon without a custom gem border or dark backdrop")
local compactParent=CreateFrame("Frame")
compactParent:SetHeight(424)
local compact=ShowInspectItemListFrame("player",compactParent,321,321)
assert(-compact.item1.point[5]+16*compact.item1:GetHeight()<=compact:GetHeight()-10,"Pixel-aligned rows fit the minimum panel height")
compact:Hide()
loaded[201],loaded[202]=true,true
event:event("GET_ITEM_INFO_RECEIVED",201,true)
tick(0.5)
assert(panel.xicon1.itemLink==itemLink(201),"Hydration updates gem tooltip")
inventory.player[2]=itemLink(105,"204:0:0:0")
panel=ShowInspectItemListFrame("player",parent,321,321)
assert(panel.xicon1.point[2]==panel.item1.itemString and panel.xicon3.point[2]==panel.item2.itemString,"First socket follows each equipment name")
assert(panel.xicon1.point[3]=="RIGHT" and panel.xicon1.point[4]==4,"Compact spacing after names")
assert(panel.xicon2.point[2]==panel.xicon1 and panel.xicon2.point[3]=="RIGHT","Additional sockets retain their horizontal spacing")
inventory.player[2]=itemLink(101)
ShowInspectItemListFrame("player",parent,321,321)
local otherParent=CreateFrame("Frame")
local other=ShowInspectItemListFrame("target",otherParent,321,321)
assert(other.xicon1.texture.art=="Interface\\ItemSocketingFrame\\UI-EmptySocket-Prismatic" and other.xicon1.texture.atlas==nil
    and other.xicon2.texture.art==1203,"Empty sockets use the native Prismatic texture while filled sockets keep the gem icon")
assert(not other.xicon1.ppBorder and not other.xicon1.backdrop,
    "Empty sockets use the native socket artwork without our custom frame")
equipment[103].socketKey="EMPTY_SOCKET_RED"
ShowInspectItemListFrame("target",otherParent,321,321)
assert(other.xicon1.texture.art=="Interface\\ItemSocketingFrame\\UI-EmptySocket-Red" and other.xicon2.texture.art==1203,
    "Red empty sockets use their own native color texture and filled positions still show gems")
equipment[103].socketKey=nil
ShowInspectItemListFrame("target",otherParent,321,321)
assert(HasTask(other.gemTaskKey))
panel:Hide()
assert(HasTask(other.gemTaskKey),"Hiding one panel must not cancel another")
panel=ShowInspectItemListFrame("player",parent,321,321)
assert(panel.xicon1:IsShown(),"Reopen shows cached gems")
combat=true
panel:Hide()
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.xicon1:IsShown() and panel.xicon2:IsShown() and not HasTask(panel.gemTaskKey))
inventory.player[1]=itemLink(104)
ShowInspectItemListFrame("player",parent,321,321)
assert(not panel.xicon1:IsShown() and not panel.xicon2:IsShown())
combat=false
inventory.player[1]=itemLink(105,"204:0:0:0")
panel=ShowInspectItemListFrame("player",parent,321,321)
assert(HasTask(panel.gemTaskKey),"New task starts even while removed task is pending cleanup")
assert(panel.xicon1.texture.art==1204 and not panel.xicon2:IsShown(),"Replacing gear clears extra old gems")
inventory.player[1]=itemLink(104)
event:event("UNIT_INVENTORY_CHANGED","player")
tick(0.5)
assert(not panel.xicon1:IsShown(),"No gems remain after changing to unsocketed gear")
loaded[203]=true
event:event("ITEM_DATA_LOAD_RESULT",203,true)
tick(4.1)
assert(other.xicon1.title==ns.L.NoGemSocketed and other.xicon2.itemLink==itemLink(203),"Real empty socket settles")
other.xicon1.scripts.OnEnter(other.xicon1)
assert(GameTooltip.lines[1]==recommendations.L.gems and GameTooltip.lines[2]==ns.L.NoGemSocketed)
assert(GameTooltip.colors[2][1]==1 and GameTooltip.colors[2][2]==0.3 and GameTooltip.colors[2][3]==0.3)
assert(not HasTask(other.gemTaskKey),"Socket retry terminates")
local allocated=created
for i=1,20 do
    ShowInspectItemListFrame("target",otherParent,321,321)
    tick(4.1)
end
assert(created==allocated,"Repeated refreshes reuse icon frames")
ShowInspectItemListFrame("target",otherParent,321,321)
tick(5.5)
assert(other.xicon1.title==ns.L.NoGemSocketed,"Expired retry also settles empty socket state")
other:Hide()
tick(0.25)
event:event("GET_ITEM_INFO_RECEIVED",203,true)
assert(not HasTask(other.gemTaskKey),"Closed panels do not refresh")
local count,info=gems:GetItemGemInfo(inventory.target[1])
assert(count==2 and info[2].link==itemLink(203))
equipment[103].missingStats=true
count,info=gems:GetItemGemInfo(inventory.target[1])
assert(count==2 and info[2].link==itemLink(203),"Missing item stats must not prevent filled gem display")
equipment[103].missingStats=false
inventory.player[2]=itemLink(106)
panel=ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item2.itemString.text:find("|cffff7d00[Myth]|r",1,true),"Track-only info stays valid and uses the Myth orange")

local mythLink = upgradeLink(107, {900,12856,901})
inventory.target[2] = mythLink
other = ShowInspectItemListFrame("target",otherParent,321,321)
assert(other.item2.itemString.text=="|cffff3b3b[Myth 8/6]|r "..mythLink,"Venomforged track prefix is vivid red based on its bonus ID")
local function assertVenomLevel(row)
    local color = row.levelString.textColor
    assert(color[1]==1 and abs(color[2]-59/255)<1e-6 and abs(color[3]-59/255)<1e-6,
        "Venomforged item level matches the red upgrade prefix")
end
assertVenomLevel(other.item2)
inventory.target[2] = nil

inventory.player[2] = upgradeLink(108, {900,12848})
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item2.itemString.text:find("|cffff3b3b[Hero 8/6]|r",1,true),"Venomforged Hero also uses the red track prefix")
assertVenomLevel(panel.item2)
inventory.player[2] = upgradeLink(109, {900}, ":1:9:12856")
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item2.itemString.text:find("|cffff7d00[Myth 9/6]|r",1,true),"A non-Venomforged elevated item keeps the ordinary Myth palette")
assert(panel.item2.levelString.textColor[1]==1 and abs(panel.item2.levelString.textColor[2]-.50)<1e-6,"Ordinary item level colors are not driven by numeric cap comparisons")

inventory.player[2] = upgradeLink(101, {12856})
inventory.player[16] = upgradeLink(102, {13852,900})
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item2.itemString.text:find("|cffff3b3b["..ns.L.VenomforgedEquipment.."]|r",1,true),"Missing-track Venomforged uses the red label")
assert(panel.item15.itemString.text:find("|cffff3b3b["..ns.L.CraftedEquipment.." |A:Professions-ChatIcon-Quality-Tier2:",1,true),"Venomforged crafted label stays visible in red")
assertVenomLevel(panel.item2)
assertVenomLevel(panel.item15)
QFXGearBriefDB.ShowUpgradeInfo=false
panel=ShowInspectItemListFrame("player",parent,321,321)
assertVenomLevel(panel.item15)
assert(panel.item15.itemString.text==inventory.player[16],"Disabled upgrade prefix setting remains respected")
inventory.player[2] = itemLink(106)
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item2.itemString.text==inventory.player[2],"Hidden track text keeps the raw item name and link")
local disabledMythColor=panel.item2.levelString.textColor
assert(abs(disabledMythColor[1]-1)<1e-6 and abs(disabledMythColor[2]-.50)<1e-6 and disabledMythColor[3]==0,
    "Item level remains Myth orange when track text is hidden")
QFXGearBriefDB.ShowUpgradeInfo=true
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item2.itemString.text:find("|cffff7d00[Myth]|r",1,true),"Re-enabling track text restores the cached colored prefix")
local enabledMythColor=panel.item2.levelString.textColor
assert(abs(enabledMythColor[1]-1)<1e-6 and abs(enabledMythColor[2]-.50)<1e-6 and enabledMythColor[3]==0,
    "Showing or hiding track text does not alter item level color")
QFXGearBriefDB.ShowUpgradeInfo=false
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item2.itemString.text==inventory.player[2],"Hiding track text again removes only the prefix")
local rehiddenMythColor=panel.item2.levelString.textColor
assert(abs(rehiddenMythColor[1]-1)<1e-6 and abs(rehiddenMythColor[2]-.50)<1e-6 and rehiddenMythColor[3]==0,
    "Track color remains applied after toggling the prefix off")
inventory.player[16]=itemLink(102):gsub("item:102:0:","item:102:9001:")
ShowInspectItemListFrame("player",parent,321,321)
local enchantPanel=panel.item15.enchantFrame
assert(enchantPanel and enchantPanel:IsShown(),"Actual enchanted gear gets an enchant display")
assert(enchantPanel.currentEnchantText==((ns.L and ns.L.EnchantedEquipment) or "Enchanted"),"Pending enchant is not marked missing")
assert(enchantPanel.tex.atlas=="PetJournal-FavoritesIcon" and enchantPanel:GetWidth()==22 and enchantPanel:GetHeight()==22,"Reuse the enlarged recommendation star")
assert(enchantPanel.enchantState=="unknown" and enchantPanel.tex.vertexColor[2]==0.85,"Unavailable recommendations do not produce a false mismatch")
assert(panel.enchantWaitTooltips[7001] and HasTask(panel.gemTaskKey))
enchantNames[9001]="Radiant Power |A:Professions-ChatIcon-Quality-Tier2:14:14|a"
event:event("TOOLTIP_DATA_UPDATE",7001)
tick(0.5)
assert(enchantPanel.currentEnchantText==enchantNames[9001],"Tooltip hydration resolves localized enchant name and preserves quality atlas")
assert(enchantPanel.itemLink==inventory.player[16],"Enchant hover uses the equipped instance link")
assert(panel:GetWidth()>=panel.item15.width+enchantPanel:GetWidth()+4+36,"Reserve enchant width")
inventory.player[1]=itemLink(100,"201:202:0:0"):gsub("item:100:0:","item:100:9001:")
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item1.enchantFrame.point[2]==panel.xicon2 and enchantPanel.point[2]==panel.item15.itemString,"Stars follow the final gem or the item name")
assert(panel.item1.enchantFrame.point[3]=="RIGHT" and panel.item1.enchantFrame.point[5]==0,"Stars retain vertical centering")
inventory.player[1]=itemLink(104)
ShowInspectItemListFrame("player",parent,321,321)
assert(enchantPanel.point[2]==panel.item15.itemString,"No empty gem column before an enchant")
if useSkin then
    EllesmereUI.GetEnchantText=function() return "EUI enchant name" end
    inventory.player[16]=itemLink(102):gsub("item:102:0:","item:102:9002:")
    ShowInspectItemListFrame("player",parent,321,321)
    assert(enchantPanel.currentEnchantText=="EUI enchant name","Use the installed EUI enchant helper")
    EllesmereUI.GetEnchantText=nil
end
inventory.player[16]=itemLink(102)
ShowInspectItemListFrame("player",parent,321,321)
assert(not enchantPanel:IsShown(),"Removing the enchant clears the old label")
local enchantFrames=created
inventory.player[16]=itemLink(102):gsub("item:102:0:","item:102:9001:")
for i=1,10 do ShowInspectItemListFrame("player",parent,321,321) end
assert(created==enchantFrames and enchantPanel:IsShown(),"Enchant labels are pooled")

local function dataset(slots)
    return {sampleCount=100,statRanges={},gearSlots=slots}
end
local playerData=dataset({[1]={top3={{itemID=999}},bisItems={[104]=true}},[2]={top3={{itemID=106}}},
    [16]={top3={{itemID=999},{itemID=901},{itemID=902}},
        rankedItems={999,901,902,903,904,905,906,907,908,909,910,102},
        enchant={itemID=300,enchantID=9001},enchantList={{itemID=300,name="Recommended",usage=1}}}})
local targetData=dataset({[1]={top3={{itemID=103}},enchant={itemID=301,enchantID=7777}}})
local raidData=dataset({[16]={top3={{itemID=102,bis=true}},enchant={itemID=302,enchantID=9002}}})
QFXGearData={schemaVersion=1,GetRecommendation=function(_,spec,mode) return spec==72 and targetData or mode=="raid" and raidData or playerData end}
recommendations.frames[panel]=true
recommendations.frames[other]=true
if locale:sub(1, 2) == "zh" then
    local prefixKey = "ITEM_MOD_HASTE_RATING_SHORT"
    QFXGearBriefDB.ShowPluginGreenState = not greenState
    event:trigger("INSPECT_GREEN_STATE_CHANGED")
    assert(panel.item1.label:IsShown() == not not greenState, "Switching the setting repaints the existing label")
    assert(panel.item1[prefixKey]:IsShown() ~= not not greenState, "Switching the setting repaints the existing prefixes")
    QFXGearBriefDB.ShowPluginGreenState = greenState
    event:trigger("INSPECT_GREEN_STATE_CHANGED")
    assert(panel.item1.label:IsShown() ~= not not greenState, "Restoring the setting restores the selected label mode")
end
if greenState then
    local row, hidden, oldSecret = panel.item1, {}, issecretvalue
    local flag = row.ITEM_MOD_HASTE_RATING_SHORT
    local oldAlpha = flag.SetAlpha
    function flag:SetAlpha(value) self.testAlpha = value end
    function issecretvalue(value) return rawequal(value, hidden) end
    row.greenStatsLink = nil
    testGreenStats = {ITEM_MOD_HASTE_RATING_SHORT=hidden}
    event:trigger("INSPECT_ITEMFRAME_UPDATED", row)
    assert(flag.testAlpha == 0.05)
    testGreenStats.ITEM_MOD_HASTE_RATING_SHORT = 45
    event:trigger("INSPECT_ITEMFRAME_UPDATED", row)
    assert(flag.testAlpha == 1, "same link retries a restricted stat field")
    flag.SetAlpha, issecretvalue, testGreenStats = oldAlpha, oldSecret, nil
    row.greenStatsLink = nil
    event:trigger("INSPECT_ITEMFRAME_UPDATED", row)
    greenStatReads = 0
    ShowInspectItemListFrame("player", parent, 321, 321)
    assert(greenStatReads == 0, "repeated panel refreshes reuse cached stat flags for unchanged item links")
end
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item1.badgeString.text=="[BIS]" and panel.item2.badgeString.text=="[TOP|cff00e6e61|r]" and panel.item15.badgeString.text=="[TOP|cff00e6e612|r]","Sidebar displays two-digit ranks independently of the upgrade-prefix preference")
combat=true
panel:Hide()
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item1.badgeString.text=="[BIS]" and panel.item15.badgeString.text=="[TOP|cff00e6e612|r]")
assert(enchantPanel:IsShown() and not HasTask(panel.gemTaskKey))
assert(not recommendations.C.Spec("target",true))
combat=false
for i=1,16 do
    local row=panel["item"..i]
    assert(row.badgeString.point[4]==panel.item1.badgeString.point[4] and row.badgeString:GetWidth()==panel.item1.badgeString:GetWidth(),"Recommendation badges share a measured column")
    assert(row.itemString.point[4]==panel.item1.itemString.point[4],"Names start in the same place after differently sized badges")
end
assert(enchantPanel.enchantState=="match" and enchantPanel.tex.vertexColor[1]==0.25 and enchantPanel.tex.vertexColor[2]==1,"Matching enchant uses the recommendation green")
inventory.player[16]=itemLink(102):gsub("item:102:0:","item:102:9002:")
ShowInspectItemListFrame("player",parent,321,321)
assert(enchantPanel.enchantState=="mismatch" and enchantPanel.tex.vertexColor[1]==1 and enchantPanel.tex.vertexColor[2]==0.85 and enchantPanel.tex.vertexColor[3]==0.2,"Wrong enchant uses the yellow warning star")
inventory.player[16]=itemLink(102)
ShowInspectItemListFrame("player",parent,321,321)
assert(enchantPanel:IsShown() and enchantPanel.enchantState=="missing" and enchantPanel.tex.vertexColor[1]==1 and enchantPanel.tex.vertexColor[2]==0.3 and enchantPanel.tex.vertexColor[3]==0.3,"Unenchanted gear still displays a red star")
GameTooltip.lines={}
enchantPanel.scripts.OnEnter(enchantPanel)
assert(GameTooltip.lines[1]==recommendations.L.enchant and GameTooltip.lines[2]==recommendations.L.missingEnchant and GameTooltip.lines[3]==" ","Star tooltip explains an unenchanted item without the unavailable message")
other=ShowInspectItemListFrame("target",otherParent,321,321)
recommendations.data=playerData
do
    targetData.gemTables={primaryGems={{itemID=201,usage=.72}},secondaryGems={{itemID=202,usage=.35}}}
    for i=1,2 do
        GameTooltip.lines={}
        local icon=other["xicon"..i]
        icon.scripts.OnEnter(icon)
        local offset=icon.itemLink and 0 or (GameTooltip.lines[1]==recommendations.L.gems and 2 or 0)
        assert(GameTooltip.lines[offset+2]==recommendations.L.primaryGems and GameTooltip.lines[offset+3]:find("72.0%",1,true))
        assert(GameTooltip.lines[offset+5]==recommendations.L.secondaryGems and GameTooltip.lines[offset+6]:find("35.0%",1,true))
    end
    assert(#GameTooltip.lines==6 and GameTooltip.colors[6][1]==1)
    targetData.gemTables.secondaryGems[1].itemID=203
    GameTooltip.lines={}
    other.xicon2.scripts.OnEnter(other.xicon2)
    assert(#GameTooltip.lines==6 and GameTooltip.colors[6][1]==0.25 and GameTooltip.colors[6][3]==0.35)
    assert(not GameTooltip.lines[6]:find(recommendations.L.equipped,1,true) and GameTooltip.colors[3][1]==1)
    GameTooltip.lines={}
    other.xicon1.scripts.OnEnter(other.xicon1)
    assert(GameTooltip.colors[#GameTooltip.lines][1]==1)
    targetData.gemTables=nil
    GameTooltip.lines={}
    other.xicon2.scripts.OnEnter(other.xicon2)
    assert(#GameTooltip.lines==0)
    local ring=itemLink(102):gsub("item:102:0:","item:102:9002:")
    inventory.target[11]=ring
    targetData.gearSlots[11]={enchantList={{itemID=300,usage=.75},{itemID=301,usage=.12}}}
    targetData.gearSlots[12]={enchant={itemID=300,enchantID=9001}}
    ShowInspectItemListFrame("target",otherParent,321,321)
    local star=other.slotCache[11].row.enchantFrame
    assert(star.enchantState=="mismatch")
    star.scripts.OnEnter(star)
    assert(GameTooltip.lines[2]==recommendations.L.enchantMismatch and GameTooltip.lines[3]==" " and #GameTooltip.lines==5)
    assert(GameTooltip.lines[4]:find("75.0%",1,true) and GameTooltip.lines[5]:find("12.0%",1,true))
    assert(GameTooltip.colors[4][1]==1 and GameTooltip.colors[5][1]==1)
    targetData.gearSlots[11].enchantList[2].enchantID=9002
    GameTooltip.lines={}
    star.scripts.OnEnter(star)
    assert(GameTooltip.colors[5][1]==0.25 and #GameTooltip.lines==5)
    -- Bundled rankings often carry only an item ID, not the equipped effect ID.
    targetData.gearSlots[11].enchantList[2]={itemID=243983,usage=.12}
    inventory.target[11]=ring:gsub(":9002:",":7993:")
    ShowInspectItemListFrame("target",otherParent,321,321)
    GameTooltip.lines={}
    star.scripts.OnEnter(star)
    assert(GameTooltip.colors[5][1]==0.25 and #GameTooltip.lines==5)
    local originalLabel=recommendations.ItemLabel
    recommendations.ItemLabel=function(self,id,...)
        if id==243987 then return "附魔戒指 - 自然之怒" end
        return originalLabel(self,id,...)
    end
    targetData.gearSlots[11].enchantList[3]={itemID=243987,usage=.047}
    star.currentEnchantID=9002
    star.currentEnchantText="附魔戒指 - 自然之怒 |A:Professions-ChatIcon-Quality-Tier2:14:14|a"
    GameTooltip.lines={}
    star.scripts.OnEnter(star)
    assert(#GameTooltip.lines==6 and GameTooltip.colors[5][1]==1 and GameTooltip.colors[6][1]==0.25)
    assert(GameTooltip.lines[6]=="3. 附魔戒指 - 自然之怒 · 4.7%")
    for _,effect in ipairs({7997,7995,7996,7994}) do
        inventory.target[11]=ring:gsub(":9002:",":"..effect..":")
        ShowInspectItemListFrame("target",otherParent,321,321)
        assert(star.currentEnchantID==effect)
        GameTooltip.lines={}
        star.scripts.OnEnter(star)
        assert((GameTooltip.colors[6][1]==0.25)==(effect==7997 or effect==7996),
            "Nature's Fury must not match the other critical strike enchant")
    end
    recommendations.ItemLabel=originalLabel
    targetData.gearSlots[12]=nil
    ShowInspectItemListFrame("target",otherParent,321,321)
    GameTooltip.lines={}
    star.scripts.OnEnter(star)
    assert(star.enchantState=="unknown" and GameTooltip.lines[4]:find("75.0%",1,true))
    inventory.target[11],targetData.gearSlots[11]=nil,nil
    ShowInspectItemListFrame("target",otherParent,321,321)
end
assert(other.item1.badgeString.text=="[TOP|cff00e6e61|r]" and other.item1.enchantFrame.enchant.enchantID==7777,"Inspected unit uses its own specialization, independent of the recommendation owner")
inventory.player[16]=itemLink(102):gsub("item:102:0:","item:102:9002:")
recommendations.mode="raid"
recommendations:RefreshSidebars()
assert(panel.item15.badgeString.text=="[BIS]" and enchantPanel.enchantState=="match","Changing recommendation mode refreshes badges and stars")
assert(not panel.item1.enchantFrame:IsShown(),"A slot without actual or recommended enchant clears its old star")
inventory.player[16]=itemLink(104)
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item15.badgeString.text=="[N/R]" and panel.item15.badgeRanked==false,"Known unlisted equipment has the English N/R badge")
assert(panel.item15.badgeString.textColor[1]==0.55 and panel.item15.badgeString.textColor[2]==0.55 and panel.item15.badgeString.textColor[3]==0.55,"N/R uses gray")
assert(not panel.item1.badgeString.text:find("N/R",1,true),"A slot without ranking data is not mislabeled unranked")
inventory.player[16]=itemLink(102):gsub("item:102:0:","item:102:9002:")
ShowInspectItemListFrame("player",parent,321,321)
assert(panel.item15.badgeString.text=="[BIS]" and panel.item15.badgeString.textColor[2]==1,"Replacing an unlisted item restores its ranked badge and color")
local threeDigitLevelWidth=panel.item1.levelString:GetWidth()
equipment[102].level=1001
ShowInspectItemListFrame("player",parent,321,1001)
assert(panel.item15.levelString.text=="1001" and panel.item15.levelString:GetWidth()==threeDigitLevelWidth,
    "Narrow proportional digits fit the existing shared column without being split into cells")
assert(panel.item15.badgeString.point[4]>=panel.item15.levelString.point[4]+panel.item15.levelString:GetWidth()+2,
    "The recommendation column stays clear of a four-digit level")
equipment[102].level=9999
ShowInspectItemListFrame("player",parent,321,9999)
assert(panel.item15.levelString.text=="9999" and panel.item15.levelString:GetWidth()>threeDigitLevelWidth,
    "Wider four-digit values expand the shared continuous-number column")
assert(panel.item15.badgeString.point[4]>=panel.item15.levelString.point[4]+panel.item15.levelString:GetWidth()+2,
    "The recommendation column follows an expanded four-digit level")
equipment[102].level=331
ShowInspectItemListFrame("player",parent,321,331)
assert(panel.item15.levelString.text=="331" and panel.item1.levelString:GetWidth()==threeDigitLevelWidth,
    "The continuous level column returns to its three-digit width")
QFXGearData=nil
recommendations:RefreshSidebars()
assert(panel.item15.badgeString.text=="" and enchantPanel.enchantState=="unknown","Missing recommendation data clears stale badges without false red stars")
tick(4.1)
combat=true
local old=panel.xicon1 and panel.xicon1.itemLink
event:event("SOCKET_INFO_UPDATE")
assert(not HasTask(panel.gemTaskKey),"No socket task starts in combat")
combat=false
QFXGearBriefDB.CharacterListGems, QFXGearBriefDB.CharacterListEnchants=false,false
ShowInspectItemListFrame("player",parent,321,321)
assert(not panel.xicon1:IsShown(),"Disabled socket setting clears gems")
assert(not enchantPanel:IsShown(),"Disabled gem/enchant setting clears enchant labels")
local originalName, nameSize = panel.title:GetFont()
local originalItem, itemSize = panel.item1.itemString:GetFont()
ChatFontNormal = {GetFont=function() return "chat.ttf" end}
local media = LibStub:NewLibrary("LibSharedMedia-3.0",1)
function media:Fetch(_, key) if key=="Test Font" then return "test.ttf" end end
QFXGearBriefDB.InspectNameFont = "ChatFontNormal"
QFXGearBriefDB.InspectItemFont = "Test Font"
event:trigger("INSPECT_FONTS_CHANGED")
assert(panel.title.font=="chat.ttf" and panel.item1.itemString.font=="test.ttf"
    and panel.item15.itemString.font=="test.ttf" and panel.title.fontSize==nameSize
    and panel.item1.itemString.fontSize==itemSize)
assert(panel.item1.levelString:GetFont()==originalItem, "item font must not change levels")
combat=true
QFXGearBriefDB.InspectNameFont="default"
QFXGearBriefDB.InspectItemFont="Missing font"
event:trigger("INSPECT_FONTS_CHANGED")
assert(panel.title.font=="chat.ttf")
combat=false
event:event("PLAYER_REGEN_ENABLED")
assert(panel.title:GetFont()==originalName and panel.item1.itemString:GetFont()==originalItem)
-- Toggle through Options.lua with both paper dolls already on screen.
for _,key in ipairs({"ITEM_MOD_INTELLECT_SHORT","ITEM_MOD_STRENGTH_SHORT","ITEM_MOD_AGILITY_SHORT",
    "ITEM_MOD_STAMINA_SHORT","STAT_HASTE","STAT_MASTERY","STAT_CRITICAL_STRIKE","STAT_VERSATILITY",
    "STAT_AVOIDANCE","STAT_SPEED","STAT_LIFESTEAL","LEVEL","STAT_AVERAGE_ITEM_LEVEL","HEALTH"}) do _G[key]=key end
function UnitHealthMax() return 1234 end
function AbbreviateLargeNumbers(n) return tostring(n) end
function UnitStat() return 0,500 end
function methods:SetBlendMode() end
function methods:SetFontObject() end
function methods:GetFontObject() return "stock.ttf" end
function methods:SetParent(parent) self.parent=parent end
function methods:SetShown(value) self.shown=value end
assert(loadfile("InspectUnitStats.lua"))("QFXGearBrief",ns)
SlashCmdList = {}
assert(loadfile("Options.lua"))("QFXGearBrief",ns)
event:event("VARIABLES_LOADED")
function itemInfo:GetUnitItemLevel() return 0,321 end
InspectFrame=CreateFrame("Frame")
InspectFrame.unit="target"
ns.SetSetting("ShowCharacterItemSheet",false)
ns.SetSetting("ShowCharacterItemSheet",true)
local character=PaperDollFrame.inspectFrame
assert(character and character:IsShown())
ns.SetSetting("ShowCharacterItemSheet",false)
assert(not character:IsShown())
ns.SetSetting("ShowCharacterItemSheet",true)
assert(character:IsShown() and character==PaperDollFrame.inspectFrame)
ns.SetSetting("ShowInspectItemSheet",false)
ns.SetSetting("ShowInspectItemSheet",true)
local target=InspectFrame.inspectFrame
assert(target and target:IsShown())
inventory.target[2]=itemLink(108)
ns.SetSetting("ShowColoredItemLevelString",true)
assert(character.item2.levelString.textColor[2]==0.82 and target.item2.levelString.textColor[2]==0.82)
ns.SetSetting("ShowColoredItemLevelString",false)
assert(character.item2.levelString.textColor[2]==0.50 and target.item2.levelString.textColor[2]==0.30)
inventory.target[2]=nil
ns.SetSetting("ShowInspectAngularBorder",true)
if not useSkin then assert(target.backdrop.edgeSize==1 and character.backdrop.edgeSize==1) end
ns.SetSetting("ShowInspectAngularBorder",false)
if not useSkin then assert(target.backdrop.edgeSize==16 and character.backdrop.edgeSize==16) end
ns.SetSetting("ShowInspectColoredLabel",false)
assert(target.item16.label.text.textColor[1]==0)
ns.SetSetting("ShowInspectColoredLabel",true)
assert(target.item16.label.text.textColor[1]==0.5)
ns.SetSetting("ShowUpgradeInfo",true)
assert(character.item2.itemString.text:find("[Myth]",1,true))
ns.SetSetting("ShowUpgradeInfo",false)
assert(not character.item2.itemString.text:find("[Myth]",1,true))
ns.SetSetting("ShowInspectItemSetSummary",false)
assert(not character.setSummary:IsShown())
ns.SetSetting("ShowInspectItemSetSummary",true)
assert(character.setSummary:IsShown() and character.setSummary.text=="Test set (1/2)")
ns.SetSetting("ShowItemStats",true)
assert(target.statsFrame:IsShown() and target.expandButton:IsShown() and not character.statsFrame)
ns.SetSetting("ShowItemStats",false)
assert(not target.statsFrame:IsShown() and not target.expandButton:IsShown())
ns.SetSetting("ShowItemStats",true)
assert(target.statsFrame:IsShown())
local col=target.rowLayout.levelWidth
ns.SetSetting("EnableItemLevelInspect",false)
assert(target.item1.levelString:IsShown())
ns.SetSetting("InspectListLevel",false)
assert(not target.item1.levelString:IsShown() and target.rowLayout.levelWidth==0 and character.item1.levelString:IsShown())
ns.SetSetting("InspectListLevel",true)
assert(target.item1.levelString:IsShown() and target.rowLayout.levelWidth==col and col>0)
ns.SetSetting("ShowOwnFrameWhenInspecting",true)
assert(target.inspectFrame:IsShown() and target.statsFrame:GetParent()==target.inspectFrame)
ns.SetSetting("ShowOwnFrameWhenInspecting",false)
assert(not target.inspectFrame:IsShown() and character:IsShown() and target.statsFrame:GetParent()==target)
ns.SetSetting("ShowInspectItemSheet",false)
assert(not target:IsShown() and character:IsShown())
ns.SetSetting("ShowInspectItemSheet",true)
assert(target:IsShown() and not target.inspectFrame:IsShown())
inventory.player[1]=itemLink(100,"201:202:0:0"):gsub("item:100:0:", "item:100:9001:")
inventory.target[1]=inventory.player[1]
ns.SetSetting("CharacterListGems",true)
ns.SetSetting("CharacterListEnchants",true)
local star=character.item1.enchantFrame
assert(character.xicon1:IsShown() and star:IsShown() and target.xicon1:IsShown())
assert(star.point[2]==character.xicon2)
ns.SetSetting("CharacterListGems",false)
assert(not character.xicon1:IsShown() and target.xicon1:IsShown())
assert(star:IsShown() and star.point[2]==character.item1.itemString)
ns.SetSetting("InspectListEnchants",false)
assert(star:IsShown() and not target.item1.enchantFrame:IsShown())
ns.SetSetting("EnableEnchants",false)
assert(not star:IsShown() and target.xicon1:IsShown())
ns.SetSetting("EnableGems",false)
assert(not target.xicon1:IsShown())
ns.SetSetting("EnableEnchants",true)
ns.SetSetting("EnableGems",true)
assert(star:IsShown() and not character.xicon1:IsShown() and target.xicon1:IsShown()
    and not target.item1.enchantFrame:IsShown())
ns.SetSetting("EnableItemLevel",false)
assert(not character.item1.levelString:IsShown() and not target.item1.levelString:IsShown())
assert(target.statsFrame.stat2.Label.text==HEALTH)
assert(star:IsShown() and target.xicon1:IsShown())
ns.SetSetting("CharacterListLevel",false)
ns.SetSetting("EnableItemLevel",true)
assert(not character.item1.levelString:IsShown() and target.item1.levelString:IsShown())
assert(target.statsFrame.stat2.Label.text==STAT_AVERAGE_ITEM_LEVEL)
ns.SetSetting("ShowUpgradeInfo",true)
ns.SetSetting("EnableUpgradeProgress",false)
assert(not character.item2.itemString.text:find("[Myth]",1,true))
ns.SetSetting("EnableUpgradeProgress",true)
assert(character.item2.itemString.text:find("[Myth]",1,true))
ns.SetSetting("EnableGearLists",false)
assert(not character:IsShown() and not target:IsShown())
ns.SetSetting("EnableGearLists",true)
assert(character:IsShown() and target:IsShown() and not character.xicon1:IsShown() and star:IsShown())
combat=true
ns.SetSetting("ShowCharacterItemSheet",false)
assert(character:IsShown())
combat=false
event:event("PLAYER_REGEN_ENABLED")
assert(not character:IsShown())
-- Several sidebar keys queued during combat coalesce into one repaint pass.
ns.SetSetting("ShowCharacterItemSheet", true)
assert(character:IsShown())
local originalShowInspect = ShowInspectItemListFrame
local repaintCalls, targetRepaints = 0, 0
ShowInspectItemListFrame = function(unit, parent, ...)
    repaintCalls = repaintCalls + 1
    if unit == "target" then targetRepaints = targetRepaints + 1 end
    return originalShowInspect(unit, parent, ...)
end
combat=true
ns.SetSetting("ShowCharacterItemSheet", false)
ns.SetSetting("ShowUpgradeInfo", false)
ns.SetSetting("EnableGems", false)
ns.SetSetting("EnableItemLevel", false)
ns.SetSetting("ShowInspectColoredLabel", false)
assert(repaintCalls == 0 and character:IsShown(), "combat setting changes wait for the next repaint")
combat=false
event:event("PLAYER_REGEN_ENABLED")
assert(repaintCalls == 1 and targetRepaints == 1,
    "all sidebar changes queued in combat coalesce into one inspect repaint pass")
assert(not character:IsShown())
ShowInspectItemListFrame = originalShowInspect
ns.SetSetting("ShowCharacterItemSheet", true)
ns.SetSetting("ShowUpgradeInfo", true)
ns.SetSetting("EnableGems", true)
ns.SetSetting("EnableItemLevel", true)
ns.SetSetting("ShowInspectColoredLabel", true)
assert(character:IsShown())
-- Dispatch both the shared inspect pipeline and any direct recommendation
-- listener. A complete result paints one target, never the character sheet.
do
    local coreEvents
    for _,f in ipairs(frames) do
        if f.registered and f.registered.TRAIT_CONFIG_UPDATED then coreEvents=f end
    end
    assert(coreEvents, "recommendation events frame missing")
    function NotifyInspect() end
    function GetRealmName() return "Realm" end
    assert(loadfile("InspectCore.lua"))("QFXGearBrief",ns)
    assert(loadfile("RecommendationPanel.lua"))("QFXGearBrief",ns)
    local previousShow, previousLevel, previousGUID=ShowInspectItemListFrame,itemInfo.GetUnitItemLevel,UnitGUID
    local writes, comparisons, missing, guid=0,0,false,"A"
    function UnitGUID(unit) return unit=="target" and guid or unit end
    function itemInfo:GetUnitItemLevel(unit)
        if missing and unit=="target" then return 1,0 end
        return 0,321,nil,321,false,321
    end
    function ShowInspectItemListFrame(unit,host,...)
        if host==InspectFrame then writes=writes+1
        elseif host==target then comparisons=comparisons+1
        else error("unexpected unrelated repaint") end
        return previousShow(unit,host,...)
    end
    local function ready(id)
        event:event("INSPECT_READY",id)
        if coreEvents.registered.INSPECT_READY then coreEvents.scripts.OnEvent(coreEvents,"INSPECT_READY",id) end
    end
    ready("other")
    target:Hide()
    ready(guid)
    target:Show()
    assert(writes==0, "untracked results cannot reopen closed lists")
    ready(guid)
    assert(writes==1 and target.guid==guid, "untracked result updates an open matching list")
    writes=0
    NotifyInspect("target")
    ready(guid)
    ready(guid)
    tick(.31)
    assert(writes==1 and comparisons==0 and target.itemLevel==321, "one paint per complete result")
    ready("other")
    local oldSecret=issecretvalue
    function issecretvalue(value) return value=="A" end
    ready(guid)
    issecretvalue=oldSecret
    tick(.31)
    assert(writes==1, "secret and unrelated results cannot repaint")
    missing=true
    ready(guid)
    tick(.31)
    tick(.31)
    assert(writes==2, "preview only once during retries")
    missing=false
    tick(.31)
    assert(writes==3 and not HasTask("InspectReady:A"), "late equipment completes the list")
    ready(guid)
    guid="B"
    tick(.31)
    assert(writes==3, "stale scheduled result cannot repaint the next target")
    NotifyInspect("target")
    ready(guid)
    tick(5.1)
    assert(writes==4 and target.guid=="B" and not HasTask("InspectReady:B"), "timeout allows one matching preview")
    writes=0
    QFXGearBriefDB.ShowOwnFrameWhenInspecting=true
    NotifyInspect("target")
    ready(guid)
    tick(.31)
    assert(writes==1 and comparisons==1 and target.guid=="B" and target.inspectFrame:IsShown())
    QFXGearBriefDB.ShowOwnFrameWhenInspecting=false
    combat=true
    ready(guid)
    tick(.31)
    assert(recommendations.sidebarDirty and not target.inspectFrame:IsShown())
    combat=false
    ShowInspectItemListFrame,itemInfo.GetUnitItemLevel,UnitGUID=previousShow,previousLevel,previousGUID
    coreEvents.scripts.OnEvent(coreEvents,"PLAYER_REGEN_ENABLED")
    assert(not recommendations.sidebarDirty)
end
-- Retail artifacts still share the higher weapon level.
local oldRead = itemInfo.GetUnitItemInfo
function itemInfo:GetUnitItemInfo(unit,slot)
    if slot == 16 then return 0,51,"Main",itemLink(102),6 end
    if slot == 17 then return 0,37,"Off",itemLink(101),4 end
    return 0,0
end
inventory.player[16], inventory.player[17] = itemLink(102), itemLink(101)
local weapons = ShowInspectItemListFrame("player",CreateFrame("Frame"),51,51)
assert(weapons.item15.levelString.text=="51" and weapons.item16.levelString.text=="51")
itemInfo.GetUnitItemInfo = oldRead
local secretValue={}
function issecretvalue(value) return rawequal(value,secretValue) end
UnitName=function() return secretValue end
UnitLevel=function() return secretValue end
GetInventoryItemLink=function() return secretValue end
function itemInfo:GetUnitItemInfo() return 0,secretValue,secretValue,secretValue,secretValue end
panel=ShowInspectItemListFrame("player",parent,321,321)
assert(panel.title.text=="" and panel.slotCache[1].level==0 and panel.slotCache[1].link==nil,
    "restricted unit names, levels and inventory data never enter the sidebar snapshot")
print("PASS inspect display "..locale.." "..(useSkin and "EllesmereUI" or "native").."; green prefixes="..tostring(not not greenState)..", compact layout, BIS/TOP badges, enchant stars, hydration, swaps, unit isolation and pooling")
