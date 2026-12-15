local _, ns = ...
local L = ns.L

local TaskHUD = {}
ns.TaskHUD = TaskHUD

local settings = { width = 360, height = 248, pinned = false }
local settingsReady = false

local frame = CreateFrame("Frame", "SagaLogTaskHUD", UIParent, "BackdropTemplate")
frame:SetSize(settings.width, settings.height)
if settings.x and settings.y then
    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", settings.x, settings.y)
else
    frame:SetPoint("CENTER")
end
frame:SetFrameStrata("DIALOG")
frame:SetClampedToScreen(true)
frame:SetResizable(true)
frame:SetResizeBounds(300, 190, 720, 620)
frame:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = false,
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
frame:SetBackdropColor(0.025, 0.02, 0.015, 0.82)
frame:SetBackdropBorderColor(0.62, 0.48, 0.24, 0.9)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", function(self)
    if not settings.pinned then self:StartMoving() end
end)
local function SavePosition()
    local x, y = frame:GetCenter()
    if x and y then
        settings.x, settings.y = x, y
        if settingsReady then
            ns:SetHUDSetting("x", x); ns:SetHUDSetting("y", y)
        end
    end
end
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SavePosition()
end)
frame:Hide()
TaskHUD.Frame = frame
local RefreshPinButton

ns:RegisterCallback("DATABASE_READY", function()
    local saved = ns:GetHUDSettings()
    if not saved then return end
    settings = {
        width = tonumber(saved.width) or 360,
        height = tonumber(saved.height) or 248,
        pinned = saved.pinned == true,
        x = saved.x,
        y = saved.y,
    }
    settingsReady = true
    frame:SetSize(settings.width, settings.height)
    frame:ClearAllPoints()
    if type(settings.x) == "number" and type(settings.y) == "number" then
        frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", settings.x, settings.y)
    else
        frame:SetPoint("CENTER")
    end
    RefreshPinButton()
end)

local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -7)
title:SetTextColor(1, 0.82, 0.2)

local divider = frame:CreateTexture(nil, "ARTWORK")
divider:SetColorTexture(0.78, 0.62, 0.22, 0.72)
divider:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -31)
divider:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -31)
divider:SetHeight(1)

local expandButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
expandButton:SetSize(30, 20)
expandButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -5)
expandButton:SetText("[ ]")
expandButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L["EXPAND_TIP"] or "Expand SagaLog")
    GameTooltip:Show()
end)
expandButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

local closeButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
closeButton:SetSize(22, 20)
closeButton:SetPoint("RIGHT", expandButton, "LEFT", -2, 0)
closeButton:SetText("x")
closeButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Close task HUD")
    GameTooltip:Show()
end)
closeButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

local pinButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
pinButton:SetSize(34, 20)
pinButton:SetPoint("RIGHT", closeButton, "LEFT", -2, 0)
-- Draw the pin instead of relying on glyphs that may be missing from WoW fonts.
local pinHead = pinButton:CreateTexture(nil, "OVERLAY")
pinHead:SetSize(12, 4)
pinHead:SetPoint("CENTER", pinButton, "CENTER", 0, 3)
local pinBody = pinButton:CreateTexture(nil, "OVERLAY")
pinBody:SetSize(6, 4)
pinBody:SetPoint("TOP", pinHead, "BOTTOM", 0, 0)
local pinNeedle = pinButton:CreateTexture(nil, "OVERLAY")
pinNeedle:SetSize(2, 5)
pinNeedle:SetPoint("TOP", pinBody, "BOTTOM", 0, 0)
RefreshPinButton = function()
    local r, g, b = 0.65, 0.65, 0.65
    if settings.pinned then r, g, b = 1, 0.82, 0.2 end
    pinHead:SetColorTexture(r, g, b, 1)
    pinBody:SetColorTexture(r, g, b, 1)
    pinNeedle:SetColorTexture(r, g, b, 1)
    pinButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(settings.pinned and (L["HUD_UNPIN"] or "Unpin HUD")
            or (L["HUD_PIN"] or "Pin HUD here"))
        GameTooltip:Show()
    end)
