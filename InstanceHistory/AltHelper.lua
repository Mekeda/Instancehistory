local _, ns = ...

local st = ns.state
local altFrame

local function GetDynamicRunAverage(targetChar, mapID, instanceName, now)
    local db = ns.db
    if not db or not db.fullHistory or not targetChar then return nil, 0 end
    local sessionSum, sessionCount = 0, 0
    local allSum, allCount = 0, 0
    local sessionCutoff = (now or time()) - ns.SESSION_AVG_WINDOW

    for i = #db.fullHistory, 1, -1 do
        local fe = db.fullHistory[i]
        if fe and fe.char == targetChar then
            local sameInst = (mapID and fe.mapID and fe.mapID == mapID)
                or (instanceName and fe.name == instanceName)
            local dur = fe.duration
            if sameInst and type(dur) == "number" and dur >= 60 and dur <= ns.HOUR_SECONDS then
                allSum = allSum + dur
                allCount = allCount + 1
                if fe.time and fe.time >= sessionCutoff then
                    sessionSum = sessionSum + dur
                    sessionCount = sessionCount + 1
                end
                if allCount >= 5 then
                    break
                end
            end
        end
    end

    if sessionCount > 0 then
        return math.floor((sessionSum / sessionCount) + 0.5), sessionCount
    elseif allCount > 0 then
        return math.floor((allSum / allCount) + 0.5), allCount
    end
    return nil, 0
end

local function ComputeDynamicPaceWait(logoutTime, accActive, estRunDur, now)
    local accCount = #accActive
    if accCount == 0 or not estRunDur or estRunDur <= 0 then
        return 0
    end
    local oldestExpiry = ns.GetEntryExpiryTime(accActive[1], now)
    local runsLeft = math.max(0, ns.INSTANCE_CAP - accCount)
    local waitsLeft = runsLeft + 1
    local remFromLogout = oldestExpiry - logoutTime
    local idealWait = (remFromLogout - (runsLeft * estRunDur)) / waitsLeft
    if idealWait <= 0 then
        return 0
    end
    if accCount < ns.INSTANCE_CAP then
        idealWait = math.min(idealWait, ns.MAX_DYNAMIC_PACE)
    end
    return math.floor(idealWait + 0.5)
end

local function ShouldAutoShowAltHelper()
    local db = ns.db
    if not db or not db.showAltResetHelper then return false end
    local s = db.altResetSession
    if not s or not s.active or not s.logoutTime then return false end
    if s.char == st.charKey then return false end
    if st.dismissedAltSessionTime == s.logoutTime then return false end
    if (time() - s.logoutTime) >= ns.LOCK_DURATION then
        s.active = false
        return false
    end
    return true
end

