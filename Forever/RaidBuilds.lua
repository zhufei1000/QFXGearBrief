-- Forever-only 20-player builds. Archon IDs do not identify client talent tabs.
local _, ns = ...
local data, read = ns.ForeverData, ns.Readable
local locale = GetLocale()
local function tr(en, cn, tw)
    if locale == "zhCN" then return cn end
    if locale == "zhTW" then return tw end
    return en
end
-- The first three entries follow the client's talent tabs. Guardian shares Feral.
local specs = {
    HUNTER=tr({"Beast Mastery","Marksmanship","Survival"},{"野兽控制","射击","生存"},{"野獸控制","射擊","生存"}),
    DRUID=tr({"Balance","Feral","Restoration","Guardian"},{"平衡","野性","恢复","守护"},{"平衡","野性","恢復","守護"}),
    MAGE=tr({"Arcane","Fire","Frost"},{"奥术","火焰","冰霜"},{"秘法","火焰","冰霜"}),
    PALADIN=tr({"Holy","Protection","Retribution"},{"神圣","防护","惩戒"},{"神聖","防護","懲戒"}),
    PRIEST=tr({"Discipline","Holy","Shadow"},{"戒律","神圣","暗影"},{"戒律","神聖","暗影"}),
    ROGUE=tr({"Assassination","Combat","Subtlety"},{"刺杀","战斗","敏锐"},{"刺殺","戰鬥","敏銳"}),
    SHAMAN=tr({"Elemental","Enhancement","Restoration"},{"元素","增强","恢复"},{"元素","增強","恢復"}),
    WARLOCK=tr({"Affliction","Demonology","Destruction"},{"痛苦","恶魔学识","毁灭"},{"痛苦","惡魔學識","毀滅"}),
    WARRIOR=tr({"Arms","Fury","Protection"},{"武器","狂怒","防护"},{"武器","狂怒","防護"}),
}
local buffs = tr({"Flask","Elixir","Food","Weapon buff","Potion"},
    {"合剂","药剂","食物","临时附魔","战斗药水"},{"精煉藥劑","藥劑","食物","暫時附魔","戰鬥藥水"})
local auto = tr("Auto","自动","自動")
local selectSpec = tr("Choose spec","选择天赋","選擇天賦")
local gear = tr("Recommended gear","推荐装备","推薦裝備")
local enchants = tr("Enchants","附魔","附魔")
local more = tr("Hold Shift before hovering for more","按住 Shift 再移入查看更多","按住 Shift 再移入查看更多")
local sourceText = ns.ForeverGearSource
local missingEnchant = tr("No enchant","未附魔","未附魔")
local enchantMatch = tr("Recommended enchant equipped","附魔符合推荐","附魔符合推薦")
local enchantMismatch = tr("Enchant differs from recommendation","附魔与推荐不符","附魔與推薦不符")
local enchantUnknown = tr("Enchant status unavailable","附魔状态暂不可用","附魔狀態暫不可用")
local options = {}
for class, labels in pairs(specs) do
    local items = {{key=0,label=auto}}
    for i,label in ipairs(labels) do items[i+1]={key=i,label=label} end
    options[class]=items
end

local function playerConfigID()
    local spec=C_SpecializationInfo
    local configID
    if spec and spec.GetActiveSpecGroup and spec.GetCombatConfigIDForSpecGroup then
        local group=read(spec.GetActiveSpecGroup())
        if group then configID=read(spec.GetCombatConfigIDForSpecGroup(group)) end
    end
    if not configID and C_ClassTalents and C_ClassTalents.GetActiveConfigID then
        configID=read(C_ClassTalents.GetActiveConfigID())
    end
    return configID
end

-- Camelot's three columns are node groups in one combat configuration.
-- Currency rows may omit unspent groups and need not follow display order.
local function groupPoints(spread,configID)
    local traits=C_Traits
    if not (traits and traits.GetConfigInfo and traits.GetGroupDisplayInfoByTreeID
        and traits.GetGroupCurrencyInfo) then return end
    if not configID then return end
    local config=read(traits.GetConfigInfo(configID))
    local trees=config and read(config.treeIDs)
    local tree=trees and read(trees[1])
    local columns=tree and read(traits.GetGroupDisplayInfoByTreeID(tree))
    if not columns or #columns~=3 then return end
    local ids,positions={},{}
    for i,column in ipairs(columns) do
        local id=read(column.groupID)
        if not id or positions[id] then return end
        ids[i],positions[id],spread[i]=id,i,0
    end
    local groups=read(traits.GetGroupCurrencyInfo(configID,ids))
    if not groups then return end
    for _,group in ipairs(groups) do
        local i=positions[read(group.traitNodeGroupID)]
        if not i then return end
        local currencies=read(group.currencyInfos)
        local currency=currencies and read(currencies[1])
        if currency then
            local spent=read(currency.spent)
            if type(spent)~="number" or spent<0 then return end
            spread[i]=spent
        end
    end
    return true
end

local function tabPoints(unit,spread)
    local api = C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo
    if not api then return end
    local inspect = unit ~= "player"
    for i=1,3 do
        local ok, _, _, _, _, _, _, points = pcall(api, i, inspect, false, inspect and unit or nil)
        points = read(points)
        if not ok or type(points) ~= "number" or points < 0 then return end
        spread[i] = points
    end
    return true
end

local function playerPoints(spread)
    return groupPoints(spread,playerConfigID())
end

-- The client reuses one inspect config. Snapshot its values during the
-- matching INSPECT_READY callback, before any deferred equipment refresh.
function ns.ForeverInspectPoints(unit)
    local spread={}
    local configID=Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID
    if configID and C_Traits and C_Traits.GetGroupCurrencyInfo then
        local ok,loaded=pcall(groupPoints,spread,configID)
        if ok and loaded then return spread end
    end
    if tabPoints(unit,spread) then return spread end
end

local function detect(unit, state, inspectPoints)
    state.points = nil
    local spread=inspectPoints
    if unit=="player" then
        spread=state.spread
        local ok,loaded=pcall(playerPoints,spread)
        if not (ok and loaded) and not tabPoints(unit,spread) then return end
    elseif not spread then return end
    local best,highest=nil,0
    for i=1,3 do
        local points=spread[i]
        if points > highest then
            highest, best = points, i
        elseif points == highest then
            best = nil
        end
    end
    state.points = table.concat(spread, " / ")
    if state.class=="DRUID" and best==2 then
        local role=UnitGroupRolesAssigned and read(UnitGroupRolesAssigned(unit))
        if role=="TANK" then return 4 end
        if role=="DAMAGER" then return 2 end
        -- The same tree supports both roles. Prompt for a choice if ambiguous.
        return nil
    end
    return best
