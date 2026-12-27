local _, ns = ...

local optionsPanel
local optMinimapCB
local optHistLockCB
local optAltHelperCB
local optAutoLogCB
local optAutoLogRaidCBs = {}
local optVisRaidCBs = {}
local optVisDungeonCBs = {}
local optAlwaysShowEditBox
local optAutoPaceCB
local optPacingSlider
local UpdateAutoLogOptionsState
local UpdateVisibilityOptionsState

local function BuildVisibilityTab(visibilityPage, optCheckboxFn)
    local visGenHeader = visibilityPage:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(visGenHeader, 12)
    visGenHeader:SetPoint("TOPLEFT", visibilityPage, "TOPLEFT", 0, 0)
    visGenHeader:SetText("General")

    local cbMaxLevel = optCheckboxFn(
        visibilityPage,
        "Only Show at Max Level (Level 60)",
        "Hides the tracker unless the current character is level 60.",
        function() return ns.db and ns.db.onlyMaxLevel end,
        function(v) if ns.db then ns.db.onlyMaxLevel = v end end
    )
    cbMaxLevel:SetPoint("TOPLEFT", visGenHeader, "BOTTOMLEFT", 0, -6)

    local cbInGroup = optCheckboxFn(
        visibilityPage,
        "Only Show in a Group",
        "Hides the tracker unless you are in a party or raid.",
        function() return ns.db and ns.db.onlyInGroup end,
        function(v) if ns.db then ns.db.onlyInGroup = v end end
    )
    cbInGroup:SetPoint("TOPLEFT", cbMaxLevel, "BOTTOMLEFT", 0, -3)

    local cbHideRaid = optCheckboxFn(
        visibilityPage,
        "Hide in a Raid Group",
        "Hides the 1-hour bar tracker while you are in a raid group.",
        function() return ns.db and ns.db.hideInRaid end,
        function(v) if ns.db then ns.db.hideInRaid = v end end
    )
    cbHideRaid:SetPoint("TOPLEFT", cbInGroup, "BOTTOMLEFT", 0, -3)

    local cbShowOutside = optCheckboxFn(
        visibilityPage,
        "Show Outside Instances",
        "Displays the tracker bar while outside dungeons and raids. Uncheck to only display the tracker inside the enabled instances below.",
        function() return not ns.db or ns.db.showOutsideInstances ~= false end,
        function(v) if ns.db then ns.db.showOutsideInstances = v end end
    )
    cbShowOutside:SetPoint("TOPLEFT", cbHideRaid, "BOTTOMLEFT", 0, -3)

    local alwaysShowLabel = visibilityPage:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(alwaysShowLabel, 11)
    alwaysShowLabel:SetPoint("TOPLEFT", cbShowOutside, "BOTTOMLEFT", 0, -10)
    alwaysShowLabel:SetTextColor(0.9, 0.9, 0.9, 1)
    alwaysShowLabel:SetText("Always Show On Characters")

    local alwaysShowBox = CreateFrame("EditBox", nil, visibilityPage)
    alwaysShowBox:SetSize(256, 22)
    alwaysShowBox:SetPoint("TOPLEFT", alwaysShowLabel, "BOTTOMLEFT", 0, -4)
    alwaysShowBox:SetAutoFocus(false)
    alwaysShowBox:SetMaxLetters(256)
    alwaysShowBox:SetTextInsets(6, 6, 0, 0)
    ns.ApplyConfiguredFont(alwaysShowBox, 11)
    alwaysShowBox:SetTextColor(0.95, 0.95, 0.95, 1)
    ns.SkinElvFrame(alwaysShowBox, { 0.06, 0.06, 0.06, 0.98 }, ns.ELV_BORDER)
    optAlwaysShowEditBox = alwaysShowBox

    local placeholder = alwaysShowBox:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(placeholder, 10)
    placeholder:SetPoint("LEFT", alwaysShowBox, "LEFT", 7, 0)
    placeholder:SetTextColor(0.45, 0.45, 0.45, 1)
    placeholder:SetText("First Last, comma-separated")

    local function UpdateAlwaysShowPlaceholder()
        local txt = alwaysShowBox:GetText()
        local empty = (not ns.IsAccessibleString(txt) or txt == "")
        placeholder:SetShown(empty and not alwaysShowBox:HasFocus())
    end

    local function SaveAlwaysShowChars()
        if not ns.db then return end
        local txt = alwaysShowBox:GetText()
        if ns.IsAccessibleString(txt) then
            ns.db.visibilityAlwaysShowChars = txt
            if ns.UpdateDisplay then ns.UpdateDisplay() end
        end
        UpdateAlwaysShowPlaceholder()
    end

    alwaysShowBox:SetScript("OnShow", function(self)
        self:SetText((ns.db and ns.db.visibilityAlwaysShowChars) or "")
        UpdateAlwaysShowPlaceholder()
    end)

    alwaysShowBox:SetScript("OnEditFocusGained", function(self)
        local r, g, b = ns.GetAccentColor()
        ns.SetElvBorder(self, r, g, b, 1)
        placeholder:Hide()
    end)

    alwaysShowBox:SetScript("OnEditFocusLost", function(self)
        ns.SetElvBorder(self, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        SaveAlwaysShowChars()
    end)

    alwaysShowBox:SetScript("OnTextChanged", function(_, userInput)
        if userInput then
            SaveAlwaysShowChars()
        else
            UpdateAlwaysShowPlaceholder()
        end
    end)

    alwaysShowBox:SetScript("OnEnterPressed", function(self)
        SaveAlwaysShowChars()
        self:ClearFocus()
    end)

    alwaysShowBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    alwaysShowBox:SetScript("OnEnter", function(self)
        local r, g, b = ns.GetAccentColor()
        ns.SetElvBorder(self, r, g, b, 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Always Show On Characters", r, g, b)
        GameTooltip:AddLine("Characters listed here ignore all visibility rules and always display the tracker bar. Supports WoW: Forever first & last names; separate multiple characters with commas (e.g. Mekbank Thorne, Alt Name).", 0.85, 0.85, 0.85, true)
        GameTooltip:Show()
    end)

    alwaysShowBox:SetScript("OnLeave", function(self)
        if not self:HasFocus() then
            ns.SetElvBorder(self, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        end
        GameTooltip:Hide()
    end)

    local visRaidsHeader = visibilityPage:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(visRaidsHeader, 12)
    visRaidsHeader:SetPoint("TOPLEFT", alwaysShowBox, "BOTTOMLEFT", 0, -14)
    visRaidsHeader:SetText("Raids")

    local raidsNoneBtn = ns.CreateElvButton(visibilityPage, "None", 40, 16, function()
        if not ns.db then return end
        ns.db.visibilityInstances = ns.db.visibilityInstances or {}
        for _, raid in ipairs(ns.AUTO_LOG_RAIDS) do
            ns.db.visibilityInstances[raid.key] = false
        end
        if UpdateVisibilityOptionsState then UpdateVisibilityOptionsState() end
        if ns.UpdateDisplay then ns.UpdateDisplay() end
    end, 10)
    raidsNoneBtn:SetPoint("LEFT", visRaidsHeader, "LEFT", 216, 0)

    local raidsAllBtn = ns.CreateElvButton(visibilityPage, "All", 32, 16, function()
        if not ns.db then return end
        ns.db.visibilityInstances = ns.db.visibilityInstances or {}
        for _, raid in ipairs(ns.AUTO_LOG_RAIDS) do
            ns.db.visibilityInstances[raid.key] = true
        end
        if UpdateVisibilityOptionsState then UpdateVisibilityOptionsState() end
        if ns.UpdateDisplay then ns.UpdateDisplay() end
    end, 10)
    raidsAllBtn:SetPoint("RIGHT", raidsNoneBtn, "LEFT", -4, 0)

    local prevRaidAnchor = visRaidsHeader
    for idx, raid in ipairs(ns.AUTO_LOG_RAIDS) do
        local raidKey = raid.key
        local raidName = raid.name
        local raidCB = optCheckboxFn(
            visibilityPage,
            raidName,
            string.format("Show the instance tracker bar while inside %s.", raidName),
            function()
                return not ns.db or not ns.db.visibilityInstances or ns.db.visibilityInstances[raidKey] ~= false
            end,
            function(v)
                if not ns.db then return end
                ns.db.visibilityInstances = ns.db.visibilityInstances or {}
                ns.db.visibilityInstances[raidKey] = v
            end,
            function()
                if UpdateVisibilityOptionsState then UpdateVisibilityOptionsState() end
            end
        )
        raidCB:SetPoint("TOPLEFT", prevRaidAnchor, "BOTTOMLEFT", 0, idx == 1 and -8 or -4)
        optVisRaidCBs[raidKey] = raidCB
        prevRaidAnchor = raidCB
    end

    local dungeonsHeader = visibilityPage:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(dungeonsHeader, 12)
    dungeonsHeader:SetPoint("TOPLEFT", visibilityPage, "TOPLEFT", 278, 0)
    dungeonsHeader:SetText("Dungeons")

    local dungNoneBtn = ns.CreateElvButton(visibilityPage, "None", 40, 16, function()
        if not ns.db then return end
        ns.db.visibilityInstances = ns.db.visibilityInstances or {}
        for _, dung in ipairs(ns.VISIBILITY_DUNGEONS) do
            ns.db.visibilityInstances[dung.key] = false
        end
        if UpdateVisibilityOptionsState then UpdateVisibilityOptionsState() end
        if ns.UpdateDisplay then ns.UpdateDisplay() end
    end, 10)
    dungNoneBtn:SetPoint("TOPRIGHT", visibilityPage, "TOPRIGHT", 0, 1)

    local dungAllBtn = ns.CreateElvButton(visibilityPage, "All", 32, 16, function()
        if not ns.db then return end
        ns.db.visibilityInstances = ns.db.visibilityInstances or {}
        for _, dung in ipairs(ns.VISIBILITY_DUNGEONS) do
            ns.db.visibilityInstances[dung.key] = true
        end
        if UpdateVisibilityOptionsState then UpdateVisibilityOptionsState() end
        if ns.UpdateDisplay then ns.UpdateDisplay() end
    end, 10)
    dungAllBtn:SetPoint("RIGHT", dungNoneBtn, "LEFT", -4, 0)

    local dungBox = CreateFrame("Frame", nil, visibilityPage)
    dungBox:SetPoint("TOPLEFT", dungeonsHeader, "BOTTOMLEFT", 0, -6)
    dungBox:SetPoint("BOTTOMRIGHT", visibilityPage, "BOTTOMRIGHT", 0, 0)
    ns.SkinElvFrame(dungBox, { 0.06, 0.06, 0.06, 0.95 }, ns.ELV_BORDER)

    local dungScroll = CreateFrame("ScrollFrame", nil, dungBox)
    dungScroll:SetPoint("TOPLEFT", dungBox, "TOPLEFT", 2, -2)
    dungScroll:SetPoint("BOTTOMRIGHT", dungBox, "BOTTOMRIGHT", -14, 2)
    dungScroll:EnableMouseWheel(true)

    local ROW_STEP = 22
    local totalContentH = (#ns.VISIBILITY_DUNGEONS * ROW_STEP) + 6

    local dungContent = CreateFrame("Frame", nil, dungScroll)
    dungContent:SetSize(272, totalContentH)
    dungScroll:SetScrollChild(dungContent)

    local dungScrollBar = CreateFrame("Slider", nil, dungBox)
    dungScrollBar:SetOrientation("VERTICAL")
    dungScrollBar:SetPoint("TOPRIGHT", dungBox, "TOPRIGHT", -2, -2)
    dungScrollBar:SetPoint("BOTTOMRIGHT", dungBox, "BOTTOMRIGHT", -2, 2)
    dungScrollBar:SetWidth(10)
    dungScrollBar:SetValueStep(1)
    dungScrollBar:SetObeyStepOnDrag(true)
    ns.SkinElvFrame(dungScrollBar, { 0.04, 0.04, 0.04, 1 }, ns.ELV_BORDER)

    local dungThumb = dungScrollBar:CreateTexture(nil, "OVERLAY")
    dungThumb:SetSize(8, 36)
    dungScrollBar:SetThumbTexture(dungThumb)

    local isUpdatingDungScroll = false

    local function UpdateDungeonScrollLayout()
        local w = dungScroll:GetWidth()
        if not ns.IsSecret(w) and type(w) == "number" and w > 60 then
            dungContent:SetWidth(w)
        end
        local viewH = dungScroll:GetHeight()
        if ns.IsSecret(viewH) or type(viewH) ~= "number" or viewH < 40 then
            viewH = 360
        end
        local maxScroll = math.max(0, totalContentH - viewH)
        local cur = dungScroll:GetVerticalScroll()
        if ns.IsSecret(cur) or type(cur) ~= "number" then cur = 0 end
        cur = math.max(0, math.min(maxScroll, cur))

        isUpdatingDungScroll = true
        dungScrollBar:SetMinMaxValues(0, maxScroll)
        dungScrollBar:SetValue(cur)
        dungScroll:SetVerticalScroll(cur)
        dungScrollBar:SetShown(maxScroll > 0)
        isUpdatingDungScroll = false
    end

    local function OnDungeonMouseWheel(_, delta)
        local viewH = dungScroll:GetHeight()
        if ns.IsSecret(viewH) or type(viewH) ~= "number" or viewH < 40 then
            viewH = 360
        end
        local maxScroll = math.max(0, totalContentH - viewH)
        if maxScroll <= 0 then return end
        local cur = dungScroll:GetVerticalScroll()
        if ns.IsSecret(cur) or type(cur) ~= "number" then cur = 0 end
        local nextVal = math.max(0, math.min(maxScroll, cur - (delta * ROW_STEP * 2)))
        isUpdatingDungScroll = true
        dungScroll:SetVerticalScroll(nextVal)
        dungScrollBar:SetValue(nextVal)
        isUpdatingDungScroll = false
    end

    dungScrollBar:SetScript("OnValueChanged", function(_, value)
        if isUpdatingDungScroll then return end
        dungScroll:SetVerticalScroll(value)
    end)

    dungScroll:SetScript("OnMouseWheel", OnDungeonMouseWheel)
    dungScrollBar:EnableMouseWheel(true)
    dungScrollBar:SetScript("OnMouseWheel", OnDungeonMouseWheel)
    dungBox:SetScript("OnSizeChanged", UpdateDungeonScrollLayout)
    visibilityPage:HookScript("OnShow", function()
        UpdateDungeonScrollLayout()
        alwaysShowBox:SetText((ns.db and ns.db.visibilityAlwaysShowChars) or "")
        UpdateAlwaysShowPlaceholder()
        if UpdateVisibilityOptionsState then UpdateVisibilityOptionsState() end
    end)

    for idx, dung in ipairs(ns.VISIBILITY_DUNGEONS) do
        local dungKey = dung.key
        local dungName = dung.name
        local dungLevels = dung.levels
        local cb = ns.CreateElvCheckbox(
            dungContent,
            dungName,
            string.format("Show the instance tracker bar while inside %s (%s).", dungName, dungLevels),
            function()
                return not ns.db or not ns.db.visibilityInstances or ns.db.visibilityInstances[dungKey] ~= false
            end,
            function(v)
                if not ns.db then return end
                ns.db.visibilityInstances = ns.db.visibilityInstances or {}
                ns.db.visibilityInstances[dungKey] = v
            end,
            function()
                if UpdateVisibilityOptionsState then UpdateVisibilityOptionsState() end
                if ns.UpdateDisplay then ns.UpdateDisplay() end
            end,
            dungLevels
        )
        cb:SetPoint("TOPLEFT", dungContent, "TOPLEFT", 6, -4 - ((idx - 1) * ROW_STEP))
        cb:SetPoint("TOPRIGHT", dungContent, "TOPRIGHT", -6, -4 - ((idx - 1) * ROW_STEP))
        cb:EnableMouseWheel(true)
        cb:SetScript("OnMouseWheel", OnDungeonMouseWheel)
        optVisDungeonCBs[dungKey] = cb
    end

    UpdateVisibilityOptionsState = function()
        visRaidsHeader:SetAlpha(1.0)
        raidsAllBtn:SetAlpha(1.0)
        raidsNoneBtn:SetAlpha(1.0)
        for raidKey, raidCB in pairs(optVisRaidCBs) do
            local enabled = (not ns.db or not ns.db.visibilityInstances or ns.db.visibilityInstances[raidKey] ~= false)
            raidCB:SetAlpha(enabled and 1.0 or 0.45)
            raidCB:Refresh()
        end
        for dungKey, dungCB in pairs(optVisDungeonCBs) do
            local enabled = (not ns.db or not ns.db.visibilityInstances or ns.db.visibilityInstances[dungKey] ~= false)
            dungCB:SetAlpha(enabled and 1.0 or 0.45)
            dungCB:Refresh()
        end
    end

    ns.RegisterThemeCallback(function()
        local r, g, b = ns.GetAccentColor()
        ns.ApplyConfiguredFont(visGenHeader, 12)
        ns.ApplyConfiguredFont(alwaysShowLabel, 11)
        ns.ApplyConfiguredFont(alwaysShowBox, 11)
        ns.ApplyConfiguredFont(placeholder, 10)
        ns.ApplyConfiguredFont(visRaidsHeader, 12)
        ns.ApplyConfiguredFont(dungeonsHeader, 12)
        visGenHeader:SetTextColor(r, g, b, 1)
        visRaidsHeader:SetTextColor(r, g, b, 1)
        dungeonsHeader:SetTextColor(r, g, b, 1)
        dungThumb:SetColorTexture(r, g, b, 0.85)
        if alwaysShowBox:HasFocus() then
            ns.SetElvBorder(alwaysShowBox, r, g, b, 1)
        end
        UpdateVisibilityOptionsState()
    end)

    UpdateDungeonScrollLayout()
end

local function BuildGPHTab(gphPage)
    local leftHeader = gphPage:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(leftHeader, 12)
    leftHeader:SetPoint("TOPLEFT", gphPage, "TOPLEFT", 0, 0)
    leftHeader:SetText("Tracking & Behavior")

    local function GPHCheckbox(label, tooltip, getVal, setVal, extraFn)
        return ns.CreateElvCheckbox(gphPage, label, tooltip, getVal, setVal, function(val)
            if ns.ApplyGPHLayout then ns.ApplyGPHLayout() end
            if extraFn then extraFn(val) end
        end)
    end

    local cbGphLock = GPHCheckbox(
        "Lock GPH Window",
        "Locks the GPH window position and size so it cannot be dragged or resized.",
        function() return ns.db and ns.db.gphLocked end,
        function(v) if ns.db then ns.db.gphLocked = v end end
    )
    cbGphLock:SetPoint("TOPLEFT", leftHeader, "BOTTOMLEFT", 0, -6)
    ns.ui.optGphLockCB = cbGphLock

    local cbGphRawGold = GPHCheckbox(
        "Track Raw Looted Gold",
        "Includes direct coin drops from mobs and chests while ignoring vendor, AH, mail, bank, and trade money changes.",
        function() return not ns.db or ns.db.gphTrackRawGold ~= false end,
        function(v) if ns.db then ns.db.gphTrackRawGold = v end end
    )
    cbGphRawGold:SetPoint("TOPLEFT", cbGphLock, "BOTTOMLEFT", 0, -4)

    local cbGphAutoPause = GPHCheckbox(
        "Auto-Pause Outside Instances",
        "Automatically pauses the GPH timer when leaving a dungeon or raid so vendor runs and alt resets do not lower your GPH.",
        function() return not ns.db or ns.db.gphAutoPauseOutside ~= false end,
        function(v) if ns.db then ns.db.gphAutoPauseOutside = v end end
    )
    cbGphAutoPause:SetPoint("TOPLEFT", cbGphRawGold, "BOTTOMLEFT", 0, -4)

    local cbGphAutoStart = GPHCheckbox(
        "Auto-Start in Dungeons",
        "Automatically starts an idle GPH session when zoning into a 5-man dungeon.",
        function() return ns.db and ns.db.gphAutoStartInInstance end,
        function(v) if ns.db then ns.db.gphAutoStartInInstance = v end end
    )
    cbGphAutoStart:SetPoint("TOPLEFT", cbGphAutoPause, "BOTTOMLEFT", 0, -4)

    local cbGphShowGraph = GPHCheckbox(
        "Show GPH Graph",
        "Displays the live GPH timeline graph beneath the gold-per-hour readout.",
        function() return not ns.db or ns.db.gphShowGraph ~= false end,
        function(v) if ns.db then ns.db.gphShowGraph = v end end,
        function()
            if ns.ui.RefreshGPHOptions then ns.ui.RefreshGPHOptions() end
        end
    )
    cbGphShowGraph:SetPoint("TOPLEFT", cbGphAutoStart, "BOTTOMLEFT", 0, -4)

    local priceDropdown = ns.CreateElvDropdown(
        gphPage,
        "Loot Price Source",
        240,
        "none",
        function() return ns.GPH_PRICE_SOURCES end,
        function()
            local cur = (ns.db and ns.db.gphPriceSource) or "auto"
            for _, opt in ipairs(ns.GPH_PRICE_SOURCES) do
                if opt.value == cur then return opt.name end
            end
            return "Auto (AH -> Vendor)"
        end,
        function(item)
            if ns.db then ns.db.gphPriceSource = item.value end
            if ns.UpdateGPHWindow then ns.UpdateGPHWindow() end
        end
    )
    priceDropdown:SetPoint("TOPLEFT", cbGphShowGraph, "BOTTOMLEFT", 0, -12)

    local qualityDropdown = ns.CreateElvDropdown(
        gphPage,
        "Minimum Loot Quality",
        240,
        "none",
        function() return ns.GPH_QUALITY_OPTIONS end,
        function()
            local cur = (ns.db and ns.db.gphMinQuality) or 0
            for _, opt in ipairs(ns.GPH_QUALITY_OPTIONS) do
                if opt.value == cur then return opt.name end
            end
            return "All Items (Poor+)"
        end,
        function(item)
            if ns.db then ns.db.gphMinQuality = item.value end
        end
    )
    qualityDropdown:SetPoint("TOPLEFT", priceDropdown, "BOTTOMLEFT", 0, -8)

    local rightHeader = gphPage:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(rightHeader, 12)
    rightHeader:SetPoint("TOPLEFT", gphPage, "TOPLEFT", 310, 0)
    rightHeader:SetText("Window & Graph Appearance")

    local gphWidthSlider = ns.CreateElvSlider(
        gphPage,
        "Window Width",
        240, 540, 5,
        function(v) return tostring(v) .. " px" end,
        function() return (ns.db and ns.db.gphWidth) or 310 end,
        function(v) if ns.db then ns.db.gphWidth = v end end,
        function() if ns.ApplyGPHLayout then ns.ApplyGPHLayout() end end
    )
    gphWidthSlider:SetPoint("TOPLEFT", rightHeader, "BOTTOMLEFT", 0, -8)

    local gphGraphHSlider = ns.CreateElvSlider(
        gphPage,
        "Graph Height",
        36, 200, 2,
        function(v) return tostring(v) .. " px" end,
        function() return (ns.db and ns.db.gphGraphHeight) or 76 end,
        function(v) if ns.db then ns.db.gphGraphHeight = v end end,
        function() if ns.ApplyGPHLayout then ns.ApplyGPHLayout() end end
    )
    gphGraphHSlider:SetPoint("TOPLEFT", gphWidthSlider, "BOTTOMLEFT", 0, -6)

    local gphScaleSlider = ns.CreateElvSlider(
        gphPage,
        "Window Scale",
        0.5, 2.0, 0.05,
        function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end,
        function() return (ns.db and ns.db.gphScale) or 1.0 end,
        function(v) if ns.db then ns.db.gphScale = v end end,
        function() if ns.ApplyGPHLayout then ns.ApplyGPHLayout() end end
    )
    gphScaleSlider:SetPoint("TOPLEFT", gphGraphHSlider, "BOTTOMLEFT", 0, -6)

    local gphAlphaSlider = ns.CreateElvSlider(
        gphPage,
        "Background Opacity",
        0.15, 1.0, 0.05,
        function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end,
        function() return (ns.db and ns.db.gphBgAlpha) or 0.92 end,
        function(v) if ns.db then ns.db.gphBgAlpha = v end end,
        function() if ns.ApplyGPHLayout then ns.ApplyGPHLayout() end end
    )
    gphAlphaSlider:SetPoint("TOPLEFT", gphScaleSlider, "BOTTOMLEFT", 0, -6)

    local cbGphUseAccent = GPHCheckbox(
        "Use Addon Accent Color for Graph",
        "Matches the GPH graph line and fill to your current InstanceHistory accent or class color.",
        function() return ns.db and ns.db.gphUseAccentColor end,
        function(v) if ns.db then ns.db.gphUseAccentColor = v end end,
        function()
            if ns.ui.RefreshGPHOptions then ns.ui.RefreshGPHOptions() end
        end
    )
    cbGphUseAccent:SetPoint("TOPLEFT", gphAlphaSlider, "BOTTOMLEFT", 0, -8)

    local gphSwatchBtn = CreateFrame("Button", nil, gphPage)
    gphSwatchBtn:SetSize(145, 22)
    gphSwatchBtn:SetPoint("TOPLEFT", cbGphUseAccent, "BOTTOMLEFT", 0, -6)
    ns.SkinElvFrame(gphSwatchBtn, ns.ELV_WIDGET_BG, ns.ELV_BORDER)

    local gphSwatchBox = CreateFrame("Frame", nil, gphSwatchBtn)
    gphSwatchBox:SetSize(14, 14)
    gphSwatchBox:SetPoint("LEFT", gphSwatchBtn, "LEFT", 5, 0)
    ns.SkinElvFrame(gphSwatchBox, ns.ELV_WIDGET_BG, ns.ELV_BORDER)

    local gphSwatchFill = gphSwatchBox:CreateTexture(nil, "ARTWORK")
    gphSwatchFill:SetPoint("TOPLEFT", gphSwatchBox, "TOPLEFT", 1, -1)
    gphSwatchFill:SetPoint("BOTTOMRIGHT", gphSwatchBox, "BOTTOMRIGHT", -1, 1)

    local gphSwatchLabel = gphSwatchBtn:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(gphSwatchLabel, 11)
    gphSwatchLabel:SetPoint("LEFT", gphSwatchBox, "RIGHT", 6, 0)
    gphSwatchLabel:SetTextColor(0.92, 0.92, 0.92, 1)
    gphSwatchLabel:SetText("Pick Graph Color")

    local function UpdateGPHSwatchFill()
        local db = ns.db
        if db and db.gphUseAccentColor then
            local r, g, b = ns.GetAccentColor()
            gphSwatchFill:SetColorTexture(r, g, b, 1)
        elseif db then
            gphSwatchFill:SetColorTexture(db.gphGraphR or 0.95, db.gphGraphG or 0.80, db.gphGraphB or 0.20, 1)
        else
            gphSwatchFill:SetColorTexture(0.95, 0.80, 0.20, 1)
        end
    end

    gphSwatchBtn:SetScript("OnEnter", function(self)
        local r, g, b = ns.GetAccentColor()
        ns.SetElvBorder(self, r, g, b, 1)
        gphSwatchLabel:SetTextColor(r, g, b, 1)
    end)
    gphSwatchBtn:SetScript("OnLeave", function(self)
        ns.SetElvBorder(self, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        gphSwatchLabel:SetTextColor(0.92, 0.92, 0.92, 1)
    end)
    gphSwatchBtn:SetScript("OnClick", function()
        local db = ns.db
        if not db then return end
        local prevR = db.gphGraphR or 0.95
        local prevG = db.gphGraphG or 0.80
        local prevB = db.gphGraphB or 0.20
        ns.OpenColorPicker(prevR, prevG, prevB, function(nr, ng, nb)
            db.gphUseAccentColor = false
            db.gphGraphR, db.gphGraphG, db.gphGraphB = nr, ng, nb
            if ns.ui.RefreshGPHOptions then ns.ui.RefreshGPHOptions() end
            if ns.UpdateGPHWindow then ns.UpdateGPHWindow() end
        end, function(r, g, b)
            db.gphGraphR, db.gphGraphG, db.gphGraphB = r, g, b
            if ns.ui.RefreshGPHOptions then ns.ui.RefreshGPHOptions() end
            if ns.UpdateGPHWindow then ns.UpdateGPHWindow() end
        end)
    end)

    local gphResetColBtn = ns.CreateElvButton(gphPage, "Default", 80, 22, function()
        local db = ns.db
        if not db then return end
        db.gphUseAccentColor = false
        db.gphGraphR = ns.defaults.gphGraphR
        db.gphGraphG = ns.defaults.gphGraphG
        db.gphGraphB = ns.defaults.gphGraphB
        if ns.ui.RefreshGPHOptions then ns.ui.RefreshGPHOptions() end
        if ns.UpdateGPHWindow then ns.UpdateGPHWindow() end
    end)
    gphResetColBtn:SetPoint("LEFT", gphSwatchBtn, "RIGHT", 5, 0)

    local toggleGphBtn = ns.CreateElvButton(gphPage, "Toggle GPH (/ih gph)", 148, 24, function()
        if ns.ToggleGPHWindow then ns.ToggleGPHWindow() end
    end)
    toggleGphBtn:SetPoint("BOTTOMLEFT", gphPage, "BOTTOMLEFT", 0, 0)

    local startPauseBtn = ns.CreateElvButton(gphPage, "Start / Pause", 106, 24, function()
        if ns.ToggleGPHPause then ns.ToggleGPHPause() end
    end)
    startPauseBtn:SetPoint("LEFT", toggleGphBtn, "RIGHT", 8, 0)

    local resetSessBtn = ns.CreateElvButton(gphPage, "Reset Session", 110, 24, function()
        if ns.ResetGPHSession then ns.ResetGPHSession() end
        ns.PrintAddonMsg("GPH session reset.")
    end)
    resetSessBtn:SetPoint("LEFT", startPauseBtn, "RIGHT", 8, 0)

    local resetGphPosBtn = ns.CreateElvButton(gphPage, "Reset GPH Pos", 114, 24, function()
        if ns.ResetGPHPosition then ns.ResetGPHPosition() end
        if ns.ui.RefreshGPHOptions then ns.ui.RefreshGPHOptions() end
        ns.PrintAddonMsg("GPH window position and size reset.")
    end)
    resetGphPosBtn:SetPoint("LEFT", resetSessBtn, "RIGHT", 8, 0)

    local function RefreshGPHOptions()
        local r, g, b = ns.GetAccentColor()
        ns.ApplyConfiguredFont(leftHeader, 12)
        ns.ApplyConfiguredFont(rightHeader, 12)
        ns.ApplyConfiguredFont(gphSwatchLabel, 11)
        leftHeader:SetTextColor(r, g, b, 1)
        rightHeader:SetTextColor(r, g, b, 1)

        cbGphLock:Refresh()
        cbGphRawGold:Refresh()
        cbGphAutoPause:Refresh()
        cbGphAutoStart:Refresh()
        cbGphShowGraph:Refresh()
        cbGphUseAccent:Refresh()
        priceDropdown.Refresh()
        qualityDropdown.Refresh()
        gphWidthSlider.Refresh()
        gphGraphHSlider.Refresh()
        gphScaleSlider.Refresh()
        gphAlphaSlider.Refresh()

        local showGraph = (not ns.db) or (ns.db.gphShowGraph ~= false)
        gphGraphHSlider:SetAlpha(showGraph and 1.0 or 0.45)
        local useAccent = ns.db and ns.db.gphUseAccentColor
        gphSwatchBtn:SetAlpha(useAccent and 0.45 or 1.0)
        UpdateGPHSwatchFill()
    end

    ns.ui.RefreshGPHOptions = RefreshGPHOptions
    ns.RegisterThemeCallback(RefreshGPHOptions)
    gphPage:HookScript("OnShow", RefreshGPHOptions)
end

function ns.CreateOptionsPanel()
    if optionsPanel then return optionsPanel end

    optionsPanel = CreateFrame("Frame", "InstanceHistoryOptionsPanel", UIParent)
    optionsPanel.name = "InstanceHistory"
    ns.optionsPanel = optionsPanel

    local canvas = CreateFrame("Frame", nil, optionsPanel)
    canvas:SetPoint("TOPLEFT", optionsPanel, "TOPLEFT", 4, -4)
    canvas:SetPoint("BOTTOMRIGHT", optionsPanel, "BOTTOMRIGHT", -4, 4)
    ns.SkinElvFrame(canvas, ns.ELV_BG, ns.ELV_BORDER)

    local title = canvas:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(title, 16)
    title:SetPoint("TOPLEFT", canvas, "TOPLEFT", 16, -16)

    local subtitle = canvas:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(subtitle, 11)
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    subtitle:SetTextColor(0.7, 0.7, 0.7, 1)
    subtitle:SetText("Hourly instance lock tracker (5/hr cap, 1h+2m from exit), full run log (/ih history), raid auto-logger & GPH (/ih gph).")

    local activeTabKey = "tracker"
    local tabButtons = {}
    local tabPages = {}

    local function UpdateTabStyles()
        local r, g, b = ns.GetAccentColor()
        for key, btn in pairs(tabButtons) do
            local isActive = (key == activeTabKey)
            ns.ApplyConfiguredFont(btn.label, 11)
            if isActive then
                btn._elvBg:SetColorTexture(0.15, 0.15, 0.15, 1)
                ns.SetElvBorder(btn, r, g, b, 1)
                btn.label:SetTextColor(r, g, b, 1)
                btn.accentBar:SetColorTexture(r, g, b, 1)
                btn.accentBar:Show()
            else
                btn._elvBg:SetColorTexture(0.10, 0.10, 0.10, 1)
                ns.SetElvBorder(btn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
                btn.label:SetTextColor(0.75, 0.75, 0.75, 1)
                btn.accentBar:Hide()
            end
        end
    end

    local function SelectTab(key)
        ns.CloseActiveDropdown()
        if optAlwaysShowEditBox and optAlwaysShowEditBox:HasFocus() then
            optAlwaysShowEditBox:ClearFocus()
        end
        activeTabKey = key
        for k, page in pairs(tabPages) do
            page:SetShown(k == key)
        end
        UpdateTabStyles()
    end

    local function CreateOptionsTab(key, labelText, width)
        local btn = CreateFrame("Button", nil, canvas)
        btn:SetSize(width or 92, 22)
        ns.SkinElvFrame(btn, ns.ELV_WIDGET_BG, ns.ELV_BORDER)

        local label = btn:CreateFontString(nil, "OVERLAY")
        ns.ApplyConfiguredFont(label, 11)
        label:SetPoint("CENTER", btn, "CENTER", 0, 0)
        label:SetText(labelText)
        btn.label = label

        local accentBar = btn:CreateTexture(nil, "OVERLAY")
        accentBar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 0)
        accentBar:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 0)
        accentBar:SetHeight(2)
        accentBar:Hide()
        btn.accentBar = accentBar

        btn:SetScript("OnEnter", function(self)
            if activeTabKey == key then return end
            local r, g, b = ns.GetAccentColor()
            self._elvBg:SetColorTexture(0.14, 0.14, 0.14, 1)
            ns.SetElvBorder(self, r, g, b, 0.75)
            label:SetTextColor(0.95, 0.95, 0.95, 1)
        end)

        btn:SetScript("OnLeave", function()
            UpdateTabStyles()
        end)

        btn:SetScript("OnClick", function()
            SelectTab(key)
        end)

        tabButtons[key] = btn
        return btn
    end

    local tabTracker = CreateOptionsTab("tracker", "Tracker", 92)
    tabTracker:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -10)

    local tabVisibility = CreateOptionsTab("visibility", "Visibility", 92)
    tabVisibility:SetPoint("LEFT", tabTracker, "RIGHT", 6, 0)

    local tabAutoLog = CreateOptionsTab("autolog", "Auto Log", 92)
    tabAutoLog:SetPoint("LEFT", tabVisibility, "RIGHT", 6, 0)

    local tabGPH = CreateOptionsTab("gph", "GPH", 92)
    tabGPH:SetPoint("LEFT", tabAutoLog, "RIGHT", 6, 0)

    local headerLine = canvas:CreateTexture(nil, "ARTWORK")
    headerLine:SetPoint("TOPLEFT", tabTracker, "BOTTOMLEFT", 0, -6)
    headerLine:SetPoint("RIGHT", canvas, "RIGHT", -16, 0)
    headerLine:SetHeight(1)

    local function CreateTabPage()
        local page = CreateFrame("Frame", nil, canvas)
        page:SetPoint("TOPLEFT", headerLine, "BOTTOMLEFT", 0, -10)
        page:SetPoint("BOTTOMRIGHT", canvas, "BOTTOMRIGHT", -16, 14)
        page:Hide()
        return page
    end

    local trackerPage = CreateTabPage()
    trackerPage:Show()
    tabPages.tracker = trackerPage

    local visibilityPage = CreateTabPage()
    tabPages.visibility = visibilityPage

    local autoLogPage = CreateTabPage()
    tabPages.autolog = autoLogPage

    local gphPage = CreateTabPage()
    tabPages.gph = gphPage

    local col1Header = trackerPage:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(col1Header, 12)
    col1Header:SetPoint("TOPLEFT", trackerPage, "TOPLEFT", 0, 0)
    col1Header:SetText("General")

    local function OptCheckbox(parentFrame, label, tooltip, getVal, setVal, extraFn)
        return ns.CreateElvCheckbox(parentFrame, label, tooltip, getVal, setVal, function(val)
            if ns.ApplyLayout then ns.ApplyLayout() end
            if ns.UpdateDisplay then ns.UpdateDisplay() end
            if extraFn then extraFn(val) end
        end)
    end

    local cbMinimap = OptCheckbox(
        trackerPage,
        "Show Minimap Button",
        "Displays a draggable minimap button. Left-Click: History, Middle-Click: GPH, Right-Click: Options.",
        function() return ns.db and ns.db.showMinimap end,
        function(v) if ns.db then ns.db.showMinimap = v end end,
        function()
            if ns.UpdateMinimapButton then ns.UpdateMinimapButton() end
        end
    )
    cbMinimap:SetPoint("TOPLEFT", col1Header, "BOTTOMLEFT", 0, -6)
    optMinimapCB = cbMinimap

    local cb1 = OptCheckbox(
        trackerPage,
        "Lock Bar Tracker Position",
        "Locks the 1-hour bar tracker in place. Uncheck to drag it anywhere on screen.",
        function() return ns.db and ns.db.locked end,
        function(v) if ns.db then ns.db.locked = v end end
    )
    cb1:SetPoint("TOPLEFT", cbMinimap, "BOTTOMLEFT", 0, -3)

    local cbHistLock = OptCheckbox(
        trackerPage,
        "Lock History Window (/ih history)",
        "Locks the Full Dungeon History window so it cannot be dragged or resized.",
        function() return ns.db and ns.db.histLocked end,
        function(v) if ns.db then ns.db.histLocked = v end end,
        function()
            if ns.histFrame and ns.histFrame.lockHistCB then
                ns.histFrame.lockHistCB:Refresh()
            end
            if ns.UpdateHistoryWindow then ns.UpdateHistoryWindow() end
        end
    )
    cbHistLock:SetPoint("TOPLEFT", cb1, "BOTTOMLEFT", 0, -3)
    optHistLockCB = cbHistLock
    ns.ui.optHistLockCB = cbHistLock

    local cbAltHelper = OptCheckbox(
        trackerPage,
        "Show Alt Reset Helper (/ih althelper)",
        "Automatically appears on your alt after logging out inside a dungeon to show when it is safe to reset & log back in, with quick Reset and Logout buttons.",
        function() return ns.db and ns.db.showAltResetHelper end,
        function(v) if ns.db then ns.db.showAltResetHelper = v end end,
        function()
            if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
        end
    )
    cbAltHelper:SetPoint("TOPLEFT", cbHistLock, "BOTTOMLEFT", 0, -3)
    optAltHelperCB = cbAltHelper

    local cb4 = OptCheckbox(
        trackerPage,
        "Notify When Approaching Instance Cap",
        "Displays 'You are nearing the instances per hour limit.' when you enter your 4th instance within the hour.",
        function() return ns.db and ns.db.notifyNearLimit end,
        function(v) if ns.db then ns.db.notifyNearLimit = v end end
    )
    cb4:SetPoint("TOPLEFT", cbAltHelper, "BOTTOMLEFT", 0, -3)

    local cb5 = OptCheckbox(
        trackerPage,
        "Announce Resets to Party / Raid",
        "Automatically sends a chat message to party or raid when you reset an instance (like SavedInstances).",
        function() return ns.db and ns.db.announceReset end,
        function(v) if ns.db then ns.db.announceReset = v end end
    )
    cb5:SetPoint("TOPLEFT", cb4, "BOTTOMLEFT", 0, -3)

    local cb6 = OptCheckbox(
        trackerPage,
        "Always Show Expiry Countdown Line",
        "Shows 'More instances will be available in X Mins Y Secs.' based on your oldest instance lock.",
        function() return ns.db and ns.db.alwaysShowTimer end,
        function(v) if ns.db then ns.db.alwaysShowTimer = v end end
    )
    cb6:SetPoint("TOPLEFT", cb5, "BOTTOMLEFT", 0, -3)

    local cb7 = OptCheckbox(
        trackerPage,
        "Track Account-Wide History",
        "Combines recent instance history across all characters on this account instead of only the current character.",
        function() return ns.db and ns.db.accountWide end,
        function(v) if ns.db then ns.db.accountWide = v end end
    )
    cb7:SetPoint("TOPLEFT", cb6, "BOTTOMLEFT", 0, -3)

    local cb8 = OptCheckbox(
        trackerPage,
        "Show Mouseover Tooltip",
        "Displays individual dungeon names and expiration timers when hovering over the bar.",
        function() return ns.db and ns.db.showTooltip end,
        function(v) if ns.db then ns.db.showTooltip = v end end
    )
    cb8:SetPoint("TOPLEFT", cb7, "BOTTOMLEFT", 0, -3)

    local minSlider = ns.CreateElvSlider(
        trackerPage,
        "Minimum Instances to Show",
        0, ns.INSTANCE_CAP, 1,
        tostring,
        function() return (ns.db and ns.db.minInstancesToShow) or 1 end,
        function(v) if ns.db then ns.db.minInstancesToShow = v end end
    )
    minSlider:SetPoint("TOPLEFT", cb8, "BOTTOMLEFT", 0, -10)

    local scaleSlider = ns.CreateElvSlider(
        trackerPage,
        "Frame Scale",
        0.5, 2.0, 0.05,
        function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end,
        function() return (ns.db and ns.db.scale) or 1.0 end,
        function(v) if ns.db then ns.db.scale = v end end
    )
    scaleSlider:SetPoint("TOPLEFT", minSlider, "BOTTOMLEFT", 0, -6)

    local col2Header = trackerPage:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(col2Header, 12)
    col2Header:SetPoint("TOPLEFT", trackerPage, "TOPLEFT", 310, 0)
    col2Header:SetText("Appearance & Media")

    local texDropdown = ns.CreateElvDropdown(
        trackerPage,
        "Bar Texture",
        230,
        "texture",
        ns.GetTextureList,
        function() return (ns.db and ns.db.barTextureName) or "Blizzard" end,
        function(item)
            if ns.db then
                ns.db.barTextureName = item.name
                ns.db.barTexturePath = item.path
            end
        end
    )
    texDropdown:SetPoint("TOPLEFT", col2Header, "BOTTOMLEFT", 0, -6)

    local fontDropdown = ns.CreateElvDropdown(
        trackerPage,
        "Font",
        230,
        "font",
        ns.GetFontList,
        function() return (ns.db and ns.db.fontName) or "Friz Quadrata TT" end,
        function(item)
            if ns.db then
                ns.db.fontName = item.name
                ns.db.fontPath = item.path
            end
        end
    )
    fontDropdown:SetPoint("TOPLEFT", texDropdown, "BOTTOMLEFT", 0, -5)

    local outlineDropdown = ns.CreateElvDropdown(
        trackerPage,
        "Font Outline",
        230,
        "none",
        function() return ns.outlineOptions end,
        function()
            local cur = (ns.db and ns.db.fontOutline) or "OUTLINE"
            for _, opt in ipairs(ns.outlineOptions) do
                if opt.value == cur then
                    return opt.name
                end
            end
            return "Outline"
        end,
        function(item)
            if ns.db then ns.db.fontOutline = item.value end
        end
    )
    outlineDropdown:SetPoint("TOPLEFT", fontDropdown, "BOTTOMLEFT", 0, -5)

    local fontSizeSlider = ns.CreateElvSlider(
        trackerPage,
        "Font Size",
        8, 24, 1,
        function(v) return tostring(v) .. " pt" end,
        function() return (ns.db and ns.db.fontSize) or 12 end,
        function(v) if ns.db then ns.db.fontSize = v end end
    )
    fontSizeSlider:SetPoint("TOPLEFT", outlineDropdown, "BOTTOMLEFT", 0, -6)

    local widthSlider = ns.CreateElvSlider(
        trackerPage,
        "Bar Width",
        160, 450, 2,
        function(v) return tostring(v) .. " px" end,
        function() return (ns.db and ns.db.barWidth) or 260 end,
        function(v) if ns.db then ns.db.barWidth = v end end
    )
    widthSlider:SetPoint("TOPLEFT", fontSizeSlider, "BOTTOMLEFT", 0, -5)

    local heightSlider = ns.CreateElvSlider(
        trackerPage,
        "Bar Height",
        8, 36, 1,
        function(v) return tostring(v) .. " px" end,
        function() return (ns.db and ns.db.barHeight) or 16 end,
        function(v) if ns.db then ns.db.barHeight = v end end
    )
    heightSlider:SetPoint("TOPLEFT", widthSlider, "BOTTOMLEFT", 0, -5)

    local cbClassColor = ns.CreateElvCheckbox(
        trackerPage,
        "Use Class Color",
        "Dynamically colors all UI accent elements using the class color of the currently logged-in character.",
        function() return ns.db and ns.db.useClassColor end,
        function(v) if ns.db then ns.db.useClassColor = v end end,
        ns.RefreshTheme
    )
    cbClassColor:SetPoint("TOPLEFT", heightSlider, "BOTTOMLEFT", 0, -6)

    local swatchBtn = CreateFrame("Button", nil, trackerPage)
    swatchBtn:SetSize(145, 22)
    swatchBtn:SetPoint("TOPLEFT", cbClassColor, "BOTTOMLEFT", 0, -5)
    ns.SkinElvFrame(swatchBtn, ns.ELV_WIDGET_BG, ns.ELV_BORDER)

    local swatchBox = CreateFrame("Frame", nil, swatchBtn)
    swatchBox:SetSize(14, 14)
    swatchBox:SetPoint("LEFT", swatchBtn, "LEFT", 5, 0)
    ns.SkinElvFrame(swatchBox, ns.ELV_WIDGET_BG, ns.ELV_BORDER)

    local swatchFill = swatchBox:CreateTexture(nil, "ARTWORK")
    swatchFill:SetPoint("TOPLEFT", swatchBox, "TOPLEFT", 1, -1)
    swatchFill:SetPoint("BOTTOMRIGHT", swatchBox, "BOTTOMRIGHT", -1, 1)

    local swatchLabel = swatchBtn:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(swatchLabel, 11)
    swatchLabel:SetPoint("LEFT", swatchBox, "RIGHT", 6, 0)
    swatchLabel:SetTextColor(0.92, 0.92, 0.92, 1)
    swatchLabel:SetText("Pick Accent Color")

    swatchBtn:SetScript("OnEnter", function(self)
        local r, g, b = ns.GetAccentColor()
        ns.SetElvBorder(self, r, g, b, 1)
        swatchLabel:SetTextColor(r, g, b, 1)
    end)
    swatchBtn:SetScript("OnLeave", function(self)
        ns.SetElvBorder(self, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        swatchLabel:SetTextColor(0.92, 0.92, 0.92, 1)
    end)
    swatchBtn:SetScript("OnClick", ns.OpenAccentColorPicker)

    local resetColBtn = ns.CreateElvButton(trackerPage, "Default", 80, 22, function()
        if not ns.db then return end
        ns.db.useClassColor = false
        ns.db.accentR = ns.DEFAULT_ACCENT.r
        ns.db.accentG = ns.DEFAULT_ACCENT.g
        ns.db.accentB = ns.DEFAULT_ACCENT.b
        cbClassColor:Refresh()
        ns.RefreshTheme()
    end)
    resetColBtn:SetPoint("LEFT", swatchBtn, "RIGHT", 5, 0)

    local cbAutoPace = ns.CreateElvCheckbox(
        trackerPage,
        "Dynamic Alt Pacing (Auto)",
        "Automatically calculates your alt offline wait from your recent run speed on the current character & dungeon so you avoid 5/hr lockout spikes and keep conjured items.",
        function() return ns.db and ns.db.altPacingAuto end,
        function(v)
            if not ns.db then return end
            ns.db.altPacingAuto = v
            if ns.db.altResetSession then
                ns.db.altResetSession.latchedPaceTarget = nil
            end
        end,
        function()
            if optPacingSlider and ns.db then
                optPacingSlider:SetAlpha(ns.db.altPacingAuto and 0.45 or 1.0)
            end
            if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
        end
    )
    cbAutoPace:SetPoint("TOPLEFT", swatchBtn, "BOTTOMLEFT", 0, -8)
    optAutoPaceCB = cbAutoPace

    local pacingSlider = ns.CreateElvSlider(
        trackerPage,
        "Manual Alt Pacing Wait",
        0, 600, 30,
        ns.FormatPacingSetting,
        function() return (ns.db and ns.db.altPacingSeconds) or 0 end,
        function(v)
            if not ns.db then return end
            ns.db.altPacingSeconds = v
            if ns.db.altPacingAuto then
                ns.db.altPacingAuto = false
                if optAutoPaceCB then optAutoPaceCB:Refresh() end
            end
        end,
        function()
            if optPacingSlider then optPacingSlider:SetAlpha(1.0) end
            if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
        end,
        "Fixed alt wait used when Dynamic Alt Pacing is unchecked (0 = Off). Dragging this slider switches to manual pacing."
    )
    pacingSlider:SetPoint("TOPLEFT", cbAutoPace, "BOTTOMLEFT", 0, -4)
    pacingSlider:SetAlpha((ns.db and ns.db.altPacingAuto) and 0.45 or 1.0)
    optPacingSlider = pacingSlider

    local openHistBtn = ns.CreateElvButton(trackerPage, "Full History (/ih history)", 155, 24, function()
        if ns.ToggleHistoryWindow then ns.ToggleHistoryWindow() end
    end)
    openHistBtn:SetPoint("BOTTOMLEFT", trackerPage, "BOTTOMLEFT", 0, 0)

    local resetPosBtn = ns.CreateElvButton(trackerPage, "Reset Bar Pos", 115, 24, function()
        if ns.ResetBarPosition then ns.ResetBarPosition() end
    end)
    resetPosBtn:SetPoint("LEFT", openHistBtn, "RIGHT", 8, 0)

    local clearBtn = ns.CreateElvButton(trackerPage, "Clear 1h Locks", 115, 24, function()
        if ns.ClearActiveHistory then ns.ClearActiveHistory() end
    end)
    clearBtn:SetPoint("LEFT", resetPosBtn, "RIGHT", 8, 0)

    local testWarnBtn = ns.CreateElvButton(trackerPage, "Test Notification", 125, 24, function()
        ns.TriggerLimitNotification(ns.INSTANCE_WARN)
    end)
    testWarnBtn:SetPoint("LEFT", clearBtn, "RIGHT", 8, 0)

    BuildVisibilityTab(visibilityPage, OptCheckbox)

    local cbAutoLog = ns.CreateElvCheckbox(
        autoLogPage,
        "Auto Combat Log (/ih autolog)",
        "Automatically enables combat logging and notifies in chat when entering any enabled raid below, and disables logging upon leaving.",
        function() return ns.db and ns.db.autoLogRaids end,
        function(v) if ns.db then ns.db.autoLogRaids = v end end,
        function()
            if ns.UpdateAutoCombatLog then ns.UpdateAutoCombatLog(true) end
            if UpdateAutoLogOptionsState then UpdateAutoLogOptionsState() end
        end
    )
    cbAutoLog:SetPoint("TOPLEFT", autoLogPage, "TOPLEFT", 0, 0)
    optAutoLogCB = cbAutoLog

    local raidsHeader = autoLogPage:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(raidsHeader, 12)
    raidsHeader:SetPoint("TOPLEFT", cbAutoLog, "BOTTOMLEFT", 0, -14)
    raidsHeader:SetText("Raids")

    local prevRaidAnchor = raidsHeader
    for idx, raid in ipairs(ns.AUTO_LOG_RAIDS) do
        local raidKey = raid.key
        local raidName = raid.name
        local raidCB = ns.CreateElvCheckbox(
            autoLogPage,
            raidName,
            string.format("Automatically enable combat logging when entering %s.", raidName),
            function()
                return ns.db and ns.db.autoLogWhitelist and ns.db.autoLogWhitelist[raidKey]
            end,
            function(v)
                if not ns.db then return end
                ns.db.autoLogWhitelist = ns.db.autoLogWhitelist or {}
                ns.db.autoLogWhitelist[raidKey] = v
            end,
            function()
                if UpdateAutoLogOptionsState then UpdateAutoLogOptionsState() end
                if ns.UpdateAutoCombatLog then ns.UpdateAutoCombatLog(true) end
            end
        )
        raidCB:SetPoint("TOPLEFT", prevRaidAnchor, "BOTTOMLEFT", 0, idx == 1 and -8 or -4)
        optAutoLogRaidCBs[raidKey] = raidCB
        prevRaidAnchor = raidCB
    end

    UpdateAutoLogOptionsState = function()
        raidsHeader:SetAlpha(1.0)
        for raidKey, raidCB in pairs(optAutoLogRaidCBs) do
            local enabled = (ns.db and ns.db.autoLogWhitelist and ns.db.autoLogWhitelist[raidKey]) and true or false
            raidCB:SetAlpha(enabled and 1.0 or 0.45)
            raidCB:Refresh()
        end
    end

    autoLogPage:HookScript("OnShow", function()
        cbAutoLog:Refresh()
        if UpdateAutoLogOptionsState then UpdateAutoLogOptionsState() end
    end)

    BuildGPHTab(gphPage)

    local function RefreshOptionsTheme()
        local r, g, b, hex = ns.GetAccentColor()
        ns.ApplyConfiguredFont(title, 16)
        ns.ApplyConfiguredFont(subtitle, 11)
        ns.ApplyConfiguredFont(col1Header, 12)
        ns.ApplyConfiguredFont(col2Header, 12)
        ns.ApplyConfiguredFont(raidsHeader, 12)
        ns.ApplyConfiguredFont(swatchLabel, 11)

        title:SetText(string.format("|cff%sInstance|rHistory", hex))
        headerLine:SetColorTexture(r, g, b, 0.85)
        col1Header:SetTextColor(r, g, b, 1)
        col2Header:SetTextColor(r, g, b, 1)
        raidsHeader:SetTextColor(r, g, b, 1)
        swatchFill:SetColorTexture(r, g, b, 1)
        cbClassColor:Refresh()
        cbAutoLog:Refresh()
        cbAutoPace:Refresh()
        pacingSlider:SetAlpha((ns.db and ns.db.altPacingAuto) and 0.45 or 1.0)
        UpdateAutoLogOptionsState()
        UpdateTabStyles()
    end

    ns.RegisterThemeCallback(RefreshOptionsTheme)
    SelectTab("tracker")
    RefreshOptionsTheme()

    optionsPanel:SetScript("OnHide", function()
        ns.CloseActiveDropdown()
        if optAlwaysShowEditBox and optAlwaysShowEditBox:HasFocus() then
            optAlwaysShowEditBox:ClearFocus()
        end
    end)

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(optionsPanel, optionsPanel.name)
        Settings.RegisterAddOnCategory(category)
        optionsPanel.categoryID = category:GetID()
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(optionsPanel)
    end

    return optionsPanel
end

function ns.OpenOptions()
    ns.CreateOptionsPanel()
    if Settings and Settings.OpenToCategory and optionsPanel.categoryID then
        Settings.OpenToCategory(optionsPanel.categoryID)
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(optionsPanel)
        InterfaceOptionsFrame_OpenToCategory(optionsPanel)
    end
end

ns.RegisterInitCallback(function()
    ns.CreateOptionsPanel()
end)

SLASH_INSTANCEHISTORY1 = "/ih"
SLASH_INSTANCEHISTORY2 = "/instancehistory"
SlashCmdList["INSTANCEHISTORY"] = function(msg)
    local db = ns.db
    if not db then return end
    local raw = ns.IsAccessibleString(msg) and msg:lower() or ""
    local cmd, arg = raw:match("^%s*(%S*)%s*(%S*)")

    if cmd == "gph" then
        if arg == "start" or arg == "resume" then
            if ns.StartGPHSession then ns.StartGPHSession() end
            ns.PrintAddonMsg("GPH session |cff55ff55started|r.")
        elseif arg == "pause" or arg == "stop" then
            if ns.PauseGPHSession then ns.PauseGPHSession(false) end
            ns.PrintAddonMsg("GPH session |cffffcc00paused|r.")
        elseif arg == "reset" or arg == "clear" then
            if ns.ResetGPHSession then ns.ResetGPHSession() end
            ns.PrintAddonMsg("GPH session reset.")
        elseif arg == "lock" or arg == "unlock" then
            db.gphLocked = not db.gphLocked
            if ns.ui.optGphLockCB then ns.ui.optGphLockCB:Refresh() end
            if ns.ApplyGPHLayout then ns.ApplyGPHLayout() end
            ns.PrintAddonMsg(string.format("GPH window is now %s.", db.gphLocked and "|cffff5555Locked|r" or "|cff55ff55Unlocked|r"))
        elseif arg == "pos" then
            if ns.ResetGPHPosition then ns.ResetGPHPosition() end
            if ns.ui.RefreshGPHOptions then ns.ui.RefreshGPHOptions() end
            ns.PrintAddonMsg("GPH window position reset.")
        else
            if ns.ToggleGPHWindow then ns.ToggleGPHWindow() end
        end
    elseif cmd == "history" or cmd == "log" then
        if ns.ToggleHistoryWindow then ns.ToggleHistoryWindow() end
    elseif cmd == "althelper" or cmd == "alt" then
        if ns.ToggleAltResetHelper then ns.ToggleAltResetHelper() end
    elseif cmd == "autolog" or cmd == "combatlog" then
        if arg == "status" then
            local parts = {}
            for _, raid in ipairs(ns.AUTO_LOG_RAIDS) do
                local state = db.autoLogWhitelist[raid.key] and "|cff55ff55ON|r" or "|cffff5555OFF|r"
                table.insert(parts, raid.name .. ": " .. state)
            end
            ns.PrintAddonMsg(string.format(
                "Auto Raid Logging: %s (%s) | Currently logging: %s",
                db.autoLogRaids and "|cff55ff55ON|r" or "|cffff5555OFF|r",
                table.concat(parts, ", "),
                ns.IsCombatLoggingEnabled() and "|cff55ff55YES|r" or "|cffff5555NO|r"
            ))
            return
        elseif arg and arg ~= "" then
            for _, raid in ipairs(ns.AUTO_LOG_RAIDS) do
                if arg == raid.key then
                    db.autoLogWhitelist[raid.key] = not db.autoLogWhitelist[raid.key]
                    if UpdateAutoLogOptionsState then UpdateAutoLogOptionsState() end
                    if ns.UpdateAutoCombatLog then ns.UpdateAutoCombatLog(true) end
                    ns.PrintAddonMsg(string.format("Auto Combat Log for %s: %s", raid.name, db.autoLogWhitelist[raid.key] and "|cff55ff55ON|r" or "|cffff5555OFF|r"))
                    return
                end
            end
            ns.PrintAddonMsg("Usage: /ih autolog [status|hyjal|barrow|onyxia]")
            return
        end
        db.autoLogRaids = not db.autoLogRaids
        if optAutoLogCB then optAutoLogCB:Refresh() end
        if UpdateAutoLogOptionsState then UpdateAutoLogOptionsState() end
        if ns.UpdateAutoCombatLog then ns.UpdateAutoCombatLog(true) end
        ns.PrintAddonMsg(string.format("Auto Combat Log Raids: %s", db.autoLogRaids and "|cff55ff55ON|r" or "|cffff5555OFF|r"))
    elseif cmd == "pace" or cmd == "pacing" then
        if arg == "auto" or arg == "dynamic" then
            db.altPacingAuto = true
            if db.altResetSession then db.altResetSession.latchedPaceTarget = nil end
            if optAutoPaceCB then optAutoPaceCB:Refresh() end
            if optPacingSlider then optPacingSlider:SetAlpha(0.45) end
            if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
            ns.PrintAddonMsg("Alt Pacing set to: |cff55ff55Dynamic (Auto)|r")
            return
        elseif arg == "off" or arg == "0" then
            db.altPacingAuto = false
            db.altPacingSeconds = 0
        elseif arg and tonumber(arg) then
            local secs = math.floor((tonumber(arg) * 60) / 30 + 0.5) * 30
            db.altPacingAuto = false
            db.altPacingSeconds = math.max(0, math.min(600, secs))
        else
            local modeStr = db.altPacingAuto and "Dynamic (Auto)" or ("Manual (" .. ns.FormatPacingSetting(db.altPacingSeconds) .. ")")
            ns.PrintAddonMsg(string.format("Alt Pacing: |cffffffff%s|r (Usage: /ih pace auto, /ih pace 4.5, /ih pace off)", modeStr))
            return
        end
        if optAutoPaceCB then optAutoPaceCB:Refresh() end
        if optPacingSlider then
            optPacingSlider:SetAlpha(1.0)
            if optPacingSlider.Refresh then optPacingSlider.Refresh() end
        end
        if ns.UpdateAltResetHelper then ns.UpdateAltResetHelper() end
        ns.PrintAddonMsg(string.format("Alt Pacing set to: |cff55ff55Manual (%s)|r", ns.FormatPacingSetting(db.altPacingSeconds)))
    elseif cmd == "minimap" or cmd == "mm" then
        db.showMinimap = not db.showMinimap
        if optMinimapCB then optMinimapCB:Refresh() end
        if ns.UpdateMinimapButton then ns.UpdateMinimapButton() end
        ns.PrintAddonMsg(string.format("Minimap button is now %s.", db.showMinimap and "|cff55ff55Shown|r" or "|cffff5555Hidden|r"))
    elseif cmd == "histlock" then
        db.histLocked = not db.histLocked
        if optHistLockCB then optHistLockCB:Refresh() end
        if ns.histFrame and ns.histFrame.lockHistCB then ns.histFrame.lockHistCB:Refresh() end
        if ns.UpdateHistoryWindow then ns.UpdateHistoryWindow() end
        ns.PrintAddonMsg(string.format("History window is now %s.", db.histLocked and "|cffff5555Locked|r" or "|cff55ff55Unlocked|r"))
    elseif cmd == "lock" or cmd == "unlock" then
        db.locked = not db.locked
        ns.RefreshTheme()
        ns.PrintAddonMsg(string.format("Bar tracker is now %s.", db.locked and "|cffff5555Locked|r" or "|cff55ff55Unlocked|r"))
    elseif cmd == "level" or cmd == "maxlevel" then
        db.onlyMaxLevel = not db.onlyMaxLevel
        ns.RefreshTheme()
        ns.PrintAddonMsg(string.format("Only show at Level 60: %s", db.onlyMaxLevel and "|cff55ff55ON|r" or "|cffff5555OFF|r"))
    elseif cmd == "group" then
        db.onlyInGroup = not db.onlyInGroup
        ns.RefreshTheme()
        ns.PrintAddonMsg(string.format("Only show in a Group: %s", db.onlyInGroup and "|cff55ff55ON|r" or "|cffff5555OFF|r"))
    elseif cmd == "raid" or cmd == "hideraid" then
        db.hideInRaid = not db.hideInRaid
        ns.RefreshTheme()
        ns.PrintAddonMsg(string.format("Hide in a Raid Group: %s", db.hideInRaid and "|cff55ff55ON|r" or "|cffff5555OFF|r"))
    elseif cmd == "announce" then
        db.announceReset = not db.announceReset
        ns.RefreshTheme()
        ns.PrintAddonMsg(string.format("Announce resets to Party/Raid: %s", db.announceReset and "|cff55ff55ON|r" or "|cffff5555OFF|r"))
    elseif cmd == "classcolor" then
        db.useClassColor = not db.useClassColor
        ns.RefreshTheme()
        ns.PrintAddonMsg(string.format("Use Class Color: %s", db.useClassColor and "|cff55ff55ON|r" or "|cffff5555OFF|r"))
    elseif cmd == "test" or cmd == "warn" then
        ns.TriggerLimitNotification(ns.INSTANCE_WARN)
    elseif cmd == "reset" then
        if ns.ResetBarPosition then ns.ResetBarPosition() end
        ns.PrintAddonMsg("Position reset to center.")
    elseif cmd == "clear" then
        if ns.ClearActiveHistory then ns.ClearActiveHistory() end
        ns.PrintAddonMsg("1-hour instance lock history cleared.")
    else
        ns.OpenOptions()
    end
end
