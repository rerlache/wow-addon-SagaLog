local addonName, ns = ...

ns.Theme = {
    text = "|cffffffff",
    muted = "|cff888888",
    accent = "|cffffd100",
    green = "|cff00ff00",
    red = "|cffff5555",
    tag = "|cff00ccff",
}

function ns:StyleWindow(frame, title)
    frame:SetTitle(title)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("DIALOG")

    local portrait = frame.PortraitContainer and frame.PortraitContainer.portrait
    if portrait then
        portrait:SetTexture(("Interface\\AddOns\\%s\\SagaLog"):format(addonName))
    end

    if frame.Bg then
        frame.Bg:SetColorTexture(30 / 255, 23 / 255, 18 / 255, 0.96)
    end

    if UISpecialFrames then
        local name = frame:GetName()
        if name then
            for _, specialFrame in ipairs(UISpecialFrames) do
                if specialFrame == name then return end
            end
            table.insert(UISpecialFrames, name)
        end
    end
end
