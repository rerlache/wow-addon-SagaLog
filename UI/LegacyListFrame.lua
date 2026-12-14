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
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:Hide()

local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -12)
title:SetText(L["LEGACY_TITLE"])

local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", -4, -4)

local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
subtitle:SetPoint("TOP", 0, -32)
subtitle:SetText(L["LEGACY_SUBTITLE"])

local scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 16, -50)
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

    for i, ach in ipairs(ns.LegacyChallenges) do
        local btn = rows[i]
        if not btn then
            btn = CreateFrame("Button", nil, scrollChild)
            btn:SetSize(320, 20)
            btn:SetPoint("TOPLEFT", 0, -(i - 1) * 20)
            btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            btn.label:SetPoint("LEFT")
            btn.label:SetJustifyH("LEFT")
            rows[i] = btn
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

        local statusColor = ach.completed and "|cff00ff00" or "|cffffffff"
        btn.label:SetText(string.format("|cffffd100[%d]|r %s%s|r", ach.id, statusColor, ach.name))
        btn:Show()
    end

    scrollChild:SetHeight(math.max(1, #ns.LegacyChallenges * 20))
end

function ns:ToggleLegacyFrame()
    if frame:IsShown() then
        frame:Hide()
    else
        ns:RefreshLegacyFrame()
        frame:Show()
    end
end

SLASH_SAGALOGLEGACY1 = "/sagalegacy"
SlashCmdList["SAGALOGLEGACY"] = function()
    ns:ToggleLegacyFrame()
end
