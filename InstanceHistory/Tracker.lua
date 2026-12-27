local _, ns = ...

local st = ns.state

local frame = CreateFrame("Frame", "InstanceHistoryFrame", UIParent)
frame:SetSize(260, 52)
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:RegisterForDrag("LeftButton")
ns.trackerFrame = frame

local barContainer = CreateFrame("Frame", nil, frame)
barContainer:SetPoint("BOTTOM", frame, "BOTTOM", 0, 0)
barContainer:SetSize(260, 16)

local textTop = frame:CreateFontString(nil, "OVERLAY")
textTop:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
textTop:SetTextColor(0.95, 0.95, 0.95, 1)
textTop:SetShadowColor(0, 0, 0, 1)
textTop:SetShadowOffset(1, -1)
textTop:SetPoint("BOTTOM", barContainer, "TOP", 0, 4)

local unlockLabel = frame:CreateFontString(nil, "OVERLAY")
unlockLabel:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
unlockLabel:SetPoint("BOTTOM", textTop, "TOP", 0, 2)
unlockLabel:SetText("[InstanceHistory Unlocked - Drag to Move]")
unlockLabel:Hide()

local border = barContainer:CreateTexture(nil, "BACKGROUND", nil, -2)
border:SetAllPoints(barContainer)
border:SetColorTexture(0, 0, 0, 1)

local barBg = barContainer:CreateTexture(nil, "BACKGROUND", nil, -1)
barBg:SetPoint("TOPLEFT", barContainer, "TOPLEFT", 1, -1)
barBg:SetPoint("BOTTOMRIGHT", barContainer, "BOTTOMRIGHT", -1, 1)
barBg:SetTexture(ns.DEFAULT_BAR_TEX)
barBg:SetVertexColor(0.18, 0.18, 0.18, 0.92)

local barFill = barContainer:CreateTexture(nil, "ARTWORK", nil, 0)
barFill:SetPoint("TOPRIGHT", barContainer, "TOPRIGHT", -1, -1)
barFill:SetPoint("BOTTOMRIGHT", barContainer, "BOTTOMRIGHT", -1, 1)
barFill:SetTexture(ns.DEFAULT_BAR_TEX)
barFill:SetVertexColor(0.76, 0.76, 0.76, 0.95)

local ticks = {}
local function GetTick(index)
    if not ticks[index] then
        local tick = barContainer:CreateTexture(nil, "OVERLAY", nil, 2)
        tick:SetColorTexture(0, 0, 0, 1)
        tick:SetWidth(2)
        ticks[index] = tick
    end
    return ticks[index]
end

local function CheckAdvancedCombatLogCVar()
    if st.warnedAdvancedLog then return end
    local getter = (C_CVar and C_CVar.GetCVar) or GetCVar
    if type(getter) ~= "function" then return end
    local ok, val = pcall(getter, "advancedCombatLogging")
    if ok and ns.IsAccessibleString(val) and val ~= "1" then
        st.warnedAdvancedLog = true
        ns.PrintAddonMsg("|cffffcc00Tip:|r Advanced Combat Logging is OFF. Enable it in Options -> Network (or /console advancedCombatLogging 1) for full raid logs.")
    end
end

function ns.UpdateAutoCombatLog(force)
    local db = ns.db
    if not db or type(LoggingCombat) ~= "function" then return end

    local inInstance, instanceType = IsInInstance()
    if ns.IsSecret(inInstance) or ns.IsSecret(instanceType) then return end

    local matchedRaid = nil
    if inInstance and instanceType == "raid" then
        local name, _, _, _, _, _, _, instanceMapID = GetInstanceInfo()
        if not ns.IsAccessibleString(name) or name == "" then
            C_Timer.After(0.5, function()
                ns.UpdateAutoCombatLog(force)
            end)
            return
        end
        matchedRaid = ns.GetMatchedAutoLogRaid(instanceType, name, instanceMapID)
    end

    local shouldLog = db.autoLogRaids
        and matchedRaid ~= nil
        and db.autoLogWhitelist
        and db.autoLogWhitelist[matchedRaid.key]

    if shouldLog then
        local alreadyInSameZone = (st.lastAutoLogZoneKey == matchedRaid.key)
        st.lastAutoLogZoneKey = matchedRaid.key

        if not force and alreadyInSameZone then
            return
        end

        local currentlyLogging = ns.IsCombatLoggingEnabled()
        if not currentlyLogging then
            pcall(LoggingCombat, true)
            if ns.IsCombatLoggingEnabled() then
                st.autoLoggingActive = true
                st.autoLoggedRaidName = matchedRaid.name
                db.autoLogActiveSession = matchedRaid.name
                ns.PrintAddonMsg(string.format("|cff55ff55Combat logging ENABLED|r for |cffffffff%s|r.", matchedRaid.name))
                CheckAdvancedCombatLogCVar()
            end
        else
            if db.autoLogActiveSession == matchedRaid.name or st.autoLoggingActive then
                st.autoLoggingActive = true
                st.autoLoggedRaidName = matchedRaid.name
            end
            ns.PrintAddonMsg(string.format("|cff55ff55Combat logging ACTIVE|r for |cffffffff%s|r.", matchedRaid.name))
            CheckAdvancedCombatLogCVar()
        end
    else
        st.lastAutoLogZoneKey = nil
        if st.autoLoggingActive or db.autoLogActiveSession then
            local prevName = st.autoLoggedRaidName or db.autoLogActiveSession or "raid"
            st.autoLoggingActive = false
            st.autoLoggedRaidName = nil
            db.autoLogActiveSession = nil
            if ns.IsCombatLoggingEnabled() then
                pcall(LoggingCombat, false)
                ns.PrintAddonMsg(string.format("|cffff5555Combat logging DISABLED|r (left %s).", prevName))
            end
        end
    end
end

