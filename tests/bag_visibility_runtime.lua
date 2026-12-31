-- One isolated runtime per host. Exercise the actual provider hooks, coalesced
-- refresh and arrow renderer, counting calls before the item/score caches.
local host = ...
local combat, queued, shown, parentVisible = false, nil, true, true
local reads, paints, checks = 0, 0, 0
local function noop() end
function InCombatLockdown() return combat end
C_Timer = {NewTimer=function(_, callback)
    assert(not queued, "refresh should be coalesced")
    queued = callback
    return {}
end}
function hooksecurefunc(target, method, post)
    local original = target[method]
    target[method] = function(...)
        original(...)
        post(...)
    end
end
local frame = {}
function CreateFrame(_, _, parent)
    return setmetatable({parent=parent, level=10}, {__index=frame})
end
function frame:GetParent() return self.parent end
function frame:GetFrameLevel() return self.level end
function frame:SetFrameLevel(level) self.level=level end
function frame:IsShown() return self.parent ~= nil or shown end
function frame:IsVisible() return shown and parentVisible end
function frame:HookScript(name, fn)
    assert(name=="OnShow" and not self.onShow and not combat, "install only one combat-safe show hook")
    self.onShow=fn
end
function frame:CreateTexture(_,_,_,order)
    local tex = {SetBlendMode=noop, SetAtlas=noop, SetPoint=noop, SetVertexColor=noop,
        SetSize=noop, SetAllPoints=noop, ClearAllPoints=noop, Hide=function(t) t.shown=false end,
        SetShown=function(t,value) t.shown=value end}
    if order==7 then self.parent.arrowLayer=self; self.arrow=tex end
    return tex
end
frame.SetAllPoints=noop
local C = {Number=function(n) if type(n)=="number" then return n end end, Safe=function() return true end}
local R = {C=C}
local ns = {Forever=TEST_FOREVER, RecommendationCompat=C, Recommendations=R}
if TEST_FOREVER then ns.ForeverUpgrades=R end
function R:IsGearUpgrade(value)
    checks=checks+1
    return value=="new"
end
function R:BagDisplayState() return true end
function R:InvalidateUpgradeBags(bags) self:RequestGearUpgradeDisplay(bags or true) end
function R:InvalidateGearUpgrades() self:RequestGearUpgradeDisplay() end
C_Item={GetItemInfoInstant=function(link)
    return 1,nil,nil,link=="potion" and "" or "INVTYPE_HEAD"
end}
function ns.PaintGearLevel(button, kind, link)
    assert(kind=="Bag")
    paints=paints+1
    button.text=link
end
local window, rows, links = CreateFrame(), {}, {}
local class = {Update=noop, OnUpdateButton=noop}
local module = {BagFrame=window, UpdateSlot=noop}
local function readLink(index)
    reads=reads+1
    return links[index]
end
C_Container={GetContainerItemLink=function(bag, index) return readLink(bag*30+index) end,
    GetContainerNumSlots=function(bag) return bag<=3 and 30 or 0 end}
local lookups, widget, init, filter = 0
if host=="Native" then
    ContainerFrameCombinedBags=window
    window.UpdateItems=noop
    function window:EnumerateValidItems() return ipairs(rows) end
elseif host=="NDui" then
    NDui_Backpack=window
    window.buttonClass,window.buttons=class,rows
elseif host=="ElvUI" then
    ElvUI_ContainerFrame=window
    window.Bags={[0]={},{},{},{}}
    ElvUI={{GetModule=function() return module end}}
elseif host=="Bagnon" then
    Bagnon={ContainerItem=class}
elseif host=="ArkInventory" then
    local map={}
    for id=0,3 do map[id]={loc_id_window=1,bag_id_window=id+1} end
    ArkInventory={
        Const={Location={Bag=1}}, Global={Location={{}},Map={Blizzard=map}},
        Frame_Main_Get=function() return window end, Frame_Item_Update_Level=noop,
        ContainerItemNameGet=function(_,bag,slot)
            lookups=lookups+1
            return nil,rows[(bag-1)*30+slot]
        end,
        Frame_Item_GetDB=function(b) return {h=readLink(b.index)} end,
    }
elseif host=="Baganator" then
    frame.SetSize,frame.Hide=noop,noop
    Baganator={API={
        RegisterCornerWidget=function(_,_,u,i) widget,init=u,i end,
        RegisterUpgradePlugin=function(_,_,fn) filter=fn end,
    }}
