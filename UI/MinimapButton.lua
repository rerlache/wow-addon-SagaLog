local addonName, ns = ...
local L = ns.L
ns:RegisterUIInitializer(function()
    local btn = CreateFrame("Button", "SagaLogMinimapButton", Minimap)
    btn:SetSize(32, 32)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local icon = btn:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture(("Interface\\AddOns\\%s\\SagaLog"):format(addonName))

    local overlay = btn:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(52, 52)
    overlay:SetPoint("TOPLEFT", 0, 0)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local dragging = false
    local dragAngle

    -- Keep the button just outside the minimap rim.
    function ns:UpdateMinimapPosition()
        local angle = SagaLogDB and SagaLogDB.minimapAngle or math.rad(220)
        local radius = 104
        local x = math.cos(angle) * radius
        local y = math.sin(angle) * radius
        btn:ClearAllPoints()
        btn:SetPoint("CENTER", Minimap, "CENTER", x, y)
    end

    local function StopDragging()
        if not dragging then return end
        dragging = false
        btn:SetScript("OnUpdate", nil)
        if dragAngle then
            ns:SetMinimapAngle(dragAngle)
            ns:UpdateMinimapPosition()
        end
    end

    btn:SetScript("OnDragStart", function(self)
        dragging = true
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            if not mx or not my or not px or not py or not scale or scale <= 0 then return end
            dragAngle = math.atan2(py / scale - my, px / scale - mx)
            local x, y = math.cos(dragAngle) * 104, math.sin(dragAngle) * 104
            self:ClearAllPoints()
            self:SetPoint("CENTER", Minimap, "CENTER", x, y)
        end)
    end)

    btn:SetScript("OnDragStop", StopDragging)
    btn:SetScript("OnHide", StopDragging)

    btn:SetScript("OnClick", function(_, button)
        if dragging then return end
        if button == "LeftButton" then
            if ns.ToggleMainFrame then ns:ToggleMainFrame() end
        elseif button == "RightButton" then
            if ns.UI and ns.UI.OpenOptions then ns.UI:OpenOptions() end
        end
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("SagaLog", 1, 0.82, 0)
        GameTooltip:AddLine(L["MM_LEFT"], 1, 1, 1)
        GameTooltip:AddLine(L["MM_RIGHT"], 1, 1, 1)
        GameTooltip:AddLine(L["MM_DRAG"], 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    ns:RegisterCallback("DATABASE_READY", function()
        ns:UpdateMinimapPosition()
        btn:SetShown(not SagaLogDB.hideMinimapButton)
    end)

    ns:RegisterCallback("SETTING_CHANGED", function(key, value)
        if key == "hideMinimapButton" then btn:SetShown(not value) end
    end)
end)
