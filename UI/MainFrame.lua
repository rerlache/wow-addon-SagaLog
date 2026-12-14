local _, ns = ...
local L = ns.L

local frame = CreateFrame("Frame", "SagaLogMainFrame", UIParent, "BackdropTemplate")
frame:SetSize(380, 460)
frame:SetPoint("CENTER")
frame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 }
})
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", -4, -4)

local appIcon = frame:CreateTexture(nil, "ARTWORK")
appIcon:SetSize(20, 20)
appIcon:SetPoint("TOPLEFT", 12, -10)
appIcon:SetTexture("Interface\\AddOns\\SagaLog\\SagaLog")

local legacyBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
legacyBtn:SetSize(56, 20)
legacyBtn:SetPoint("LEFT", appIcon, "RIGHT", 6, 0)
legacyBtn:SetText(L["LEGACY_BTN"])
legacyBtn:SetScript("OnClick", function()
    if ns.ToggleLegacyFrame then ns:ToggleLegacyFrame() end
end)

local historyBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
historyBtn:SetSize(58, 20)
historyBtn:SetPoint("LEFT", legacyBtn, "RIGHT", 4, 0)
historyBtn:SetText(L["HISTORY_BTN"])
historyBtn:SetScript("OnClick", function()
    if ns.ToggleHistoryFrame then ns:ToggleHistoryFrame() end
end)

local instancesBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
instancesBtn:SetSize(64, 20)
instancesBtn:SetPoint("LEFT", historyBtn, "RIGHT", 4, 0)
instancesBtn:SetText(L["INSTANCES_BTN"])
instancesBtn:SetScript("OnClick", function()
    if ns.ToggleInstanceFrame then ns:ToggleInstanceFrame() end
end)

local switchCharBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
switchCharBtn:SetSize(95, 20)
switchCharBtn:SetPoint("RIGHT", closeBtn, "LEFT", -2, 0)
switchCharBtn:SetText(L["CHARACTER_BTN"])

local viewDropdown = CreateFrame("Frame", "SagaLogViewCharDropDown", UIParent, "UIDropDownMenuTemplate")
UIDropDownMenu_Initialize(viewDropdown, function(self, level)
    if not SagaLogDB.chars then return end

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
        cInfo.text = (charKey == ns.PlayerCharKey) and (charKey .. L["YOU_TAG"]) or charKey
        cInfo.checked = (charKey == ns.ViewedCharKey)
        cInfo.func = function()
            ns.ViewedCharKey = charKey
            ns:RefreshMainFrame()
            if ns.RefreshHistoryFrame then ns:RefreshHistoryFrame() end
        end
        UIDropDownMenu_AddButton(cInfo, level)
    end
end, "MENU")

switchCharBtn:SetScript("OnClick", function(self)
    ToggleDropDownMenu(1, nil, viewDropdown, self, 0, 0)
end)

local statusBanner = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
statusBanner:SetPoint("TOP", 0, -34)

local singleInput = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
singleInput:SetSize(255, 24)
singleInput:SetPoint("TOPLEFT", 18, -52)
singleInput:SetAutoFocus(false)

local addBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
addBtn:SetSize(80, 24)
addBtn:SetPoint("LEFT", singleInput, "RIGHT", 6, 0)
addBtn:SetText(L["ADD_BTN"])

local scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 16, -84)
scrollFrame:SetPoint("BOTTOMRIGHT", -36, 114)

local scrollChild = CreateFrame("Frame")
scrollChild:SetSize(320, 1)
scrollFrame:SetScrollChild(scrollChild)

local importLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
importLabel:SetPoint("BOTTOMLEFT", 18, 93)
importLabel:SetText(L["IMPORT_LABEL"])

local helpBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
helpBtn:SetSize(20, 18)
helpBtn:SetPoint("BOTTOMRIGHT", -16, 91)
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

local importBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
importBox:SetSize(340, 48)
importBox:SetPoint("BOTTOM", 0, 42)
importBox:SetMultiLine(true)
importBox:SetAutoFocus(false)

local function PutTextForCopy(text)
    importBox:SetText(text)
    importBox:SetFocus()
    importBox:HighlightText()
end

local sendDropdown = CreateFrame("Frame", "SagaLogSendCharDropDown", UIParent, "UIDropDownMenuTemplate")
local taskToTransfer = nil

