local _, ns = ...
local pendingReminderCheck = false

local function DeferReminderCheck()
    if InCombatLockdown() or UnitIsDeadOrGhost("player") then
        pendingReminderCheck = true
        return true
    end
    return false
end

function ns:FlushPendingReminderChecks()
    if not pendingReminderCheck or DeferReminderCheck() then return end
    pendingReminderCheck = false
    ns:CheckBuffReminders()
end

local function NotifyReminderChanges(changed)
    if changed and ns.ViewedCharKey == ns.PlayerCharKey then
        ns:FireCallback("REMINDERS_CHANGED")
    end
end

local function GetItemInfoCompat(itemInfo)
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(itemInfo)
    end
    if _G.GetItemInfo then
        return _G.GetItemInfo(itemInfo)
    end
end

local function GetItemSpellCompat(itemID)
    if C_Item and type(C_Item.GetItemSpell) == "function" then
        return C_Item.GetItemSpell(itemID)
    end
    if type(_G.GetItemSpell) == "function" then
        return _G.GetItemSpell(itemID)
    end
end

local function GetSpellInfoCompat(spellID)
    local spellAPI = C_Spell
    if not spellAPI or (not spellAPI.GetSpellInfo and not spellAPI.GetSpellName) then
        if type(_G.GetSpellInfo) == "function" then
            return _G.GetSpellInfo(spellID)
        end
        return nil
    end

    local spellInfo = spellAPI.GetSpellInfo and spellAPI.GetSpellInfo(spellID)
    local name = spellAPI.GetSpellName and spellAPI.GetSpellName(spellID)
    if not name and type(spellInfo) == "table" then
        name = spellInfo.name
    elseif not name and type(spellInfo) == "string" then
        name = spellInfo
    end

    local rank = spellAPI.GetSpellSubtext and spellAPI.GetSpellSubtext(spellID)
    return name, rank
end

function ns:GetSpellInfoCompat(spellID)
    return GetSpellInfoCompat(spellID)
end

local function IsSpellKnownCompat(spellID)
    if type(_G.IsSpellKnown) == "function" then
        return _G.IsSpellKnown(spellID)
    end
    if type(_G.IsPlayerSpell) == "function" then
        return _G.IsPlayerSpell(spellID)
    end
    if C_SpellBook and type(C_SpellBook.IsSpellKnown) == "function" then
        return C_SpellBook.IsSpellKnown(spellID)
    end
    return false
end

local hunterCallPetSpellScanned = false
local hunterCallPetSpellID, hunterCallPetSpellName

function ns:ResetHunterCallPetSpellCache()
    hunterCallPetSpellScanned = false
    hunterCallPetSpellID = nil
    hunterCallPetSpellName = nil
end

local function FindHunterCallPetSpell()
    if hunterCallPetSpellScanned then
        return hunterCallPetSpellID, hunterCallPetSpellName
    end
    hunterCallPetSpellScanned = true

    local function MatchCallSpell(spellID, spellName)
        if not spellName and spellID then spellName = GetSpellInfoCompat(spellID) end
        if type(spellID) == "number" and type(spellName) == "string"
            and string.lower(spellName):sub(1, 4) == "call" then
            return spellID, spellName
        end
    end

    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines
        and C_SpellBook.GetSpellBookSkillLineInfo and C_SpellBook.GetSpellBookItemInfo
        and Enum and Enum.SpellBookSpellBank then
        local playerBank = Enum.SpellBookSpellBank.Player
        for tab = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local skillLine = C_SpellBook.GetSpellBookSkillLineInfo(tab)
            if skillLine then
                local firstSlot = (skillLine.itemIndexOffset or 0) + 1
                local lastSlot = firstSlot + (skillLine.numSpellBookItems or 0) - 1
                for slot = firstSlot, lastSlot do
                    local info = C_SpellBook.GetSpellBookItemInfo(slot, playerBank)
                    if info then
                        local spellID = info.spellID or info.actionID
                        local spellName = info.name
                        if not spellName and C_SpellBook.GetSpellBookItemName then
                            spellName = C_SpellBook.GetSpellBookItemName(slot, playerBank)
                        end
                        local matchedID, matchedName = MatchCallSpell(spellID, spellName)
                        if matchedID then
                            hunterCallPetSpellID, hunterCallPetSpellName = matchedID, matchedName
                            return hunterCallPetSpellID, hunterCallPetSpellName
                        end
                    end
                end
            end
        end
    end

    if type(_G.GetNumSpellTabs) == "function" and type(_G.GetSpellTabInfo) == "function"
        and type(_G.GetSpellBookItemInfo) == "function" then
        local spellBookType = BOOKTYPE_SPELL or "spell"
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, count = GetSpellTabInfo(tab)
            for slot = offset + 1, offset + count do
                local kind, spellID = GetSpellBookItemInfo(slot, spellBookType)
                if kind == "SPELL" then
                    local spellName = type(_G.GetSpellBookItemName) == "function"
                        and _G.GetSpellBookItemName(slot, spellBookType)
                    local matchedID, matchedName = MatchCallSpell(spellID, spellName)
                    if matchedID then
                        hunterCallPetSpellID, hunterCallPetSpellName = matchedID, matchedName
                        return hunterCallPetSpellID, hunterCallPetSpellName
                    end
                end
            end
        end
    end
