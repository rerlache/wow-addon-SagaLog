local _, ns = ...

local debugState = {}
local SCHEMA_VERSION = 3
local HISTORY_RETENTION_LIMIT = 2000
local accountSettingKeys = {
    debugLogging = true,
    completionToastsMuted = true,
    completionSoundMuted = true,
    autoBuffs = true,
    autoWeaponBuffs = true,
    buffCheckInterval = true,
    buffRemindSeconds = true,
    selectedBuffFoodID = true,
    selectedMainHandBuff = true,
    selectedOffHandBuff = true,
    selectedConsumableIDs = true,
    hideMinimapButton = true,
    language = true,
}

local uiInitializers = {}
local uiInitialized = false
local localeInitialized = false
local taskGUIDs = {}

function ns:NewTaskGUID()
    local guid
    repeat
        guid = ("xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx"):gsub("[xy]", function(char)
            return string.format("%x", math.random(char == "y" and 8 or 0, char == "y" and 11 or 15))
        end)
    until not taskGUIDs[guid]
    taskGUIDs[guid] = true
    return guid
end

function ns:IsTaskGUID(value)
    return type(value) == "string" and value:match(
        "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") ~= nil
end

function ns:EnsureTaskGUIDs()
    local seen = {}
    for _, character in pairs(SagaLogDB.chars) do
        for _, location in ipairs({ "active", "history" }) do
            for _, task in ipairs(character[location] or {}) do
                if self:IsTaskGUID(task.syncId) and not seen[task.syncId] then
                    seen[task.syncId], taskGUIDs[task.syncId] = true, true
                else
                    task.syncId = self:NewTaskGUID()
                    seen[task.syncId] = true
                end
            end
        end
    end
end

function ns:RegisterUIInitializer(initializer)
    if uiInitialized then
        initializer()
    else
        table.insert(uiInitializers, initializer)
    end
end

function ns:InitializeUI()
    if uiInitialized then return end
    uiInitialized = true
    for _, initializer in ipairs(uiInitializers) do initializer() end
end

local function ApplySavedLocale()
    if localeInitialized then return end
    localeInitialized = true
    if not ns.Locales or not ns.Locales.enUS then return end
    local language = SagaLogDB.language
    if language == "auto" then
        language = GetLocale and GetLocale() == "deDE" and "deDE" or "enUS"
    end
    for key, value in pairs(ns.Locales.enUS) do ns.L[key] = value end
    if language == "deDE" and ns.Locales.deDE then
        for key, value in pairs(ns.Locales.deDE) do ns.L[key] = value end
    end
end

-- Internal notifications keep reminder state independent from the UI.
local callbacks = {}
function ns:RegisterCallback(event, handler)
    local handlers = callbacks[event]
    if not handlers then
        handlers = {}
        callbacks[event] = handlers
    end
    table.insert(handlers, handler)
end

function ns:FireCallback(event, ...)
    local handlers = callbacks[event]
    if not handlers then return end
    for _, handler in ipairs(handlers) do handler(...) end
end

function ns:DebugLog(...)
    if not SagaLogDB or not SagaLogDB.debugLogging then return end
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
    print(string.format("|cff80cfff[SagaLog %.3f]|r %s", GetTime(), table.concat(parts, " ")))
end

function ns:Message(message)
    local text = tostring(message or "")
    if not text:find("%[SagaLog%]") then
        text = "|cff00ccff[SagaLog]|r " .. text
    end
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(text)
    end
end

function ns:ResetDebugState()
    debugState = {}
end

function ns:DebugSnapshot()
    if not SagaLogDB or not SagaLogDB.debugLogging then return end
    local current = {}
    local function collect(value, path, ancestors)
        if type(value) ~= "table" then
            current[path] = tostring(value)
            return
        end
        if ancestors[value] then
            current[path] = "<cycle>"
            return
        end
        ancestors[value] = true
        for key, child in pairs(value) do
            collect(child, path .. "." .. tostring(key), ancestors)
        end
        ancestors[value] = nil
    end
    collect(SagaLogDB, "db", {})
    current["session.player"] = tostring(ns.PlayerCharKey)
    current["session.viewed"] = tostring(ns.ViewedCharKey)
    current["session.tagFilter"] = tostring(ns.ActiveTagFilter)
    local keys = {}
    for key in pairs(current) do table.insert(keys, key) end
    for key in pairs(debugState) do
        if current[key] == nil then table.insert(keys, key) end
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        if current[key] ~= debugState[key] then
            ns:DebugLog(key, "=", current[key] or "<removed>")
        end
    end
    debugState = current
