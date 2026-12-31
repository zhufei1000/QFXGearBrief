local _, ns = ...
local R = ns.Recommendations

--成对槽位：戒指/饰品/双手各占两格，推荐物品戴在另一格同样算已装备。
local function slotPartner(slot)
    if slot == 11 then return 12 elseif slot == 12 then return 11 end
    if slot == 13 then return 14 elseif slot == 14 then return 13 end
    if slot == 16 then return 17 elseif slot == 17 then return 16 end
end

local function matchesFirstChoice(choices, itemID)
    return choices[1] and choices[1].itemID == itemID and 1 or 0
end

--成对推荐按实际佩戴匹配，一件装备只占一行；相同匹配度保留原顺序。
local function displayChoices(gearSlots, slot, equipped)
    local slotData = gearSlots and gearSlots[slot]
    local choices = slotData and slotData.top3 or {}
    -- Main-hand and off-hand scores come from independent leaderboards.
    if slotData and slotData.weaponMetric then return choices end
    local partner = slotPartner(slot)
    local partnerData = partner and gearSlots and gearSlots[partner]
    local otherChoices = partnerData and partnerData.top3
    if type(equipped) == "table" and choices[1] and otherChoices and otherChoices[1] then
        local own, other = equipped[slot], equipped[partner]
        local direct = matchesFirstChoice(choices, own) + matchesFirstChoice(otherChoices, other)
        local swapped = matchesFirstChoice(otherChoices, own) + matchesFirstChoice(choices, other)
        if swapped > direct then return otherChoices end
    end
    return choices
end

local function equippedAnywhere(equipped, itemID)
    if not itemID then return false end
    if type(equipped) ~= "table" then return equipped == itemID end
    for _, id in pairs(equipped) do
        if id == itemID then return true end
    end
    return false
end

local maxListedRank = 12
local unlistedBISRank = maxListedRank + 1

local function localRank(slotData, itemID)
    for rank, entry in ipairs(slotData and slotData.top3 or {}) do
        if entry.itemID == itemID then return rank, entry.bis end
    end
end

local function hasStoredBIS(slotData, itemID)
    return slotData and slotData.bisItems and slotData.bisItems[itemID] == true
end

local function sharedRankingSlot(slot)
    if slot == 12 or slot == 14 then return slot - 1 end
    return slot
end

local function HasBISBelow(rec, gearSlots, slot, record, firstRanks)
    if not record then return false end
    for _, entry in ipairs(record.top3 or {}) do
        if entry.bis and (rec:UpgradeRank(gearSlots, slot, entry.itemID) or math.huge) > firstRanks then
            return true
        end
    end
    for id, bis in pairs(record.bisItems or {}) do
        if bis and (rec:UpgradeRank(gearSlots, slot, id) or math.huge) > firstRanks then
            return true
        end
    end
    return false
end

local function RankText(rec, gearSlots, slot, itemID, rank, plain)
    if rank == unlistedBISRank then return rec.L.bis end
    local first = sharedRankingSlot(slot)
    local shared = first == 11 or first == 13
    local firstRanks = shared and 2 or 1
    if gearSlots and rank <= firstRanks then
        local primary = gearSlots[first]
        local partner = shared and first + 1 or slotPartner(slot)
        local partnerData = partner and gearSlots[partner]
        local localPosition, bis = localRank(primary, itemID)
        if partnerData and not localPosition then
            local _, partnerBIS = localRank(partnerData, itemID)
            bis = partnerBIS
        end
        if bis or hasStoredBIS(primary, itemID) or (shared and hasStoredBIS(partnerData, itemID))
            or HasBISBelow(rec, gearSlots, first, primary, firstRanks)
            or (shared and HasBISBelow(rec, gearSlots, first, partnerData, firstRanks)) then
            return rec.L.bis
        end
    end
    local label = string.format(rec.L.topN, rank)
    if plain then return label end
    return (label:gsub("%d+", "|cff00e6e6%0|r", 1))
end