function ns.CollectGroupMemberShortNames(includeSelf)
    local members = {}
    local count = 0
    local selfName = ns.GetShortName(UnitName("player"))

    local function AddName(n)
        local short = ns.GetShortName(n)
        if short and short ~= "" and short ~= "Unknown" and (includeSelf or short ~= selfName) and not members[short] then
            members[short] = true
            count = count + 1
        end
    end

    if includeSelf and selfName then
        AddName(selfName)
    end

    if GetHomePartyInfo then
        local ok, info = pcall(GetHomePartyInfo)
        if ok and type(info) == "table" then
            for _, n in ipairs(info) do
                AddName(n)
            end
        end
    end

    if IsInRaid() then
        local num = GetNumGroupMembers() or 0
        for i = 1, num do
            AddName(UnitName("raid" .. i))
        end
    elseif IsInGroup() then
        for i = 1, 4 do
            AddName(UnitName("party" .. i))
        end
    end

    return members, count
end

function ns.RefreshCachedGroupMembers()
    if not IsInGroup() then
        wipe(st.cachedGroupMembers)
        st.cachedGroupMemberCount = 0
        return
    end
    local members, count = ns.CollectGroupMemberShortNames(false)
    if count > 0 then
        wipe(st.cachedGroupMembers)
        for name in pairs(members) do
            st.cachedGroupMembers[name] = true
        end
        st.cachedGroupMemberCount = count
    end
end

function ns.GetEffectiveOtherGroupMembers()
    if not IsInGroup() then
        return nil, 0
    end
    local members, count = ns.CollectGroupMemberShortNames(false)
    if count > 0 then
        return members, count
    end
    if st.cachedGroupMemberCount > 0 then
        return st.cachedGroupMembers, st.cachedGroupMemberCount
    end
    return nil, 0
end

function ns.MarkGroupLeft()
    local db = ns.db
    wipe(st.cachedGroupMembers)
    st.cachedGroupMemberCount = 0
    if db and st.charKey then
        db.lastGroupLeaveByChar[st.charKey] = time()
    end
    if st.currentSessionEntry then
        st.currentSessionEntry.leftGroup = true
    end
end

function ns.RecordResetForGroup(resetName, fromClick, confirmed)
    local db = ns.db
    if not db then return end
    local now = time()
    local selfName = ns.GetShortName(UnitName("player"))

    if fromClick and (now - st.recentResetTime) > 3 then
        wipe(st.recentResetNames)
    end

    if ns.IsAccessibleString(resetName) and resetName ~= "" then
        db.lastResetByName[resetName] = now
    end

    local members = ns.CollectGroupMemberShortNames(true)
    if fromClick then
        local prev = {}
        for name in pairs(members) do
            prev[name] = db.lastResetByChar[name] or false
            db.lastResetByChar[name] = now
        end
        st.resetRollback = {
            time = now,
            prev = prev,
            prevResetTime = db.lastResetTime or 0,
            prevResetSender = db.lastResetSender,
        }
    else
        for name in pairs(members) do
            db.lastResetByChar[name] = now
        end
    end

    db.lastResetTime = now
    if selfName then
        db.lastResetSender = selfName
    end

    if confirmed then
        db.lastLogoutInstance = nil
        if ns.IsAccessibleString(resetName) and resetName ~= "" then
            if (now - st.recentResetTime) > 5 then
                wipe(st.recentResetNames)
            end
            ns.AddUniqueName(st.recentResetNames, resetName)
            st.recentResetTime = now
        end
        if db.altResetSession and db.altResetSession.active and db.altResetSession.char ~= st.charKey then
            db.altResetSession.resetTime = now
            db.altResetSession.resetConfirmed = true
            db.altResetSession.resetNames = db.altResetSession.resetNames or {}
            ns.AddUniqueName(db.altResetSession.resetNames, resetName)
        end
        if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
    end
end

function ns.RollbackFailedReset()
    local db = ns.db
    local rb = st.resetRollback
    if not db or not rb then return end
    if (time() - rb.time) <= 2 then
        for name, oldTime in pairs(rb.prev) do
            db.lastResetByChar[name] = oldTime or nil
        end
        db.lastResetTime = rb.prevResetTime or 0
        db.lastResetSender = rb.prevResetSender
    end
    st.resetRollback = nil
end

local minimapBtn
local MINIMAP_SHAPES = {
    ["ROUND"]                 = { true,  true,  true,  true },
    ["SQUARE"]                = { false, false, false, false },
    ["CORNER-TOPLEFT"]        = { false, false, false, true },
    ["CORNER-TOPRIGHT"]       = { false, false, true,  false },
    ["CORNER-BOTTOMLEFT"]     = { false, true,  false, false },
    ["CORNER-BOTTOMRIGHT"]    = { true,  false, false, false },
    ["SIDE-LEFT"]             = { false, true,  false, true },
    ["SIDE-RIGHT"]            = { true,  false, true,  false },
    ["SIDE-TOP"]              = { false, false, true,  true },
    ["SIDE-BOTTOM"]           = { true,  true,  false, false },
    ["TRICORNER-TOPLEFT"]     = { false, true,  true,  true },
    ["TRICORNER-TOPRIGHT"]    = { true,  false, true,  true },
    ["TRICORNER-BOTTOMLEFT"]  = { true,  true,  false, true },
    ["TRICORNER-BOTTOMRIGHT"] = { true,  true,  true,  false },
}