end
RefreshPinButton()
pinButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
pinButton:SetScript("OnClick", function()
    settings.pinned = not settings.pinned
    if settingsReady then ns:SetHUDSetting("pinned", settings.pinned) end
    SavePosition()
    RefreshPinButton()
end)

local scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -36)
scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, 50)
local scrollChild = CreateFrame("Frame", nil, scrollFrame)
scrollChild:SetSize(310, 1)
scrollFrame:SetScrollChild(scrollChild)

local input = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
input:SetHeight(24)
input:SetAutoFocus(false)
input:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 12)

local addButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
addButton:SetSize(72, 22)
addButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 12)
addButton:SetText(L["ADD_BTN"])
input:SetPoint("RIGHT", addButton, "LEFT", -6, 0)

local rows = {}
local dragState

local function UpdateDropTarget()
    if not dragState then return end
    local _, cursorY = GetCursorPosition()
    local closest, distance
    for _, row in ipairs(rows) do
        if row:IsShown() and row.task and row.task.type ~= "auto_buff" and not row.owner then
            local _, rowY = row:GetCenter()
            if rowY then
                local delta = math.abs(cursorY / row:GetEffectiveScale() - rowY)
                if not distance or delta < distance then
                    closest, distance = row, delta
                end
            end
        end
    end
    dragState.target = closest and closest.task or nil
end

local function FinishTaskDrag(cancel)
    if not dragState then return end
    if not cancel then UpdateDropTarget() end
    local state = dragState
    dragState = nil
    scrollFrame:SetScript("OnUpdate", nil)
    for _, row in ipairs(rows) do row:SetAlpha(1) end

    if not cancel and state.target and state.target ~= state.task then
        local slots, source, target = {}, nil, nil
        for i, task in ipairs(state.db.active) do
            if task.type ~= "auto_buff" and (not state.filter or ns:TaskHasTag(task, state.filter))
                and ns:MatchesSearch(task.text, state.search) then
                table.insert(slots, i)
                if task == state.task then source = #slots end
                if task == state.target then target = #slots end
            end
        end
        if source and target then ns:ReorderActiveTasks(state.db, slots, source, target) end
    end
    ns:RefreshMainFrame()
end

frame:SetScript("OnSizeChanged", function(_, width, height)
    settings.width, settings.height = width, height
    if settingsReady then
        ns:SetHUDSetting("width", width)
        ns:SetHUDSetting("height", height)
    end
    local rowWidth = math.max(1, width - 50)
    scrollChild:SetWidth(rowWidth)
    for _, row in ipairs(rows) do row:SetWidth(rowWidth) end
end)

local resizeGrip = CreateFrame("Button", nil, frame)
resizeGrip:SetSize(16, 16)
resizeGrip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
resizeGrip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:SetText(L["HUD_RESIZE"] or "Resize HUD")
    GameTooltip:Show()
end)
resizeGrip:SetScript("OnLeave", function() GameTooltip:Hide() end)
resizeGrip:SetScript("OnMouseDown", function()
    frame:StartSizing("BOTTOMRIGHT")
end)
resizeGrip:SetScript("OnMouseUp", function()
    frame:StopMovingOrSizing()
    SavePosition()
end)

local function SubmitTask()
    ns:AddTask(input:GetText())
    input:SetText("")
    if ns.ViewedCharKey == ns.PlayerCharKey then ns:CheckAllProgress() end
    ns:RefreshMainFrame()
end

addButton:SetScript("OnClick", SubmitTask)
input:SetScript("OnEnterPressed", SubmitTask)

function TaskHUD:Show()
    frame:Show()
end

function TaskHUD:Hide()
    frame:Hide()
end

function TaskHUD:IsShown()
    return frame:IsShown()
end

function TaskHUD:GetCenter()
    return frame:GetCenter()
end

function TaskHUD:ShowAt(parent, x, y)
    frame:ClearAllPoints()
    if parent and x and y then
        frame:SetPoint("CENTER", parent, "BOTTOMLEFT", x, y)
    else
        frame:SetPoint("CENTER")
    end
    SavePosition()
    frame:Show()
end

function TaskHUD:SetButtonHandlers(onExpand, onClose)
    expandButton:SetScript("OnClick", onExpand)
    closeButton:SetScript("OnClick", onClose)
end