function ns.CreateAltResetHelper()
    if altFrame then return altFrame end
    local db = ns.db

    altFrame = CreateFrame("Frame", "InstanceHistoryAltResetFrame", UIParent)
    altFrame:SetSize(356, 144)
    altFrame:SetPoint(db.altPoint or "CENTER", UIParent, db.altRelPoint or "CENTER", db.altX or 0, db.altY or 80)
    altFrame:SetFrameStrata("HIGH")
    altFrame:SetClampedToScreen(true)
    altFrame:SetMovable(true)
    altFrame:EnableMouse(true)
    ns.SkinElvFrame(altFrame, ns.ELV_BG, ns.ELV_BORDER)
    altFrame:Hide()
    ns.altFrame = altFrame

    local header = CreateFrame("Frame", nil, altFrame)
    header:SetPoint("TOPLEFT", altFrame, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", altFrame, "TOPRIGHT", -1, -1)
    header:SetHeight(24)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        altFrame:StartMoving()
    end)
    header:SetScript("OnDragStop", function()
        altFrame:StopMovingOrSizing()
        local p, _, rp, x, y = altFrame:GetPoint()
        if not ns.IsSecret(x) and not ns.IsSecret(y) and ns.db then
            ns.db.altPoint, ns.db.altRelPoint = p, rp
            ns.db.altX, ns.db.altY = math.floor(x + 0.5), math.floor(y + 0.5)
        end
    end)

    local headerBg = header:CreateTexture(nil, "BACKGROUND")
    headerBg:SetAllPoints(header)
    headerBg:SetColorTexture(0.11, 0.11, 0.11, 1)

    local headerLine = header:CreateTexture(nil, "ARTWORK")
    headerLine:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerLine:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerLine:SetHeight(1)

    local title = header:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(title, 11)
    title:SetPoint("LEFT", header, "LEFT", 8, 0)

    local closeBtn = ns.CreateElvButton(header, "X", 18, 18, function()
        if InCombatLockdown and InCombatLockdown() then return end
        if ns.db and ns.db.altResetSession and ns.db.altResetSession.logoutTime then
            st.dismissedAltSessionTime = ns.db.altResetSession.logoutTime
        end
        altFrame.manualShown = false
        altFrame:Hide()
    end)
    closeBtn:SetPoint("RIGHT", header, "RIGHT", -4, 0)

    local infoLine = altFrame:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(infoLine, 11)
    infoLine:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 10, -7)
    infoLine:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -10, -7)
    infoLine:SetJustifyH("LEFT")

    local paceLine = altFrame:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(paceLine, 10)
    paceLine:SetPoint("TOPLEFT", infoLine, "BOTTOMLEFT", 0, -5)
    paceLine:SetPoint("TOPRIGHT", infoLine, "BOTTOMRIGHT", 0, -5)
    paceLine:SetJustifyH("LEFT")
    paceLine:SetTextColor(0.75, 0.75, 0.75, 1)

    local resetLine = altFrame:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(resetLine, 11)
    resetLine:SetPoint("TOPLEFT", paceLine, "BOTTOMLEFT", 0, -6)
    resetLine:SetPoint("TOPRIGHT", paceLine, "BOTTOMRIGHT", 0, -6)
    resetLine:SetJustifyH("LEFT")

    local loginLine = altFrame:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(loginLine, 11)
    loginLine:SetPoint("TOPLEFT", resetLine, "BOTTOMLEFT", 0, -5)
    loginLine:SetPoint("TOPRIGHT", resetLine, "BOTTOMRIGHT", 0, -5)
    loginLine:SetJustifyH("LEFT")

    local resetBtn = ns.CreateElvButton(altFrame, "Reset All Instances", 226, 22, function()
        if IsInInstance() then
            ns.PrintAddonMsg("Exit the instance before resetting.")
            return
        end
        if StaticPopup_Show and StaticPopupDialogs and StaticPopupDialogs["CONFIRM_RESET_INSTANCES"] then
            StaticPopup_Show("CONFIRM_RESET_INSTANCES")
        elseif type(ResetInstances) == "function" then
            ResetInstances()
        end
    end)
    resetBtn:SetPoint("BOTTOMLEFT", altFrame, "BOTTOMLEFT", 10, 8)

    local logoutBtn = CreateFrame("Button", "InstanceHistoryAltLogoutButton", altFrame, "SecureActionButtonTemplate")
    logoutBtn:SetSize(102, 22)
    logoutBtn:SetPoint("BOTTOMRIGHT", altFrame, "BOTTOMRIGHT", -10, 8)
    logoutBtn:RegisterForClicks("AnyDown", "AnyUp")
    logoutBtn:SetAttribute("type", "macro")
    logoutBtn:SetAttribute("macrotext", "/logout")
    ns.SkinElvFrame(logoutBtn, ns.ELV_WIDGET_BG, ns.ELV_BORDER)
    logoutBtn.restBorder = { ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1 }

    local logoutLabel = logoutBtn:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(logoutLabel, 11)
    logoutLabel:SetPoint("CENTER", logoutBtn, "CENTER", 0, 0)
    logoutLabel:SetTextColor(0.92, 0.92, 0.92, 1)
    logoutLabel:SetText("Logout")
    logoutBtn.label = logoutLabel

    logoutBtn:SetScript("OnEnter", function(self)
        self.isHovered = true
        local r, g, b = ns.GetAccentColor()
        ns.SetElvBorder(self, r, g, b, 1)
        self._elvBg:SetColorTexture(0.16, 0.16, 0.16, 1)
        logoutLabel:SetTextColor(r, g, b, 1)
    end)

    logoutBtn:SetScript("OnLeave", function(self)
        self.isHovered = false
        local bc = self.restBorder or ns.ELV_BORDER
        ns.SetElvBorder(self, bc[1], bc[2], bc[3], bc[4] or 1)
        self._elvBg:SetColorTexture(ns.ELV_WIDGET_BG[1], ns.ELV_WIDGET_BG[2], ns.ELV_WIDGET_BG[3], 1)
        logoutLabel:SetTextColor(0.92, 0.92, 0.92, 1)
    end)

    altFrame.title = title
    altFrame.headerLine = headerLine
    altFrame.infoLine = infoLine
    altFrame.paceLine = paceLine
    altFrame.resetLine = resetLine
    altFrame.loginLine = loginLine
    altFrame.resetBtn = resetBtn
    altFrame.logoutBtn = logoutBtn
    altFrame.logoutLabel = logoutLabel

    local function ApplyAltTheme()
        local r, g, b, hex = ns.GetAccentColor()
        ns.ApplyConfiguredFont(title, 11)
        ns.ApplyConfiguredFont(infoLine, 11)
        ns.ApplyConfiguredFont(paceLine, 10)
        ns.ApplyConfiguredFont(resetLine, 11)
        ns.ApplyConfiguredFont(loginLine, 11)
        ns.ApplyConfiguredFont(logoutLabel, 11)
        title:SetText(string.format("|cff%sInstance|rHistory — Alt Reset Helper", hex))
        headerLine:SetColorTexture(r, g, b, 0.9)
    end

    ns.RegisterThemeCallback(function()
        ApplyAltTheme()
        if altFrame and altFrame:IsShown() then
            ns.UpdateAltResetHelper()
        end
    end)

    local altAccum = 0
    altFrame:SetScript("OnUpdate", function(_, elapsed)
        altAccum = altAccum + elapsed
        if altAccum >= 0.5 then
            altAccum = 0
            ns.UpdateAltResetHelper()
        end
    end)

    ApplyAltTheme()
    return altFrame
