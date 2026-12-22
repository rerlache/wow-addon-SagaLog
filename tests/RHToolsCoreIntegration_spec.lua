local function equal(actual, expected, message)
    assert(actual == expected, message .. ": " .. tostring(actual) .. " ~= " .. tostring(expected))
end

local function isTaskGUID(value)
    return type(value) == "string" and value:match(
        "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") ~= nil
end

local function newIntegration()
    local callbacks, messages = {}, {}
    local eventFrame = {}
    function eventFrame:SetScript(_, handler) self.handler = handler end
    function eventFrame:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
    _G.CreateFrame = function() return eventFrame end

    local ns = {}
    function ns:RegisterCallback(event, handler)
        callbacks[event] = callbacks[event] or {}
        table.insert(callbacks[event], handler)
    end
    function ns:FireCallback(event, ...)
        for _, handler in ipairs(callbacks[event] or {}) do handler(...) end
    end
    function ns:IsTaskGUID(value) return isTaskGUID(value) end
    function ns:Message(message) table.insert(messages, message) end
    function ns:DebugLog() end
    ns.L = {
        RHTOOLS_UNSUPPORTED = "Unsupported %s",
        RHTOOLS_UNAVAILABLE = "Unavailable %s",
        RHTOOLS_REGISTRATION_FAILED = "Failed %s",
    }

    assert(loadfile("Core\\RHToolsCoreIntegration.lua"))("SagaLog", ns)
    return ns, eventFrame, messages
end

local function task(id, text, done)
    return { type = "text", text = text, done = done, syncId = id }
end

local firstID = "11111111-1111-4111-8111-111111111111"
local secondID = "22222222-2222-4222-8222-222222222222"
local thirdID = "33333333-3333-4333-8333-333333333333"
local historyID = "44444444-4444-4444-8444-444444444444"

_G.RHToolsCore = nil
SagaLogDB = { schemaVersion = 3, chars = {} }
local noCoreNS, noCoreEvents = newIntegration()
noCoreNS:FireCallback("DATABASE_READY")
noCoreEvents.handler(noCoreEvents, "ADDON_LOADED", "SagaLog")
assert(SagaLogDB.schemaVersion == 3, "Missing RHToolsCore must not affect SavedVariables")