local function UpdateMinimapButtonPosition()
    local db = ns.db
    if not minimapBtn or not db or not Minimap then return end
    local mw = Minimap:GetWidth()
    local mh = Minimap:GetHeight()
    if ns.IsSecret(mw) or ns.IsSecret(mh) or type(mw) ~= "number" or type(mh) ~= "number" then
        mw, mh = 140, 140
    end

    local angle = math.rad(db.minimapPos or 225)
    local x, y, q = math.cos(angle), math.sin(angle), 1
    if x < 0 then q = q + 1 end
    if y > 0 then q = q + 2 end

    local minimapShape = GetMinimapShape and GetMinimapShape() or "ROUND"
    local quadTable = MINIMAP_SHAPES[minimapShape] or MINIMAP_SHAPES["ROUND"]
    local w = (mw / 2) + 5
    local h = (mh / 2) + 5

    if quadTable[q] then
        x, y = x * w, y * h
    else
        local diagRadiusW = math.sqrt(2 * (w ^ 2)) - 10
        local diagRadiusH = math.sqrt(2 * (h ^ 2)) - 10
        x = math.max(-w, math.min(x * diagRadiusW, w))
        y = math.max(-h, math.min(y * diagRadiusH, h))
    end

    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function ShowMinimapTooltip(self, precomputedActive)
    local db = ns.db
    if not db then return end
    local r, g, b, hex = ns.GetAccentColor()
    local active = precomputedActive or ns.PruneAndGetActiveHistory()
    local count = #active

    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddDoubleLine(
        string.format("|cff%sInstance|rHistory", hex),
        string.format("|cff%s%d/%d|r Locks (1h)", (count >= ns.INSTANCE_CAP and "ff4444" or (count == ns.INSTANCE_WARN and "ffcc00" or hex)), count, ns.INSTANCE_CAP),
        1, 1, 1, 0.85, 0.85, 0.85
    )

    ns.AddActiveLocksToTooltip(active)

    if ns.IsCombatLoggingEnabled() then
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Combat Log:", st.autoLoggedRaidName or "Active", 0.35, 1, 0.35, 0.9, 0.9, 0.9)
    end

    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine("Left-Click:", "Toggle History Window", r, g, b, 0.9, 0.9, 0.9)
    GameTooltip:AddDoubleLine("Middle-Click:", "Toggle GPH Tracker", r, g, b, 0.9, 0.9, 0.9)
    GameTooltip:AddDoubleLine("Right-Click:", "Open Options", r, g, b, 0.9, 0.9, 0.9)
    GameTooltip:AddDoubleLine("Drag:", "Move Minimap Button", 0.65, 0.65, 0.65, 0.65, 0.65, 0.65)
    GameTooltip:Show()
end

function ns.CreateMinimapButton()
    if minimapBtn or not Minimap then return minimapBtn end

    minimapBtn = CreateFrame("Button", "InstanceHistoryMinimapButton", Minimap)
    minimapBtn:SetSize(31, 31)
    minimapBtn:SetFrameStrata("MEDIUM")
    minimapBtn:SetFrameLevel(8)
    minimapBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    minimapBtn:RegisterForDrag("LeftButton")
    minimapBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = minimapBtn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(21, 21)
    bg:SetPoint("TOPLEFT", minimapBtn, "TOPLEFT", 6, -5)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetVertexColor(0.08, 0.08, 0.08, 0.95)
    minimapBtn.bg = bg

    local accentRing = minimapBtn:CreateTexture(nil, "BORDER")
    accentRing:SetSize(20, 20)
    accentRing:SetPoint("CENTER", bg, "CENTER", 0, 0)
    accentRing:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    minimapBtn.accentRing = accentRing

    local icon = minimapBtn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER", bg, "CENTER", 0, 0)
    icon:SetTexture("Interface\\Icons\\Spell_Nature_TimeStop")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    minimapBtn.icon = icon

    if minimapBtn.CreateMaskTexture then
        local mask = minimapBtn:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end

    local overlay = minimapBtn:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetPoint("TOPLEFT", minimapBtn, "TOPLEFT", 0, 0)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    minimapBtn.overlay = overlay

    local badgeText = minimapBtn:CreateFontString(nil, "OVERLAY")
    badgeText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    badgeText:SetPoint("BOTTOMRIGHT", minimapBtn, "BOTTOMRIGHT", -3, 3)
    badgeText:SetJustifyH("RIGHT")
    minimapBtn.badgeText = badgeText

    minimapBtn:SetScript("OnEnter", function(self)
        self.isHovered = true
        ShowMinimapTooltip(self)
    end)

    minimapBtn:SetScript("OnLeave", function(self)
        self.isHovered = false
        GameTooltip:Hide()
    end)

    minimapBtn:SetScript("OnMouseDown", function(self)
        self.icon:SetPoint("CENTER", self.bg, "CENTER", 1, -1)
    end)

    minimapBtn:SetScript("OnMouseUp", function(self)
        self.icon:SetPoint("CENTER", self.bg, "CENTER", 0, 0)
    end)

    minimapBtn:SetScript("OnDragStart", function(self)
        self:LockHighlight()
        self.icon:SetPoint("CENTER", self.bg, "CENTER", 1, -1)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function()
            local db = ns.db
            if not db then return end
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            if ns.IsSecret(mx) or ns.IsSecret(my) or ns.IsSecret(scale) or not mx or not my or not scale or scale == 0 then
                return
            end
            cx, cy = cx / scale, cy / scale
            db.minimapPos = math.deg(math.atan2(cy - my, cx - mx)) % 360
            UpdateMinimapButtonPosition()
        end)
    end)

    minimapBtn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:UnlockHighlight()
        self.icon:SetPoint("CENTER", self.bg, "CENTER", 0, 0)
    end)

    minimapBtn:SetScript("OnClick", function(_, button)
        if button == "LeftButton" then
            if ns.ToggleHistoryWindow then ns.ToggleHistoryWindow() end
        elseif button == "MiddleButton" then
            if ns.ToggleGPHWindow then ns.ToggleGPHWindow() end
        elseif button == "RightButton" then
            if ns.OpenOptions then ns.OpenOptions() end
        end
    end)

    ns.RegisterThemeCallback(function()
        if not minimapBtn or not ns.db then return end
        local r, g, b = ns.GetAccentColor()
        minimapBtn.accentRing:SetVertexColor(r, g, b, 0.9)
        ns.ApplyConfiguredFont(minimapBtn.badgeText, 10, "OUTLINE")
        UpdateMinimapButtonPosition()
        ns.UpdateMinimapButton()
    end)

    UpdateMinimapButtonPosition()
    return minimapBtn