else error(host) end
for index=1,120 do
    local b=CreateFrame("Button",nil,window)
    rows[index],links[index]=b,"new"
    local bag,slot=math.floor((index-1)/30),(index-1)%30+1
    b.slotId,b.bagId,b.BagID,b.SlotID=slot,bag,bag,slot
    if ArkInventory then b.index=index; b.ARK_Data={loc_id=1,blizzard_id=bag,slot_id=slot} end
    if window.Bags then window.Bags[bag][slot]=b end
    b.containerFrame,b.bagFrame=window,window
    function b:GetBag() return self.bagId end
    function b:GetBagID() return self.bagId end
    function b:GetID() return self.slotId end
    b.info=setmetatable({},{__index=function(_,key)
        if key=="hyperlink" then return readLink(index) end
    end})
    local function lookup(_,key)
        if key=="itemLink" then return readLink(index) end
        return frame[key]
    end
    if host=="Bagnon" then class.__index=frame; setmetatable(b,class)
    else setmetatable(b,{__index=lookup}) end
end
for _,file in ipairs({"GearItemCache","DisplayStyles","BagSlotAdapters","RecommendationUpgradeDisplay"}) do
    assert(loadfile(file..".lua"))("QFXGearBrief",ns)
end
local function flush(event)
    R:GearUpgradeOnEvent(event)
    local callback=assert(queued)
    queued=nil
    callback()
end
local function hostUpdate()
    if host=="Native" then
        ns.RecordBagLink(rows[1],shown and links[1] or "stale")
        window:UpdateItems()
    else
        for i,b in ipairs(rows) do
            if ArkInventory then ArkInventory.Frame_Item_Update_Level(b)
            elseif host=="NDui" then class.OnUpdateButton(b,{link=links[i]})
            elseif host=="Bagnon" then class.Update(b)
            else module:UpdateSlot(window,b.bagId,b.slotId) end
            if not TEST_FOREVER and host~="NDui" then assert(ns.BagSlots.Route(b,links[i])) end
        end
    end
end
local function check(button, value)
    local layer=assert(button.arrowLayer)
    assert(button.text==value and layer.arrow.shown==(value=="new") and layer.arrow.shadow.shown==layer.arrow.shown)
    assert(layer:GetParent()==button and layer:GetFrameLevel()>button:GetFrameLevel())
end
local function reopen()
    shown,parentVisible=true,true
    if window.onShow then window.onShow(window) end
    for _,b in ipairs(rows) do if b.onShow then b.onShow(b) end end
end
flush("PLAYER_LOGIN")
if Baganator then
    local ready,revision=true,0
    function R:BagDisplayState(link)
        if link=="paired" then return true,16,revision end
        return ready
    end
    function R:BagGroupRevision(group) assert(group==16); return revision end
    local corners,items={},{}
    for i,b in ipairs(rows) do
        corners[i]=init(b)
        items[i]={itemLocation={bagID=b.bagId,slotIndex=b.slotId},itemLink="new"..i}
        widget(corners[i],items[i])
    end
    local start=os.clock()
    paints,checks=0,0
    for pass=1,100 do
        items[1].itemLink=pass%2==1 and "new" or "old"
        R:GearUpgradeOnEvent("BAG_UPDATE",0)
        for i,item in ipairs(items) do
            widget(corners[i],item)
            assert(filter(item.itemLink)==(item.itemLink=="new"))
        end
        flush("BAG_UPDATE_DELAYED")
        local c=corners[1]
        assert(c.upgradeArrow.shown==(pass%2==1) and c.upgradeArrow.shadow.shown==c.upgradeArrow.shown)
        assert(c.arrowLayer:GetParent()==c.overlay and c.arrowLayer:GetFrameLevel()>c.overlay:GetFrameLevel())
    end
    assert(paints==100 and checks==2,"alternating two links reuses both positive and negative decisions")
    print(("Bag delta %s/Baganator: 12000 searches, paints=%d checks=%d %.2fms")
        :format(TEST_FOREVER and "Forever" or "Retail",paints,checks,(os.clock()-start)*1000))
    checks=0
    assert(not filter("only-search") and not filter("only-search") and checks==1)
    items[1].itemLink="only-search"
    widget(corners[1],items[1])
    assert(checks==1 and not corners[1].upgradeArrow.shown,"the corner reuses a previous search")
    ready=false
    assert(not filter("pending") and not filter("pending") and checks==3)
    ready=true
    assert(not filter("pending") and not filter("pending") and checks==4)
    assert(not filter("paired") and not filter("paired") and checks==5)
    revision=1
    assert(not filter("paired") and checks==6,"partner changes must invalidate cached searches")
    combat=true
    assert(not filter("new") and checks==6)
    combat=false
    flush("PLAYER_EQUIPMENT_CHANGED")
    assert(filter("new") and checks==7,"equipment changes discard the previous verdict")
    for i=1,1000 do filter("evict"..i) end
    assert(filter("new") and checks==1008,"search cache must stay bounded")
    combat=true
    R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
    assert(not filter("new"))
    combat=false
    flush("PLAYER_REGEN_ENABLED")
    items[1].itemLink="new"
    widget(corners[1],items[1])
    assert(corners[1].upgradeArrow.shown and filter("new") and checks==1008,
        "combat exit restores the corner and search without dropping the shared decision")
    print("PASS Baganator search, pending items, group revisions, combat and eviction",TEST_FOREVER)
    return
