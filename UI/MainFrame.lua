local _, ns = ...
local L = ns.L

local isCompact = false
ns.ActiveTagFilter = nil -- nil = show all tasks regardless of tag

function ns:MatchesSearch(text, query)
    return query == "" or string.lower(text):find(query, 1, true) ~= nil
end

function ns:CreateSearchBox(parent, onChange)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ns:ApplyParchmentText(label)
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
local frame = CreateFrame("Frame", "SagaLogMainFrame", UIParent, "BackdropTemplate")
frame:SetSize(440, 460)
frame:SetPoint("CENTER")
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

local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", -4, -4)

-- Compact dungeon mode toggle button [-] / [+]
local compactBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
compactBtn:SetSize(22, 20)
compactBtn:SetPoint("RIGHT", closeBtn, "LEFT", -2, 0)
compactBtn:SetText("-")

-- Top-left addon icon and browser buttons
local appIcon = frame:CreateTexture(nil, "ARTWORK")
appIcon:SetSize(20, 20)
appIcon:SetPoint("TOPLEFT", 12, -10)
appIcon:SetTexture("Interface\\AddOns\\SagaLog\\SagaLog")

local legacyBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
legacyBtn:SetSize(52, 20)
legacyBtn:SetPoint("LEFT", appIcon, "RIGHT", 6, 0)
legacyBtn:SetText(L["LEGACY_BTN"])
legacyBtn:SetScript("OnClick", function()
    if ns.ToggleLegacyFrame then ns:ToggleLegacyFrame() end
end)

local historyBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
historyBtn:SetSize(54, 20)
historyBtn:SetPoint("LEFT", legacyBtn, "RIGHT", 4, 0)
historyBtn:SetText(L["HISTORY_BTN"])
historyBtn:SetScript("OnClick", function()
    if ns.ToggleHistoryFrame then ns:ToggleHistoryFrame() end
end)

local instancesBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
instancesBtn:SetSize(62, 20)
instancesBtn:SetPoint("LEFT", historyBtn, "RIGHT", 4, 0)
instancesBtn:SetText(L["INSTANCES_BTN"])
instancesBtn:SetScript("OnClick", function()
    if ns.ToggleInstanceFrame then ns:ToggleInstanceFrame() end
end)

-- Tag filter dropdown button
local tagFilterBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
tagFilterBtn:SetSize(74, 20)
tagFilterBtn:SetPoint("LEFT", instancesBtn, "RIGHT", 4, 0)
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
local switchCharBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
switchCharBtn:SetSize(84, 20)
switchCharBtn:SetPoint("RIGHT", compactBtn, "LEFT", -4, 0)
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
local statusBanner = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
ns:ApplyParchmentText(statusBanner, true)
statusBanner:SetPoint("TOP", 0, -34)

-- Single-line task input field
local singleInput = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
singleInput:SetSize(315, 24)
singleInput:SetPoint("TOPLEFT", 18, -52)
singleInput:SetAutoFocus(false)

local addBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
addBtn:SetSize(80, 24)
addBtn:SetPoint("LEFT", singleInput, "RIGHT", 6, 0)
addBtn:SetText(L["ADD_BTN"])

local activeSearch = ""
local scrollFrame
local _, searchLabel = ns:CreateSearchBox(frame, function(query)
    activeSearch = query
    scrollFrame:SetVerticalScroll(0)
    ns:RefreshMainFrame()
end)

-- Scrollable task list area
scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 16, -108)
scrollFrame:SetPoint("BOTTOMRIGHT", -36, 114)

local scrollChild = CreateFrame("Frame")
scrollChild:SetSize(380, 1)
scrollFrame:SetScrollChild(scrollChild)

-- Batch import / export section
local importLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ns:ApplyParchmentText(importLabel, true)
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
importBox:SetSize(400, 48)
importBox:SetPoint("BOTTOM", 0, 42)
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
    if not frame:IsShown() or not itemLink then return end
    local itemID = tonumber(itemLink:match("item:(%d+)"))
    local itemName = itemLink:match("%[(.-)%]")
    if itemID and itemName then
        if isCompact then
            compactBtn:Click()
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

-- Bottom action buttons
local importBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
importBtn:SetSize(128, 22)
importBtn:SetPoint("BOTTOMLEFT", 16, 12)
importBtn:SetText(L["IMPORT_BTN"])

local exportAllBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
exportAllBtn:SetSize(128, 22)
exportAllBtn:SetPoint("LEFT", importBtn, "RIGHT", 8, 0)
exportAllBtn:SetText(L["EXPORT_ALL_BTN"])

local archiveNowBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
archiveNowBtn:SetSize(128, 22)
archiveNowBtn:SetPoint("LEFT", exportAllBtn, "RIGHT", 8, 0)
archiveNowBtn:SetText(L["ARCHIVE_BTN"])

