local _, ns = ...

local activeDropdownMenu = nil

function ns.CloseActiveDropdown()
    if activeDropdownMenu and activeDropdownMenu:IsShown() then
        activeDropdownMenu:Hide()
    end
end

function ns.SetElvBorder(f, r, g, b, a)
    if not f._elvBorders then
        local top = f:CreateTexture(nil, "BORDER")
        top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
        top:SetHeight(1)

        local bottom = f:CreateTexture(nil, "BORDER")
        bottom:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        bottom:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        bottom:SetHeight(1)

        local left = f:CreateTexture(nil, "BORDER")
        left:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        left:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        left:SetWidth(1)

        local right = f:CreateTexture(nil, "BORDER")
        right:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
        right:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
        right:SetWidth(1)

        f._elvBorders = { top, bottom, left, right }
    end
    a = a or 1
    for _, tex in ipairs(f._elvBorders) do
        tex:SetColorTexture(r, g, b, a)
    end
end

function ns.SkinElvFrame(f, bgCol, borderCol)
    bgCol = bgCol or ns.ELV_WIDGET_BG
    borderCol = borderCol or ns.ELV_BORDER
    if not f._elvBg then
        f._elvBg = f:CreateTexture(nil, "BACKGROUND")
        f._elvBg:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
        f._elvBg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    end
    f._elvBg:SetColorTexture(bgCol[1], bgCol[2], bgCol[3], bgCol[4] or 1)
    ns.SetElvBorder(f, borderCol[1], borderCol[2], borderCol[3], borderCol[4] or 1)
end

function ns.SetButtonRestBorder(btn, r, g, b, a)
    if not btn then return end
    btn.restBorder = { r, g, b, a or 1 }
    if not btn.isHovered then
        ns.SetElvBorder(btn, r, g, b, a or 1)
    end
end

function ns.CreateElvButton(parent, text, width, height, onClick, fontSize)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width or 140, height or 24)
    ns.SkinElvFrame(btn, ns.ELV_WIDGET_BG, ns.ELV_BORDER)
    btn.restBorder = { ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1 }

    local fSize = fontSize or 11
    local label = btn:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(label, fSize)
    label:SetPoint("CENTER", btn, "CENTER", 0, 0)
    label:SetTextColor(0.92, 0.92, 0.92, 1)
    label:SetText(text)
    btn.label = label

    btn:SetScript("OnEnter", function(self)
        self.isHovered = true
        local r, g, b = ns.GetAccentColor()
        ns.SetElvBorder(self, r, g, b, 1)
        self._elvBg:SetColorTexture(0.16, 0.16, 0.16, 1)
        label:SetTextColor(r, g, b, 1)
    end)

    btn:SetScript("OnLeave", function(self)
        self.isHovered = false
        local bc = self.restBorder or ns.ELV_BORDER
        ns.SetElvBorder(self, bc[1], bc[2], bc[3], bc[4] or 1)
        self._elvBg:SetColorTexture(ns.ELV_WIDGET_BG[1], ns.ELV_WIDGET_BG[2], ns.ELV_WIDGET_BG[3], 1)
        label:SetTextColor(0.92, 0.92, 0.92, 1)
    end)

    btn:SetScript("OnClick", function(self, mouseBtn)
        ns.CloseActiveDropdown()
        if onClick then onClick(self, mouseBtn) end
    end)

    ns.RegisterThemeCallback(function()
        ns.ApplyConfiguredFont(label, fSize)
    end)

    return btn
end

