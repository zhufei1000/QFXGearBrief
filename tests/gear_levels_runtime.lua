local locale = ...
local ns, hooks, filters = {}, {}, {}
local secret, combat, now, guid = {}, false, 0, "A"
local link = "|cff123456|Hitem:100:0|h[Armor]|h|r"
local function noop() end
local m = {}
function m:CreateFontString() self.font = CreateFrame(); return self.font end
function m:CreateTexture() return CreateFrame() end
function m:SetText(text) self.text = text end
function m:GetText() return self.text end
-- The shared Blizzard ItemButtonMixin defines GetBagID even on non-bag buttons.
function m:GetBagID() return self.bagID end
function m:GetID() return self.id end
function m:GetScript(event) return self[event] end
function m:SetTexture(texture) self.texture = texture end
function m:GetTexture() return self.texture end
function m:SetShown(shown) self.hidden = not shown end
m.CreateLine = m.CreateTexture
function m:GetValue() return self.value or 1 end
function m:HasFocus() return false end
m.Raise = noop
function m:GetName() return self.name end
function m:GetParent() return self.parent end
function m:Hide() self.hidden = true end
function m:Show() self.hidden = false end
function m:IsShown() return not self.hidden end
function m:IsForbidden() return false end
function m:SetWidth(width) self.width = width end
function m:SetSize(width, height) self.width, self.height = width, height end
function m:SetFont(_, size, flags) self.size, self.flags = size, flags end
function m:SetPoint(point, anchor, relative, x, y) self.point, self.anchor, self.relative, self.x, self.y = point, anchor, relative, x, y end
function m:SetTextColor(r,g,b) self.red, self.green, self.blue = r,g,b end
function m:SetScript(event, fn) self[event] = fn end
m.HookScript = m.SetScript
function m:GetWidth() return 720 end
function m:GetHeight() return 490 end
function m:GetFrameLevel() return 1 end
function m:GetStringWidth() return 110 end
function m:GetFont() return "stock.ttf", 14 end
function m:GetEffectiveScale() return 1 end
function m:GetNormalTexture() return CreateFrame() end
function m:GetFontString() return CreateFrame() end
function CreateFrame(_, name, parent)
    local obj = setmetatable({name=name, parent=parent}, {__index=function(_, k)
        if m[k] then return m[k] end
        if k:match("^Set") or k:match("^Enable") or k:match("^Register") or k:match("^Clear") then return noop end
    end})
    if name then _G[name] = obj end
    return obj
end
function GetLocale() return locale end
function GetTime() return now end
time = GetTime
function UnitGUID() return guid end
function UnitIsPlayer() return true end
function UnitIsUnit() return false end
function UnitIsVisible() return true end
function CanInspect() return true end
function InCombatLockdown() return combat end
function issecretvalue(v) return rawequal(v, secret) end
function GetInventoryItemLink(_, slot) if slot == 1 then return link end end
function hooksecurefunc(name, fn) hooks[name] = fn end
function NotifyInspect(unit) assert(unit=="mouseover"); hooks.NotifyInspect(unit) end
function UnitName() return "Test","Realm" end
function UnitClass() return "Mage", "MAGE" end
function UnitLevel() return 90 end
function UnitHealthMax() return 10 end
MerchantFrameItem_UpdateQuality = noop
STANDARD_TEXT_FONT, STAT_AVERAGE_ITEM_LEVEL = "stock.ttf", "Item level"
tinsert, tremove, max, min, floor, abs, format = table.insert, table.remove, math.max, math.min, math.floor, math.abs, string.format
strmatch = string.match
SlashCmdList = {}
UIParent, PaperDollFrame, CharacterHeadSlot, InspectHeadSlot, InspectFrame = CreateFrame(), CreateFrame(), CreateFrame(), CreateFrame(), CreateFrame()
InspectFrame.unit = "target"
C_Item = {
    GetItemInfoInstant = function(item) return 100, "", "", item:find("item:101") and "" or "INVTYPE_HEAD" end,
    GetDetailedItemLevelInfo = function(item) return item:find("item:102") and 501 or 450 end,
    GetItemInfo = function() return "Armor",link,4 end,
    GetItemQualityColor = function() return 0.3,0,1 end,
}
C_Container = {GetContainerItemLink=function(tab,slot) assert(tab==15 and slot==8); return link end}
ChatFrameUtil = {
    AddMessageEventFilter=function(k,v) assert(not filters[k]); filters[k]=v end,
    RemoveMessageEventFilter=function(k,v) assert(filters[k]==v); filters[k]=nil end,
}
local timer, onUnit
C_Timer = {After=function(delay, fn) if delay == 0 then fn() else timer = fn end end}
Enum = {TooltipDataType = {Unit=2}}
TooltipDataProcessor = {AddTooltipPostCall=function(_, fn) onUnit=fn end}
GameTooltip = CreateFrame()
function GameTooltip:IsOwned(owner) return self.owner == owner end
function GameTooltip:SetOwner(owner) self.owner, self.link, self.caption = owner, nil, nil end
function GameTooltip:SetHyperlink(value) self.link = value end
function GameTooltip:AddLine(text) self.caption = text end
function GameTooltip:Hide() self.hidden, self.owner = true, nil end
EMPTY_SOCKET_PRISMATIC = "Prismatic socket"
function GameTooltip:GetUnit() return "Test", "mouseover" end
function GameTooltip:NumLines() return self.left and 2 or 1 end
function GameTooltip:AddDoubleLine(left,right)
    self.left, self.right = left, right
    GameTooltipTextLeft2 = CreateFrame()
    GameTooltipTextLeft2:SetText(left)
end
for _, file in ipairs({"libs/LibStub","libs/LibEvent","libs/LibSchedule","libs/LibItemInfo","libs/QFXWidgets",
    "locales/enUS","locales/zhCN","locales/zhTW","locales/ruRU","DisplayStyles","Options","GearItemCache","GearIcons","ItemLevel","GearDurability","InspectCore","GearIconLayout",
    "GearLevels","MouseInspect","InspectFonts","ManagerBridge","SettingsWindow"}) do
    assert(loadfile(file..".lua"))("QFXGearBrief", ns)
end
local e = LibStub:GetLibrary("LibEvent.7000")
ChatFontNormal = CreateFrame()
local media = LibStub:NewLibrary("LibSharedMedia-3.0",1)
function media:List() return {"ChatFontNormal","My Font","Missing Font"} end
function media:Fetch(_, name) if name=="My Font" then return "custom.ttf" end end
C_UIFileAsset = {IsKnownFile=function(path) return path ~= "bad.ttf" end}
local registeredFont
function media.RegisterCallback(_, event, fn) assert(event=="LibSharedMedia_Registered"); registeredFont=fn end
local choices = ns.InspectFontChoices()
assert(choices==ns.InspectFontChoices())
registeredFont("LibSharedMedia_Registered","font")
assert(choices~=ns.InspectFontChoices())
assert(#choices==3 and choices[1].value=="default" and choices[2].value=="ChatFontNormal"
    and choices[3].value=="My Font", "deduplicate fonts and skip missing paths")