end

function ns.UpdateMinimapButton(precomputedActive)
    local db = ns.db
    if not db then return end
    if not minimapBtn then
        ns.CreateMinimapButton()
        if not minimapBtn then return end
    end

    if not db.showMinimap then
        minimapBtn:Hide()
        return
    end

    if not minimapBtn:IsShown() then
        minimapBtn:Show()
        UpdateMinimapButtonPosition()
    end

    local active = precomputedActive or ns.PruneAndGetActiveHistory()
    local count = #active
    if count > 0 then
        if count >= ns.INSTANCE_CAP then
            minimapBtn.badgeText:SetTextColor(1, 0.25, 0.25, 1)
        elseif count == ns.INSTANCE_WARN then
            minimapBtn.badgeText:SetTextColor(1, 0.80, 0, 1)
        else
            minimapBtn.badgeText:SetTextColor(0.35, 1, 0.35, 1)
        end
        minimapBtn.badgeText:SetText(tostring(count))
        minimapBtn.badgeText:Show()
    else
        minimapBtn.badgeText:Hide()
    end

    if minimapBtn.isHovered and GameTooltip:GetOwner() == minimapBtn then
        ShowMinimapTooltip(minimapBtn, active)
    end
end

function ns.ResetBarPosition()
    local db = ns.db
    local def = ns.defaults
    if not db then return end
    db.point, db.relativePoint, db.xOfs, db.yOfs = def.point, def.relativePoint, def.xOfs, def.yOfs
    db.altPoint, db.altRelPoint, db.altX, db.altY = def.altPoint, def.altRelPoint, def.altX, def.altY
    ns.ApplyLayout()
    if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper(true) end
end

function ns.ClearActiveHistory()
    local db = ns.db
    if not db then return end
    wipe(db.history)
    st.currentSessionEntry = nil
    ns.UpdateDisplay()
    if ns.UpdateHistoryWindow then ns.UpdateHistoryWindow() end
    if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
end

function ns.ApplyLayout()
    local db = ns.db
    if not db then return end
    local fontPath = ns.ResolveFontPath()
    local texPath  = ns.ResolveTexturePath()
    local outline  = db.fontOutline or "OUTLINE"
    local fontSize = db.fontSize or 12
    local barW     = db.barWidth or 260
    local barH     = db.barHeight or 16
    local r, g, b  = ns.GetAccentColor()

    frame:SetScale(db.scale or 1.0)
    barContainer:SetSize(barW, barH)
    frame:SetSize(math.max(barW, 260), barH + (fontSize * 2) + 14)

    if not textTop:SetFont(fontPath, fontSize, outline) then
        textTop:SetFont(STANDARD_TEXT_FONT, fontSize, outline)
    end
    if not unlockLabel:SetFont(fontPath, math.max(9, fontSize - 2), outline) then
        unlockLabel:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    end
    unlockLabel:SetTextColor(r, g, b, 1)

    barBg:SetTexture(texPath)
    barBg:SetVertexColor(0.18, 0.18, 0.18, 0.92)
    barFill:SetTexture(texPath)
    barFill:SetVertexColor(0.76, 0.76, 0.76, 0.95)

    frame:ClearAllPoints()
    frame:SetPoint(db.point or "CENTER", UIParent, db.relativePoint or "CENTER", db.xOfs or 0, db.yOfs or 180)

    unlockLabel:SetShown(not db.locked)
    frame:EnableMouse((not db.locked) or db.showTooltip)
end

frame:SetScript("OnDragStart", function(self)
    if ns.db and not ns.db.locked then
        self:StartMoving()
    end
end)

frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local db = ns.db
    if db then
        local point, _, relativePoint, xOfs, yOfs = self:GetPoint()
        if not ns.IsSecret(xOfs) and not ns.IsSecret(yOfs) then
            db.point, db.relativePoint = point, relativePoint
            db.xOfs, db.yOfs = math.floor(xOfs + 0.5), math.floor(yOfs + 0.5)
        end
    end
end)

local function ShouldDisplay(activeCount)
    local db = ns.db
    if not db then return false end
    if not db.locked then return true end
    if ns.IsAlwaysShowCharacter() then return true end
    if db.hideInRaid and IsInRaid() then return false end
    if db.onlyMaxLevel and ns.GetSafePlayerLevel() < ns.MAX_LEVEL then return false end
    if db.onlyInGroup and not IsInGroup() then return false end

    local inInstance, instanceType = IsInInstance()
    if not ns.IsSecret(inInstance) and not ns.IsSecret(instanceType) then
        if inInstance and (instanceType == "party" or instanceType == "raid") then
            local instName, _, _, _, _, _, _, instMapID = GetInstanceInfo()
            local matched = ns.GetMatchedVisibilityInstance(instanceType, instName, instMapID)
            if matched and db.visibilityInstances and db.visibilityInstances[matched.key] == false then
                return false
            end
        elseif db.showOutsideInstances == false then
            return false
        end
    end

    return activeCount >= (db.minInstancesToShow or 1)
end

