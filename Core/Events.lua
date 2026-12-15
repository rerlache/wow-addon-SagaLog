local addonName, ns = ...
local L = ns.L

-- Returns the player's current rank for a given lowercase profession name
function ns:GetProfessionSkill(profNameLower)
    local skills = ns:GetLearnedSkills()
    return skills[profNameLower] or 0
end

-- Returns the player's current reputation standing ID (1-8) by faction ID or lowercase name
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

-- Fires the completion toast and checks whether the entire active scroll is now finished
local function TriggerTaskCompleted(playerDB, taskText)
    if ns.DebugLog then ns:DebugLog("Task completed automatically:", taskText) end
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

-- Checks all active tasks for the currently logged-in character and marks completed ones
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
                if ns:GetItemCountCompat(task.id, true) >= task.count then
                    task.done = true
                    changed = true
                    TriggerTaskCompleted(playerDB, task.text)
                end
            elseif task.type == "item_name" then
                hasTrackableTasks = true
                if ns:GetItemCountCompat(task.name, true) >= task.count then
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

    if ns.CheckBuffReminders then
        ns:CheckBuffReminders()
    end
end

-- Prints a one-time login notification if other characters routed or copied tasks to this character
function ns:NotifyIncomingTasks()
    local playerDB = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not playerDB or not playerDB.active then return end

    local incoming = {}
    for _, task in ipairs(playerDB.active) do
        if task.fromChar and not task.done then
            table.insert(incoming, string.format(L["MSG_FROM_FORMAT"], task.text, task.fromChar))
            task.fromChar = nil
        end
    end

    if #incoming > 0 then
        print(string.format(L["MSG_INCOMING"], #incoming))
        for _, line in ipairs(incoming) do
            print("  |cff888888-|r " .. line)
        end
    end
end

-- Central event frame handling initialization, combat log boss kills, and live progress updates
local eventFrame = CreateFrame("Frame")
local startupTraceActive = true
local loginTasksArchived = false

local function ArchiveLoginTasks()
    if not loginTasksArchived and ns.PlayerCharKey then
        ns:ArchiveCompletedTasks(ns.PlayerCharKey)
        loginTasksArchived = true
    end
end

local function TraceStartupStep(label, callback)
    ns:DebugLog("Startup step begin:", label)
    callback()
    ns:DebugLog("Startup step complete:", label)
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
eventFrame:RegisterEvent("QUEST_TURNED_IN")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("SKILL_LINES_CHANGED")
eventFrame:RegisterEvent("UPDATE_FACTION")
eventFrame:RegisterEvent("ACHIEVEMENT_EARNED")
eventFrame:RegisterEvent("CRITERIA_UPDATE")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("SPELLS_CHANGED")
eventFrame:RegisterEvent("PLAYER_TALENT_UPDATE")
eventFrame:RegisterEvent("UNIT_HAPPINESS")
eventFrame:RegisterEvent("UNIT_PET")
eventFrame:RegisterEvent("UNIT_FLAGS")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("PLAYER_ALIVE")
eventFrame:RegisterEvent("PLAYER_UNGHOST")
eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
eventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
eventFrame:RegisterEvent("TRADE_SKILL_SHOW")
eventFrame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
eventFrame:RegisterUnitEvent("UNIT_AURA", "player")
eventFrame:RegisterUnitEvent("UNIT_HEALTH", "pet")
eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
ns:DebugLog("Event frame registered")

eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3)
    if ns.DebugLog and event ~= "COMBAT_LOG_EVENT_UNFILTERED" and (startupTraceActive or event ~= "UNIT_AURA"
        and event ~= "UNIT_HEALTH" and event ~= "BAG_UPDATE_DELAYED"
        and event ~= "TRADE_SKILL_LIST_UPDATE" and event ~= "UNIT_SPELLCAST_SUCCEEDED") then
        ns:DebugLog("Event begin:", event, "args:", tostring(arg1), tostring(arg2), tostring(arg3))
    end
    if event == "SPELLS_CHANGED" and ns.ResetHunterCallPetSpellCache then
        ns:ResetHunterCallPetSpellCache()
    end
    if event == "ADDON_LOADED" and arg1 == addonName then
        TraceStartupStep("ADDON_LOADED InitDB", function() ns:InitDB() end)
        if ns.RestoreMainWindowState then
            TraceStartupStep("ADDON_LOADED RestoreMainWindowState", function() ns:RestoreMainWindowState() end)
        end
        TraceStartupStep("ADDON_LOADED BuildReputationStandings", function() ns:BuildReputationStandings() end)
        TraceStartupStep("ADDON_LOADED ArchiveCompletedTasks", ArchiveLoginTasks)
        if ns.UpdateMinimapPosition then
            TraceStartupStep("ADDON_LOADED UpdateMinimapPosition", function() ns:UpdateMinimapPosition() end)
        end
        if ns.RefreshMainFrame then
            TraceStartupStep("ADDON_LOADED RefreshMainFrame", function() ns:RefreshMainFrame() end)
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        TraceStartupStep("PLAYER_ENTERING_WORLD InitDB", function() ns:InitDB() end)
        if ns.RefreshMainFrame then
            TraceStartupStep("PLAYER_ENTERING_WORLD RefreshMainFrame", function() ns:RefreshMainFrame() end)
        end
        TraceStartupStep("PLAYER_ENTERING_WORLD ArchiveCompletedTasks", ArchiveLoginTasks)
        TraceStartupStep("PLAYER_ENTERING_WORLD ScanLegacyAchievements", function() ns:ScanLegacyAchievements() end)
        TraceStartupStep("PLAYER_ENTERING_WORLD CheckAllProgress", function() ns:CheckAllProgress() end)
        TraceStartupStep("PLAYER_ENTERING_WORLD NotifyIncomingTasks", function() ns:NotifyIncomingTasks() end)
        if ns.RestartBuffTicker then
            TraceStartupStep("PLAYER_ENTERING_WORLD RestartBuffTicker", function() ns:RestartBuffTicker() end)
        end
        TraceStartupStep("PLAYER_ENTERING_WORLD CheckProfessionCooldowns", function() ns:CheckProfessionCooldowns() end)
    elseif event == "TRADE_SKILL_SHOW" then
        ns:ProfessionWindowOpened()
    elseif event == "TRADE_SKILL_LIST_UPDATE" then
        ns:ScanProfessionCooldowns()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if arg1 == "player" then ns:ProfessionCraftSucceeded(arg3) end
    elseif event == "UNIT_AURA" then
        if ns.CheckBuffReminders then ns:CheckBuffReminders() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        ns:CheckAllProgress()
        if ns.FlushPendingReminderChecks then ns:FlushPendingReminderChecks() end
        ns:FireCallback("COMBAT_ENDED")
    elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        if ns.FlushPendingReminderChecks then ns:FlushPendingReminderChecks() end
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
    if ns.DebugSnapshot then ns:DebugSnapshot() end
    if startupTraceActive and event == "PLAYER_ENTERING_WORLD" then
        ns:DebugLog("Event end:", event)
        startupTraceActive = false
        ns:DebugLog("Startup event trace complete")
    elseif ns.DebugLog and event ~= "COMBAT_LOG_EVENT_UNFILTERED" and (startupTraceActive or event ~= "UNIT_AURA"
        and event ~= "UNIT_HEALTH" and event ~= "BAG_UPDATE_DELAYED"
        and event ~= "TRADE_SKILL_LIST_UPDATE" and event ~= "UNIT_SPELLCAST_SUCCEEDED") then
        ns:DebugLog("Event end:", event)
    end
end)
