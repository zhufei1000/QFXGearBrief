-- Inspect font choices follow TinyInspect-Remake's saved values (MIT, see LICENSE).
local _, ns = ...
local events = LibStub:GetLibrary("LibEvent.7000")
local builtins = {"ChatFontNormal", "GameFontNormal", "QuestFont", "CombatLogFont"}
local panels = setmetatable({}, {__mode = "k"})

local function resolve(name)
    if type(name) ~= "string" or name == "default" then return end
    local path
    for _, key in ipairs(builtins) do
        if name == key then
            local font = _G[key]
            if font and font.GetFont then path = font:GetFont() end
            break
        end
    end
    if not path then
        local media = LibStub:GetLibrary("LibSharedMedia-3.0", true)
        if media and media.Fetch then
            local ok, file = pcall(media.Fetch, media, "font", name, true)
            if ok then path = file end
        end
    end
    if type(path) ~= "string" or path == "" then return end
    if C_UIFileAsset and C_UIFileAsset.IsKnownFile then
        local ok, known = pcall(C_UIFileAsset.IsKnownFile, path)
        if not ok or not known then return end
    end
    return path
end

local cachedChoices, provider, fetch
local function mediaChanged(_, kind)
    if kind == "font" then cachedChoices = nil end
end

function ns.InspectFontChoices()
    local media = LibStub:GetLibrary("LibSharedMedia-3.0", true)
    if provider ~= media then
        provider, cachedChoices = media, nil
        if media and media.RegisterCallback then
            media.RegisterCallback(ns, "LibSharedMedia_Registered", mediaChanged)
        end
    end
    if cachedChoices and fetch == (media and media.Fetch) then return cachedChoices end
    local choices = {{value = "default", text = ns.L.DefaultFont}}
    local seen = {default = true}
    local function add(name, label)
        if not seen[name] and resolve(name) then
            choices[#choices+1] = {value = name, text = label}
            seen[name] = true
        end
    end
    for _, key in ipairs(builtins) do add(key, ns.L[key]) end
    for _, entry in ipairs(ns.QFXWidgets:MediaList("font")) do add(entry.key, entry.label) end
    cachedChoices, fetch = choices, media and media.Fetch
    return choices
end

local function apply(text, path, original)
    local current, size, flags = text:GetFont()
    if not original or not size or current == (path or original) then return end
    local ok, success = pcall(text.SetFont, text, path or original, size, flags or "")
    if not ok or success == false then text:SetFont(original, size, flags or "") end
end

local function style(frame, capture)
    local defaults = panels[frame]
    if capture then
        defaults = {name = frame.title:GetFont(), item = frame.item1.itemString:GetFont()}
        panels[frame] = defaults
    end
    local db = QFXGearBriefDB or {}
    apply(frame.title, resolve(db.InspectNameFont), defaults.name)
    local item = resolve(db.InspectItemFont)
    local i = 1
    while frame["item"..i] do
        local row = frame["item"..i]
        apply(row.itemString, item, defaults.item)
        i = i + 1
    end
end

function ns.RegisterInspectFonts(frame)
    style(frame, true)
end

local pending
local function refresh()
    if InCombatLockdown() then pending = true; return end
    pending = nil
    for frame in pairs(panels) do
        style(frame)
        frame.gemBaseWidth = nil
        local unit = frame.unit
        if unit and frame:IsShown() and (not frame.IsVisible or frame:IsVisible()) then
            local guid = ns.Readable(UnitGUID(unit))
            if guid and guid == frame.guid then
                ShowInspectItemListFrame(unit, frame:GetParent(), frame.itemLevel)
            end
        end
    end
end

function ns.InspectSkinFontsChanged()
    -- A theme refresh has just replaced both faces. Remember the new defaults.
    for frame in pairs(panels) do style(frame, true) end
end
events:attachTrigger("INSPECT_FONTS_CHANGED", refresh)
events:attachEvent("PLAYER_REGEN_ENABLED", function() if pending then refresh() end end)
