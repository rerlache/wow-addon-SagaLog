local addonName, ns = ...
local L = ns.L
ns:RegisterUIInitializer(function()
    local isCompact = false
    local switchingWindows = false
    local historyAutoSizing = false
    local historyAutoSized = false
    local historyManualSize = false
    local restoringMainFrameSize = false
    local activeTab = "saga"
    local MAIN_MIN_WIDTH, MAIN_MIN_HEIGHT = 360, 400
    local MAIN_MAX_WIDTH, MAIN_MAX_HEIGHT = 800, 800
    local SIDE_TAB_SIZE, SIDE_TAB_SPACING = 46, 3
    ns.ActiveTagFilter = nil -- nil = show all tasks regardless of tag

    function ns:MatchesSearch(text, query)
        return query == "" or string.lower(text):find(query, 1, true) ~= nil
    end

    function ns:CreateSearchBox(parent, onChange)
        local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("TOPLEFT", 18, -82)
        label:SetText(L["SEARCH_LABEL"])

        local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
        box:SetSize(220, 20)
        box:SetPoint("LEFT", label, "RIGHT", 8, 0)
        box:SetAutoFocus(false)
        box:SetScript("OnTextChanged", function(self)
            if ns.DebugLog then ns:DebugLog("Search:", parent:GetName() or "window", self:GetText()) end
            onChange(string.lower(self:GetText()))
        end)
        box:SetScript("OnEscapePressed", function(self)
            self:SetText("")
            self:ClearFocus()
        end)
        box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        return box, label
    end

    -- Create main movable ledger window
    local frame = CreateFrame("Frame", "SagaLogMainFrame", UIParent, "PortraitFrameTemplate")
    frame:SetSize(MAIN_MIN_WIDTH, 420)
    frame:SetPoint("CENTER")
    frame:SetResizable(true)
    frame:SetResizeBounds(MAIN_MIN_WIDTH, MAIN_MIN_HEIGHT, MAIN_MAX_WIDTH, MAIN_MAX_HEIGHT)
    ns:StyleWindow(frame, "SagaLog")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)

    local function SaveMainFramePosition()
        local x, y = frame:GetCenter()
        if x and y and SagaLogDB then
            ns:SetMainFramePosition(x, y)
        end
    end

    local function SaveMainFrameSize()
        if SagaLogDB then
            ns:SetMainFrameSize(frame:GetWidth(), frame:GetHeight())
        end
    end

    local function SetMainFrameSize(width, height)
        restoringMainFrameSize = true
        frame:SetSize(math.min(MAIN_MAX_WIDTH, math.max(MAIN_MIN_WIDTH, width)),
            math.min(MAIN_MAX_HEIGHT, math.max(MAIN_MIN_HEIGHT, height)))
        restoringMainFrameSize = false
    end

    local function RestoreMainFramePosition()
        local position = SagaLogDB.mainFramePosition
        if type(position) == "table" and type(position.x) == "number" and type(position.y) == "number" then
            frame:ClearAllPoints()
            frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", position.x, position.y)
        end
        local size = SagaLogDB.mainFrameSize
        if type(size) == "table" and type(size.width) == "number" and type(size.height) == "number" then
            SetMainFrameSize(size.width, size.height)
        end
    end

    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveMainFramePosition()
    end)

    local taskHud = ns.TaskHUD

    -- Minimize control sits below, rather than in, the title bar.
    local compactBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    compactBtn:SetSize(24, 24)
    compactBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", 72, -36)
    compactBtn:SetText("−")
    compactBtn:SetNormalFontObject("GameFontNormalLarge")
    compactBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["MINIMIZE_TIP"] or "Minimize SagaLog")
        GameTooltip:Show()
    end)
    compactBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local sideTabContainer = CreateFrame("Frame", nil, frame)
    sideTabContainer:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, -52)
    sideTabContainer:SetSize(SIDE_TAB_SIZE, 5 * SIDE_TAB_SIZE + 4 * SIDE_TAB_SPACING)

    local mainTabs = {}
    local tabOrder = 0
    local mainReady = false
    local mainStateReady = false
    local ApplyModeLayout
    local switchCharBtn, statusBanner, deedLabel, singleInput, addBtn, searchEditBox, searchLabel, scrollFrame, tagFilterBtn, sagaPanel
    local importLabel, helpBtn, importBox, importBtn, exportAllBtn, archiveNowBtn
    local function SetCompactFrameStyle(compact)
        local art = {
            frame.PortraitContainer, frame.PortraitFrame, frame.TopRightCorner, frame.TopLeftCorner,
            frame.TopBorder, frame.TopTileStreaks, frame.BotLeftCorner, frame.BotRightCorner,
            frame.BottomBorder, frame.LeftBorder, frame.RightBorder,
        }
        for _, region in pairs(art) do
            if region then
                if compact then region:Hide() else region:Show() end
            end
        end

        if frame.Bg then
            if compact then
                frame.Bg:SetColorTexture(0.015, 0.015, 0.015, 0.68)
            else
                frame.Bg:SetColorTexture(30 / 255, 23 / 255, 18 / 255, 0.96)
            end
        end
        if frame.TitleText then
            frame.TitleText:SetShown(not compact)
        end
    end

    local function RefreshTabSelection()
        for _, tab in ipairs(mainTabs) do
            tab.panel:SetShown(not isCompact and tab.id == activeTab)
            if tab.button then
                local selected = tab.id == activeTab
                if selected then
                    tab.button:SetBackdropBorderColor(1, 0.82, 0.25, 1)
                    tab.button.icon:SetVertexColor(1, 1, 1)
                else
                    tab.button:SetBackdropBorderColor(0.35, 0.31, 0.24, 1)
                    tab.button.icon:SetVertexColor(0.72, 0.72, 0.72)
                end
            end
        end

        if isCompact then
            taskHud:Show()
            frame:Hide()
            if ns.RefreshMainFrame then ns:RefreshMainFrame() end
            return
        end

        if not mainStateReady then
            switchingWindows = true
            frame:Hide()
            taskHud:Hide()
            switchingWindows = false
            return
        end

        if activeTab ~= "annals" then
            if historyAutoSized then
                local size = SagaLogDB.mainFrameSize
                if type(size) == "table" and type(size.width) == "number" and type(size.height) == "number" then
                    SetMainFrameSize(size.width, size.height)
                end
                historyAutoSized = false
            end
            historyManualSize = false
        end

        taskHud:Hide()
        if not frame:IsShown() then frame:Show() end
        local showSaga = activeTab == "saga"
        sagaPanel:SetShown(showSaga)
        statusBanner:SetShown(showSaga)
        local showTaskInput = showSaga
        deedLabel:SetShown(showTaskInput)
        singleInput:SetShown(showTaskInput)
        addBtn:SetShown(showTaskInput)
        tagFilterBtn:SetShown(showSaga)
        searchEditBox:SetShown(showSaga)
        searchLabel:SetShown(showSaga)
        scrollFrame:SetShown(showSaga)
        importLabel:SetShown(showSaga)
        helpBtn:SetShown(showSaga)
        importBox:SetShown(showSaga)
        importBtn:SetShown(showSaga)
        exportAllBtn:SetShown(showSaga)
        archiveNowBtn:SetShown(showSaga)
        switchCharBtn:Show()
        sideTabContainer:Show()
        compactBtn:Show()
        frame.CloseButton:Show()

        if activeTab == "saga" then
            if ns.RefreshMainFrame then ns:RefreshMainFrame() end
        else
            local selected
            for _, tab in ipairs(mainTabs) do
                if tab.id == activeTab then
                    selected = tab; break
                end
            end
            if selected and selected.refresh then selected.refresh() end
        end
    end

    function ns:RegisterMainTab(id, label, panel, refresh)
        tabOrder = tabOrder + 1
        panel:SetParent(frame)
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -62)
        panel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 34)
        panel:Hide()

        local button = CreateFrame("Button", nil, sideTabContainer, "BackdropTemplate")
        button:SetSize(SIDE_TAB_SIZE, SIDE_TAB_SIZE)
        button:SetPoint("TOPLEFT", sideTabContainer, "TOPLEFT", 0, -(tabOrder - 1) * (SIDE_TAB_SIZE + SIDE_TAB_SPACING))
        button:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = false,
            edgeSize = 10,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        button:SetBackdropColor(0.04, 0.035, 0.025, 0.96)
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetPoint("TOPLEFT", 4, -4)
        button.icon:SetPoint("BOTTOMRIGHT", -4, 4)
        local icons = {
            saga = ("Interface\\AddOns\\%s\\SagaLog"):format(addonName),
            annals = "Interface\\Icons\\INV_Misc_Book_09",
            trials = "Interface\\Icons\\INV_Misc_Key_14",
            legacy = "Interface\\Icons\\Achievement_General",
            settings = "Interface\\Icons\\INV_Misc_Gear_01",
        }
        button.icon:SetTexture(icons[id])
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(label)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        button:SetScript("OnClick", function() ns:SelectMainTab(id) end)
        table.insert(mainTabs, { id = id, panel = panel, button = button, refresh = refresh })
        if mainReady then RefreshTabSelection() end
    end

    function ns:SelectMainTab(id)
        if isCompact and id ~= "saga" then
            isCompact = false
        end
        activeTab = id
        if not isCompact then
            ns:SetWindowState("main", true)
        end
        if ApplyModeLayout then ApplyModeLayout() else RefreshTabSelection() end
    end

    function ns:OpenMainTab(id)
        isCompact = false
        activeTab = id
        ns:SetWindowState("main", true)
        if ApplyModeLayout then ApplyModeLayout() else RefreshTabSelection() end
    end

    function ns:FitMainFrameForHistory(visibleTaskCount)
        if activeTab ~= "annals" or historyManualSize then return end
        local height = math.min(MAIN_MAX_HEIGHT, math.max(MAIN_MIN_HEIGHT, 128 + visibleTaskCount * 20))
        if math.abs(frame:GetHeight() - height) < 1 then return end
        historyAutoSizing = true
        historyAutoSized = true
        frame:SetHeight(height)
        historyAutoSizing = false
    end

    sagaPanel = CreateFrame("Frame", nil, frame)
    ns:RegisterMainTab("saga", L["TAB_SAGA"] or "Saga", sagaPanel, function() ns:RefreshMainFrame() end)

    -- Tag filter dropdown button
    tagFilterBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    tagFilterBtn:SetSize(74, 20)
    tagFilterBtn:SetPoint("TOPRIGHT", sagaPanel, "TOPRIGHT", -6, -72)
    tagFilterBtn:SetText(L["TAG_FILTER_ALL"] .. " v")

    local tagDropdown = CreateFrame("Frame", "SagaLogTagDropDown", UIParent, "UIDropDownMenuTemplate")
    local function OtherProfessionTasks()
        local entries, keys = {}, {}
        for key in pairs(SagaLogDB.chars or {}) do
            if key ~= ns.ViewedCharKey then table.insert(keys, key) end
        end
        table.sort(keys)
        for _, key in ipairs(keys) do
            local ownerDB = SagaLogDB.chars[key]
            for i, task in ipairs(ownerDB.active or {}) do
                if task.type == "auto_buff" and task.buffType == "profession_cooldown" then
                    table.insert(entries, { task = task, index = i, db = ownerDB, owner = key })
                end
            end
        end
        return entries
    end

    UIDropDownMenu_Initialize(tagDropdown, function(self, level)
        local db = ns:GetViewedDB()
        if not db or not db.active then return end

        local info = UIDropDownMenu_CreateInfo()
        info.isTitle = true
        info.notCheckable = true
        info.text = L["TAG_FILTER_TITLE"]
        UIDropDownMenu_AddButton(info, level)

        -- Option to reset filter and show all tasks
        local allInfo = UIDropDownMenu_CreateInfo()
        allInfo.text = L["TAG_FILTER_ALL"]
        allInfo.checked = (ns.ActiveTagFilter == nil)
        allInfo.func = function()
            ns.ActiveTagFilter = nil
            ns:RefreshMainFrame()
        end
        UIDropDownMenu_AddButton(allInfo, level)

        -- Collect all unique #Tags present in the active list
        local seenTags, tagList = {}, {}
        for _, task in ipairs(db.active) do
            for _, tag in ipairs(ns:GetTaskTags(task)) do
                if not seenTags[tag] then
                    seenTags[tag] = true
                    table.insert(tagList, tag)
                end
            end
            for _, entry in ipairs(OtherProfessionTasks()) do
                for _, tag in ipairs(ns:GetTaskTags(entry.task)) do
                    if not seenTags[tag] then
                        seenTags[tag] = true
                        table.insert(tagList, tag)
                    end
                end
            end
        end
        table.sort(tagList)

        for _, tag in ipairs(tagList) do
            local tInfo = UIDropDownMenu_CreateInfo()
            tInfo.text = "#" .. tag
            tInfo.checked = (ns.ActiveTagFilter == tag)
            tInfo.func = function()
                ns.ActiveTagFilter = tag
                ns:RefreshMainFrame()
            end
            UIDropDownMenu_AddButton(tInfo, level)
        end
    end, "MENU")

    tagFilterBtn:SetScript("OnClick", function(self)
        ToggleDropDownMenu(1, nil, tagDropdown, self, 0, 0)
    end)

    -- Character switcher dropdown button
    switchCharBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    switchCharBtn:SetSize(210, 20)
    switchCharBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -16, -36)
    switchCharBtn:SetText(L["CHARACTER_BTN"])

    local viewDropdown = CreateFrame("Frame", "SagaLogViewCharDropDown", UIParent, "UIDropDownMenuTemplate")
    UIDropDownMenu_Initialize(viewDropdown, function(self, level)
        if not SagaLogDB or not SagaLogDB.chars then return end

        local info = UIDropDownMenu_CreateInfo()
        info.isTitle = true
        info.notCheckable = true
        info.text = L["SWITCH_CHAR_TITLE"]
        UIDropDownMenu_AddButton(info, level)

        local charNames = {}
        for charKey in pairs(SagaLogDB.chars) do
            table.insert(charNames, charKey)
        end
        table.sort(charNames)

        for _, charKey in ipairs(charNames) do
            local cInfo = UIDropDownMenu_CreateInfo()
            local label = ns:GetCharacterLabel(charKey, true)
            cInfo.text = (charKey == ns.PlayerCharKey) and (label .. L["YOU_TAG"]) or label
            cInfo.checked = (charKey == ns.ViewedCharKey)
            cInfo.func = function()
                ns.ViewedCharKey = charKey
                ns.ActiveTagFilter = nil
                ns:RefreshMainFrame()
                if ns.RefreshHistoryFrame then ns:RefreshHistoryFrame() end
            end
            UIDropDownMenu_AddButton(cInfo, level)
        end
    end, "MENU")

    switchCharBtn:SetScript("OnClick", function(self)
        ToggleDropDownMenu(1, nil, viewDropdown, self, 0, 0)
    end)

    -- Status bar displaying open task counter and current mode
    statusBanner = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusBanner:SetPoint("TOPLEFT", sagaPanel, "TOPLEFT", 8, -4)
    statusBanner:SetWidth(316)
    statusBanner:SetHeight(22)
    statusBanner:SetJustifyH("LEFT")
    statusBanner:SetWordWrap(false)

    deedLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    deedLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -108)
    deedLabel:SetText(L["DEED_LABEL"] or "Task:")

    -- Single-line task input field
    singleInput = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    singleInput:SetHeight(24)
    singleInput:SetAutoFocus(false)

    addBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    addBtn:SetSize(80, 24)
    addBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -16, -106)
    addBtn:SetText(L["ADD_BTN"])
    singleInput:SetPoint("TOPLEFT", deedLabel, "TOPRIGHT", 8, 2)
    singleInput:SetPoint("RIGHT", addBtn, "LEFT", -6, 0)

    local activeSearch = ""
    scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    searchEditBox, searchLabel = ns:CreateSearchBox(sagaPanel, function(query)
        activeSearch = query
        scrollFrame:SetVerticalScroll(0)
        ns:RefreshMainFrame()
    end)
    searchLabel:ClearAllPoints()
    searchLabel:SetPoint("TOPLEFT", sagaPanel, "TOPLEFT", 8, -78)
    searchEditBox:SetParent(sagaPanel)
    searchEditBox:SetWidth(136)

    -- Scrollable task list area
    scrollFrame:SetParent(sagaPanel)
    scrollFrame:SetPoint("TOPLEFT", sagaPanel, "TOPLEFT", 6, -106)
    scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -36, 118)

    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(286, 1)
    scrollFrame:SetScrollChild(scrollChild)

    -- Batch import / export section
    importLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    importLabel:SetPoint("BOTTOMLEFT", 18, 98)
    importLabel:SetText(L["IMPORT_LABEL"])

    helpBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    helpBtn:SetSize(20, 18)
    helpBtn:SetPoint("BOTTOMRIGHT", -16, 96)
    helpBtn:SetText("?")
    helpBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["HELP_TITLE"], 1, 0.82, 0)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["HELP_1"], 1, 1, 1)
        GameTooltip:AddLine(L["HELP_2"], 1, 1, 1)
        GameTooltip:AddLine(L["HELP_3"], 1, 1, 1)
        GameTooltip:AddLine(L["HELP_4"], 1, 1, 1)
        GameTooltip:AddLine(L["HELP_5"], 1, 1, 1)
        GameTooltip:AddLine(L["HELP_6"], 1, 1, 1)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["HELP_SMART_HEADER"], 0.4, 0.8, 1)
        GameTooltip:AddLine(L["HELP_SMART_1"], 1, 1, 1)
        GameTooltip:AddLine(L["HELP_SMART_2"], 1, 1, 1)
        GameTooltip:Show()
    end)
    helpBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    importBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    importBox:SetSize(320, 48)
    importBox:SetPoint("BOTTOM", 0, 44)
    importBox:SetMultiLine(true)
    importBox:SetAutoFocus(false)

    -- Populates the export box and highlights text for quick Ctrl+C
    local function PutTextForCopy(text)
        importBox:SetText(text)
        importBox:SetFocus()
        importBox:HighlightText()
    end

    -- Intercepts Shift-Click on items while SagaLog is open
    hooksecurefunc("HandleModifiedItemClick", function(itemLink)
        if (not frame:IsShown() and not taskHud:IsShown()) or not itemLink then return end
        local itemID = tonumber(itemLink:match("item:(%d+)"))
        local itemName = itemLink:match("%[(.-)%]")
        if itemID and itemName then
            if isCompact then
                isCompact = false
                ApplyModeLayout()
            end
            singleInput:SetText(string.format("item:%d:1:%s", itemID, itemName))
            singleInput:SetFocus()
            singleInput:HighlightText()
        end
    end)

    -- Cross-character task transfer dropdown menu
    local sendDropdown = CreateFrame("Frame", "SagaLogSendCharDropDown", UIParent, "UIDropDownMenuTemplate")
    local taskToTransfer = nil

    UIDropDownMenu_Initialize(sendDropdown, function(self, level)
        if not taskToTransfer or not SagaLogDB or not SagaLogDB.chars then return end

        local info = UIDropDownMenu_CreateInfo()
        info.isTitle = true
        info.notCheckable = true
        info.text = L["COPY_TASK_TITLE"]
        UIDropDownMenu_AddButton(info, level)

        local charNames = {}
        for charKey in pairs(SagaLogDB.chars) do
            if charKey ~= ns.ViewedCharKey then
                table.insert(charNames, charKey)
            end
        end
        table.sort(charNames)

        if #charNames == 0 then
            local emptyInfo = UIDropDownMenu_CreateInfo()
            emptyInfo.notCheckable = true
            emptyInfo.disabled = true
            emptyInfo.text = L["NO_ALTS"]
            UIDropDownMenu_AddButton(emptyInfo, level)
        else
            for _, charKey in ipairs(charNames) do
                local charInfo = UIDropDownMenu_CreateInfo()
                charInfo.notCheckable = true
                charInfo.text = ns:GetCharacterLabel(charKey, true)
                charInfo.func = function()
                    ns:CopyTaskToChar(taskToTransfer, charKey)
                end
                UIDropDownMenu_AddButton(charInfo, level)
            end
        end

        local copyInfo = UIDropDownMenu_CreateInfo()
        copyInfo.notCheckable = true
        copyInfo.text = L["COPY_AS_TEXT"]
        copyInfo.func = function()
            PutTextForCopy(ns:SerializeTask(taskToTransfer))
        end
        UIDropDownMenu_AddButton(copyInfo, level)
    end, "MENU")

    -- Bottom action buttons
    importBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    importBtn:SetSize(96, 22)
    importBtn:SetPoint("BOTTOMLEFT", 16, 14)
    importBtn:SetText(L["IMPORT_BTN"])

    exportAllBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    exportAllBtn:SetSize(96, 22)
    exportAllBtn:SetPoint("LEFT", importBtn, "RIGHT", 4, 0)
    exportAllBtn:SetText(L["EXPORT_ALL_BTN"])

    archiveNowBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    archiveNowBtn:SetSize(96, 22)
    archiveNowBtn:SetPoint("LEFT", exportAllBtn, "RIGHT", 4, 0)
    archiveNowBtn:SetText(L["ARCHIVE_BTN"])

    local resizeGrip = CreateFrame("Button", nil, frame)
    resizeGrip:SetSize(16, 16)
    resizeGrip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
    resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resizeGrip:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:SetText(L["MAINFRAME_RESIZE"] or L["HUD_RESIZE"] or "Resize window")
        GameTooltip:Show()
    end)
    resizeGrip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    resizeGrip:SetScript("OnMouseDown", function()
        historyManualSize = activeTab == "annals"
        frame:StartSizing("BOTTOMRIGHT")
    end)
    resizeGrip:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        SaveMainFramePosition()
        SaveMainFrameSize()
    end)

    -- Switches the existing task controls between the main window and transparent HUD.
    ApplyModeLayout = function()
        SetCompactFrameStyle(false)
        if isCompact then
            activeTab = "saga"
        end
        RefreshTabSelection()
    end

    function ns:ShowMainFrame()
        switchingWindows = true
        ns:SetWindowState("main", true)
        isCompact = false
        taskHud:Hide()
        ApplyModeLayout()
        switchingWindows = false
    end

    function ns:ShowTaskHUD()
        if frame:IsShown() then SaveMainFramePosition() end
        switchingWindows = true
        ns:SetWindowState("hud", true)
        isCompact = true
        taskHud:Show()
        frame:Hide()
        ApplyModeLayout()
        switchingWindows = false
    end

    function ns:ShowLastWindow()
        if SagaLogDB.windowMode == "hud" then
            ns:ShowTaskHUD()
        else
            ns:ShowMainFrame()
        end
    end

    function ns:HideMainWindows()
        switchingWindows = true
        ns:SetWindowState(nil, false)
        frame:Hide()
        taskHud:Hide()
        switchingWindows = false
    end

    function ns:RestoreMainWindowState()
        RestoreMainFramePosition()
        if SagaLogDB.windowVisible == false then
            ns:HideMainWindows()
        else
            ns:ShowLastWindow()
        end
    end

    compactBtn:SetScript("OnClick", function() ns:ShowTaskHUD() end)
    taskHud:SetButtonHandlers(function() ns:ShowMainFrame() end, function() ns:HideMainWindows() end, function()
        if ns.UI and ns.UI.OpenOptions and ns.UI:OpenOptions() then return end
        ns:OpenMainTab("settings")
    end)

    local function SubmitSingle(input)
        input = input or singleInput
        if ns.DebugLog then ns:DebugLog("Add task input:", input:GetText()) end
        ns:AddTask(input:GetText())
        input:SetText("")
        if ns.ViewedCharKey == ns.PlayerCharKey then ns:CheckAllProgress() end
        ns:RefreshMainFrame()
    end

    addBtn:SetScript("OnClick", function() SubmitSingle(singleInput) end)
    singleInput:SetScript("OnEnterPressed", SubmitSingle)

    -- Computes live "(current/target)" progress suffix for trackable tasks
    function ns:GetTaskProgressSuffix(task, db, isOwnChar)
        if task.done then return "" end

        if task.type == "item" and isOwnChar then
            local cur = ns:GetItemCountCompat(task.id, true)
            return string.format(" %s(%d/%d)|r", ns.Theme.accent, math.min(cur, task.count), task.count)
        elseif task.type == "item_name" and isOwnChar then
            local cur = ns:GetItemCountCompat(task.name, true)
            return string.format(" %s(%d/%d)|r", ns.Theme.accent, math.min(cur, task.count), task.count)
        elseif task.type == "prof" then
            local cur = isOwnChar and ns:GetProfessionSkill(task.prof) or (db.skills and db.skills[task.prof] or 0)
            if cur > 0 then
                return string.format(" %s(%d/%d)|r", ns.Theme.accent, math.min(cur, task.rank), task.rank)
            end
        elseif task.type == "level" then
            local cur = isOwnChar and UnitLevel("player") or (db.level or 0)
            if cur > 0 then
                return string.format(" %s(%d/%d)|r", ns.Theme.accent, math.min(cur, task.level), task.level)
            end
        end
        return ""
    end

    -- Rebuilds the visible task list, applies #Tag filters, and updates counters
    local rowFrames = {}
    frame:SetScript("OnSizeChanged", function(_, width)
        statusBanner:SetWidth(math.max(200, width - 44))
        importBox:SetWidth(math.max(200, width - 40))
        local rowWidth = math.max(286, width - 74)
        scrollChild:SetWidth(rowWidth)
        for _, row in ipairs(rowFrames) do row:SetWidth(rowWidth) end
        if not historyAutoSizing and not restoringMainFrameSize and not InCombatLockdown() then
            historyAutoSized = false
            SaveMainFrameSize()
        end
    end)

    local dragState
    local pendingMainRefresh = false
    local pendingSecureRefresh = false
    local function UpdateWeaponAction(row)
        if InCombatLockdown() then
            if row.weaponAction or (row.task and row.task.type == "auto_buff") then
                pendingSecureRefresh = true
            end
            return
        end
        local action = row.weaponAction
        local macro = row.task and row.isOwnChar and ns:GetBuffTaskMacro(row.task)
        local top, bottom = row:GetTop(), row:GetBottom()
        local visible = macro and row:IsVisible() and top and bottom
            and top <= scrollFrame:GetTop() and bottom >= scrollFrame:GetBottom()
        if not visible then
            if action and action:IsShown() then
                ns:DebugLog("Secure reminder hide:", row.task and row.task.buffType or "unknown",
                    "not visible or no macro")
                action:Hide()
                ns:DebugLog("Secure reminder hidden")
            end
            return
        end
        if not action then
            -- An independent overlay avoids making the movable ledger a protected ancestor.
            ns:DebugLog("Secure reminder CreateFrame begin:", row.task.buffType, row.task.text)
            action = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate,SecureHandlerStateTemplate")
            row.weaponAction = action
            ns:DebugLog("Secure reminder CreateFrame complete")
            action:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            ns:DebugLog("Secure reminder RegisterForClicks complete")
            action:SetAttribute("type1", "macro")
            ns:DebugLog("Secure reminder type attribute complete")
            action:SetAttribute("_onstate-combat", "if newstate == '1' then self:Hide() end")
            ns:DebugLog("Secure reminder combat handler attribute complete")
            RegisterStateDriver(action, "combat", "[combat] 1; 0")
            ns:DebugLog("Secure reminder RegisterStateDriver complete")
            action:SetScript("PreClick", function(_, button)
                if ns.DebugLog then ns:DebugLog("Secure reminder click:", button, row.task.text) end
                if button == "LeftButton" and row.task.buffType == "pet_happiness" and row.task.petSpellID == 6991 and not InCombatLockdown() then
                    OpenAllBags()
                end
            end)
            action:SetScript("PostClick", function(_, button)
                if button == "RightButton" then row.clickTask(button) end
            end)
            action:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(L[row.task.buffType == "warlock_pet" and "PET_ACTION_TIP"
                or row.task.buffType == "pet_happiness" and (row.task.petSpellID == 6991 and "PET_HAPPINESS_TIP" or "PET_ACTION_TIP")
                or row.task.buffType == "consumable" and "BUFF_CONSUMABLE_APPLY_TIP" or "BUFF_WEAPON_APPLY_TIP"])
                GameTooltip:Show()
            end)
            action:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        local scale = row.btn:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local firstPlacement = not action.sagaLogPlacementInitialized
        if firstPlacement then ns:DebugLog("Secure reminder placement begin") end
        action:SetFrameStrata(frame:GetFrameStrata())
        action:SetFrameLevel(row.btn:GetFrameLevel() + 1)
        action:ClearAllPoints()
        action:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", row.btn:GetLeft() * scale, row.btn:GetBottom() * scale)
        action:SetSize(row.btn:GetWidth() * scale, row.btn:GetHeight() * scale)
        if firstPlacement then
            action.sagaLogPlacementInitialized = true
            ns:DebugLog("Secure reminder placement complete")
        end
        if action.sagaLogMacro ~= macro then
            ns:DebugLog("Secure reminder macro attribute begin; length:", #macro)
            action:SetAttribute("macrotext1", macro)
            action.sagaLogMacro = macro
            ns:DebugLog("Secure reminder macro attribute complete")
        end
        if not action:IsShown() then
            ns:DebugLog("Secure reminder Show begin")
            action:Show()
            ns:DebugLog("Secure reminder Show complete")
        end
    end

    local dropMarker = scrollChild:CreateTexture(nil, "OVERLAY")
    dropMarker:SetColorTexture(1, 0.82, 0, 1)
    dropMarker:SetHeight(2)
    dropMarker:Hide()

    local function UpdateDropTarget()
        dropMarker:Hide()
        dragState.target = nil
        if ns:GetViewedDB() ~= dragState.db or ns.ActiveTagFilter ~= dragState.filter or activeSearch ~= dragState.search
            or not scrollFrame:IsMouseOver() then
            return
        end

        local _, cursorY = GetCursorPosition()
        local closest, distance
        for _, row in ipairs(rowFrames) do
            if row:IsShown() and row.task and row.task.type ~= "auto_buff" then
                local _, rowY = row:GetCenter()
                if rowY then
                    local delta = math.abs(cursorY / row:GetEffectiveScale() - rowY)
                    if not distance or delta < distance then
                        closest, distance = row, delta
                    end
                end
            end
        end
        if closest then
            dragState.target = closest.task
            dropMarker:ClearAllPoints()
            if closest.visibleIndex < dragState.sourceIndex then
                dropMarker:SetPoint("TOPLEFT", closest, "TOPLEFT")
                dropMarker:SetPoint("TOPRIGHT", closest, "TOPRIGHT")
            else
                dropMarker:SetPoint("BOTTOMLEFT", closest, "BOTTOMLEFT")
                dropMarker:SetPoint("BOTTOMRIGHT", closest, "BOTTOMRIGHT")
            end
            dropMarker:Show()
        end
    end

    local function FinishTaskDrag(cancel)
        if not dragState then return end
        if not cancel then UpdateDropTarget() end
        local state = dragState
        dragState = nil
        scrollFrame:SetScript("OnUpdate", nil)
        dropMarker:Hide()

        if not cancel and state.target and state.target ~= state.task then
            -- Reorder visible tasks in their existing slots, leaving filtered-out tasks in place.
            local slots, source, target = {}, nil, nil
            for i, task in ipairs(state.db.active) do
                if task.type ~= "auto_buff" and (not state.filter or ns:TaskHasTag(task, state.filter))
                    and ns:MatchesSearch(task.text, state.search) then
                    table.insert(slots, i)
                    if task == state.task then source = #slots end
                    if task == state.target then target = #slots end
                end
            end
            if source and target and ns:ReorderActiveTasks(state.db, slots, source, target) then
                if ns.DebugLog then ns:DebugLog("Task reordered:", state.task.text, source, "->", target) end
            end
        end
        ns:RefreshMainFrame()
    end

    frame:HookScript("OnHide", function()
        FinishTaskDrag(true)
        if not switchingWindows and SagaLogDB then
            ns:SetWindowState(nil, false)
        end
    end)

    function ns:RefreshMainFrame()
        -- Row recycling could invalidate the independent secure overlays in combat.
        if InCombatLockdown() then
            pendingMainRefresh = true
            pendingSecureRefresh = true
            return
        end
        pendingMainRefresh = false
        if ns.DebugSnapshot then ns:DebugSnapshot() end
        local db = ns:GetViewedDB()
        if not db or not db.active then return end
        local isOwnChar = (ns.ViewedCharKey == ns.PlayerCharKey)
        local otherProfessionTasks = OtherProfessionTasks()

        -- Count open tasks across the active scroll
        local openCount = 0
        for _, t in ipairs(db.active) do
            if not t.done then openCount = openCount + 1 end
        end
        for _, entry in ipairs(otherProfessionTasks) do
            if not entry.task.done then openCount = openCount + 1 end
        end

        local countColor = (openCount == 0) and ns.Theme.green or ns.Theme.accent
        local headerPrefix = string.format("SagaLog (%s%d|r/%d)", countColor, openCount,
            #db.active + #otherProfessionTasks)
        taskHud:SetCount(openCount, #db.active + #otherProfessionTasks)

        switchCharBtn:SetText(ns:GetCharacterLabel(ns.ViewedCharKey) .. " v")
        tagFilterBtn:SetText((ns.ActiveTagFilter and ("#" .. ns.ActiveTagFilter) or L["TAG_FILTER_ALL"]) .. " v")

        statusBanner:SetText(headerPrefix .. " | " .. L["STATUS_DEFAULT"])

        for _, row in ipairs(rowFrames) do row:Hide() end

        -- Keep reminder rows above the user's saved order without changing database indices.
        local displayTasks = {}
        for i, task in ipairs(db.active) do
            if task.type == "auto_buff" then
                table.insert(displayTasks, { task = task, index = i })
            end
        end
        for _, entry in ipairs(otherProfessionTasks) do table.insert(displayTasks, entry) end
        for i, task in ipairs(db.active) do
            if task.type ~= "auto_buff" then
                table.insert(displayTasks, { task = task, index = i })
            end
        end

        taskHud:Refresh(db, displayTasks, isOwnChar, activeSearch, ns.ActiveTagFilter)

        local visibleIndex = 0
        for _, entry in ipairs(displayTasks) do
            local task, i = entry.task, entry.index
            local taskDB = entry.db or db
            local taskText = task.text
            if entry.owner then
                local playerDB = SagaLogDB.chars[ns.PlayerCharKey]
                local includeRealm = not playerDB or taskDB.realm ~= playerDB.realm
                local label = ns:GetCharacterLabel(entry.owner, includeRealm)
                taskText = label .. ": " .. task.text
            end
            -- Apply active #Tag filter if selected
            if (not ns.ActiveTagFilter or ns:TaskHasTag(task, ns.ActiveTagFilter))
                and ns:MatchesSearch(taskText, activeSearch) then
                visibleIndex = visibleIndex + 1
                local row = rowFrames[visibleIndex]
                if not row then
                    row = CreateFrame("Frame", nil, scrollChild)
                    row:SetSize(286, 20)
                    row:SetScript("OnUpdate", UpdateWeaponAction)
                    row:SetScript("OnHide", function(self)
                        if self.weaponAction then
                            if InCombatLockdown() then
                                pendingSecureRefresh = true
                            else
                                self.weaponAction:Hide()
                            end
                        end
                    end)

                    row.dragBtn = CreateFrame("Button", nil, row)
                    row.dragBtn:SetSize(20, 20)
                    row.dragBtn:SetPoint("LEFT", 0, 0)
                    row.dragBtn:RegisterForDrag("LeftButton")
                    row.dragBtn.label = row.dragBtn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                    row.dragBtn.label:SetPoint("CENTER")
                    row.dragBtn.label:SetText("::")
                    row.dragBtn:SetScript("OnEnter", function(self)
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:SetText(row.task.type == "auto_buff" and L["TASK_PINNED_TIP"] or L["TASK_DRAG_TIP"])
                        GameTooltip:Show()
                    end)
                    row.dragBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

                    row.sendBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
                    row.sendBtn:SetSize(22, 18)
                    row.sendBtn:SetPoint("RIGHT", 0, 0)
                    row.sendBtn:SetText(">")

                    row.btn = CreateFrame("Button", nil, row)
                    row.btn:SetPoint("TOPLEFT", row.dragBtn, "TOPRIGHT", 0, 0)
                    row.btn:SetPoint("BOTTOMRIGHT", row.sendBtn, "LEFT", -4, 0)
                    row.btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

                    row.label = row.btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    row.label:SetPoint("LEFT")
                    row.label:SetPoint("RIGHT")
                    row.label:SetJustifyH("LEFT")

                    rowFrames[visibleIndex] = row
                end

                row.task = task
                row.isOwnChar = isOwnChar
                row.visibleIndex = visibleIndex
                row:SetPoint("TOPLEFT", 0, -(visibleIndex - 1) * 20)
                row:SetAlpha(dragState and dragState.task == task and 0.5 or 1)

                local pinned = task.type == "auto_buff"
                row.dragBtn.label:SetText(pinned and "*" or "::")
                row.dragBtn:SetScript("OnDragStart", not pinned and function()
                    dragState = {
                        db = db,
                        task = task,
                        filter = ns.ActiveTagFilter,
                        search = activeSearch,
                        sourceIndex = row
                            .visibleIndex
                    }
                    GameTooltip:Hide()
                    row:SetAlpha(0.5)
                    scrollFrame:SetScript("OnUpdate", UpdateDropTarget)
                end or nil)
                row.dragBtn:SetScript("OnDragStop", function()
                    FinishTaskDrag(false)
                end)

                row.sendBtn:SetShown(task.buffType ~= "profession_cooldown")
                row.sendBtn:SetScript("OnClick", function(self)
                    taskToTransfer = task
                    ToggleDropDownMenu(1, nil, sendDropdown, self, 0, 0)
                end)

                row.clickTask = function(button)
                    if ns.DebugLog then ns:DebugLog("Task click:", button, entry.owner or ns.ViewedCharKey, task.text) end
                    if task.type == "auto_buff" and task.buffType == "profession_cooldown" then
                        ns:DismissProfessionCooldown(taskDB, task)
                        ns:RemoveActiveTask(taskDB, i)
                        ns:RefreshMainFrame()
                        return
                    end
                    if button == "LeftButton" then
                        if task.type == "auto_buff" and (task.buffType == "weapon_main" or task.buffType == "weapon_off" or task.buffType == "consumable" or task.buffType == "pet_happiness" or task.buffType == "warlock_pet") then
                            if task.buffType == "pet_happiness" or task.buffType == "warlock_pet" then
                                ns:Message(L
                                    [not isOwnChar and "PET_HAPPINESS_ALT" or InCombatLockdown() and "PET_HAPPINESS_COMBAT" or "PET_HAPPINESS_UNAVAILABLE"])
                            elseif task.buffType == "consumable" then
                                ns:Message(L
                                    [not isOwnChar and "BUFF_CONSUMABLE_ALT" or InCombatLockdown() and "BUFF_CONSUMABLE_COMBAT" or "BUFF_CONSUMABLE_UNAVAILABLE"])
                            else
                                ns:Message(L
                                    [not isOwnChar and "BUFF_WEAPON_ALT" or InCombatLockdown() and "BUFF_WEAPON_COMBAT" or "BUFF_WEAPON_UNAVAILABLE"])
                            end
                            return
                        end
                        ns:SetActiveTaskDone(db, i)
                    elseif button == "RightButton" then
                        ns:RemoveActiveTask(db, i)
                    end
                    ns:RefreshMainFrame()
                end
                row.btn:SetScript("OnClick", function(_, button)
                    row.clickTask(button)
                end)

                local prefix = (task.done and ns.Theme.green .. "[X]" or ns.Theme.red .. "[ ]") .. "|r "
                local color = task.done and ns.Theme.muted or ns.Theme.text
                local tagBadge = ""
                for _, tag in ipairs(ns:GetTaskTags(task)) do
                    tagBadge = tagBadge .. string.format(" %s[#%s]|r", ns.Theme.tag, tag)
                end
                local progressSuffix = ns:GetTaskProgressSuffix(task, db, isOwnChar)
                row.label:SetText(prefix .. color .. taskText .. "|r" .. tagBadge .. progressSuffix)
                row:Show()
            end
        end

        scrollChild:SetHeight(math.max(1, visibleIndex * 20))
    end

    ns:RegisterCallback("REMINDERS_CHANGED", function()
        ns:RefreshMainFrame()
    end)

    ns:RegisterCallback("REFRESH_MAIN_FRAME", function()
        ns:RefreshMainFrame()
    end)

    ns:RegisterCallback("COMBAT_ENDED", function()
        if InCombatLockdown() then return end
        if pendingMainRefresh then ns:RefreshMainFrame() end
        if pendingSecureRefresh then
            pendingSecureRefresh = false
            for _, row in ipairs(rowFrames) do UpdateWeaponAction(row) end
        end
    end)

    mainReady = true
    RefreshTabSelection()

    ns:RegisterCallback("DATABASE_READY", function()
        mainStateReady = true
        ns:RestoreMainWindowState()
        if ns.RefreshMainFrame then ns:RefreshMainFrame() end
    end)

    -- Submits single-line input task
    -- Imports multiple tasks separated by newlines or semicolons
    importBtn:SetScript("OnClick", function()
        if ns.DebugLog then ns:DebugLog("Import tasks for:", ns.ViewedCharKey) end
        for line in importBox:GetText():gmatch("[^\r\n;]+") do
            ns:AddTask(line)
        end
        importBox:SetText("")
        if ns.ViewedCharKey == ns.PlayerCharKey then
            ns:CheckAllProgress()
        end
        ns:RefreshMainFrame()
    end)

    -- Exports all active tasks into the bottom box for copying
    exportAllBtn:SetScript("OnClick", function()
        local db = ns:GetViewedDB()
        if not db then return end
        if ns.DebugLog then ns:DebugLog("Export tasks for:", ns.ViewedCharKey, "count:", #db.active) end
        local lines = {}
        for _, task in ipairs(db.active) do
            table.insert(lines, ns:SerializeTask(task))
        end
        PutTextForCopy(table.concat(lines, "\n"))
    end)

    -- Archives completed tasks into history immediately
    archiveNowBtn:SetScript("OnClick", function()
        ns:ArchiveCompletedTasks(ns.ViewedCharKey)
        ns:RefreshMainFrame()
        if ns.RefreshHistoryFrame then ns:RefreshHistoryFrame() end
    end)

    function ns:ToggleMainFrame()
        if taskHud:IsShown() or frame:IsShown() then
            ns:HideMainWindows()
        else
            ns:ShowLastWindow()
        end
        if ns.DebugLog then ns:DebugLog("Main window:", SagaLogDB.windowVisible and SagaLogDB.windowMode or "closed") end
    end

    -- Prints formatted command and syntax help in chat
    function ns:PrintChatHelp()
        ns:Message(L["CHAT_HELP_HEADER"])
        ns:Message(L["CHAT_HELP_CMD_1"])
        ns:Message(L["CHAT_HELP_CMD_2"])
        ns:Message(L["CHAT_HELP_CMD_3"])
        ns:Message(L["CHAT_HELP_CMD_4"])
        ns:Message(L["CHAT_HELP_CMD_5"])
        ns:Message(L["CHAT_HELP_SYNTAX"])
        ns:Message(L["CHAT_HELP_IMPORT"])
    end

    SLASH_SAGALOG1 = "/sagalog"
    SLASH_SAGALOG2 = "/todo"
    SlashCmdList["SAGALOG"] = function(msg)
        local cmd = string.lower((msg or ""):match("^%s*(.-)%s*$"))
        if cmd == "?" or cmd == "help" or cmd == "hilfe" then
            ns:PrintChatHelp()
        else
            ns:ToggleMainFrame()
        end
    end
end)
