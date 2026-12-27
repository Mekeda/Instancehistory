local _, ns = ...

local st = ns.state
local histFrame

function ns.CreateHistoryWindow()
    if histFrame then return histFrame end
    local db = ns.db

    local MIN_W, MIN_H = 580, 220
    local MAX_W, MAX_H = 1200, 900
    local ROW_HEIGHT = 22

    histFrame = CreateFrame("Frame", "InstanceHistoryLogFrame", UIParent)
    histFrame:SetSize(db.histWidth or 700, db.histHeight or 360)
    histFrame:SetPoint(db.histPoint or "CENTER", UIParent, db.histRelPoint or "CENTER", db.histX or 0, db.histY or 0)
    histFrame:SetFrameStrata("HIGH")
    histFrame:SetToplevel(true)
    histFrame:SetClampedToScreen(true)
    histFrame:SetMovable(true)
    histFrame:SetResizable(true)
    histFrame:EnableMouse(true)
    histFrame:EnableMouseWheel(true)
    ns.SkinElvFrame(histFrame, ns.ELV_BG, ns.ELV_BORDER)
    histFrame:Hide()
    ns.histFrame = histFrame

    if histFrame.SetResizeBounds then
        histFrame:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
    else
        if histFrame.SetMinResize then histFrame:SetMinResize(MIN_W, MIN_H) end
        if histFrame.SetMaxResize then histFrame:SetMaxResize(MAX_W, MAX_H) end
    end

    tinsert(UISpecialFrames, "InstanceHistoryLogFrame")

    local header = CreateFrame("Frame", nil, histFrame)
    header:SetPoint("TOPLEFT", histFrame, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", histFrame, "TOPRIGHT", -1, -1)
    header:SetHeight(32)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if ns.db and not ns.db.histLocked then
            histFrame:StartMoving()
        end
    end)
    header:SetScript("OnDragStop", function()
        histFrame:StopMovingOrSizing()
        local p, _, rp, x, y = histFrame:GetPoint()
        if ns.db and not ns.IsSecret(x) and not ns.IsSecret(y) and type(x) == "number" and type(y) == "number" then
            ns.db.histPoint, ns.db.histRelPoint = p, rp
            ns.db.histX, ns.db.histY = math.floor(x + 0.5), math.floor(y + 0.5)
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
    ns.ApplyConfiguredFont(title, 13)
    title:SetPoint("LEFT", header, "LEFT", 12, 0)

    local closeBtn = ns.CreateElvButton(header, "X", 22, 22, function()
        histFrame:Hide()
    end)
    closeBtn:SetPoint("RIGHT", header, "RIGHT", -6, 0)

    local toolbar = CreateFrame("Frame", nil, histFrame)
    toolbar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 10, -6)
    toolbar:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -10, -6)
    toolbar:SetHeight(24)

    local charFilterCB = ns.CreateElvCheckbox(
        toolbar,
        "Current Character Only",
        "When checked, only shows dungeon runs entered on the currently logged-in character.",
        function() return ns.db and ns.db.histCurrentCharOnly end,
        function(v) if ns.db then ns.db.histCurrentCharOnly = v end end,
        function()
            histFrame.scrollOffset = 0
            ns.UpdateHistoryWindow()
        end
    )
    charFilterCB:SetPoint("LEFT", toolbar, "LEFT", 0, 0)
    charFilterCB:SetWidth(160)

    local lockHistCB = ns.CreateElvCheckbox(
        toolbar,
        "Lock Window",
        "Locks the history window position and size so it cannot be moved or resized.",
        function() return ns.db and ns.db.histLocked end,
        function(v) if ns.db then ns.db.histLocked = v end end,
        function()
            if ns.ui.optHistLockCB then ns.ui.optHistLockCB:Refresh() end
            ns.UpdateHistoryWindow()
        end
    )
    lockHistCB:SetPoint("LEFT", charFilterCB, "RIGHT", 10, 0)
    lockHistCB:SetWidth(105)
    histFrame.lockHistCB = lockHistCB

    local statsText = toolbar:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(statsText, 11)
    statsText:SetPoint("LEFT", lockHistCB, "RIGHT", 10, 0)
    statsText:SetTextColor(0.78, 0.78, 0.78, 1)

    local clearAllBtn = ns.CreateElvButton(toolbar, "Clear Full Log (Shift-Click)", 165, 20, function()
        if IsShiftKeyDown() then
            if ns.db and ns.db.fullHistory then
                wipe(ns.db.fullHistory)
            end
            st.currentFullEntry = nil
            histFrame.scrollOffset = 0
            ns.UpdateHistoryWindow()
            ns.PrintAddonMsg("Full dungeon history log cleared.")
        else
            ns.PrintAddonMsg("Hold |cffffcc00Shift|r and click 'Clear Full Log' to confirm.")
        end
    end)
    clearAllBtn:SetPoint("RIGHT", toolbar, "RIGHT", 0, 0)

    local colHeader = CreateFrame("Frame", nil, histFrame)
    colHeader:SetPoint("TOPLEFT", toolbar, "BOTTOMLEFT", 0, -6)
    colHeader:SetPoint("TOPRIGHT", toolbar, "BOTTOMRIGHT", 0, -6)
    colHeader:SetHeight(22)
    ns.SkinElvFrame(colHeader, { 0.13, 0.13, 0.13, 1 }, ns.ELV_BORDER)

    local function CreateColHeader(textStr)
        local fs = colHeader:CreateFontString(nil, "OVERLAY")
        ns.ApplyConfiguredFont(fs, 11)
        fs:SetJustifyH("LEFT")
        fs:SetText(textStr)
        return fs
    end

    colHeader.cNum    = CreateColHeader("#")
    colHeader.cInst   = CreateColHeader("Instance")
    colHeader.cChar   = CreateColHeader("Character")
    colHeader.cDate   = CreateColHeader("Entered")
    colHeader.cDur    = CreateColHeader("Duration")
    colHeader.cStatus = CreateColHeader("Lock Status")
    colHeader.cells   = { colHeader.cNum, colHeader.cInst, colHeader.cChar, colHeader.cDate, colHeader.cDur, colHeader.cStatus }

    local colNumBtn = CreateFrame("Button", nil, colHeader)
    colNumBtn:SetPoint("TOPLEFT", colHeader.cNum, "TOPLEFT", 0, 4)
    colNumBtn:SetPoint("BOTTOMRIGHT", colHeader.cNum, "BOTTOMRIGHT", 0, -4)
    colNumBtn:SetScript("OnClick", function()
        if not ns.db then return end
        ns.db.histSortAsc = not ns.db.histSortAsc
        histFrame.scrollOffset = 0
        ns.UpdateHistoryWindow()
    end)
    colNumBtn:SetScript("OnEnter", function()
        colHeader.cNum:SetTextColor(1, 1, 1, 1)
    end)
    colNumBtn:SetScript("OnLeave", function()
        local r, g, b = ns.GetAccentColor()
        colHeader.cNum:SetTextColor(r, g, b, 1)
    end)

    local listBox = CreateFrame("Frame", nil, histFrame)
    listBox:SetPoint("TOPLEFT", colHeader, "BOTTOMLEFT", 0, -2)
    listBox:SetPoint("BOTTOMRIGHT", histFrame, "BOTTOMRIGHT", -10, 22)
    ns.SkinElvFrame(listBox, { 0.06, 0.06, 0.06, 0.95 }, ns.ELV_BORDER)

    local scrollBar = CreateFrame("Slider", nil, listBox)
    scrollBar:SetOrientation("VERTICAL")
    scrollBar:SetPoint("TOPRIGHT", listBox, "TOPRIGHT", -2, -2)
    scrollBar:SetPoint("BOTTOMRIGHT", listBox, "BOTTOMRIGHT", -2, 2)
    scrollBar:SetWidth(10)
    scrollBar:SetValueStep(1)
    scrollBar:SetObeyStepOnDrag(true)
    ns.SkinElvFrame(scrollBar, { 0.04, 0.04, 0.04, 1 }, ns.ELV_BORDER)

    local scrollThumb = scrollBar:CreateTexture(nil, "OVERLAY")
    scrollThumb:SetSize(8, 32)
    scrollBar:SetThumbTexture(scrollThumb)

    local emptyText = listBox:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(emptyText, 12)
    emptyText:SetPoint("CENTER", listBox, "CENTER", 0, 0)
    emptyText:SetTextColor(0.55, 0.55, 0.55, 1)
    emptyText:SetText("No dungeon history recorded yet.")
    emptyText:Hide()

    local footerHint = histFrame:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(footerHint, 10)
    footerHint:SetPoint("BOTTOMLEFT", histFrame, "BOTTOMLEFT", 12, 6)
    footerHint:SetTextColor(0.55, 0.55, 0.55, 1)

    local resizeGrip = CreateFrame("Button", nil, histFrame)
    resizeGrip:SetSize(16, 16)
    resizeGrip:SetPoint("BOTTOMRIGHT", histFrame, "BOTTOMRIGHT", -2, 2)
    resizeGrip:SetFrameLevel(histFrame:GetFrameLevel() + 10)

    local gripLines = {}
    for idx, spec in ipairs({ { 10, 2 }, { 6, 6 }, { 2, 10 } }) do
        local line = resizeGrip:CreateTexture(nil, "OVERLAY")
        line:SetSize(spec[1], 2)
        line:SetPoint("BOTTOMRIGHT", resizeGrip, "BOTTOMRIGHT", -2, spec[2])
        gripLines[idx] = line
    end

    local function ColorGripLines(r, g, b, a)
        for _, line in ipairs(gripLines) do
            line:SetColorTexture(r, g, b, a)
        end
    end

    resizeGrip:SetScript("OnEnter", function()
        ColorGripLines(1, 1, 1, 1)
    end)
    resizeGrip:SetScript("OnLeave", function()
        local r, g, b = ns.GetAccentColor()
        ColorGripLines(r, g, b, 0.85)
    end)
    resizeGrip:SetScript("OnMouseDown", function(_, btn)
        if btn == "LeftButton" and ns.db and not ns.db.histLocked then
            histFrame:StartSizing("BOTTOMRIGHT")
        end
    end)
    resizeGrip:SetScript("OnMouseUp", function()
        histFrame:StopMovingOrSizing()
        local w = histFrame:GetWidth()
        local h = histFrame:GetHeight()
        if ns.db and not ns.IsSecret(w) and not ns.IsSecret(h) and type(w) == "number" and type(h) == "number" then
            ns.db.histWidth = math.floor(w + 0.5)
            ns.db.histHeight = math.floor(h + 0.5)
        end
        ns.UpdateHistoryWindow()
    end)

    histFrame.rows = {}
    histFrame.scrollOffset = 0
    histFrame.filteredEntries = {}
    histFrame.filteredIndices = {}
    local isUpdatingScroll = false

    local function LayoutColumns(target, totalWidth)
        local usable = math.max(480, totalWidth - 46)
        local wNum, wDate, wDur, wStatus = 34, 118, 68, 120
        local flex  = math.max(140, usable - (wNum + wDate + wDur + wStatus))
        local wInst = math.floor(flex * 0.56)
        local wChar = flex - wInst

        local widths = { wNum, wInst, wChar, wDate, wDur, wStatus }
        local x = 8
        for i, cell in ipairs(target.cells) do
            local w = widths[i]
            cell:ClearAllPoints()
            cell:SetPoint("LEFT", target, "LEFT", x, 0)
            cell:SetWidth(w)
            x = x + w + 4
        end
    end

    local function ShowRowTooltip(row)
        local e = row.entry
        if not e then return end
        local r, g, b = ns.GetAccentColor()
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:AddLine(e.name or "Instance", r, g, b)
        GameTooltip:AddDoubleLine("Character:", e.char or "Unknown", 0.8, 0.8, 0.8, 1, 1, 1)
        if e.level and not ns.IsSecret(e.level) and e.level > 0 then
            GameTooltip:AddDoubleLine("Character Level:", tostring(e.level), 0.8, 0.8, 0.8, 1, 1, 1)
        end
        if ns.IsAccessibleString(e.difficultyName) and e.difficultyName ~= "" then
            GameTooltip:AddDoubleLine("Difficulty:", e.difficultyName, 0.8, 0.8, 0.8, 1, 1, 1)
        end
        if e.time then
            GameTooltip:AddDoubleLine("Entered At:", date("%Y-%m-%d %H:%M:%S", e.time), 0.8, 0.8, 0.8, 1, 1, 1)
        end
        local left = e.leftTime or e.exitTime
        if left and left > 0 then
            GameTooltip:AddDoubleLine("Left At:", date("%Y-%m-%d %H:%M:%S", left), 0.8, 0.8, 0.8, 1, 1, 1)
        end
        local dur = ns.GetEntryDuration(e, time())
        if dur ~= nil then
            local isActive = st.wasInInstance and e == st.currentFullEntry
            local durStr = (isActive and dur == 0) and "0s" or ns.FormatShortDuration(dur)
            if isActive then
                durStr = durStr .. " (In Progress)"
            end
            GameTooltip:AddDoubleLine("Duration:", durStr, 0.8, 0.8, 0.8, 1, 1, 1)
        end
        GameTooltip:Show()
    end

    local function GetOrCreateRow(index)
        if histFrame.rows[index] then
            return histFrame.rows[index]
        end

        local row = CreateFrame("Button", nil, listBox)
        row:SetHeight(ROW_HEIGHT)
        row:EnableMouseWheel(true)

        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints(row)

        row.hoverTex = row:CreateTexture(nil, "ARTWORK")
        row.hoverTex:SetAllPoints(row)
        row.hoverTex:Hide()

        local function MakeCell()
            local fs = row:CreateFontString(nil, "OVERLAY")
            ns.ApplyConfiguredFont(fs, 11)
            fs:SetJustifyH("LEFT")
            fs:SetWordWrap(false)
            return fs
        end

        row.cNum    = MakeCell()
        row.cInst   = MakeCell()
        row.cChar   = MakeCell()
        row.cDate   = MakeCell()
        row.cDur    = MakeCell()
        row.cStatus = MakeCell()
        row.cells   = { row.cNum, row.cInst, row.cChar, row.cDate, row.cDur, row.cStatus }

        row:SetScript("OnEnter", function(self)
            self.isHovered = true
            local r, g, b = ns.GetAccentColor()
            self.hoverTex:SetColorTexture(r, g, b, 0.28)
            self.hoverTex:Show()
            ShowRowTooltip(self)
        end)

        row:SetScript("OnLeave", function(self)
            self.isHovered = false
            self.hoverTex:Hide()
            GameTooltip:Hide()
        end)

        row:SetScript("OnMouseWheel", function(_, delta)
            histFrame:GetScript("OnMouseWheel")(histFrame, delta)
        end)

        histFrame.rows[index] = row
        return row
    end

    local function ApplyHistoryThemeAndFonts()
        local r, g, b, hex = ns.GetAccentColor()

        ns.ApplyConfiguredFont(title, 13)
        title:SetText(string.format("|cff%sInstance|rHistory — Full Dungeon Log", hex))
        headerLine:SetColorTexture(r, g, b, 0.9)

        ns.ApplyConfiguredFont(statsText, 11)
        ns.ApplyConfiguredFont(emptyText, 12)
        ns.ApplyConfiguredFont(footerHint, 10)

        for _, colFS in ipairs(colHeader.cells) do
            ns.ApplyConfiguredFont(colFS, 11)
            colFS:SetTextColor(r, g, b, 1)
        end

        scrollThumb:SetColorTexture(r, g, b, 0.85)
        ColorGripLines(r, g, b, 0.85)

        for _, row in ipairs(histFrame.rows) do
            for _, cell in ipairs(row.cells) do
                ns.ApplyConfiguredFont(cell, 11)
            end
            if row.isHovered then
                row.hoverTex:SetColorTexture(r, g, b, 0.28)
            end
        end
    end

    ns.RegisterThemeCallback(function()
        ApplyHistoryThemeAndFonts()
        if histFrame and histFrame:IsShown() then
            ns.UpdateHistoryWindow()
        end
    end)

    function ns.UpdateHistoryWindow()
        local curDb = ns.db
        if not histFrame or not histFrame:IsShown() or not curDb then return end

        local r, g, b, hex = ns.GetAccentColor()

        if curDb.histLocked then
            resizeGrip:Hide()
            footerHint:SetText("Window Locked • Scroll wheel to browse")
        else
            resizeGrip:Show()
            footerHint:SetText("Drag header to move • Drag bottom-right corner to resize • Scroll wheel to browse")
        end

        local listWidth = listBox:GetWidth()
        if ns.IsSecret(listWidth) or type(listWidth) ~= "number" or listWidth <= 0 then
            listWidth = (curDb.histWidth or 700) - 20
        end
        local listHeight = listBox:GetHeight()
        if ns.IsSecret(listHeight) or type(listHeight) ~= "number" or listHeight <= 0 then
            listHeight = (curDb.histHeight or 360) - 115
        end
        local visibleRows = math.max(1, math.floor((listHeight - 4) / ROW_HEIGHT))

        LayoutColumns(colHeader, listWidth)

        local entries = histFrame.filteredEntries
        local indices = histFrame.filteredIndices
        wipe(entries)
        wipe(indices)

        local full = curDb.fullHistory or {}
        local activeCountLastHour = 0
        local now = time()

        local startIdx, endIdx, step = #full, 1, -1
        if curDb.histSortAsc then
            startIdx, endIdx, step = 1, #full, 1
        end

        local total = 0
        for i = startIdx, endIdx, step do
            local e = full[i]
            if e and e.time and (not curDb.histCurrentCharOnly or e.char == st.charKey) then
                total = total + 1
                entries[total] = e
                indices[total] = i
                if now < ns.GetEntryExpiryTime(e, now) then
                    activeCountLastHour = activeCountLastHour + 1
                end
            end
        end

        statsText:SetText(string.format(
            "Total Runs: |cffffffff%d|r   •   Active Locks (1h+2m): |cff%s%d/%d|r",
            total, hex, activeCountLastHour, ns.INSTANCE_CAP
        ))

        emptyText:SetShown(total == 0)

        local maxOffset = math.max(0, total - visibleRows)
        histFrame.scrollOffset = math.max(0, math.min(maxOffset, histFrame.scrollOffset or 0))

        isUpdatingScroll = true
        if maxOffset > 0 then
            scrollBar:SetMinMaxValues(0, maxOffset)
            scrollBar:SetValue(histFrame.scrollOffset)
            scrollBar:Show()
        else
            scrollBar:SetMinMaxValues(0, 0)
            scrollBar:SetValue(0)
            scrollBar:Hide()
        end
        isUpdatingScroll = false

        local rightPad = (maxOffset > 0) and -14 or -2

        for i = 1, math.max(#histFrame.rows, visibleRows) do
            local row = GetOrCreateRow(i)
            local dataIdx = i + histFrame.scrollOffset
            local e = (i <= visibleRows) and entries[dataIdx] or nil
            if e then
                row.entry = e
                row.rowIndex = i
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", listBox, "TOPLEFT", 2, -2 - ((i - 1) * ROW_HEIGHT))
                row:SetPoint("TOPRIGHT", listBox, "TOPRIGHT", rightPad, -2 - ((i - 1) * ROW_HEIGHT))

                if i % 2 == 0 then
                    row.bg:SetColorTexture(0.11, 0.11, 0.11, 0.65)
                else
                    row.bg:SetColorTexture(0.07, 0.07, 0.07, 0.40)
                end

                if row.isHovered or row:IsMouseOver() then
                    row.isHovered = true
                    row.hoverTex:SetColorTexture(r, g, b, 0.28)
                    row.hoverTex:Show()
                else
                    row.hoverTex:Hide()
                end

                LayoutColumns(row, listWidth)

                row.cNum:SetText(string.format("|cff888888%d|r", indices[dataIdx]))
                row.cInst:SetText(e.name or "Instance")
                row.cInst:SetTextColor(0.95, 0.95, 0.95, 1)

                row.cChar:SetText(ns.FormatColoredChar(e.char, e.class, e.level))
                row.cDate:SetText(e.time and date("%Y-%m-%d %H:%M", e.time) or "-")
                row.cDate:SetTextColor(0.82, 0.82, 0.82, 1)

                local isActive = ns.IsEntryCurrentlyActive(e)
                local dur = ns.GetEntryDuration(e, now)
                if dur == nil then
                    row.cDur:SetText("-")
                    row.cDur:SetTextColor(0.55, 0.55, 0.55, 1)
                elseif isActive then
                    row.cDur:SetText((dur == 0) and "0s" or ns.FormatShortDuration(dur))
                    row.cDur:SetTextColor(r, g, b, 1)
                else
                    row.cDur:SetText(ns.FormatShortDuration(dur))
                    row.cDur:SetTextColor(0.85, 0.85, 0.85, 1)
                end

                if isActive then
                    row.cStatus:SetText(string.format("|cff%sIn Instance|r", hex))
                else
                    local rem = ns.GetEntryExpiryTime(e, now) - now
                    if rem > 0 then
                        row.cStatus:SetText(string.format("|cffffaa00Locked (%s)|r", ns.FormatShortDuration(rem)))
                    else
                        row.cStatus:SetText("|cff55ff55Expired|r")
                    end
                end

                row:Show()
            else
                row.entry = nil
                row.isHovered = false
                row.hoverTex:Hide()
                row:Hide()
            end
        end
    end

    scrollBar:SetScript("OnValueChanged", function(_, value)
        if isUpdatingScroll then return end
        histFrame.scrollOffset = math.floor(value + 0.5)
        ns.UpdateHistoryWindow()
    end)

    histFrame:SetScript("OnMouseWheel", function(_, delta)
        local listHeight = listBox:GetHeight()
        if ns.IsSecret(listHeight) or type(listHeight) ~= "number" or listHeight <= 0 then
            listHeight = 200
        end
        local visibleRows = math.max(1, math.floor((listHeight - 4) / ROW_HEIGHT))
        local maxOffset = math.max(0, #histFrame.filteredEntries - visibleRows)
        if maxOffset <= 0 then return end
        histFrame.scrollOffset = math.max(0, math.min(maxOffset, (histFrame.scrollOffset or 0) - (delta * 2)))
        ns.UpdateHistoryWindow()
    end)

    histFrame:SetScript("OnSizeChanged", function()
        if histFrame:IsShown() then
            ns.UpdateHistoryWindow()
        end
    end)

    histFrame:SetScript("OnShow", function()
        charFilterCB:Refresh()
        lockHistCB:Refresh()
        ApplyHistoryThemeAndFonts()
        ns.UpdateHistoryWindow()
    end)

    local histAccum = 0
    histFrame:SetScript("OnUpdate", function(_, elapsed)
        histAccum = histAccum + elapsed
        if histAccum >= 1.0 then
            histAccum = 0
            ns.UpdateHistoryWindow()
        end
    end)

    ApplyHistoryThemeAndFonts()
    return histFrame
end

function ns.ToggleHistoryWindow()
    ns.CreateHistoryWindow()
    histFrame:SetShown(not histFrame:IsShown())
end

ns.RegisterInitCallback(function()
    ns.CreateHistoryWindow()
end)