end

function ns.UpdateAltResetHelper(reposition)
    local db = ns.db
    if not db then return end
    if not altFrame then
        ns.CreateAltResetHelper()
    end

    local inCombat = InCombatLockdown and InCombatLockdown()

    if reposition and not inCombat then
        altFrame:ClearAllPoints()
        altFrame:SetPoint(db.altPoint or "CENTER", UIParent, db.altRelPoint or "CENTER", db.altX or 0, db.altY or 80)
    end

    local s = db.altResetSession
    if s and s.active and s.char == st.charKey then
        s.active = false
        altFrame.wasWaiting = false
        altFrame.waitWasCap = false
        if not altFrame.manualShown and not inCombat then
            altFrame:Hide()
            return
        end
    end

    local shouldAuto = ShouldAutoShowAltHelper()
    if shouldAuto and not altFrame:IsShown() then
        if not inCombat then
            altFrame:Show()
        end
    elseif not shouldAuto and not altFrame.manualShown then
        if altFrame:IsShown() and not inCombat then
            altFrame:Hide()
        end
        return
    end

    if not altFrame:IsShown() then return end

    local infoLine = altFrame.infoLine
    local paceLine = altFrame.paceLine
    local resetLine = altFrame.resetLine
    local loginLine = altFrame.loginLine
    local resetBtn = altFrame.resetBtn
    local logoutBtn = altFrame.logoutBtn

    local now = time()
    local accActive = ns.PruneAndGetActiveHistory(true, st.accountActiveHistory)
    local accCount = #accActive
    local _, _, _, hex = ns.GetAccentColor()

    local hasSession = s and s.active and s.char ~= st.charKey and s.logoutTime
    if hasSession then
        local who = ns.FormatColoredChar(s.char, s.class, nil)
        infoLine:SetText(string.format("Main: %s  |cff888888•|r  %s  |cff888888(%d/%d)|r", who, s.instanceName or "Instance", accCount, ns.INSTANCE_CAP))
    else
        infoLine:SetText(string.format("Account Locks (1h+2m): |cff%s%d/%d|r", (accCount >= ns.INSTANCE_CAP and "ff4444" or (accCount == ns.INSTANCE_WARN and "ffcc00" or hex)), accCount, ns.INSTANCE_CAP))
    end

    local capWaitRem, capSafeAt = 0, 0
    if accCount >= ns.INSTANCE_CAP and accActive[1] then
        capSafeAt = ns.GetEntryExpiryTime(accActive[1], now)
        capWaitRem = math.max(0, capSafeAt - now)
        if hasSession then
            s.seenCap = true
        end
    end

    local paceWaitRem, paceSafeAt = 0, 0
    local isAutoPace = db.altPacingAuto and true or false
    if isAutoPace then
        local targetChar = hasSession and s.char or st.charKey
        local targetMapID = hasSession and s.mapID or nil
        local targetInst = hasSession and s.instanceName or nil
        local avgDur, sampleCount = GetDynamicRunAverage(targetChar, targetMapID, targetInst, now)
        if not avgDur and hasSession and s.lastRunDuration and s.lastRunDuration >= 60 then
            avgDur, sampleCount = s.lastRunDuration, 1
        end

        if hasSession then
            local dynTarget = 0
            if not s.seenCap then
                dynTarget = ComputeDynamicPaceWait(s.logoutTime, accActive, avgDur, now)
                if s.latchedPaceTarget ~= nil and dynTarget > s.latchedPaceTarget then
                    dynTarget = s.latchedPaceTarget
                else
                    s.latchedPaceTarget = dynTarget
                end
            end
            if dynTarget > 0 then
                paceSafeAt = s.logoutTime + dynTarget
                paceWaitRem = math.max(0, paceSafeAt - now)
            end
            if avgDur then
                local paceStr = (dynTarget > ns.LEADER_SWAP_SECONDS) and ns.FormatShortDuration(dynTarget) or "None needed"
                paceLine:SetText(string.format("Avg Run (%d): |cffffffff%s|r  •  Auto-Pace: |cff%s%s|r", sampleCount, ns.FormatShortDuration(avgDur), hex, paceStr))
            else
                paceLine:SetText("Auto-Pace: |cffaaaaaaMeasuring run speed...|r")
            end
        else
            paceLine:SetText(string.format("Pacing: |cff%sDynamic (Auto by Char & Dungeon)|r", hex))
        end
    else
        local manualSecs = db.altPacingSeconds or 0
        if hasSession and manualSecs > 0 and not s.seenCap then
            paceSafeAt = s.logoutTime + manualSecs
            paceWaitRem = math.max(0, paceSafeAt - now)
        end
        paceLine:SetText(string.format("Pacing: |cffffffffManual (%s)|r", ns.FormatPacingSetting(manualSecs)))
    end

    local loginWaitRem = math.max(capWaitRem, paceWaitRem)
    local isCapBlocking = (capWaitRem > 0 and capWaitRem >= paceWaitRem)
    local loginSafeAt = isCapBlocking and capSafeAt or paceSafeAt

    local isLeader = ns.IsSafeGroupLeader()
    if hasSession then
        if s.resetConfirmed then
            if s.resetNames and #s.resetNames > 0 then
                resetLine:SetText(string.format("Reset: |cff55ff55%s reset!|r", table.concat(s.resetNames, ", ")))
            else
                resetLine:SetText("Reset: |cff55ff55Instance Reset Complete!|r")
            end
            resetBtn.label:SetText("Reset All Instances")
            ns.SetButtonRestBorder(resetBtn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        elseif not IsInGroup() then
            resetLine:SetText("Reset: |cff999999Not in a group|r")
            resetBtn.label:SetText("Reset All Instances")
            ns.SetButtonRestBorder(resetBtn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        elseif not isLeader then
            local swapRem = math.max(0, (s.logoutTime + ns.LEADER_SWAP_SECONDS) - now)
            if swapRem > 0 then
                resetLine:SetText(string.format("Reset: |cffffcc00Wait for Lead (~%s)|r", ns.FormatShortDuration(swapRem)))
            else
                resetLine:SetText("Reset: |cffffcc00Waiting for leader transfer...|r")
            end
            resetBtn.label:SetText("Waiting for Lead...")
            ns.SetButtonRestBorder(resetBtn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        elseif capWaitRem > 0 then
            resetLine:SetText(string.format("Reset: |cffff8800WAIT %s (5/5 Cap)|r", ns.FormatShortDuration(capWaitRem)))
            resetBtn.label:SetText("Wait for Cap...")
            ns.SetButtonRestBorder(resetBtn, 0.85, 0.35, 0.15, 1)
        else
            resetLine:SetText("Reset: |cff55ff55READY TO RESET NOW!|r")
            resetBtn.label:SetText("Reset All Instances")
            ns.SetButtonRestBorder(resetBtn, 0.25, 0.90, 0.25, 1)
            if not s.notifiedLeader then
                s.notifiedLeader = true
                if paceWaitRem > 0 then
                    ns.PrintAddonMsg(string.format("|cff55ff55Party leadership received! Ready to reset %s (pacing wait: %s).|r", s.instanceName or "instance", ns.FormatShortDuration(paceWaitRem)))
                else
                    ns.PrintAddonMsg(string.format("|cff55ff55Ready to reset %s and log back into %s!|r", s.instanceName or "instance", s.shortName or "your main"))
                end
            end
        end
    else
        if #st.recentResetNames > 0 and (now - st.recentResetTime) < 60 then
            resetLine:SetText(string.format("Reset: |cff55ff55%s reset!|r", table.concat(st.recentResetNames, ", ")))
            resetBtn.label:SetText("Reset All Instances")
            ns.SetButtonRestBorder(resetBtn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        elseif capWaitRem > 0 then
            resetLine:SetText(string.format("Reset: |cffff8800WAIT %s (5/5 Cap)|r", ns.FormatShortDuration(capWaitRem)))
            resetBtn.label:SetText("Wait for Cap...")
            ns.SetButtonRestBorder(resetBtn, 0.85, 0.35, 0.15, 1)
        elseif isLeader or not IsInGroup() then
            resetLine:SetText("Reset: |cff55ff55Ready|r")
            resetBtn.label:SetText("Reset All Instances")
            ns.SetButtonRestBorder(resetBtn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        else
            resetLine:SetText("Reset: |cffffcc00Not Party Leader|r")
            resetBtn.label:SetText("Waiting for Lead...")
            ns.SetButtonRestBorder(resetBtn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        end
    end

    if loginWaitRem > 0 then
        altFrame.wasWaiting = true
        if isCapBlocking then
            altFrame.waitWasCap = true
            loginLine:SetText(string.format("Log In: |cffff4444WAIT %s (5/5 Cap)|r |cffaaaaaa(%s)|r", ns.FormatShortDuration(loginWaitRem), ns.FormatClockTime(loginSafeAt)))
            ns.SetButtonRestBorder(logoutBtn, 0.85, 0.25, 0.25, 1)
        else
            local label = isAutoPace and "Auto-Pace" or "Pacing"
            loginLine:SetText(string.format("Log In: |cffffcc00WAIT %s (%s)|r |cffaaaaaa(%s)|r", ns.FormatShortDuration(loginWaitRem), label, ns.FormatClockTime(loginSafeAt)))
            ns.SetButtonRestBorder(logoutBtn, 0.85, 0.65, 0.15, 1)
        end
    else
        if altFrame.wasWaiting then
            altFrame.wasWaiting = false
            local wasCap = altFrame.waitWasCap
            altFrame.waitWasCap = false
            local mainName = (hasSession and s.shortName) or "your main"
            local instName = (hasSession and s.instanceName) or "instance"
            if wasCap then
                ns.PrintAddonMsg(string.format("|cff55ff55Lockout cleared (%d/%d)! Safe to reset %s and log back into %s.|r", accCount, ns.INSTANCE_CAP, instName, mainName))
                if hasSession then
                    s.notifiedLeader = true
                end
            elseif hasSession and s.resetConfirmed then
                ns.PrintAddonMsg(string.format("|cff55ff55Pacing wait complete (%d/%d)! Safe to log back into %s.|r", accCount, ns.INSTANCE_CAP, mainName))
            else
                ns.PrintAddonMsg(string.format("|cff55ff55Pacing wait complete (%d/%d)! Reset %s and log back into %s.|r", accCount, ns.INSTANCE_CAP, instName, mainName))
            end
        end
        if hasSession and not s.resetConfirmed then
            loginLine:SetText(string.format("Log In: |cff55ff55Safe after reset|r |cffaaaaaa(%d/%d)|r", accCount, ns.INSTANCE_CAP))
            ns.SetButtonRestBorder(logoutBtn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        else
            loginLine:SetText(string.format("Log In: |cff55ff55SAFE TO LOG IN NOW!|r |cffaaaaaa(%d/%d)|r", accCount, ns.INSTANCE_CAP))
            ns.SetButtonRestBorder(logoutBtn, 0.25, 0.90, 0.25, 1)
        end
    end
end

function ns.ToggleAltResetHelper()
    if InCombatLockdown and InCombatLockdown() then
        ns.PrintAddonMsg("Cannot toggle Alt Reset Helper while in combat.")
        return
    end
    ns.CreateAltResetHelper()
    if altFrame:IsShown() then
        altFrame.manualShown = false
        if ns.db and ns.db.altResetSession and ns.db.altResetSession.logoutTime then
            st.dismissedAltSessionTime = ns.db.altResetSession.logoutTime
        end
        altFrame:Hide()
    else
        altFrame.manualShown = true
        altFrame:Show()
        ns.UpdateAltResetHelper()
    end
end

ns.RegisterInitCallback(function()
    ns.CreateAltResetHelper()
end)
