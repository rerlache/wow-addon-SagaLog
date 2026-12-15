local _, ns = ...

local pendingCasts = {}
local cooldownTimer
local warnedMissingAPI = false

local function PlayerDB()
    return ns.PlayerCharKey and SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
end

local function OpenProfessionRecipes()
    local api = C_TradeSkillUI
    if not api or not api.GetAllRecipeIDs or not api.GetRecipeInfo or not api.GetRecipeCooldown then return nil end
    if api.IsTradeSkillReady and not api.IsTradeSkillReady() then return nil end
    if (api.IsTradeSkillLinked and api.IsTradeSkillLinked())
        or (api.IsTradeSkillGuild and api.IsTradeSkillGuild())
        or (api.IsNPCCrafting and api.IsNPCCrafting()) then
        return nil
    end
    local profession = api.GetBaseProfessionInfo and api.GetBaseProfessionInfo()
    if not profession or not profession.professionID or profession.professionID == 0 then return nil end
    return api.GetAllRecipeIDs()
end

function ns:CheckProfessionCooldowns()
    if not PlayerDB() then return end
    local now, changed, nextReady = time(), false, nil
    for _, db in pairs(SagaLogDB.chars) do
        if db.active then
            local records = db.professionCooldowns or {}
            local tasks = {}
            for i = #db.active, 1, -1 do
                local task = db.active[i]
                if task.type == "auto_buff" and task.buffType == "profession_cooldown" then
                    local record = records[task.recipeID]
                    if not record or record.unknown or record.readyAt > now or record.dismissed then
                        table.remove(db.active, i)
                        changed = true
                    else
                        tasks[task.recipeID] = task
                    end
                end
            end
            for id, record in pairs(records) do
                if not record.unknown then
                    if record.readyAt > now then
                        if not nextReady or record.readyAt < nextReady then nextReady = record.readyAt end
                    elseif not record.dismissed and not tasks[id] then
                        table.insert(db.active, {
                            type = "auto_buff",
                            buffType = "profession_cooldown",
                            recipeID = id,
                            text = string.format(ns.L["PROFESSION_COOLDOWN_TASK"], record.name),
                            tag = "Profession",
                            done = false,
                        })
                        changed = true
                    end
                end
            end
        end
    end
    if cooldownTimer then
        cooldownTimer:Cancel(); cooldownTimer = nil
    end
    if nextReady then
        cooldownTimer = C_Timer.NewTimer(math.min(86400, math.max(1, nextReady - now)), function()
            cooldownTimer = nil
            ns:CheckProfessionCooldowns()
        end)
    end
    if changed then ns:FireCallback("REFRESH_MAIN_FRAME") end
end

function ns:DismissProfessionCooldown(db, task)
    local record = db.professionCooldowns and db.professionCooldowns[task.recipeID]
    if record then record.dismissed = true end
end

function ns:ScanProfessionCooldowns()
    local db = PlayerDB()
    local ids = db and OpenProfessionRecipes()
    if not ids then return end
    local now, changed = time(), false
    for _, id in ipairs(ids) do
        local record = db.professionCooldowns and db.professionCooldowns[id]
        local cast = pendingCasts[id]
        if record or cast then
            local info = C_TradeSkillUI.GetRecipeInfo(id)
            if info and info.learned then
                local remaining, _, charges, maxCharges = C_TradeSkillUI.GetRecipeCooldown(id)
                local availableCharge = type(charges) == "number" and type(maxCharges) == "number"
                    and maxCharges > 1 and charges > 0
                if availableCharge or (type(remaining) == "number" and remaining > 1.5) then
                    local readyAt = availableCharge and now or now + math.ceil(remaining)
                    if cast then
                        db.professionCooldowns = db.professionCooldowns or {}
                        record = { name = info.name or cast.name, readyAt = readyAt }
                        db.professionCooldowns[id] = record
                        pendingCasts[id] = nil
                        changed = true
                    elseif record.unknown or (availableCharge and record.readyAt > now)
                        or (not availableCharge and math.abs(record.readyAt - readyAt) > 2) then
                        record.readyAt, record.dismissed, record.unknown = readyAt, nil, nil
                        changed = true
                    end
                end
            end
        end
    end
    if changed then ns:CheckProfessionCooldowns() end
end

function ns:ProfessionWindowOpened()
    if not C_TradeSkillUI or not C_TradeSkillUI.GetAllRecipeIDs
        or not C_TradeSkillUI.GetRecipeInfo or not C_TradeSkillUI.GetRecipeCooldown
        or not C_TradeSkillUI.GetBaseProfessionInfo then
        if not warnedMissingAPI then
            ns:Message(ns.L["PROFESSION_COOLDOWN_UNAVAILABLE"])
            warnedMissingAPI = true
        end
        return
    end
    ns:ScanProfessionCooldowns()
end

function ns:ProfessionCraftSucceeded(spellID)
    local ids = OpenProfessionRecipes()
    if not ids then return end
    for _, id in ipairs(ids) do
        if id == spellID then
            local info = C_TradeSkillUI.GetRecipeInfo(id)
            if not info or not info.learned then return end
            if ns.DebugLog then ns:DebugLog("Profession craft:", info.name or spellID, "recipe:", id) end
            local cast = { name = info.name or ns:GetSpellInfoCompat(id) or ("spell:" .. id) }
            pendingCasts[id] = cast
            ns:ScanProfessionCooldowns()
            for _, delay in ipairs({ 0.2, 1, 3 }) do
                C_Timer.After(delay, function()
                    if pendingCasts[id] == cast then
                        ns:ScanProfessionCooldowns()
                        if delay == 3 and pendingCasts[id] == cast then
                            pendingCasts[id] = nil
                            if ns.DebugLog then ns:DebugLog("No readable cooldown for recipe:", id) end
                            local db = PlayerDB()
                            local record = db and db.professionCooldowns and db.professionCooldowns[id]
                            if record then
                                record.unknown = true
                                ns:Message(string.format(ns.L["PROFESSION_COOLDOWN_UNKNOWN"], cast.name))
                                ns:CheckProfessionCooldowns()
                            end
                        end
                    end
                end)
            end
            return
        end
    end
end
