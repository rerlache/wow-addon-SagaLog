-- Run with: npx --yes --package fengari-node-cli fengari spec/MainFramePosition_spec.lua
local methods = {}
local objects, callbacks = {}, {}
local combat, secureCreates, secureMutations = false, 0, 0
local objectMT = { __index = function(_, key) return methods[key] or function() end end }
local function newObject()
    local object = setmetatable({ scripts = {}, shown = true, x = 400, y = 300, weaponAction = false, task = false,
        Bg = false, TitleText = false, PortraitContainer = false, PortraitFrame = false,
        TopRightCorner = false, TopLeftCorner = false, TopBorder = false, TopTileStreaks = false,
        BotLeftCorner = false, BotRightCorner = false, BottomBorder = false, LeftBorder = false,
        RightBorder = false }, objectMT)
    table.insert(objects, object)
    return object
end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:HookScript(event, callback) self.scripts[event] = callback end
function methods:CreateTexture() return newObject() end
function methods:CreateFontString() return newObject() end
function methods:GetCenter() return self.x, self.y end
function methods:GetTop() return 500 end
function methods:GetBottom() return 100 end
function methods:GetLeft() return 100 end
function methods:GetWidth() return 100 end
function methods:GetHeight() return 20 end
function methods:GetFrameLevel() return 1 end
function methods:GetEffectiveScale() return 1 end
function methods:IsVisible() return self.shown end
local function protectedMutation(self)
    if rawget(self, "secure") then
        assert(not combat, "Secure button mutation during combat")
        secureMutations = secureMutations + 1
    end
end
function methods:SetAttribute() protectedMutation(self) end
function methods:ClearAllPoints() protectedMutation(self) end
function methods:SetSize() protectedMutation(self) end
function methods:SetFrameStrata() protectedMutation(self) end
function methods:SetFrameLevel() protectedMutation(self) end
function methods:SetPoint(point, relative, relativePoint, x, y)
    protectedMutation(self)
    if point == "CENTER" and relativePoint == "BOTTOMLEFT" then self.x, self.y = x, y end
end
function methods:Show() protectedMutation(self); self.shown = true end
function methods:Hide()
    protectedMutation(self)
    local wasShown = self.shown
    self.shown = false
    if wasShown and self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:IsShown() return self.shown end
function methods:SetShown(shown) if shown then self:Show() else self:Hide() end end
function methods:GetName() return "mock" end
function CreateFrame(_, name, _, template)
    local frame = newObject()
    if template and template:find("SecureActionButtonTemplate", 1, true) then
        assert(not combat, "Secure button creation during combat")
        secureCreates = secureCreates + 1
        frame.secure = true
    end
    if name == "SagaLogMainFrame" then
        frame.CloseButton = newObject()
        _G.testMainFrame = frame
    end
    return frame
end
function UIDropDownMenu_Initialize() end
function hooksecurefunc() end
function RegisterStateDriver(_, _, _) end
function InCombatLockdown() return combat end
UIParent = newObject()
SlashCmdList = {}
SagaLogDB = { windowMode = "main", windowVisible = true }
local hud = { shown = false, x = 900, y = 700 }
function hud:Show() self.shown = true end
function hud:Hide() self.shown = false end
function hud:IsShown() return self.shown end
function hud:GetCenter() return self.x, self.y end
function hud:SetButtonHandlers(onExpand, onClose) self.expand, self.close = onExpand, onClose end
function hud:SetCount() end
function hud:Refresh() end
local ns = { TaskHUD = hud, L = setmetatable({}, { __index = function(_, key) return key end }) }
function ns:StyleWindow() end
local viewedDB
function ns:GetViewedDB() return viewedDB end
function ns:RegisterCallback(event, handler) callbacks[event] = handler end
function ns:DebugLog() end
function ns:GetCharacterLabel() return "Tester" end
function ns:GetBuffTaskMacro() return "/use item:123" end
function ns:GetTaskTags() return {} end
ns.Theme = { accent = "", green = "", red = "", text = "", muted = "", tag = "" }

assert(loadfile("UI/MainFrame.lua"))("SagaLog", ns)
local main = testMainFrame
main.x, main.y = 250, 480
main.scripts.OnDragStop(main)
assert(SagaLogDB.mainFramePosition.x == 250 and SagaLogDB.mainFramePosition.y == 480)
ns:ShowTaskHUD()
assert(not main:IsShown() and hud:IsShown())
hud.x, hud.y = 800, 600
hud.expand()
assert(main:IsShown() and not hud:IsShown())
assert(main.x == 250 and main.y == 480, "HUD movement must not move the main window")
ns:SelectMainTab("saga")
assert(main.x == 250 and main.y == 480, "Tab changes must not move the main window")
main.x, main.y = 310, 420
ns:ShowTaskHUD()
assert(SagaLogDB.mainFramePosition.x == 310 and SagaLogDB.mainFramePosition.y == 420,
    "Minimizing must capture the current main position")
hud.expand()
assert(main.x == 310 and main.y == 420)
main.x, main.y = 100, 100
SagaLogDB.windowMode = "hud"
SagaLogDB.windowVisible = true
ns:RestoreMainWindowState()
assert(SagaLogDB.mainFramePosition.x == 310 and SagaLogDB.mainFramePosition.y == 420,
    "Restoring HUD mode must not overwrite the saved main position")
hud.expand()
assert(main.x == 310 and main.y == 420, "Saved main position must survive restore while HUD is active")

viewedDB = { active = { { type = "auto_buff", buffType = "consumable", text = "Flask", done = false } } }
SagaLogDB.chars = { player = viewedDB }
ns.PlayerCharKey, ns.ViewedCharKey = "player", "player"
combat = true
ns:RefreshMainFrame()
assert(secureCreates == 0 and secureMutations == 0, "Combat refresh must not create secure controls")
combat = false
callbacks.COMBAT_ENDED()
local taskRow
for _, object in ipairs(objects) do
    if object.scripts.OnUpdate then taskRow = object; break end
end
assert(taskRow, "Deferred refresh should create the reminder row")
assert(secureCreates == 1 and secureMutations > 0, "Combat end should construct and place the deferred secure button")
local before = secureMutations
combat = true
taskRow.scripts.OnUpdate(taskRow)
ns:RefreshMainFrame()
taskRow:Hide()
assert(secureMutations == before, "Combat refresh and row hide must not mutate the secure button")
combat = false
callbacks.COMBAT_ENDED()
assert(secureMutations > before, "Deferred secure changes should be applied after combat")
print("Main frame position checks passed")