-- Both rings or both trinkets use the website's shared ranking. Older data
-- contains only the first three entries and a second-slot recommendation list.
function R:UpgradeRank(gearSlots, slot, itemID)
    if not gearSlots or not self.C.Number(itemID) then return end
    local first = sharedRankingSlot(slot)
    local partner = (first == 11 or first == 13) and first + 1
    local firstData = gearSlots[first]
    local partnerData = partner and gearSlots[partner]
    local entries = (firstData and firstData.rankedItems) or (partnerData and partnerData.rankedItems)
    local bis = hasStoredBIS(firstData, itemID) or hasStoredBIS(partnerData, itemID)
    if entries then
        for rank, id in ipairs(entries) do
            if rank > maxListedRank then break end
            if id == itemID then return rank end
        end
    else
        local rank, firstBIS = localRank(firstData, itemID)
        local partnerRank, partnerBIS = localRank(partnerData, itemID)
        if not rank and partnerRank then
            rank = partnerRank + (firstData and firstData.top3 and #firstData.top3 or 0)
        end
        if rank and rank <= 3 then return rank end
        bis = bis or firstBIS or partnerBIS
    end
    if bis then return unlistedBISRank end
end

function R:GearBadge(gearSlots, slot, link)
    if not self.C.Safe(link) or type(link) ~= "string" then return end
    local itemID = tonumber(link:match("item:(%d+)"))
    local rank = self:UpgradeRank(gearSlots, slot, itemID)
    if rank then return RankText(self, gearSlots, slot, itemID, rank), true end
    local partner = slotPartner(slot)
    for _, s in ipairs({slot, partner}) do
        local slotData = gearSlots and gearSlots[s]
        local entries = slotData and (slotData.rankedItems or slotData.top3)
        if entries and #entries > 0 then return self.L.unrankedShort, false end
    end
end

function R:EnchantState(enchant, current)
    if not enchant or not self.C.Number(enchant.enchantID) then return end
    local id = self.C.Number(current)
    if not id then return "unknown" end
    if id == 0 then return "missing" end
    return id == enchant.enchantID and "match" or "mismatch"
end

function R:EnchantColor(state)
    if state == "match" then return 0.25,1,0.35 end
    if state == "missing" then return 1,0.3,0.3 end
    if state == "mismatch" then return 1,0.85,0.2 end
    return 1,0.85,0.2
end

local function comboGroup(slot)
    if slot >= 11 and slot <= 12 then return "rings" end
    if slot >= 13 and slot <= 14 then return "trinkets" end
    if slot >= 16 then return "weapons" end
end

local function addRankLine(line, equipped, mark)
    if equipped then
        GameTooltip:AddLine(mark and (line .. " · " .. R.L.equipped) or line, 0.25, 1, 0.35, true)
    else
        GameTooltip:AddLine(line, 1, 1, 1, true)
    end
end

local function gearMetricText(item, metric)
    if metric then
        local value = item.throughput
        if not value or value <= 0 then return metric .. " —" end
        return metric .. " " .. (BreakUpLargeNumbers and BreakUpLargeNumbers(value) or tostring(value))
    end
    return item.usage and string.format("%.1f%%", item.usage * 100) or "—"
end

function R:GearTooltip(row, owner)
    GameTooltip:SetOwner(owner or row, "ANCHOR_CURSOR")
    local gearSlots = self.data and self.data.gearSlots
    local ranking = gearSlots and gearSlots[sharedRankingSlot(row.slot)]
    local metric = ranking and (ranking.weaponMetric or ranking.trinketMetric)
    local choices = ranking and ranking.rankedItems and ranking.top3 or row.choices
    local top = choices and choices[1]
    local link = owner and owner.link or row.displayLink
    if not link and top then local _; _, link = self:Item(top.itemID) end
    if link then
        GameTooltip:SetHyperlink(link)
    else
        GameTooltip:AddLine(row.slotName)
    end
    if owner and owner.link then
        local rank = self:UpgradeRank(gearSlots, row.slot, row.equippedID)
        if rank then
            GameTooltip:AddLine(self.L.equipped .. " · " .. RankText(self, gearSlots, row.slot, row.equippedID, rank), 0.25,1,0.35)
        end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(self.L.top3, 1,0.82,0)
    for i, item in ipairs(choices or {}) do
        if i > 3 then break end
        local name = self:ItemLabel(item.itemID)
        local rank = self:UpgradeRank(gearSlots, row.slot, item.itemID) or i
        local equipped = (row.equippedID and item.itemID == row.equippedID)
            or (row.equippedPairID and item.itemID == row.equippedPairID)
        local value = gearMetricText(item, metric)
        local rankLabel = RankText(self, gearSlots, row.slot, item.itemID, rank, equipped)
        addRankLine(string.format("%s. %s · %s · %s", rankLabel, name, value, self:Source(item.itemID, self.data)), equipped, true)
    end
    if self.data and self.data.combinations then
        local combinations = self.data.combinations[comboGroup(row.slot)]
        if combinations then
            for _, combo in ipairs(combinations) do
                local names = {}
                for _, id in ipairs(combo.items) do names[#names+1]=self:ItemLabel(id) end
                local suffix = metric and "" or string.format(" (%.1f%%)", combo.usage*100)
                GameTooltip:AddLine(self.L.combinations .. ": " .. table.concat(names, " + ") .. suffix, 1,0.82,0, true)
            end
        end
    end
    GameTooltip:Show()
end

function R:EmbellishmentName(entry)
    local function one(id, fallback)
        if id then
            return self:ItemLabel(id)
        end
        return fallback and self:ItemLabel(nil, fallback)
    end
    local first = one(entry.itemID, entry.name)
    local second
    if entry.itemID2 and entry.itemID2 ~= entry.itemID then
        second = one(entry.itemID2, entry.name2)
    end
    if first and second then return first .. " / " .. second end
    if first and entry.duplicate then return first .. " ×2" end
    return first or "—"
end

function R:EmbellishmentTooltip(row)
    local top = row.choices and row.choices[1]
    if not top then return end
    GameTooltip:SetOwner(row, "ANCHOR_CURSOR")
    GameTooltip:AddLine(self.L.embellishment)
    for i, entry in ipairs(row.choices) do
        GameTooltip:AddLine(string.format("%d. %s · %.1f%%", i, self:EmbellishmentName(entry), (entry.usage or 0)*100), 1,1,1, true)
    end
    GameTooltip:Show()
end

-- Different crafting qualities can share a localized name but use different IDs.
local function rankName(text)
    if type(text) ~= "string" then return end
    local name = text:gsub("|A:.-|a", ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    name = name:gsub("%s*%-%s*", "-"):match("^%s*(.-)%s*$")
    if name ~= "" then return name end
end

-- Ring rankings group both qualities under the higher-quality item.
local ringRankItem = {
    [243954]=243955, [243956]=243957, [243958]=243959, [243984]=243985,
    [243986]=243987, [244010]=244011, [244012]=244013, [244014]=244015,
}

function R:AddItemRanking(list, title, itemID, effectID, currentName)
    if title then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(title, 1, 0.82, 0)
    end
    local rankedID = ringRankItem[itemID] or itemID
    local current = rankName(currentName)
    for i, entry in ipairs(list) do
        local name = self:ItemLabel(entry.itemID, entry.name)
        local usage = entry.usage and string.format(" · %.1f%%", entry.usage * 100) or ""
        local equipped
        if rankedID and effectID and entry.itemID then
            equipped = rankedID == (ringRankItem[entry.itemID] or entry.itemID)
        else
            equipped = (itemID and itemID == entry.itemID) or (effectID and effectID > 0 and effectID == entry.enchantID)
                or (current and current == rankName(name))
        end
        addRankLine(string.format("%d. %s%s", i, name, usage), equipped)
    end
end

function R:AddGemRankings(data, gemID, gemName)
    if not data then return end
    local groups = data.gemTables
    local primary, secondary = groups and groups.primaryGems, groups and groups.secondaryGems
    if primary and primary[1] then self:AddItemRanking(primary, self.L.primaryGems, gemID, nil, gemName) end
    if secondary and secondary[1] then self:AddItemRanking(secondary, self.L.secondaryGems, gemID, nil, gemName) end
    if not (primary and primary[1] or secondary and secondary[1]) and data.gems and data.gems[1] then
        self:AddItemRanking(data.gems, self.L.gems, gemID, nil, gemName)
    end
end

function R:EnchantTooltip(star)
    local enchant = star.enchant
    if not enchant then return end
    GameTooltip:SetOwner(star, "ANCHOR_CURSOR")
    GameTooltip:AddLine(self.L.enchant)
    local currentText
    if star.enchantState then
        local state = star.enchantState
        local status = state == "match" and self.L.enchantMatch
            or state == "mismatch" and self.L.enchantMismatch
            or state == "missing" and self.L.missingEnchant or self.L.enchantUnknown
        GameTooltip:AddLine(status, self:EnchantColor(state))
        local row = star.equippedRow
        currentText = star.currentEnchantText
        if row and ns.GetInspectEnchantText and self.owner then
            currentText = ns.GetInspectEnchantText(row, self.owner.unit)
        end
        if state == "missing" then currentText = nil end
        GameTooltip:AddLine(" ")
    end
    local list = star.enchantList
    if list and #list > 0 then
        local effect = star.currentEnchantID
        local item = star.enchantState == "match" and enchant.itemID or (ns.EnchantItems and ns.EnchantItems[effect])
        self:AddItemRanking(list, nil, item, effect, currentText)
    else
        addRankLine(self:ItemLabel(enchant.itemID, enchant.name), star.enchantState == "match")
    end
    GameTooltip:Show()
end

--主图标显示推荐物品（未获取时标在主图标上），当前已装备不同则放在副图标。
function R:RenderGear(row, equipped, owned)
    local gearSlots = self.data and self.data.gearSlots
    local slot = row.slot
    local own = equipped
    if type(equipped) == "table" then own = equipped[slot] end
    local partner = slotPartner(slot)
    local other = partner and type(equipped) == "table" and equipped[partner] or nil
    row.equippedID = own
    row.equippedPairID = other
    local slotData = gearSlots and gearSlots[slot]
    row.choices = displayChoices(gearSlots, slot, equipped)
    local item = row.choices[1]
    row.link = nil
    row.displayLink = nil
    row.extra.link = nil
    row.state:SetText("")
    row.extra:Hide()
    row.star:Hide()
    row.enchant = slotData and slotData.enchant or nil
    row.star.currentEnchantID = self.C.EquippedEnchantID(slot, self.owner and self.owner.slotCache)
    local equippedRow = self.owner and self.owner.slotCache and self.owner.slotCache[slot]
    row.star.equippedRow = equippedRow and equippedRow.row
    row.star.currentEnchantText = nil
    row.enchantState = self:EnchantState(row.enchant, row.star.currentEnchantID)
    row.star.enchantState = row.enchantState
    row.star.tex:SetVertexColor(self:EnchantColor(row.enchantState))
    local mainID = item and item.itemID or own
    if not mainID then
        row.icon:SetTexture(134400)
        row.icon:SetDesaturated(false)
        return
    end
    local _, link, icon = self:Item(mainID)
    row.link = link
    row.displayLink = link
    row.icon:SetTexture(icon or 134400)
    row.icon:SetDesaturated(not icon)
    if item then
        local itemID = item.itemID
        if self.personal and owned[itemID] == nil then
            owned[itemID] = equippedAnywhere(equipped, itemID) or self.C.Owned(itemID)
        end
        if self.personal and not owned[itemID] then
            row.state:SetText(self.L.notOwned)
            row.state:SetTextColor(0.55,0.55,0.55)
            row.icon:SetDesaturated(true)
        else
            row.state:SetText(RankText(self, gearSlots, slot, item.itemID, self:UpgradeRank(gearSlots, slot, item.itemID) or 1))
            row.state:SetTextColor(0.25,1,0.35)
        end
    else
        local rank = self:UpgradeRank(gearSlots, slot, own)
        if rank then
            row.state:SetText(RankText(self, gearSlots, slot, own, rank))
            row.state:SetTextColor(0.25,1,0.35)
        else
            row.state:SetText(self.L.unlisted)
            row.state:SetTextColor(0.55,0.55,0.55)
        end
    end
    if own and item and item.itemID ~= own then
        local _, extraLink, extraIcon = self:Item(own)
        local extra = row.extra
        extra.link = extraLink
        extra.icon:SetTexture(extraIcon or 134400)
        extra.icon:SetDesaturated(not extraIcon)
        local rank = self:UpgradeRank(gearSlots, slot, own)
        if rank then
            extra.state:SetText(RankText(self, gearSlots, slot, own, rank))
            extra.state:SetTextColor(0.25,1,0.35)
        else
            extra.state:SetText(self.L.unlisted)
            extra.state:SetTextColor(0.55,0.55,0.55)
        end
        extra:Show()
    end
    if row.enchant then
        local anchor = (own and item and own ~= item.itemID) and row.extra or row
        row.star.enchant = row.enchant
        row.star.enchantList = slotData and slotData.enchantList or nil
        row.star:ClearAllPoints()
        if row.starSide == "left" then
            row.star:SetPoint("TOPRIGHT",anchor,"TOPLEFT",-2,-4)
        else
            row.star:SetPoint("TOPLEFT",anchor,"TOPRIGHT",2,-4)
        end
        row.star:Show()
    end
end