UIDropDownMenu_Initialize(sendDropdown, function(self, level)
    if not taskToTransfer or not SagaLogDB.chars then return end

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
            charInfo.text = charKey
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

local importBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
importBtn:SetSize(108, 22)
importBtn:SetPoint("BOTTOMLEFT", 16, 12)
importBtn:SetText(L["IMPORT_BTN"])

local exportAllBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
exportAllBtn:SetSize(108, 22)
exportAllBtn:SetPoint("LEFT", importBtn, "RIGHT", 8, 0)
exportAllBtn:SetText(L["EXPORT_ALL_BTN"])

local archiveNowBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
archiveNowBtn:SetSize(108, 22)
archiveNowBtn:SetPoint("LEFT", exportAllBtn, "RIGHT", 8, 0)
archiveNowBtn:SetText(L["ARCHIVE_BTN"])

local rowFrames = {}
function ns:RefreshMainFrame()
    local db = ns:GetViewedDB()
    if not db or not db.active then return end

    local viewedShortName = (ns.ViewedCharKey or ""):match("^([^-]+)") or "Char"
    switchCharBtn:SetText(viewedShortName .. " v")

    if ns.ViewedCharKey ~= ns.PlayerCharKey then
        statusBanner:SetText(string.format(L["STATUS_VIEWING_ALT"], ns.ViewedCharKey))
    else
        statusBanner:SetText(L["STATUS_DEFAULT"])
    end

    for _, row in ipairs(rowFrames) do row:Hide() end

    for i, task in ipairs(db.active) do
        local row = rowFrames[i]
        if not row then
            row = CreateFrame("Frame", nil, scrollChild)
            row:SetSize(320, 20)
            row:SetPoint("TOPLEFT", 0, -(i - 1) * 20)

            row.sendBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            row.sendBtn:SetSize(22, 18)
            row.sendBtn:SetPoint("RIGHT", 0, 0)
            row.sendBtn:SetText(">")

            row.btn = CreateFrame("Button", nil, row)
            row.btn:SetPoint("TOPLEFT", 0, 0)
            row.btn:SetPoint("BOTTOMRIGHT", row.sendBtn, "LEFT", -4, 0)
            row.btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

            row.label = row.btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.label:SetPoint("LEFT")
            row.label:SetPoint("RIGHT")
            row.label:SetJustifyH("LEFT")

            rowFrames[i] = row
        end

        row.sendBtn:SetScript("OnClick", function(self)
            taskToTransfer = task
            ToggleDropDownMenu(1, nil, sendDropdown, self, 0, 0)
        end)

        row.btn:SetScript("OnClick", function(_, button)
            if button == "LeftButton" then
                task.done = not task.done
            elseif button == "RightButton" then
                table.remove(db.active, i)
            end
            ns:RefreshMainFrame()
        end)

        local prefix = task.done and "|cff00ff00[X]|r " or "|cffff5555[ ]|r "
        local color = task.done and "|cff888888" or "|cffffffff"
        row.label:SetText(prefix .. color .. task.text .. "|r")
        row:Show()
    end

    scrollChild:SetHeight(math.max(1, #db.active * 20))
end

local function SubmitSingle()
    ns:AddTask(singleInput:GetText())
    singleInput:SetText("")
    if ns.ViewedCharKey == ns.PlayerCharKey then
        ns:CheckAllProgress()
    end
    ns:RefreshMainFrame()
end

addBtn:SetScript("OnClick", SubmitSingle)
singleInput:SetScript("OnEnterPressed", SubmitSingle)

importBtn:SetScript("OnClick", function()
    for line in importBox:GetText():gmatch("[^\r\n;]+") do
        ns:AddTask(line)
    end
    importBox:SetText("")
    if ns.ViewedCharKey == ns.PlayerCharKey then
        ns:CheckAllProgress()
    end
    ns:RefreshMainFrame()
end)

exportAllBtn:SetScript("OnClick", function()
    local db = ns:GetViewedDB()
    if not db then return end
        local lines = {}
        for _, task in ipairs(db.active) do
            table.insert(lines, ns:SerializeTask(task))
    end
    PutTextForCopy(table.concat(lines, "\n"))
end)

archiveNowBtn:SetScript("OnClick", function()
    ns:ArchiveCompletedTasks(ns.ViewedCharKey)
    ns:RefreshMainFrame()
    if ns.RefreshHistoryFrame then
        ns:RefreshHistoryFrame()
    end
end)

function ns:ToggleMainFrame()
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

function ns:PrintChatHelp()
    print(L["CHAT_HELP_HEADER"])
    print(L["CHAT_HELP_CMD_1"])
    print(L["CHAT_HELP_CMD_2"])
    print(L["CHAT_HELP_CMD_3"])
    print(L["CHAT_HELP_CMD_4"])
    print(L["CHAT_HELP_CMD_5"])
    print(L["CHAT_HELP_SYNTAX"])
    print(L["CHAT_HELP_IMPORT"])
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