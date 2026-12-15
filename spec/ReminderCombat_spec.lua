-- Run with: npx --yes --package fengari-node-cli fengari spec/ReminderCombat_spec.lua
local combat, dead, itemChecks, weaponChecks, changes = false, false, 0, 0, 0
function InCombatLockdown() return combat end

function UnitIsDeadOrGhost(unit) return unit == "player" and dead or false end

function UnitClass() return "Mage", "MAGE" end

function GetWeaponEnchantInfo()
    weaponChecks = weaponChecks + 1; return false, 0, nil, nil, false, 0
end

function GetInventoryItemLink() return nil end

C_Item = { GetItemInfo = function() return "Flask" end, GetItemSpell = function()
    itemChecks = itemChecks + 1; return nil
end }
C_Container = { GetContainerNumSlots = function() return 0 end }
local ns = { L = { BUFF_MAIN_HAND = "Main", BUFF_OFF_HAND = "Off" }, PlayerCharKey = "player", ViewedCharKey = "player" }
SagaLogDB = {}
assert(loadfile("Core/Database.lua"))("SagaLog", ns)
SagaLogDB.debugLogging = false
SagaLogDB.chars = { player = { active = {} } }
SagaLogDB.selectedConsumableIDs = { [123] = true }
SagaLogDB.autoBuffs = false
SagaLogDB.autoWeaponBuffs = true
function ns:GetItemCountCompat() return 1 end

ns:RegisterCallback("REMINDERS_CHANGED", function() changes = changes + 1 end)
assert(loadfile("Core/BuffWatcher.lua"))("SagaLog", ns)

local checks = { "CheckBuffReminders", "CheckConsumableReminders", "CheckWeaponBuffReminders",
    "CheckPetHappinessReminder", "CheckWarlockPetReminder" }
combat = true
for _, name in ipairs(checks) do ns[name](ns) end
assert(itemChecks == 0 and weaponChecks == 0 and #SagaLogDB.chars.player.active == 0,
    "Combat checks must not scan or change tasks")
ns:FlushPendingReminderChecks()
assert(itemChecks == 0 and weaponChecks == 0, "Flush must remain deferred in combat")
combat, dead = false, true
ns:FlushPendingReminderChecks()
for _, name in ipairs(checks) do ns[name](ns) end
assert(itemChecks == 0 and weaponChecks == 0, "Dead-player checks must remain deferred")
dead = false
ns:FlushPendingReminderChecks()
assert(itemChecks == 1 and weaponChecks == 1, "A single flush must run all queued checks")
assert(#SagaLogDB.chars.player.active == 1 and changes == 1, "Successful checks notify UI subscribers")
ns:FlushPendingReminderChecks()
assert(itemChecks == 1 and weaponChecks == 1, "A second flush must not repeat completed work")

-- Exercise the real event handler: combat end while dead must retain the queue.
local eventFrame = { events = {} }
function eventFrame:RegisterEvent(event) self.events[event] = true end

function eventFrame:RegisterUnitEvent(event) self.events[event] = true end

function eventFrame:SetScript(_, handler) self.handler = handler end

function CreateFrame() return eventFrame end

assert(loadfile("Core/Events.lua"))("SagaLog", ns)
local combatEnded = 0
ns:RegisterCallback("COMBAT_ENDED", function() combatEnded = combatEnded + 1 end)
function ns:CheckAllProgress() ns:CheckBuffReminders() end

combat = true
ns:CheckConsumableReminders()
combat, dead = false, true
eventFrame.handler(eventFrame, "PLAYER_REGEN_ENABLED")
assert(combatEnded == 1 and itemChecks == 1, "Combat end while dead must notify UI but retain checks")
dead = false
eventFrame.handler(eventFrame, "PLAYER_ALIVE")
assert(itemChecks == 2 and weaponChecks == 2, "Resurrection must flush the retained work")
eventFrame.handler(eventFrame, "PLAYER_UNGHOST")
assert(itemChecks == 2, "Resurrection events must not duplicate a completed flush")
combat = true
ns:CheckBuffReminders()
combat = false
eventFrame.handler(eventFrame, "PLAYER_REGEN_ENABLED")
assert(itemChecks == 3 and weaponChecks == 3 and combatEnded == 2,
    "Combat end while alive must run queued checks once and notify the UI")
table.insert(SagaLogDB.chars.player.active, { type = "auto_buff", buffType = "weapon_main" })
SagaLogDB.autoWeaponBuffs = false
combat = true
ns:CheckWeaponBuffReminders()
assert(#SagaLogDB.chars.player.active == 2, "Disabled weapon reminders must not be removed in combat")
combat = false
ns:FlushPendingReminderChecks()
assert(#SagaLogDB.chars.player.active == 1, "Deferred full check must remove disabled weapon reminders")
assert(eventFrame.events.PLAYER_REGEN_ENABLED and eventFrame.events.PLAYER_ALIVE and eventFrame.events.PLAYER_UNGHOST)

-- Item-spell compatibility prefers the modern API, even when it returns nil.
local modernCalls, legacyCalls, auraID = 0, 0, 700
function GetTime() return 0 end

C_UnitAuras = {
    GetAuraDataByIndex = function(_, index)
        if index == 1 then return { name = "Localized aura", spellId = auraID, expirationTime = 100 } end
    end
}
function GetItemSpell(id)
    assert(id == 123)
    legacyCalls = legacyCalls + 1
    return "Legacy spell", 701
end

C_Item.GetItemSpell = function(id)
    assert(id == 123)
    modernCalls = modernCalls + 1
    return "Modern spell", 700
end
ns:CheckConsumableReminders()
assert(modernCalls == 1 and legacyCalls == 0 and SagaLogDB.chars.player.active[1].done,
    "Modern item-spell lookup must take priority and preserve both return values")
C_Item.GetItemSpell = function()
    modernCalls = modernCalls + 1; return nil
end
ns:CheckConsumableReminders()
assert(modernCalls == 2 and legacyCalls == 0, "A nil modern result must not trigger the legacy API")
C_Item.GetItemSpell = nil
auraID = 701
ns:CheckConsumableReminders()
assert(legacyCalls == 1 and SagaLogDB.chars.player.active[1].done,
    "Legacy item-spell lookup must be used only when the modern API is unavailable")
GetItemSpell = nil
ns:CheckConsumableReminders()
assert(not SagaLogDB.chars.player.active[1].done, "Missing item-spell APIs must not raise an error")

-- Shared spell-name lookups retain the rank and prefer C_Spell over old globals.
local legacySpellCalls = 0
function GetSpellInfo(_)
    legacySpellCalls = legacySpellCalls + 1
    return "Old spell", "Old rank"
end

C_Spell = {
    GetSpellInfo = function() return { name = "Modern spell" } end,
    GetSpellSubtext = function() return "Rank 2" end
}
local spellName, rank = ns:GetSpellInfoCompat(42)
assert(spellName == "Modern spell" and rank == "Rank 2" and legacySpellCalls == 0)
C_Spell = nil
spellName, rank = ns:GetSpellInfoCompat(42)
assert(spellName == "Old spell" and rank == "Old rank" and legacySpellCalls == 1)
GetSpellInfo = nil
assert(ns:GetSpellInfoCompat(42) == nil, "Missing spell APIs must not raise an error")
print("Reminder combat and resurrection checks passed")
