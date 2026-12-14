local _, ns = ...
local L = ns.L

local frame = CreateFrame("Frame", "SagaLogLegacyFrame", UIParent, "BackdropTemplate")
frame:SetSize(380, 420)
frame:SetPoint("CENTER", 395, 0)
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
title:SetPoint("TOP", 0, -12)
title:SetText(L["LEGACY_TITLE"])

local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", -4, -4)

local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ns:ApplyParchmentText(subtitle, true)
subtitle:SetPoint("TOP", 0, -32)
subtitle:SetText(L["LEGACY_SUBTITLE"])

local legacySearch = ""
local scrollFrame
local _, searchLabel = ns:CreateSearchBox(frame, function(query)
    legacySearch = query
    scrollFrame:SetVerticalScroll(0)
    ns:RefreshLegacyFrame()
end)
searchLabel:ClearAllPoints()
searchLabel:SetPoint("TOPLEFT", 18, -53)

scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 16, -78)
scrollFrame:SetPoint("BOTTOMRIGHT", -36, 16)

local scrollChild = CreateFrame("Frame")
scrollChild:SetSize(320, 1)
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
            btn:SetSize(320, 20)
            btn:SetPoint("TOPLEFT", 0, -(visibleIndex - 1) * 20)
            btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            ns:ApplyParchmentText(btn.label)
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
    if frame:IsShown() then
        frame:Hide()
    else
        ns:RefreshLegacyFrame()
        frame:Show()
    end
    if ns.DebugLog then ns:DebugLog("Legacy window:", frame:IsShown() and "open" or "closed") end
end

SLASH_SAGALOGLEGACY1 = "/sagalegacy"
SlashCmdList["SAGALOGLEGACY"] = function()
    ns:ToggleLegacyFrame()
end