end

function ns:GetItemCountCompat(item, includeBank)
    if C_Item and C_Item.GetItemCount then
        return C_Item.GetItemCount(item, includeBank)
    end
    return 0
end

-- Names are not unique on Forever: different characters may share a first name.
function ns:GetCurrentCharKey()
    local guid = UnitGUID("player")
    if guid and guid ~= "" then return guid end
end

-- Keep display names separate from storage keys, including pre-GUID saved data.
function ns:GetCharacterLabel(charKey, includeRealm)
    local db = SagaLogDB and SagaLogDB.chars and SagaLogDB.chars[charKey]
    if not db then return ns.L["CHARACTER_BTN"] end
    local oldName, oldRealm = charKey:match("^([^-]+)%-(.+)$")
    local label = db.name or oldName or charKey
    local realm = db.realm or oldRealm
    local classes = LOCALIZED_CLASS_NAMES_MALE or {}
    local className = classes[db.class] or db.className or db.class
    if className then label = label .. " (" .. className .. ")" end
    if not db.guid then label = label .. " (" .. ns.L["CHARACTER_LEGACY"] .. ")" end
    if includeRealm and realm then label = label .. " - " .. realm end
    return label
end

-- Returns the database for the selected character, or the player by default.
function ns:GetViewedDB()
    if not SagaLogDB or not SagaLogDB.chars then return nil end
    local key = ns.ViewedCharKey or ns.PlayerCharKey
    if not key then return nil end
    return SagaLogDB.chars[key]
end

function ns:SetSetting(key, value)
    if not SagaLogDB or not accountSettingKeys[key] then return false end
    if key == "language" and value ~= "auto" and value ~= "enUS" and value ~= "deDE" then return false end
    SagaLogDB[key] = value
    ns:FireCallback("SETTING_CHANGED", key, value)
    return true
end

function ns:SetHUDSetting(key, value)
    if not SagaLogDB or (key ~= "width" and key ~= "height" and key ~= "x" and key ~= "y" and key ~= "pinned") then
        return false
    end
    SagaLogDB.hud = type(SagaLogDB.hud) == "table" and SagaLogDB.hud or {}
    SagaLogDB.hud[key] = value
    return true
end

function ns:GetHUDSettings()
    return SagaLogDB and SagaLogDB.hud
end

function ns:SetWindowState(mode, visible)
    if not SagaLogDB then return end
    if mode == "main" or mode == "hud" then SagaLogDB.windowMode = mode end
    if type(visible) == "boolean" then SagaLogDB.windowVisible = visible end
end

function ns:SetMainFramePosition(x, y)
    if SagaLogDB and type(x) == "number" and type(y) == "number" then
        SagaLogDB.mainFramePosition = { x = x, y = y }
    end
end

function ns:SetMainFrameSize(width, height)
    if SagaLogDB and type(width) == "number" and type(height) == "number" then
        SagaLogDB.mainFrameSize = { width = width, height = height }
    end
end

function ns:SetMinimapAngle(angle)
    if SagaLogDB and type(angle) == "number" then SagaLogDB.minimapAngle = angle end
end

local function SplitCharacterName(name)
    if type(name) ~= "string" then return nil, nil end
    local firstName, lastName = name:match("^%s*(%S+)%s*(.-)%s*$")
    if lastName == "" then lastName = nil end
    return firstName, lastName
end