function ns.UpdateDisplay()
    local db = ns.db
    if not db then return end

    local now = time()
    if st.wasInInstance then
        if st.currentFullEntry and st.currentFullEntry.time then
            st.currentFullEntry.duration = math.max(0, now - st.currentFullEntry.time)
        end
        if st.currentSessionEntry and st.currentSessionEntry.time then
            st.currentSessionEntry.duration = math.max(0, now - st.currentSessionEntry.time)
        end
    end

    local active = ns.PruneAndGetActiveHistory()
    local count = #active

    ns.UpdateMinimapButton(active)

    if not ShouldDisplay(count) then
        frame:Hide()
        return
    end
    frame:Show()

    local remainingList = st.remainingList
    wipe(remainingList)
    local isPreview = (count == 0 and not db.locked)

    if isPreview then
        for i, rem in ipairs(ns.PREVIEW_REMAINING) do
            remainingList[i] = rem
        end
        count = #remainingList
    else
        for i, entry in ipairs(active) do
            remainingList[i] = math.max(0, ns.GetEntryExpiryTime(entry, now) - now)
        end
    end

    local innerWidth = math.max(1, (db.barWidth or 260) - 2)
    local innerHeight = math.max(1, (db.barHeight or 16) - 2)

    for _, tick in ipairs(ticks) do
        tick:Hide()
    end

    if count > 0 then
        local oldestRem = remainingList[1]
        local oldestFrac = math.min(1, math.max(0, oldestRem / ns.LOCK_DURATION))

        barFill:Show()
        barFill:SetWidth(math.max(1, innerWidth * (1 - oldestFrac)))

        for i = 1, count do
            local frac = math.min(1, math.max(0, remainingList[i] / ns.LOCK_DURATION))
            local xPos = 1 + (innerWidth * frac)
            local tick = GetTick(i)
            tick:ClearAllPoints()
            tick:SetSize(2, innerHeight)
            tick:SetPoint("LEFT", barContainer, "LEFT", xPos - 1, 0)
            tick:Show()
        end

        local line1 = string.format("You have entered %d %s recently.", count, (count == 1) and "instance" or "instances")
        if db.alwaysShowTimer or count >= (db.maxInstances or ns.INSTANCE_CAP) then
            if (not isPreview) and ns.IsEntryCurrentlyActive(active[1]) then
                textTop:SetText(line1 .. "\nLockout countdown starts when you leave.")
            else
                textTop:SetText(string.format("%s\nMore instances will be available in %s.", line1, ns.FormatTimeRemaining(oldestRem)))
            end
        else
            textTop:SetText(line1)
        end
    else
        barFill:Hide()
        textTop:SetText("You have entered 0 instances recently.")
    end
end

local elapsedAccum = 0
frame:SetScript("OnUpdate", function(_, elapsed)
    elapsedAccum = elapsedAccum + elapsed
    if elapsedAccum >= 0.2 then
        elapsedAccum = 0
        ns.UpdateDisplay()
    end
end)

if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(1, function()
        local db = ns.db
        if db and not frame:IsShown() and #db.history > 0 then
            local active = ns.PruneAndGetActiveHistory()
            ns.UpdateMinimapButton(active)
        end
    end)
end

frame:SetScript("OnEnter", function(self)
    local db = ns.db
    if not db or not db.showTooltip then return end
    local r, g, b = ns.GetAccentColor()
    local active = ns.PruneAndGetActiveHistory()
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Instance History (1h + 2m Buffer)", r, g, b)

    ns.AddActiveLocksToTooltip(active)

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Type /ih history to view Full Dungeon History.", 0.65, 0.65, 0.65)
    if not db.locked then
        GameTooltip:AddLine("Left-Click & Drag to move. Type /ih lock to lock.", r, g, b)
    end
    GameTooltip:Show()
end)

frame:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

function ns.FinalizeCurrentRun(now)
    local db = ns.db
    now = now or time()
    if st.currentSessionEntry then
        st.currentSessionEntry.leftTime = now
        if st.currentSessionEntry.time then
            st.currentSessionEntry.duration = math.max(0, now - st.currentSessionEntry.time)
        end
        if db and db.history then
            table.sort(db.history, ns.SortByLockExpiry)
        end
    end
    if st.currentFullEntry and st.currentFullEntry.time then
        st.currentFullEntry.leftTime = now
        st.currentFullEntry.duration = math.max(0, now - st.currentFullEntry.time)
    end
end

local function RecordNewInstance(name, instanceMapID, difficultyID, difficultyName, timestamp)
    local db = ns.db
    ns.RefreshCharKey()
    local _, playerClass = UnitClass("player")
    if not ns.IsAccessibleString(playerClass) then playerClass = nil end

    local otherMembers = ns.GetEffectiveOtherGroupMembers()
    local entry = {
        name = ns.IsAccessibleString(name) and name or "Instance",
        mapID = not ns.IsSecret(instanceMapID) and instanceMapID or nil,
        difficulty = not ns.IsSecret(difficultyID) and difficultyID or nil,
        difficultyName = ns.IsAccessibleString(difficultyName) and difficultyName or nil,
        time = timestamp or time(),
        leftTime = nil,
        char = st.charKey,
        class = playerClass,
        level = ns.GetSafePlayerLevel(),
        duration = 0,
        wasInGroup = IsInGroup() and true or false,
        groupMembers = ns.CopyStringSet(otherMembers),
        leftGroup = false,
    }
    table.insert(db.history, entry)
    st.currentSessionEntry = entry
    table.sort(db.history, ns.SortByLockExpiry)

    local fullEntry = ns.CloneEntry(entry)
    table.insert(db.fullHistory, fullEntry)
    st.currentFullEntry = fullEntry
    st.pendingReset = false

    local active = ns.PruneAndGetActiveHistory()
    local activeCount = #active
    if db.notifyNearLimit and (activeCount == ns.INSTANCE_WARN or activeCount >= ns.INSTANCE_CAP) then
        if st.initialLoginTime > 0 and (GetTime() - st.initialLoginTime) < 4 then
            C_Timer.After(2.0, function()
                ns.TriggerLimitNotification(activeCount)
            end)
        else
            ns.TriggerLimitNotification(activeCount)
        end
    end

    ns.UpdateDisplay()
    if ns.UpdateHistoryWindow then ns.UpdateHistoryWindow() end
    if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
