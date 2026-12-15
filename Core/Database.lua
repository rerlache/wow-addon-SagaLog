local _, ns = ...
SagaLogDB = SagaLogDB or {}
SagaLogDB.debugLogging = true

local debugState = {}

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
    if GetItemCount then
        return GetItemCount(item, includeBank)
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
    local db = SagaLogDB.chars and SagaLogDB.chars[charKey]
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
    if not SagaLogDB.chars then return nil end
    local key = ns.ViewedCharKey or ns.PlayerCharKey
    return SagaLogDB.chars[key]
end

-- Initializes saved variables and character databases.
function ns:InitDB()
    SagaLogDB.chars = SagaLogDB.chars or {}
    SagaLogDB.minimapAngle = SagaLogDB.minimapAngle or 220
    SagaLogDB.windowMode = SagaLogDB.windowMode == "hud" and "hud" or "main"
    if SagaLogDB.windowVisible == nil then SagaLogDB.windowVisible = true end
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

    local charKey = ns:GetCurrentCharKey()
    -- The player GUID can be unavailable during ADDON_LOADED; retry on entering world.
    if not charKey then return end
    local name = UnitName("player")
    if UnitFullName then name = UnitFullName("player") or name end
    local realm = GetRealmName() or "Forever"
    local className, class = UnitClass("player")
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
    pDB.class, pDB.className = class, className
    pDB.level = UnitLevel("player")
    -- Do not assign an old Name-Realm record to the first character that logs in:
    -- its tasks may already belong to multiple same-name characters. Leave it selectable.
    if SagaLogDB.debugLogging then
        ns:DebugLog("Character:", charKey, existing and "(existing)" or "(new)", "class:", class, "level:", pDB.level)
    end
end

function ns:AddActiveTask(db, task, charKey)
    local text = string.lower(task.text:match("^%s*(.-)%s*$"))
    for _, existing in ipairs(db.active) do
        if string.lower(existing.text:match("^%s*(.-)%s*$")) == text then
            print(string.format(ns.L["MSG_DUPLICATE"], task.text, ns:GetCharacterLabel(charKey)))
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

    -- Records the sender when the task is sent to another character
    if targetCharKey ~= ns.PlayerCharKey then
        copy.fromChar = ns:GetCharacterLabel(ns.PlayerCharKey)
    end

    ns:AddActiveTask(targetDB, copy, targetCharKey)
    print(string.format(ns.L["MSG_COPIED"], copy.text, ns:GetCharacterLabel(targetCharKey)))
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
