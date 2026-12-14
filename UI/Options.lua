local _, ns = ...
local L = ns.L

local panel = CreateFrame("Frame", "SagaLogOptionsPanel", UIParent)
panel.name = "SagaLog"
panel:Hide()

local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("SagaLog")

local toastCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
toastCheck:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
toastCheck:SetScript("OnClick", function(self)
    ns:SetCompletionToastsMuted(not self:GetChecked())
    ns:RefreshNotificationControls()
end)

local toastLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
toastLabel:SetPoint("LEFT", toastCheck, "RIGHT", 2, 0)
toastLabel:SetText(L["COMPLETION_TOAST"])

local soundCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
soundCheck:SetPoint("TOPLEFT", toastCheck, "BOTTOMLEFT", 0, -8)
soundCheck:SetScript("OnClick", function(self)
    SagaLogDB.completionSoundMuted = not self:GetChecked()
    ns:RefreshNotificationControls()
end)

local soundLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
soundLabel:SetPoint("LEFT", soundCheck, "RIGHT", 2, 0)
soundLabel:SetText(L["COMPLETION_SOUND"])

function ns:RefreshOptions()
    toastCheck:SetChecked(not SagaLogDB.completionToastsMuted)
    soundCheck:SetChecked(not SagaLogDB.completionSoundMuted)
end

panel:SetScript("OnShow", function()
    ns:RefreshOptions()
end)

if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
else
    print(L["OPTIONS_UNAVAILABLE"])
end
