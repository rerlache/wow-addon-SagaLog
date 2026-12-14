local addonName, ns = ...

-- Checks on login for new tasks received from other characters
function ns:NotifyIncomingTasks()
    local playerDB = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not playerDB or not playerDB.active then return end

    local incoming = {}
    for _, task in ipairs(playerDB.active) do
        if task.fromChar and not task.done then
            table.insert(incoming, string.format(ns.L["MSG_FROM_FORMAT"], task.text, task.fromChar))
            task.fromChar = nil -- Remove the flag so the notification is sent only once
        end
    end

    if #incoming > 0 then
        print(string.format(ns.L["MSG_INCOMING"], #incoming))
        for _, line in ipairs(incoming) do
            print("  |cff888888-|r " .. line)
        end
    end
end

function ns:GetProfessionSkill(profNameLower)
    local skills = ns:GetLearnedSkills()
    return skills[profNameLower] or 0
end

function ns:GetFactionStanding(factionTarget)
    local numFactions = GetNumFactions()
    for i = 1, numFactions do
        local name, _, standingID, _, _, _, _, _, isHeader, _, hasRep, _, _, factionID = GetFactionInfo(i)
        if name and (not isHeader or hasRep) then
            if type(factionTarget) == "number" and factionID == factionTarget then
                return standingID
            elseif type(factionTarget) == "string" and string.lower(name) == factionTarget then
                return standingID
            end
        end
    end
    return 0
end

function ns:CheckAllProgress()
    local playerDB = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not playerDB then return end
    playerDB.skills = ns:GetLearnedSkills()

    local changed = false
    local playerLevel = UnitLevel("player")

    for _, task in ipairs(playerDB.active) do
        if not task.done then
            if task.type == "level" and playerLevel >= task.level then
                task.done = true
                changed = true
                TriggerTaskCompleted(playerDB, task.text)
            elseif task.type == "quest" and C_QuestLog.IsQuestFlaggedCompleted(task.id) then
                task.done = true
                changed = true
                TriggerTaskCompleted(playerDB, task.text)
            elseif task.type == "item" and C_Item.GetItemCount(task.id, true) >= task.count then
                task.done = true
                changed = true
                TriggerTaskCompleted(playerDB, task.text)
            elseif task.type == "item_name" and C_Item.GetItemCount(task.name, true) >= task.count then
                task.done = true
                changed = true
                TriggerTaskCompleted(playerDB, task.text)
            elseif task.type == "prof" and ns:GetProfessionSkill(task.prof) >= task.rank then
                task.done = true
                changed = true
                TriggerTaskCompleted(playerDB, task.text)
            elseif task.type == "rep" and ns:GetFactionStanding(task.faction) >= task.standing then
                task.done = true
                changed = true
                TriggerTaskCompleted(playerDB, task.text)
            elseif task.type == "legacy" then
                local _, _, _, completed = GetAchievementInfo(task.id)
                if completed then
                    task.done = true
                    changed = true
                    TriggerTaskCompleted(playerDB, task.text)
                end
            end
        end
    end

    if changed and ns.ViewedCharKey == ns.PlayerCharKey and ns.RefreshMainFrame then
        ns:RefreshMainFrame()
    end
end

-- Prüft, ob noch offene Aufgaben übrig sind, und löst den Toast aus
local function TriggerTaskCompleted(playerDB, taskText)
    if not ns.ShowCompletionToast then return end
    local anyOpen = false
    for _, t in ipairs(playerDB.active) do
        if not t.done then
            anyOpen = true
            break
        end
    end
    ns:ShowCompletionToast(taskText, false)
    if not anyOpen then
        ns:ShowCompletionToast(nil, true)
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
eventFrame:RegisterEvent("QUEST_TURNED_IN")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("SKILL_LINES_CHANGED")
eventFrame:RegisterEvent("UPDATE_FACTION")
eventFrame:RegisterEvent("ACHIEVEMENT_EARNED")
eventFrame:RegisterEvent("CRITERIA_UPDATE")
eventFrame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        ns:InitDB()
        ns:BuildReputationStandings()
        ns:ArchiveCompletedTasks(ns.PlayerCharKey)
        if ns.UpdateMinimapPosition then ns:UpdateMinimapPosition() end
        if ns.RefreshMainFrame then ns:RefreshMainFrame() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns:InitDB()
        ns:ScanLegacyAchievements()
        ns:CheckAllProgress()
        ns:NotifyIncomingTasks()
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        local _, subEvent, _, _, _, _, _, destGUID = CombatLogGetCurrentEventInfo()
        local playerDB = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
        if subEvent == "UNIT_DIED" and destGUID and playerDB then
            local unitType, _, _, _, _, npcIDStr = strsplit("-", destGUID)
            local killedNpcID = (unitType == "Creature" or unitType == "Vehicle") and tonumber(npcIDStr)
            if killedNpcID then
                local updated = false
                for _, task in ipairs(playerDB.active) do
                    if not task.done and task.type == "boss" then
                        local matched = false
                        if type(task.npcID) == "number" and task.npcID == killedNpcID then
                            matched = true
                        elseif type(task.npcID) == "table" then
                            for _, id in ipairs(task.npcID) do
                                if id == killedNpcID then
                                    matched = true
                                    break
                                end
                            end
                        end

                        if matched then
                            task.done = true
                            updated = true
                            TriggerTaskCompleted(playerDB, task.text)
                        end
                    end
                end
                if updated and ns.ViewedCharKey == ns.PlayerCharKey and ns.RefreshMainFrame then
                    ns:RefreshMainFrame()
                end
            end
        end
    else
        ns:CheckAllProgress()
    end
end)