end

function ns.CheckInstanceStatus(fromLoadingScreen, isReloadingUi, retrySeq)
    local db = ns.db
    if not db then return end
    if retrySeq and retrySeq ~= st.instanceCheckSeq then return end
    ns.RefreshCharKey()

    local inInstance, instanceType = IsInInstance()
    if ns.IsSecret(inInstance) or ns.IsSecret(instanceType) then return end

    local effectiveReload = (isReloadingUi and true or false) or (st.pendingReloadReattach and true or false)
    local isTrackedType = inInstance and (instanceType == "party" or instanceType == "raid")

    if not isTrackedType then
        st.instanceCheckSeq = st.instanceCheckSeq + 1
        st.pendingReloadReattach = false
        db.lastLogoutInstance = nil
        if st.wasInInstance then
            ns.FinalizeCurrentRun(time())
        end
        st.wasInInstance = false
        st.currentSessionEntry = nil
        st.currentFullEntry = nil
        st.currentZoneInTime = nil
        ns.RefreshCachedGroupMembers()
        ns.UpdateAutoCombatLog(false)
        if ns.OnInstanceStateChanged then ns.OnInstanceStateChanged(false, nil, nil) end
        ns.UpdateDisplay()
        if ns.UpdateHistoryWindow then ns.UpdateHistoryWindow() end
        if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
        return
    end

    local name, _, difficultyID, difficultyName, _, _, _, instanceMapID = GetInstanceInfo()
    if not ns.IsAccessibleString(name) or name == "" then
        if effectiveReload then
            st.pendingReloadReattach = true
        end
        local seq = st.instanceCheckSeq
        C_Timer.After(0.5, function()
            ns.CheckInstanceStatus(fromLoadingScreen, effectiveReload, seq)
        end)
        return
    end

    st.instanceCheckSeq = st.instanceCheckSeq + 1

    if ns.IsSecret(difficultyID) then difficultyID = nil end
    if not ns.IsAccessibleString(difficultyName) then difficultyName = nil end
    if ns.IsSecret(instanceMapID) then instanceMapID = nil end

    if (not st.wasInInstance) or fromLoadingScreen then
        st.wasInInstance = true
        st.currentZoneInTime = time()

        local active = ns.PruneAndGetActiveHistory()
        local lastEntry = ns.GetLastCharActiveEntry(active)
        local mapChanged = (lastEntry and lastEntry.mapID and instanceMapID) and (lastEntry.mapID ~= instanceMapID) or false
        local diffChanged = (lastEntry and lastEntry.difficulty and difficultyID) and (lastEntry.difficulty ~= difficultyID) or false
        local isDifferentInstance = (not lastEntry) or mapChanged or diffChanged or (lastEntry.name ~= name)

        local logoutInst = db.lastLogoutInstance
        local loggedOutInSameInstance = false
        if logoutInst and logoutInst.char == st.charKey and lastEntry then
            local sameName = (logoutInst.name and logoutInst.name == name)
            local sameMap = (logoutInst.mapID and instanceMapID and logoutInst.mapID == instanceMapID)
            local sameEntry = (not logoutInst.entryTime) or (logoutInst.entryTime == lastEntry.time)
            if (sameName or sameMap) and sameEntry then
                loggedOutInSameInstance = true
                if logoutInst.wasReload then
                    effectiveReload = true
                end
            end
        end

        st.pendingReloadReattach = false
        db.lastLogoutInstance = nil

        local wasReset = false
        local isDifferentGroup = false

        if not effectiveReload then
            wasReset = st.pendingReset
            if lastEntry and lastEntry.time then
                if not wasReset then
                    local myShortName = ns.GetShortName(st.charKey)
                    local nameResetTime = db.lastResetByName and db.lastResetByName[name]
                    local charResetTime = db.lastResetByChar and myShortName and db.lastResetByChar[myShortName]
                    local globalResetTime = db.lastResetTime or 0
                    local senderInGroup = false
                    if db.lastResetSender and IsInGroup() then
                        local members = ns.CollectGroupMemberShortNames(true)
                        senderInGroup = members[db.lastResetSender] and true or false
                    end

                    if (nameResetTime and nameResetTime > lastEntry.time)
                        or (charResetTime and charResetTime > lastEntry.time)
                        or (globalResetTime > lastEntry.time and (senderInGroup or IsInGroup())) then
                        wasReset = true
                    end
                end

                if (not wasReset) and (not loggedOutInSameInstance) then
                    local currentMembers, currentCount = ns.GetEffectiveOtherGroupMembers()
                    local inGroupNow = IsInGroup() and true or false
                    local prevMembers = lastEntry.groupMembers
                    local prevHasMembers = prevMembers and next(prevMembers) ~= nil
                    local leftGroupTime = db.lastGroupLeaveByChar and db.lastGroupLeaveByChar[st.charKey] or 0
                    local didLeaveGroup = lastEntry.leftGroup or (leftGroupTime > lastEntry.time)

                    if prevHasMembers and currentCount > 0 then
                        if not ns.HasGroupOverlap(prevMembers, currentMembers) then
                            isDifferentGroup = true
                        end
                    elseif didLeaveGroup then
                        isDifferentGroup = true
                    elseif lastEntry.wasInGroup and not inGroupNow then
                        isDifferentGroup = true
                    elseif (not lastEntry.wasInGroup) and inGroupNow then
                        if not ns.IsSafeGroupLeader() then
                            isDifferentGroup = true
                        end
                    end
                end
            end
        end

        if isDifferentInstance or ((not effectiveReload) and (wasReset or isDifferentGroup)) then
            ns.FinalizeCurrentRun(st.currentZoneInTime)
            RecordNewInstance(name, instanceMapID, difficultyID, difficultyName, st.currentZoneInTime)
        else
            st.currentSessionEntry = lastEntry
            st.currentSessionEntry.name = name
            if instanceMapID then st.currentSessionEntry.mapID = instanceMapID end
            if difficultyID then st.currentSessionEntry.difficulty = difficultyID end
            st.currentSessionEntry.leftTime = nil
            st.currentSessionEntry.exitTime = nil
            if IsInGroup() then
                st.currentSessionEntry.wasInGroup = true
                if not st.currentSessionEntry.groupMembers or not next(st.currentSessionEntry.groupMembers) then
                    local currentMembers = ns.GetEffectiveOtherGroupMembers()
                    st.currentSessionEntry.groupMembers = ns.CopyStringSet(currentMembers)
                end
            end
            st.currentFullEntry = ns.FindFullEntry("time", lastEntry.time, lastEntry.char)
            if st.currentFullEntry then
                st.currentFullEntry.name = name
                st.currentFullEntry.leftTime = nil
                st.currentFullEntry.exitTime = nil
            end
            table.sort(db.history, ns.SortByLockExpiry)
        end
    else
        st.pendingReloadReattach = false
        db.lastLogoutInstance = nil
    end

    ns.UpdateAutoCombatLog(false)
    if ns.OnInstanceStateChanged then ns.OnInstanceStateChanged(true, instanceType, name) end
    ns.UpdateDisplay()
    if ns.UpdateHistoryWindow then ns.UpdateHistoryWindow() end
    if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
