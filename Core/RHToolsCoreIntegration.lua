local _, ns = ...

local EXPORT_SCHEMA_VERSION = 1
local MAX_CHARACTERS = 500
local MAX_TASKS = 100000
local MAX_HISTORY_ENTRIES = 2000
local IDENTITY_FIELDS = {
    "guid", "name", "firstName", "lastName", "realm", "class", "className",
    "faction", "factionName", "race", "raceName",
}
local CHARACTER_FIELDS = {
    guid = true, name = true, firstName = true, lastName = true, realm = true,
    class = true, className = true, faction = true, factionName = true,
    race = true, raceName = true, level = true, skills = true, active = true, history = true,
}
local TASK_COMMON_FIELDS = {
    type = true, text = true, done = true, syncId = true, completedAt = true,
    tags = true, tag = true, fromChar = true,
}
local TASK_TYPE_FIELDS = {
    text = {},
    quest = { id = true },
    item = { id = true, count = true },
    item_name = { name = true, count = true },
    legacy = { id = true },
    boss = { npcID = true },
    rep = { faction = true, standing = true },
    prof = { prof = true, rank = true },
    level = { level = true },
}
local TASK_FIELDS = {
    id = true, count = true, name = true, npcID = true, faction = true,
    standing = true, prof = true, rank = true, level = true,
}

local function IsInteger(value, minimum, maximum)
    return type(value) == "number" and value == value and value % 1 == 0
        and value >= minimum and value <= maximum
end

local function IsString(value, maximumLength)
    return type(value) == "string" and value ~= "" and #value <= maximumLength
end

local function HasOnlyFields(value, fields)
    if type(value) ~= "table" or getmetatable(value) ~= nil then return false end
    for key in pairs(value) do
        if type(key) ~= "string" or not fields[key] then return false end
    end
    return true
end

local function IsDenseArray(value, maximumLength)
    if type(value) ~= "table" or getmetatable(value) ~= nil then return false end
    local count = 0
    for key in pairs(value) do
        if not IsInteger(key, 1, maximumLength) then return false end
        count = count + 1
    end
    return count == #value
end

local function IsNumberOrNumberArray(value)
    if IsInteger(value, 0, 1000000000) then return true end
    if not IsDenseArray(value, 100) or #value == 0 then return false end
    for _, entry in ipairs(value) do
        if not IsInteger(entry, 0, 1000000000) then return false end
    end
    return true
end

local function ValidateTask(task, location, seenIDs)
    if type(task) ~= "table" or getmetatable(task) ~= nil then return false, "Task must be a plain table." end
    local taskType = task.type
    local typeFields = TASK_TYPE_FIELDS[taskType]
    if not typeFields then return false, "Unsupported task type." end

    local allowedFields = {}
    for key in pairs(TASK_COMMON_FIELDS) do allowedFields[key] = true end
    for key in pairs(typeFields) do allowedFields[key] = true end
    if not HasOnlyFields(task, allowedFields) then return false, "Task contains unsupported fields." end

    if not IsString(task.text, 4096) or type(task.done) ~= "boolean"
        or type(task.syncId) ~= "string" or not ns:IsTaskGUID(task.syncId) then
        return false, "Task text, status, or ID is invalid."
    end
    if location == "history" and not task.done then return false, "History tasks must be completed." end
    if seenIDs[task.syncId] then return false, "Task IDs must be unique in an import." end
    seenIDs[task.syncId] = true

    if task.completedAt ~= nil and not IsString(task.completedAt, 64) then
        return false, "Task completion time is invalid."
    end
    if task.tag ~= nil and not IsString(task.tag, 128) then return false, "Task tag is invalid." end
    if task.fromChar ~= nil and not IsString(task.fromChar, 256) then return false, "Task source character is invalid." end
    if task.tags ~= nil then
        if not IsDenseArray(task.tags, 32) then return false, "Task tags must be a dense list." end
        for _, tag in ipairs(task.tags) do
            if not IsString(tag, 128) then return false, "Task tag is invalid." end
        end
    end

    if taskType == "quest" or taskType == "item" or taskType == "legacy" then
        if not IsInteger(task.id, 0, 1000000000) then return false, "Task ID is invalid." end
    elseif taskType == "item_name" then
        if not IsString(task.name, 512) then return false, "Item name is invalid." end
    elseif taskType == "boss" then
        if not IsNumberOrNumberArray(task.npcID) then return false, "Boss ID is invalid." end
    elseif taskType == "rep" then
        local validFaction = IsInteger(task.faction, 0, 1000000000)
            or IsString(task.faction, 256)
        if not validFaction or not IsInteger(task.standing, 1, 8) then
            return false, "Reputation target is invalid."
        end
    elseif taskType == "prof" then
        if not IsString(task.prof, 128) or not IsInteger(task.rank, 0, 100000) then
            return false, "Profession target is invalid."
        end
    elseif taskType == "level" and not IsInteger(task.level, 0, 10000) then
        return false, "Level target is invalid."
    end
    if (taskType == "item" or taskType == "item_name")
        and not IsInteger(task.count, 0, 1000000000) then
        return false, "Item count is invalid."
    end
    return true
