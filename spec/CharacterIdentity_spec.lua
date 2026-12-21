-- Standalone regression tests with a small WoW API stub. Run from the repository root.
local checks = 0
local function equal(actual, expected, message)
    checks = checks + 1
    assert(actual == expected, message .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local player = {
    name = "Isolver", realm = "Forever", class = "HUNTER", className = "Hunter",
    faction = "Alliance", factionName = "Allianz", race = "Dwarf", raceName = "Zwerg",
}
function UnitGUID() return player.guid end

function UnitName() return player.name end

function UnitClass() return player.className, player.class end

function UnitFactionGroup() return player.faction, player.factionName end

function UnitRace() return player.raceName, player.race end

function UnitLevel() return 60 end

function GetRealmName() return player.realm end

function GetTime() return 0 end

LOCALIZED_CLASS_NAMES_MALE = { HUNTER = "Hunter", WARLOCK = "Warlock" }

local ns = {}
local function loadAddon(path)
    assert(loadfile(path))("SagaLog", ns)
end
loadAddon("Locales/enUS.lua")
loadAddon("Core/Database.lua")
equal(ns:GetViewedDB(), nil, "Viewed database is unavailable before SavedVariables load")
equal(ns:GetCharacterLabel("unknown"), ns.L.CHARACTER_BTN, "Character label tolerates missing SavedVariables")
equal(SagaLogDB, nil, "Early lookups do not create or overwrite SavedVariables")
SagaLogDB = { debugLogging = false, minimapAngle = 220, chars = {
    old = { active = {
        { type = "auto_buff", buffType = "well_fed", done = true },
        { type = "auto_buff", buffType = "warlock_pet", done = false },
        { type = "text", text = "Completed deed", done = true },
    }, history = {} }
} }

ns:InitDB()
equal(SagaLogDB.schemaVersion, 3, "SavedVariables receive a schema version")
equal(#SagaLogDB.chars.old.active, 2, "Migration removes only completed reminder tasks")
equal(SagaLogDB.chars.old.active[1].buffType, "warlock_pet", "Open reminders survive migration")
equal(SagaLogDB.chars.old.active[2].text, "Completed deed", "Completed regular tasks survive migration")
SagaLogDB.chars.old = nil
equal(math.floor(SagaLogDB.minimapAngle * 1000 + 0.5), math.floor(math.rad(220) * 1000 + 0.5),
    "Legacy minimap degrees migrate to radians")
equal(SagaLogDB.debugLogging, false, "Initialization preserves the user's disabled debug setting")
equal(ns.PlayerCharKey, nil, "Missing GUID defers character initialization")
equal(next(SagaLogDB.chars), nil, "Missing GUID does not create a name-based record")

local legacy = { active = { { type = "text", text = "Existing task" } }, history = {} }
SagaLogDB.chars["Isolver-Forever"] = legacy
player.guid = "Player-1-00000001"
ns:InitDB()
local hunterKey, hunterDB = ns.PlayerCharKey, ns:GetViewedDB()
equal(hunterKey, player.guid, "Character key uses GUID")
equal(hunterDB.name, "Isolver", "Name is stored as display metadata")
equal(hunterDB.firstName, "Isolver", "First name is stored separately")
equal(hunterDB.lastName, nil, "Missing surname stays empty")
equal(hunterDB.class, "HUNTER", "Class is stored as display metadata")
equal(hunterDB.faction, "Alliance", "Faction token is stored")
equal(hunterDB.factionName, "Allianz", "Localized faction name is stored")
equal(hunterDB.race, "Dwarf", "Race token is stored")
equal(hunterDB.raceName, "Zwerg", "Localized race name is stored")
equal(ns:GetCharacterLabel(hunterKey), "Isolver (Hunter)", "Class disambiguates first names")
equal(SagaLogDB.chars["Isolver-Forever"], legacy, "Ambiguous legacy data remains intact")
equal(#legacy.active, 1, "Legacy tasks are not removed")
equal(#hunterDB.active, 0, "Legacy tasks are not assigned to an arbitrary character")
equal(ns:GetCharacterLabel("Isolver-Forever"), "Isolver (previous data)", "Legacy data is clearly labeled")

-- Simulate logging into a second character while retaining account SavedVariables.
ns.PlayerCharKey, ns.ViewedCharKey = nil, nil
player.guid, player.class, player.className = "Player-1-00000002", "WARLOCK", "Warlock"
ns:InitDB()
local warlockKey, warlockDB = ns.PlayerCharKey, ns:GetViewedDB()
equal(warlockDB == hunterDB, false, "Same-name characters have independent databases")
equal(ns:GetCharacterLabel(warlockKey, true), "Isolver (Warlock) - Forever", "Dropdown label includes class and realm")
equal(ns:GetCharacterLabel(hunterKey), "Isolver (Hunter)", "Other character metadata survives login")
local task = { type = "text", text = "New task", tags = { "bank" }, done = true }
ns:CopyTaskToChar(task, hunterKey)
equal(#hunterDB.active, 1, "Copy reaches the selected GUID")
equal(#warlockDB.active, 0, "Copy does not alter sender tasks")
equal(hunterDB.active[1].fromChar, "Isolver (Warlock)", "Sender is readable rather than a GUID")
equal(hunterDB.active[1].tags == task.tags, false, "Copied tags remain independent")

local mutationDB = { active = { { text = "First", done = false }, { text = "Second", done = false } } }
ns:SetActiveTaskDone(mutationDB, 1)
equal(mutationDB.active[1].done, true, "Core toggles active task completion")
ns:ReorderActiveTasks(mutationDB, { 1, 2 }, 1, 2)
equal(mutationDB.active[1].text, "Second", "Core reorders active tasks in selected slots")
ns:RemoveActiveTask(mutationDB, 2)
equal(#mutationDB.active, 1, "Core removes an active task")

local retentionDB = { active = { { text = "Newest", done = true, completedAt = "2026-12-15 12:00" } }, history = {} }
for i = 1, 2000 do retentionDB.history[i] = { text = "Older " .. i } end
SagaLogDB.chars.retention = retentionDB
ns:ArchiveCompletedTasks("retention")
equal(#retentionDB.history, 2000, "Archiving respects the 2,000-entry history limit")
equal(retentionDB.history[1].text, "Newest", "Archiving keeps the latest completion")
SagaLogDB.chars.retention = nil

function UnitFullName() return player.name, player.lastName end
player.lastName = "Banker"

ns:InitDB()
equal(ns:GetViewedDB(), warlockDB, "Repeated initialization preserves the database")
equal(ns:GetCharacterLabel(warlockKey), "Isolver Banker (Warlock)", "Full name is used when the client provides it")
equal(warlockDB.firstName, "Isolver", "Full name's first part is stored separately")
equal(warlockDB.lastName, "Banker", "Full name's remaining part is stored as surname")

-- Exercise real dropdown callbacks and layout transitions without a running game.
local objects, named = {}, {}
local methods = {}
local function widget(kind, name, parent)
    local object = setmetatable({ kind = kind, name = name, parent = parent, points = {}, scripts = {}, shown = true },
        { __index = methods })
    objects[#objects + 1] = object
    if name then named[name] = object end
    return object
end
function methods:SetPoint(point, ...) self.points[point] = { ... } end

function methods:ClearAllPoints() self.points = {} end

function methods:SetScript(event, callback) self.scripts[event] = callback end

function methods:HookScript(event, callback) self.scripts[event] = callback end

function methods:SetText(text) self.text = text end

function methods:GetText() return self.text or "" end

function methods:SetSize(width, height) self.width, self.height = width, height end

function methods:SetWidth(width) self.width = width end

function methods:SetHeight(height) self.height = height end

function methods:SetParent(parent) self.parent = parent end

function methods:SetShown(shown) self.shown = shown end

function methods:Show() self.shown = true end

function methods:Hide() self.shown = false end

function methods:IsShown() return self.shown end

function methods:GetName() return self.name end

function methods:GetCenter() return 400, 300 end

function methods:GetWidth() return rawget(self, "width") or 360 end

function methods:GetHeight() return rawget(self, "height") or 390 end

function methods:CreateTexture() return widget("Texture", nil, self) end

function methods:CreateFontString() return widget("FontString", nil, self) end

function methods:SetScrollChild(child) self.scrollChild = child end

function methods:Click() self.scripts.OnClick(self) end

for _, method in ipairs({ "SetMovable", "EnableMouse", "RegisterForDrag", "SetTextColor", "SetColorTexture",
    "SetBackdrop", "SetBackdropColor", "SetBackdropBorderColor", "SetTexture", "SetHighlightTexture",
    "SetVertexColor", "SetJustifyH", "SetWordWrap", "SetAutoFocus", "SetMultiLine", "SetVerticalScroll",
    "SetAlpha", "RegisterForClicks", "RegisterEvent", "RegisterUnitEvent", "SetNormalFontObject",
    "SetNormalTexture", "SetResizable", "SetResizeBounds",
    "StopMovingOrSizing", "StartMoving" }) do
    methods[method] = function() end
end
UIParent = widget("Frame", "UIParent")
function CreateFrame(kind, name, parent)
    local object = widget(kind, name, parent)
    if name == "SagaLogMainFrame" then
        SagaLogMainFrame = object
        object.CloseButton = widget("Button", nil, object)
    end
    return object
end

local menuEntries
function UIDropDownMenu_Initialize(menu, initialize)
    menu.initialize = initialize
    menuEntries = {}
    initialize(menu, 1)
end

function UIDropDownMenu_CreateInfo() return {} end

function UIDropDownMenu_AddButton(info) menuEntries[#menuEntries + 1] = info end

function ToggleDropDownMenu(_, _, menu)
    menuEntries = {}
    menu.initialize(menu, 1)
end

function hooksecurefunc() end

function InCombatLockdown() return false end

function ns:StyleWindow() end

ns.Theme = { accent = "", green = "", red = "", muted = "", text = "", tag = "" }
ns.TaskHUD = { shown = false }
function ns.TaskHUD:Show() self.shown = true end

function ns.TaskHUD:Hide() self.shown = false end

function ns.TaskHUD:IsShown() return self.shown end

function ns.TaskHUD:SetCount() end

function ns.TaskHUD:Refresh() end

function ns.TaskHUD:SetButtonHandlers(onExpand, onClose) self.expand, self.close = onExpand, onClose end

SlashCmdList = {}
local loadedSavedVariables = SagaLogDB
SagaLogDB = nil
loadAddon("UI/MainFrame.lua")
loadAddon("UI/HistoryFrame.lua")
equal(SagaLogDB, nil, "Early dropdown initialization must not create SavedVariables")
SagaLogDB = loadedSavedVariables
ns:FireCallback("DATABASE_READY")

ToggleDropDownMenu(1, nil, named.SagaLogViewCharDropDown)
equal(#menuEntries, 4, "Dropdown contains title, both characters, and legacy data")
local hunterEntry
for _, entry in ipairs(menuEntries) do
    if entry.text:find("Isolver %(Hunter%)") then hunterEntry = entry end
end
assert(hunterEntry, "Hunter is selectable")
hunterEntry.func()
equal(ns:GetViewedDB(), hunterDB, "Dropdown selection uses the full GUID")

local taskScroll, importButton, compactButton, characterButton
for _, object in ipairs(objects) do
    if object.kind == "ScrollFrame" and object.points.BOTTOMRIGHT
        and object.points.BOTTOMRIGHT[1] == SagaLogMainFrame then
        taskScroll = object
    end
    if object.text == ns.L.IMPORT_BTN then importButton = object end
    if object.text == "−" then compactButton = object end
    if object.text == "Isolver (Hunter) v" then characterButton = object end
end
equal(characterButton.width, 210, "Character button has room for a class label")
equal(importButton.points.BOTTOMLEFT[2], 14, "Action row sits close to the window bottom")
equal(taskScroll.points.TOPLEFT[4], -106, "Task list starts just below search")
equal(taskScroll.points.BOTTOMRIGHT[1], SagaLogMainFrame, "Task list bottom uses the window, not nested panel offsets")
equal(taskScroll.points.BOTTOMRIGHT[4], 118, "Task list leaves room for import controls")
compactButton:Click()
equal(ns.TaskHUD:IsShown(), true, "Compact layout shows the separate HUD")
equal(SagaLogMainFrame:IsShown(), false, "Compact layout hides the main window")
ns.TaskHUD.expand()
equal(taskScroll.points.BOTTOMRIGHT[4], 118, "Expanded layout restores the corrected list anchors")
equal(SagaLogMainFrame:IsShown(), true, "Expanded layout shows the main window")

ToggleDropDownMenu(1, nil, named.SagaLogHistCharDropDown)
equal(#menuEntries, 4, "History dropdown retains both GUIDs and legacy data")
local characterCount = 0
for _ in pairs(SagaLogDB.chars) do characterCount = characterCount + 1 end
equal(characterCount, 3, "Relogging never duplicates or deletes a saved character record")

SagaLogDB.mainFrameSize = { width = 360, height = 390 }
local savedWarlockHistory = warlockDB.history
warlockDB.history = {}
for i = 1, 20 do
    table.insert(warlockDB.history, { type = "text", text = "History " .. i })
end
ns.HistoryCharKey = warlockKey
ns:OpenMainTab("annals")
equal(SagaLogMainFrame.height, 528, "Annals resizes MainFrame to its visible history rows")
equal(SagaLogDB.mainFrameSize.height, 390, "Annals auto-fit does not replace the saved user height")
ns:OpenMainTab("saga")
equal(SagaLogMainFrame.height, 400, "Leaving Annals clamps old saved heights to the usable minimum")
warlockDB.history = savedWarlockHistory

-- A GUID that only becomes available on entering world must still archive once at login.
function ns:BuildReputationStandings() end

function ns:ScanLegacyAchievements() end

function ns:RestartBuffTicker() end

function ns:CheckProfessionCooldowns() end

loadAddon("Core/Events.lua")
function ns:CheckAllProgress() end

local eventFrame = objects[#objects]
local handleEvent = eventFrame.scripts.OnEvent
ns.PlayerCharKey, ns.ViewedCharKey = nil, nil
player.guid = nil
handleEvent(eventFrame, "ADDON_LOADED", "SagaLog")
equal(ns.PlayerCharKey, nil, "Startup event tolerates a missing player GUID")
table.insert(warlockDB.active, { type = "text", text = "Finished", done = true, completedAt = "2026-12-15 12:00" })
player.guid = warlockKey
handleEvent(eventFrame, "PLAYER_ENTERING_WORLD")
equal(ns:GetViewedDB(), warlockDB, "Entering world completes deferred identity initialization")
equal(#warlockDB.active, 0, "Deferred login still archives completed tasks")
equal(#warlockDB.history, 1, "Deferred login preserves completed history")
table.insert(warlockDB.active, { type = "text", text = "Finished after login", done = true })
handleEvent(eventFrame, "PLAYER_ENTERING_WORLD")
equal(#warlockDB.active, 1, "Zone changes do not archive tasks again")

print(string.format("Passed %d character identity and UI regression checks.", checks))
