local _, ns = ...
local L = ns.L

local frame = CreateFrame("Frame", "SagaLogHistoryFrame", UIParent, "BackdropTemplate")
frame:SetSize(410, 430)
frame:SetPoint("CENTER", -395, 0)
frame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 }
})
ns:ApplyWindowTheme(frame)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:Hide()

local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
ns:ApplyParchmentText(title)
title:SetPoint("TOPLEFT", 16, -12)
title:SetText(L["HIST_TITLE"])

local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", -4, -4)

local histCharBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
histCharBtn:SetSize(120, 20)
histCharBtn:SetPoint("RIGHT", closeBtn, "LEFT", -2, 0)
histCharBtn:SetText(L["CHARACTER_BTN"])

local histCharDropdown = CreateFrame("Frame", "SagaLogHistCharDropDown", UIParent, "UIDropDownMenuTemplate")
UIDropDownMenu_Initialize(histCharDropdown, function(self, level)
    if not SagaLogDB.chars then return end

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
        cInfo.text = (charKey == ns.PlayerCharKey) and (charKey .. L["YOU_TAG"]) or charKey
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
ns:ApplyParchmentText(subtitle, true)
subtitle:SetPoint("TOP", 0, -34)
subtitle:SetText(L["HIST_SUBTITLE"])

local historySearch = ""
local scrollFrame
local _, searchLabel = ns:CreateSearchBox(frame, function(query)
    historySearch = query
    scrollFrame:SetVerticalScroll(0)
    ns:RefreshHistoryFrame()
end)
searchLabel:ClearAllPoints()
searchLabel:SetPoint("TOPLEFT", 18, -57)

scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 16, -82)
scrollFrame:SetPoint("BOTTOMRIGHT", -36, 42)

local scrollChild = CreateFrame("Frame")
scrollChild:SetSize(350, 1)
scrollFrame:SetScrollChild(scrollChild)

local clearHistoryBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
clearHistoryBtn:SetSize(150, 22)
clearHistoryBtn:SetPoint("BOTTOM", 0, 12)
clearHistoryBtn:SetText(L["CLEAR_HIST_BTN"])

local rowFrames = {}
-- Refreshes the selected character's completed-task history.
function ns:RefreshHistoryFrame()
    if not SagaLogDB.chars then return end

    local histKey = ns.HistoryCharKey or ns.PlayerCharKey
    ns.HistoryCharKey = histKey
    local histDB = SagaLogDB.chars[histKey]
    if not histDB or not histDB.history then return end

    local shortName = histKey:match("^([^-]+)") or "Char"
    histCharBtn:SetText(shortName .. " v")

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
            row:SetSize(350, 20)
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
            ns:ApplyParchmentText(row.label)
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
                task.done = false
                task.completedAt = nil
                ns:AddActiveTask(histDB, task, histKey)
                table.remove(histDB.history, i)
                if ns.ViewedCharKey == histKey and ns.RefreshMainFrame then
                    ns:RefreshMainFrame()
                end
            elseif button == "RightButton" then
                table.remove(histDB.history, i)
            end
            if ns.DebugSnapshot then ns:DebugSnapshot() end
            ns:RefreshHistoryFrame()
        end)

        local dateStr = task.completedAt and (ns.Theme.muted .. "[" .. task.completedAt .. "]|r ") or ""
        row.label:SetText(dateStr .. ns.Theme.green .. "[X]|r " .. task.text)
        row:Show()
    end

    scrollChild:SetHeight(math.max(1, #visibleTasks * 20))
end

clearHistoryBtn:SetScript("OnClick", function()
    local histKey = ns.HistoryCharKey or ns.PlayerCharKey
    local histDB = SagaLogDB.chars and SagaLogDB.chars[histKey]
    if histDB and histDB.history then
        if ns.DebugLog then ns:DebugLog("History cleared:", histKey, "count:", #histDB.history) end
        wipe(histDB.history)
        if ns.DebugSnapshot then ns:DebugSnapshot() end
        ns:RefreshHistoryFrame()
    end
end)

function ns:ToggleHistoryFrame()
    if frame:IsShown() then
        frame:Hide()
    else
        ns:RefreshHistoryFrame()
        frame:Show()
    end
    if ns.DebugLog then ns:DebugLog("History window:", frame:IsShown() and "open" or "closed") end
end

SLASH_SAGALOGHISTORY1 = "/sagahistory"
SlashCmdList["SAGALOGHISTORY"] = function()
    ns:ToggleHistoryFrame()
end