-- Toggles compact dungeon checklist mode
compactBtn:SetScript("OnClick", function()
    isCompact = not isCompact
    if isCompact then
        compactBtn:SetText("+")
        frame:SetHeight(260)
        statusBanner:Hide()
        singleInput:Hide()
        addBtn:Hide()
        importLabel:Hide()
        helpBtn:Hide()
        importBox:Hide()
        importBtn:Hide()
        exportAllBtn:Hide()
        archiveNowBtn:Hide()
        searchLabel:ClearAllPoints()
        searchLabel:SetPoint("TOPLEFT", 18, -40)
        scrollFrame:SetPoint("TOPLEFT", 16, -64)
        scrollFrame:SetPoint("BOTTOMRIGHT", -36, 14)
    else
        compactBtn:SetText("-")
        frame:SetHeight(460)
        statusBanner:Show()
        singleInput:Show()
        addBtn:Show()
        importLabel:Show()
        helpBtn:Show()
        importBox:Show()
        importBtn:Show()
        exportAllBtn:Show()
        archiveNowBtn:Show()
        searchLabel:ClearAllPoints()
        searchLabel:SetPoint("TOPLEFT", 18, -82)
        scrollFrame:SetPoint("TOPLEFT", 16, -108)
        scrollFrame:SetPoint("BOTTOMRIGHT", -36, 114)
    end
end)

-- Computes live "(current/target)" progress suffix for trackable tasks
local function GetTaskProgressSuffix(task, db, isOwnChar)
    if task.done then return "" end

    if task.type == "item" and isOwnChar then
        local cur = C_Item.GetItemCount(task.id, true)
        return string.format(" %s(%d/%d)|r", ns.Theme.accent, math.min(cur, task.count), task.count)
    elseif task.type == "item_name" and isOwnChar then
        local cur = C_Item.GetItemCount(task.name, true)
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
local dragState
local function UpdateWeaponAction(row)
    if InCombatLockdown() then return end
    local action = row.weaponAction
    local macro = row.task and row.isOwnChar and ns:GetBuffTaskMacro(row.task)
    local top, bottom = row:GetTop(), row:GetBottom()
    local visible = macro and row:IsVisible() and top and bottom
        and top <= scrollFrame:GetTop() and bottom >= scrollFrame:GetBottom()
    if not visible then
        if action then action:Hide() end
        return
    end
    if not action then
        -- An independent overlay avoids making the movable ledger a protected ancestor.
        action = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate,SecureHandlerStateTemplate")
        row.weaponAction = action
        action:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        action:SetAttribute("type1", "macro")
        action:SetAttribute("_onstate-combat", "if newstate == '1' then self:Hide() end")
        RegisterStateDriver(action, "combat", "[combat] 1; 0")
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
    action:SetFrameStrata(frame:GetFrameStrata())
    action:SetFrameLevel(row.btn:GetFrameLevel() + 1)
    action:ClearAllPoints()
    action:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", row.btn:GetLeft() * scale, row.btn:GetBottom() * scale)
    action:SetSize(row.btn:GetWidth() * scale, row.btn:GetHeight() * scale)
    action:SetAttribute("macrotext1", macro)
    action:Show()
end

local dropMarker = scrollChild:CreateTexture(nil, "OVERLAY")
dropMarker:SetColorTexture(1, 0.82, 0, 1)
dropMarker:SetHeight(2)
dropMarker:Hide()

local function UpdateDropTarget()
    dropMarker:Hide()
    dragState.target = nil
    if ns:GetViewedDB() ~= dragState.db or ns.ActiveTagFilter ~= dragState.filter or activeSearch ~= dragState.search
        or not scrollFrame:IsMouseOver() then return end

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
        local slots, tasks, source, target = {}, {}, nil, nil
        for i, task in ipairs(state.db.active) do
            if task.type ~= "auto_buff" and (not state.filter or ns:TaskHasTag(task, state.filter))
                and ns:MatchesSearch(task.text, state.search) then
                table.insert(slots, i)
                table.insert(tasks, task)
                if task == state.task then source = #tasks end
                if task == state.target then target = #tasks end
            end
        end
        if source and target then
            table.insert(tasks, target, table.remove(tasks, source))
            for i, slot in ipairs(slots) do state.db.active[slot] = tasks[i] end
            if ns.DebugLog then ns:DebugLog("Task reordered:", state.task.text, source, "->", target) end
        end
    end
    ns:RefreshMainFrame()
end

frame:HookScript("OnHide", function()
    FinishTaskDrag(true)
end)

