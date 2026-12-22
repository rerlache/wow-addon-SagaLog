-- Run with: npx --yes --package fengari-node-cli fengari tests/OptionsRegistration_spec.lua
local named, nextAnonymous, combat = {}, 0, false
local methods = {}
local objectMT = { __index = function(_, key) return methods[key] or function() end end }
local function newObject(kind, name, parent)
    local object = setmetatable(
        { kind = kind, name = name, parent = parent, shown = true, scripts = {}, checked = false }, objectMT)
    if name then
        assert(not named[name], "Duplicate frame name: " .. name)
        named[name] = object
    else
        nextAnonymous = nextAnonymous + 1
    end
    return object
end
function methods:SetScript(event, handler) self.scripts[event] = handler end

function methods:CreateFontString() return newObject("FontString", nil, self) end

function methods:SetShown(shown) self.shown = shown end

function methods:Hide() self.shown = false end

function methods:Show()
    self.shown = true
    if self.scripts.OnShow then self.scripts.OnShow(self) end
end

function methods:IsVisible() return self.shown end

function methods:SetChecked(value) self.checked = value end

function methods:GetChecked() return self.checked end

function methods:SetText(text) self.text = text end

function methods:GetText() return self.text or "" end

function methods:ClearFocus() end

function methods:GetTop() return 1000 end

function methods:GetBottom() return 400 end

function methods:SetHeight(height) self.height = height end

function CreateFrame(kind, name, parent) return newObject(kind, name, parent) end

function UIDropDownMenu_SetWidth(_, _) end

function UIDropDownMenu_SetText(frame, text) frame.text = text end

function UIDropDownMenu_Initialize(frame, initialize) frame.initialize = initialize end

local menuEntries = {}
function UIDropDownMenu_CreateInfo() return {} end

