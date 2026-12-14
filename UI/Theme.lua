local _, ns = ...

local parchment = SagaLogDB.parchmentTheme ~= false
ns.IsParchmentTheme = parchment
ns.Theme = parchment and {
    text = "|cff302015", muted = "|cff66503b", accent = "|cff714519",
    green = "|cff35612d", red = "|cff9b3024", tag = "|cff205c66",
} or {
    text = "|cffffffff", muted = "|cff888888", accent = "|cffffd100",
    green = "|cff00ff00", red = "|cffff5555", tag = "|cff00ccff",
}

function ns:ApplyWindowTheme(frame, toast)
    if not parchment then return end
    frame:SetBackdrop({
        bgFile = "Interface\\QuestFrame\\QuestBG",
        edgeFile = toast and "Interface\\DialogFrame\\UI-DialogBox-Gold-Border"
            or "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = false, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
end

function ns:ApplyParchmentText(fontString, muted)
    if not parchment then return end
    if muted then
        fontString:SetTextColor(0.40, 0.31, 0.23)
    else
        fontString:SetTextColor(0.19, 0.13, 0.08)
    end
    fontString:SetShadowColor(0, 0, 0, 0)
end
