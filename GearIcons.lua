-- Shared geometry and visibility rules for item icons.
local _, ns = ...
local Icons = {}
ns.GearIcons = Icons

local function SafeNumber(value, fallback)
    if issecretvalue and issecretvalue(value) then return fallback end
    if (type(value) ~= "number") then
        return fallback
    end
    return value
end

local function SafeGetSize(frame, fallbackW, fallbackH)
    local w, h = fallbackW, fallbackH
    if (frame and frame.GetSize) then
        local ok, fw, fh = pcall(frame.GetSize, frame)
        if (ok) then
            w = SafeNumber(fw, w)
            h = SafeNumber(fh, h)
        end
    end
    return w, h
end

function Icons.Bounds(button)
    local anchor = button.IconBorder or button
    local w, h = SafeGetSize(button, 32, 32)
    local ww, hh = SafeGetSize(anchor, w, h)
    if (ww <= 0 or hh <= 0) then
        anchor = button.Icon or button.icon or button
        w, h = SafeGetSize(anchor, w, h)
    else
        w, h = math.min(w, ww), math.min(h, hh)
    end
    if (w <= 0) then w = 32 end
    if (h <= 0) then h = 32 end
    return anchor, w, h
end

function Icons.Place(text, parent, anchor)
    local x = anchor:find("LEFT") and 2 or anchor:find("RIGHT") and -2 or 0
    local y = anchor:find("TOP") and -2 or anchor:find("BOTTOM") and 2 or 0
    text:SetPoint(anchor, parent, anchor, x, y)
end

function Icons.LevelEnabled(kind)
    if ns.Forever and kind ~= "PaperDoll" and kind ~= "Inspect" and kind ~= "Bag" then return false end
    local db = QFXGearBriefDB
    return db and db.EnableItemLevel and db["EnableItemLevel" .. kind]
end

function Icons.SlotEnabled(kind)
    local db = QFXGearBriefDB
    if ns.Forever then return kind=="Bag" and db and db.EnableSlotTextBag end
    return kind ~= "PaperDoll" and kind ~= "Inspect" and db and db.EnableSlotText and db["EnableSlotText" .. kind]
end