function UIDropDownMenu_AddButton(info) menuEntries[#menuEntries + 1] = info end

function InCombatLockdown() return combat end

function UnitClass() return "Mage", "MAGE" end

C_Timer = { After = function(_, callback) callback() end }
UIParent = newObject("Frame", "UIParent")
SagaLogDB = { chars = {}, selectedConsumableIDs = {}, autoWeaponBuffs = false }

local registered, opened, categoryFrame, subcategories = nil, nil, nil, {}
local category = { GetID = function() return 42 end }
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        assert(name == "SagaLog")
        categoryFrame = frame
        return category
    end,
    RegisterCanvasLayoutSubcategory = function(parent, frame, title)
        assert(parent == category)
        subcategories[#subcategories + 1] = { frame = frame, title = title }
    end,
    RegisterAddOnCategory = function(value) registered = value end,
    OpenToCategory = function(id) opened = id end,
}
local ns = { L = setmetatable({ BUFF_CONSUMABLE_SELECTED = "%d supplies" }, { __index = function(_, key) return key end }) }
function ns:RegisterUIInitializer(initializer) initializer() end

function ns:RegisterCallback(event, callback) self.callbacks = self.callbacks or {}; self.callbacks[event] = callback end

function ns:RegisterMainTab(id, _, panel)
    assert(id == "settings"); self.mainPanel = panel
end

function ns:ResetDebugState() end

function ns:DebugSnapshot() end

function ns:DebugLog() end

function ns:SetSetting(key, value)
    SagaLogDB[key] = value; return true
end

function ns:Message(message) self.lastMessage = message end

function ns:GetSyncConnection()
    return SagaLogDB.syncConnectionId, SagaLogDB.syncLastConnectionId
end

function ns:ConnectSync(connectionId)
    if not connectionId:match("^%x+%-%x+%-%x+%-%x+%-%x+$") then
        return false, "SYNC_INVALID_CONNECTION_ID"
    end
    connectionId = connectionId:lower()
    if SagaLogDB.syncLastConnectionId and SagaLogDB.syncLastConnectionId ~= connectionId then
        return false, "SYNC_CONNECTION_LOCKED"
    end
    SagaLogDB.syncConnectionId, SagaLogDB.syncLastConnectionId = connectionId, connectionId
    return true, "SYNC_ENABLED"
end

function ns:DisconnectSync()
    SagaLogDB.syncConnectionId = nil
    return true, "SYNC_DISABLED"
end

function ns:ResetSyncConnection()
    SagaLogDB.syncConnectionId, SagaLogDB.syncLastConnectionId = nil, nil
    return true, "SYNC_RESET"
end

assert(loadfile("UI/Options.lua"))("SagaLog", ns)
assert(registered == category and categoryFrame == named.SagaLogOptionsPageGeneralBlizzard,
    "Blizzard category must register the General page")
assert(#subcategories == 3, "Blizzard settings must register three named subcategories")
assert(subcategories[1].frame == named.SagaLogOptionsPageRemindersBlizzard
    and subcategories[2].frame == named.SagaLogOptionsPageCompanionsBlizzard
    and subcategories[3].frame == named.SagaLogOptionsPageSyncBlizzard,
    "Blizzard settings must use Reminders, Companions, and Web Synchronization pages")
assert(ns.mainPanel == named.SagaLogOptionsPanel and ns.mainPanel ~= categoryFrame,
    "Main tab and Blizzard Settings must have different parent frames")
assert(type(ns.mainPanel.scripts.OnShow) == "function" and type(categoryFrame.scripts.OnShow) == "function",
    "Both options shells must install lazy first-show handlers")
assert(not named.SagaLogDebugCheck and not named.SagaLogDebugCheckBlizzard,
    "Page controls should remain unbuilt until a page is first shown")
assert(ns.UI:OpenOptions() and opened == 42, "Opening options must select the category ID")
combat = true
opened = nil
assert(not ns.UI:OpenOptions() and not opened, "Opening Blizzard Settings must be blocked in combat")
combat = false
ns.mainPanel:Show()
assert(type(rawget(ns.mainPanel, "RefreshOptions")) == "function"
    and #ns.mainPanel.pages == 4,
    "First show must build navigated SagaLog Settings pages")
assert(named.SagaLogDebugCheck and not named.SagaLogDebugCheckBlizzard,
    "The selected General page builds lazily")
assert(named.SagaLogSettingsPageGeneralButton and named.SagaLogSettingsPageRemindersButton
    and named.SagaLogSettingsPageCompanionsButton and named.SagaLogSettingsPageSyncButton,
    "The in-addon Settings view must expose category navigation")
named.SagaLogSettingsPageRemindersButton.scripts.OnClick()
assert(named.SagaLogOptionsPageReminders.shown and named.SagaLogBuffFoodDropDown,
    "Selecting Reminders must build the existing reminder controls")
named.SagaLogSettingsPageCompanionsButton.scripts.OnClick()
assert(named.SagaLogOptionsPageCompanions.shown,
    "Selecting Companions must build the class-specific settings page")
named.SagaLogSettingsPageSyncButton.scripts.OnClick()
assert(named.SagaLogOptionsPageSync.shown and named.SagaLogSyncConnectionInput,
    "Selecting Web Sync must build and show its page")
categoryFrame:Show()
subcategories[3].frame:Show()
assert(named.SagaLogDebugCheckBlizzard and named.SagaLogSyncConnectionInputBlizzard,
    "Both Blizzard General and Web Sync pages build lazily")
named.SagaLogSettingsPageGeneralButton.scripts.OnClick()
assert(not named.SagaLogDebugCheck.checked and not named.SagaLogDebugCheckBlizzard.checked)
SagaLogDB.debugLogging = true
ns:RefreshOptions()
assert(named.SagaLogDebugCheck.checked and named.SagaLogDebugCheckBlizzard.checked,
    "Both visible settings views must refresh from shared settings")
local languageMenu = named.SagaLogLanguageDropDown
local blizzardLanguageMenu = named.SagaLogLanguageDropDownBlizzard
assert(languageMenu and blizzardLanguageMenu, "Both options pages need a language selector")
menuEntries = {}
languageMenu.initialize(languageMenu, 1)
assert(#menuEntries == 3 and menuEntries[1].checked, "Game-client language must be the default")
menuEntries[3].func()
assert(SagaLogDB.language == "deDE" and ns.lastMessage == ns.L.LANGUAGE_RELOAD,
    "Selecting German must persist the choice and notify the user to reload")
assert(languageMenu.text == ns.L.LANGUAGE_GERMAN and blizzardLanguageMenu.text == ns.L.LANGUAGE_GERMAN,
    "Both visible dropdowns must reflect the saved selection")
menuEntries = {}
blizzardLanguageMenu.initialize(blizzardLanguageMenu, 1)
menuEntries[1].func()
assert(SagaLogDB.language == "auto", "The client language choice must remain selectable")

local syncId = "8e3c6b7f-3ec1-4bbd-9b2f-a9f28ad18f31"
local syncInput = named.SagaLogSyncConnectionInput
syncInput:SetText(syncId)
named.SagaLogSyncConnectButton.scripts.OnClick()
assert(SagaLogDB.syncConnectionId == syncId and SagaLogDB.syncLastConnectionId == syncId,
    "Settings Connect uses the shared connection management state")
assert(named.SagaLogSyncConnectionInputBlizzard:GetText() == syncId,
    "Both visible settings views refresh the saved connection ID")
named.SagaLogSyncDisconnectButton.scripts.OnClick()
assert(not SagaLogDB.syncConnectionId and SagaLogDB.syncLastConnectionId == syncId,
    "Settings Disconnect preserves the saved connection lock")
named.SagaLogSyncResetButton.scripts.OnClick()
assert(named.SagaLogSyncResetConfirmation.shown, "Reset requires an explicit confirmation")
assert(SagaLogDB.syncLastConnectionId == syncId, "Opening reset confirmation does not clear the connection")
named.SagaLogSyncConfirmResetButton.scripts.OnClick()
assert(not SagaLogDB.syncConnectionId and not SagaLogDB.syncLastConnectionId,
    "Confirmed reset clears the active connection and lock")

-- Missing Settings APIs must not prevent the existing in-addon settings tab loading.
Settings = nil
named = {}
local fallbackNS = { L = ns.L }
function fallbackNS:RegisterUIInitializer(initializer) initializer() end
function fallbackNS:RegisterCallback() end

function fallbackNS:RegisterMainTab(id, _, panel)
    assert(id == "settings"); self.mainPanel = panel
end

assert(loadfile("UI/Options.lua"))("SagaLog", fallbackNS)
assert(fallbackNS.mainPanel and not fallbackNS.UI:OpenOptions(),
    "The in-addon tab must remain available if Blizzard Settings is unavailable")
print("Blizzard options registration checks passed")
