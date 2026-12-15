-- Run with: npx --yes --package fengari-node-cli fengari spec/TaskHUDLocalization_spec.lua
local ns = {}
local locale = "enUS"
function GetLocale() return locale end

assert(loadfile("Locales/enUS.lua"))("SagaLog", ns)
local tabKeys = { "TAB_SAGA", "TAB_ANNALS", "TAB_TRIALS", "TAB_LEGACY", "TAB_SETTINGS", "MINIMIZE_TIP",
    "EXPAND_TIP", "HUD_CLOSE", "HUD_OPEN_OPTIONS", "HUD_ADD_TASK" }
local english = {}
for _, key in ipairs(tabKeys) do
    assert(ns.L[key] ~= key, "Missing English translation: " .. key)
    english[key] = ns.L[key]
end
locale = "deDE"
assert(loadfile("Locales/deDE.lua"))("SagaLog", ns)
for _, key in ipairs(tabKeys) do
    assert(rawget(ns.L, key) and ns.L[key] ~= english[key], "Missing German translation: " .. key)
end
assert(ns.L.TAB_SAGA == "Die Saga")
assert(ns.L.TAB_ANNALS == "Annalen der Taten")

local objects = {}
local callbacks = {}
local methods = {}
local objectMT = {
    __index = function(_, key)
        return methods[key] or function() end
    end
}
function methods:SetScript(event, callback) self.scripts[event] = callback end

function methods:CreateTexture()
    local texture = setmetatable({ scripts = {}, textures = {} }, objectMT)
    table.insert(self.textures, texture)
    return texture
end

function methods:CreateFontString() return setmetatable({ scripts = {}, textures = {} }, objectMT) end

function methods:SetColorTexture(...) self.color = { ... } end

function methods:SetVertexColor(...) self.color = { ... } end

function methods:SetTexture(texture) self.texture = texture end

function methods:SetTexCoord(...) self.texCoord = { ... } end

function methods:GetCenter() return 100, 200 end

function methods:StartMoving() self.moved = true end

function CreateFrame(kind, name, parent, template)
    local object = setmetatable(
        { kind = kind, name = name, parent = parent, template = template, scripts = {}, textures = {} }, objectMT)
    table.insert(objects, object)
    return object
end

UIParent = {}
SagaLogDB = { hud = {} }
function ns:RegisterCallback(event, callback) callbacks[event] = callback end

function ns:GetHUDSettings() return SagaLogDB.hud end

function ns:SetHUDSetting(key, value) SagaLogDB.hud[key] = value end

assert(loadfile("UI/TaskHUD.lua"))("SagaLog", ns)
callbacks.DATABASE_READY()
local function findIconButton(key)
    for _, object in ipairs(objects) do
        if object.hudIconKey == key then return object end
    end
end
local pin = findIconButton("pin")
assert(pin and pin.hudIcon and pin.hudIcon.texture:find("Assets\\HUDIcons"), "Pin must use the HUD icon atlas")
assert(pin.hudIcon.texCoord[1] == 146 / 1024 and pin.hudIcon.texCoord[2] == 276 / 1024,
    "Pin must select its measured sprite-sheet bounds")
assert(pin.hudIcon.color[1] == 0.68, "Unpinned pin should be gray")
assert(findIconButton("expand") and findIconButton("close") and findIconButton("settings") and findIconButton("add"),
    "Expand, close, settings, and add actions should use their mapped atlas icons")
local actionCalls = {}
ns.TaskHUD:SetButtonHandlers(function() actionCalls.expand = true end, function() actionCalls.close = true end,
    function() actionCalls.settings = true end)
findIconButton("expand").scripts.OnClick()
findIconButton("close").scripts.OnClick()
findIconButton("settings").scripts.OnClick()
assert(actionCalls.expand and actionCalls.close and actionCalls.settings,
    "Expand, close, and settings icons should invoke their assigned actions")
pin.scripts.OnClick()
assert(SagaLogDB.hud.pinned, "Click should pin the HUD")
assert(pin.hudIcon.color[1] == 1 and pin.hudIcon.color[2] == 0.82, "Pinned pin should be gold")
local hudFrame = objects[1]
hudFrame.scripts.OnDragStart(hudFrame)
assert(not rawget(hudFrame, "moved"), "Pinned HUD must not move")
pin.scripts.OnClick()
assert(not SagaLogDB.hud.pinned, "Second click should unpin the HUD")
hudFrame.scripts.OnDragStart(hudFrame)
assert(hudFrame.moved, "Unpinned HUD should be movable")
print("Task HUD pin and localization checks passed")
