local _, ns = ...
local L = ns.L

local frame = CreateFrame("Frame", "SagaLogInstanceFrame", UIParent, "BackdropTemplate")
frame:SetSize(410, 440)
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
title:SetText(L["INST_TITLE"])

local closeBtn = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", -4, -4)

local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ns:ApplyParchmentText(subtitle, true)
subtitle:SetPoint("TOP", 0, -32)
subtitle:SetText(L["INST_SUBTITLE"])

local instanceSearch = ""
local scrollFrame
local _, searchLabel = ns:CreateSearchBox(frame, function(query)
    instanceSearch = query
    scrollFrame:SetVerticalScroll(0)
    ns:RefreshInstanceFrame()
end)
searchLabel:ClearAllPoints()
searchLabel:SetPoint("TOPLEFT", 18, -53)

scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 16, -78)
scrollFrame:SetPoint("BOTTOMRIGHT", -36, 16)

local scrollChild = CreateFrame("Frame")
scrollChild:SetSize(350, 1)
scrollFrame:SetScrollChild(scrollChild)

local catHeaders = {
    ["FW_RAID"] = "INST_CAT_FW_RAID",
    ["FW_DUNG"] = "INST_CAT_FW_DUNG",
    ["CL_DUNG"] = "INST_CAT_CL_DUNG",
    ["CL_RAID"] = "INST_CAT_CL_RAID",
}

local rows = {}
-- Rebuilds the categorized list of supported dungeons and raids.
function ns:RefreshInstanceFrame()
    for _, row in ipairs(rows) do row:Hide() end

    local displayItems = {}
    local lastCat = nil
    for _, entry in ipairs(ns.InstanceCatalog) do
        local matches = ns:MatchesSearch(entry.name, instanceSearch) or ns:MatchesSearch(entry.code, instanceSearch)
        if not matches then
            for _, key in ipairs(entry.keys) do
                if ns:MatchesSearch(key, instanceSearch) then matches = true; break end
            end
        end
        if matches then
            if entry.cat ~= lastCat then
                table.insert(displayItems, { isHeader = true, label = L[catHeaders[entry.cat]] or entry.cat })
                lastCat = entry.cat
            end
            table.insert(displayItems, { isHeader = false, data = entry })
        end
    end

    for i, item in ipairs(displayItems) do
        local row = rows[i]
        if not row then
            row = CreateFrame("Button", nil, scrollChild)
            row:SetSize(350, 20)
            row:SetPoint("TOPLEFT", 0, -(i - 1) * 20)
            row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            ns:ApplyParchmentText(row.label)
            row.label:SetPoint("LEFT")
            row.label:SetJustifyH("LEFT")
            rows[i] = row
        end

        if item.isHeader then
            row:Disable()
            row:SetScript("OnClick", nil)
            row.label:SetText(ns.Theme.tag .. item.label .. "|r")
        else
            local entry = item.data
            row:Enable()
            row:SetScript("OnClick", function()
                local db = ns:GetViewedDB()
                if not db then return end
                ns:AddActiveTask(db, {
                    type = "boss",
                    npcID = entry.npcID,
                    text = string.format("[%s] %s", entry.code, entry.name),
                    done = false
                }, ns.ViewedCharKey or ns.PlayerCharKey)
                if ns.RefreshMainFrame then ns:RefreshMainFrame() end
            end)
            row.label:SetText(string.format("%s[%s]|r %s%s|r %s(%s)|r", ns.Theme.accent, entry.code, ns.Theme.text, entry.name, ns.Theme.muted, entry.lvl))
        end
        row:Show()
    end

    scrollChild:SetHeight(math.max(1, #displayItems * 20))
end

function ns:ToggleInstanceFrame()
    if frame:IsShown() then
        frame:Hide()
    else
        ns:RefreshInstanceFrame()
        frame:Show()
    end
    if ns.DebugLog then ns:DebugLog("Instance window:", frame:IsShown() and "open" or "closed") end
end

SLASH_SAGALOGINSTANCES1 = "/sagainstances"
SLASH_SAGALOGINSTANCES2 = "/sagadungeons"
SlashCmdList["SAGALOGINSTANCES"] = function()
    ns:ToggleInstanceFrame()
end
