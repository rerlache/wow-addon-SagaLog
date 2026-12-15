local _, ns = ...
local L = ns.L
local addonName = ...
ns:RegisterUIInitializer(function()
    local toastQueue = {}
    local isShowing = false
    local toastGeneration = 0

    local toast = CreateFrame("Frame", "SagaLogToastFrame", UIParent, "BackdropTemplate")
    toast:SetSize(320, 64)
    toast:SetPoint("TOP", 0, -140)
    toast:SetFrameStrata("DIALOG")
    toast:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 16,
        insets = { left = 5, right = 5, top = 5, bottom = 5 }
    })
    toast:Hide()

    local icon = toast:CreateTexture(nil, "ARTWORK")
    icon:SetSize(38, 38)
    icon:SetPoint("LEFT", 14, 0)
    icon:SetTexture(("Interface\\AddOns\\%s\\SagaLog"):format(addonName))

    local header = toast:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -4)
    header:SetText(L["TOAST_TITLE"])

    local body = toast:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    body:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -4)
    body:SetPoint("RIGHT", -14, 0)
    body:SetJustifyH("LEFT")

    local function PlayCompletionSound()
        if not SagaLogDB.completionSoundMuted and PlaySound then
            PlaySound(878) -- igQuestListComplete
        end
    end

    -- Displays queued completion toasts in order, one at a time.
    local function ShowNextToast()
        if #toastQueue == 0 then
            isShowing = false
            return
        end

        isShowing = true
        local item = table.remove(toastQueue, 1)
        header:SetText(item.title)
        body:SetText(item.text)

        PlayCompletionSound()

        UIFrameFadeIn(toast, 0.3, 0, 1)

        local generation = toastGeneration
        C_Timer.After(4.0, function()
            if generation ~= toastGeneration then return end
            UIFrameFadeOut(toast, 0.5, 1, 0)
            C_Timer.After(0.55, function()
                if generation ~= toastGeneration then return end
                toast:Hide()
                ShowNextToast()
            end)
        end)
    end

    function ns:SetCompletionToastsMuted(muted)
        ns:SetSetting("completionToastsMuted", muted)
        if muted then
            toastGeneration = toastGeneration + 1
            wipe(toastQueue)
            isShowing = false
            UIFrameFadeRemoveFrame(toast)
            toast:Hide()
        end
    end

    -- Adds a task completion message to the toast queue.
    function ns:ShowCompletionToast(taskText, allCompleted)
        if SagaLogDB.completionToastsMuted then
            PlayCompletionSound()
            return
        end
        table.insert(toastQueue, {
            title = L["TOAST_TITLE"],
            text = allCompleted and (ns.Theme.green .. L["TOAST_ALL_DONE"] .. "|r") or
            (ns.Theme.text .. taskText .. "|r")
        })

        if not isShowing then
            ShowNextToast()
        end
    end

    ns:RegisterCallback("SHOW_COMPLETION_TOAST", function(taskText, allCompleted)
        ns:ShowCompletionToast(taskText, allCompleted)
    end)
end)
