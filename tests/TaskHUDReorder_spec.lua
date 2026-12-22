-- Run with: npx --yes --package fengari-node-cli fengari tests/TaskHUDReorder_spec.lua
local objects = {}
local cursorX, cursorY = 100, 191
local methods = {}
local objectMT = { __index = function(_, key) return methods[key] or function() end end }
local function newObject(kind, name, parent)
    local object = setmetatable({ kind = kind, name = name, parent = parent, shown = true, scripts = {}, alpha = 1 },
        objectMT)
    table.insert(objects, object)
    return object
end
function methods:SetScript(event, callback) self.scripts[event] = callback end

function methods:CreateTexture() return newObject("Texture", nil, self) end

function methods:CreateFontString() return newObject("FontString", nil, self) end

function methods:SetPoint(point, relative, relativePoint, x, y)
    self.point = { point, relative, relativePoint, x, y }
    if self.kind == "Frame" and relative and relative.kind == "Frame" and relative.parent
        and relative.parent.kind == "ScrollFrame" then
        self.centerY = 210 + (y or 0)
    end
end

function methods:GetCenter() return 100, self.centerY end

function methods:GetEffectiveScale() return 1 end

function methods:IsShown() return self.shown end

function methods:Show() self.shown = true end

function methods:Hide() self.shown = false end

function methods:SetShown(shown) self.shown = shown end

function methods:SetAlpha(alpha) self.alpha = alpha end

function methods:SetHeight(height) self.height = height end

function methods:SetWidth(width) self.width = width end

function methods:SetSize(width, height) self.width, self.height = width, height end

function methods:SetScrollChild(child) self.scrollChild = child end

function CreateFrame(kind, name, parent) return newObject(kind, name, parent) end

function GetCursorPosition() return cursorX, cursorY end

function InCombatLockdown() return false end

UIParent = newObject("Frame", "UIParent")
local first = { text = "First", type = "text", tags = {}, done = false }
local second = { text = "Second", type = "text", tags = {}, done = false }
local db = { active = { first, second } }
SagaLogDB = { hud = {}, chars = { player = db } }
local ns = {
    L = setmetatable({}, { __index = function(_, key) return key end }),
    PlayerCharKey = "player",
    ViewedCharKey = "player",
    Theme = { green = "", red = "", muted = "", text = "", tag = "" },
    ActiveTagFilter = nil,
}
local callbacks = {}
function ns:RegisterUIInitializer(initializer) initializer() end

function ns:RegisterCallback(event, callback) callbacks[event] = callback end

function ns:GetHUDSettings() return SagaLogDB.hud end

function ns:SetHUDSetting(key, value) SagaLogDB.hud[key] = value end

function ns:ReorderActiveTasks(taskDB, slots, source, target)
    local tasks = {}
    for _, slot in ipairs(slots) do tasks[#tasks + 1] = taskDB.active[slot] end
    table.insert(tasks, target, table.remove(tasks, source))
    for index, slot in ipairs(slots) do taskDB.active[slot] = tasks[index] end
end

function ns:RemoveActiveTask(taskDB, index) table.remove(taskDB.active, index) end

function ns:SetActiveTaskDone(taskDB, index) taskDB.active[index].done = not taskDB.active[index].done end

function ns:GetTaskTags(task) return task.tags end

function ns:TaskHasTag() return false end

function ns:MatchesSearch(text, query) return query == "" or text:find(query, 1, true) ~= nil end

function ns:GetTaskProgressSuffix() return "" end

function ns:RefreshMainFrame() self.refreshes = (self.refreshes or 0) + 1 end

function ns:AddTask() end

function ns:CheckAllProgress() end

function ns:DismissProfessionCooldown() end

assert(loadfile("UI/TaskHUD.lua"))("SagaLog", ns)
callbacks.DATABASE_READY()

local display = {
    { task = first,  index = 1 },
    { task = second, index = 2 },
}
ns.TaskHUD:Refresh(db, display, true, "", nil)
local scrollFrame
for _, object in ipairs(objects) do
    if object.kind == "ScrollFrame" then
        scrollFrame = object; break
    end
end
assert(scrollFrame, "HUD creates its own task scroll frame")
local rows = {}
for _, object in ipairs(objects) do
    if object.kind == "Frame" and object.parent == scrollFrame.scrollChild then
        table.insert(rows, object)
    end
end
assert(#rows == 2 and rows[1].dragHandle and rows[2].dragHandle, "Each task row should expose a drag handle")
assert(rows[1].dragHandle.hudIconKey == "reorder" and rows[2].dragHandle.hudIconKey == "reorder",
    "Task drag handles should use the reorder atlas icon")
rows[1].dragHandle.scripts.OnDragStart()
assert(scrollFrame.scripts.OnUpdate, "Dragging should activate HUD drop-target tracking")
scrollFrame.scripts.OnUpdate()
rows[1].dragHandle.scripts.OnDragStop()
assert(db.active[1] == second and db.active[2] == first, "Dropping on another row should reorder active tasks")
assert(ns.refreshes == 1, "A completed reorder refreshes the UI")
print("Task HUD reorder checks passed")
