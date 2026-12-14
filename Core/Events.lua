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

-- Returns the current character's rank for a learned profession.
function ns:GetProfessionSkill(profNameLower)
    local skills = ns:GetLearnedSkills()
    return skills[profNameLower] or 0
end

-- Looks up a faction's standing by localized name or faction ID.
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

local TriggerTaskCompleted

-- Updates completion state for tasks tied to the logged-in character.
function ns:CheckAllProgress()
    local playerDB = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not playerDB then return end

    local playerLevel = UnitLevel("player")
    playerDB.level = playerLevel
    playerDB.skills = ns:GetLearnedSkills()

    local changed = false
    local hasTrackableTasks = false

    for _, task in ipairs(playerDB.active) do
        if not task.done then
            if task.type == "level" then
                hasTrackableTasks = true
                if playerLevel >= task.level then
                    task.done = true
                    changed = true
                    TriggerTaskCompleted(playerDB, task.text)
                end
            elseif task.type == "quest" then
                if C_QuestLog.IsQuestFlaggedCompleted(task.id) then
                    task.done = true
                    changed = true
                    TriggerTaskCompleted(playerDB, task.text)
                end
            elseif task.type == "item" then
                hasTrackableTasks = true
                if C_Item.GetItemCount(task.id, true) >= task.count then
                    task.done = true
                    changed = true
                    TriggerTaskCompleted(playerDB, task.text)
                end
            elseif task.type == "item_name" then
                hasTrackableTasks = true
                if C_Item.GetItemCount(task.name, true) >= task.count then
                    task.done = true
                    changed = true
                    TriggerTaskCompleted(playerDB, task.text)
                end
            elseif task.type == "prof" then
                hasTrackableTasks = true
                if ns:GetProfessionSkill(task.prof) >= task.rank then
                    task.done = true
                    changed = true
                    TriggerTaskCompleted(playerDB, task.text)
                end
            elseif task.type == "rep" then
                if ns:GetFactionStanding(task.faction) >= task.standing then
                    task.done = true
                    changed = true
                    TriggerTaskCompleted(playerDB, task.text)
                end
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

    if (changed or hasTrackableTasks) and ns.ViewedCharKey == ns.PlayerCharKey and ns.RefreshMainFrame then
        ns:RefreshMainFrame()
    end
end

-- Queues a completion toast and adds a final toast when no active tasks remain.
TriggerTaskCompleted = function(playerDB, taskText)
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
