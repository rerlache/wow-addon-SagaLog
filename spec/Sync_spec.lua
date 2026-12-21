local ns = {}
SlashCmdList = {}
function UnitGUID() return nil end
assert(loadfile("Locales\\enUS.lua"))("SagaLog", ns)
assert(loadfile("Core\\Database.lua"))("SagaLog", ns)
assert(loadfile("Core\\Sync.lua"))("SagaLog", ns)
local messages = {}
function ns:Message(message) messages[#messages + 1] = message end

local function equal(actual, expected, message)
    assert(actual == expected, message .. ": " .. tostring(actual) .. " ~= " .. tostring(expected))
end
SagaLogDB = {}
ns:InitDB()
assert(ns:IsTaskGUID(SagaLogDB.syncAccountId), "Fresh accounts get an identity before a player GUID is available")
local character = {
    active = { { type = "quest", id = 123, text = "Quest", done = false } },
    history = { { type = "text", text = "Older", done = true } },
}
SagaLogDB = { schemaVersion = 1, minimapAngle = 2, chars = { Player = character } }
ns:InitDB()
equal(SagaLogDB.minimapAngle, 2, "GUID migration must not repeat the degree migration")
equal(SagaLogDB.schemaVersion, 3, "Schema advances")
local task = character.active[1]
assert(ns:IsTaskGUID(task.syncId) and ns:IsTaskGUID(character.history[1].syncId))
equal(task.id, 123, "Quest ID is unchanged")
local originalGUID = task.syncId
ns:InitDB()
equal(task.syncId, originalGUID, "GUID remains stable across initialization")
character.history[2] = { type = "text", text = "Duplicate", syncId = task.syncId }
ns:EnsureTaskGUIDs()
assert(character.history[2].syncId ~= task.syncId, "Duplicate IDs are repaired")
ns:AddActiveTask(character, { type = "item", id = 456, text = "Item" }, "Player")
assert(ns:IsTaskGUID(character.active[2].syncId))
local itemGUID = character.active[2].syncId
ns:RemoveActiveTask(character, 2)
equal(SagaLogDB.syncDeleted[itemGUID], true, "Explicit deletion creates a tombstone")

local connection = ns:NewTaskGUID()
SlashCmdList.SAGALOGSYNC(connection)
equal(SagaLogDB.syncConnectionId, connection, "Sync requires explicit opt-in")
local batch = ns:NewTaskGUID()
ns.SyncInbox = {
    version = 2, accountId = SagaLogDB.syncAccountId, connectionId = connection,
    batchId = batch, through = 1, entries = {
        {
            id = originalGUID, charKey = "Player", deleted = false, location = "active",
            expectedLocation = "active",
            expected = { type = "quest", id = 123, text = "Quest", done = false, syncId = originalGUID },
            task = { type = "quest", id = 123, text = "Web edit", done = false, syncId = originalGUID },
        },
    },
}
ns:ImportSyncInbox()
equal(character.active[1].text, "Web edit", "Inbox updates the matching task without reordering")
equal(SagaLogDB.syncReceipt.accepted, true, "Receipt records successful import")
ns:ImportSyncInbox()
equal(#character.active, 1, "Replayed batch does not duplicate tasks")

-- A newer local edit rejects the complete batch, including independent additions.
ns.SyncInbox.batchId, ns.SyncInbox.through = ns:NewTaskGUID(), 2
local newID = ns:NewTaskGUID()
ns.SyncInbox.entries[2] = {
    id = newID, charKey = "Player", deleted = false, location = "active",
    task = { type = "text", text = "Independent addition", done = false, syncId = newID },
}
ns:ImportSyncInbox()
equal(SagaLogDB.syncReceipt.accepted, false, "Compare-and-swap refuses a stale snapshot")
equal(#character.active, 1, "Rejection cannot partially import a batch")
equal(character.active[1].text, "Web edit", "Rejection preserves newer local data")

ns.SyncInbox.batchId = ns:NewTaskGUID()
ns.SyncInbox.entries = { {
    id = originalGUID, charKey = "Player", deleted = true,
    expectedLocation = "active", expected = character.active[1],
} }
ns:ImportSyncInbox()
equal(#character.active, 0, "Web tombstone removes the matching task")
equal(SagaLogDB.syncThrough, 2, "Monotonic cursor is stored with receipt")
ns.SyncInbox.batchId = ns:NewTaskGUID()
ns.SyncInbox.through = 1
ns.SyncInbox.entries = { {
    id = newID, charKey = "Player", deleted = false, location = "active",
    task = { syncId = newID, type = "text", text = "Old inbox", done = false },
} }
ns:ImportSyncInbox()
equal(#character.active, 0, "An old batch cannot resurrect deleted tasks")

SlashCmdList.SAGALOGSYNC("off")
ns.SyncInbox.batchId, ns.SyncInbox.through = ns:NewTaskGUID(), 3
ns:ImportSyncInbox()
equal(#character.active, 0, "Disabled sync has no import side effects")
SlashCmdList.SAGALOGSYNC(ns:NewTaskGUID())
equal(SagaLogDB.syncConnectionId, nil, "Another connection cannot silently reuse the database")
SlashCmdList.SAGALOGSYNC(connection)
ns.SyncInbox.accountId = ns:NewTaskGUID()
ns:ImportSyncInbox()
equal(#character.active, 0, "Another account cannot import tasks")
print("Task GUID migration and sync import regression checks passed")
