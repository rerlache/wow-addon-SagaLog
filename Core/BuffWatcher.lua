local _, ns = ...

-- Known Classic / Forever "Well Fed" Spell IDs
local WELL_FED_SPELL_IDS = {
    [19705] = true, [19706] = true, [19708] = true, [19709] = true,
    [19710] = true, [19711] = true, [24799] = true, [24870] = true,
    [25694] = true, [25941] = true,
}

-- Known Sleeping Bag Item & Spell IDs (SoD / Forever)
local SLEEPING_BAG_ITEM_IDS = {
    [211527] = true, -- Cozy Sleeping Bag
}

local SLEEPING_BAG_SPELL_IDS = {
    [428748] = true, -- Cozy Sleeping Bag (Tier 1)
    [433188] = true, -- Cozy Sleeping Bag (Tier 2)
    [433189] = true, -- Cozy Sleeping Bag (Tier 3)
}

-- Scans active player buffs via Spell ID (with localized name fallback) and returns status + remaining seconds
local function GetBuffRemainingSeconds(targetType)
    local now = GetTime()
    for i = 1, 40 do
        local name, _, _, _, _, expirationTime, _, _, _, spellId = UnitBuff("player", i)
        if not name then break end

        local remaining = (expirationTime and expirationTime > 0) and (expirationTime - now) or 9999
        local lowerName = string.lower(name)

        if targetType == "well_fed" then
            if (spellId and WELL_FED_SPELL_IDS[spellId]) or lowerName == "well fed" or lowerName == "satt" then
                return true, remaining
            end
        elseif targetType == "sleeping_bag" then
            if (spellId and SLEEPING_BAG_SPELL_IDS[spellId]) or lowerName:find("sleeping bag", 1, true) or lowerName:find("schlafsack", 1, true) then
                return true, remaining
            end
        end
    end
    return false, 0
end

-- Scans player bags and returns a sorted list of available food items { id, name, count } plus Sleeping Bag presence
function ns:GetBagConsumables()
    local foods = {}
    local seenFoodIDs = {}
    local hasSleepingBag = false

    for bag = 0, 4 do
        local numSlots = C_Container and C_Container.GetContainerNumSlots(bag) or GetContainerNumSlots(bag)
        for slot = 1, numSlots do
            local itemLink = C_Container and C_Container.GetContainerItemLink(bag, slot) or GetContainerItemLink(bag, slot)
            if itemLink then
                local itemID = tonumber(itemLink:match("item:(%d+)"))
                local itemName, _, _, _, itemMinLevel, itemType, itemSubType, _, _, _, _, itemClassID, itemSubClassID = GetItemInfo(itemLink)
                if itemID and itemName then
                    local lowerName = string.lower(itemName)
                    if SLEEPING_BAG_ITEM_IDS[itemID] or lowerName:find("sleeping bag", 1, true) or lowerName:find("schlafsack", 1, true) then
                        hasSleepingBag = true
                    elseif (itemClassID == 0 and itemSubClassID == 5)
                        or (not itemClassID and (itemType == "Consumable" or itemType == "Verbrauchbar")
                            and (itemSubType == "Food & Drink" or itemSubType == "Essen & Trinken")) then
                        if (itemMinLevel and itemMinLevel > 0) and not seenFoodIDs[itemID] then
                            seenFoodIDs[itemID] = true
                            table.insert(foods, {
                                id = itemID,
                                name = itemName,
                                count = C_Item.GetItemCount(itemID, false)
                            })
                        end
                    end
                end
            end
        end
    end

    table.sort(foods, function(a, b) return a.name < b.name end)
    return foods, hasSleepingBag
end

-- Finds an existing auto-buff task in the current character's active list
local function FindAutoBuffTask(db, buffType)
    for _, task in ipairs(db.active) do
        if task.type == "auto_buff" and task.buffType == buffType then
            return task
        end
    end
    return nil
end

-- Evaluates buff timers against the configured reactivate threshold
function ns:CheckBuffReminders()
    if SagaLogDB.autoBuffs == false then return end
    if UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") then return end

    local playerDB = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not playerDB or not playerDB.active then return end

    local threshold = tonumber(SagaLogDB.buffRemindSeconds) or 0
    local selectedFoodID = SagaLogDB.selectedBuffFoodID -- nil = any buff food in bags

    local foods, hasSleepingBagItem = ns:GetBagConsumables()
    local hasRequiredFood = false
    local selectedFoodName = ns.L["BUFF_WELL_FED"]

    if selectedFoodID then
        if C_Item.GetItemCount(selectedFoodID, false) > 0 then
            hasRequiredFood = true
            local itemName = GetItemInfo(selectedFoodID)
            if itemName then selectedFoodName = string.format(ns.L["BUFF_WELL_FED_FOOD"], itemName) end
        end
    else
        hasRequiredFood = (#foods > 0)
    end

    local changed = false

    -- 1. Well Fed Check
    local hasWF, wfRem = GetBuffRemainingSeconds("well_fed")
    local wfTask = FindAutoBuffTask(playerDB, "well_fed")

    if hasWF and wfRem > threshold then
        if wfTask and not wfTask.done then
            wfTask.done = true
            changed = true
        end
    elseif hasRequiredFood then
        if not wfTask then
            table.insert(playerDB.active, {
                type = "auto_buff",
                buffType = "well_fed",
                text = selectedFoodName,
                tag = "Buff",
                done = false
            })
            changed = true
        elseif wfTask.done or wfTask.text ~= selectedFoodName then
            wfTask.text = selectedFoodName
            wfTask.done = false
            changed = true
        end
    end

    -- 2. Sleeping Bag Check
    local hasSB, sbRem = GetBuffRemainingSeconds("sleeping_bag")
    local sbTask = FindAutoBuffTask(playerDB, "sleeping_bag")

    if hasSB and sbRem > threshold then
        if sbTask and not sbTask.done then
            sbTask.done = true
            changed = true
        end
    elseif hasSleepingBagItem then
        if not sbTask then
            table.insert(playerDB.active, {
                type = "auto_buff",
                buffType = "sleeping_bag",
                text = ns.L["BUFF_SLEEPING_BAG"],
                tag = "Buff",
                done = false
            })
            changed = true
        elseif sbTask.done then
            sbTask.done = false
            changed = true
        end
    end

    if changed and ns.ViewedCharKey == ns.PlayerCharKey and ns.RefreshMainFrame then
        ns:RefreshMainFrame()
    end
end

-- Starts or restarts the periodic buff check ticker using the configured interval
function ns:RestartBuffTicker()
    if ns.buffTicker then
        ns.buffTicker:Cancel()
        ns.buffTicker = nil
    end

    if SagaLogDB.autoBuffs == false then return end

    local interval = math.max(1, tonumber(SagaLogDB.buffCheckInterval) or 5)
    ns.buffTicker = C_Timer.NewTicker(interval, function()
        if ns.CheckBuffReminders then
            ns:CheckBuffReminders()
        end
    end)
end