end
if host=="Bagnon" then hostUpdate() end
for _,b in ipairs(rows) do check(b,"new") end
local first=rows[1]
local layer=first.arrowLayer
local function reset() reads,paints,checks=0,0,0 end
local function changed(bag)
    R:GearUpgradeOnEvent("BAG_UPDATE",bag)
    flush("BAG_UPDATE_DELAYED")
end
reset()
lookups=0
local startOpen=os.clock()
for i=1,100 do
    links[1]=i%2==1 and "old" or "new"
    changed(0)
    check(first,links[1])
end
assert(reads==3000 and paints==100 and checks==1, "only the first appearance of the second link needs scoring")
assert(lookups==0,"stable ArkInventory windows should reuse all mapped buttons")
print(("Bag delta %s/%s: 120 slots, 100 single changes, reads=%d paints=%d checks=%d %.2fms")
    :format(TEST_FOREVER and "Forever" or "Retail",host,reads,paints,checks,(os.clock()-startOpen)*1000))
reset()
for i=1,100 do
    links[1]="item:100:"..i
    changed(0)
end
assert(checks==100 and paints==100,"distinct links with the same base ID must score independently")
reset()
for i=1,100 do
    links[1],links[31]=links[31],links[1]
    R:GearUpgradeOnEvent("BAG_UPDATE",0)
    changed(1)
    check(first,links[1])
    check(rows[31],links[31])
end
assert(checks==0 and paints==200,"cached swaps across bags must update both buttons without scoring")
links[1]="new"
changed(0)
reset()
links[31]="potion"
changed(1)
check(rows[31],"potion")
assert(checks==0 and paints==1, "non-equipment must clear stale arrows without scoring")
changed(1)
assert(checks==0 and paints==1, "stack size changes do not repaint identical links")
reset()
links[31],links[62]=nil,"old"
R:GearUpgradeOnEvent("BAG_UPDATE",1)
R:GearUpgradeOnEvent("BAG_UPDATE_DELAYED")
changed(2)
assert(reads==60 and paints==2 and checks==0, "coalesced changes keep both containers and clear the old slot")
check(rows[31],nil)
check(rows[62],"old")
reset()
links[31],links[62]="new","new"
flush("BAG_UPDATE_DELAYED")
assert(reads==120 and paints==2 and checks==0, "missing bag IDs fall back to comparing every visible slot")
reset()
links[50]="old"
hostUpdate()
changed(1)
assert(paints==1 and checks==0, "host callbacks and delayed pass must not score the same change twice")
check(rows[50],"old")
reset()
links[50]="new"
R:GearUpgradeOnEvent("BAG_UPDATE",0)
R:GearUpgradeOnEvent("BAG_UPDATE_DELAYED")
flush("PLAYER_EQUIPMENT_CHANGED")
assert(paints==120 and checks==1, "full invalidation wins over a queued partial refresh")
check(rows[50],"new")
reset()
for pass=1,100 do
    combat=true
    R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
    assert(not layer.arrow.shown and not layer.arrow.shadow.shown)
    combat=false
    flush("PLAYER_REGEN_ENABLED")
    check(first,"new")