end

local function savedKey(class)
    return class=="HUNTER" and "foreverHunterSpec" or "foreverSpec"..class
end

-- Alternative scores follow the default row order. Sort each requested slot
-- once without modifying the shared data used by other views or bag scoring.
local function supported(build,key)
    return build and (key==build.metric or ((key=="DPS" or key=="USAGE") and build[key]~=nil))
end

local function rankedBuild(build,key)
    if not supported(build,key) or key==build.metric then return build end
    local views=build.rankedViews
    if not views then views={}; build.rankedViews=views end
    if not views[key] then
        local lists=setmetatable({}, {__index=function(cache,slot)
            local scores=build[key][slot]
            if not scores then return end
            local rows={}
            for i,value in ipairs(scores) do rows[i]={value,build.Gear[slot][i][2]} end
            table.sort(rows,function(a,b)
                return a[1]>b[1] or a[1]==b[1] and a[2]<b[2]
            end)
            cache[slot]=rows
            return rows
        end})
        views[key]=setmetatable({metric=key,Gear=lists},{__index=build})
    end
    return views[key]
end

local function savedMetric(class,index)
    local prefs=QFXGearBriefCharacterDB and QFXGearBriefCharacterDB.foreverMetrics
    if type(prefs)=="table" and index then return prefs[class..index] end
end

local function recommendation(frame)
    local state=frame.raidBuild
    local base=state.builds[state.spec]
    local key
    if frame.unit=="player" then key=savedMetric(state.class,state.spec)
    elseif state.previewMetrics then key=state.previewMetrics[state.spec] end
    if supported(base,key) then return rankedBuild(base,key),key end
    return rankedBuild(base,"USAGE")
end

-- Upgrade arrows and their reasons always use the specialization's original
-- metric, regardless of either dropdown or whether the panel has ever opened.
function ns.ForeverPlayerBuild()
    local class=read(select(2,UnitClass("player")))
    local builds=ns.GetForeverBuilds(class,true)
    if not builds then return end
    local manual=QFXGearBriefCharacterDB and QFXGearBriefCharacterDB[savedKey(class)]
    local index=builds[manual] and manual or detect("player",{class=class,spread={}})
    return builds[index]
end

local names, storeName = ns.NewGearItemCache()
local function decodeName(value)
    if not value:find("\\", 1, true) then return value end
    return (value:gsub("\\(.)", function(code)
        if code == "p" then return "|"
        elseif code == "n" then return "\n"
        elseif code == "r" then return "\r"
        else return code end
    end))
