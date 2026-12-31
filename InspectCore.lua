
-------------------------------------
-- InspectCore
-------------------------------------

local _, ns = ...
local LibEvent = LibStub:GetLibrary("LibEvent.7000")
local LibSchedule = LibStub:GetLibrary("LibSchedule.7000")
local LibItemInfo = LibStub:GetLibrary("LibItemInfo.7000")
local GetSpecializationAPI = C_SpecializationInfo and C_SpecializationInfo.GetSpecialization or GetSpecialization
local GetSpecializationInfoAPI = C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo or GetSpecializationInfo
local GetInspectSpecializationAPI = C_SpecializationInfo and C_SpecializationInfo.GetInspectSpecialization or GetInspectSpecialization

local function Readable(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end
ns.Readable = Readable
function ns.GetReadableInspectSpecID(unit)
    if not Readable(unit) or type(GetInspectSpecializationAPI) ~= "function" then return nil end
    local ok, id = pcall(GetInspectSpecializationAPI, unit)
    if not ok then return nil end
    id = Readable(id)
    if type(id) == "number" and id > 0 then return id end
end

local guids = {}
function ns.CachedInspection(guid)
    local data = guids[guid]
    if data and data.ilevel > 0 and time() - data.timer <= 30 then return data end
end
local guidOrder, MAX_GUIDS = {}, 100 --缓存有上限，超出按插入顺序移除最旧

-- Global API @trigger UNIT_REINSPECT_READY
function ReInspect(unit)
    local guid = Readable(UnitGUID(unit))
    if (not guid) then return end
    local data = guids[guid]
    if (not data) then return end
    LibSchedule:AddTask({
        identity  = "ReInspect:" .. guid,
        timer     = 0.5,
        elasped   = 0.5,
        expired   = GetTime() + 3,
        data      = data,
        unit      = unit,
        onExecute = function(self)
            if Readable(UnitGUID(self.unit)) ~= self.data.guid then return true end
            local count, ilevel, _, weaponLevel, isArtifact, maxLevel = LibItemInfo:GetUnitItemLevel(self.unit)
            if (count == 0 and ilevel > 0) then
                self.data.timer = time()
                self.data.ilevel = ilevel
                self.data.maxLevel = maxLevel
                self.data.weaponLevel = weaponLevel
                self.data.isArtifact = isArtifact
                LibEvent:trigger("UNIT_REINSPECT_READY", self.data)
                return true
            end
        end,
    })
end

-- Global API
function GetInspectSpec(unit)
    local specID, specName
    if (unit == "player") then
        specID = GetSpecializationAPI()
        specName = select(2, GetSpecializationInfoAPI(specID))
    else
        specID = ns.GetReadableInspectSpecID(unit)
        if (specID and specID > 0) then
            specName = select(2, GetSpecializationInfoByID(specID))
        end
    end
    return Readable(specName) or ""
end

-- @trigger UNIT_INSPECT_STARTED
hooksecurefunc("NotifyInspect", function(unit)
    if not Readable(unit) then return end
    local guid = Readable(UnitGUID(unit))
    if (not guid) then return end
    local data = guids[guid]
    if (data) then
        data.unit = unit
        data.name, data.realm = UnitName(unit)
        data.name, data.realm = Readable(data.name), Readable(data.realm)
    else
        data = {
            unit   = unit,
            guid   = guid,
            class  = Readable(select(2, UnitClass(unit))),
            level  = Readable(UnitLevel(unit)),
            ilevel = -1,
            spec   = nil,
            hp     = Readable(UnitHealthMax(unit)),
            timer  = time(),
        }
        data.name, data.realm = UnitName(unit)
        data.name, data.realm = Readable(data.name), Readable(data.realm)
        guids[guid] = data
        tinsert(guidOrder, guid)
        if (#guidOrder > MAX_GUIDS) then
            guids[tremove(guidOrder, 1)] = nil
        end
    end
    if (not data.realm) then
        data.realm = GetRealmName()
    end
    LibEvent:trigger("UNIT_INSPECT_STARTED", data)
end)

-- The normal ready trigger owns the full repaint. While waiting for item
-- data, allow one preview for an already open list, never one per retry.
local function previewOnce(task)
    if task.previewed then return end
    task.previewed = true
    LibEvent:trigger("UNIT_INSPECT_PARTIAL", task.data.guid)
end

-- @trigger UNIT_INSPECT_READY
LibEvent:attachEvent("INSPECT_READY", function(this, guid)
    guid = Readable(guid)
    if not guid then return end
    if not guids[guid] then
        LibEvent:trigger("UNIT_INSPECT_PARTIAL", guid)
        return
    end
    LibSchedule:AddTask({
        identity  = "InspectReady:" .. guid,
        timer     = 0.3,
        elasped   = 0.3,
        expired   = GetTime() + 5,
        data      = guids[guid],
        onTimeout = previewOnce,
        onExecute = function(self)
            local data = self.data
            if Readable(UnitGUID(data.unit)) ~= data.guid then
                previewOnce(self)
                return true
            end
            local count, ilevel, _, weaponLevel, isArtifact, maxLevel = LibItemInfo:GetUnitItemLevel(data.unit)
            if count ~= 0 or ilevel <= 0 then
                previewOnce(self)
                return
            end
            data.timer = time()
            data.name = Readable(UnitName(data.unit))
            data.class = Readable(select(2, UnitClass(data.unit)))
            data.ilevel = ilevel
            data.maxLevel = maxLevel
            data.spec = GetInspectSpec(data.unit)
            data.hp = Readable(UnitHealthMax(data.unit))
            data.weaponLevel = weaponLevel
            data.isArtifact = isArtifact
            LibEvent:trigger("UNIT_INSPECT_READY", data)
            return true
        end,
    })
end)
