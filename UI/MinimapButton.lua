local _, ns = ...
local L = ns.L

local btn = CreateFrame("Button", "SagaLogMinimapButton", Minimap)
btn:SetSize(32, 32)
btn:SetFrameStrata("MEDIUM")
btn:SetFrameLevel(8)
btn:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
btn:RegisterForDrag("LeftButton")
btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local icon = btn:CreateTexture(nil, "BACKGROUND")
icon:SetSize(20, 20)
icon:SetPoint("CENTER", 0, 1)
icon:SetTexture("Interface\\AddOns\\SagaLog\\SagaLog")

local overlay = btn:CreateTexture(nil, "OVERLAY")
overlay:SetSize(52, 52)
overlay:SetPoint("TOPLEFT", 0, 0)
overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

-- Places the button at its saved angle around the minimap.
function ns:UpdateMinimapPosition()
    local angle = math.rad(SagaLogDB.minimapAngle or 220)
    local radius = 80
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    btn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

btn:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local px, py = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        px, py = px / scale, py / scale
        local angle = math.deg(math.atan2(py - my, px - mx))
        SagaLogDB.minimapAngle = angle
        ns:UpdateMinimapPosition()
    end)
end)

btn:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
end)

btn:SetScript("OnClick", function(_, button)
    if button == "LeftButton" then
        if ns.ShowTaskHUD then ns:ShowTaskHUD() end
    elseif button == "RightButton" then
        if ns.OpenMainTab then ns:OpenMainTab("saga") end
    elseif button == "MiddleButton" then
        if ns.OpenMainTab then ns:OpenMainTab("settings") end
    end
end)

btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("SagaLog", 1, 0.82, 0)
    GameTooltip:AddLine(L["MM_LEFT"], 1, 1, 1)
    GameTooltip:AddLine(L["MM_RIGHT"], 1, 1, 1)
    GameTooltip:AddLine(L["MM_MIDDLE"], 1, 1, 1)
    GameTooltip:AddLine(L["MM_DRAG"], 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)

btn:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)