function ns:RefreshMainFrame()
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
    local headerPrefix = string.format("SagaLog (%s%d|r/%d)", countColor, openCount, #db.active + #otherProfessionTasks)

    local viewedShortName = (ns.ViewedCharKey or ""):match("^([^-]+)") or "Char"
    switchCharBtn:SetText(viewedShortName .. " v")
    tagFilterBtn:SetText((ns.ActiveTagFilter and ("#" .. ns.ActiveTagFilter) or L["TAG_FILTER_ALL"]) .. " v")

    if not isOwnChar then
        local status = string.format(L["STATUS_VIEWING_ALT"], ns.ViewedCharKey)
        if ns.IsParchmentTheme then status = status:gsub("|cffffaa00", ns.Theme.accent) end
        statusBanner:SetText(headerPrefix .. " - " .. status)
    else
        local status = L["STATUS_DEFAULT"]
        if ns.IsParchmentTheme then status = status:gsub("|cff888888", ns.Theme.muted) end
        statusBanner:SetText(headerPrefix .. " | " .. status)
    end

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

    local visibleIndex = 0
    for _, entry in ipairs(displayTasks) do
        local task, i = entry.task, entry.index
        local taskDB = entry.db or db
        local taskText = task.text
        if entry.owner then
            local ownerName, ownerRealm = entry.owner:match("^([^-]+)%-(.+)$")
            local playerRealm = ns.PlayerCharKey and ns.PlayerCharKey:match("^[^-]+%-(.+)$")
            local label = ownerName and ownerRealm == playerRealm and ownerName or entry.owner
            taskText = label .. ": " .. task.text
        end
        -- Apply active #Tag filter if selected
        if (not ns.ActiveTagFilter or ns:TaskHasTag(task, ns.ActiveTagFilter))
            and ns:MatchesSearch(taskText, activeSearch) then
            visibleIndex = visibleIndex + 1
            local row = rowFrames[visibleIndex]
            if not row then
                row = CreateFrame("Frame", nil, scrollChild)
                row:SetSize(380, 20)
                row:SetScript("OnUpdate", UpdateWeaponAction)
                row:SetScript("OnHide", function(self)
                    if self.weaponAction and not InCombatLockdown() then self.weaponAction:Hide() end
                end)

                row.dragBtn = CreateFrame("Button", nil, row)
                row.dragBtn:SetSize(20, 20)
                row.dragBtn:SetPoint("LEFT", 0, 0)
                row.dragBtn:RegisterForDrag("LeftButton")
                row.dragBtn.label = row.dragBtn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                ns:ApplyParchmentText(row.dragBtn.label, true)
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
                ns:ApplyParchmentText(row.label)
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
                dragState = { db = db, task = task, filter = ns.ActiveTagFilter, search = activeSearch, sourceIndex = row.visibleIndex }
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
                    table.remove(taskDB.active, i)
                    ns:RefreshMainFrame()
                    return
                end
                if button == "LeftButton" then
                    if task.type == "auto_buff" and (task.buffType == "weapon_main" or task.buffType == "weapon_off" or task.buffType == "consumable" or task.buffType == "pet_happiness" or task.buffType == "warlock_pet") then
                        if task.buffType == "pet_happiness" or task.buffType == "warlock_pet" then
                            print(L[not isOwnChar and "PET_HAPPINESS_ALT" or InCombatLockdown() and "PET_HAPPINESS_COMBAT" or "PET_HAPPINESS_UNAVAILABLE"])
                        elseif task.buffType == "consumable" then
                            print(L[not isOwnChar and "BUFF_CONSUMABLE_ALT" or InCombatLockdown() and "BUFF_CONSUMABLE_COMBAT" or "BUFF_CONSUMABLE_UNAVAILABLE"])
                        else
                            print(L[not isOwnChar and "BUFF_WEAPON_ALT" or InCombatLockdown() and "BUFF_WEAPON_COMBAT" or "BUFF_WEAPON_UNAVAILABLE"])
                        end
                        return
                    end
                    task.done = not task.done
                elseif button == "RightButton" then
                    table.remove(db.active, i)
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
            local progressSuffix = GetTaskProgressSuffix(task, db, isOwnChar)
            row.label:SetText(prefix .. color .. taskText .. "|r" .. tagBadge .. progressSuffix)
            row:Show()
        end
    end

    scrollChild:SetHeight(math.max(1, visibleIndex * 20))
end

-- Submits single-line input task
local function SubmitSingle()
    if ns.DebugLog then ns:DebugLog("Add task input:", singleInput:GetText()) end
    ns:AddTask(singleInput:GetText())
    singleInput:SetText("")
    if ns.ViewedCharKey == ns.PlayerCharKey then
        ns:CheckAllProgress()
    end
    ns:RefreshMainFrame()
end

addBtn:SetScript("OnClick", SubmitSingle)
singleInput:SetScript("OnEnterPressed", SubmitSingle)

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
    if frame:IsShown() then frame:Hide() else frame:Show() end
    if ns.DebugLog then ns:DebugLog("Main window:", frame:IsShown() and "open" or "closed") end
end

-- Prints formatted command and syntax help in chat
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
