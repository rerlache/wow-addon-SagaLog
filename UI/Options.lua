local _, ns = ...
local L = ns.L
ns:RegisterUIInitializer(function()
    local function GetItemInfoCompat(itemInfo)
        if C_Item and C_Item.GetItemInfo then
            return C_Item.GetItemInfo(itemInfo)
        end
        if _G.GetItemInfo then
            return _G.GetItemInfo(itemInfo)
        end
    end

    -- The main tab and Blizzard Settings need separate frames; each builds controls on first show.
    local function BuildOptionsPanel(categoryPanel, suffix)
        local scroll = CreateFrame("ScrollFrame", nil, categoryPanel, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT")
        scroll:SetPoint("BOTTOMRIGHT", -28, 0)
        local panel = CreateFrame("Frame", nil, scroll)
        panel:SetSize(300, 600)
        scroll:SetScrollChild(panel)
        scroll:SetScript("OnSizeChanged", function(_, width) panel:SetWidth(math.max(1, width)) end)

        local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -16)
        title:SetText("SagaLog")

        local debugCheck = CreateFrame("CheckButton", "SagaLogDebugCheck" .. suffix, panel, "UICheckButtonTemplate")
        debugCheck:SetPoint("LEFT", title, "RIGHT", 45, 0)
        local debugLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        debugLabel:SetPoint("LEFT", debugCheck, "RIGHT", 2, 0)
        debugLabel:SetText(L["DEBUG_LOGGING"])
        debugCheck:SetScript("OnClick", function(self)
            ns:SetSetting("debugLogging", not not self:GetChecked())
            ns:ResetDebugState()
            if SagaLogDB.debugLogging then
                ns:DebugLog("Debug logging enabled; character:", ns.PlayerCharKey)
                ns:DebugSnapshot()
            end
        end)

        local languageLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        languageLabel:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
        languageLabel:SetText(L["LANGUAGE_LABEL"])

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

        local languageHint = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        languageHint:SetPoint("TOPLEFT", languageDropdown, "BOTTOMLEFT", 16, -2)
        languageHint:SetPoint("RIGHT", panel, "RIGHT", -20, 0)
        languageHint:SetJustifyH("LEFT")
        languageHint:SetWordWrap(true)
        languageHint:SetText(L["LANGUAGE_CLIENT_HINT"])

        local toastCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        toastCheck:SetPoint("TOPLEFT", languageHint, "BOTTOMLEFT", 0, -12)
        toastCheck:SetScript("OnClick", function(self)
            ns:SetCompletionToastsMuted(not self:GetChecked())
            ns:RefreshNotificationControls()
            ns:DebugSnapshot()
        end)

        local toastLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        toastLabel:SetPoint("LEFT", toastCheck, "RIGHT", 2, 0)
        toastLabel:SetText(L["COMPLETION_TOAST"])

        local soundCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        soundCheck:SetPoint("TOPLEFT", toastCheck, "BOTTOMLEFT", 0, -8)
        soundCheck:SetScript("OnClick", function(self)
            ns:SetSetting("completionSoundMuted", not self:GetChecked())
            ns:RefreshNotificationControls()
            ns:DebugSnapshot()
        end)

        local soundLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        soundLabel:SetPoint("LEFT", soundCheck, "RIGHT", 2, 0)
        soundLabel:SetText(L["COMPLETION_SOUND"])

        local minimapCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        minimapCheck:SetPoint("TOPLEFT", soundCheck, "BOTTOMLEFT", 0, -8)
        minimapCheck:SetScript("OnClick", function(self)
            ns:SetSetting("hideMinimapButton", not not self:GetChecked())
        end)

        local minimapLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        minimapLabel:SetPoint("LEFT", minimapCheck, "RIGHT", 2, 0)
        minimapLabel:SetText(L["HIDE_MINIMAP_BUTTON"])

        local syncTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        syncTitle:SetPoint("TOPLEFT", minimapCheck, "BOTTOMLEFT", 0, -20)
        syncTitle:SetText(L["SYNC_OPTIONS_TITLE"])

        local syncStatus = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        syncStatus:SetPoint("TOPLEFT", syncTitle, "BOTTOMLEFT", 0, -6)
        syncStatus:SetPoint("RIGHT", panel, "RIGHT", -20, 0)
        syncStatus:SetJustifyH("LEFT")
        syncStatus:SetWordWrap(true)
        syncStatus:SetHeight(28)

        local syncIdLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        syncIdLabel:SetPoint("TOPLEFT", syncStatus, "BOTTOMLEFT", 0, -8)
        syncIdLabel:SetText(L["SYNC_CONNECTION_ID"])

        local syncInput = CreateFrame("EditBox", "SagaLogSyncConnectionInput" .. suffix, panel, "InputBoxTemplate")
        syncInput:SetSize(260, 24)
        syncInput:SetPoint("TOPLEFT", syncIdLabel, "BOTTOMLEFT", 4, -6)
        syncInput:SetAutoFocus(false)
        syncInput:SetMaxLetters(36)
        local syncInputDirty = false
        syncInput:SetScript("OnEditFocusGained", function() syncInputDirty = true end)
        syncInput:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
            local success, messageKey = ns:ConnectSync(self:GetText())
            ns:Message(L[messageKey])
            if success then syncInputDirty = false end
            ns:RefreshOptions()
        end)
        syncInput:SetScript("OnEscapePressed", function(self)
            local connectionId, lockedId = ns:GetSyncConnection()
            self:SetText(connectionId or lockedId or "")
            syncInputDirty = false
            self:ClearFocus()
        end)

        local connectButton = CreateFrame("Button", "SagaLogSyncConnectButton" .. suffix, panel,
            "UIPanelButtonTemplate")
        connectButton:SetPoint("TOPLEFT", syncInput, "BOTTOMLEFT", -4, -6)
        connectButton:SetSize(76, 22)
        connectButton:SetText(L["SYNC_CONNECT"])

        local disconnectButton = CreateFrame("Button", "SagaLogSyncDisconnectButton" .. suffix, panel,
            "UIPanelButtonTemplate")
        disconnectButton:SetPoint("LEFT", connectButton, "RIGHT", 6, 0)
        disconnectButton:SetSize(90, 22)
        disconnectButton:SetText(L["SYNC_DISCONNECT"])

        local resetButton = CreateFrame("Button", "SagaLogSyncResetButton" .. suffix, panel,
            "UIPanelButtonTemplate")
        resetButton:SetPoint("LEFT", disconnectButton, "RIGHT", 6, 0)
        resetButton:SetSize(122, 22)
        resetButton:SetText(L["SYNC_RESET_BUTTON"])

        local syncConfirmation = CreateFrame("Frame", "SagaLogSyncResetConfirmation" .. suffix, panel)
        syncConfirmation:SetPoint("TOPLEFT", connectButton, "BOTTOMLEFT", 4, -8)
        syncConfirmation:SetPoint("RIGHT", panel, "RIGHT", -20, 0)
        syncConfirmation:SetHeight(58)
        syncConfirmation:Hide()

        local syncConfirmationText = syncConfirmation:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        syncConfirmationText:SetPoint("TOPLEFT")
        syncConfirmationText:SetPoint("RIGHT", syncConfirmation, "RIGHT")
        syncConfirmationText:SetJustifyH("LEFT")
        syncConfirmationText:SetWordWrap(true)
        syncConfirmationText:SetText(L["SYNC_RESET_CONFIRM"])

        local confirmResetButton = CreateFrame("Button", "SagaLogSyncConfirmResetButton" .. suffix, syncConfirmation,
            "UIPanelButtonTemplate")
        confirmResetButton:SetPoint("TOPLEFT", syncConfirmationText, "BOTTOMLEFT", 0, -6)
        confirmResetButton:SetSize(122, 22)
        confirmResetButton:SetText(L["SYNC_CONFIRM_RESET"])

        local cancelResetButton = CreateFrame("Button", "SagaLogSyncCancelResetButton" .. suffix, syncConfirmation,
            "UIPanelButtonTemplate")
        cancelResetButton:SetPoint("LEFT", confirmResetButton, "RIGHT", 6, 0)
        cancelResetButton:SetSize(80, 22)
        cancelResetButton:SetText(L["SYNC_CANCEL_RESET"])

        connectButton:SetScript("OnClick", function()
            local success, messageKey = ns:ConnectSync(syncInput:GetText())
            ns:Message(L[messageKey])
            if success then syncInputDirty = false end
            ns:RefreshOptions()
        end)
        disconnectButton:SetScript("OnClick", function()
            local _, messageKey = ns:DisconnectSync()
            ns:Message(L[messageKey])
            syncConfirmation:Hide()
            ns:RefreshOptions()
        end)
        resetButton:SetScript("OnClick", function() syncConfirmation:Show() end)
        cancelResetButton:SetScript("OnClick", function() syncConfirmation:Hide() end)
        confirmResetButton:SetScript("OnClick", function()
            local _, messageKey = ns:ResetSyncConnection()
            ns:Message(L[messageKey])
            syncInputDirty = false
            syncConfirmation:Hide()
            ns:RefreshOptions()
        end)

        local buffTitle = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        buffTitle:SetPoint("TOPLEFT", syncConfirmation, "BOTTOMLEFT", -4, -18)
        buffTitle:SetText(L["BUFF_OPTIONS_TITLE"])

        local buffCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        buffCheck:SetPoint("TOPLEFT", buffTitle, "BOTTOMLEFT", 0, -8)
        buffCheck:SetScript("OnClick", function(self)
            ns:SetSetting("autoBuffs", not not self:GetChecked())
            ns:RestartBuffTicker()
            ns:CheckBuffReminders()
            ns:DebugSnapshot()
        end)

        local buffLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        buffLabel:SetPoint("LEFT", buffCheck, "RIGHT", 2, 0)
        buffLabel:SetText(L["BUFF_ENABLE"])

        local function CreateSecondsOption(anchor, labelText, key, defaultValue, minimum, errorText, restart)
            local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -16)
            label:SetText(labelText)

            local input = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
            input:SetSize(70, 24)
            input:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 4, -8)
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

        local foodLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        foodLabel:SetPoint("TOPLEFT", thresholdInput, "BOTTOMLEFT", -4, -16)
        foodLabel:SetText(L["BUFF_FOOD"])

        local foodDropdown = CreateFrame("Frame", "SagaLogBuffFoodDropDown" .. suffix, panel, "UIDropDownMenuTemplate")
        foodDropdown:SetPoint("TOPLEFT", foodLabel, "BOTTOMLEFT", -16, -4)
        UIDropDownMenu_SetWidth(foodDropdown, 220)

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
            local foods = ns:GetBagConsumables()
            for _, food in ipairs(foods) do
                AddFoodChoice(food.id, string.format("%s (%d)", food.name, food.count))
            end
        end)

        local weaponCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        weaponCheck:SetPoint("TOPLEFT", foodDropdown, "BOTTOMLEFT", 16, -12)
        local weaponLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        weaponLabel:SetPoint("LEFT", weaponCheck, "RIGHT", 2, 0)
        weaponLabel:SetText(L["BUFF_WEAPON_ENABLE"])

        local weaponSelectors = {}
        local offHandDropdown
        local consumableLabel
        local function RefreshWeaponSelections()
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
            consumableLabel:ClearAllPoints()
            if SagaLogDB.autoWeaponBuffs == true then
                consumableLabel:SetPoint("TOPLEFT", offHandDropdown, "BOTTOMLEFT", 0, -12)
            else
                consumableLabel:SetPoint("TOPLEFT", weaponCheck, "BOTTOMLEFT", 0, -16)
            end
        end

        local function CreateWeaponSelector(labelText, key, anchor, x, y)
            local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x, y)
            label:SetText(labelText)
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
                    AddChoice(choice.key, choice.count and string.format("%s (%d)", choice.name, choice.count) or choice
                        .name)
                end
                if #choices == 0 then
                    local info = UIDropDownMenu_CreateInfo()
                    info.text, info.disabled, info.notCheckable = L["BUFF_WEAPON_NONE"], true, true
                    UIDropDownMenu_AddButton(info, level)
                end
            end)
            return dropdown
        end

        CreateWeaponSelector(L["BUFF_MAIN_HAND"], "selectedMainHandBuff", weaponCheck, 0, -8)
        offHandDropdown = CreateWeaponSelector(L["BUFF_OFF_HAND"], "selectedOffHandBuff", weaponCheck, 0, -72)
        weaponCheck:SetScript("OnClick", function(self)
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

        consumableLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        consumableLabel:SetPoint("TOPLEFT", offHandDropdown, "BOTTOMLEFT", 0, -12)
        consumableLabel:SetText(L["BUFF_CONSUMABLES"])
        local consumableDropdown = CreateFrame("Frame", "SagaLogConsumableDropDown" .. suffix, panel,
            "UIDropDownMenuTemplate")
        consumableDropdown:SetPoint("TOPLEFT", consumableLabel, "BOTTOMLEFT", -16, -4)
        UIDropDownMenu_SetWidth(consumableDropdown, 220)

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
                    return SagaLogDB.selectedConsumableIDs and
                        SagaLogDB.selectedConsumableIDs[id] == true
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
            -- Keep depleted selections accessible so users can turn their reminders off.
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

        local warlockPanel = CreateFrame("Frame", nil, panel)
        warlockPanel:SetPoint("TOPLEFT", consumableDropdown, "BOTTOMLEFT", 16, -16)
        warlockPanel:SetSize(280, 270)
        local warlockTitle = warlockPanel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        warlockTitle:SetPoint("TOPLEFT")
        warlockTitle:SetText(L["WARLOCK_PET_OPTIONS"])

        local warlockSelectors = {}
        local function RefreshWarlockSelections()
            local db = SagaLogDB.chars and SagaLogDB.chars[ns.PlayerCharKey]
            for _, selector in ipairs(warlockSelectors) do
                local id = db and db.warlockDemons and db.warlockDemons[selector.key]
                local text = L["WARLOCK_PET_NONE"]
                if id then
                    text = ns:GetSpellInfoCompat(id) or ("spell:" .. id)
                    if not IsSpellKnown(id) then text = string.format(L["WARLOCK_PET_UNLEARNED"], text) end
                end
                UIDropDownMenu_SetText(selector.dropdown, text)
            end
        end

        local function CreateWarlockSelector(key, labelKey, y)
            local label = warlockPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            label:SetPoint("TOPLEFT", warlockTitle, "BOTTOMLEFT", 0, y)
            label:SetText(L[labelKey])
            local dropdown = CreateFrame("Frame", nil, warlockPanel, "UIDropDownMenuTemplate")
            dropdown:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -16, -4)
            UIDropDownMenu_SetWidth(dropdown, 180)
            table.insert(warlockSelectors, { key = key, dropdown = dropdown })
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

        CreateWarlockSelector("solo", "WARLOCK_PET_SOLO", -12)
        CreateWarlockSelector("group", "WARLOCK_PET_GROUP", -70)
        CreateWarlockSelector("dungeon", "WARLOCK_PET_DUNGEON", -128)
        CreateWarlockSelector("raid", "WARLOCK_PET_RAID", -186)

        local function UpdatePanelHeight(isWarlock)
            local lastControl = isWarlock and warlockSelectors[#warlockSelectors].dropdown or consumableDropdown
            local panelTop, contentBottom = panel:GetTop(), lastControl:GetBottom()
            if panelTop and contentBottom then
                panel:SetHeight(math.max(1, panelTop - contentBottom + 24))
            end
        end

        local function RefreshOptions()
            RefreshLanguageSelection()
            debugCheck:SetChecked(SagaLogDB.debugLogging == true)
            minimapCheck:SetChecked(SagaLogDB.hideMinimapButton == true)
            toastCheck:SetChecked(not SagaLogDB.completionToastsMuted)
            soundCheck:SetChecked(not SagaLogDB.completionSoundMuted)
            local connectionId, lockedId = ns:GetSyncConnection()
            if connectionId then
                syncStatus:SetText(string.format(L["SYNC_STATUS_CONNECTED"], connectionId))
            elseif lockedId then
                syncStatus:SetText(string.format(L["SYNC_STATUS_DISCONNECTED_LOCKED"], lockedId))
            else
                syncStatus:SetText(L["SYNC_STATUS_DISCONNECTED"])
            end
            if not syncInputDirty then syncInput:SetText(connectionId or lockedId or "") end
            buffCheck:SetChecked(SagaLogDB.autoBuffs == true)
            intervalInput:SetText(tostring(SagaLogDB.buffCheckInterval or 5))
            thresholdInput:SetText(tostring(SagaLogDB.buffRemindSeconds or 0))
            RefreshFoodSelection()
            weaponCheck:SetChecked(SagaLogDB.autoWeaponBuffs == true)
            RefreshWeaponSelections()
            RefreshConsumableSelection()
            local _, class = UnitClass("player")
            warlockPanel:SetShown(class == "WARLOCK")
            if class == "WARLOCK" then RefreshWarlockSelections() end
            C_Timer.After(0, function() UpdatePanelHeight(class == "WARLOCK") end)
        end

        return RefreshOptions
    end

    local function CreateOptionsPanel(suffix)
        local categoryPanel = CreateFrame("Frame", "SagaLogOptionsPanel" .. suffix, UIParent)
        local refreshOptions
        categoryPanel.name = "SagaLog"
        categoryPanel:Hide()
        categoryPanel:SetScript("OnShow", function(self)
            if not refreshOptions then
                refreshOptions = BuildOptionsPanel(self, suffix)
                self.RefreshOptions = refreshOptions
            end
            refreshOptions()
        end)
        return categoryPanel
    end

    local categoryPanel = CreateOptionsPanel("")
    local blizzardPanel = CreateOptionsPanel("Blizzard")

    function ns:RefreshOptions()
        if categoryPanel:IsVisible() and categoryPanel.RefreshOptions then categoryPanel.RefreshOptions() end
        if blizzardPanel:IsVisible() and blizzardPanel.RefreshOptions then blizzardPanel.RefreshOptions() end
    end

    ns:RegisterCallback("SYNC_CONNECTION_CHANGED", function() ns:RefreshOptions() end)

    ns:RegisterMainTab("settings", L["TAB_SETTINGS"], categoryPanel)

    local settingsCategory
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        settingsCategory = Settings.RegisterCanvasLayoutCategory(blizzardPanel, "SagaLog")
        Settings.RegisterAddOnCategory(settingsCategory)
    end

    ns.UI = ns.UI or {}
    function ns.UI:OpenOptions()
        if InCombatLockdown() or not settingsCategory or not Settings.OpenToCategory then return false end
        Settings.OpenToCategory(settingsCategory:GetID())
        return true
    end
end)
