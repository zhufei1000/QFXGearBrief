-- Exercise the provider pass with the actual text cache and arrow renderer.
local ns, R, frames, makeButton, makeItem = ...
local original, paint, check = frames.buttonsBySlotkey, ns.PaintGearLevel, R.IsGearUpgrade
local slots, links, visible = {}, {}, true
local function isVisible() return visible end
for i=1,120 do
    local button = makeButton("BetterBagsItemButton" .. (100+i) .. "Decoration")
    button.IsVisible = isVisible
    local item = makeItem(button,i)
    local info = item.currentData.itemInfo
    info.itemLink = info.itemLink:gsub(":90:261:", ":" .. i .. ":90:261:")
    links[info.itemLink] = true
    slots["0_" .. i] = item
end
frames.buttonsBySlotkey = slots
local paints, checks
ns.PaintGearLevel = function(button, kind, link, ...)
    if links[link] then paints = paints + 1 end
    return paint(button, kind, link, ...)
end
R.IsGearUpgrade = function(self, link)
    if links[link] then checks = checks + 1 end
    return check(self, link)
end
for _, shown in ipairs({true,false}) do
    visible, paints, checks = shown, 0, 0
    ns.BagSlots.Refresh()
    paints, checks = 0, 0
    collectgarbage("collect")
    local start = os.clock()
    for pass=1,100 do ns.BagSlots.Refresh() end
    local elapsed = (os.clock()-start)*1000
    print(("Bag display: visible=%s slots=120 passes=100 paints=%d checks=%d CPU=%.2fms")
        :format(tostring(visible),paints,checks,elapsed))
    local expected = visible and 12000 or 0
    assert(paints == expected and checks == 0, "repainting cached links must not repeat scoring")
end
visible = true
ns.BagSlots.Refresh()
local info = slots["0_1"].currentData.itemInfo
local primary, alternate = info.itemLink, slots["0_2"].currentData.itemInfo.itemLink
paints, checks = 0, 0
local start = os.clock()
for pass=1,100 do
    info.itemLink = pass % 2 == 1 and alternate or primary
    ns.BagSlots.Refresh(true)
end
print(("Bag delta BetterBags: 120 slots, 100 single changes, paints=%d checks=%d CPU=%.2fms")
    :format(paints, checks, (os.clock()-start)*1000))
assert(paints == 100 and checks == 0, "moving cached BetterBags items should only repaint the changed slot")
frames.buttonsBySlotkey, ns.PaintGearLevel, R.IsGearUpgrade = original, paint, check
