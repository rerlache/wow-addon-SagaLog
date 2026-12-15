local _, ns = ...
local L = ns.L
ns:RegisterUIInitializer(function()
    local frame = CreateFrame("Frame", nil, SagaLogMainFrame)

    local histCharBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    histCharBtn:SetSize(210, 20)
    histCharBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    histCharBtn:SetText(L["CHARACTER_BTN"])

    local histCharDropdown = CreateFrame("Frame", "SagaLogHistCharDropDown", UIParent, "UIDropDownMenuTemplate")
    UIDropDownMenu_Initialize(histCharDropdown, function(self, level)
        if not SagaLogDB or not SagaLogDB.chars then return end

        local info = UIDropDownMenu_CreateInfo()
        info.isTitle = true
        info.notCheckable = true
        info.text = L["HIST_SELECT_TITLE"]
        UIDropDownMenu_AddButton(info, level)

        local charNames = {}
        for charKey in pairs(SagaLogDB.chars) do
            table.insert(charNames, charKey)
        end
        table.sort(charNames)

        local currentHistKey = ns.HistoryCharKey or ns.PlayerCharKey
        for _, charKey in ipairs(charNames) do
            local cInfo = UIDropDownMenu_CreateInfo()
            local label = ns:GetCharacterLabel(charKey, true)
            cInfo.text = (charKey == ns.PlayerCharKey) and (label .. L["YOU_TAG"]) or label
            cInfo.checked = (charKey == currentHistKey)
            cInfo.func = function()
                ns.HistoryCharKey = charKey
                ns:RefreshHistoryFrame()
            end
            UIDropDownMenu_AddButton(cInfo, level)
        end
    end, "MENU")

    histCharBtn:SetScript("OnClick", function(self)
        ToggleDropDownMenu(1, nil, histCharDropdown, self, 0, 0)
    end)

    local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    subtitle:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -28)
    subtitle:SetText(L["HIST_SUBTITLE"])

    local historySearch = ""
    local scrollFrame
    local _, searchLabel = ns:CreateSearchBox(frame, function(query)
        historySearch = query
        scrollFrame:SetVerticalScroll(0)
        ns:RefreshHistoryFrame()
    end)
    searchLabel:ClearAllPoints()
    searchLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -48)

    scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -74)
    scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -26, 54)

    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(286, 1)
    scrollFrame:SetScrollChild(scrollChild)

    local rowFrames = {}
    local function GetHistoryRowWidth()
        return math.max(286, frame:GetWidth() - 36)
    end

    frame:SetScript("OnSizeChanged", function(_, width)
        local rowWidth = math.max(286, width - 36)
        scrollChild:SetWidth(rowWidth)
        for _, row in ipairs(rowFrames) do row:SetWidth(rowWidth) end
    end)

    local clearHistoryBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    clearHistoryBtn:SetSize(150, 22)
    clearHistoryBtn:SetPoint("BOTTOM", frame, "BOTTOM", 0, 28)
    clearHistoryBtn:SetText(L["CLEAR_HIST_BTN"])

    -- Refreshes the selected character's completed-task history.
    function ns:RefreshHistoryFrame()
        if not SagaLogDB or not SagaLogDB.chars then return end

        local histKey = ns.HistoryCharKey or ns.PlayerCharKey
        ns.HistoryCharKey = histKey
        local histDB = SagaLogDB.chars[histKey]
        if not histDB or not histDB.history then return end

        histCharBtn:SetText(ns:GetCharacterLabel(histKey) .. " v")

        local rowWidth = GetHistoryRowWidth()
        scrollChild:SetWidth(rowWidth)
        for _, row in ipairs(rowFrames) do row:SetWidth(rowWidth) end

        for _, row in ipairs(rowFrames) do row:Hide() end

        local visibleTasks = {}
        for i, task in ipairs(histDB.history) do
            if ns:MatchesSearch(task.text, historySearch) then
                table.insert(visibleTasks, { task = task, index = i })
            end
        end
        for visibleIndex, entry in ipairs(visibleTasks) do
            local task, i = entry.task, entry.index
            local row = rowFrames[visibleIndex]
            if not row then
                row = CreateFrame("Frame", nil, scrollChild)
                row:SetSize(rowWidth, 20)
                row:SetPoint("TOPLEFT", 0, -(visibleIndex - 1) * 20)

                row.copyBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
                row.copyBtn:SetSize(22, 18)
                row.copyBtn:SetPoint("RIGHT", 0, 0)
                row.copyBtn:SetText("+")
                row.copyBtn:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText(L["HIST_COPY_TIP"])
                    GameTooltip:Show()
                end)
                row.copyBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

                row.btn = CreateFrame("Button", nil, row)
                row.btn:SetPoint("TOPLEFT", 0, 0)
                row.btn:SetPoint("BOTTOMRIGHT", row.copyBtn, "LEFT", -4, 0)
                row.btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

                row.label = row.btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.label:SetPoint("LEFT")
                row.label:SetPoint("RIGHT")
                row.label:SetJustifyH("LEFT")

                rowFrames[visibleIndex] = row
            end

            row.copyBtn:SetScript("OnClick", function()
                ns:CopyTaskToChar(task, ns.PlayerCharKey)
                if ns.ViewedCharKey == ns.PlayerCharKey then
                    ns:CheckAllProgress()
                    if ns.RefreshMainFrame then ns:RefreshMainFrame() end
                end
            end)

            row.btn:SetScript("OnClick", function(_, button)
                if ns.DebugLog then ns:DebugLog("History task click:", button, histKey, task.text) end
                if button == "LeftButton" then
                    ns:RestoreHistoryTask(histDB, i, histKey)
                    if ns.ViewedCharKey == histKey and ns.RefreshMainFrame then
                        ns:RefreshMainFrame()
                    end
                elseif button == "RightButton" then
                    ns:RemoveHistoryTask(histDB, i)
                end
                if ns.DebugSnapshot then ns:DebugSnapshot() end
                ns:RefreshHistoryFrame()
            end)

            local dateStr = task.completedAt and (ns.Theme.muted .. "[" .. task.completedAt .. "]|r ") or ""
            row.label:SetText(dateStr .. ns.Theme.green .. "[X]|r " .. task.text)
            row:Show()
        end

        scrollChild:SetHeight(math.max(1, #visibleTasks * 20))
        if ns.FitMainFrameForHistory then ns:FitMainFrameForHistory(#visibleTasks) end
    end

    clearHistoryBtn:SetScript("OnClick", function()
        local histKey = ns.HistoryCharKey or ns.PlayerCharKey
        local histDB = SagaLogDB.chars and SagaLogDB.chars[histKey]
        if histDB and histDB.history then
            if ns.DebugLog then ns:DebugLog("History cleared:", histKey, "count:", #histDB.history) end
            ns:ClearHistory(histDB)
            if ns.DebugSnapshot then ns:DebugSnapshot() end
            ns:RefreshHistoryFrame()
        end
    end)

    function ns:ToggleHistoryFrame()
        ns:OpenMainTab("annals")
    end

    ns:RegisterMainTab("annals", L["TAB_ANNALS"] or L["HISTORY_BTN"], frame, function()
        ns:RefreshHistoryFrame()
    end)

    SLASH_SAGALOGHISTORY1 = "/sagahistory"
    SlashCmdList["SAGALOGHISTORY"] = function()
        ns:ToggleHistoryFrame()
    end
end)
