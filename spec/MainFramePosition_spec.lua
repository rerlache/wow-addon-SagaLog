-- Run with: npx --yes --package fengari-node-cli fengari spec/MainFramePosition_spec.lua
local methods = {}
local objectMT = { __index = function(_, key) return methods[key] or function() end end }
local function newObject()
    return setmetatable({ scripts = {}, shown = true, x = 400, y = 300,
        Bg = false, TitleText = false, PortraitContainer = false, PortraitFrame = false,
        TopRightCorner = false, TopLeftCorner = false, TopBorder = false, TopTileStreaks = false,
        BotLeftCorner = false, BotRightCorner = false, BottomBorder = false, LeftBorder = false,
        RightBorder = false }, objectMT)
end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:HookScript(event, callback) self.scripts[event] = callback end
function methods:CreateTexture() return newObject() end
function methods:CreateFontString() return newObject() end
function methods:GetCenter() return self.x, self.y end
function methods:SetPoint(point, relative, relativePoint, x, y)
    if point == "CENTER" and relativePoint == "BOTTOMLEFT" then self.x, self.y = x, y end
end
function methods:Show() self.shown = true end
function methods:Hide()
    local wasShown = self.shown
    self.shown = false
    if wasShown and self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:IsShown() return self.shown end
function methods:SetShown(shown) if shown then self:Show() else self:Hide() end end
function methods:GetName() return "mock" end
function CreateFrame(_, name)
    local frame = newObject()
    if name == "SagaLogMainFrame" then
        frame.CloseButton = newObject()
        _G.testMainFrame = frame
    end
    return frame
end
function UIDropDownMenu_Initialize() end
function hooksecurefunc() end
UIParent = {}
SlashCmdList = {}
SagaLogDB = { windowMode = "main", windowVisible = true }
local hud = { shown = false, x = 900, y = 700 }
function hud:Show() self.shown = true end
function hud:Hide() self.shown = false end
function hud:IsShown() return self.shown end
function hud:GetCenter() return self.x, self.y end
function hud:SetButtonHandlers(onExpand, onClose) self.expand, self.close = onExpand, onClose end
local ns = { TaskHUD = hud, L = setmetatable({}, { __index = function(_, key) return key end }) }
function ns:StyleWindow() end
function ns:GetViewedDB() return nil end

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
print("Main frame position checks passed")
