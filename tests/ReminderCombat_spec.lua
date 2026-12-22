-- Run with: npx --yes --package fengari-node-cli fengari tests/ReminderCombat_spec.lua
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
assert(loadfile("Modules/Buffs/BuffWatcher.lua"))("SagaLog", ns)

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
assert(modernCalls == 1 and legacyCalls == 0 and #SagaLogDB.chars.player.active == 0,
    "Modern item-spell lookup must take priority and preserve both return values")
ns:CheckConsumableReminders()
assert(#SagaLogDB.chars.player.active == 0, "An active consumable buff must not create a task")
C_Item.GetItemSpell = function()
    modernCalls = modernCalls + 1; return nil
end
ns:CheckConsumableReminders()
assert(modernCalls == 3 and legacyCalls == 0 and #SagaLogDB.chars.player.active == 1,
    "A nil modern result must not trigger the legacy API and must restore the missing-buff reminder")
C_Item.GetItemSpell = nil
auraID = 701
ns:CheckConsumableReminders()
assert(legacyCalls == 1 and #SagaLogDB.chars.player.active == 0,
    "Legacy item-spell lookup must be used only when the modern API is unavailable")
GetItemSpell = nil
ns:CheckConsumableReminders()
assert(not SagaLogDB.chars.player.active[1].done, "Missing item-spell APIs must not raise an error")

-- Existing completed reminders are removed when the buff is active and reopened when missing.
local active = SagaLogDB.chars.player.active
active[1].done = true
C_Item.GetItemSpell = function() return "Modern spell", 700 end
auraID = 700
ns:CheckConsumableReminders()
assert(#active == 0, "Previously completed consumable reminders must be removed when buffed")
auraID = 999
ns:CheckConsumableReminders()
assert(#active == 1 and not active[1].done, "Missing buffs must create open reminders")
SagaLogDB.buffRemindSeconds = 100
auraID = 700
ns:CheckConsumableReminders()
assert(#active == 1 and not active[1].done, "Buffs at the expiry threshold must remain reminders")
SagaLogDB.buffRemindSeconds = 0

-- Camp and weapon reminders are also removed rather than stored as completed.
SagaLogDB.autoBuffs, SagaLogDB.autoWeaponBuffs = true, true
ns.L.BUFF_WELL_FED, ns.L.BUFF_SLEEPING_BAG = "Well Fed", "Sleeping Bag"
ns.L.BUFF_WEAPON_TASK = "%s: %s"
function ns:GetBagConsumables() return { { id = 1 } }, true end
function ns:GetWeaponBuffChoices() return { { key = "item:1", name = "Oil" } } end
function GetInventoryItemLink(_, slot) if slot == 16 then return "weapon" end end
C_Item.GetItemInfo = function(item)
    if item == "weapon" then return "Sword", nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, 2 end
    return "Flask"
end
local enchanted = false
function GetWeaponEnchantInfo() return enchanted, 200000, nil, nil, false, 0 end
local campBuffs = false
C_UnitAuras.GetAuraDataByIndex = function(_, index)
    if campBuffs and index == 1 then return { name = "Well Fed", spellId = 19705, expirationTime = 200 } end
    if campBuffs and index == 2 then return { name = "Sleeping Bag", spellId = 428748, expirationTime = 200 } end
end
SagaLogDB.selectedConsumableIDs = {}
ns:CheckBuffReminders()
assert(#active == 3, "Missing camp and weapon buffs must create three reminders")
for _, task in ipairs(active) do assert(not task.done) end
campBuffs, enchanted = true, true
ns:CheckBuffReminders()
assert(#active == 0, "Resolved camp and weapon reminders must be removed")
ns:CheckBuffReminders()
assert(#active == 0, "Active camp and weapon buffs must not create reminders")
campBuffs, enchanted = false, false
ns:CheckBuffReminders()
assert(#active == 3, "Reminders must return when camp and weapon buffs expire")
for _, task in ipairs(active) do task.done = true end
function ns:GetBagConsumables() return {}, false end
ns:CheckBuffReminders()
for _, task in ipairs(active) do
    assert(not task.done, "Missing buffs must reopen old completed reminders even when supplies are depleted")
end

-- Pet reminders disappear when the companion is present, and return when missing.
SagaLogDB.chars.player.active = {}
active = SagaLogDB.chars.player.active
local petPresent = false
function UnitClass() return "Warlock", "WARLOCK" end
function IsInInstance() return false, "none" end
function IsInRaid() return false end
function IsInGroup() return false end
function UnitExists(unit) return unit == "pet" and petPresent end
function UnitGUID() return "Creature-0-0-0-0-416-1" end
SagaLogDB.chars.player.warlockDemons = { solo = 688 }
ns.L.WARLOCK_PET_TASK = "Summon %s"
C_Spell = { GetSpellInfo = function() return { name = "Imp" } end }
ns:CheckWarlockPetReminder()
assert(#active == 1 and not active[1].done, "Missing companion must create an open reminder")
petPresent = true
ns:CheckWarlockPetReminder()
assert(#active == 0, "A present companion must remove the reminder without completing it")
petPresent = false
ns:CheckWarlockPetReminder()
assert(#active == 1 and not active[1].done, "A missing companion must restore the reminder")
C_Spell = nil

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
