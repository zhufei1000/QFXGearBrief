local _, ns = ...
local R = ns.Recommendations

function R:Source(itemID, data)
    if not data then return self.L.unknownSource end
    local api = _G.QFXGearData
    local sources
    if api and api.__gearSingle and api.GetItemSources then
        sources = api:GetItemSources(itemID)
    elseif api and api.itemSources then
        sources = api.itemSources[itemID]
    end
    local labels = {}
    for _, source in ipairs(sources or {}) do
        if source.seasonID == data.seasonID then
            local name = source.sourceName
            local instance, encounter
            if source.instanceID and source.instanceID > 0 and EJ_GetInstanceInfo then instance=EJ_GetInstanceInfo(source.instanceID) end
            if source.encounterID and source.encounterID > 0 and EJ_GetEncounterInfo then encounter=EJ_GetEncounterInfo(source.encounterID) end
            if source.sourceType == "raid" then name = (instance or source.instanceName or "") .. (encounter and (" · " .. encounter) or source.encounterName and (" · " .. source.encounterName) or "")
            elseif source.sourceType == "dungeon" then name = instance or name
            elseif self.L[source.sourceType] then name = self.L[source.sourceType] end
            if name and name ~= "" then labels[#labels+1]=name end
        end
    end
    return #labels > 0 and table.concat(labels, " / ") or self.L.unknownSource
end