local function AccessibleIdentityValue(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

function ns:SetConsumableSelected(itemID, selected)
    if not SagaLogDB or type(itemID) ~= "number" then return false end
    SagaLogDB.selectedConsumableIDs = type(SagaLogDB.selectedConsumableIDs) == "table"
        and SagaLogDB.selectedConsumableIDs or {}
    SagaLogDB.selectedConsumableIDs[itemID] = selected == true or nil
    return true
end

function ns:SetCharacterWarlockDemon(key, spellID)
    local db = SagaLogDB and SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
    if not db or (key ~= "solo" and key ~= "group" and key ~= "dungeon" and key ~= "raid") then return false end
    db.warlockDemons = db.warlockDemons or {}
    db.warlockDemons[key] = spellID
    return true
end

function ns:SetActiveTaskDone(db, index, done)
    local task = db and db.active and db.active[index]
    if not task then return false end
    if done == nil then
        task.done = not task.done
    else
        task.done = done == true
    end
    return true
end

function ns:RemoveActiveTask(db, index)
    if not db or not db.active or not db.active[index] then return false end
    self:RecordTaskDeletion(db.active[index])
    table.remove(db.active, index)
    return true
end

function ns:ReorderActiveTasks(db, slots, source, target)
    if not db or not db.active or type(slots) ~= "table" or not source or not target
        or source == target or not slots[source] or not slots[target] then
        return false
    end
    local tasks = {}
    for _, slot in ipairs(slots) do tasks[#tasks + 1] = db.active[slot] end
    table.insert(tasks, target, table.remove(tasks, source))
    for index, slot in ipairs(slots) do db.active[slot] = tasks[index] end
    return true
end

function ns:RestoreHistoryTask(db, index, charKey)
    local task = db and db.history and db.history[index]
    if not task then return false end
    task.done, task.completedAt = false, nil
    db.active = db.active or {}
    ns:AddActiveTask(db, task, charKey)
    table.remove(db.history, index)
    return true
end

function ns:RemoveHistoryTask(db, index)
    if not db or not db.history or not db.history[index] then return false end
    self:RecordTaskDeletion(db.history[index])
    table.remove(db.history, index)
    return true
end

function ns:ClearHistory(db)
    if not db or type(db.history) ~= "table" then return false end
    for _, task in ipairs(db.history) do self:RecordTaskDeletion(task) end
    wipe(db.history)
    return true
end

function ns:RecordTaskDeletion(task)
    if not SagaLogDB or not self:IsTaskGUID(task.syncId) or task.type == "auto_buff" then return end
    SagaLogDB.syncDeleted = SagaLogDB.syncDeleted or {}
    SagaLogDB.syncDeleted[task.syncId] = true
end

-- Initializes saved variables and character databases.
function ns:InitDB()
    if type(SagaLogDB) ~= "table" then SagaLogDB = {} end

    local schemaVersion = tonumber(SagaLogDB.schemaVersion) or 0
    if schemaVersion < 1 then
        -- Earlier SagaLog versions persisted minimapAngle in degrees.
        local oldAngle = tonumber(SagaLogDB.minimapAngle)
        if oldAngle then SagaLogDB.minimapAngle = math.rad(oldAngle) end
    end
    if schemaVersion < SCHEMA_VERSION then SagaLogDB.schemaVersion = SCHEMA_VERSION end

    SagaLogDB.chars = type(SagaLogDB.chars) == "table" and SagaLogDB.chars or {}
    SagaLogDB.minimapAngle = tonumber(SagaLogDB.minimapAngle) or math.rad(220)
    SagaLogDB.windowMode = SagaLogDB.windowMode == "hud" and "hud" or "main"
    if SagaLogDB.windowVisible == nil then SagaLogDB.windowVisible = true end
    if SagaLogDB.debugLogging == nil then SagaLogDB.debugLogging = false end
    if SagaLogDB.hideMinimapButton == nil then SagaLogDB.hideMinimapButton = false end
    if SagaLogDB.language ~= "enUS" and SagaLogDB.language ~= "deDE" then SagaLogDB.language = "auto" end
    ApplySavedLocale()
    SagaLogDB.hud = type(SagaLogDB.hud) == "table" and SagaLogDB.hud or {}
    SagaLogDB.hud.width = tonumber(SagaLogDB.hud.width) or 360
    SagaLogDB.hud.height = tonumber(SagaLogDB.hud.height) or 248
    SagaLogDB.hud.pinned = SagaLogDB.hud.pinned == true
    SagaLogDB.selectedConsumableIDs = type(SagaLogDB.selectedConsumableIDs) == "table"
        and SagaLogDB.selectedConsumableIDs or {}
    if SagaLogDB.completionToastsMuted == nil then
        SagaLogDB.completionToastsMuted = SagaLogDB.completionNotificationsMuted == true
    end
    if SagaLogDB.completionSoundMuted == nil then
        SagaLogDB.completionSoundMuted = SagaLogDB.completionNotificationsMuted == true
    end
    if SagaLogDB.autoBuffs == nil then
        SagaLogDB.autoBuffs = false
    end
    if SagaLogDB.autoWeaponBuffs == nil then
        SagaLogDB.autoWeaponBuffs = false
    end

    for _, characterDB in pairs(SagaLogDB.chars) do
        if type(characterDB) == "table" then
            characterDB.active = type(characterDB.active) == "table" and characterDB.active or {}
            characterDB.history = type(characterDB.history) == "table" and characterDB.history or {}
            if schemaVersion < 3 then
                for i = #characterDB.active, 1, -1 do
                    local task = characterDB.active[i]
                    if task.type == "auto_buff" and task.done then
                        table.remove(characterDB.active, i)
                    end
                end
            end
            while #characterDB.history > HISTORY_RETENTION_LIMIT do
                table.remove(characterDB.history)
            end
        end
    end
    self:EnsureTaskGUIDs()
    if not self:IsTaskGUID(SagaLogDB.syncAccountId) then SagaLogDB.syncAccountId = self:NewTaskGUID() end

    local charKey = ns:GetCurrentCharKey()
    -- The player GUID can be unavailable during ADDON_LOADED; retry on entering world.
    if not charKey then
        ns:InitializeUI()
        ns:FireCallback("DATABASE_READY")
        return
    end
    local realm = GetRealmName() or "Forever"
    local firstName, lastName = UnitName("player")
    local parsedFirstName, parsedLastName = SplitCharacterName(firstName)
    if parsedFirstName then
        firstName = parsedFirstName
        if parsedLastName then lastName = parsedLastName end
    end
    if UnitFullName then
        local fullName, fullNameLastName = UnitFullName("player")
        if type(fullName) == "string" and fullName ~= "" then
            local fullFirstName, fullLastName = SplitCharacterName(fullName)
            if fullFirstName then firstName = fullFirstName end
            if fullLastName then lastName = fullLastName end
        end
        if type(fullNameLastName) == "string" and fullNameLastName ~= ""
            and fullNameLastName ~= realm then
            lastName = fullNameLastName
        end
    end
    if type(lastName) == "string" then
        lastName = lastName:match("^%s*(.-)%s*$")
        if lastName == "" or lastName == realm then lastName = nil end
    else
        lastName = nil
    end
    local name = firstName
    if name and lastName then name = name .. " " .. lastName end
    local className, class = UnitClass("player")
    local faction, factionName = UnitFactionGroup("player")
    local raceName, race = UnitRace("player")
    faction, factionName = AccessibleIdentityValue(faction), AccessibleIdentityValue(factionName)
    raceName, race = AccessibleIdentityValue(raceName), AccessibleIdentityValue(race)
    local existing = SagaLogDB.chars[charKey] ~= nil
    ns.PlayerCharKey = charKey
    ns.ViewedCharKey = ns.ViewedCharKey or charKey

    if not SagaLogDB.chars[charKey] then
        SagaLogDB.chars[charKey] = {
            active = {},
            history = {}
        }
    end

    local pDB = SagaLogDB.chars[charKey]
    pDB.active = pDB.active or {}
    pDB.history = pDB.history or {}
    pDB.guid, pDB.name, pDB.realm = charKey, name, realm
    pDB.firstName, pDB.lastName = firstName, lastName
    pDB.class, pDB.className = class, className
    if faction or factionName then
        pDB.faction = faction or factionName
        pDB.factionName = factionName or pDB.faction
    end
    if race or raceName then
        pDB.race = race or raceName
        pDB.raceName = raceName or pDB.raceName
    end
    pDB.level = UnitLevel("player")
    -- Do not assign an old Name-Realm record to the first character that logs in:
    -- its tasks may already belong to multiple same-name characters. Leave it selectable.
    if SagaLogDB.debugLogging then
        ns:DebugLog("Character:", charKey, existing and "(existing)" or "(new)", "class:", class, "level:", pDB.level)
    end
    ns:InitializeUI()
    ns:FireCallback("DATABASE_READY")
end

function ns:AddActiveTask(db, task, charKey)
    if not self:IsTaskGUID(task.syncId) then task.syncId = self:NewTaskGUID() end
    local text = string.lower(task.text:match("^%s*(.-)%s*$"))
    for _, existing in ipairs(db.active) do
        if string.lower(existing.text:match("^%s*(.-)%s*$")) == text then
            ns:Message(string.format(ns.L["MSG_DUPLICATE"], task.text, ns:GetCharacterLabel(charKey)))
            break
        end
    end
    table.insert(db.active, task)
    ns:DebugLog("Task added:", task.text, "type:", task.type, "character:", charKey)
end

function ns:GetTaskTags(task)
    if task.tags then return task.tags end
    if task.tag and task.tag ~= "" then return { task.tag } end
    return {}
end

function ns:TaskHasTag(task, tag)
    for _, value in ipairs(ns:GetTaskTags(task)) do
        if value == tag then return true end
    end
    return false
end

-- Creates an independent copy of a task for another character.
function ns:CopyTaskToChar(task, targetCharKey)
    local targetDB = SagaLogDB.chars and SagaLogDB.chars[targetCharKey]
    if not targetDB then return end

    local copy = {}
    for k, v in pairs(task) do
        copy[k] = v
    end
    if task.tags then
        copy.tags = {}
        for i, tag in ipairs(task.tags) do copy.tags[i] = tag end
    end
    copy.done = false
    copy.completedAt = nil
    copy.syncId = self:NewTaskGUID()

    -- Records the sender when the task is sent to another character
    if targetCharKey ~= ns.PlayerCharKey then
        copy.fromChar = ns:GetCharacterLabel(ns.PlayerCharKey)
    end

    ns:AddActiveTask(targetDB, copy, targetCharKey)
    ns:Message(string.format(ns.L["MSG_COPIED"], copy.text, ns:GetCharacterLabel(targetCharKey)))
end

-- Moves completed tasks from a character's active list to history.
function ns:ArchiveCompletedTasks(targetCharKey)
    local key = targetCharKey or ns.ViewedCharKey or ns.PlayerCharKey
    local db = SagaLogDB.chars and SagaLogDB.chars[key]
    if not db or not db.active then return end

    for i = #db.active, 1, -1 do
        local task = db.active[i]
        if task.done then
            task.completedAt = task.completedAt or date("%Y-%m-%d %H:%M")
            table.insert(db.history, 1, task)
            while #db.history > HISTORY_RETENTION_LIMIT do
                table.remove(db.history)
            end
            table.remove(db.active, i)
            ns:DebugLog("Task archived:", task.text, "character:", key)
        end
    end
end

-- Serializes a task object back into a transferable import string (preserving #Tags)
function ns:SerializeTask(task)
    local baseStr
    if task.type == "quest" then
        baseStr = string.format("quest:%d:%s", task.id, task.text)
    elseif task.type == "item" then
        baseStr = string.format("item:%d:%d:%s", task.id, task.count, task.text)
    elseif task.type == "legacy" then
        baseStr = string.format("ach:%d:%s", task.id, task.text)
    elseif task.type == "boss" and type(task.npcID) == "number" then
        baseStr = string.format("boss:%d:%s", task.npcID, task.text)
    elseif task.type == "prof" then
        baseStr = string.format("prof:%s:%d:%s", task.prof, task.rank, task.text)
    elseif task.type == "rep" and type(task.faction) == "number" then
        local standingNames = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
        baseStr = string.format("rep:%d:%s:%s", task.faction, standingNames[task.standing] or "Exalted", task.text)
    else
        baseStr = task.text
    end

    for _, tag in ipairs(ns:GetTaskTags(task)) do
        baseStr = baseStr .. " #" .. tag
    end
    return baseStr
end
