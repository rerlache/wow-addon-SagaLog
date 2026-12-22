local _, ns = ...
local types = {
    text = true, quest = true, item = true, item_name = true, legacy = true,
    boss = true, rep = true, prof = true, level = true,
}

local function Equal(left, right, depth)
    if type(left) ~= type(right) then return false end
    if type(left) ~= "table" then return left == right end
    if depth > 32 then return false end
    for key, value in pairs(left) do
        if not Equal(value, right[key], depth + 1) then return false end
    end
    for key in pairs(right) do
        if left[key] == nil then return false end
    end
    return true
end

local function FindTask(id)
    for charKey, character in pairs(SagaLogDB.chars) do
        for _, location in ipairs({ "active", "history" }) do
            for index, task in ipairs(character[location]) do
                if task.syncId == id then return task, character, location, index, charKey end
            end
        end
    end
end

function ns:ImportSyncInbox()
    local inbox = self.SyncInbox
    if not SagaLogDB or not SagaLogDB.syncConnectionId or not inbox or not inbox.batchId then return end
    if inbox.accountId ~= SagaLogDB.syncAccountId or inbox.connectionId ~= SagaLogDB.syncConnectionId then
        self:Message(self.L["SYNC_WRONG_ACCOUNT"])
        return
    end
    if SagaLogDB.syncReceipt and SagaLogDB.syncReceipt.batchId == inbox.batchId then return end
    local function Reject()
        SagaLogDB.syncReceipt = { batchId = inbox.batchId, accepted = false }
        self:Message(self.L["SYNC_IMPORT_CHANGED"])
    end
    if inbox.version ~= 2 or not self:IsTaskGUID(inbox.batchId)
        or type(inbox.through) ~= "number" or inbox.through < 1 or inbox.through % 1 ~= 0
        or type(inbox.entries) ~= "table" or #inbox.entries > 100 then
        Reject()
        return
    end
    if inbox.through > (SagaLogDB.syncThrough or 0) then
        local seen = {}
        for _, entry in ipairs(inbox.entries) do
            if not self:IsTaskGUID(entry.id) or seen[entry.id] then Reject(); return end
            seen[entry.id] = true
            local current, _, location, _, charKey = FindTask(entry.id)
            if not SagaLogDB.chars[entry.charKey]
                or not Equal(current, entry.expected, 0)
                or (current and (charKey ~= entry.charKey or location ~= entry.expectedLocation))
                or (not entry.deleted and (type(entry.task) ~= "table" or entry.task.syncId ~= entry.id
                    or not types[entry.task.type] or type(entry.task.text) ~= "string"
                    or type(entry.task.done) ~= "boolean"
                    or (entry.location ~= "active" and entry.location ~= "history")
                    or (entry.location == "history" and not entry.task.done))) then
                Reject()
                return
            end
        end
        for _, entry in ipairs(inbox.entries) do
            local _, character, location, index = FindTask(entry.id)
            if character then table.remove(character[location], index) end
            if not entry.deleted then
                if SagaLogDB.syncDeleted then SagaLogDB.syncDeleted[entry.id] = nil end
                local destination = SagaLogDB.chars[entry.charKey][entry.location]
                if character and location == entry.location then
                    table.insert(destination, index, entry.task)
                else
                    table.insert(destination, entry.task)
                end
            end
        end
        SagaLogDB.syncThrough = inbox.through
    end
    SagaLogDB.syncReceipt = { batchId = inbox.batchId, accepted = true, through = inbox.through }
    self:Message(self.L["SYNC_IMPORTED"])
    self:FireCallback("REFRESH_MAIN_FRAME")
end

function ns:NormalizeSyncConnectionId(value)
    if type(value) ~= "string" then return nil end
    local connectionId = value:match("^%s*(.-)%s*$"):lower()
    if not self:IsTaskGUID(connectionId) then return nil end
    return connectionId
end

function ns:GetSyncConnection()
    if not SagaLogDB then return nil, nil end
    return SagaLogDB.syncConnectionId, SagaLogDB.syncLastConnectionId
end

function ns:ConnectSync(connectionId)
    if not SagaLogDB then return false, "SYNC_UNAVAILABLE" end
    connectionId = self:NormalizeSyncConnectionId(connectionId)
    if not connectionId then return false, "SYNC_INVALID_CONNECTION_ID" end
    local lockedId = self:NormalizeSyncConnectionId(SagaLogDB.syncLastConnectionId)
    if SagaLogDB.syncLastConnectionId and lockedId ~= connectionId then
        return false, "SYNC_CONNECTION_LOCKED"
    end
    SagaLogDB.syncConnectionId = connectionId
    SagaLogDB.syncLastConnectionId = connectionId
    self:FireCallback("SYNC_CONNECTION_CHANGED")
    return true, "SYNC_ENABLED"
end

function ns:DisconnectSync()
    if not SagaLogDB then return false, "SYNC_UNAVAILABLE" end
    local changed = SagaLogDB.syncConnectionId ~= nil
    SagaLogDB.syncConnectionId = nil
    if changed then self:FireCallback("SYNC_CONNECTION_CHANGED") end
    return true, "SYNC_DISABLED"
end

function ns:ResetSyncConnection()
    if not SagaLogDB then return false, "SYNC_UNAVAILABLE" end
    local changed = SagaLogDB.syncConnectionId ~= nil or SagaLogDB.syncLastConnectionId ~= nil
    SagaLogDB.syncConnectionId = nil
    SagaLogDB.syncLastConnectionId = nil
    if changed then self:FireCallback("SYNC_CONNECTION_CHANGED") end
    return true, "SYNC_RESET"
end

function ns:HandleSyncCommand(message)
    if not SagaLogDB then
        self:Message(self.L["SYNC_UNAVAILABLE"])
        return false
    end
    local command = type(message) == "string" and message:match("^%s*(.-)%s*$"):lower() or ""
    local success, messageKey
    if command == "off" then
        success, messageKey = self:DisconnectSync()
    elseif command == "reset" then
        success, messageKey = self:ResetSyncConnection()
    elseif command == "status" then
        local connectionId, lockedId = self:GetSyncConnection()
        if connectionId then
            self:Message(string.format(self.L["SYNC_STATUS_CONNECTED"], connectionId))
        elseif lockedId then
            self:Message(string.format(self.L["SYNC_STATUS_DISCONNECTED_LOCKED"], lockedId))
        else
            self:Message(self.L["SYNC_STATUS_DISCONNECTED"])
        end
        return true
    elseif self:IsTaskGUID(command) then
        success, messageKey = self:ConnectSync(command)
    elseif command == "" then
        success, messageKey = false, "SYNC_HELP"
    else
        success, messageKey = false, "SYNC_INVALID_CONNECTION_ID"
    end
    self:Message(self.L[messageKey] or self.L["SYNC_HELP"])
    return success
end

SLASH_SAGALOGSYNC1 = "/sagalogsync"
SLASH_RHADDONADDON1 = nil
SlashCmdList["RHADDONADDON"] = nil
SlashCmdList["SAGALOGSYNC"] = function(message) ns:HandleSyncCommand(message) end
