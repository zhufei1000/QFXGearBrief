local ns, events, panel, tick, combat = ...
local source, command = ns.ForeverGearSource, SlashCmdList.QFXGEARSOURCE
assert(SLASH_QFXGEARSOURCE1 == "/qfxsource" and command)
local oldTime, oldSecret, oldInstance, oldApi, oldType, oldPrint =
    GetTime, issecretvalue, GetInstanceInfo, C_TransmogCollection, TRANSMOG_SOURCE_3, print
local now, hidden, calls, output = 100, {}, 0, {}
function GetTime() return now end
function issecretvalue(v) return rawequal(v,hidden) end
function GetInstanceInfo() return "Dungeon" end
function print(line) output[#output+1]=line end
local function last() return output[#output] end
local head = panel.ranks[1].choice[2]
local boots, ring = 13967, 272408
local builtin = source(boots)
local vendor = source(ring)
local zh = GetLocale():sub(1,2)=="zh"
assert(vendor:find(zh and "商人" or "Vendor",1,true))
local oldFaction = UnitFactionGroup
function UnitFactionGroup() return "Alliance" end
local alliance = source(13965)
-- A warm hit must return the cached string without touching the decoder.
local packed=ns.ForeverSourceCandidates[13965]
ns.ForeverSourceCandidates[13965]="invalid"
assert(source(13965)==alliance)
ns.ForeverSourceCandidates[13965]=packed
function UnitFactionGroup() return "Horde" end
assert(source(13965)~=alliance and source(13965,true):find("#4974") and source(13965,true):find("#5102"))
local leather = ({zhCN="制皮",zhTW="製皮"})[GetLocale()] or "Leatherworking"
assert(source(252605):find(leather,1,true))
assert(source(275968):find(zh and "友善" or "Friendly",1,true))
assert(source(275972):find(zh and "尊敬" or "Honored",1,true))
assert(source(13359):find(zh and "待核" or "unconfirmed",1,true))
assert(source(811)==(zh and "世界掉落" or "World Drop"))
assert(select(2,source(14616,true):gsub("\n",""))==5)
local items,total=0,0
for id,entry in pairs(ns.ForeverSourceCandidates) do
    local _,breaks=entry:gsub("\n","")
    local sources=ns.ForeverSourceCount(id)
    assert(sources==breaks+1, "source count disagrees with packed rows for "..id)
    items,total=items+1,total+sources
    local text=source(id,true)
    assert(text and text~="" and not text:find("nil"),id)
    if zh then assert(not text:find("[a-zA-Z]"),id.." "..text) end
end
assert(items>512 and total>=items, "source catalog must exercise FIFO eviction")
if ns.ForeverSourceCandidates[22317] and zh then
    assert(source(22317,true):find(GetLocale()=="zhCN" and "塞尔德林" or "瑟爾倫",1,true))
end
-- Once the FIFO has wrapped, the same item must be decoded again.
for id in pairs(ns.ForeverSourceCandidates) do
    if id~=13965 then ns.FormatForeverSource(id) end
end
ns.ForeverSourceCandidates[13965]="invalid"
assert(not ns.FormatForeverSource(13965))
ns.ForeverSourceCandidates[13965]=packed
assert(ns.FormatForeverSource(13965))
UnitFactionGroup=oldFaction
command("scan")
for i=1,350 do tick() end
assert(last():find(" "..items.." · .- 0 · .- 0$"),last())
command("")
assert(last():find("no API",1,true) and last():find(builtin,1,true))
local listed, mismatch, invalid = 278614, 280898, 279910
local baseMismatch,baseInvalid=source(mismatch),source(invalid)
local api = {}
C_TransmogCollection = api
TRANSMOG_SOURCE_3 = "Crafted"
function api.GetItemInfo(id)
    calls = calls + 1
    if id == invalid then error("not supported") end
    if id == ring then return 1,hidden end
    return 100, id+1000
end
function api.GetSourceItemID(s)
    return s == mismatch+1000 and 77 or s-1000
end
function api.GetAppearanceSourceDrops(s)
    if s == head+1000 or s == listed+1000 or s == mismatch+1000 then
        return {{encounter="A",instance="Hall"}, {encounter="A",instance="Hall"},
            {encounter="B",instance="Cave"}, {encounter=hidden}, hidden}
    end
    if s == boots+1000 then error("drops unavailable") end
    return {}
end
function api.GetAppearanceSourceInfo(s)
    return {sourceType=3}
end
now = now+6
local text = source(head)
assert(text:find("Hall · A / Cave · B",1,true))
local before = calls
GameTooltip.lines={}
panel.ranks[1].scripts.OnEnter(panel.ranks[1])
assert(table.concat(GameTooltip.lines):find(text,1,true))
assert(calls==before and source(head)==text and calls==before)
assert(source(listed)==text and source(boots)==builtin)
assert(source(mismatch)==baseMismatch and source(invalid)==baseInvalid and source(ring)==vendor)
assert(source(252483):find(leather,1,true))
assert(source(999998):find("Crafted",1,true))
command("item:"..mismatch)
assert(last():find("item mismatch",1,true))
command(tostring(head))
assert(last():find("API=OK",1,true) and last():find(text,1,true))

-- Match only recommended gear from the same successful encounter, in either event order.
events:event("ENCOUNTER_LOOT_RECEIVED",401,ring)
events:event("ENCOUNTER_END",401,"Wipe",1,5,0)
events:event("BOSS_KILL",402,"Other")
events:event("BOSS_KILL",hidden,"Secret")
events:event("ENCOUNTER_LOOT_RECEIVED",402,hidden)
events:event("ENCOUNTER_LOOT_RECEIVED",402,999999)
assert(source(ring)==vendor and not QFXGearBriefDB.foreverDrops)
events:event("ENCOUNTER_END",401,"Boss",1,5,1)
assert(source(ring):find("Dungeon · Boss",1,true))
events:event("ENCOUNTER_LOOT_RECEIVED",402,boots)
events:event("ENCOUNTER_LOOT_RECEIVED",402,listed)
assert(source(boots):find("Dungeon · Other",1,true) and source(listed)==text)
local records = QFXGearBriefDB.foreverDrops[GetLocale()]
assert(records[ring]=="Dungeon · Boss" and not records[999999])
events:event("PLAYER_ENTERING_WORLD")
assert(source(ring):find("Dungeon · Boss",1,true))
events:event("ENCOUNTER_LOOT_RECEIVED",402,mismatch)
assert(source(mismatch)==baseMismatch)
before = calls
combat(true)
command("scan")
command(tostring(head))
assert(calls==before)
combat(false)
command("scan")
assert(calls==before)
for i=1,350 do tick() end
local unique, count = {}, 0
for class in pairs(ns.ForeverClassData) do
    for _,build in ipairs(ns.GetForeverBuilds(class,false)) do
        for _,rows in pairs(build.Gear) do
            for _,row in ipairs(rows) do
                assert(ns.ForeverSourceCandidates[row[2]])
                if not unique[row[2]] then unique[row[2]]=true; count=count+1 end
            end
        end
    end
end
assert(count==items, "loot index and cross-class gear must cover the same IDs")
local stats = output[#output-1]
assert(calls==before+count and stats:find(tostring(count).." · sourceID "..(count-2),1,true))
assert(stats:find(" 2 · .- 2 · ") and last():find(text,1,true))
-- Discard positive mock results before the remaining stock tooltip checks.
C_TransmogCollection = oldApi
command("scan")
for i=1,350 do tick() end
GetTime, issecretvalue, GetInstanceInfo, C_TransmogCollection, TRANSMOG_SOURCE_3, print =
    oldTime, oldSecret, oldInstance, oldApi, oldType, oldPrint
QFXGearBriefDB.foreverDrops=nil