end

local function ValidateCharacter(charKey, character, seenIDs, taskCount)
    if not IsString(charKey, 128) or not HasOnlyFields(character, CHARACTER_FIELDS) then
        return false, "Character record is invalid.", taskCount
    end
    for _, field in ipairs(IDENTITY_FIELDS) do
        local value = character[field]
        if value ~= nil and not IsString(value, 256) then
            return false, "Character identity is invalid.", taskCount
        end
    end
    if character.level ~= nil and not IsInteger(character.level, 0, 10000) then
        return false, "Character level is invalid.", taskCount
    end
    if character.skills ~= nil then
        if type(character.skills) ~= "table" or getmetatable(character.skills) ~= nil then
            return false, "Character skills are invalid.", taskCount
        end
        for skill, rank in pairs(character.skills) do
            if not IsString(skill, 128) or not IsInteger(rank, 0, 100000) then
                return false, "Character skill progress is invalid.", taskCount
            end
        end
    end

    for _, location in ipairs({ "active", "history" }) do
        local tasks = character[location] or {}
        if not IsDenseArray(tasks, MAX_TASKS) then
            return false, "Character task list is invalid.", taskCount
        end
        if location == "history" and #tasks > MAX_HISTORY_ENTRIES then
            return false, "Character history exceeds the supported limit.", taskCount
        end
        taskCount = taskCount + #tasks
        if taskCount > MAX_TASKS then return false, "Import contains too many tasks.", taskCount end
        for _, task in ipairs(tasks) do
            local valid, reason = ValidateTask(task, location, seenIDs)
            if not valid then return false, reason, taskCount end
        end
    end
    return true, nil, taskCount
end

local function ValidateData(data)
    if not HasOnlyFields(data, { format = true, schemaVersion = true, characters = true })
        or data.format ~= "SagaLogData" or data.schemaVersion ~= EXPORT_SCHEMA_VERSION then
        return false, "Unsupported or malformed SagaLog data schema."
    end
    if type(data.characters) ~= "table" or getmetatable(data.characters) ~= nil then
        return false, "Character data must be a table."
    end

    local count, taskCount, seenIDs = 0, 0, {}
    for charKey, character in pairs(data.characters) do
        if type(charKey) ~= "string" then return false, "Character key is invalid." end
        count = count + 1
        if count > MAX_CHARACTERS then return false, "Import contains too many characters." end
        local valid, reason
        valid, reason, taskCount = ValidateCharacter(charKey, character, seenIDs, taskCount)
        if not valid then return false, reason end
    end
    return true
end

local function CopyTask(task)
    local copy = {}
    for key in pairs(TASK_COMMON_FIELDS) do
        if task[key] ~= nil then copy[key] = task[key] end
    end
    for key in pairs(TASK_FIELDS) do
        local value = task[key]
        if value ~= nil then
            if key == "npcID" and type(value) == "table" then
                copy[key] = {}
                for index, npcID in ipairs(value) do copy[key][index] = npcID end
            else
                copy[key] = value
            end
        end
    end
    if task.tags then
        copy.tags = {}
        for index, tag in ipairs(task.tags) do copy.tags[index] = tag end
    end
    return copy
