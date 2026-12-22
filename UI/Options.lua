local _, ns = ...
local L = ns.L

ns:RegisterUIInitializer(function()
    local pageDefinitions = {
        { kind = "general", title = "SETTINGS_GENERAL", navigation = "SETTINGS_GENERAL" },
        { kind = "reminders", title = "SETTINGS_REMINDERS", navigation = "SETTINGS_REMINDERS" },
        { kind = "companions", title = "SETTINGS_COMPANIONS", navigation = "SETTINGS_COMPANIONS" },
        { kind = "sync", title = "SYNC_OPTIONS_TITLE", navigation = "SETTINGS_WEB_SYNC" },
    }
    local optionSets, syncStates = {}, {}
    if type(StaticPopupDialogs) == "table" then
        StaticPopupDialogs.SAGALOG_RESET_CONNECTION = {
            text = L["SYNC_RESET_CONFIRM"],
            button1 = L["SYNC_CONFIRM_RESET"],
            button2 = L["SYNC_CANCEL_RESET"],
            OnAccept = function()
                for _, state in ipairs(syncStates) do state.dirty = false end
                local _, messageKey = ns:ResetSyncConnection()
                ns:Message(L[messageKey])
                ns:RefreshOptions()
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }
    end

    local function Label(parent, text, template)
        local label = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        label:SetText(text or "")
        return label
    end

    local function Section(parent, text, anchor, y)
        local label = Label(parent, text, "GameFontNormal")
        label:SetPoint("TOPLEFT", anchor or parent, anchor and "BOTTOMLEFT" or "TOPLEFT", 0, y or 0)
        label:SetTextColor(1, 0.82, 0.35)
        return label
    end

    local function Button(parent, text, width, onClick, name)
        local button = CreateFrame("Button", name, parent, "UIPanelButtonTemplate")
        button:SetSize(width or 120, 24)
        button:SetText(text)
        if onClick then button:SetScript("OnClick", onClick) end
        return button
    end

    local function Checkbox(parent, name, text, onClick)
        local control = CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate")
        control:SetSize(26, 26)
        control:SetScript("OnClick", onClick)
        local label = Label(parent, text)
        label:SetPoint("LEFT", control, "RIGHT", 4, 0)
        return control, label
    end

    local function GetItemInfoCompat(itemInfo)
        if C_Item and C_Item.GetItemInfo then
            return C_Item.GetItemInfo(itemInfo)
        end
        if _G.GetItemInfo then
            return _G.GetItemInfo(itemInfo)
        end
    end

    local function CreateScrollablePage(page)
        local scroll = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT")
        scroll:SetPoint("BOTTOMRIGHT", -28, 0)
        local content = CreateFrame("Frame", nil, scroll)
        content:SetSize(300, 600)
        scroll:SetScrollChild(content)
        scroll:SetScript("OnSizeChanged", function(_, width)
            content:SetWidth(math.max(220, width or 300))
        end)
        return content
    end

    local function BuildGeneralPage(panel, suffix)
        local title = Label(panel, "SagaLog - " .. L["SETTINGS_GENERAL"], "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 20, -16)

        local preferences = Section(panel, L["SETTINGS_PREFERENCES"], title, -24)
        local languageLabel = Label(panel, L["LANGUAGE_LABEL"])
        languageLabel:SetPoint("TOPLEFT", preferences, "BOTTOMLEFT", 0, -12)
        local languageDropdown = CreateFrame("Frame", "SagaLogLanguageDropDown" .. suffix, panel,
            "UIDropDownMenuTemplate")
        languageDropdown:SetPoint("TOPLEFT", languageLabel, "BOTTOMLEFT", -16, -4)
        UIDropDownMenu_SetWidth(languageDropdown, 180)
        local languages = {
            { value = "auto", label = L["LANGUAGE_AUTO"] },
            { value = "enUS", label = L["LANGUAGE_ENGLISH"] },
            { value = "deDE", label = L["LANGUAGE_GERMAN"] },
        }
        local function RefreshLanguageSelection()
            local selected = SagaLogDB.language or "auto"
            for _, language in ipairs(languages) do
                if language.value == selected then
                    UIDropDownMenu_SetText(languageDropdown, language.label)
                    return
                end
            end
            UIDropDownMenu_SetText(languageDropdown, L["LANGUAGE_AUTO"])
        end
        UIDropDownMenu_Initialize(languageDropdown, function(_, level)
            for _, language in ipairs(languages) do
                local choice = language
                local info = UIDropDownMenu_CreateInfo()
                info.text = choice.label
                info.checked = (SagaLogDB.language or "auto") == choice.value
                info.func = function()
                    if (SagaLogDB.language or "auto") == choice.value then return end
                    if ns:SetSetting("language", choice.value) then
                        ns:RefreshOptions()
                        ns:Message(L["LANGUAGE_RELOAD"])
                    end
                end
                UIDropDownMenu_AddButton(info, level)
            end
        end)
        local languageHint = Label(panel, L["LANGUAGE_CLIENT_HINT"], "GameFontDisableSmall")
        languageHint:SetPoint("TOPLEFT", languageDropdown, "BOTTOMLEFT", 16, -2)
        languageHint:SetPoint("RIGHT", panel, "RIGHT", -20, 0)
        languageHint:SetWordWrap(true)

        local notifications = Section(panel, L["SETTINGS_NOTIFICATIONS"], languageHint, -20)
        local toastCheck = Checkbox(panel, nil, L["COMPLETION_TOAST"], function(self)
            ns:SetCompletionToastsMuted(not self:GetChecked())
            ns:RefreshNotificationControls()
            ns:DebugSnapshot()
        end)
        toastCheck:SetPoint("TOPLEFT", notifications, "BOTTOMLEFT", 0, -8)
        local soundCheck = Checkbox(panel, nil, L["COMPLETION_SOUND"], function(self)
            ns:SetSetting("completionSoundMuted", not self:GetChecked())
            ns:RefreshNotificationControls()
            ns:DebugSnapshot()
        end)
        soundCheck:SetPoint("TOPLEFT", toastCheck, "BOTTOMLEFT", 0, -8)

        local interface = Section(panel, L["SETTINGS_INTERFACE"], soundCheck, -20)
        local minimapCheck = Checkbox(panel, nil, L["HIDE_MINIMAP_BUTTON"], function(self)
            ns:SetSetting("hideMinimapButton", not not self:GetChecked())
        end)
        minimapCheck:SetPoint("TOPLEFT", interface, "BOTTOMLEFT", 0, -8)
        local debugCheck = Checkbox(panel, "SagaLogDebugCheck" .. suffix, L["DEBUG_LOGGING"], function(self)
            ns:SetSetting("debugLogging", not not self:GetChecked())
            ns:ResetDebugState()
            if SagaLogDB.debugLogging then
                ns:DebugLog("Debug logging enabled; character:", ns.PlayerCharKey)
                ns:DebugSnapshot()
            end
        end)
        debugCheck:SetPoint("TOPLEFT", minimapCheck, "BOTTOMLEFT", 0, -8)

        panel:SetHeight(410)
        return function()
            RefreshLanguageSelection()
            debugCheck:SetChecked(SagaLogDB.debugLogging == true)
            minimapCheck:SetChecked(SagaLogDB.hideMinimapButton == true)
            toastCheck:SetChecked(not SagaLogDB.completionToastsMuted)
            soundCheck:SetChecked(not SagaLogDB.completionSoundMuted)
        end
    end

    local function BuildReminderPage(panel, suffix)
        local title = Label(panel, "SagaLog - " .. L["SETTINGS_REMINDERS"], "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 20, -16)
        local buffTitle = Section(panel, L["BUFF_OPTIONS_TITLE"], title, -24)
        local buffCheck = Checkbox(panel, nil, L["BUFF_ENABLE"], function(self)
            ns:SetSetting("autoBuffs", not not self:GetChecked())
            ns:RestartBuffTicker()
            ns:CheckBuffReminders()
            ns:DebugSnapshot()
        end)
        buffCheck:SetPoint("TOPLEFT", buffTitle, "BOTTOMLEFT", 0, -8)

        local function CreateSecondsOption(anchor, labelText, key, defaultValue, minimum, errorText, restart)
            local label = Label(panel, labelText)
            label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -14)
            local input = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
            input:SetSize(70, 24)
            input:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 4, -6)
            input:SetAutoFocus(false)
            input:SetNumeric(true)
            input:SetMaxLetters(5)
            input:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
            input:SetScript("OnEscapePressed", function(self)
                self:SetText(tostring(SagaLogDB[key] or defaultValue))
                self:ClearFocus()
            end)
            input:SetScript("OnEditFocusLost", function(self)
                local value = tonumber(self:GetText())
                if not value or value < minimum or value ~= math.floor(value) then
                    ns:Message(errorText)
                    self:SetText(tostring(SagaLogDB[key] or defaultValue))
                    return
                end
                if SagaLogDB[key] ~= value then
                    ns:SetSetting(key, value)
                    if restart then ns:RestartBuffTicker() end
                    ns:CheckBuffReminders()
                    ns:DebugSnapshot()
                end
            end)
            return input
        end

        local intervalInput = CreateSecondsOption(buffCheck, L["BUFF_INTERVAL"], "buffCheckInterval", 5, 1,
            L["BUFF_INVALID_INTERVAL"], true)
        local thresholdInput = CreateSecondsOption(intervalInput, L["BUFF_THRESHOLD"], "buffRemindSeconds", 0, 0,
            L["BUFF_INVALID_THRESHOLD"], false)
        local foodLabel = Label(panel, L["BUFF_FOOD"])
        foodLabel:SetPoint("TOPLEFT", thresholdInput, "BOTTOMLEFT", -4, -14)
        local foodDropdown = CreateFrame("Frame", "SagaLogBuffFoodDropDown" .. suffix, panel,
            "UIDropDownMenuTemplate")
        foodDropdown:SetPoint("TOPLEFT", foodLabel, "BOTTOMLEFT", -16, -4)
        UIDropDownMenu_SetWidth(foodDropdown, 190)
        local function RefreshFoodSelection()
            local id = SagaLogDB.selectedBuffFoodID
            local name = id and GetItemInfoCompat(id)
            UIDropDownMenu_SetText(foodDropdown, id and (name or ("item:" .. id)) or L["BUFF_ANY_FOOD"])
        end
        UIDropDownMenu_Initialize(foodDropdown, function(_, level)
            local function AddFoodChoice(id, text)
                local info = UIDropDownMenu_CreateInfo()
                info.text = text
                info.checked = SagaLogDB.selectedBuffFoodID == id
                info.func = function()
                    ns:SetSetting("selectedBuffFoodID", id)
                    RefreshFoodSelection()
                    if SagaLogDB.autoBuffs then ns:CheckBuffReminders() end
                    ns:DebugSnapshot()
                end
                UIDropDownMenu_AddButton(info, level)
            end
            AddFoodChoice(nil, L["BUFF_ANY_FOOD"])
            for _, food in ipairs(ns:GetBagConsumables()) do
                AddFoodChoice(food.id, string.format("%s (%d)", food.name, food.count))
            end
        end)

        local battleReady = Section(panel, L["SETTINGS_BATTLE_READINESS"], foodDropdown, -20)
        local RefreshWeaponSelections
        local weaponCheck = Checkbox(panel, nil, L["BUFF_WEAPON_ENABLE"], function(self)
            ns:SetSetting("autoWeaponBuffs", not not self:GetChecked())
            RefreshWeaponSelections()
            ns:RestartBuffTicker()
            if SagaLogDB.autoWeaponBuffs then
                ns:CheckBuffReminders()
            else
                ns:CheckWeaponBuffReminders()
            end
            ns:DebugSnapshot()
        end)
        weaponCheck:SetPoint("TOPLEFT", battleReady, "BOTTOMLEFT", 0, -8)

        local weaponSelectors = {}
        local offHandDropdown
        local consumableTitle
        RefreshWeaponSelections = function()
            for _, selector in ipairs(weaponSelectors) do
                selector.label:SetShown(SagaLogDB.autoWeaponBuffs == true)
                selector.dropdown:SetShown(SagaLogDB.autoWeaponBuffs == true)
                local key = SagaLogDB[selector.key]
                local text = L["BUFF_WEAPON_ANY"]
                if key then
                    local kind, id = key:match("^(%a+):(%d+)$")
                    if kind == "item" then
                        text = GetItemInfoCompat(tonumber(id)) or key
                    elseif kind == "spell" then
                        text = ns:GetWeaponBuffSpellLabel(tonumber(id)) or key
                    else
                        text = key
                    end
                end
                UIDropDownMenu_SetText(selector.dropdown, text)
            end
            consumableTitle:ClearAllPoints()
            if SagaLogDB.autoWeaponBuffs == true then
                consumableTitle:SetPoint("TOPLEFT", offHandDropdown, "BOTTOMLEFT", 16, -18)
            else
                consumableTitle:SetPoint("TOPLEFT", weaponCheck, "BOTTOMLEFT", 0, -18)
            end
        end

        local function CreateWeaponSelector(labelText, key, anchor, y)
            local label = Label(panel, labelText)
            label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
            local dropdown = CreateFrame("Frame", nil, panel, "UIDropDownMenuTemplate")
            dropdown:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -16, -4)
            UIDropDownMenu_SetWidth(dropdown, 180)
            table.insert(weaponSelectors, { label = label, dropdown = dropdown, key = key })
            UIDropDownMenu_Initialize(dropdown, function(_, level)
                local function AddChoice(value, text)
                    local info = UIDropDownMenu_CreateInfo()
                    info.text = text
                    info.checked = SagaLogDB[key] == value
                    info.func = function()
                        ns:SetSetting(key, value)
                        RefreshWeaponSelections()
                        ns:CheckBuffReminders()
                        ns:DebugSnapshot()
                    end
                    UIDropDownMenu_AddButton(info, level)
                end
                AddChoice(nil, L["BUFF_WEAPON_ANY"])
                local choices = ns:GetWeaponBuffChoices()
                for _, choice in ipairs(choices) do
                    AddChoice(choice.key, choice.count
                        and string.format("%s (%d)", choice.name, choice.count) or choice.name)
                end
                if #choices == 0 then
                    local info = UIDropDownMenu_CreateInfo()
                    info.text, info.disabled, info.notCheckable = L["BUFF_WEAPON_NONE"], true, true
                    UIDropDownMenu_AddButton(info, level)
                end
            end)
            return dropdown
        end

        CreateWeaponSelector(L["BUFF_MAIN_HAND"], "selectedMainHandBuff", weaponCheck, -10)
        offHandDropdown = CreateWeaponSelector(L["BUFF_OFF_HAND"], "selectedOffHandBuff", weaponCheck, -74)
        consumableTitle = Section(panel, L["BUFF_CONSUMABLES"], weaponCheck, -18)
        local consumableDropdown = CreateFrame("Frame", "SagaLogConsumableDropDown" .. suffix, panel,
            "UIDropDownMenuTemplate")
        consumableDropdown:SetPoint("TOPLEFT", consumableTitle, "BOTTOMLEFT", -16, -4)
        UIDropDownMenu_SetWidth(consumableDropdown, 190)
        local function RefreshConsumableSelection()
            local count = 0
            for _, enabled in pairs(SagaLogDB.selectedConsumableIDs or {}) do
                if enabled then count = count + 1 end
            end
            UIDropDownMenu_SetText(consumableDropdown, string.format(L["BUFF_CONSUMABLE_SELECTED"], count))
        end
        UIDropDownMenu_Initialize(consumableDropdown, function(_, level)
            local choices = ns:GetConsumableBuffChoices()
            local listed = {}
            local function AddChoice(id, text)
                local info = UIDropDownMenu_CreateInfo()
                info.text, info.isNotRadio, info.keepShownOnClick = text, true, true
                info.checked = function()
                    return SagaLogDB.selectedConsumableIDs and SagaLogDB.selectedConsumableIDs[id] == true
                end
                info.func = function()
                    ns:SetConsumableSelected(id,
                        not (SagaLogDB.selectedConsumableIDs and SagaLogDB.selectedConsumableIDs[id]))
                    RefreshConsumableSelection()
                    ns:RestartBuffTicker()
                    ns:CheckBuffReminders()
                    ns:DebugSnapshot()
                end
                UIDropDownMenu_AddButton(info, level)
            end
            for _, choice in ipairs(choices) do
                listed[choice.id] = true
                AddChoice(choice.id, string.format("%s (%d)", choice.name, choice.count))
            end
            local missing = {}
            for id, enabled in pairs(SagaLogDB.selectedConsumableIDs or {}) do
                if enabled and not listed[id] then table.insert(missing, id) end
            end
            table.sort(missing)
            for _, id in ipairs(missing) do
                AddChoice(id, string.format(L["BUFF_CONSUMABLE_MISSING"], GetItemInfoCompat(id) or ("item:" .. id)))
            end
            if #choices == 0 and #missing == 0 then
                local info = UIDropDownMenu_CreateInfo()
                info.text, info.disabled, info.notCheckable = L["BUFF_CONSUMABLE_NONE"], true, true
                UIDropDownMenu_AddButton(info, level)
            end
        end)

        panel:SetHeight(680)
        return function()
            buffCheck:SetChecked(SagaLogDB.autoBuffs == true)
            intervalInput:SetText(tostring(SagaLogDB.buffCheckInterval or 5))
            thresholdInput:SetText(tostring(SagaLogDB.buffRemindSeconds or 0))
            RefreshFoodSelection()
            weaponCheck:SetChecked(SagaLogDB.autoWeaponBuffs == true)
            RefreshWeaponSelections()
            RefreshConsumableSelection()
        end
    end

    local function BuildCompanionPage(panel)
        local title = Label(panel, "SagaLog - " .. L["SETTINGS_COMPANIONS"], "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 20, -16)
        local warlockTitle = Section(panel, L["WARLOCK_PET_OPTIONS"], title, -24)
        local hint = Label(panel, L["SETTINGS_COMPANIONS_HINT"], "GameFontDisableSmall")
        hint:SetPoint("TOPLEFT", warlockTitle, "BOTTOMLEFT", 0, -10)
        hint:SetPoint("RIGHT", panel, "RIGHT", -20, 0)
        hint:SetWordWrap(true)
        hint:SetHeight(38)
        local controls = CreateFrame("Frame", nil, panel)
        controls:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -8)
        controls:SetSize(260, 260)
        local selectors = {}

        local function RefreshWarlockSelections()
            local db = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
            for _, selector in ipairs(selectors) do
                local id = db and db.warlockDemons and db.warlockDemons[selector.key]
                local text = L["WARLOCK_PET_NONE"]
                if id then
                    text = ns:GetSpellInfoCompat(id) or ("spell:" .. id)
                    if not IsSpellKnown(id) then
                        text = string.format(L["WARLOCK_PET_UNLEARNED"], text)
                    end
                end
                UIDropDownMenu_SetText(selector.dropdown, text)
            end
        end

        local function CreateWarlockSelector(key, labelKey, y)
            local label = Label(controls, L[labelKey])
            label:SetPoint("TOPLEFT", 0, y)
            local dropdown = CreateFrame("Frame", nil, controls, "UIDropDownMenuTemplate")
            dropdown:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -16, -4)
            UIDropDownMenu_SetWidth(dropdown, 180)
            table.insert(selectors, { key = key, dropdown = dropdown })
            UIDropDownMenu_Initialize(dropdown, function(_, level)
                local db = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
                if not db then return end
                local function AddChoice(id, text)
                    local info = UIDropDownMenu_CreateInfo()
                    info.text = text
                    info.checked = (db.warlockDemons and db.warlockDemons[key]) == id
                    info.func = function()
                        ns:SetCharacterWarlockDemon(key, id)
                        RefreshWarlockSelections()
                        ns:CheckWarlockPetReminder()
                        ns:DebugSnapshot()
                    end
                    UIDropDownMenu_AddButton(info, level)
                end
                AddChoice(nil, L["WARLOCK_PET_NONE"])
                for _, choice in ipairs(ns:GetWarlockDemonChoices()) do
                    AddChoice(choice.id, choice.name)
                end
            end)
        end

        CreateWarlockSelector("solo", "WARLOCK_PET_SOLO", 0)
        CreateWarlockSelector("group", "WARLOCK_PET_GROUP", -58)
        CreateWarlockSelector("dungeon", "WARLOCK_PET_DUNGEON", -116)
        CreateWarlockSelector("raid", "WARLOCK_PET_RAID", -174)
        panel:SetHeight(360)
        return function()
            local _, class = UnitClass("player")
            controls:SetShown(class == "WARLOCK")
            hint:SetText(class == "WARLOCK" and L["SETTINGS_COMPANIONS_HINT"] or L["SETTINGS_COMPANIONS_UNAVAILABLE"])
            if class == "WARLOCK" then RefreshWarlockSelections() end
        end
    end

    local function BuildSyncPage(panel, suffix)
        local title = Label(panel, "SagaLog - " .. L["SYNC_OPTIONS_TITLE"], "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 20, -16)
        local heading = Section(panel, L["SYNC_CONNECTION_SETTINGS"], title, -24)
        local statusLabel = Label(panel, L["SYNC_CONNECTION_STATUS"])
        statusLabel:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -14)
        local status = Label(panel, "")
        status:SetPoint("TOPLEFT", statusLabel, "BOTTOMLEFT", 0, -4)
        status:SetPoint("RIGHT", panel, "RIGHT", -20, 0)
        status:SetHeight(28)
        status:SetWordWrap(true)

        local idLabel = Label(panel, L["SYNC_CONNECTION_ID"])
        idLabel:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -10)
        local input = CreateFrame("EditBox", "SagaLogSyncConnectionInput" .. suffix, panel, "InputBoxTemplate")
        input:SetSize(suffix == "Blizzard" and 420 or 180, 22)
        input:SetPoint("TOPLEFT", idLabel, "BOTTOMLEFT", 4, -6)
        input:SetAutoFocus(false)
        input:SetMaxLetters(36)
        local syncState = { dirty = false }
        syncStates[#syncStates + 1] = syncState
        local function Connect()
            local success, messageKey = ns:ConnectSync(input:GetText())
            ns:Message(L[messageKey])
            if success then syncState.dirty = false end
            ns:RefreshOptions()
        end
        input:SetScript("OnEditFocusGained", function() syncState.dirty = true end)
        input:SetScript("OnEnterPressed", function(self)
            Connect()
            self:ClearFocus()
        end)
        input:SetScript("OnEscapePressed", function(self)
            local connectionId, lockedId = ns:GetSyncConnection()
            self:SetText(connectionId or lockedId or "")
            syncState.dirty = false
            self:ClearFocus()
        end)

        local confirmation
        local buttonWidth = suffix == "Blizzard" and 120 or 92
        local connect = Button(panel, L["SYNC_CONNECT"], buttonWidth, Connect, "SagaLogSyncConnectButton" .. suffix)
        connect:SetPoint("TOPLEFT", input, "BOTTOMLEFT", -4, -8)
        local disconnect = Button(panel, L["SYNC_DISCONNECT"], buttonWidth, function()
            local _, messageKey = ns:DisconnectSync()
            ns:Message(L[messageKey])
            confirmation:Hide()
            ns:RefreshOptions()
        end, "SagaLogSyncDisconnectButton" .. suffix)
        disconnect:SetPoint("TOPLEFT", connect, "TOPRIGHT", 10, 0)
        local reset = Button(panel, L["SYNC_RESET_BUTTON"], 180, function()
            if StaticPopup_Show then
                StaticPopup_Show("SAGALOG_RESET_CONNECTION")
            else
                confirmation:Show()
            end
        end,
            "SagaLogSyncResetButton" .. suffix)
        if suffix == "Blizzard" then
            reset:SetPoint("TOPLEFT", disconnect, "TOPRIGHT", 10, 0)
        else
            reset:SetWidth(180)
            reset:SetPoint("TOPLEFT", connect, "BOTTOMLEFT", 0, -8)
        end

        confirmation = CreateFrame("Frame", "SagaLogSyncResetConfirmation" .. suffix, panel)
        confirmation:SetPoint("TOPLEFT", reset, "BOTTOMLEFT", 0, -10)
        confirmation:SetPoint("RIGHT", panel, "RIGHT", -20, 0)
        confirmation:SetHeight(64)
        confirmation:Hide()
        local confirmationText = Label(confirmation, L["SYNC_RESET_CONFIRM"], "GameFontDisableSmall")
        confirmationText:SetPoint("TOPLEFT")
        confirmationText:SetPoint("RIGHT", confirmation, "RIGHT")
        confirmationText:SetWordWrap(true)
        local confirm = Button(confirmation, L["SYNC_CONFIRM_RESET"], 140, function()
            local _, messageKey = ns:ResetSyncConnection()
            ns:Message(L[messageKey])
            syncState.dirty = false
            confirmation:Hide()
            ns:RefreshOptions()
        end, "SagaLogSyncConfirmResetButton" .. suffix)
        confirm:SetPoint("TOPLEFT", confirmationText, "BOTTOMLEFT", 0, -6)
        local cancel = Button(confirmation, L["SYNC_CANCEL_RESET"], 90, function() confirmation:Hide() end,
            "SagaLogSyncCancelResetButton" .. suffix)
        cancel:SetPoint("LEFT", confirm, "RIGHT", 8, 0)
        panel:SetHeight(380)

        return function()
            local connectionId, lockedId = ns:GetSyncConnection()
            if connectionId then
                status:SetText(string.format(L["SYNC_CONNECTED_STATUS"], connectionId))
            elseif lockedId then
                status:SetText(string.format(L["SYNC_DISCONNECTED_LOCKED_STATUS"], lockedId))
            else
                status:SetText(L["SYNC_DISCONNECTED_STATUS"])
            end
            if not syncState.dirty then input:SetText(connectionId or lockedId or "") end
            if connectionId then disconnect:Enable() else disconnect:Disable() end
            if connectionId or lockedId then reset:Enable() else reset:Disable() end
        end
    end

    local builders = {
        general = BuildGeneralPage,
        reminders = BuildReminderPage,
        companions = BuildCompanionPage,
        sync = BuildSyncPage,
    }

    local function BuildPage(page, definition, suffix)
        local content = CreateScrollablePage(page)
        page.refresh = builders[definition.kind](content, suffix)
        page.refresh()
    end

    local function MakePage(parent, definition, suffix)
        local pageName = "SagaLogOptionsPage" .. definition.kind:gsub("^%l", string.upper) .. suffix
        local page = CreateFrame("Frame", pageName, parent)
        page.definition = definition
        page:Hide()
        page:SetScript("OnShow", function(self)
            if not rawget(self, "refresh") then BuildPage(self, definition, suffix) end
            self.refresh()
        end)
        return page
    end

    local function BuildNavigatedOptions(parent, suffix, standalone)
        local title = Label(parent, "SagaLog", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -14)
        local pages, buttons = {}, {}
        local selected
        local function SelectPage(index)
            selected = index
            for pageIndex, page in ipairs(pages) do
                page:SetShown(pageIndex == index)
                if pageIndex == index and not rawget(page, "refresh") then
                    BuildPage(page, page.definition, suffix)
                end
                if pageIndex == index and page.refresh then page.refresh() end
                buttons[pageIndex]:SetAlpha(pageIndex == index and 1 or 0.7)
            end
        end
        for index, definition in ipairs(pageDefinitions) do
            local page = MakePage(parent, definition, suffix)
            page:SetPoint("TOPLEFT", standalone and 150 or 88, -42)
            page:SetPoint("BOTTOMRIGHT", -8, standalone and 40 or 8)
            pages[index] = page
            local buttonName = "SagaLogSettingsPage" .. definition.kind:gsub("^%l", string.upper) .. "Button"
            local button = Button(parent, L[definition.navigation], standalone and 125 or 68,
                function() SelectPage(index) end,
                buttonName .. suffix)
            button:SetPoint("TOPLEFT", standalone and 14 or 10, -48 - (index - 1) * 34)
            buttons[index] = button
        end
        parent.pages = pages
        parent.tabs = buttons
        parent.SelectOptionsPage = SelectPage
        SelectPage(1)
        return function()
            local page = pages[selected or 1]
            if page.refresh then page.refresh() end
        end
    end

    local function CreateOptionsPanel(suffix)
        local panel = CreateFrame("Frame", "SagaLogOptionsPanel" .. suffix, UIParent)
        panel.name = "SagaLog"
        panel:Hide()
        panel:SetScript("OnShow", function(self)
            if not rawget(self, "RefreshOptions") then
                self.RefreshOptions = BuildNavigatedOptions(self, suffix)
            end
            self.RefreshOptions()
        end)
        return panel
    end

    local settingsWindow
    local function CreateSettingsWindow()
        local frame = CreateFrame("Frame", "SagaLogSettingsWindow", UIParent, "BackdropTemplate")
        frame:Hide()
        frame:SetSize(720, 650)
        frame:SetPoint("CENTER")
        frame:SetFrameStrata("DIALOG")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", frame.StartMoving)
        frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
        frame:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        frame:SetBackdropColor(0.06, 0.07, 0.10, 0.98)
        frame.RefreshOptions = BuildNavigatedOptions(frame, "", true)
        frame.closeButton = Button(frame, L["SETTINGS_CLOSE"], 100, function() frame:Hide() end)
        frame.closeButton:SetPoint("BOTTOMRIGHT", -18, 14)
        if RegisterGameMenuEscHandler and GameMenuEscPriority then
            RegisterGameMenuEscHandler(GameMenuEscPriority.AddOn, function()
                if not frame:IsShown() then return false end
                frame:Hide()
                return true
            end)
        elseif UISpecialFrames then
            table.insert(UISpecialFrames, frame:GetName())
        end
        return frame
    end

    local blizzardPages = {}
    local blizzardGeneral = MakePage(UIParent, pageDefinitions[1], "Blizzard")
    blizzardPages[#blizzardPages + 1] = blizzardGeneral
    for index = 2, #pageDefinitions do
        blizzardPages[#blizzardPages + 1] = MakePage(UIParent, pageDefinitions[index], "Blizzard")
    end

    optionSets[#optionSets + 1] = {
        visible = function() return settingsWindow and settingsWindow:IsVisible() end,
        refresh = function()
            if settingsWindow and settingsWindow.RefreshOptions then settingsWindow.RefreshOptions() end
        end,
    }

    function ns:RefreshOptions()
        for _, optionSet in ipairs(optionSets) do
            if optionSet.visible() then optionSet.refresh() end
        end
    end

    ns:RegisterCallback("SYNC_CONNECTION_CHANGED", function() ns:RefreshOptions() end)
    local settingsTabPanel = CreateFrame("Frame", "SagaLogSettingsTabPanel", UIParent)
    ns:RegisterMainTab("settings", L["TAB_SETTINGS"], settingsTabPanel, nil, function()
        if ns.UI and ns.UI.OpenOptions then ns.UI:OpenOptions() end
    end)

    local settingsCategory
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        if Settings.RegisterCanvasLayoutSubcategory then
            settingsCategory = Settings.RegisterCanvasLayoutCategory(blizzardGeneral, "SagaLog")
            for _, page in ipairs(blizzardPages) do
                if page ~= blizzardGeneral then
                    Settings.RegisterCanvasLayoutSubcategory(settingsCategory, page, L[page.definition.title])
                end
            end
            Settings.RegisterAddOnCategory(settingsCategory)
            optionSets[#optionSets + 1] = {
                visible = function()
                    for _, page in ipairs(blizzardPages) do
                        if page:IsVisible() then return true end
                    end
                    return false
                end,
                refresh = function()
                    for _, page in ipairs(blizzardPages) do
                        if page:IsVisible() and page.refresh then page.refresh() end
                    end
                end,
            }
        else
            local fallback = CreateOptionsPanel("Blizzard")
            settingsCategory = Settings.RegisterCanvasLayoutCategory(fallback, "SagaLog")
            Settings.RegisterAddOnCategory(settingsCategory)
            optionSets[#optionSets + 1] = {
                visible = function() return fallback:IsVisible() end,
                refresh = function() if fallback.RefreshOptions then fallback.RefreshOptions() end end,
            }
        end
    end

    ns.UI = ns.UI or {}
    function ns.UI:OpenOptions()
        if InCombatLockdown() then
            ns:Message(L["SETTINGS_COMBAT"])
            return false
        end
        if not settingsWindow then
            settingsWindow = CreateSettingsWindow()
            self.optionsWindow = settingsWindow
        end
        settingsWindow:Show()
        settingsWindow.RefreshOptions()
        return true
    end

    function ns.UI:OpenGameOptions()
        if InCombatLockdown() or not settingsCategory or not Settings.OpenToCategory then return false end
        Settings.OpenToCategory(settingsCategory:GetID())
        return true
    end

    function ns.UI:ToggleOptions()
        if settingsWindow and settingsWindow:IsShown() then
            settingsWindow:Hide()
            return false
        end
        return self:OpenOptions()
    end
end)