end

local function GetContainerNumSlotsCompat(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag)
    end
    if _G.GetContainerNumSlots then
        return _G.GetContainerNumSlots(bag)
    end
    return 0
end

local function GetContainerItemLinkCompat(bag, slot)
    if C_Container and C_Container.GetContainerItemLink then
        return C_Container.GetContainerItemLink(bag, slot)
    end
    if _G.GetContainerItemLink then
        return _G.GetContainerItemLink(bag, slot)
    end
end

-- Known Classic / Forever "Well Fed" Spell IDs
local WELL_FED_SPELL_IDS = {
    [19705] = true,
    [19706] = true,
    [19708] = true,
    [19709] = true,
    [19710] = true,
    [19711] = true,
    [24799] = true,
    [24870] = true,
    [25694] = true,
    [25941] = true,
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

local function GetBuffAuraData(unit, index)
    if C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function" then
        local aura = C_UnitAuras.GetAuraDataByIndex(unit, index, "HELPFUL")
        if not aura then return nil end
        return aura.name, aura.expirationTime, aura.spellId
    end

    if type(_G.UnitBuff) == "function" then
        local name, _, _, _, _, expirationTime, _, _, _, spellId = _G.UnitBuff(unit, index)
        return name, expirationTime, spellId
    end
end

-- Scans active player buffs via Spell ID (with localized name fallback) and returns status + remaining seconds
local function GetBuffRemainingSeconds(targetType)
    local now = GetTime()
    for i = 1, 40 do
        local name, expirationTime, spellId = GetBuffAuraData("player", i)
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
        local numSlots = GetContainerNumSlotsCompat(bag)
        for slot = 1, numSlots do
            local itemLink = GetContainerItemLinkCompat(bag, slot)
            if itemLink then
                local itemID = tonumber(itemLink:match("item:(%d+)"))
                local itemName, _, _, _, itemMinLevel, itemType, itemSubType, _, _, _, _, itemClassID, itemSubClassID =
                GetItemInfoCompat(itemLink)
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
                                count = ns:GetItemCountCompat(itemID, false)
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

-- Compare localized spell names so every learned rank of a shaman imbue is recognized.
local WEAPON_IMBUE_SPELL_IDS = { 8017, 8024, 8033, 8232 }
local POISON_ITEM_IDS = {
    [6947] = true,
    [6949] = true,
    [6950] = true,
    [8926] = true,
    [8927] = true,
    [8928] = true,
    [2892] = true,
    [2893] = true,
    [8984] = true,
    [8985] = true,
    [20844] = true,
    [3775] = true,
    [3776] = true,
    [5237] = true,
    [6951] = true,
    [9186] = true,
    [10918] = true,
    [10920] = true,
    [10921] = true,
    [10922] = true,
}

function ns:GetWeaponBuffSpellLabel(id)
    local name, rank = GetSpellInfoCompat(id)
    if not name then return nil end
    return rank and rank ~= "" and (name .. " (" .. rank .. ")") or name
end

function ns:GetWeaponBuffMacro(task)
    if task.type ~= "auto_buff" or not task.weaponBuffSource then return nil end
    local slot = task.buffType == "weapon_main" and 16 or task.buffType == "weapon_off" and 17
    if not slot then return nil end
    local kind, id = task.weaponBuffSource:match("^(%a+):(%d+)$")
    if kind == "item" then
        return "/use item:" .. id .. "\n/use " .. slot .. "\n/stopspelltarget"
    elseif kind == "spell" then
        local name, rank = GetSpellInfoCompat(tonumber(id))
        if not name then return nil end
        local spell = rank and rank ~= "" and (name .. "(" .. rank .. ")") or name
        return "/cast " .. spell .. "\n/use " .. slot .. "\n/stopspelltarget"
    end
end

function ns:GetWeaponBuffChoices()
    local choices, seen = {}, {}
    for bag = 0, 4 do
        local slots = GetContainerNumSlotsCompat(bag)
        for slot = 1, slots do
            local link = GetContainerItemLinkCompat(bag, slot)
            if link then
                local id = tonumber(link:match("item:(%d+)"))
                local name, _, _, _, _, _, _, _, _, _, _, classID, subclassID = GetItemInfoCompat(link)
                if id and name and ((classID == 0 and subclassID == 6) or POISON_ITEM_IDS[id]) and not seen[id] then
                    seen[id] = true
                    table.insert(choices, { key = "item:" .. id, name = name, count = ns:GetItemCountCompat(id, false) })
                end
            end
        end
    end

    local _, playerClass = UnitClass("player")
    if playerClass == "SHAMAN" then
        local imbueNames = {}
        for _, id in ipairs(WEAPON_IMBUE_SPELL_IDS) do
            local name = GetSpellInfoCompat(id)
            if name then imbueNames[name] = id end
        end

        local function AddSpellChoice(id, name)
            if id and name and imbueNames[name] and not seen["spell:" .. id] then
                local key = "spell:" .. id
                seen[key] = true
                table.insert(choices, { key = key, name = ns:GetWeaponBuffSpellLabel(id) or name })
            end
        end

        if type(_G.GetNumSpellTabs) == "function" and type(_G.GetSpellTabInfo) == "function"
            and type(_G.GetSpellBookItemInfo) == "function" then
            for tab = 1, GetNumSpellTabs() do
                local _, _, offset, count = GetSpellTabInfo(tab)
                for slot = offset + 1, offset + count do
                    local kind, id = GetSpellBookItemInfo(slot, BOOKTYPE_SPELL)
                    if kind == "SPELL" then
                        AddSpellChoice(id, GetSpellInfoCompat(id))
                    end
                end
            end
        elseif C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines
            and C_SpellBook.GetSpellBookSkillLineInfo and C_SpellBook.GetSpellBookItemInfo
            and Enum and Enum.SpellBookSpellBank then
            local playerBank = Enum.SpellBookSpellBank.Player
            for tab = 1, C_SpellBook.GetNumSpellBookSkillLines() do
                local skillLine = C_SpellBook.GetSpellBookSkillLineInfo(tab)
                if skillLine then
                    local firstSlot = (skillLine.itemIndexOffset or 0) + 1
                    local lastSlot = firstSlot + (skillLine.numSpellBookItems or 0) - 1
                    for slot = firstSlot, lastSlot do
                        local spellInfo = C_SpellBook.GetSpellBookItemInfo(slot, playerBank)
                        if spellInfo then
                            local id = spellInfo.spellID or spellInfo.actionID
                            AddSpellChoice(id, spellInfo.name or GetSpellInfoCompat(id))
                        end
                    end
                end
            end
        end
    end
    table.sort(choices, function(a, b) return a.name < b.name end)
    return choices
end

function ns:CheckWeaponBuffReminders()
    if DeferReminderCheck() then return end
    local db = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not db or not db.active then return end
    local enabled = SagaLogDB.autoWeaponBuffs == true
    local choices = enabled and ns:GetWeaponBuffChoices() or {}
    local hasMain, mainMS, hasOff, offMS
    if enabled then
        local main, mainTime, _, _, off, offTime = GetWeaponEnchantInfo()
        hasMain, mainMS, hasOff, offMS = main, mainTime, off, offTime
    end
    local threshold = tonumber(SagaLogDB.buffRemindSeconds) or 0
    local changed = false
    local hands = {
        { slot = 16, buffType = "weapon_main", label = ns.L["BUFF_MAIN_HAND"], key = "selectedMainHandBuff", enchanted = hasMain, ms = mainMS },
        { slot = 17, buffType = "weapon_off",  label = ns.L["BUFF_OFF_HAND"],  key = "selectedOffHandBuff",  enchanted = hasOff,  ms = offMS },
    }
    for _, hand in ipairs(hands) do
        local link = enabled and GetInventoryItemLink("player", hand.slot)
        local classID
        if link then
            local _, _, _, _, _, _, _, _, _, _, _, itemClassID = GetItemInfoCompat(link)
            classID = itemClassID
        end
        local task = FindAutoBuffTask(db, hand.buffType)
        if not enabled or classID ~= 2 then
            if task then
                for i, existing in ipairs(db.active) do
                    if existing == task then
                        table.remove(db.active, i); break
                    end
                end
                changed = true
            end
        else
            local selected
            for _, choice in ipairs(choices) do
                if not SagaLogDB[hand.key] or SagaLogDB[hand.key] == choice.key then
                    selected = choice
                    break
                end
            end
            local done = hand.enchanted and (hand.ms or 0) / 1000 > threshold or false
            if not task and selected and not done then
                task = { type = "auto_buff", buffType = hand.buffType, tag = "Buff", done = false }
                table.insert(db.active, task)
                changed = true
            end
            if task then
                local text = selected and string.format(ns.L["BUFF_WEAPON_TASK"], hand.label, selected.name) or task
                .text
                local source = selected and selected.key or nil
                if task.done ~= done or task.text ~= text or task.weaponBuffSource ~= source then
                    task.done, task.text, task.weaponBuffSource = done, text, source
                    changed = true
                end
            end
        end
    end
    NotifyReminderChanges(changed)
end

function ns:GetConsumableBuffChoices()
    local choices, seen = {}, {}
    for bag = 0, 4 do
        local slots = GetContainerNumSlotsCompat(bag)
        for slot = 1, slots do
            local link = GetContainerItemLinkCompat(bag, slot)
            if link then
                local id = tonumber(link:match("item:(%d+)"))
                local name, _, _, _, _, _, _, _, _, _, _, classID, subclassID = GetItemInfoCompat(link)
                if id and name and classID == 0 and (subclassID == 2 or subclassID == 3 or subclassID == 4) and not seen[id] then
                    seen[id] = true
                    table.insert(choices, { id = id, name = name, count = ns:GetItemCountCompat(id, false) })
                end
            end
        end
    end
    table.sort(choices, function(a, b) return a.name < b.name end)
    return choices
end

local function GetPetReminderSpell()
    local _, class = UnitClass("player")
    if class ~= "HUNTER" then return nil end
    if IsSpellKnownCompat(415370) then return nil end
    if UnitIsDeadOrGhost("pet") then return 982, GetSpellInfoCompat(982), false end
    if not UnitExists("pet") then
        local callSpellID, callSpellName = FindHunterCallPetSpell()
        if callSpellID then return callSpellID, callSpellName, true end
        if IsSpellKnownCompat(883) then return 883, GetSpellInfoCompat(883), false end
        return nil
    end
    local happiness = type(_G.GetPetHappiness) == "function" and _G.GetPetHappiness()
    if happiness and happiness < 3 then return 6991, GetSpellInfoCompat(6991), false end
end

local WARLOCK_DEMONS = {
    { spellID = 688,    creatureID = 416 },
    { spellID = 697,    creatureID = 1860 },
    { spellID = 712,    creatureID = 1863 },
    { spellID = 691,    creatureID = 417 },
    { spellID = 30146,  creatureID = 17252 },
    { spellID = 427733, creatureID = 213450 },
}

function ns:GetWarlockDemonChoices()
    local choices = {}
    local _, class = UnitClass("player")
    if class ~= "WARLOCK" then return choices end
    for _, demon in ipairs(WARLOCK_DEMONS) do
        local name = GetSpellInfoCompat(demon.spellID)
        if name and IsSpellKnownCompat(demon.spellID) then
            table.insert(choices, { id = demon.spellID, name = name })
        end
    end
    return choices
end

local function GetWarlockPetReminder()
    local _, class = UnitClass("player")
    if class ~= "WARLOCK" then return nil end
    local db = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not db or not db.warlockDemons then return nil end

    local _, instanceType = IsInInstance()
    local situation = instanceType == "raid" and "raid"
        or instanceType == "party" and "dungeon"
        or IsInRaid() and "raid"
        or IsInGroup() and "group"
        or "solo"
    local selected = db.warlockDemons[situation]
    for _, demon in ipairs(WARLOCK_DEMONS) do
        if demon.spellID == selected then
            local guid = UnitGUID("pet")
            local creatureID = guid and tonumber(guid:match("^[^-]+%-[^-]+%-[^-]+%-[^-]+%-[^-]+%-(%d+)%-"))
            if not UnitExists("pet") or UnitIsDeadOrGhost("pet") or creatureID ~= demon.creatureID then
                return selected
            end
            return nil
        end
    end
end

function ns:GetBuffTaskMacro(task)
    if task.type == "auto_buff" and task.buffType == "pet_happiness" then
        local spellID, spellName, foundInSpellbook = GetPetReminderSpell()
        if spellID and spellID == task.petSpellID and (foundInSpellbook or IsSpellKnownCompat(spellID)) then
            local name = spellName or GetSpellInfoCompat(spellID)
            if name then return "/cast " .. name end
        end
        return nil
    end
    if task.type == "auto_buff" and task.buffType == "warlock_pet" then
        local spellID = GetWarlockPetReminder()
        if spellID and spellID == task.petSpellID and IsSpellKnownCompat(spellID) then
            local name = GetSpellInfoCompat(spellID)
            if name then return "/cast " .. name end
        end
        return nil
    end
    if task.type == "auto_buff" and task.buffType == "consumable" and task.consumableAvailable then
        return "/use [@player] item:" .. task.itemID
    end
    return ns:GetWeaponBuffMacro(task)
end

function ns:CheckConsumableReminders()
    if DeferReminderCheck() then return end
    local db = ns.PlayerCharKey and SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not db or not db.active then return end
    local selected = SagaLogDB.selectedConsumableIDs or {}
    local changed, tasks = false, {}
    for i = #db.active, 1, -1 do
        local task = db.active[i]
        if task.type == "auto_buff" and task.buffType == "consumable" then
            if not selected[task.itemID] then
                table.remove(db.active, i)
                changed = true
            else
                tasks[task.itemID] = task
            end
        end
    end
    local ids = {}
    for id, enabled in pairs(selected) do
        if enabled then table.insert(ids, id) end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local task = tasks[id]
        local name = GetItemInfoCompat(id)
        local spellName, spellID = GetItemSpellCompat(id)
        local remaining
        if spellName then
            for index = 1, 40 do
                local auraName, expires, auraID = GetBuffAuraData("player", index)
                if not auraName then break end
                if (spellID and auraID == spellID) or auraName == spellName then
                    remaining = expires and expires > 0 and expires - GetTime() or math.huge
                    break
                end
            end
        end
        local available = ns:GetItemCountCompat(id, false) > 0
        local done = remaining ~= nil and remaining > (tonumber(SagaLogDB.buffRemindSeconds) or 0)
        if not task and name and (available or remaining) then
            task = { type = "auto_buff", buffType = "consumable", itemID = id, text = name, tag = "Buff" }
            table.insert(db.active, task)
            changed = true
        end
        if task and (task.done ~= done or task.consumableAvailable ~= available or (name and task.text ~= name)) then
            task.done, task.consumableAvailable = done, available
            task.text = name or task.text
            changed = true
        end
    end
    NotifyReminderChanges(changed)
end

function ns:CheckPetHappinessReminder()
    if DeferReminderCheck() then return end
    local db = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not db or not db.active then return end
    local spellID, spellName = GetPetReminderSpell()
    local labels = { [6991] = "PET_HAPPINESS_TASK", [982] = "PET_REVIVE_TASK", [883] = "PET_CALL_TASK" }
    local labelKey = labels[spellID]
        or (spellName and string.lower(spellName):sub(1, 4) == "call" and "PET_CALL_TASK")
    local taskText = labelKey and ns.L[labelKey]
    local task = FindAutoBuffTask(db, "pet_happiness")
    local changed = false
    if spellID and taskText and not task then
        table.insert(db.active, {
            type = "auto_buff",
            buffType = "pet_happiness",
            text = taskText,
            petSpellID = spellID,
            tag = "Pet",
            done = false,
        })
        changed = true
    elseif spellID and taskText and task then
        if task.petSpellID ~= spellID or task.text ~= taskText or task.done then
            task.petSpellID, task.text, task.done = spellID, taskText, false
            changed = true
        end
    elseif (not spellID or not taskText) and task then
        for i, existing in ipairs(db.active) do
            if existing == task then
                table.remove(db.active, i); break
            end
        end
        changed = true
    end
    NotifyReminderChanges(changed)
end

function ns:CheckWarlockPetReminder()
    if DeferReminderCheck() then return end
    local db = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not db or not db.active then return end
    local spellID = GetWarlockPetReminder()
    local task = FindAutoBuffTask(db, "warlock_pet")
    local changed = false
    if spellID then
        local name = GetSpellInfoCompat(spellID) or ("spell:" .. spellID)
        local text = string.format(ns.L["WARLOCK_PET_TASK"], name)
        if not task then
            table.insert(db.active, {
                type = "auto_buff",
                buffType = "warlock_pet",
                text = text,
                petSpellID = spellID,
                tag = "Pet",
                done = false,
            })
            changed = true
        elseif task.petSpellID ~= spellID or task.text ~= text or task.done then
            task.petSpellID, task.text, task.done = spellID, text, false
            changed = true
        end
    elseif task then
        for i, existing in ipairs(db.active) do
            if existing == task then
                table.remove(db.active, i); break
            end
        end
        changed = true
    end
    NotifyReminderChanges(changed)
end

-- Evaluates buff timers against the configured reactivate threshold.
function ns:CheckBuffReminders()
    if DeferReminderCheck() then return end
    pendingReminderCheck = false
    ns:CheckPetHappinessReminder()
    ns:CheckWarlockPetReminder()
    ns:CheckConsumableReminders()
    ns:CheckWeaponBuffReminders()
    if SagaLogDB.autoBuffs == false then return end

    local playerDB = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not playerDB or not playerDB.active then return end

    local threshold = tonumber(SagaLogDB.buffRemindSeconds) or 0
    local selectedFoodID = SagaLogDB.selectedBuffFoodID -- nil = any buff food in bags

    local foods, hasSleepingBagItem = ns:GetBagConsumables()
    local hasRequiredFood = false
    local selectedFoodName = ns.L["BUFF_WELL_FED"]

    if selectedFoodID then
        if ns:GetItemCountCompat(selectedFoodID, false) > 0 then
            hasRequiredFood = true
            local itemName = GetItemInfoCompat(selectedFoodID)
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

    NotifyReminderChanges(changed)
end

-- Starts or restarts the periodic buff check ticker using the configured interval
function ns:RestartBuffTicker()
    if ns.buffTicker then
        ns.buffTicker:Cancel()
        ns.buffTicker = nil
    end

    if SagaLogDB.autoBuffs == false and not SagaLogDB.autoWeaponBuffs and not next(SagaLogDB.selectedConsumableIDs or {}) then return end

    local interval = math.max(1, tonumber(SagaLogDB.buffCheckInterval) or 5)
    ns.buffTicker = C_Timer.NewTicker(interval, function()
        if ns.CheckBuffReminders then
            ns:CheckBuffReminders()
        end
        if ns.DebugSnapshot then ns:DebugSnapshot() end
    end)
end