function ns.CreateElvCheckbox(parent, label, tooltip, getVal, setVal, onChange, rightLabel)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(250, 20)

    local box = CreateFrame("Frame", nil, btn)
    box:SetSize(16, 16)
    box:SetPoint("LEFT", btn, "LEFT", 0, 0)
    ns.SkinElvFrame(box, ns.ELV_WIDGET_BG, ns.ELV_BORDER)

    local fill = box:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
    fill:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)

    local rightText
    if rightLabel then
        rightText = btn:CreateFontString(nil, "OVERLAY")
        ns.ApplyConfiguredFont(rightText, 10)
        rightText:SetPoint("RIGHT", btn, "RIGHT", -2, 0)
        rightText:SetJustifyH("RIGHT")
        rightText:SetTextColor(0.62, 0.62, 0.62, 1)
        rightText:SetText(rightLabel)
        btn.rightText = rightText
    end

    local text = btn:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(text, 11)
    text:SetPoint("LEFT", box, "RIGHT", 8, 0)
    if rightText then
        text:SetPoint("RIGHT", rightText, "LEFT", -6, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
    end
    text:SetTextColor(0.9, 0.9, 0.9, 1)
    text:SetText(label)
    btn.text = text

    local function Refresh()
        local r, g, b = ns.GetAccentColor()
        fill:SetColorTexture(r, g, b, 1)
        ns.ApplyConfiguredFont(text, 11)
        if rightText then
            ns.ApplyConfiguredFont(rightText, 10)
        end
        fill:SetShown(getVal() and true or false)
    end
    btn.Refresh = Refresh

    btn:SetScript("OnShow", Refresh)
    btn:SetScript("OnClick", function()
        ns.CloseActiveDropdown()
        local newState = not getVal()
        setVal(newState)
        Refresh()
        if onChange then onChange(newState) end
    end)

    btn:SetScript("OnEnter", function(self)
        local r, g, b = ns.GetAccentColor()
        ns.SetElvBorder(box, r, g, b, 1)
        if tooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(label, r, g, b)
            GameTooltip:AddLine(tooltip, 0.85, 0.85, 0.85, true)
            GameTooltip:Show()
        end
    end)

    btn:SetScript("OnLeave", function()
        ns.SetElvBorder(box, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        GameTooltip:Hide()
    end)

    ns.RegisterThemeCallback(Refresh)

    return btn
end

function ns.CreateElvSlider(parent, label, minVal, maxVal, step, formatFunc, getVal, setVal, onAfterChange, tooltip, width)
    local sliderW = width or 230
    local fillMaxW = math.max(1, sliderW - 2)

    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(sliderW, 38)

    local title = container:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(title, 11)
    title:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    title:SetTextColor(0.9, 0.9, 0.9, 1)
    title:SetText(label)

    local valText = container:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(valText, 11)
    valText:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, 0)

    local slider = CreateFrame("Slider", nil, container)
    slider:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -16)
    slider:SetSize(sliderW, 12)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    ns.SkinElvFrame(slider, { 0.07, 0.07, 0.07, 1 }, ns.ELV_BORDER)

    local fill = slider:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", slider, "TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMLEFT", slider, "BOTTOMLEFT", 1, 1)

    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(8, 14)
    thumb:SetColorTexture(0.85, 0.85, 0.85, 1)
    slider:SetThumbTexture(thumb)

    local isRefreshing = false
    local function UpdateVisuals(v)
        local r, g, b = ns.GetAccentColor()
        ns.ApplyConfiguredFont(title, 11)
        ns.ApplyConfiguredFont(valText, 11)
        valText:SetTextColor(r, g, b, 1)
        fill:SetColorTexture(r, g, b, 0.78)

        local frac = math.min(1, math.max(0, (v - minVal) / math.max(0.0001, (maxVal - minVal))))
        fill:SetWidth(math.max(1, fillMaxW * frac))
        valText:SetText(formatFunc(v))
    end

    container.Refresh = function()
        local v = getVal()
        isRefreshing = true
        slider:SetValue(v)
        isRefreshing = false
        UpdateVisuals(v)
    end

    slider:SetScript("OnShow", container.Refresh)

    slider:SetScript("OnValueChanged", function(_, value)
        if isRefreshing then return end
        ns.CloseActiveDropdown()
        local inv = 1 / step
        value = math.floor(value * inv + 0.5) / inv
        setVal(value)
        UpdateVisuals(value)
        if ns.ApplyLayout then ns.ApplyLayout() end
        if ns.UpdateDisplay then ns.UpdateDisplay() end
        if onAfterChange then onAfterChange(value) end
    end)

    slider:SetScript("OnEnter", function(self)
        local r, g, b = ns.GetAccentColor()
        ns.SetElvBorder(self, r, g, b, 1)
        if tooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(label, r, g, b)
            GameTooltip:AddLine(tooltip, 0.85, 0.85, 0.85, true)
            GameTooltip:Show()
        end
    end)

    slider:SetScript("OnLeave", function(self)
        ns.SetElvBorder(self, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        if tooltip then
            GameTooltip:Hide()
        end
    end)

    ns.RegisterThemeCallback(function()
        UpdateVisuals(getVal())
    end)

    return container
end

function ns.CreateElvDropdown(parent, label, width, previewType, getItems, getSelectedName, onSelect)
    local MAX_VISIBLE_ROWS = 10
    local ROW_HEIGHT = 22
    local dropdownWidth = width or 230

    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(dropdownWidth, 42)

    local title = container:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(title, 11)
    title:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    title:SetTextColor(0.9, 0.9, 0.9, 1)
    title:SetText(label)

    local button = CreateFrame("Button", nil, container)
    button:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -15)
    button:SetSize(dropdownWidth, 24)
    ns.SkinElvFrame(button, ns.ELV_WIDGET_BG, ns.ELV_BORDER)

    local previewTex = button:CreateTexture(nil, "ARTWORK")
    previewTex:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
    previewTex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -24, 2)
    previewTex:Hide()

    local selectedText = button:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(selectedText, 11)
    selectedText:SetPoint("LEFT", button, "LEFT", 8, 0)
    selectedText:SetPoint("RIGHT", button, "RIGHT", -22, 0)
    selectedText:SetJustifyH("LEFT")
    selectedText:SetTextColor(0.95, 0.95, 0.95, 1)

    local arrow = button:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(arrow, 10)
    arrow:SetPoint("RIGHT", button, "RIGHT", -6, 0)
    arrow:SetText("v")

    local menu = CreateFrame("Frame", nil, UIParent)
    menu:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -2)
    menu:SetWidth(dropdownWidth)
    menu:SetFrameStrata("TOOLTIP")
    menu:SetFrameLevel(120)
    menu:EnableMouse(true)
    menu:EnableMouseWheel(true)
    ns.SkinElvFrame(menu, { 0.09, 0.09, 0.09, 0.98 }, ns.ELV_BORDER)
    menu:Hide()

    button:SetScript("OnHide", function()
        menu:Hide()
    end)

    local scrollBar = CreateFrame("Slider", nil, menu)
    scrollBar:SetOrientation("VERTICAL")
    scrollBar:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -2, -2)
    scrollBar:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", -2, 2)
    scrollBar:SetWidth(10)
    scrollBar:SetValueStep(1)
    scrollBar:SetObeyStepOnDrag(true)
    ns.SkinElvFrame(scrollBar, { 0.05, 0.05, 0.05, 1 }, ns.ELV_BORDER)

    local scrollThumb = scrollBar:CreateTexture(nil, "OVERLAY")
    scrollThumb:SetSize(8, 28)
    scrollBar:SetThumbTexture(scrollThumb)

    local rows = {}
    local currentItems = {}
    local scrollOffset = 0
    local isUpdatingScroll = false

    local function RefreshButtonDisplay()
        local r, g, b = ns.GetAccentColor()
        ns.ApplyConfiguredFont(title, 11)
        ns.ApplyConfiguredFont(selectedText, 11)
        ns.ApplyConfiguredFont(arrow, 10)
        arrow:SetTextColor(r, g, b, 1)
        ns.SetElvBorder(menu, r, g, b, 1)
        scrollThumb:SetColorTexture(r, g, b, 0.85)

        selectedText:SetText(getSelectedName() or "")
        if previewType == "texture" then
            previewTex:SetTexture(ns.ResolveTexturePath())
            previewTex:SetVertexColor(0.45, 0.45, 0.45, 0.65)
            previewTex:Show()
        else
            previewTex:Hide()
        end
    end
    container.Refresh = RefreshButtonDisplay

    local function UpdateVisibleRows()
        local r, g, b = ns.GetAccentColor()
        local db = ns.db
        local total = #currentItems
        local visibleRows = math.min(total, MAX_VISIBLE_ROWS)
        local rightPad = (total > MAX_VISIBLE_ROWS) and -14 or -2
        local selectedName = getSelectedName()

        for i = 1, MAX_VISIBLE_ROWS do
            local row = rows[i]
            local item = (i <= visibleRows) and currentItems[i + scrollOffset] or nil
            if item then
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", menu, "TOPLEFT", 2, -2 - ((i - 1) * ROW_HEIGHT))
                row:SetPoint("TOPRIGHT", menu, "TOPRIGHT", rightPad, -2 - ((i - 1) * ROW_HEIGHT))

                if previewType == "texture" and item.path then
                    row.texPreview:SetTexture(item.path)
                    row.texPreview:SetVertexColor(0.55, 0.55, 0.55, 0.65)
                    row.texPreview:Show()
                    ns.ApplyConfiguredFont(row.label, 11)
                elseif previewType == "font" and item.path then
                    row.texPreview:Hide()
                    if not row.label:SetFont(item.path, 12, db and db.fontOutline or "OUTLINE") then
                        ns.ApplyConfiguredFont(row.label, 11)
                    end
                else
                    row.texPreview:Hide()
                    ns.ApplyConfiguredFont(row.label, 11)
                end

                row.label:SetText(item.name)
                if item.name == selectedName then
                    row.label:SetTextColor(r, g, b, 1)
                else
                    row.label:SetTextColor(0.92, 0.92, 0.92, 1)
                end

                row:SetScript("OnClick", function()
                    onSelect(item)
                    menu:Hide()
                    ns.RefreshTheme()
                end)

                row:Show()
            elseif row then
                row:Hide()
            end
        end
    end

    local function SetScrollOffset(newOffset)
        local maxOffset = math.max(0, #currentItems - MAX_VISIBLE_ROWS)
        scrollOffset = math.max(0, math.min(maxOffset, math.floor(newOffset + 0.5)))
        isUpdatingScroll = true
        scrollBar:SetValue(scrollOffset)
        isUpdatingScroll = false
        UpdateVisibleRows()
    end

    scrollBar:SetScript("OnValueChanged", function(_, value)
        if isUpdatingScroll then return end
        SetScrollOffset(value)
    end)

    local function OnMenuMouseWheel(_, delta)
        if #currentItems <= MAX_VISIBLE_ROWS then return end
        SetScrollOffset(scrollOffset - (delta * 2))
    end

    menu:SetScript("OnMouseWheel", OnMenuMouseWheel)
    scrollBar:EnableMouseWheel(true)
    scrollBar:SetScript("OnMouseWheel", OnMenuMouseWheel)

    for i = 1, MAX_VISIBLE_ROWS do
        local row = CreateFrame("Button", nil, menu)
        row:SetHeight(ROW_HEIGHT)
        row:EnableMouseWheel(true)
        row:SetScript("OnMouseWheel", OnMenuMouseWheel)

        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints(row)
        row.bg:SetColorTexture(0.12, 0.12, 0.12, 0)

        row.texPreview = row:CreateTexture(nil, "ARTWORK")
        row.texPreview:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -2)
        row.texPreview:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -2, 2)
        row.texPreview:Hide()

        row.label = row:CreateFontString(nil, "OVERLAY")
        row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
        row.label:SetPoint("RIGHT", row, "RIGHT", -8, 0)
        row.label:SetJustifyH("LEFT")

        row:SetScript("OnEnter", function(self)
            local r, g, b = ns.GetAccentColor()
            self.bg:SetColorTexture(r, g, b, 0.35)
        end)
        row:SetScript("OnLeave", function(self)
            self.bg:SetColorTexture(0.12, 0.12, 0.12, 0)
        end)

        rows[i] = row
    end

    local function RebuildMenu()
        RefreshButtonDisplay()
        currentItems = getItems() or {}
        local total = #currentItems
        local visibleRows = math.min(total, MAX_VISIBLE_ROWS)
        menu:SetHeight(math.max(28, visibleRows * ROW_HEIGHT + 4))

        local maxOffset = math.max(0, total - MAX_VISIBLE_ROWS)
        if maxOffset > 0 then
            scrollBar:SetMinMaxValues(0, maxOffset)
            scrollBar:Show()
        else
            scrollBar:SetMinMaxValues(0, 0)
            scrollBar:Hide()
        end

        local selectedName = getSelectedName()
        local startOffset = 0
        if selectedName and maxOffset > 0 then
            for idx, item in ipairs(currentItems) do
                if item.name == selectedName then
                    startOffset = math.max(0, math.min(maxOffset, idx - math.floor(MAX_VISIBLE_ROWS / 2)))
                    break
                end
            end
        end

        SetScrollOffset(startOffset)
    end

    button:SetScript("OnShow", RefreshButtonDisplay)
    button:SetScript("OnEnter", function(self)
        local r, g, b = ns.GetAccentColor()
        ns.SetElvBorder(self, r, g, b, 1)
    end)
    button:SetScript("OnLeave", function(self)
        ns.SetElvBorder(self, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
    end)
    button:SetScript("OnClick", function()
        if menu:IsShown() then
            menu:Hide()
        else
            ns.CloseActiveDropdown()
            RebuildMenu()
            activeDropdownMenu = menu
            menu:Show()
        end
    end)

    ns.RegisterThemeCallback(RefreshButtonDisplay)

    return container
end

function ns.OpenColorPicker(prevR, prevG, prevB, onApply, onCancel)
    ns.CloseActiveDropdown()

    local function ApplyPickedColor()
        local nr, ng, nb = ColorPickerFrame:GetColorRGB()
        if nr and ng and nb and onApply then
            onApply(nr, ng, nb)
        end
    end

    local function CancelPickedColor()
        if onCancel then
            onCancel(prevR, prevG, prevB)
        end
    end

    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r = prevR,
            g = prevG,
            b = prevB,
            hasOpacity = false,
            swatchFunc = ApplyPickedColor,
            cancelFunc = CancelPickedColor,
        })
    else
        ColorPickerFrame:Hide()
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.func = ApplyPickedColor
        ColorPickerFrame.cancelFunc = CancelPickedColor
        ColorPickerFrame:SetColorRGB(prevR, prevG, prevB)
        ColorPickerFrame:Show()
    end
end

function ns.OpenAccentColorPicker()
    local db = ns.db
    if not db then return end
    local prevR = db.accentR or ns.DEFAULT_ACCENT.r
    local prevG = db.accentG or ns.DEFAULT_ACCENT.g
    local prevB = db.accentB or ns.DEFAULT_ACCENT.b

    ns.OpenColorPicker(prevR, prevG, prevB, function(nr, ng, nb)
        db.useClassColor = false
        db.accentR, db.accentG, db.accentB = nr, ng, nb
        ns.RefreshTheme()
    end, function(r, g, b)
        db.accentR, db.accentG, db.accentB = r, g, b
        ns.RefreshTheme()
    end)
end