end

if type(ResetInstances) == "function" and hooksecurefunc then
    hooksecurefunc("ResetInstances", function()
        st.pendingReset = true
        ns.RecordResetForGroup(nil, true, false)
    end)
end

if hooksecurefunc then
    if type(ReloadUI) == "function" then
        hooksecurefunc("ReloadUI", function()
            st.reloadingUI = true
        end)
    end
    if C_UI and type(C_UI.Reload) == "function" then
        hooksecurefunc(C_UI, "Reload", function()
            st.reloadingUI = true
        end)
    end
end

local function MatchNaowhInstanceNotice(text)
    if not text:find("Naowh", 1, true)
        and not text:find("naowh", 1, true)
        and not text:find("instances this hour", 1, true) then
        return false
    end

    local plain = text
        :gsub("|c%x%x%x%x%x%x%x%x", "")
        :gsub("|cn[^:]+:", "")
        :gsub("|r", "")
        :gsub("|[TtAa][^|]*|[TtAa]", "")
        :gsub("|H[^|]*|h", "")
        :gsub("|h", "")
        :gsub("%s+", " ")
    local lower = plain:lower()

    if not lower:find("naowh forever", 1, true) then
        return false
    end

    return lower:find("instances this hour", 1, true) ~= nil
        or lower:find("instance this hour", 1, true) ~= nil
        or lower:find("a new instance will not let you in", 1, true) ~= nil
        or lower:find("the next one frees in", 1, true) ~= nil
        or lower:find("instances per hour", 1, true) ~= nil
        or lower:find("instance lockout", 1, true) ~= nil
        or lower:find("used %d+ of %d+ instance") ~= nil
end

local function IsNaowhInstanceNotice(text)
    if not ns.IsAccessibleString(text) then
        return false
    end
    local ok, matched = pcall(MatchNaowhInstanceNotice, text)
    return ok and matched and true or false
end

local function HookChatFrameForNaowhFilter(cf)
    if not cf or cf._ihNaowhFilterHooked or type(cf.AddMessage) ~= "function" then
        return
    end
    local origAddMessage = cf.AddMessage
    cf.AddMessage = function(self, text, ...)
        if IsNaowhInstanceNotice(text) then
            return
        end
        return origAddMessage(self, text, ...)
    end
    cf._ihNaowhFilterHooked = true
end

local function InstallNaowhNotificationFilter()
    local numWindows = (type(NUM_CHAT_WINDOWS) == "number" and NUM_CHAT_WINDOWS) or 10
    for i = 1, numWindows do
        HookChatFrameForNaowhFilter(_G["ChatFrame" .. i])
    end
    HookChatFrameForNaowhFilter(DEFAULT_CHAT_FRAME)
end

ns.RegisterInitCallback(function()
    ns.RefreshCachedGroupMembers()
    ns.CreateMinimapButton()
    InstallNaowhNotificationFilter()
end)

ns.RegisterEventHandler("PLAYER_LOGIN", function()
    InstallNaowhNotificationFilter()
    ns.RefreshCharKey()
    st.wasInGroupLastCheck = IsInGroup() and true or false
    ns.RefreshCachedGroupMembers()
end)

ns.RegisterEventHandler("PLAYER_ENTERING_WORLD", function(_, isInitialLogin, isReloadingUi)
    if (not ns.IsSecret(isInitialLogin)) and isInitialLogin then
        st.initialLoginTime = GetTime()
    end
    local reloading = (not ns.IsSecret(isReloadingUi)) and (isReloadingUi and true or false) or false
    if reloading then
        st.pendingReloadReattach = true
    end
    ns.RefreshCharKey()
    st.wasInGroupLastCheck = IsInGroup() and true or false
    ns.RefreshCachedGroupMembers()
    if ns.db and ns.db.useClassColor then
        ns.RefreshTheme()
    end
    ns.CheckInstanceStatus(true, reloading)
    if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
end)

ns.RegisterEventHandler("ZONE_CHANGED_NEW_AREA", function()
    ns.RefreshCharKey()
    if ns.db and ns.db.useClassColor then
        ns.RefreshTheme()
    end
    ns.CheckInstanceStatus(false, st.pendingReloadReattach and true or false)
end)

