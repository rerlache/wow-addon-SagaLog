local addonName, ns = ...
local L = ns.L
ns:RegisterUIInitializer(function()
    local HUD_ICON_TEXTURE = ("Interface\\AddOns\\%s\\Assets\\HUDIcons"):format(addonName)
    local HUD_ICONS = {
        expand = { 1 / 1024, 130 / 1024 },
        pin = { 146 / 1024, 276 / 1024 },
        close = { 291 / 1024, 422 / 1024 },
        settings = { 437 / 1024, 568 / 1024 },
        reorder = { 582 / 1024, 713 / 1024 },
        add = { 730 / 1024, 858 / 1024 },
    }

    local function CreateHUDIconButton(parent, iconKey, width, height, template)
        local buttonTemplate = template
        if template == nil then buttonTemplate = "UIPanelButtonTemplate" end
        local iconUV = HUD_ICONS[iconKey]
        local button = CreateFrame("Button", nil, parent, buttonTemplate)
        button:SetSize(width, height)
        if buttonTemplate then button:SetText("") end
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")

        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", button, "TOPLEFT", 3, -3)
        icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
        icon:SetTexture(HUD_ICON_TEXTURE)
        icon:SetTexCoord(iconUV[1], iconUV[2], 0, 1)
        button.hudIcon, button.hudIconKey = icon, iconKey
        return button, icon
    end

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

    local expandButton = CreateHUDIconButton(frame, "expand", 24, 24)
    expandButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -3)
    expandButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["EXPAND_TIP"] or "Expand SagaLog")
        GameTooltip:Show()
    end)
    expandButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local closeButton = CreateHUDIconButton(frame, "close", 24, 24)
    closeButton:SetPoint("RIGHT", expandButton, "LEFT", -2, 0)
    closeButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["HUD_CLOSE"])
        GameTooltip:Show()
    end)
    closeButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local pinButton, pinIcon = CreateHUDIconButton(frame, "pin", 24, 24)
    pinButton:SetPoint("RIGHT", closeButton, "LEFT", -2, 0)
    local settingsButton = CreateHUDIconButton(frame, "settings", 24, 24)
    settingsButton:SetPoint("RIGHT", pinButton, "LEFT", -2, 0)
    settingsButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["HUD_OPEN_OPTIONS"])
        GameTooltip:Show()
    end)
    settingsButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

    RefreshPinButton = function()
        local r, g, b = 0.68, 0.68, 0.68
        if settings.pinned then r, g, b = 1, 0.82, 0.2 end
        pinIcon:SetVertexColor(r, g, b)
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

    local addButton = CreateHUDIconButton(frame, "add", 26, 26)
    addButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 12)
    addButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["HUD_ADD_TASK"])
        GameTooltip:Show()
    end)
    addButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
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

    function TaskHUD:SetButtonHandlers(onExpand, onClose, onSettings)
        expandButton:SetScript("OnClick", onExpand)
        closeButton:SetScript("OnClick", onClose)
        settingsButton:SetScript("OnClick", onSettings)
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
                    row.dragHandle = CreateHUDIconButton(row, "reorder", 20, 20, false)
                    row.dragHandle:SetPoint("LEFT")
                    row.dragHandle:RegisterForDrag("LeftButton")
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
end)