end
assert(checks==0 and paints==12000,"combat exit restores visuals without rescoring unchanged links")
combat=true
R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
links[1]="loot"
R:GearUpgradeOnEvent("BAG_UPDATE",0)
R:GearUpgradeOnEvent("BAG_UPDATE_DELAYED")
assert(not queued and checks==0)
combat=false
flush("PLAYER_REGEN_ENABLED")
check(first,"loot")
assert(checks==1,"a new link looted during combat needs one decision")
links[1]="new"
combat=true
R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
R:GearUpgradeOnEvent("PLAYER_TALENT_UPDATE")
combat=false
flush("PLAYER_REGEN_ENABLED")
assert(checks==2,"talent changes invalidate the previously cached link")
check(first,"new")
local start=os.clock()
for _,hiddenParent in ipairs({false,true}) do
    shown,parentVisible=hiddenParent,not hiddenParent
    reads,paints,checks=0,0,0
    for pass=1,100 do flush("BAG_UPDATE_DELAYED") end
    flush("PLAYER_EQUIPMENT_CHANGED")
    hostUpdate()
    assert(reads==0 and paints==0 and checks==0 and not queued, "hidden bag touched an item or queued another refresh")
    links[1]=hiddenParent and "new" or "old"
    if hiddenParent then first.level=first.level+10 end
    reopen()
    assert(paints==120 and checks==(hiddenParent and 1 or 2), "reopening scores each distinct link once")
    check(first,links[1])
    assert(first.arrowLayer==layer)
end
print(("Bag visibility %s/%s: 120 slots x 2 x 100 hidden passes, reads=0 paints=0 checks=0, including reopen %.2fms")
    :format(TEST_FOREVER and "Forever" or "Retail",host,(os.clock()-start)*1000))
shown=false
combat=true
R:GearUpgradeOnEvent("PLAYER_REGEN_DISABLED")
links[1]=nil
hostUpdate()
combat=false
reads,paints,checks=0,0,0
flush("PLAYER_REGEN_ENABLED")
assert(reads==0 and paints==0 and checks==0)
reopen()
assert(checks==0,"reopening after hidden combat reuses cached results")
check(first,nil)
check(rows[2],"new")
if ArkInventory then
    local ark=ArkInventory
    local size=C_Container.GetContainerNumSlots
    local function expectMaps(count)
        lookups=0
        changed(0)
        assert(lookups==count,("ArkInventory expected %d lookups, got %d"):format(count,lookups))
    end
    expectMaps(120)
    expectMaps(0)
    C_Container.GetContainerNumSlots=function(id) return id==2 and 29 or size(id) end
    expectMaps(29)
    check(rows[90],nil)
    expectMaps(0)
    C_Container.GetContainerNumSlots=size
    expectMaps(30)
    check(rows[90],"new")
    ark.Global.Map.Blizzard[1]={loc_id_window=1,bag_id_window=2}
    expectMaps(30)
    ark.Global.Location[1].isOffline=true
    expectMaps(120)
    check(rows[32],nil)
    ark.Global.Location[1].isOffline=false
    expectMaps(120)
    check(rows[32],"new")
    local lookup=ark.ContainerItemNameGet
    ark.ContainerItemNameGet=function(...)
        local _,b=lookup(...)
        if b~=rows[2] then return nil,b end
    end
    ark.Global.Map.Blizzard[0]={loc_id_window=1,bag_id_window=1}
    expectMaps(30)
    ark.ContainerItemNameGet=lookup
    expectMaps(30)
    expectMaps(0)
    local old=rows[2]
    local b=CreateFrame("Button",nil,window)
    b.index,b.ARK_Data=2,old.ARK_Data
    rows[2]=b
    ark.Frame_Item_Update_Level(b)
    expectMaps(30)
    check(b,"new")
    links[2]="old"
    expectMaps(0)
    check(b,"old")
    rows[2]=old
    links[2]="new"
    ark.Global.Map.Blizzard[0]={loc_id_window=1,bag_id_window=1}
    expectMaps(30)
    check(old,"new")
    check(b,nil)
    expectMaps(0)
    print("PASS ArkInventory mapping, bag resize, offline switch, incomplete scan and recycling",TEST_FOREVER)
end