function TaskHUD:SetCount(openCount, totalCount)
    title:SetText(string.format("|cffffd100SagaLog (%d/%d)|r", openCount, totalCount))
end

function TaskHUD:Refresh(db, displayTasks, isOwnChar, activeSearch, activeTagFilter)
    for _, row in ipairs(rows) do row:Hide() end

    local visibleIndex = 0
    for _, entry in ipairs(displayTasks) do
        local task = entry.task
        local taskDB = entry.db or db
        local taskText = task.text
        if entry.owner then
            local playerDB = SagaLogDB.chars[ns.PlayerCharKey]
            local includeRealm = not playerDB or taskDB.realm ~= playerDB.realm
            taskText = ns:GetCharacterLabel(entry.owner, includeRealm) .. ": " .. task.text
        end

        if (not activeTagFilter or ns:TaskHasTag(task, activeTagFilter))
            and ns:MatchesSearch(taskText, activeSearch) then
            visibleIndex = visibleIndex + 1
            local row = rows[visibleIndex]
            if not row then
                row = CreateFrame("Frame", nil, scrollChild)
                row:SetSize(310, 20)
                row.dragHandle = CreateFrame("Button", nil, row)
                row.dragHandle:SetSize(18, 20)
                row.dragHandle:SetPoint("LEFT")
                row.dragHandle:RegisterForDrag("LeftButton")
                row.dragHandle.label = row.dragHandle:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                row.dragHandle.label:SetPoint("CENTER")
                row.dragHandle.label:SetText("::")
                row.dragHandle:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText(L["TASK_DRAG_TIP"])
                    GameTooltip:Show()
                end)
                row.dragHandle:SetScript("OnLeave", function() GameTooltip:Hide() end)
                row.dragHandle:SetScript("OnDragStart", function()
                    if InCombatLockdown() or not row.task or row.task.type == "auto_buff" or row.owner then return end
                    dragState = {
                        db = row.db,
                        task = row.task,
                        filter = ns.ActiveTagFilter,
                        search = row.search,
                    }
                    row:SetAlpha(0.5)
                    scrollFrame:SetScript("OnUpdate", UpdateDropTarget)
                end)
                row.dragHandle:SetScript("OnDragStop", function()
                    FinishTaskDrag(false)
                end)
                row.button = CreateFrame("Button", nil, row)
                row.button:SetPoint("TOPLEFT", row.dragHandle, "TOPRIGHT", 0, 0)
                row.button:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
                row.button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                row.button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
                row.label = row.button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.label:SetPoint("LEFT", row.dragHandle, "RIGHT", 2, 0)
                row.label:SetPoint("RIGHT", -2, 0)
                row.label:SetJustifyH("LEFT")
                rows[visibleIndex] = row
            end

            row:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, -(visibleIndex - 1) * 20)
            row.task = task
            row.db = taskDB
            row.index = entry.index
            row.owner = entry.owner or false
            row.search = activeSearch
            row.dragHandle:SetShown(task.type ~= "auto_buff" and not entry.owner)
            row.button:SetScript("OnClick", function(_, button)
                if task.type == "auto_buff" and task.buffType == "profession_cooldown" then
                    ns:DismissProfessionCooldown(taskDB, task)
                    ns:RemoveActiveTask(taskDB, entry.index)
                elseif button == "LeftButton" and task.type ~= "auto_buff" then
                    ns:SetActiveTaskDone(taskDB, entry.index)
                elseif button == "RightButton" then
                    ns:RemoveActiveTask(taskDB, entry.index)
                end
                ns:RefreshMainFrame()
            end)

            local prefix = (task.done and ns.Theme.green .. "[X]" or ns.Theme.red .. "[ ]") .. "|r "
            local color = task.done and ns.Theme.muted or ns.Theme.text
            local tags = ""
            for _, tag in ipairs(ns:GetTaskTags(task)) do
                tags = tags .. string.format(" %s[#%s]|r", ns.Theme.tag, tag)
            end
            row.label:SetText(prefix .. color .. taskText .. "|r" .. tags
                .. ns:GetTaskProgressSuffix(task, taskDB, not entry.owner and isOwnChar))
            row:Show()
        end
    end

    scrollChild:SetHeight(math.max(1, visibleIndex * 20))
end