end

local function Equal(left, right)
    if type(left) ~= type(right) then return false end
    if type(left) ~= "table" then return left == right end
    for key, value in pairs(left) do
        if not Equal(value, right[key]) then return false end
    end
    for key in pairs(right) do
        if left[key] == nil then return false end
    end
    return true
end

local function CopyCharacter(charDB)
    if (charDB.active ~= nil and type(charDB.active) ~= "table")
        or (charDB.history ~= nil and type(charDB.history) ~= "table")
        or (charDB.skills ~= nil and type(charDB.skills) ~= "table") then
        return nil, "Character task or progress data is invalid."
    end
    local record = { active = {}, history = {} }
    for _, field in ipairs(IDENTITY_FIELDS) do
        if charDB[field] ~= nil then record[field] = charDB[field] end
    end
    if charDB.level ~= nil then record.level = charDB.level end
    if type(charDB.skills) == "table" then
        record.skills = {}
        for skill, rank in pairs(charDB.skills) do record.skills[skill] = rank end
    end
    for _, location in ipairs({ "active", "history" }) do
        for _, task in ipairs(charDB[location] or {}) do
            if type(task) ~= "table" then return nil, "Character task entry is invalid." end
            if task.type ~= "auto_buff" then
                table.insert(record[location], CopyTask(task))
            end
        end
    end
    return record
end

local adapter = {}

function adapter:GetSchemaVersion()
    return EXPORT_SCHEMA_VERSION
end

function adapter:ExportData()
    if type(SagaLogDB) ~= "table" or type(SagaLogDB.chars) ~= "table" then
        return nil, "SagaLog data is not initialized."
    end
    local data = { format = "SagaLogData", schemaVersion = EXPORT_SCHEMA_VERSION, characters = {} }
    for charKey, charDB in pairs(SagaLogDB.chars) do
        if type(charDB) ~= "table" then return nil, "Character record is invalid." end
        local character, reason = CopyCharacter(charDB)
        if not character then return nil, reason end
        data.characters[charKey] = character
    end
    local valid, reason = ValidateData(data)
    if not valid then return nil, reason end
    return data
end

function adapter:ValidateImport(data)
    return ValidateData(data)
end

local function GetExistingTasks()
    local byID = {}
    for charKey, character in pairs(SagaLogDB.chars) do
        if type(character) ~= "table" then return nil, "Local character record is invalid." end
        for _, location in ipairs({ "active", "history" }) do
            local tasks = character[location]
            if tasks ~= nil and type(tasks) ~= "table" then
                return nil, "Local task list is invalid."
            end
            for _, task in ipairs(tasks or {}) do
                if type(task) == "table" and ns:IsTaskGUID(task.syncId) then
                    if byID[task.syncId] then return nil, "Local task IDs are ambiguous." end
                    byID[task.syncId] = { task = task, charKey = charKey, location = location }
                end
            end
        end
    end
    return byID
end

