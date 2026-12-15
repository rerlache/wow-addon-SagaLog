local _, ns = ...
local L = ns.L
ns:RegisterUIInitializer(function()
    local frame = CreateFrame("Frame", nil, SagaLogMainFrame)

    local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    subtitle:SetPoint("TOP", frame, "TOP", 0, -8)
    subtitle:SetText(L["LEGACY_SUBTITLE"])

    local legacySearch = ""
    local scrollFrame
    local _, searchLabel = ns:CreateSearchBox(frame, function(query)
        legacySearch = query
        scrollFrame:SetVerticalScroll(0)
        ns:RefreshLegacyFrame()
    end)
    searchLabel:ClearAllPoints()
    searchLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -30)

    scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -56)
    scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -26, 8)

    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(286, 1)
    scrollFrame:SetScrollChild(scrollChild)

    local rows = {}
    -- Refreshes the Legacy Challenge list, scanning the client if needed.
    function ns:RefreshLegacyFrame()
        if #ns.LegacyChallenges == 0 then
            ns:ScanLegacyAchievements()
        end

        for _, btn in ipairs(rows) do btn:Hide() end

        local visibleChallenges = {}
        for _, ach in ipairs(ns.LegacyChallenges) do
            if ns:MatchesSearch(ach.name, legacySearch) or ns:MatchesSearch(tostring(ach.id), legacySearch) then
                table.insert(visibleChallenges, ach)
            end
        end
        for visibleIndex, ach in ipairs(visibleChallenges) do
            local btn = rows[visibleIndex]
            if not btn then
                btn = CreateFrame("Button", nil, scrollChild)
                btn:SetSize(286, 20)
                btn:SetPoint("TOPLEFT", 0, -(visibleIndex - 1) * 20)
                btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                btn.label:SetPoint("LEFT")
                btn.label:SetJustifyH("LEFT")
                rows[visibleIndex] = btn
            end

            btn:SetScript("OnClick", function()
                local db = ns:GetViewedDB()
                if not db then return end
                local isOwnChar = (ns.ViewedCharKey == ns.PlayerCharKey)
                ns:AddActiveTask(db, {
                    type = "legacy",
                    id = ach.id,
                    text = "Legacy: " .. ach.name,
                    done = isOwnChar and ach.completed or false
                }, ns.ViewedCharKey or ns.PlayerCharKey)
                if ns.RefreshMainFrame then ns:RefreshMainFrame() end
            end)

            local statusColor = ach.completed and ns.Theme.green or ns.Theme.text
            btn.label:SetText(string.format("%s[%d]|r %s%s|r", ns.Theme.accent, ach.id, statusColor, ach.name))
            btn:Show()
        end

        scrollChild:SetHeight(math.max(1, #visibleChallenges * 20))
    end

    function ns:ToggleLegacyFrame()
        ns:OpenMainTab("legacy")
    end

    function ns:HideLegacyFrame()
        if ns.SelectMainTab then ns:SelectMainTab("saga") end
    end

    ns:RegisterMainTab("legacy", L["TAB_LEGACY"] or L["LEGACY_BTN"], frame, function()
        ns:RefreshLegacyFrame()
    end)

    SLASH_SAGALOGLEGACY1 = "/sagalegacy"
    SlashCmdList["SAGALOGLEGACY"] = function()
        ns:ToggleLegacyFrame()
    end
end)