local fetch=media.Fetch
media.Fetch=function() error("provider removed") end
assert(#ns.InspectFontChoices()==2)
media.Fetch=fetch
do
    for _, bag in ipairs({true,false}) do
        QFXGearBriefDB = {ShowBagSlotString=bag, ShowItemSlotString=not bag}
        e:event("VARIABLES_LOADED")
        assert(QFXGearBriefDB.EnableSlotText and QFXGearBriefDB.EnableSlotTextBag==bag
            and QFXGearBriefDB.EnableSlotTextBank~=bag)
        QFXGearBriefDB.EnableSlotText=false
        QFXGearBriefDB.EnableSlotTextBag=not bag
        e:event("VARIABLES_LOADED")
        assert(not QFXGearBriefDB.EnableSlotText and QFXGearBriefDB.EnableSlotTextBag~=bag)
    end
end
QFXGearBriefDB = {EnableItemLevelTrade=false, ShowItemSlotString=false}
e:event("VARIABLES_LOADED")
UISpecialFrames = {}
C_AddOns = {GetAddOnMetadata = function() return "test" end}
local routed = 0
QFXAddonManagerAPI = {OpenAddonSettings=function() routed = routed + 1; return true end}
local controls, shortcuts, W = {}, {}, ns.QFXWidgets
local row = W.DualRow
function W:DualRow(parent, y, left, right)
    if left.destination then shortcuts[left.destination] = right.onClick end
    controls[left.text] = left
    if right then controls[right.text] = right end
    local frame, height = row(self, parent, y, left, right)
    if left.type=="color" then left.testSwatch=frame._leftRegion._control end
    if right and right.type=="color" then right.testSwatch=frame._rightRegion._control end
    left.testFrame, left.testRight = frame, right
    return frame, height
end
ns.SettingsFrame:OnShow()
assert(ns.SettingsFrame.launcher and not QFXGearBriefSettingsWindow)
local tolerance = 1
ns.Recommendations = {L={upgradeToleranceStatus="%g"}, GetUpgradeTolerance=function() return tolerance end,
    SetUpgradeTolerance=function(_,v) tolerance=v; return true end}
SlashCmdList.QFXGearBrief("")
local window = QFXGearBriefSettingsWindow
do
    local dialog
    local copy = W.CopyDialog
    function W:CopyDialog(text, options)
        dialog = copy(self, text, options)
        return dialog
    end
    window.commandButton:OnClick()
    assert(dialog.editBox:GetText() == "/gearbrief" and dialog:IsShown())
    dialog:Close()
    local first = dialog
    first.editBox:SetText("changed")
    window.commandButton:OnClick()
    assert(dialog ~= first and dialog:IsShown() and not first:IsShown()
        and dialog.editBox:GetText() == "/gearbrief",
        "each open gets a fresh command dialog with the current command text")
    dialog:Close()
    assert(not dialog:IsShown())
    W.CopyDialog = copy
end
local valid, missing = ns.QFXWidgets:ValidateAddonWindow(window)
assert(valid, table.concat(missing,", "))
assert(window.active=="quick" and not window.pages.panel and routed==0)
assert(not controls[ns.L.UpgradeThreshold])
for _,key in ipairs({"itemlevel","slots","durability","progress","enchants","gems","panel"}) do
    shortcuts[key]()
    assert(window.active==key and window.nav.buttons[key]._selected)
end
do
    local odd = controls[ns.L.EnableItemLevelInspect]
    assert(odd and odd.testFrame and odd.testRight and odd.testRight._qfxEmptyCell
        and odd.testRight.type == "label" and odd.testRight.text == "",
        "the odd narrow toggle gets the shared empty right cell")
    local oddFrame = odd.testFrame
    assert(oddFrame._leftRegion.width == math.floor(oddFrame.width / 2)
        and oddFrame._rightRegion.width == math.floor(oddFrame.width / 2)
        and oddFrame._leftRegion._control and not oddFrame._rightRegion._control,
        "odd narrow row keeps its control in the left half-column and leaves the right cell empty")
    local pairedFrame = controls[ns.L.EnableItemLevelPaperDoll].testFrame
    assert(pairedFrame._leftRegion.width == math.floor(pairedFrame.width / 2)
        and pairedFrame._rightRegion._control,
        "the preceding paired row keeps both columns")
    for _,cfg in pairs(controls) do
        if cfg.wide and cfg.testFrame then
            assert(cfg.testFrame._leftRegion.width == cfg.testFrame.width and cfg.testRight == nil,
                "intentionally wide rows still span both columns")
        end
    end
end
ns.OpenNativeSettings("mouse")
assert(window.active=="itemlevel")
ns.OpenNativeSettings("upgrades")
do
    local master = controls[ns.L.EnableSlotText]
    local toggle = controls[ns.L.EnableItemLevelBag]
    assert(master.type=="toggle" and not master.getValue() and W:IsDisabled(toggle))
    master.setValue(true)
    assert(toggle.getValue() and not W:IsDisabled(toggle))
    assert(not ns.GetSetting("EnableSlotTextTrade"))
    toggle.setValue(false)
    assert(not ns.GetSetting("EnableSlotTextBag") and ns.GetSetting("EnableItemLevelBag"))
    toggle.setValue(true)
    combat = true
    toggle.setValue(false)
    assert(toggle.getValue() and W:IsDisabled(toggle))
    combat = false
end
do
    local position, size, level = controls[ns.L.UpgradeArrowPoint], controls[ns.L.UpgradeArrowSize], controls[ns.L.UpgradeArrowLevel]
    assert(position.getValue()=="AUTO" and #position.order==10 and size.getValue()==22 and level.getValue()==1)
    position.setValue("LEFT")
    size.setValue(24)
    level.setValue(4)
    combat = true
    level.setValue(2)
    assert(position.getValue()=="LEFT" and size.getValue()==24 and level.getValue()==4)
    combat = false
end
local threshold = controls[ns.L.UpgradeThreshold]
threshold.setValue(2.5)
combat = true
threshold.setValue(3)
assert(tolerance==2.5 and W:IsDisabled(threshold))
combat = false
SlashCmdList.QFXGearBrief("manager")
assert(routed==1)
local quickMaster = controls[ns.L.EnableItemLevel]
for _,key in ipairs({"itemlevel","slots","durability","progress","enchants","gems","panel","upgrades","quick"}) do
    assert(ns.OpenNativeSettings(key) and window.active==key and window.pages[key].scroll)
    combat=true
    window:OnEvent("PLAYER_REGEN_DISABLED")
    combat=false
    window:OnEvent("PLAYER_REGEN_ENABLED")
    assert(not ns.QFXWidgets.lastRefreshError, ns.QFXWidgets.lastRefreshError)
end
local characterLevel = controls[ns.L.EnableItemLevelPaperDoll]
quickMaster.setValue(false)
assert(W:IsDisabled(characterLevel) and not W:IsDisabled(controls[ns.L.PaperDollEnchant]))
assert(not W:IsDisabled(controls[ns.L.PaperDollOutsideTrack]) and not W:IsDisabled(controls[ns.L.PaperDollSockets]))
quickMaster.setValue(true)
assert(not W:IsDisabled(characterLevel))
local cached = window.pages.panel
window:Hide()
SlashCmdList.InspectForEllesmereUI("panel")
assert(window:IsShown() and cached==window.pages.panel and #UISpecialFrames==1)
SlashCmdList.QFXGearBrief("threshold 5")
assert(tolerance==5)
window:Hide()
assert(ns.UpgradeTier({trackStringID=974,trackString="Myth"})==4)
assert(ns.UpgradeTier({trackStringID=secret,trackString="探險者"})==0)
assert(ns.UpgradeTier({trackStringID=9999,trackString=secret})==nil)
local db = QFXGearBriefDB
assert(not db.EnableMouseItemLevel and not db.EnableItemLevelChat and not db.EnableItemLevelTrade)
PaperDollFrame:OnShow()
assert(CharacterHeadSlot.font.text==450)
assert(db.PaperDollItemLevelOutsideString and CharacterHeadSlot.font.relative=="RIGHT"
    and CharacterHeadSlot.font.x==8, "fresh character item levels appear outside the icon")
ns.SetSetting("PaperDollItemLevelOutsideString",false)
ns.SetSetting("ItemLevelAnchorPoint","RIGHT")
ns.SetSetting("ItemLevelFontSize",16)
local colorMode=controls[ns.L.ShowColoredItemLevelString]
assert(colorMode.type=="dropdown" and colorMode.getValue()=="TRACK")
colorMode.setValue("QUALITY")
assert(db.ShowColoredItemLevelString==true and colorMode.getValue()=="QUALITY")
assert(CharacterHeadSlot.font.point=="RIGHT" and CharacterHeadSlot.font.size==16 and CharacterHeadSlot.font.red==0.3)
assert(not db.PaperDollItemLevelOutsideString and db.InspectNameFont=="default" and db.InspectItemFont=="default")
CharacterHandsSlot,CharacterMainHandSlot,CharacterSecondaryHandSlot=CreateFrame(),CreateFrame(),CreateFrame()
ns.SetSetting("PaperDollLevelPoint","BOTTOMLEFT")
assert(CharacterHeadSlot.font.point=="BOTTOMLEFT" and db.ItemLevelAnchorPoint=="RIGHT")
ns.SetSetting("PaperDollLevelPoint","DEFAULT")
assert(CharacterHeadSlot.font.point=="RIGHT")
local savedInventory = GetInventoryItemLink
GetInventoryItemLink = function() return link end
ns.SetSetting("PaperDollItemLevelOutsideString",true)
assert(CharacterHeadSlot.font.relative=="RIGHT" and CharacterHeadSlot.font.x==8 and CharacterHeadSlot.font.y==0)
assert(CharacterHandsSlot.font.relative=="LEFT" and CharacterHandsSlot.font.x==-8 and CharacterHandsSlot.font.y==0)
assert(CharacterMainHandSlot.font.x==-8 and CharacterSecondaryHandSlot.font.x==8)
assert(CharacterMainHandSlot.font.y==-8 and CharacterSecondaryHandSlot.font.y==-8)
GetInventoryItemLink = savedInventory
e:event("INSPECT_READY","B")
assert(not InspectHeadSlot.font)
e:event("INSPECT_READY","A")
assert(InspectHeadSlot.font.text==450 and InspectHeadSlot.font.point=="RIGHT" and InspectHeadSlot.font.x==-2)
ns.SetSetting("PaperDollItemLevelOutsideString",false)
assert(CharacterHeadSlot.font.point=="RIGHT" and CharacterHeadSlot.font.x==-2)
ns.SetSetting("EnableItemLevelInspect",false)
assert(InspectHeadSlot.font.hidden and not CharacterHeadSlot.font.hidden)
ns.SetSetting("EnableItemLevelInspect",true)
assert(not InspectHeadSlot.font.hidden)
e:trigger("UNIT_INSPECT_STARTED",{})
assert(InspectHeadSlot.font.hidden)
InspectFrame:Hide()
e:event("INSPECT_READY",guid)
InspectFrame:Show()
InspectFrame:OnShow()
assert(InspectHeadSlot.font.text==450 and not InspectHeadSlot.font.hidden,"INSPECT_READY may precede OnShow")
e:trigger("UNIT_INSPECT_STARTED",{guid="Other"})
assert(not InspectHeadSlot.font.hidden,"unrelated inspections must not wipe displayed levels")
do
    local gemLib = LibStub:NewLibrary("LibItemGem.7000",1)
    function gemLib:GetItemGemInfo(item)
        if item=="item:111:99" then return 2, {{itemID=1234},{socket="EMPTY_SOCKET_PRISMATIC"}} end
        return 0, {}
    end
    local gemLoaded = false
    C_Item.GetItemIconByID=function(id) if gemLoaded and id==1234 then return 5678 end end
    local fonts={}
    function CharacterHeadSlot:CreateFontString()
        self.font=CreateFrame()
        fonts[#fonts+1]=self.font
        return self.font
    end
    local icons={}
    function CharacterHeadSlot:CreateTexture()
        local icon=CreateFrame()
        function icon:SetTexture(id) self.art=id end
        function icon:SetAtlas(name) self.atlas=name end
        icons[#icons+1]=icon
        return icon
    end
    ns.Skin = {IsEnabled=function() return false end}
    ENCHANTED_TOOLTIP_LINE = "Enchant: %s"
    assert(loadfile("InspectUnitGemAndEnchant.lua"))("QFXGearBrief", ns)
    CharacterFrame=CreateFrame()
    CharacterFrame:Hide()
    local top = CharacterHeadSlot.font
    local hydrated, calls = false, 0
    C_TooltipInfo = {GetInventoryItem=function(unit,slot)
        assert(unit=="player" and slot==1)
        calls = calls + 1
        return {dataInstanceID=77, lines=hydrated and {{leftText="Enchant: +20 Haste"}} or {}}
    end}
    C_Item.GetItemUpgradeInfo=function(item)
        if item=="item:111:99" then return {trackString="英雄",currentLevel=3,maxLevel=6} end
        if item=="item:112:0" or item=="item:112:99" then return {trackString="Myth",currentLevel=1,maxLevel=6} end
        if item=="item:113:0" then return secret end
        if item=="item:114:0" then return {trackString="勇士"} end
        if item=="item:115:0" then return {trackString="勇士",currentLevel=8,maxLevel=6} end
        if item=="item:116:0" then return {trackString="老兵",currentLevel=8,maxLevel=6} end
        if item=="item:117:0" then return {trackString="勇士",currentLevel=5,maxLevel=0} end
    end
    ns.SetSetting("ShowColoredItemLevelString",false)
    ns.SetSetting("PaperDollItemLevelOutsideString",true)
    local equipped="item:111:99"
    GetInventoryItemLink=function(_,slot) if slot==1 then return equipped end end
    e:event("PLAYER_EQUIPMENT_CHANGED",1)
    local enchant = fonts[1]
    local rank = "[3/6]"
    assert(top.text==450 and top.green==.30 and top.y==0 and top.anchor.y==9 and enchant.y==-9)
    assert(enchant.x==top.anchor.x and enchant.width==80)
    assert(icons[1].art==134400)
    gemLoaded=true
    e:event("ITEM_DATA_LOAD_RESULT",999,true)
    assert(icons[1].art==134400 and calls==1)
    hydrated=true
    e:event("TOOLTIP_DATA_UPDATE",76)
    assert(calls==1)
    e:event("TOOLTIP_DATA_UPDATE",77)
    assert(calls==2 and enchant.text=="20Haste")
    e:event("ITEM_DATA_LOAD_RESULT",1234,true)
    local track=fonts[2]
    assert(track.text==rank and track.size==top.size and track.size==16 and track.anchor==CharacterHeadSlot and track.x==8)
    assert(top.width==0 and #icons==2 and icons[1].art==5678 and icons[2].atlas=="socket-prismatic")
    local gem, empty, effect = icons[1].detailTarget, icons[2].detailTarget, enchant.detailTarget
    gem:OnEnter()
    assert(GameTooltip.link=="item:1234")
    local getInfo, inserted = C_Item.GetItemInfo
    C_Item.GetItemInfo = function(key) assert(key=="item:1234"); return "Gem","|Hitem:1234|h[Gem]|h" end
    IsModifiedClick = function(action) return action=="CHATLINK" end
    HandleModifiedItemClick = function(value) inserted = value end
    gem:OnClick()
    assert(inserted=="|Hitem:1234|h[Gem]|h")
    combat, inserted = true, nil
    gem:OnLeave()
    gem:OnEnter()
    gem:OnClick()
    assert(GameTooltip:IsOwned(gem) and GameTooltip.link=="item:1234" and not inserted)
    GameTooltip.IsForbidden = function() return true end
    effect:OnEnter()
    assert(GameTooltip:IsOwned(gem))
    GameTooltip.IsForbidden = nil
    C_Item.GetItemInfo, IsModifiedClick, HandleModifiedItemClick = getInfo, nil, nil
    empty:OnEnter()
    gem:OnLeave()
    assert(GameTooltip.text=="Prismatic socket" and GameTooltip:IsOwned(empty))
    effect:OnEnter()
    assert(GameTooltip.link==equipped and GameTooltip.caption=="+20 Haste")
    local hyperlink = GameTooltip.SetHyperlink
    GameTooltip.SetHyperlink = function() error("unavailable") end
    effect:OnEnter()
    assert(GameTooltip.text=="+20 Haste")
    GameTooltip.SetHyperlink = hyperlink
    effect:OnLeave()
    assert(GameTooltip.hidden)
    combat=false
    assert(icons[1].anchor==top and icons[1].x==3 and icons[2].x==0)
    ns.SetSetting("EnableItemLevel",false)
    assert(top.hidden and not track.hidden and not icons[1].hidden and not enchant.hidden)
    ns.SetSetting("EnableEnchants",false)
    assert(enchant.hidden and not icons[1].hidden and not track.hidden and db.PaperDollEnchant)
    ns.SetSetting("EnableGems",false)
    assert(gem.hidden and empty.hidden and effect.hidden)
    assert(icons[1].hidden and not track.hidden and db.PaperDollSockets)
    ns.SetSetting("EnableUpgradeProgress",false)
    assert(track.hidden and db.PaperDollOutsideTrack)
    ns.SetSetting("EnableItemLevel",true)
    assert(not top.hidden and track.hidden and icons[1].hidden and enchant.hidden)
    ns.SetSetting("EnableUpgradeProgress",true)
    ns.SetSetting("EnableGems",true)
    ns.SetSetting("EnableEnchants",true)
    assert(not track.hidden and not icons[1].hidden and not enchant.hidden and top.anchor==track)
    ns.SetSetting("PaperDollOutsideTrack",false)
    assert(track.hidden and top.anchor==CharacterHeadSlot and top.x==8 and icons[1].anchor==top and not enchant.hidden)
    ns.SetSetting("PaperDollOutsideTrack",true)
    assert(not track.hidden and top.anchor==track and top.x==0 and icons[1].anchor==top)
    assert(calls==2 and enchant.green==1)
    combat=true
    e:event("PLAYER_REGEN_DISABLED")
    PaperDollFrame:OnShow()
    e:event("UNIT_INVENTORY_CHANGED","player")
    assert(not top.hidden and not track.hidden and not icons[1].hidden and not enchant.hidden)
    assert(top.text==450 and track.text==rank and enchant.text=="20Haste")
    combat=false
    e:event("PLAYER_REGEN_ENABLED")
    ns.SetSetting("PaperDollSockets",false)
    assert(icons[1].hidden and icons[2].hidden)
    ns.SetSetting("PaperDollSockets",true)
    assert(#icons==2 and not icons[2].hidden)
    ns.SetSetting("ItemLevelFontSize",20)
    assert(top.text==450 and top.width==0 and track.size==20 and track.y==11 and enchant.y==-11)
    ns.SetSetting("PaperDollEnchant",false)
    assert(track.y==0 and enchant.hidden)
    ns.SetSetting("PaperDollEnchant",true)
    assert(track.y==11 and enchant.y==-11 and not enchant.hidden)
    ns.SetSetting("ProgressFontSize",18)
    assert(top.size==20 and track.size==18 and track.y==11 and top.anchor==track,
        "character progress can change font size independently of the item level")
    ns.SetSetting("ProgressAnchorPoint","CENTER")
    assert(track.point=="CENTER" and track.anchor==CharacterHeadSlot and track.relative=="CENTER"
        and track.x==0 and track.y==0 and track.size==18,
        "a fixed character progress anchor positions progress independently")
    assert(top.point=="LEFT" and top.anchor==CharacterHeadSlot and top.relative=="RIGHT" and top.x==8 and top.y==11,
        "the item level keeps its automatic outward position when progress moves away")
    ns.SetSetting("ProgressFontSize",8)
    assert(track.size==8 and top.size==20 and track.point=="CENTER")
    ns.SetSetting("ProgressAnchorPoint","AUTO")
    ns.SetSetting("ProgressFontSize","DEFAULT")
    assert(track.size==20 and track.point=="LEFT" and track.anchor==CharacterHeadSlot and track.relative=="RIGHT"
        and track.x==8 and top.anchor==track and top.x==0,
        "automatic progress and follow-level size restore the original paired layout")
    ns.SetSetting("PaperDollLevelFontSize",19)
    assert(top.size==19 and track.size==19 and top.anchor==track,
        "the character panel item level font size can be overridden outside too")
    ns.SetSetting("PaperDollLevelFontSize","DEFAULT")
    assert(top.size==20 and track.size==20 and top.anchor==track)
    ns.SetSetting("PaperDollLevelPoint","TOPRIGHT")
    assert(top.point=="TOPRIGHT" and top.anchor==CharacterHeadSlot and top.relative=="TOPRIGHT"
        and top.x==-2 and top.y==-2 and track.anchor==CharacterHeadSlot and track.point=="LEFT",
        "an explicit outside item level anchor moves only the level number")
    ns.SetSetting("PaperDollLevelPoint","DEFAULT")
    assert(top.anchor==track and top.x==0 and track.y==11,
        "default character position restores the original outside pairing")
    ns.SetSetting("ItemLevelFontSize",16)
    ns.SetSetting("PaperDollItemLevelOutsideString",false)
    assert(track==fonts[2] and #fonts==2)
    assert(top.text==450 and track.text==rank and track.y==7.5 and track.x==7)
    assert(enchant.y==-7.5 and enchant.x==8 and enchant.width==80 and enchant.size==12 and enchant.text=="20Haste",
        "Inside mode splits upgrade progress above and enchant text below when both are shown")
    assert(enchant.green==1 and enchant.red==0,"Character-panel enchants use green in every item-level mode")
    assert(not icons[1].hidden and not icons[2].hidden and icons[1].anchor==track and icons[1].x==3
        and icons[2].anchor==icons[1] and top.width==0,"Inside mode keeps gems behind the upgrade-track row")
    local topPoint, topAnchor, topRelative, topX, topY = top.point, top.anchor, top.relative, top.x, top.y
    ns.SetSetting("ProgressAnchorPoint","BOTTOM")
    ns.SetSetting("ProgressFontSize",14)
    assert(track.point=="BOTTOM" and track.anchor==CharacterHeadSlot and track.relative=="BOTTOM"
        and track.x==0 and track.y==2 and track.size==14,
        "inside-layout progress can use a fixed anchor and its own size")
    assert(top.point==topPoint and top.anchor==topAnchor and top.relative==topRelative
        and top.x==topX and top.y==topY and top.size==16,
        "moving inside-layout progress does not move the item level")
    ns.SetSetting("ProgressAnchorPoint","AUTO")
    ns.SetSetting("ProgressFontSize","DEFAULT")
    assert(track.size==math.min(13,top.size) and track.point=="LEFT" and track.x==7 and track.y==7.5 and top.y==topY,
        "automatic inside progress returns to its original side layout and capped inherited size")
    ns.SetSetting("PaperDollEnchant",false)
    assert(enchant.hidden and not track.hidden and track.y==0,"Without enchant information, upgrade progress centers by itself")
    assert(icons[1].anchor==track and icons[1].x==3,"Gems follow the centered upgrade-track row")
    ns.SetSetting("PaperDollOutsideTrack",false)
    assert(track.hidden and top.green==.30)
    assert(icons[1].anchor==CharacterHeadSlot and icons[1].x==8 and icons[1].y==0,
        "A standalone gem row centers vertically")
    ns.SetSetting("PaperDollEnchant",true)
    assert(not enchant.hidden and enchant.y==-7.5,"With gems and enchant, the enchant row moves below the centered gem row")
    assert(icons[1].anchor==CharacterHeadSlot and icons[1].x==8 and icons[1].y==7.5,
        "The standalone gem row becomes the top row when enchant is shown")
    ns.SetSetting("PaperDollOutsideTrack",true)
    assert(not enchant.hidden and not track.hidden and calls==2 and track.y==7.5 and enchant.y==-7.5)
    assert(icons[1].anchor==track and icons[1].x==3 and icons[1].y==0,"Gems join the full top row ahead of the lower enchant row")
    combat=true
    equipped=nil
    e:event("PLAYER_EQUIPMENT_CHANGED",1)
    assert(top.hidden and track.hidden and enchant.hidden and icons[1].hidden and icons[2].hidden)
    equipped="item:112:0"
    e:event("UNIT_INVENTORY_CHANGED","player")
    assert(not top.hidden and not track.hidden and track.text=="[1/6]" and enchant.text==ns.L.PaperDollNoEnchant)
    combat=false
    e:event("PLAYER_REGEN_ENABLED")
    assert(not enchant.hidden and enchant.text==ns.L.PaperDollNoEnchant and enchant.red==1 and enchant.green==0
        and top.green==.50 and track.text=="[1/6]",
        "Missing enchants stay visible in red when item level sits inside the icon")
    assert(track.y==7.5 and enchant.y==-7.5,"The missing-enchant message and upgrade progress are separated into two rows")
    assert(icons[1].hidden and icons[2].hidden,"Switching to gear without gems clears the old gem row")
    ns.SetSetting("PaperDollItemLevelOutsideString",true)
    local savedTooltip=C_TooltipInfo.GetInventoryItem
    C_TooltipInfo.GetInventoryItem=function()
        return {lines={{leftText="Enchant: Ring - 自然之愈 |A:Professions-ChatIcon-Quality-Tier2:20:20:0:-2|a"}}}
    end
    local badge
    local rightSlot=CreateFrame()
    function rightSlot:CreateTexture()
        badge=CreateFrame()
        function badge:SetAtlas(name) self.atlas=name end
        return badge
    end
    local handFonts={}
    function rightSlot:CreateFontString()
        local font=CreateFrame()
        handFonts[#handFonts+1]=font
        return font
    end
    ns.SetSetting("ItemLevelFontSize",12)
    ns.PaintGearLevel(rightSlot,"PaperDoll","item:112:99",nil,nil,10)
    local rightRank,rightEnchant=handFonts[2],handFonts[3]
    assert(rightRank.anchor==rightSlot and rightRank.x==-8 and rightRank.text=="[1/6]" and rightRank.size==12)
    assert(handFonts[1].anchor==rightRank and handFonts[1].x==0 and handFonts[1].point=="RIGHT")
    assert(rightEnchant.text=="自然之愈" and rightEnchant.size==12 and rightEnchant.x==-8 and rightEnchant.y==-7)
    assert(rightEnchant.green==1 and rightEnchant.red==0,"Right-hand enchants use green")
    assert(badge.atlas=="Professions-ChatIcon-Quality-Tier2" and badge.anchor==rightEnchant
        and badge.point=="RIGHT" and badge.relative=="LEFT" and badge.x==4 and badge.y==2
        and badge.width==20 and badge.height==20 and not badge.hidden,
        "Right-hand quality artwork sits outward before the enchant text without overlapping the gear icon")
    ns.PaintGearLevel(rightSlot,"PaperDoll","item:112:7993:",nil,nil,10)
    combat=true
    badge.detailTarget:OnEnter()
    assert(GameTooltip.link=="item:243983" and rightEnchant.detailTarget.link==GameTooltip.link)
    badge.detailTarget:OnLeave()
    combat=false
    GameTooltip:Show()
    ns.PaintGearLevel(rightSlot,"PaperDoll","item:112:0:",nil,nil,10)
    assert(rightEnchant.detailTarget.hidden and badge.detailTarget.hidden)
    assert(badge.hidden and rightEnchant.x==-8 and rightEnchant.y==-7)
    -- Resolve the two text rectangles relative to the icon edge on both columns and weapons.
    for _,slot in ipairs({1,10,16,17}) do
        local button,labels=CreateFrame(),{}
        function button:CreateFontString()
            local label=CreateFrame()
            labels[#labels+1]=label
            return label
        end
        ns.PaintGearLevel(button,"PaperDoll","item:112:0",nil,nil,slot)
        local level,progress=labels[1],labels[2]
        local right=slot==1 or slot==17
        assert(progress.text=="[1/6]" and progress.anchor==button and level.text==450)
        assert(progress.point==(right and "LEFT" or "RIGHT") and progress.relative==(right and "RIGHT" or "LEFT"))
        assert(progress.x==(right and 8 or -8) and progress.size==level.size)
        assert(level.point==progress.point and level.relative==progress.relative)
        assert(level.anchor==progress and level.x==0 and level.y==0)
        ns.PaintGearLevel(button,"PaperDoll","item:113:0",nil,nil,slot)
        assert(progress.hidden and level.anchor==button and level.x==(right and 8 or -8))
    end
    C_TooltipInfo.GetInventoryItem=savedTooltip
    ns.SetSetting("ItemLevelFontSize",16)
    equipped="item:112:0:"
    e:event("PLAYER_EQUIPMENT_CHANGED",1)
    assert(top.text==450 and track.hidden and enchant.text==ns.L.PaperDollNoEnchant and enchant.red==1 and enchant.green==0)
    ns.SetSetting("PaperDollItemLevelOutsideString",false)
    equipped="item:113:0"
    e:event("PLAYER_EQUIPMENT_CHANGED",1)
    assert(track.hidden and top.green==1 and top.blue==1)
    equipped=nil
    e:event("PLAYER_EQUIPMENT_CHANGED",1)
    assert(top.hidden and track.hidden and enchant.hidden)
    local venomKey = "item:111"..string.rep(":",12).."2:900:12848"
    local upgradeInfo = C_Item.GetItemUpgradeInfo
    C_Item.GetItemUpgradeInfo=function(item)
        if item==venomKey then return {trackStringID=974,currentLevel=8,maxLevel=6} end
        return upgradeInfo(item)
    end
    equipped=venomKey
    e:event("PLAYER_EQUIPMENT_CHANGED",1)
    assert(top.red==1 and top.green==59/255 and top.blue==59/255 and track.text=="[8/6]")
    equipped=nil
    e:event("PLAYER_EQUIPMENT_CHANGED",1)
    C_Item.GetItemUpgradeInfo=upgradeInfo
    local crafted="item:123"..string.rep(":",12)
    assert(ns.LevelTrack(crafted.."2:13836:13852")[2]==59/255)
    assert(ns.LevelTrack(crafted.."1:13836:12856")[2]==.50)
    local hue, incomplete = ns.LevelTrack("item:114:0")
    assert(hue[2]==.44 and incomplete==nil)
    assert(ns.LevelTrack("item:123"..string.rep(":",12).."1:13836")[2]==.50)
    assert(ns.LevelTrack("item:123"..string.rep(":",12).."0:13836")[2]==1)
    local numericHue,numericLabel=ns.LevelTrack("item:115:0")
    assert(numericLabel=="[8/6]" and numericHue[2]==.44,"8/6 on Champion stays blue; numeric comparison alone never selects red")
    local veteranHue,veteranLabel=ns.LevelTrack("item:116:0")
    assert(veteranLabel=="[8/6]" and veteranHue[2]==1,"8/6 on Veteran stays green; color follows Venomforged identity, not progress numbers")
    local legacyHue,legacyLabel=ns.LevelTrack("item:117:0")
    assert(legacyLabel==nil and legacyHue[2]==.44,"Legacy zero-cap tracks keep their ordinary palette")
    GetInventoryItemLink=savedInventory
    ns.SetSetting("ShowColoredItemLevelString",true)
end
local bank,trade,merchant = CreateFrame(),CreateFrame(nil,"TradeRecipientItem1ItemButton"),CreateFrame()
local tabID = 15
function bank:GetBankTabID() return tabID end
function bank:GetContainerSlotID() return 8 end
local quality = hooks.SetItemButtonQuality
quality(bank,4,100)
assert(bank.font.text==450)
link = "item:102:0"
quality(bank,4,102)
assert(bank.font.text==501)
local originalLink = C_Container.GetContainerItemLink
local bankReads = 0
C_Container.GetContainerItemLink = function(tab,slot)
    bankReads = bankReads + 1
    assert(slot==8)
    if tab == 16 then return "item:100:0" end
    if tab == 17 then return secret end
    if tab == 18 then error("tab closed") end
    return link
end
tabID=16
quality(bank,4,100)
assert(bank.font.text==450 and not bank.font.hidden)
quality(bank,nil,nil)
assert(bank.font.hidden and bankReads==1,"empty bank cells must not read stale contents")
for _,bad in ipairs({secret,0,-1,"bad"}) do
    tabID=bad
    quality(bank,4,100)
    assert(bank.font.hidden and bankReads==1,"invalid or restricted tab")
end
for tab=17,18 do
    tabID=tab
    quality(bank,4,100)
    assert(bank.font.hidden,"closed or restricted tab")
end
tabID=15
quality(bank,4,102)
combat=true
e:event("PLAYER_REGEN_DISABLED")
assert(bank.font.hidden)
tabID=16
combat=false
e:event("PLAYER_REGEN_ENABLED")
assert(bank.font.text==450 and not bank.font.hidden, "combat exit must read the current tab")
bank.isInitialized=false
quality(bank,4,100)
assert(bank.font.hidden)
bank.isInitialized=true
tabID=15
C_Container.GetContainerItemLink=originalLink
quality(bank,4,102)
ns.SetSetting("EnableItemLevelBank",false)
assert(bank.font.hidden)
ns.SetSetting("EnableItemLevelBank",true)
assert(bank.font.text==501 and not bank.font.hidden)
quality(trade,4,link)
assert(not trade.font)
local hiddenBank=CreateFrame()
hiddenBank.GetBankTabID, hiddenBank.GetContainerSlotID=bank.GetBankTabID, bank.GetContainerSlotID
combat=true
quality(hiddenBank,4,102)
assert(not hiddenBank.font)
combat=false
e:event("PLAYER_REGEN_ENABLED")
assert(hiddenBank.font.text==501,"slot acquired in combat is updated afterwards")
ns.SetSetting("EnableItemLevelTrade",true)
assert(trade.font.text==501)
quality(trade,nil,nil)
assert(trade.font.hidden)
hooks.MerchantFrameItem_UpdateQuality({ItemButton=merchant},link)
assert(merchant.font.text==501)
local loot,auction,guild=CreateFrame(),CreateFrame(),CreateFrame()
GuildBankFrame = CreateFrame()
guild.parent = CreateFrame(nil,nil,GuildBankFrame)
loot.parent = {Item=loot,GetSlotIndex=noop}
auction.parent = {ItemButton=auction,GetItemSource=noop,itemKey={itemLevel=502},itemLink=link}
quality(auction,4,nil)
assert(auction.font.text==502)
quality(auction,nil,nil)
assert(auction.font.hidden)
quality(loot,4,link)
quality(guild,4,link)
assert(loot.font.text==501 and guild.font.text==501)
ns.SetSetting("EnableItemLevelGuildBank",false)
assert(guild.font.hidden and not loot.font.hidden)
for key,button in pairs({Merchant=merchant,Loot=loot,Trade=trade,Auction=auction}) do
    if key=="Trade" then quality(button,4,link) end
    if key=="Auction" then quality(button,4,nil) end
    ns.SetSetting("EnableItemLevel"..key,false)
    assert(button.font.hidden,key)
    ns.SetSetting("EnableItemLevel"..key,true)
    assert(not button.font.hidden,key)
end
local bag=CreateFrame()
bag.containerFrame = CreateFrame()
quality(bag,4,link)
assert(not bag.font and not bag.ItemLevelFrame, "container provider owns bag labels")
ns.PaintGearLevel(bag,"Bag",link)
assert(bag.font.text==501)
do
    local level,bankLevel = bag.font,bank.font
    ns.SetSetting("ShowColoredItemLevelString",false)
    local venomLink="|Hitem:102"..string.rep(":",12).."1:12856|h[Gear]|h"
    ns.PaintGearLevel(bag,"Bag",venomLink)
    assert(level.red==1 and level.green==59/255 and level.blue==59/255)
    ns.PaintGearLevel(bag,"Bag",link)
    assert(level.green==1 and level.blue==1,"Reused slots clear Venomforged red")
    ns.SetSetting("ShowColoredItemLevelString",true)
    ns.SetSetting("EnableItemLevelBag",false)
    assert(level.hidden and not bankLevel.hidden)
    ns.SetSetting("EnableItemLevelBag",true)
    assert(not level.hidden)
    INVTYPE_HEAD = "Head"
    ns.SetSetting("EnableSlotTextBank",false)
    ns.SetSetting("EnableSlotTextBank",true)
    ns.SetSetting("EnableSlotTextBag",false)
    ns.SetSetting("EnableSlotTextBag",true)
    local label = bag.font
    assert(label~=level and label.text=="Head" and not label.hidden)
    ns.SetSetting("EnableSlotTextBank",false)
    assert(not label.hidden and not level.hidden and bank.font.hidden)
    ns.SetSetting("EnableSlotTextBag",false)
    assert(label.hidden and not level.hidden and bank.font.hidden)
    ns.SetSetting("EnableSlotTextBank",true)
    assert(label.hidden and not bank.font.hidden)
    ns.SetSetting("EnableSlotText",false)
    assert(label.hidden and bank.font.hidden and not level.hidden)
    ns.SetSetting("EnableSlotText",true)
    assert(label.hidden and not bank.font.hidden and not ns.GetSetting("EnableSlotTextBag"))
    ns.SetSetting("EnableSlotTextBag",true)
    assert(not label.hidden and not bank.font.hidden)
    ns.SetSetting("EnableItemLevel",false)
    assert(level.hidden and bankLevel.hidden and not label.hidden and not bank.font.hidden)
    local fresh=CreateFrame()
    ns.PaintGearLevel(fresh,"Bag",link)
    assert(fresh.font.text=="Head" and not fresh.font.hidden)
    ns.SetSetting("EnableItemLevel",true)
    for _, kind in ipairs({"PaperDoll","Inspect"}) do
        local icon, count=CreateFrame(), 0
        function icon:CreateFontString()
            count=count+1
            return m.CreateFontString(self)
        end
        ns.PaintGearLevel(icon,kind,link)
        assert(count<=1 and (not icon.font or icon.font.text~="Head"),kind)
    end
    ns.PaintGearLevel(bag,"Bag","item:101:0")
    assert(label.hidden and level.hidden)
    INVTYPE_HEAD = nil
    bag.font,bank.font = level,bankLevel
end
do
    local function trackedButton()
        local target, fonts = CreateFrame(), {}
        function target:CreateFontString()
            local text = m.CreateFontString(self)
            fonts[#fonts + 1] = text
            return text
        end
        return target, fonts
    end
    local bagButton, bagFonts = trackedButton()
    local bankButton, bankFonts = trackedButton()
    INVTYPE_HEAD = "Head"
    ns.SetSetting("ItemLevelAnchorPoint", "TOPLEFT")
    ns.SetSetting("ItemLevelFontSize", 12)
    ns.SetSetting("SlotTextAnchorPoint", "BOTTOMLEFT")
    ns.SetSetting("SlotTextFontSize", 10)
    ns.PaintGearLevel(bagButton, "Bag", "item:102:0")
    ns.PaintGearLevel(bankButton, "Bank", "item:102:0")
    local bagLevel, bankLevel = bagFonts[2], bankFonts[2]
    local bagSlot, bankSlot = bagFonts[1], bankFonts[1]
    assert(bagLevel.text == 501 and bagSlot.text == "Head" and bagLevel.size == 12 and bagSlot.size == 10)
    ns.PaintGearLevel(bagButton, "Bag", nil)
    assert(bagLevel.hidden and bagSlot.hidden and not ns.HasGearLevelText(bagButton))
    ns.PaintGearLevel(bagButton, "Bag", "item:102:0")
    assert(not bagLevel.hidden and not bagSlot.hidden and #bagFonts==2)
    assert(bagLevel.point == "TOPLEFT" and bagSlot.point == "BOTTOMLEFT")
    assert(bagSlot.flags == nil and bankSlot.flags == nil, "slot names default to no outline")
    assert(bagLevel.flags == "OUTLINE" and bankLevel.flags == "OUTLINE", "item level numbers keep their own outline")
    local outline = controls[ns.L.SlotTextOutline]
    assert(outline and outline.type == "dropdown" and outline.getValue() == "NONE")
    ns.SetSetting("SlotTextOutline", "THIN")
    assert(outline.getValue() == "THIN" and bagSlot.flags == "OUTLINE" and bankSlot.flags == "OUTLINE"
        and bagLevel.flags == "OUTLINE", "thin outline repaints slot names without touching item levels")
    ns.SetSetting("SlotTextOutline", "THICK")
    assert(outline.getValue() == "THICK" and bagSlot.flags == "THICKOUTLINE"
        and bankSlot.flags == "THICKOUTLINE" and bagLevel.flags == "OUTLINE",
        "thick outline repaints every slot name in place")
    local freshButton, freshFonts = trackedButton()
    ns.PaintGearLevel(freshButton, "Bag", "item:102:0")
    assert(freshFonts[1].flags == "THICKOUTLINE" and freshFonts[2].flags == "OUTLINE",
        "a freshly painted slot name follows the shared outline setting")
    ns.SetSetting("SlotTextOutline", "NONE")
    assert(outline.getValue() == "NONE" and bagSlot.flags == nil and bankSlot.flags == nil
        and freshFonts[1].flags == nil and bagLevel.flags == "OUTLINE")
    local picker=controls[ns.L.SlotTextColor]
    assert(picker.type=="color" and not W:IsDisabled(picker))
    local pickerCalls={}
    local pickerFrame=CreateFrame("Frame")
    pickerFrame.Border,pickerFrame.Header,pickerFrame.Footer=CreateFrame("Frame"),CreateFrame("Frame"),CreateFrame("Frame")
    pickerFrame.SetFrameStrata=function(self,strata) pickerCalls.strata=strata end
    pickerFrame.SetFrameLevel=function(self,level) pickerCalls.level=level end
    pickerFrame.SetClampedToScreen=function(self,clamped) pickerCalls.clamped=clamped end
    pickerFrame.IsShown=function(self) return self.shown==true end
    pickerFrame.SetupColorPickerAndShow=function(self,cfg) self.cfg=cfg; self.shown=true end
    pickerFrame.GetColorRGB=function() return 0,0.4,1 end
    pickerFrame.OnOkay=function(self) self.cfg.swatchFunc(); self.shown=false end
    pickerFrame.OnCancel=function(self) self.cfg.cancelFunc(); self.shown=false end
    ColorPickerFrame=pickerFrame
    COLOR_PICKER,OKAY,CANCEL="Color Picker","OKAY","CANCEL"
    picker.testSwatch:OnClick()
    assert(pickerCalls.strata=="FULLSCREEN_DIALOG" and pickerCalls.clamped==true
        and pickerCalls.level==picker.testSwatch:GetFrameLevel()+10 and pickerFrame.cfg,
        "the color picker must open above the full-screen-dialog settings window")
    assert(pickerFrame._qfxGearBriefStyled and pickerFrame.Border.hidden and pickerFrame.Header.hidden
        and pickerFrame.Footer.hidden,"the picker uses QFX chrome instead of the Blizzard dialog skin")
    assert(pickerFrame._qfxTitle and pickerFrame._qfxTitle.text=="Color Picker"
        and pickerFrame._qfxConfirm and pickerFrame._qfxCancel and pickerFrame._qfxClose)
    assert(pickerFrame.point=="TOPRIGHT" and pickerFrame.anchor==picker.testSwatch
        and pickerFrame.relative=="TOPLEFT" and pickerFrame.x==-10 and pickerFrame.y==8,
        "the picker opens beside the clicked swatch")
    pickerFrame.cfg.swatchFunc()
    assert(db.SlotTextColor=="0066ff" and bagSlot.red==0 and bankSlot.green==0.4 and bagSlot.blue==1)
    pickerFrame._qfxCancel:OnClick()
    assert(not pickerFrame:IsShown() and bagSlot.red==1 and bankSlot.green==1,
        "the QFX cancel button restores the previous color and closes the picker")
    picker.testSwatch:OnClick()
    pickerFrame.cfg.swatchFunc()
    pickerFrame._qfxConfirm:OnClick()
    assert(not pickerFrame:IsShown() and db.SlotTextColor=="0066ff",
        "the QFX confirm button keeps the previewed color and closes the picker")
    ns.SetSetting("SlotTextColor","ffffff")
    assert(bagSlot.red==1 and bagSlot.green==1 and bagSlot.blue==1)
    ColorPickerFrame,COLOR_PICKER,OKAY,CANCEL=nil,nil,nil,nil
    ns.SetSetting("SlotTextAnchorPoint", "TOPRIGHT")
    ns.SetSetting("SlotTextFontSize", 14)
    assert(bagSlot.point == "TOPRIGHT" and bagSlot.y == -2 and bagSlot.size == 14
        and bankSlot.point == "TOPRIGHT" and bankSlot.size == 14,
        "the general slot text position and size refresh every location")
    ns.SetSetting("SlotTextAnchorPoint", "BOTTOMLEFT")
    ns.SetSetting("SlotTextFontSize", 10)
    local writes, setFont = 0, bankSlot.SetFont
    bankSlot.SetFont = function(...) writes = writes + 1; return setFont(...) end
    local oldBankText = bankSlot.SetText
    bankSlot.SetText = function(...) writes = writes + 1; return oldBankText(...) end
    ns.SetSetting("ItemLevelAnchorPointBag", "BOTTOMRIGHT")
    ns.SetSetting("ItemLevelFontSizeBag", 18)
    assert(bagLevel.point == "BOTTOMRIGHT" and bagLevel.x == -2 and bagLevel.y == 2 and bagLevel.size == 18,
        "the bag item level has its own position and font size")
    assert(bankLevel.point == "TOPLEFT" and bankLevel.size == 12,
        "overriding bag items does not move or resize bank item levels")
    assert(writes==0,"bag-only settings must not redraw bank labels")
    bankSlot.SetFont, bankSlot.SetText = setFont, oldBankText
    ns.SetSetting("ItemLevelAnchorPointBank", "CENTER")
    ns.SetSetting("ItemLevelFontSizeBank", 9)
    assert(bankLevel.point == "CENTER" and bankLevel.x == 0 and bankLevel.y == 0 and bankLevel.size == 9,
        "the bank item level has an independent anchor and size")
    assert(bagLevel.point == "BOTTOMRIGHT" and bagLevel.size == 18,
        "changing the bank style keeps the bag style intact")
    ns.SetSetting("SlotTextAnchorPointBag", "TOPRIGHT")
    ns.SetSetting("SlotTextFontSizeBag", 17)
    assert(bagSlot.point == "TOPRIGHT" and bagSlot.x == -2 and bagSlot.y == -2 and bagSlot.size == 17,
        "bag slot names can be positioned and resized independently")
    assert(bankSlot.point == "BOTTOMLEFT" and bankSlot.size == 10,
        "the bag slot style does not leak into bank slot names")
    ns.SetSetting("SlotTextAnchorPointBank", "CENTER")
    ns.SetSetting("SlotTextFontSizeBank", 9)
    assert(bankSlot.point == "CENTER" and bankSlot.size == 9 and bagSlot.size == 17,
        "each bank's slot text style stands on its own")
    for _, key in ipairs({"ItemLevelAnchorPointBag", "ItemLevelFontSizeBag", "ItemLevelAnchorPointBank",
        "ItemLevelFontSizeBank", "SlotTextAnchorPointBag", "SlotTextFontSizeBag", "SlotTextAnchorPointBank",
        "SlotTextFontSizeBank"}) do
        ns.SetSetting(key, "DEFAULT")
    end
    assert(bagLevel.point == "TOPLEFT" and bagLevel.size == 12 and bankLevel.point == "TOPLEFT" and bankLevel.size == 12,
        "follow-general restores both locations to the shared item level style")
    assert(bagSlot.point == "BOTTOMLEFT" and bagSlot.size == 10 and bankSlot.point == "BOTTOMLEFT" and bankSlot.size == 10,
        "follow-general restores both locations to the shared slot text style")
    ns.SetSetting("ItemLevelAnchorPoint", "TOP")
    ns.SetSetting("ItemLevelFontSize", 12)
    INVTYPE_HEAD = nil
end
ns.PaintGearLevel(bag,"Bag",secret)
local loaded
Item = {CreateFromItemLink = function()
    return {ContinueOnItemLoad = function(_, fn) loaded = fn end}
end}
local detailed = C_Item.GetDetailedItemLevelInfo
C_Item.GetDetailedItemLevelInfo = function() return nil end
ns.PaintGearLevel(bag,"Bag","item:100:777")
C_Item.GetDetailedItemLevelInfo = detailed
ns.PaintGearLevel(bag,"Bag",link)
loaded()
assert(bag.font.text == 501, "delayed item data must not overwrite a newer bag slot")
-- Use a cold instance of the same item: the previous one is already cached.
link="item:102:888"
local instant = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function() error("bad link") end
quality(bank,4,102)
assert(bank.font.hidden)
C_Item.GetItemInfoInstant = instant
C_Item.GetDetailedItemLevelInfo = function() return nil end
quality(bank,4,102)
local bankLoaded = loaded
link="item:100:0"
C_Item.GetDetailedItemLevelInfo=detailed
bankLoaded()
assert(bank.font.hidden,"late callbacks must check live bank contents")
link="item:102:888"
local subscriptions=0
Item.CreateFromItemLink=function()
    return {ContinueOnItemLoad=function(_, cb)
        subscriptions=subscriptions+1
        assert(subscriptions==1,"synchronous callback loop")
        cb()
    end}
end
C_Item.GetDetailedItemLevelInfo=function() return nil end
quality(bank,4,102)
assert(subscriptions==1 and bank.font.hidden)
Item.CreateFromItemLink=function() error("invalid Item") end
ns.PaintGearLevel(bag,"Bag","item:103:0")
C_Item.GetDetailedItemLevelInfo=detailed
quality(bank,4,102)
ns.SetSetting("EnableItemLevel",false)
assert(loot.font.hidden and bank.font.hidden and merchant.font.hidden)
ns.SetSetting("EnableItemLevel",true)
assert(not next(filters))
ns.SetSetting("EnableItemLevelChat",true)
local chat = filters.CHAT_MSG_PARTY
local _, msg, arg = chat(nil,nil,"|Hitem:102:0|h[Gear]|h |Hitem:101:0|h[Food]|h",123)
assert(msg=="|Hitem:102:0|h[501: Gear]|h |Hitem:101:0|h[Food]|h" and arg==123)
local function unchanged(value)
    local discard, replacement = chat(nil,nil,value)
    assert(discard==false and replacement==nil, "unchanged lines must pass through")
end
unchanged(msg)
do
    local payload="|Hitem:102"..string.rep(":",12).."1:12856|h["
    local original="|cffaabbcc"..payload.."Gear]|h|r"
    ns.SetSetting("ShowColoredItemLevelString",false)
    local _,colored=chat(nil,nil,original)
    assert(colored=="|cffaabbcc"..payload.."|cffff3b3b501|r|cffaabbcc: Gear]|h|r")
    unchanged(colored)
    ns.SetSetting("ShowColoredItemLevelString",true)
end
unchanged(secret)
unchanged(nil)
unchanged("|Hspell:12|h[Test]|h")
unchanged("||Hitem:102:0|h[Example]|h")
unchanged("|Hitem:102:0|h[Truncated]")
unchanged("|Hitem:0:0|h[Invalid]|h")
unchanged("|Hitem:99999999999999999:0|h[Overflow]|h")
for _, name in ipairs({"CHAT_MSG_CHANNEL","CHAT_MSG_GUILD","CHAT_MSG_LOOT","CHAT_MSG_WHISPER","CHAT_MSG_INSTANCE_CHAT","CHAT_MSG_RAID"}) do
    assert(filters[name]==chat)
end
local original = "|cffaabbcc|Hitem:102:0|h[50% 测试]|h|r"
local function checkArgs(...)
    assert(select("#",...)==6)
    local discard, text, sender, unused, id, trailing=...
    assert(not discard and text=="|cffaabbcc|Hitem:102:0|h[501: 50% 测试]|h|r")
    assert(rawequal(sender,secret) and unused==nil and id==17 and trailing==nil)
end
checkArgs(chat(nil,nil,original,secret,nil,17,nil))
-- A world transition discards old facts before the API-failure cases.
e:event("PLAYER_ENTERING_WORLD")
assert(not ns.CachedGearFacts("item:102:0"))
C_Item.GetItemInfoInstant=function() error("invalid item") end
unchanged(original)
C_Item.GetItemInfoInstant=function() return 102,nil,nil,secret end
unchanged(original)
C_Item.GetItemInfoInstant=instant
C_Item.GetDetailedItemLevelInfo=function() error("bad item metadata") end
unchanged(original)
C_Item.GetDetailedItemLevelInfo=function() return secret end
unchanged(original)
C_Item.GetDetailedItemLevelInfo=function() end
unchanged(original)
C_Item.GetDetailedItemLevelInfo=detailed
local _, mixed = chat(nil,nil,"|Hitem:0:x|h[Bad]|h + "..original.." + "..original)
local _, changed = mixed:gsub("501: 50%% 测试","")
assert(changed==2 and mixed:find("[Bad]",1,true))
ns.SetSetting("EnableItemLevelChat",false)
assert(not next(filters))
ns.SetSetting("EnableItemLevelChat",true)
ns.SetSetting("EnableItemLevel",false)
assert(not next(filters))
ns.SetSetting("EnableItemLevel",true)
assert(filters.CHAT_MSG_PARTY==chat)
ns.SetSetting("EnableItemLevelChat",false)
unchanged(original)
assert(not onUnit, "disabled mouse inspection does not install a tooltip hook")
ns.SetSetting("EnableMouseItemLevel",true)
onUnit(GameTooltip)
assert(not timer, "manual inspection takes priority")
InspectFrame:Hide()
onUnit(GameTooltip)
assert(not timer, "do not re-open a pending manual inspection")
local previous = guid
guid="Unrelated"
function UnitGUID(unit) return unit=="target" and previous or guid end
onUnit(GameTooltip)
assert(not timer,"do not interrupt a pending inspection of a different player")
guid=previous
InspectFrame.unit = nil
combat=true
onUnit(GameTooltip)
assert(not timer)
combat=false
now=10
local isUnit=UnitIsUnit
UnitIsUnit=function() error("restricted unit comparison") end
onUnit(GameTooltip)
assert(not timer)
UnitIsUnit=function() return secret end
onUnit(GameTooltip)
assert(not timer)
UnitIsUnit=isUnit
onUnit(GameTooltip)
assert(timer)
local notified=false
local notify=NotifyInspect
NotifyInspect=function(unit) notified=true; notify(unit) end
timer()
assert(notified and ns.CachedInspection("A")==nil)
notified=false
onUnit(GameTooltip)
combat=true
timer()
assert(not notified,"a scheduled request must stop when combat starts")
combat=false
guid="B"
e:trigger("UNIT_INSPECT_READY",{guid="A",ilevel=444})
assert(not GameTooltip.left)
e:trigger("UNIT_INSPECT_READY",{guid="B",ilevel=secret,weaponLevel=secret})
assert(not GameTooltip.left)
local lines=GameTooltip.NumLines
GameTooltip.NumLines=function() return secret end
e:trigger("UNIT_INSPECT_READY",{guid="B",ilevel=444})
assert(not GameTooltip.left)
GameTooltip.NumLines=lines
e:trigger("UNIT_INSPECT_READY",{guid="B",ilevel=444.6,weaponLevel=455,spec="Fire"})
assert(GameTooltip.left=="Item level: 444 (455)" and GameTooltip.right=="Fire")
ns.SetSetting("EnableMouseWeaponLevel",false)
ns.SetSetting("EnableMouseSpecialization",false)
GameTooltip.left,GameTooltip.right=nil,nil
e:trigger("UNIT_INSPECT_READY",{guid="B",ilevel=444.6,weaponLevel=455,spec="Fire"})
assert(GameTooltip.left=="Item level: 444" and GameTooltip.right=="")
ns.SetSetting("EnableItemLevel",false)
GameTooltip.left,GameTooltip.right=nil,nil
e:trigger("UNIT_INSPECT_READY",{guid="B",ilevel=444.6,weaponLevel=455,spec="Fire"})
assert(not GameTooltip.left and db.EnableMouseItemLevel)
ns.SetSetting("EnableItemLevel",true)
-- Stable tooltip hovers reuse the self scan. Equipment events must invalidate it.
local info=LibStub:GetLibrary("LibItemInfo.7000")
local scans=0
function info:GetUnitItemLevel()
    scans=scans+1
    return 0,480,0,500
end
ns.RecommendationCompat={Spec=function() return 1,"Frost" end}
UnitIsUnit=function() return true end
for i=1,10 do onUnit(GameTooltip) end
assert(scans==1)
CharacterFrame=CreateFrame()
CharacterFrame:Hide()
e:event("PLAYER_EQUIPMENT_CHANGED",1)
onUnit(GameTooltip)
assert(scans==2)
ns.SetSetting("EnableMouseItemLevel",false)
onUnit(GameTooltip)
assert(scans==2)

-- Count engine calls, not wall time. No repeated lookup or layout on a warm pass.
local reads, writes = 0, 0
local function countCall(owner,key,write)
    local original=owner[key]
    owner[key]=function(...)
        if write then writes=writes+1 else reads=reads+1 end
        return original(...)
    end
end
for _,key in ipairs({"GetItemInfoInstant","GetDetailedItemLevelInfo","GetItemInfo"}) do countCall(C_Item,key) end
for _,key in ipairs({"SetFont","SetPoint","SetText","SetTextColor","Hide","Show"}) do countCall(m,key,true) end
local buttons={}
for i=1,100 do
    local b=CreateFrame()
    b.GetBankTabID,b.GetContainerSlotID=bank.GetBankTabID,bank.GetContainerSlotID
    b.itemInfo={itemID=2000+i,hyperlink="item:"..(2000+i)..":1"}
    buttons[i]=b
end
local function paintAll(kind)
    for _,b in ipairs(buttons) do
        if kind=="Bank" then quality(b,4,b.itemInfo.itemID)
        else ns.PaintGearLevel(b,kind,b.itemInfo.hyperlink) end
    end
end
do
    INVTYPE_HEAD = "Head"
    local function rotate(offset)
        for i,b in ipairs(buttons) do
            ns.PaintGearLevel(b,"Bag",buttons[(i+offset-1)%100+1].itemInfo.hyperlink)
        end
    end
    rotate(1)
    reads,writes=0,0
    for pass=2,11 do rotate(pass) end
    assert(reads==0 and writes==0, "rotating cached items with identical labels and quality should not repaint")
    INVTYPE_HEAD = nil
end
countCall(C_Container,"GetContainerItemLink")
for _,kind in ipairs({"Bag","Bank"}) do
    paintAll(kind)
    reads,writes=0,0
    for i=1,10 do paintAll(kind) end
    assert(reads==0 and writes==0,"repeated "..kind.." pass must be a no-op")
    ns.SetSetting("EnableItemLevelChat",true)
    assert(reads==0 and writes==0,"chat toggle must not touch icons")
    ns.SetSetting("EnableItemLevelChat",false)
end
buttons[42].itemInfo.hyperlink="item:2042:99"
paintAll("Bank")
assert(reads==3 and writes==0,"one new instance, same displayed number and quality")
ns.SetSetting("EnableItemLevelChat",true)
reads=0
for i=1,1000 do chat(nil,nil,"|Hitem:9200:1|h[Armor]|h") end
assert(reads==2,"one type lookup and one level lookup per distinct item string")
for i=1,512 do chat(nil,nil,"|Hitem:9200:"..(i+1).."|h[Armor]|h") end
assert(not ns.CachedGearFacts("item:9200:1") and ns.CachedGearFacts("item:9200:513"),"FIFO eviction")
local changed="item:9200:513"
e:event("ITEM_CHANGED",changed,changed)
assert(not ns.CachedGearFacts(changed))
chat(nil,nil,"|Hitem:9200:513|h[Armor]|h")
e:event("PLAYER_LEVEL_UP",91)
assert(not ns.CachedGearFacts(changed),"level scaling invalidates old item data")
do
    local priorMode = QFXGearBriefDB.ShowColoredItemLevelString
    ns.SetSetting("ShowColoredItemLevelString", false)
    local originalUpgradeInfo = C_Item.GetItemUpgradeInfo
    local upgradeReads = 0
    C_Item.GetItemUpgradeInfo = function(...)
        upgradeReads = upgradeReads + 1
        return originalUpgradeInfo(...)
    end
    local recoveryButton, recoveryKey = CreateFrame(), "item:9301:1"
    local warmUpgradeInfo = C_Item.GetItemUpgradeInfo
    C_Item.GetItemUpgradeInfo = function() return {currentLevel=secret,maxLevel=6,trackStringID=secret} end
    ns.PaintGearLevel(recoveryButton, "Bag", recoveryKey)
    C_Item.GetItemUpgradeInfo = function() return {currentLevel=3,maxLevel=6,trackStringID=974} end
    ns.PaintGearLevel(recoveryButton, "Bag", recoveryKey)
    assert(recoveryButton.font.green == .30, "same button retries restricted track color")
    local _, recovered = ns.LevelTrack(recoveryKey)
    assert(recovered == "[3/6]", "restricted rank must not poison the track cache")
    C_Item.GetItemUpgradeInfo = warmUpgradeInfo
    local untracked = CreateFrame()
    ns.PaintGearLevel(untracked, "Bag", "item:9300:1")
    assert(untracked.font.text == 450 and upgradeReads == 1, "untracked warm paint resolves upgrade info once")
    upgradeReads = 0
    ns.SetSetting("ItemLevelAnchorPointBag", "TOPLEFT")
    ns.SetSetting("ItemLevelAnchorPointBag", "DEFAULT")
    assert(upgradeReads == 0, "cached untracked items do not re-query upgrade info on repaint")
    C_Item.GetItemUpgradeInfo = originalUpgradeInfo
    ns.SetSetting("ShowColoredItemLevelString", priorMode)
end
print("PASS gear levels, standalone settings, mouse inspection and warm refresh budgets "..locale)