local lateNS, lateEvents, lateMessages = newIntegration()
lateEvents.handler(lateEvents, "ADDON_LOADED", "SagaLog")
lateNS:FireCallback("DATABASE_READY")
local lateCore = {
    API_VERSION = 1,
    RegisterAddon = function(self, name, adapter)
        self.registeredName, self.adapter = name, adapter
    end,
}
_G.RHToolsCore = lateCore
lateEvents.handler(lateEvents, "ADDON_LOADED", "RHToolsCore")
equal(lateCore.registeredName, "SagaLog", "Core registering after SagaLog is detected")
assert(#lateMessages == 0, "Late Core registration succeeds without warnings")

local function loadAdapterWithCore(core, db)
    SagaLogDB = db
    _G.RHToolsCore = core
    local ns, events, messages = newIntegration()
    ns:FireCallback("DATABASE_READY")
    return ns, events, messages
end

local core = {
    API_VERSION = 1,
    RegisterAddon = function(self, name, adapter)
        self.registeredName, self.adapter = name, adapter
    end,
}
local ns = loadAdapterWithCore(core, { schemaVersion = 3, chars = {} })
equal(core.registeredName, "SagaLog", "A supported preloaded Core registers SagaLog")
equal(core.adapter:GetSchemaVersion(), 1, "The adapter reports its schema version")
assert(type(core.adapter.ExportData) == "function" and type(core.adapter.ValidateImport) == "function"
    and type(core.adapter.ImportData) == "function", "The public adapter exposes every required method")
assert(lateMessages and #lateMessages == 0, "Late Core registration is not reported as an error")

local noRegisterCore = { API_VERSION = 1 }
local _, _, unavailableMessages = loadAdapterWithCore(noRegisterCore, { schemaVersion = 3, chars = {} })
assert(#unavailableMessages == 1, "A Core without RegisterAddon reports an optional integration error")

local incompatibleCore = { API_VERSION = 2, RegisterAddon = function() error("must not be called") end }
SagaLogDB = { schemaVersion = 3, chars = {} }
_G.RHToolsCore = incompatibleCore
local incompatibleNS, incompatibleEvents, incompatibleMessages = newIntegration()
incompatibleNS:FireCallback("DATABASE_READY")
incompatibleEvents.handler(incompatibleEvents, "ADDON_LOADED", "RHToolsCore")
assert(#incompatibleMessages == 1, "Unsupported API versions are reported")

local failingCore = {
    API_VERSION = 1,
    RegisterAddon = function() error("registration rejected") end,
}
local _, _, failedMessages = loadAdapterWithCore(failingCore, { schemaVersion = 3, chars = {} })
assert(#failedMessages == 1 and SagaLogDB.schemaVersion == 3,
    "A failed registration must not break SagaLog or alter SavedVariables")

local rejectingCore = {
    API_VERSION = 1,
    RegisterAddon = function() return false end,
}
local _, _, rejectedMessages = loadAdapterWithCore(rejectingCore, { schemaVersion = 3, chars = {} })
assert(#rejectedMessages == 1, "A false registration result is reported as a failure")

local activeTask = {
    type = "item", id = 2589, count = 20, text = "Linen", done = false,
    syncId = firstID, tags = { "farm", "cloth" },
}
local doneTask = { type = "text", text = "Completed deed", done = true, syncId = historyID,
    completedAt = "2026-12-20 12:00" }
local transientReminder = { type = "auto_buff", buffType = "well_fed", text = "Food", done = false }
local existingCharacter = {
    guid = "Player-1-00000001", name = "Saga", realm = "Forever", class = "HUNTER",
    level = 60, skills = { mining = 300 }, active = { activeTask, transientReminder }, history = { doneTask },
}
SagaLogDB = { schemaVersion = 3, debugLogging = false, chars = { ["Player-1-00000001"] = existingCharacter } }
local exportCore = {
    API_VERSION = 1,
    RegisterAddon = function(self, _, adapter) self.adapter = adapter end,
}
local _, _, exportMessages = loadAdapterWithCore(exportCore, SagaLogDB)
local exported, exportError = exportCore.adapter:ExportData()
assert(exported, exportError)
equal(exported.format, "SagaLogData", "Export identifies its format")
equal(exported.schemaVersion, 1, "Export is schema-versioned")
equal(exported.characters["Player-1-00000001"].level, 60, "Export includes level progress")
equal(exported.characters["Player-1-00000001"].skills.mining, 300, "Export includes profession progress")
equal(#exported.characters["Player-1-00000001"].active, 1, "Export omits transient reminder tasks")
equal(exported.characters["Player-1-00000001"].history[1].text, "Completed deed",
    "Export includes completed task history")
exported.characters["Player-1-00000001"].active[1].text = "Changed copy"
equal(activeTask.text, "Linen", "Exported task tables are independent copies")
equal(existingCharacter.active[2], transientReminder, "Export does not mutate SavedVariables")
assert(#exportMessages == 0, "Successful registration is quiet")

local duplicateTask = task(firstID, "Existing deed", false)
local newTask = { type = "quest", id = 123, text = "New quest", done = false, syncId = secondID }
local importedHistory = { type = "text", text = "Imported history", done = true, syncId = thirdID,
    completedAt = "2026-12-21 12:00" }
local incoming = {
    format = "SagaLogData",
    schemaVersion = 1,
    characters = {
        ["Player-1-00000001"] = {
            guid = "Player-1-00000001", name = "Remote Name", level = 55,
            skills = { mining = 250, herbalism = 150 },
            active = { duplicateTask, newTask },
            history = { importedHistory },
        },
        ["Player-1-00000002"] = {
            guid = "Player-1-00000002", name = "Alt", active = {}, history = {},
        },
    },
}
local localTask = task(firstID, "Existing deed", false)
local original = {
    schemaVersion = 3,
    untouchedSetting = "keep",
    chars = {
        ["Player-1-00000001"] = {
            guid = "Player-1-00000001", name = "Local Name", level = 50,
            skills = { mining = 275 }, active = { localTask }, history = {},
        },
    },
}
local importCore = {
    API_VERSION = 1,
    RegisterAddon = function(self, _, adapter) self.adapter = adapter end,
}
loadAdapterWithCore(importCore, original)
local success, summary = importCore.adapter:ImportData(incoming)
assert(success, summary)
equal(summary.charactersAdded, 1, "Import adds a new character record")
equal(summary.tasksAdded, 2, "Import adds only new active and history tasks")
equal(summary.tasksSkipped, 1, "Import skips an identical task ID")
equal(original.schemaVersion, 3, "Import leaves the existing SavedVariables schema version unchanged")
equal(original.untouchedSetting, "keep", "Import preserves unrelated SavedVariables")
equal(original.chars["Player-1-00000001"].name, "Local Name", "Import never overwrites existing identity")
equal(original.chars["Player-1-00000001"].level, 55, "Import advances level progress without replacing it")
equal(original.chars["Player-1-00000001"].skills.mining, 275, "Import does not regress existing profession progress")
equal(original.chars["Player-1-00000001"].skills.herbalism, 150, "Import adds new profession progress")
equal(#original.chars["Player-1-00000001"].active, 2, "Import appends without replacing existing active tasks")
equal(#original.chars["Player-1-00000001"].history, 1, "Import appends completed history")
equal(original.chars["Player-1-00000002"].name, "Alt", "Import creates the missing character metadata")
local repeated, repeatedSummary = importCore.adapter:ImportData(incoming)
assert(repeated, repeatedSummary)
equal(repeatedSummary.tasksAdded, 0, "Repeated import is idempotent")

local invalid = {
    format = "SagaLogData",
    schemaVersion = 9,
    characters = {},
}
local valid, invalidReason = importCore.adapter:ValidateImport(invalid)
assert(not valid and invalidReason, "Unknown schema versions are rejected")
local beforeActive = #original.chars["Player-1-00000001"].active
local imported, importReason = importCore.adapter:ImportData(invalid)
assert(not imported and importReason, "Invalid data is not imported")
equal(#original.chars["Player-1-00000001"].active, beforeActive, "Invalid input has no partial effects")

local conflictInput = {
    format = "SagaLogData",
    schemaVersion = 1,
    characters = {
        ["Player-1-00000001"] = {
            active = { task(firstID, "Changed conflicting deed", false), task("55555555-5555-4555-8555-555555555555",
                "Would be partially imported", false) },
            history = {},
        },
        ["Player-1-00000003"] = {
            active = {}, history = {},
        },
    },
}
local previousCharacterCount = 0
for _ in pairs(original.chars) do previousCharacterCount = previousCharacterCount + 1 end
local conflictOK, conflictReason = importCore.adapter:ImportData(conflictInput)
assert(not conflictOK and conflictReason, "Changed content under an existing task ID is a conflict")
equal(#original.chars["Player-1-00000001"].active, beforeActive, "Conflicts do not partially append tasks")
local characterCount = 0
for _ in pairs(original.chars) do characterCount = characterCount + 1 end
equal(characterCount, previousCharacterCount, "Conflicts do not create characters")

local tombstoneID = "77777777-7777-4777-8777-777777777777"
original.syncDeleted = { [tombstoneID] = true }
local deletedInput = {
    format = "SagaLogData",
    schemaVersion = 1,
    characters = {
        ["Player-1-00000001"] = { active = { task(tombstoneID, "Deleted locally", false) }, history = {} },
    },
}
local deletedOK, deletedReason = importCore.adapter:ImportData(deletedInput)
assert(not deletedOK and deletedReason, "A local deletion tombstone blocks task resurrection")
equal(#original.chars["Player-1-00000001"].active, beforeActive, "Tombstones do not partially modify tasks")

local fullHistory = {}
for index = 1, 2000 do
    fullHistory[index] = { type = "text", text = "Local history " .. index, done = true }
end
local historyDB = { schemaVersion = 3, chars = { Player = { active = {}, history = fullHistory } } }
loadAdapterWithCore(importCore, historyDB)
local overLimitInput = {
    format = "SagaLogData",
    schemaVersion = 1,
    characters = {
        Player = { active = {}, history = { task("88888888-8888-4888-8888-888888888888", "Imported history", true) } },
    },
}
local limitOK, limitReason = importCore.adapter:ImportData(overLimitInput)
assert(not limitOK and limitReason, "Import cannot overflow retained local history")
equal(#historyDB.chars.Player.history, 2000, "History-limit rejection preserves every local entry")

local legacyCharacter = { active = { { type = "text", text = "Old task" } }, history = {} }
local legacyDB = { schemaVersion = 1, chars = { ["OldName-Forever"] = legacyCharacter } }
loadAdapterWithCore(importCore, legacyDB)
local legacyInput = {
    format = "SagaLogData",
    schemaVersion = 1,
    characters = {
        ["OldName-Forever"] = { active = { task("66666666-6666-4666-8666-666666666666", "Added", false) }, history = {} },
    },
}
local legacyOK, legacySummary = importCore.adapter:ImportData(legacyInput)
assert(legacyOK, legacySummary)
equal(legacyDB.schemaVersion, 1, "Import does not automatically migrate an older SavedVariables schema")
equal(legacyCharacter.active[1].text, "Old task", "Legacy character tasks remain intact")
equal(#legacyCharacter.active, 2, "Legacy character data remains import-compatible")

print("RHToolsCore integration checks passed")