ns.RegisterEventHandler("UNIT_NAME_UPDATE", function(_, unit)
    if ns.IsAccessibleString(unit) and unit == "player" then
        ns.RefreshCharKey()
        ns.UpdateDisplay()
    end
end)

ns.RegisterEventHandler("PLAYER_LOGOUT", function()
    local db = ns.db
    if st.wasInInstance and db then
        local now = time()
        ns.FinalizeCurrentRun(now)
        db.lastLogoutInstance = {
            char = st.charKey,
            name = st.currentSessionEntry and st.currentSessionEntry.name or nil,
            mapID = st.currentSessionEntry and st.currentSessionEntry.mapID or nil,
            entryTime = st.currentSessionEntry and st.currentSessionEntry.time or nil,
            time = now,
            wasReload = st.reloadingUI and true or false,
        }
        if (not st.reloadingUI) and IsInGroup() then
            local _, playerClass = UnitClass("player")
            if not ns.IsAccessibleString(playerClass) then playerClass = nil end
            db.altResetSession = {
                active = true,
                char = st.charKey,
                shortName = ns.GetShortName(st.charKey),
                class = playerClass,
                mapID = st.currentSessionEntry and st.currentSessionEntry.mapID or nil,
                instanceName = st.currentSessionEntry and st.currentSessionEntry.name or "Instance",
                lastRunDuration = st.currentSessionEntry and st.currentSessionEntry.duration or 0,
                logoutTime = now,
                resetTime = nil,
                resetConfirmed = false,
                resetNames = {},
                notifiedLeader = false,
                seenCap = false,
                latchedPaceTarget = nil,
            }
        end
    end
end)

ns.RegisterEventHandler("GROUP_LEFT", function()
    st.wasInGroupLastCheck = false
    ns.MarkGroupLeft()
    ns.UpdateDisplay()
    if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
end)

local function OnGroupUpdate()
    local inGroupNow = IsInGroup() and true or false
    if not inGroupNow and st.wasInGroupLastCheck then
        ns.MarkGroupLeft()
    else
        ns.RefreshCachedGroupMembers()
        if st.wasInInstance and st.currentSessionEntry and inGroupNow then
            if (time() - (st.currentSessionEntry.time or 0)) <= 15 then
                st.currentSessionEntry.wasInGroup = true
            end
            if st.cachedGroupMemberCount > 0 then
                st.currentSessionEntry.wasInGroup = true
                if not st.currentSessionEntry.groupMembers or not next(st.currentSessionEntry.groupMembers) then
                    st.currentSessionEntry.groupMembers = ns.CopyStringSet(st.cachedGroupMembers)
                end
            end
        end
    end
    st.wasInGroupLastCheck = inGroupNow
    ns.UpdateDisplay()
    if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
end

ns.RegisterEventHandler("GROUP_JOINED", OnGroupUpdate)
ns.RegisterEventHandler("GROUP_ROSTER_UPDATE", OnGroupUpdate)

ns.RegisterEventHandler("PLAYER_LEVEL_UP", function()
    ns.UpdateDisplay()
end)

ns.RegisterEventHandler("CHAT_MSG_SYSTEM", function(_, msg)
    if not ns.IsAccessibleString(msg) then return end
    local db = ns.db

    local resetName = ns.PAT_RESET_SUCCESS and msg:match(ns.PAT_RESET_SUCCESS)
    if resetName then
        st.pendingReset = true
        ns.RecordResetForGroup(resetName, false, true)
        local channel = ns.GetGroupChatChannel()
        if channel and not IsInInstance() and C_ChatInfo and C_ChatInfo.SendAddonMessage then
            pcall(C_ChatInfo.SendAddonMessage, "InstHist", "RESET", channel)
        end
        if db and db.announceReset then
            ns.SendGroupChat(msg)
        end
    elseif (ns.PAT_RESET_FAILED and msg:match(ns.PAT_RESET_FAILED))
        or (ns.PAT_RESET_OFFLINE and msg:match(ns.PAT_RESET_OFFLINE))
        or (ns.PAT_RESET_ZONING and msg:match(ns.PAT_RESET_ZONING)) then
        st.pendingReset = false
        ns.RollbackFailedReset()
        if db and db.announceReset and db.announceFailed then
            ns.SendGroupChat(msg)
        end
    end
end)

local function OnGroupChat(_, msg, sender)
    if not ns.IsAccessibleString(msg) then return end

    local shortSender = ns.IsAccessibleString(sender) and Ambiguate(sender, "none") or nil
    local playerName = UnitName("player")
    local isOtherPlayer = not ns.IsAccessibleString(shortSender)
        or not ns.IsAccessibleString(playerName)
        or shortSender ~= playerName

    if isOtherPlayer and not st.wasInInstance then
        local resetName = ns.PAT_RESET_SUCCESS_LOOSE and msg:match(ns.PAT_RESET_SUCCESS_LOOSE)
        if resetName or msg:lower():find("has been reset", 1, true) then
            st.pendingReset = true
            ns.RecordResetForGroup(resetName, false, true)
        end
    end
end

for _, ev in ipairs({
    "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_INSTANCE_CHAT",
    "CHAT_MSG_INSTANCE_CHAT_LEADER",
}) do
    ns.RegisterEventHandler(ev, OnGroupChat)
end

ns.RegisterEventHandler("CHAT_MSG_ADDON", function(_, prefix, text, _, sender)
    if not ns.IsAccessibleString(prefix) or not ns.IsAccessibleString(text) then return end

    if prefix == "InstHist" and text == "RESET" then
        local shortSender = ns.IsAccessibleString(sender) and Ambiguate(sender, "none") or nil
        local playerName = UnitName("player")
        if not ns.IsAccessibleString(shortSender) or not ns.IsAccessibleString(playerName) or shortSender ~= playerName then
            st.pendingReset = true
            ns.RecordResetForGroup(nil, false, true)
        end
    end
end)
