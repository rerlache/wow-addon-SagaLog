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

SLASH_SAGALOGSYNC1 = "/sagalogsync"
SLASH_RHADDONADDON1 = "/rhaddonSync"
SlashCmdList["SAGALOGSYNC"] = function(message)
    local command = message:match("^%s*(.-)%s*$"):lower()
    if not SagaLogDB then return end
    if command == "off" then
        SagaLogDB.syncConnectionId = nil
        ns:Message(ns.L["SYNC_DISABLED"])
    elseif ns:IsTaskGUID(command) then
        if SagaLogDB.syncLastConnectionId and SagaLogDB.syncLastConnectionId ~= command then
            ns:Message(ns.L["SYNC_CONNECTION_LOCKED"])
            return
        end
        SagaLogDB.syncConnectionId, SagaLogDB.syncLastConnectionId = command, command
        ns:Message(ns.L["SYNC_ENABLED"])
    else
        ns:Message(ns.L["SYNC_HELP"])
    end
end

SlashCmdList["RHADDONADDON"] = function(message)
    local command = message:match("^%s*(.-)%s*$"):lower()
    if not SagaLogDB then return end
    if command == "off" then
        SagaLogDB.syncConnectionId = nil
        ns:Message(ns.L["SYNC_DISABLED"])
    elseif ns:IsTaskGUID(command) then
        if SagaLogDB.syncLastConnectionId and SagaLogDB.syncLastConnectionId ~= command then
            ns:Message(ns.L["SYNC_CONNECTION_LOCKED"])
            return
        end
        SagaLogDB.syncConnectionId, SagaLogDB.syncLastConnectionId = command, command
        ns:Message(ns.L["SYNC_ENABLED"])
    else
        ns:Message(ns.L["SYNC_HELP"])
    end
end