end
-- Plain searches use complete record boundaries, including the first row.
-- Keep fallback results separate so hydrated item/spell names always win.
local function nameRow(raw, key)
    local start
    if raw:sub(1,#key) == key then
        start = #key + 1
    else
        local _, last = raw:find("\n"..key, 1, true)
        if not last then return end
        start = last + 1
    end
    return raw:sub(start, (raw:find("\n",start,true) or (#raw+1))-1)
end

local fallbackNames, storeFallback = ns.NewGearItemCache()
local function fallbackName(id)
    if fallbackNames[id] then return fallbackNames[id] end
    local key, name = id.."|"
    if locale=="zhCN" or locale=="zhTW" then
        local row = nameRow(data.fallbackTable,key)
        if row then
            local cn, tw = row:match("^([^|]*)|([^|]*)$")
            name = locale=="zhCN" and cn or tw
        end
    end
    if not name or name=="" then name = nameRow(data.nameTable,key) end
    name = name and decodeName(name) or ("#"..math.abs(id))
    storeFallback(id,name)
    return name
end

local function displayName(id)
    local override = data.localizedNames and data.localizedNames[id]
    if override and override[locale] then return override[locale] end
    if names[id] then return names[id] end
    local name
    if id < 0 then
        if C_Spell and C_Spell.GetSpellName then name = read(C_Spell.GetSpellName(-id)) end
    else
        name = read(C_Item.GetItemInfo(id))
    end
    if name and name ~= "" then storeName(id,name); return name end
    return fallbackName(id)
end

local function choiceName(row)
    local name = displayName(row[2])
    for j=3,#row do name = name.." + "..displayName(row[j]) end
    return name
end

local function enchantID(spell)
    if spell<0 then return data.enchantIDs[-spell] end
    return data.itemEnchantIDs[spell]
end

local usage = tr("Usage","使用率","使用率")
local function gearMetric(build)
    return build.metric=="USAGE" and usage or build.metric
end

local function metricValue(value, metric, withUnit)
    if not value then return "" end
    if not metric or metric==usage then return format("%.1f%%",value) end
    return withUnit and format("%d %s",value,metric) or tostring(value)
end

local bisNote = tr("BIS = highest observed %s, not simulated gain",
    "BIS 表示实战 %s 最高，不代表换装提升","BIS 表示實戰 %s 最高，不代表換裝提升")
local previewNote=tr("Viewing %s only. Recommendations are unchanged.",
    "仅查看 %s 排名，不改变装备推荐","僅查看 %s 排名，不改變裝備推薦")
local maxRanks = 12
local bisTag = "|cffffd100[BIS]|r "
-- BIS always follows the original specialization table. Display rank follows
-- the chosen metric, including when the user only previews a different list.
local topTags={}
for i=1,maxRanks do topTags[i]="|cff40ff59[TOP"..i.."]|r " end
local function rankPrefix(rank,isBis)
    if not isBis then return topTags[rank] end
    return rank==1 and bisTag or bisTag..topTags[rank]
end

local function addRows(list, count, current, other, metric, base, slot)
    local bisID=metric and base.Gear[slot][1][2]
    for i=1,math.min(#list,count) do
        local row = list[i]
        local name = choiceName(row)
        if metric then
            name = name.." · "..sourceText(row[2])
        end
        local color = (current == row[2] or other == row[2]) and "|cff50ef90" or "|cffffffff"
        local prefix = metric and rankPrefix(i,row[2]==bisID) or ""
        local value = metricValue(row[1],metric,true)
        GameTooltip:AddDoubleLine(prefix..color..name.."|r",value,1,1,1,.45,.85,1)
    end
    if metric then GameTooltip:AddLine(format(bisNote,gearMetric(base)),.65,.75,.85,true) end
end

local function active(frame)
    local state = frame.raidBuild
    if not state or not state.enabled or InCombatLockdown() or GameTooltip:IsForbidden()
        or read(UnitGUID(frame.unit)) ~= state.guid then return end
    return state
end

-- Only an explicit zero or an empty permanent-enchant field means missing.
function ns.ForeverEnchantEffect(link)
    if type(read(link))~="string" then return end
    local effect=link:match("item:%d+:(%d*):") or link:match("item:%d+:(%d+)|") or link:match("item:%d+:(%d+)$")
    if effect then return effect=="" and 0 or tonumber(effect) end
end

local armorSlots={[1]=true,[2]=true,[3]=true,[5]=true,[7]=true,[8]=true,[9]=true,[10]=true,[15]=true}
local weapons=Enum.ItemWeaponSubclass or {}
local scopedWeapons={[weapons.Bows or 2]=true,[weapons.Guns or 3]=true,[weapons.Crossbow or 18]=true}
local weaponClass=Enum.ItemClass and Enum.ItemClass.Weapon or 2
function ns.ForeverEnchantSlot(slot, link)
    if armorSlots[slot] then return "armor" end
    if slot~=16 and slot~=17 and slot~=18 then return end
    if not C_Item.GetItemInfoInstant or type(read(link))~="string" then return end
    local _,_,_,equip,_,class,sub=C_Item.GetItemInfoInstant(link)
    equip,class,sub=read(equip),read(class),read(sub)
    if slot==18 then
        if ns.HasRangedSlot and class==weaponClass and scopedWeapons[sub] then return "scope" end
    elseif slot==17 and equip=="INVTYPE_HOLDABLE" then return "held"
    elseif equip=="INVTYPE_SHIELD" then return "shield"
    elseif equip=="INVTYPE_2HWEAPON" then return "twoHand"
    elseif equip=="INVTYPE_WEAPON" or equip=="INVTYPE_WEAPONMAINHAND" or equip=="INVTYPE_WEAPONOFFHAND" then
        return "oneHand"
    end
end

-- Scope choices have no Archon usage sample. Never assign a fabricated rate.
local scopes={{nil,279272},{nil,10548},{nil,18283}}
local scopeTitle=tr("Scope options","可选瞄准镜","可選瞄準鏡")
local twoHandOnly={[-27837]=true,[-1248510]=true,[-7793]=true,[-1219580]=true,
    [-1248607]=true,[-1248636]=true,[6043]=true,[-20030]=true,[-13937]=true,[-13380]=true,[-20036]=true}
local shieldOnly={[-1220623]=true,[-13905]=true,[-20017]=true,[-20016]=true,
    [-13689]=true,[-1219581]=true,[-13817]=true,[12645]=true,[7967]=true}
local heldOnly={[-1219577]=true,[-1219578]=true,[-1219579]=true}
-- Filtered lists must not pin the source lists of previous inspect targets.
local weakKeys = {__mode="k"}
local filtered = {
    shield=setmetatable({},weakKeys), held=setmetatable({},weakKeys), oneHand=setmetatable({},weakKeys),
}
local function enchantOptions(build, slot, kind)
    if kind=="scope" then return scopes end
    if not build or not kind then return end
    local list=build.Enchant[slot]
    local cache=filtered[kind]
    if not list or not cache then return list end
    if not cache[list] then
        local choices={}
        for _,choice in ipairs(list) do
            local id=choice[2]
            local target=shieldOnly[id] and "shield" or heldOnly[id] and "held"
                or twoHandOnly[id] and "twoHand" or "oneHand"
            if target==kind then choices[#choices+1]=choice end
        end
        cache[list]=choices
    end
    if #cache[list]>0 then return cache[list] end
end

local function enchantStatus(list, effect)
    if not effect then return "unknown" end
    if effect==0 then return "missing" end
    if not list or not list[1] then return "present" end
    for i,choice in ipairs(list) do
        if enchantID(choice[2])==effect then
            if list==scopes then return "present",choice[2] end
            return i==1 and "match" or "mismatch",choice[2]
        end
    end
    return list==scopes and "present" or "mismatch"
end

local function tint(star, status)
    if status=="match" then star.tex:SetVertexColor(.25,1,.35)
    elseif status=="missing" then star.tex:SetVertexColor(1,.32,.25)
    else star.tex:SetVertexColor(1,.85,.2) end
end

local function statusText(status, text)
    local label=status=="missing" and missingEnchant or status=="match" and enchantMatch
        or status=="mismatch" and enchantMismatch or enchantUnknown
    if status=="present" then return text or ns.L.EnchantedEquipment or enchants end
    if text and status~="missing" and status~="unknown" then return label.." · "..text end
    return label
end

function ns.UpdateForeverEnchantStar(star, row, frame, kind)
    local state=frame.raidBuild
    local build=state and state.enabled and state.builds[state.spec]
    star.foreverKind=kind
    star.currentEnchantID=ns.ForeverEnchantEffect(star.itemLink)
    star.enchantList=enchantOptions(build,row.index,kind)
    star.enchantState,star.currentChoice=enchantStatus(star.enchantList,star.currentEnchantID)
    tint(star,star.enchantState)
end

function ns.ForeverEnchantTooltip(star)
    local row=star:GetParent()
    local frame=row:GetParent()
    if InCombatLockdown() or GameTooltip:IsForbidden() or read(UnitGUID(frame.unit))~=frame.guid
        or read(row.link)~=star.itemLink then return end
    local list=star.enchantList
    GameTooltip:SetOwner(star,"ANCHOR_RIGHT")
    GameTooltip:AddLine((row.slotName or "").." · "..(list==scopes and scopeTitle or enchants),1,.82,0)
    local status=star.enchantState
    local label=statusText(status,star.currentEnchantText)
    if status=="missing" then GameTooltip:AddLine(label,1,.32,.25)
    elseif status=="match" then GameTooltip:AddLine(label,.25,1,.35)
    else GameTooltip:AddLine(label,1,.85,.2) end
    if list and #list>0 then
        local state=frame.raidBuild
        if list~=scopes then GameTooltip:AddLine(state.labels[state.spec],1,.82,0) end
        addRows(list,#list,star.currentChoice)
    end
    GameTooltip:Show()
end

local function showSlot(row)
    local state = active(row:GetParent())
    if not state or not state.spec then return end
    local build = recommendation(row:GetParent())
    local slot = row.index
    if slot == 12 or slot == 14 then slot = slot - 1 end
    local items = build.Gear[slot]
    if not items then return end
    local full = IsShiftKeyDown()
    if full or not GameTooltip:IsOwned(row) then
        GameTooltip:SetOwner(row,"ANCHOR_RIGHT")
    else
        GameTooltip:AddLine(" ")
    end
    GameTooltip:AddLine(state.labels[state.spec].." · "..gear,1,.82,0)
    local link = read(row.link)
    addRows(items,full and #items or 3,link and tonumber(link:match("item:(%d+)")),nil,gearMetric(build),state.builds[state.spec],slot)
    if not full then GameTooltip:AddLine(more,.65,.7,.75) end
    GameTooltip:Show()
end

local title = gear
local equipped = tr("Equipped","已装备","已裝備")
local missing = tr("Missing","未获取","未取得")
local unknown = tr("Unknown","待确认","待確認")
local unlisted = tr("N/R","未上榜","未上榜")
local help = tr("View only · Click an icon for rankings · Shift-click to link",
    "中间榜单仅供查看 · 点击图标切换排行 · Shift 点击发送链接",
    "中間榜單僅供查看 · 點擊圖示切換排行 · Shift 點擊發送連結")
local choose = tr("Choose a spec above","请在上方选择专精","請在上方選擇專精")
local slotNames = {}
for _,slot in ipairs(ns.InspectItems.Slots) do slotNames[slot.index]=slot.name or ("#"..slot.index) end
local panel
local render, showRanking
local function stateOfPanel()
    return panel and panel.owner and active(panel.owner)
end

local function textAt(parent, font, x, y, width, align)
    local text=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
    text:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    text:SetWidth(width)
    text:SetWordWrap(false)
    text:SetJustifyH(align or "LEFT")
    ns.Skin.Font(text)
    return text
end

local function texture(parent,size,x,y)
    local icon=parent:CreateTexture(nil,"ARTWORK")
    icon:SetSize(size,size)
    icon:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    icon:SetTexCoord(.08,.92,.08,.92)
    ns.Skin.SquareIcon(icon)
    return icon
end

-- Only successful, static item lookups are retained. Equipped links stay on the owner.
local cache, storeDetails = ns.NewGearItemCache()
local retryAt, rememberRequest = ns.NewGearItemCache()
local function requestItem(id)
    if not id or id <= 0 or cache[id] or not C_Item.RequestLoadItemDataByID then return end
    local now=GetTime()
    if retryAt[id] and retryAt[id]>now then return end
    if C_Item.IsItemDataCachedByID and read(C_Item.IsItemDataCachedByID(id)) then return end
    rememberRequest(id,now+30)
    C_Item.RequestLoadItemDataByID(id)
end

-- Prime just the player's initial page when the sidebar resolves a build.
-- No login scan, inspect traffic or decoding of other specializations.
local function primeRows(rows,count)
    if not rows then return end
    for i=1,math.min(count,#rows) do
        local choice=rows[i]
        for j=2,#choice do requestItem(choice[j]) end
    end
end

local function primePreview(state,build,base)
    if not build or state.primed==build then return end
    state.primed=build
    for _,slot in ipairs(ns.InspectItems.Slots) do
        local key=slot.index
        if key~=12 and key~=14 then
            primeRows(build.Gear[key],(key==11 or key==13) and 2 or 1)
        end
    end
    for key=1,5 do primeRows(build.Consumable[key],key==4 and 1 or 3) end
    local weapon=state.class=="HUNTER" and ns.HasRangedSlot and 18 or 16
    primeRows(base.Gear[weapon],maxRanks)
end

local function itemIcon(icon)
    icon=read(icon)
    if type(icon)=="number" and icon>0 and icon~=134400 then return icon end
end

local function details(id)
    if cache[id] then return cache[id] end
    if id < 0 then
        local spell=-id
        local icon=C_Spell and C_Spell.GetSpellTexture and read(C_Spell.GetSpellTexture(spell))
        local link
        if C_Spell and C_Spell.GetSpellLink then link=read(C_Spell.GetSpellLink(spell)) end
        local info={name=displayName(id),icon=icon or 134400,link=link}
        if icon and link then storeDetails(id,info) end
        return info
    end
    local name,link,quality,_,_,_,_,_,_,icon=C_Item.GetItemInfo(id)
    name,link,quality,icon=read(name),read(link),read(quality),itemIcon(icon)
    -- Local artwork is often ready before the server sends the item hyperlink.
    if not icon and C_Item.GetItemIconByID then icon=itemIcon(C_Item.GetItemIconByID(id)) end
    if not icon and C_Item.GetItemInfoInstant then
        icon=itemIcon(select(5,C_Item.GetItemInfoInstant(id)))
    end
    local info={name=name or fallbackName(id),link=link,quality=quality,icon=icon or 134400}
    if name and link and quality and icon then
        storeDetails(id,info)
        storeName(id,name)
    else
        panel.waiting[id]=true
        if not icon then panel.missingIcon=true end
    end
    return info
end

local function qualityColor(info)
    if info.quality then
        local r,g,b=C_Item.GetItemQualityColor(info.quality)
        return r,g,b
    end
    return 1,1,1
end

local function hideTip() GameTooltip:Hide() end
local function tip(button)
    if not stateOfPanel() or not button.list then return end
    GameTooltip:SetOwner(button,"ANCHOR_CURSOR")
    if button.link then GameTooltip:SetHyperlink(button.link) end
    GameTooltip:AddLine(button.caption,1,.82,0)
    if button.currentText then GameTooltip:AddLine(button.currentText,.4,1,.6) end
    addRows(button.list,#button.list,button.current,button.other,button.metric,panel.base,button.rankSlot)
    GameTooltip:Show()
end

local function click(button)
    if not stateOfPanel() then return end
    if IsShiftKeyDown() then
        if button.link then ChatEdit_InsertLink(button.link) end
    elseif button.list then
        showRanking(button)
    end
end

local function control(parent,x,y,w,h)
    local b=CreateFrame("Button",nil,parent)
    b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    b:SetSize(w,h)
    b:SetScript("OnEnter",tip)
    b:SetScript("OnLeave",hideTip)
    b:SetScript("OnClick",click)
    return b
end

local function gearIcon(parent,x,y)
    local b=control(parent,x,y,44,44)
    b.border=b:CreateTexture(nil,"BACKGROUND")
    b.border:SetAllPoints()
    b.icon=texture(b,40,2,-2)
    b.state=textAt(b,"GameFontNormalSmall",-5,-31,54,"CENTER")
    b.state:SetShadowOffset(1,-1)
    return b
end

local function gearSlot(parent,slot,x,y,direction)
    local b=gearIcon(parent,x,y)
    b.slot=slot
    b.weapon=slot>=16
    if b.weapon then
        b.extra=gearIcon(parent,x,y+48)
    else
        b.extra=gearIcon(parent,x+48*direction,y)
    end
    b.star=control(parent,0,0,22,22)
    b.star.tex=b.star:CreateTexture(nil,"ARTWORK")
    b.star.tex:SetAllPoints()
        b.star.tex:SetAtlas("PetJournal-FavoritesIcon")
    b.direction=direction
    panel.gear[slot]=b
end

local function metricOptions(base,includeAuto)
    local items={}
    if not base then return items end
    if includeAuto then items[1]={key=0,label=auto.." · "..usage} end
    for _,key in ipairs({"DPS","HPS","USAGE"}) do
        if supported(base,key) then
            items[#items+1]={key=key,label=key=="USAGE" and usage or key}
        end
    end
    return items
end

local function slotOptions()
    local items={}
    for _,slot in ipairs(ns.InspectItems.Slots) do
        local key=slot.index
        local button=panel.gear[key]
        if key~=12 and key~=14 and button and button.list then
            items[#items+1]={key=key,label=slotNames[key]}
        end
    end
    return items
end

local function makeContent(body)
    panel.gear, panel.buffs, panel.ranks={},{},{}
    for col,key in ipairs({1,5,3,2}) do
        local x=14+(col-1)*133
        textAt(body,"GameFontNormal",x,-78,130):SetText(buffs[key])
        for i=1,3 do
            local b=control(body,x,-100-(i-1)*42,129,40)
            b.key,b.index=key,i
            b.icon=texture(b,24,0,-2)
            b.icon2=texture(b,16,10,-12)
            b.name=textAt(b,nil,28,-2,100)
            b.rate=textAt(b,nil,28,-19,100)
            b.rate:SetTextColor(.7,.7,.7)
            panel.buffs[#panel.buffs+1]=b
        end
    end
    local left,right={1,2,3,15,5,false,false,9},{10,6,7,8,11,12,13,14}
    for i=1,8 do
        local y=-248-(i-1)*46
        if left[i] then gearSlot(body,left[i],14,y,1) end
        gearSlot(body,right[i],494,y,-1)
    end
    -- Compare weapons vertically; only the top temporary-enchant icon sits above them.
    local count=ns.HasRangedSlot and 3 or 2
    local first=258-(count-1)*36
    for i=1,count do
        gearSlot(body,15+i,first+(i-1)*72,-583,0)
    end
    panel.weaponBuff=control(body,267,-509,26,26)
    panel.weaponBuff.icon=texture(panel.weaponBuff,26,0,0)
    panel.weaponBuff.icon2=texture(panel.weaponBuff,16,10,-10)
    panel.slotMenu=ns.QFXWidgets:EditorDropdown(body,{
        width=176,items=slotOptions,
        checked=function(key) return panel.selected and panel.selected.rankSlot==key end,
        onPick=function(key)
            local b=panel.gear[key]
            if stateOfPanel() and b and b.list then showRanking(b) end
        end,
    })
    panel.slotMenu:SetHeight(23)
    panel.slotMenu:SetPoint("TOPLEFT",body,"TOPLEFT",136,-241)
    panel.usage=ns.QFXWidgets:EditorDropdown(body,{
        width=100,items=function() return metricOptions(panel.base,false) end,
        checked=function(key) return key==panel.viewMetric end,
        onPick=function(key)
            local b=panel.selected
            if stateOfPanel() and b and b.rankSlot and supported(panel.base,key) then
                panel.viewMetric=key
                showRanking(b)
            end
        end,
    })
    panel.usage:SetHeight(23)
    panel.usage:SetPoint("TOPLEFT",body,"TOPLEFT",318,-241)
    panel.fixedMetric=textAt(body,"GameFontNormal",318,-246,100,"RIGHT")
    -- Keep the list within the 240px above the weapon buff.
    local pitch=240/maxRanks
    for i=1,maxRanks do
        local row=control(body,136,-268-(i-1)*pitch,282,pitch-1)
        row.bar=row:CreateTexture(nil,"BACKGROUND")
        row.bar:SetPoint("TOPLEFT",0,0)
        row.bar:SetHeight(pitch-2)
        row.icon=texture(row,18,2,-1)
        row.name=textAt(row,nil,26,-2,196)
        row.rate=textAt(row,nil,224,-2,56,"RIGHT")
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        row:SetScript("OnEnter",function(self)
            if not stateOfPanel() then return end
            GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
            if self.link then GameTooltip:SetHyperlink(self.link) end
            if not self.link or self.choice[3] then GameTooltip:AddLine(choiceName(self.choice),1,1,1) end
            if self.metric and self.choice then
                GameTooltip:AddLine(sourceText(self.choice[2], true),.65,.75,.85,true)
                GameTooltip:AddLine(format(bisNote,gearMetric(panel.base)),.65,.75,.85,true)
                if self.preview then GameTooltip:AddLine(format(previewNote,self.metric),.65,.75,.85,true) end
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnClick",function(self)
            if IsShiftKeyDown() and self.link then ChatEdit_InsertLink(self.link) end
        end)
        panel.ranks[i]=row
    end
    local note=textAt(body,nil,14,-223,532,"CENTER")
    note:SetText(help)
    note:SetTextColor(.65,.75,.85)
end

local function listen()
    if not next(panel.waiting) then
        panel:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
        return
    end
    panel:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    for id in pairs(panel.waiting) do requestItem(id) end
    -- A cold client can briefly lack even the instant icon. Recheck twice
    -- if the load event arrived before the panel subscribed.
    if not panel.missingIcon or panel.iconTimer or (panel.iconRetries or 0)>=2 then return end
    local owner=panel.owner
    panel.iconRetries=(panel.iconRetries or 0)+1
    local function retry()
        if panel.iconTimer~=retry then return end
        panel.iconTimer=nil
        if panel.owner==owner and panel.missingIcon and not panel.queued and stateOfPanel() then render() end
    end
    panel.iconTimer=retry
    C_Timer.After(panel.iconRetries==1 and .25 or 1,retry)
end

showRanking=function(button)
    panel.selected=button
    local slot=button.rankSlot
    local list,metric=button.list,nil
    local bisID=slot and panel.base.Gear[slot][1][2]
    local preview=false
    if slot then
        local view=rankedBuild(panel.base,panel.viewMetric)
        list,metric=view.Gear[slot],gearMetric(view)
        preview=view.metric~=panel.recommendedMetric
    end
    local scale=metric and metric~=usage and list[1][1] or 100
    panel.slotMenu:SetText(slot and slotNames[slot] or button.caption)
    panel.usage:SetText(metric or "")
    if slot then
        panel.usage:Show()
        panel.fixedMetric:Hide()
    else
        panel.usage:Hide()
        panel.fixedMetric:SetText(list==scopes and "" or usage)
        panel.fixedMetric:Show()
    end
    for i,row in ipairs(panel.ranks) do
        local choice=list[i]
        if choice then
            local id=choice[2]
            local info=details(id)
            local worn=id==button.current or id==button.other
            row.choice,row.link,row.metric,row.preview=choice,info.link,metric,preview
            row.icon:SetTexture(info.icon)
            if choice[3] then details(choice[3]) end
            local prefix=metric and rankPrefix(i,id==bisID) or ""
            row.name:SetText(prefix..(choice[3] and choiceName(choice) or info.name))
            row.rate:SetText(metricValue(choice[1],metric))
            if choice[1] then row.bar:Show() else row.bar:Hide() end
            row.bar:SetWidth(math.max(1,282*math.min(choice[1] or 0,scale)/scale))
            if worn then
                row.bar:SetColorTexture(.1,.65,.3,.45)
                row.name:SetTextColor(.4,1,.55)
            else
                row.bar:SetColorTexture(.12,.43,.68,.35)
                row.name:SetTextColor(qualityColor(info))
            end
            row:Show()
        else
            row:Hide()
        end
    end
    listen()
end

-- Snapshot actual item IDs, never texture IDs. Different items can share artwork.
local function readEquipment()
    wipe(panel.owned)
    for slot in pairs(panel.gear) do
        local entry=panel.owner.slotCache[slot]
        local link=entry and read(entry.link)
        local id=type(link)=="string" and tonumber(link:match("item:(%d+)")) or nil
        panel.equipped[slot]=id
        if id then panel.owned[id]=true end
    end
end

-- Count APIs include the bank. On clients without a readable count, build
-- one carried-item index per bag change, never one scan per recommendation.
local function carriedItems()
    local size=C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
    local item=C_Container and C_Container.GetContainerItemID or GetContainerItemID
    if not size or not item then return end
    local ids={}
    for bag=0,NUM_BAG_SLOTS or 4 do
        local n=read(size(bag))
        if type(n)~="number" then return end
        for slot=1,n do
            local id=item(bag,slot)
            if issecretvalue and issecretvalue(id) then return end
            if id then ids[id]=true end
        end
    end
    return ids
end

local function ownsItem(id)
    -- Match retail: include character bank and reagent bank, never item charges.
    local count=C_Item.GetItemCount and read(C_Item.GetItemCount(id,true,false,true))
    if type(count)~="number" and GetItemCount and GetItemCount~=C_Item.GetItemCount then
        count=read(GetItemCount(id,true))
    end
    if type(count)=="number" then return count>0 end
    if panel.carried==nil then panel.carried=carriedItems() or false end
    if panel.carried then return panel.carried[id]==true end
    -- An unreadable result alone proves neither ownership nor absence.
    panel.waiting[id]=true
end

local function drawIcon(b,id,link,rank,owned)
    local info=details(id)
    b.link=link or info.link
    b.itemID=id
    b.icon:SetTexture(info.icon)
    local isBis=id==panel.base.Gear[b.rankSlot][1][2]
    local dim=owned==false
    b.icon:SetDesaturated(dim)
    local brightness=dim and .55 or 1
    b.icon:SetVertexColor(brightness,brightness,brightness)
    local r,g,blue=qualityColor(info)
    if dim then r,g,blue=.4,.4,.4 end
    b.border:SetColorTexture(r,g,blue,.95)
    b.state:SetText(dim and missing or owned==nil and unknown or
        (isBis and "BIS" or rank and ("TOP"..rank) or unlisted))
    if not owned then b.state:SetTextColor(.92,.92,.92)
    elseif isBis then b.state:SetTextColor(1,.82,0)
    elseif rank then b.state:SetTextColor(.25,1,.35)
    else b.state:SetTextColor(.78,.78,.78) end
end

local function renderGear(b,build)
    local slot=b.slot
    local paired=slot>=11 and slot<=14
    local key=paired and (slot==12 or slot==14) and slot-1 or slot
    b.rankSlot,b.extra.rankSlot=key,key
    local list=build.Gear[key]
    if not list then
        b.list,b.extra.list,b.star.list=nil,nil,nil
        b:Hide()
        b.extra:Hide()
        b.star:Hide()
        return
    end
    b:Show()
    b.metric=gearMetric(build)
    b.extra.metric=b.metric
    local entry=panel.owner.slotCache[slot]
    local current,link=panel.equipped[slot],entry and read(entry.link)
    local other=paired and panel.equipped[slot==key and key+1 or key] or nil
    -- Match the two highest-ranked rings/trinkets to the actual slots, without duplicates.
    local rank=1
    if paired and list[2] then
        local first,second=panel.equipped[key],panel.equipped[key+1]
        local swap=first==list[2][2] or second==list[1][2]
        if (slot==key)==swap then rank=2 end
    end
    local id=list[rank][2]
    b.caption,b.list,b.current,b.other=slotNames[slot].." · "..gear,list,current,other
    local owned=true
    if panel.personal then
        if panel.owned[id]==nil then panel.owned[id]=ownsItem(id) end
        owned=panel.owned[id]
    end
    drawIcon(b,id,current==id and link or nil,rank,owned)
    local anchor=b
    local extra=b.extra
    if current and current~=id then
        local position
        for i=1,math.min(maxRanks,#list) do if list[i][2]==current then position=i; break end end
        extra.caption,extra.list,extra.current,extra.other=slotNames[slot].." · "..equipped,list,current,other
        drawIcon(extra,current,link,position,true)
        extra:Show()
        if not b.weapon then anchor=extra end
    else
        if panel.selected==extra then panel.selected=b end
        extra:Hide()
    end
    local star=b.star
    local kind=link and ns.ForeverEnchantSlot(slot,link)
    star.list=enchantOptions(build,slot,kind or (not link and "armor"))
    if not star.list then star:Hide(); return end
    star.caption=slotNames[slot].." · "..(star.list==scopes and scopeTitle or enchants)
    local mark=entry and entry.row and entry.row.enchantFrame
    star.state,star.current=enchantStatus(star.list,ns.ForeverEnchantEffect(link))
    tint(star,star.state)
    local currentName=mark and mark:IsShown() and mark.itemLink==link and read(mark.currentEnchantText) or nil
    star.currentText=statusText(star.state,currentName)
    star:ClearAllPoints()
    if b.weapon then star:SetPoint("LEFT",b,"RIGHT",2,0)
    elseif b.direction<0 then star:SetPoint("TOPRIGHT",anchor,"TOPLEFT",-2,-4)
    else star:SetPoint("TOPLEFT",anchor,"TOPRIGHT",2,-4) end
    star:Show()
end

local function renderBuff(b,build)
    b.list,b.caption=build.Consumable[b.key],buffs[b.key]
    local choice=b.list[b.index]
    if not choice then b:Hide(); return end
    local info=details(choice[2])
    b.link=info.link
    b.icon:SetTexture(info.icon)
    if choice[3] then
        b.icon2:SetTexture(details(choice[3]).icon)
        b.icon2:Show()
    else b.icon2:Hide() end
    b.name:SetText(choice[3] and choiceName(choice) or info.name)
    b.name:SetTextColor(qualityColor(info))
    b.rate:SetText(format("%.1f%%",choice[1]))
    b:Show()
end

local function renderWeaponBuff(build)
    local b=panel.weaponBuff
    b.list,b.caption=build.Consumable[4],buffs[4]
    local choice=b.list[1]
    if not choice then b:Hide(); return end
    local info=details(choice[2])
    b.link=info.link
    b.icon:SetTexture(info.icon)
    if choice[3] then
        b.icon2:SetTexture(details(choice[3]).icon)
        b.icon2:Show()
    else b.icon2:Hide() end
    b:Show()
end

local function layout()
    local owner=panel.owner
    local right=read(owner:GetRight())
    local scale=right and math.min(1,math.max(.4,(UIParent:GetWidth()-right-8)/560),
        (UIParent:GetHeight()-16)/640) or 1
    panel:SetScale(scale)
end

render=function()
    local state=stateOfPanel()
    if not state then return end
    local build,manualMetric=recommendation(panel.owner)
    local base=state.builds[state.spec]
    if panel.base~=base then
        panel.base=base
        panel.viewMetric=base and base.metric
    end
    panel.recommendedMetric=build and build.metric
    if build then
        panel.recommendMenu:Show()
        panel.recommendLabel:Show()
        panel.recommendMenu:SetText((manualMetric and "" or auto.." · ")..gearMetric(build))
    else
        panel.recommendMenu:Hide()
        panel.recommendLabel:Hide()
    end
    panel.menu:SetText(state.manual and state.labels[state.manual] or
        (state.detected and (auto.." · "..state.labels[state.detected]) or selectSpec))
    panel.title:SetText((state.labels[state.spec] or selectSpec).." · "..title)
    panel.updated:SetText(build and build.date or "")
    local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[state.class]
    if coords then panel.classIcon:SetTexCoord(unpack(coords)) end
    panel.talentPoints:SetText(state.points or "—")
    layout()
    wipe(panel.waiting)
    panel.missingIcon=nil
    if not build then
        panel.body:Hide()
        panel.prompt:Show()
        listen()
        return
    end
    panel.prompt:Hide()
    panel.body:Show()
    for _,b in ipairs(panel.buffs) do renderBuff(b,build) end
    renderWeaponBuff(build)
    readEquipment()
    for _,b in pairs(panel.gear) do renderGear(b,build) end
    local selected=panel.selected
    if not selected or not selected:IsShown() or not selected.list then
        selected=state.class=="HUNTER" and panel.gear[18] or panel.gear[16]
    end
    showRanking(selected)
end

-- Coalesce item hydration and inventory bursts; closed windows do no work.
local function queue()
    if not panel or not panel.owner or panel.queued then return end
    panel.queued=true
    C_Timer.After(0,function()
        panel.queued=nil
        if panel.owner and panel:IsShown() and not InCombatLockdown() then render() end
    end)
end

local rankLabels = {}
for i=1,maxRanks do rankLabels[i]="[TOP|cff00e6e6"..i.."|r]" end
local notRanked = "[N/R]"

-- Use the inspected unit's equipment and build, independently of the open panel.
local function updateBadges(frame, spec)
    local build = spec and recommendation(frame)
    local base = frame.raidBuild.builds[spec]
    if frame.unit=="player" and not InCombatLockdown() then primePreview(frame.raidBuild,build,base) end
    for _, slot in ipairs(ns.InspectItems.Slots) do
        local index = slot.index
        local entry = frame.slotCache[index]
        local row = entry.row
        local key = (index==12 or index==14) and index-1 or index
        local list = build and build.Gear[key]
        local link = read(entry.link)
        local id = type(link)=="string" and tonumber(link:match("item:(%d+)"))
        local badge = row.badgeString
        local star = row.enchantFrame
        if star and star:IsShown() and star.itemLink==link then
            ns.UpdateForeverEnchantStar(star,row,frame,star.foreverKind)
        end
        row.badgeRanked = nil
        if list and #list>0 and id and entry.level>0 then
            local rank
            for i=1,math.min(maxRanks,#list) do
                if list[i][2]==id then rank=i; break end
            end
            row.badgeRanked = rank~=nil
            local isBis=id==base.Gear[key][1][2]
            badge:SetText(isBis and "[BIS]" or rankLabels[rank] or notRanked)
            if isBis or rank then badge:SetTextColor(.25,1,.35)
            else badge:SetTextColor(.55,.55,.55) end
        else
            badge:SetText("")
        end
    end
end

local function pick(key)
    local state=stateOfPanel()
    if not state then return end
    if key~=0 and not state.builds[key] then return end
    local refreshAuto=key==0 and (state.manual or not state.detected)
    state.manual=key~=0 and key or nil
    if panel.owner.unit=="player" then
        QFXGearBriefCharacterDB=QFXGearBriefCharacterDB or {}
        QFXGearBriefCharacterDB[state.savedKey]=state.manual
        if refreshAuto then state.detected=detect("player",state) end
        ns.ForeverUpgrades:InvalidateGearUpgrades()
    end
    state.spec=state.manual or state.detected
    updateBadges(panel.owner, state.spec)
    ns.RelayoutForeverRanks(panel.owner)
    render()
end

local function pickRecommendation(key)
    local state=stateOfPanel()
    if not state or not state.spec then return end
    local base=state.builds[state.spec]
    if key~=0 and not supported(base,key) then return end
    local value=key~=0 and key or nil
    if panel.owner.unit=="player" then
        QFXGearBriefCharacterDB=QFXGearBriefCharacterDB or {}
        local db=QFXGearBriefCharacterDB
        if type(db.foreverMetrics)~="table" then db.foreverMetrics={} end
        db.foreverMetrics[state.class..state.spec]=value
    else
        state.previewMetrics=state.previewMetrics or {}
        state.previewMetrics[state.spec]=value
    end
    updateBadges(panel.owner,state.spec)
    ns.RelayoutForeverRanks(panel.owner)
    render()
end

local function makePanel()
    panel=CreateFrame("Frame","QFXGearBriefForeverRecommendationPanel",UIParent,"BackdropTemplate")
    panel:Hide()
    panel:SetSize(560,640)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
        tile=true,tileSize=8,edgeSize=16,insets={left=4,right=4,top=4,bottom=4}})
    panel:SetBackdropColor(0,0,0,.95)
    ns.Skin.Shell(panel)
    panel.waiting,panel.owned,panel.equipped={},{},{}
    local icon=texture(panel,28,14,-14)
    icon:SetTexture(132164)
    panel.classIcon=icon
    if CLASS_ICON_TCOORDS then
        icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
    end
    panel.title=textAt(panel,"GameFontNormalLarge",50,-14,310)
    panel.updated=textAt(panel,nil,363,-16,156,"RIGHT")
    panel.updated:SetTextColor(.65,.65,.65)
    local close=CreateFrame("Button",nil,panel,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-8,-8)
    close:SetScript("OnClick",function() panel:Hide() end)
    ns.Skin.CloseButton(close)
    panel.menu=ns.QFXWidgets:EditorDropdown(panel,{
        width=202,items=function()
            local state=stateOfPanel()
            return state and options[state.class] or {}
        end,
        checked=function(key)
            local state=stateOfPanel()
            return state and key==(state.manual or 0)
        end,
        disabled=function() return not stateOfPanel() end,
        onPick=pick,
    })
    panel.menu:SetHeight(24)
    panel.menu:SetPoint("TOPLEFT",panel,"TOPLEFT",14,-44)
    panel.recommendLabel=textAt(panel,"GameFontNormalSmall",220,-50,52,"RIGHT")
    panel.recommendLabel:SetText(tr("Rank by","推荐","推薦"))
    panel.recommendMenu=ns.QFXWidgets:EditorDropdown(panel,{
        width=124,items=function() return metricOptions(panel.base,true) end,
        checked=function(key)
            if not stateOfPanel() then return false end
            local _,manual=recommendation(panel.owner)
            return key==(manual or 0)
        end,
        onPick=pickRecommendation,
    })
    panel.recommendMenu:SetHeight(24)
    panel.recommendMenu:SetPoint("TOPLEFT",panel,"TOPLEFT",278,-44)
    panel.talentPoints=textAt(panel,nil,406,-49,134,"RIGHT")
    panel.prompt=textAt(panel,"GameFontNormalLarge",30,-286,500,"CENTER")
    panel.prompt:SetText(choose)
    panel.body=CreateFrame("Frame",nil,panel)
    panel.body:SetAllPoints(panel)
    makeContent(panel.body)
    panel:SetScript("OnHide",function(self)
        self.owner,self.selected,self.base,self.viewMetric=nil,nil,nil,nil
        self.carried,self.personal=nil,nil
        self.iconTimer,self.iconRetries,self.missingIcon=nil,nil,nil
        self:UnregisterEvent("BANKFRAME_OPENED")
        self:UnregisterEvent("BANKFRAME_CLOSED")
        self:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        self:UnregisterEvent("BAG_UPDATE_DELAYED")
        hideTip()
    end)
    panel:SetScript("OnEvent",function(self,event,id,success)
        if event=="ITEM_DATA_LOAD_RESULT" then
            id=read(id)
            if not self.waiting[id] or not read(success) then return end
            self.waiting[id]=nil
        end
        self.carried=nil
        queue()
    end)
    table.insert(UISpecialFrames,"QFXGearBriefForeverRecommendationPanel")
end

local function closeFor(frame)
    if panel and panel.owner==frame then panel:Hide() end
end

local function toggle(frame)
    if panel and panel.owner==frame then panel:Hide(); return end
    if not active(frame) then return end
    if not panel then makePanel() end
    panel:Hide()
    panel.owner=frame
    if frame.unit=="player" and not frame.raidBuild.spec then
        ns.UpdateRaidBuild(frame,{talentsDirty=true})
        if frame.raidBuild.spec then
            ns.RelayoutForeverRanks(frame)
            ns.ForeverUpgrades:InvalidateGearUpgrades()
        end
    end
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT",frame,"TOPRIGHT",4,0)
    panel:RegisterEvent("PLAYER_REGEN_ENABLED")
    panel.personal=frame.unit=="player" or (frame.guid~=nil and frame.guid==read(UnitGUID("player")))
    if panel.personal then
        panel:RegisterEvent("BAG_UPDATE_DELAYED")
        panel:RegisterEvent("BANKFRAME_OPENED")
        panel:RegisterEvent("BANKFRAME_CLOSED")
    end
    panel:Show()
    render()
end

local function create(frame)
    local entry=CreateFrame("Button",nil,frame,"UIPanelButtonTemplate")
    entry:SetSize(154,22)
    entry:SetText(title)
    ns.Skin.Button(entry)
    entry:SetPoint("TOPRIGHT",frame,"BOTTOMRIGHT",-4,-2)
    entry:SetFrameLevel(frame:GetFrameLevel()+8)
    entry:SetScript("OnClick",function() toggle(frame) end)
    frame:HookScript("OnHide",function() closeFor(frame) end)
    frame:HookScript("OnSizeChanged",function()
        if panel and panel.owner==frame then queue() end
    end)
    for i=1,#ns.InspectItems.Slots do frame["item"..i]:HookScript("OnEnter",showSlot) end
    frame.raidBuild={spread={},entry=entry}
    return frame.raidBuild
end

function ns.UpdateRaidBuild(frame, view)
    local state=frame.raidBuild
    local class=read(select(2,UnitClass(frame.unit)))
    if not specs[class] or not ns.ForeverClassData[class] or not frame.guid then
        if state then
            state.enabled=false
            state.entry:Hide()
            closeFor(frame)
        end
        return
    end
    if not state then state=create(frame) end
    if not state.enabled or state.class~=class or state.guid~=frame.guid or view.newSession then
        closeFor(frame)
        state.guid,state.enabled,state.manual=frame.guid,true,nil
        state.previewMetrics=nil
        state.class,state.builds,state.labels=class,ns.GetForeverBuilds(class,frame.unit=="player"),specs[class]
        state.savedKey=savedKey(class)
        local saved=frame.unit=="player" and QFXGearBriefCharacterDB and QFXGearBriefCharacterDB[state.savedKey]
        if type(saved)=="number" and state.labels[saved] then state.manual=saved end
        view.talentsDirty=true
    end
    if view.talentsDirty or not state.points then
        state.detected=detect(frame.unit,state,view.guid==frame.guid and view.inspectPoints)
        view.talentsDirty=nil
    end
    view.newSession=nil
    state.spec=state.manual or state.detected
    updateBadges(frame, state.spec)
    state.entry:Show()
    if panel and panel.owner==frame then queue() end
end