function adapter:ImportData(data)
    local valid, reason = ValidateData(data)
    if not valid then return false, reason end
    if type(SagaLogDB) ~= "table" or type(SagaLogDB.chars) ~= "table" then
        return false, "SagaLog data is not initialized."
    end

    local existing
    existing, reason = GetExistingTasks()
    if not existing then return false, reason end

    local additions, charactersToCreate = {}, {}
    local historyAdditions = {}
    local addedCount, skippedCount, addedCharacters = 0, 0, 0
    for charKey, character in pairs(data.characters) do
        local target = SagaLogDB.chars[charKey]
        if not target then
            target = { active = {}, history = {} }
            charactersToCreate[charKey] = target
            addedCharacters = addedCharacters + 1
        end
        if type(target) ~= "table"
            or (target.active ~= nil and type(target.active) ~= "table")
            or (target.history ~= nil and type(target.history) ~= "table")
            or (target.skills ~= nil and type(target.skills) ~= "table")
            or (target.level ~= nil and type(target.level) ~= "number") then
            return false, "Local character data cannot be merged safely."
        end
        for skill, rank in pairs(target.skills or {}) do
            if not IsString(skill, 128) or not IsInteger(rank, 0, 100000) then
                return false, "Local profession progress cannot be merged safely."
            end
        end

        for _, location in ipairs({ "active", "history" }) do
            for _, task in ipairs(character[location] or {}) do
                local previous = existing[task.syncId]
                if previous then
                    if previous.charKey ~= charKey or previous.location ~= location
                        or not Equal(CopyTask(previous.task), CopyTask(task)) then
                        return false, "Task ID conflict; no data was imported."
                    end
                    skippedCount = skippedCount + 1
                elseif type(SagaLogDB.syncDeleted) == "table" and SagaLogDB.syncDeleted[task.syncId] then
                    return false, "Task ID was previously deleted locally; no data was imported."
                else
                    additions[charKey] = additions[charKey] or { active = {}, history = {} }
                    table.insert(additions[charKey][location], CopyTask(task))
                    addedCount = addedCount + 1
                    if location == "history" then
                        historyAdditions[charKey] = (historyAdditions[charKey] or 0) + 1
                    end
                end
            end
        end
    end

    for charKey, count in pairs(historyAdditions) do
        local target = SagaLogDB.chars[charKey] or charactersToCreate[charKey]
        if #(target.history or {}) + count > MAX_HISTORY_ENTRIES then
            return false, "Import would exceed the local history limit; no data was imported."
        end
    end

    for charKey, character in pairs(data.characters) do
        local target = SagaLogDB.chars[charKey]
        if not target then
            target = charactersToCreate[charKey]
            SagaLogDB.chars[charKey] = target
        end
        for _, field in ipairs(IDENTITY_FIELDS) do
            if target[field] == nil and character[field] ~= nil then target[field] = character[field] end
        end
        if character.level ~= nil and (target.level == nil or character.level > target.level) then
            target.level = character.level
        end
        if character.skills then
            target.skills = target.skills or {}
            for skill, rank in pairs(character.skills) do
                if target.skills[skill] == nil or rank > target.skills[skill] then
                    target.skills[skill] = rank
                end
            end
        end
        local newTasks = additions[charKey]
        if newTasks then
            target.active = target.active or {}
            target.history = target.history or {}
            for _, task in ipairs(newTasks.active) do table.insert(target.active, task) end
            for _, task in ipairs(newTasks.history) do table.insert(target.history, task) end
        end
    end

    if addedCount > 0 or addedCharacters > 0 then
        if ns.RefreshMainFrame then ns:RefreshMainFrame() end
        if ns.RefreshHistoryFrame then ns:RefreshHistoryFrame() end
    end
    return true, {
        charactersAdded = addedCharacters,
        tasksAdded = addedCount,
        tasksSkipped = skippedCount,
    }
end

local registeredCore
local attemptedCore
local warnedCore = {}
local databaseReady = false

local function WarnCore(key, detail)
    local core = _G.RHToolsCore
    if warnedCore[core] then return end
    warnedCore[core] = true
    ns:Message(string.format(ns.L[key], tostring(detail or "")))
end

local function TryRegister()
    local core = _G.RHToolsCore
    if not databaseReady or type(core) ~= "table" or registeredCore == core or attemptedCore == core then return end
    if core.API_VERSION ~= 1 then
        WarnCore("RHTOOLS_UNSUPPORTED", core.API_VERSION)
        return
    end
    if type(core.RegisterAddon) ~= "function" then
        WarnCore("RHTOOLS_UNAVAILABLE", "")
        return
    end

    attemptedCore = core
    local ok, result = pcall(core.RegisterAddon, core, "SagaLog", adapter)
    if not ok or result == false then
        ns:DebugLog("RHToolsCore registration failed:", result)
        WarnCore("RHTOOLS_REGISTRATION_FAILED", result)
        return
    end
    registeredCore = core
    ns:DebugLog("Registered with RHToolsCore API version 1")
end

ns:RegisterCallback("DATABASE_READY", function()
    databaseReady = true
    TryRegister()
end)

local integrationEvents = CreateFrame("Frame")
integrationEvents:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" and loadedAddon == "RHToolsCore" then TryRegister() end
end)
integrationEvents:RegisterEvent("ADDON_LOADED")
