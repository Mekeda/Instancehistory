local _, ns = ...

local st = ns.state
local gphFrame

local MAX_SAMPLES = 90
local SAMPLE_INTERVAL = 20
local MIN_GPH_SECONDS = 5
local GRAPH_CHROME_H = 100
local COMPACT_H = 92
local LEFT_AXIS_W = 36
local RIGHT_AXIS_W = 38
local MONEY_DEDUPE_WINDOW = 2.0

ns.GPH_PRICE_SOURCES = {
    { name = "Auto (AH -> Vendor)", value = "auto" },
    { name = "Auctionator -> Vendor", value = "auctionator" },
    { name = "TSM (DBMarket) -> Vendor", value = "tsm" },
    { name = "Vendor Sell Price", value = "vendor" },
}

ns.GPH_QUALITY_OPTIONS = {
    { name = "All Items (Poor+)", value = 0 },
    { name = "Common+ (White)", value = 1 },
    { name = "Uncommon+ (Green)", value = 2 },
    { name = "Rare+ (Blue)", value = 3 },
    { name = "Epic+ (Purple)", value = 4 },
}

local lastKnownMoney = nil
local pendingChatMoney = 0
local pendingChatMoneyTime = 0
local pendingPlayerMoney = 0
local pendingPlayerMoneyTime = 0

local blockedMoneyWindows = {
    merchant = false,
    mail = false,
    auction = false,
    trade = false,
    bank = false,
}

local function ClearBlockedMoneyWindows()
    blockedMoneyWindows.merchant = false
    blockedMoneyWindows.mail = false
    blockedMoneyWindows.auction = false
    blockedMoneyWindows.trade = false
    blockedMoneyWindows.bank = false
end

local function IsFrameShownSafe(f)
    if not f or type(f.IsShown) ~= "function" then return false end
    local ok, shown = pcall(f.IsShown, f)
    if not ok or ns.IsSecret(shown) then return false end
    return shown and true or false
end

local function IsMoneyBlocked()
    if IsFrameShownSafe(MerchantFrame)
        or IsFrameShownSafe(MailFrame)
        or IsFrameShownSafe(AuctionHouseFrame)
        or IsFrameShownSafe(AuctionFrame)
        or IsFrameShownSafe(TradeFrame)
        or IsFrameShownSafe(BankFrame)
        or IsFrameShownSafe(GuildBankFrame) then
        return true
    end
    return blockedMoneyWindows.merchant
        or blockedMoneyWindows.mail
        or blockedMoneyWindows.auction
        or blockedMoneyWindows.trade
        or blockedMoneyWindows.bank
end

local function SafeGetMoney()
    if type(GetMoney) ~= "function" then return nil end
    local ok, m = pcall(GetMoney)
    if not ok or ns.IsSecret(m) or type(m) ~= "number" then return nil end
    return m
end

local function GetSafeZoneName()
    local inInst, instType = IsInInstance()
    if not ns.IsSecret(inInst) and not ns.IsSecret(instType) and inInst and (instType == "party" or instType == "raid") then
        local name = GetInstanceInfo()
        if ns.IsAccessibleString(name) and name ~= "" then
            return name
        end
    end
    local zone = GetRealZoneText and GetRealZoneText() or nil
    if ns.IsAccessibleString(zone) and zone ~= "" then
        return zone
    end
    return "Session"
end

local function MakeLootPattern(globalStr)
    if not ns.IsAccessibleString(globalStr) then return nil end
    local pat = globalStr:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
    pat = pat:gsub("%%%%s", "(.+)")
    pat = pat:gsub("%%%%d", "(%%d+)")
    return "^" .. pat .. "$"
end

local SELF_LOOT_PATTERNS = {
    { pat = MakeLootPattern(LOOT_ITEM_SELF_MULTIPLE), hasCount = true },
    { pat = MakeLootPattern(LOOT_ITEM_SELF), hasCount = false },
    { pat = MakeLootPattern(LOOT_ITEM_PUSHED_SELF_MULTIPLE), hasCount = true },
    { pat = MakeLootPattern(LOOT_ITEM_PUSHED_SELF), hasCount = false },
}

local function MakeCurrencyPattern(globalStr)
    if not ns.IsAccessibleString(globalStr) or globalStr == "" then return nil end
    local lower = globalStr:lower()
    if not lower:find("%d", 1, true) then return nil end
    local pat = lower:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
    pat = pat:gsub("%%%%d", "(%%d[%%d,]*)")
    return pat
end

local PAT_GOLD_LOCAL   = MakeCurrencyPattern(GOLD_AMOUNT)
local PAT_SILVER_LOCAL = MakeCurrencyPattern(SILVER_AMOUNT)
local PAT_COPPER_LOCAL = MakeCurrencyPattern(COPPER_AMOUNT)

local function ExtractCurrencyValue(lowerMsg, localPat, word, iconWord)
    local raw = nil
    if localPat then
        raw = lowerMsg:match(localPat)
    end
    if not raw then
        raw = lowerMsg:match("(%d[%d,]*)%s*" .. word)
    end
    if not raw then
        raw = lowerMsg:match("(%d[%d,]*)%s*|t[^|]*" .. iconWord .. "[^|]*|t")
    end
    if not raw then return 0 end
    return tonumber((raw:gsub(",", ""))) or 0
end

local function ParseMoneyFromChat(msg)
    if not ns.IsAccessibleString(msg) then return 0 end
    local clean = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local lower = clean:lower()

    local g = ExtractCurrencyValue(lower, PAT_GOLD_LOCAL, "gold", "goldicon")
    local s = ExtractCurrencyValue(lower, PAT_SILVER_LOCAL, "silver", "silvericon")
    local c = ExtractCurrencyValue(lower, PAT_COPPER_LOCAL, "copper", "coppericon")
    return (g * 10000) + (s * 100) + c
end

local function ExtractSelfLoot(msg)
    if not ns.IsAccessibleString(msg) then return nil, 0 end
    for _, entry in ipairs(SELF_LOOT_PATTERNS) do
        if entry.pat then
            if entry.hasCount then
                local linkPart, countStr = msg:match(entry.pat)
                if linkPart then
                    local link = linkPart:match("(|c%x+|Hitem:[^|]+|h%[[^%]]+%]|h|r)") or linkPart:match("(|Hitem:[^|]+|h%[[^%]]+%]|h)")
                    local count = tonumber(countStr) or 1
                    if link then return link, math.max(1, count) end
                end
            else
                local linkPart = msg:match(entry.pat)
                if linkPart then
                    local link = linkPart:match("(|c%x+|Hitem:[^|]+|h%[[^%]]+%]|h|r)") or linkPart:match("(|Hitem:[^|]+|h%[[^%]]+%]|h)")
                    if link then return link, 1 end
                end
            end
        end
    end
    return nil, 0
end

local function GetItemInfoSafe(itemLink)
    local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if type(fn) ~= "function" then return nil end
    local ok, name, link, quality, _, _, _, _, _, _, _, sellPrice = pcall(fn, itemLink)
    if not ok or not ns.IsAccessibleString(name) then return nil end
    if ns.IsSecret(quality) or type(quality) ~= "number" then quality = 0 end
    if ns.IsSecret(sellPrice) or type(sellPrice) ~= "number" then sellPrice = 0 end
    return name, link, quality, sellPrice
end

local function GetAuctionatorPrice(itemLink, itemID)
    if not Auctionator or not Auctionator.API or not Auctionator.API.v1 then return nil end
    local api = Auctionator.API.v1
    if type(api.GetAuctionPriceByItemLink) == "function" and ns.IsAccessibleString(itemLink) then
        local ok, price = pcall(api.GetAuctionPriceByItemLink, "InstanceHistory", itemLink)
        if ok and not ns.IsSecret(price) and type(price) == "number" and price > 0 then
            return price
        end
    end
    if type(api.GetAuctionPriceByItemID) == "function" and itemID then
        local ok, price = pcall(api.GetAuctionPriceByItemID, "InstanceHistory", itemID)
        if ok and not ns.IsSecret(price) and type(price) == "number" and price > 0 then
            return price
        end
    end
    return nil
end

local function GetTSMPrice(itemLink, itemID)
    if not TSM_API or type(TSM_API.GetCustomPriceValue) ~= "function" then return nil end
    local itemStr = nil
    if type(TSM_API.ToItemString) == "function" and ns.IsAccessibleString(itemLink) then
        local ok, converted = pcall(TSM_API.ToItemString, itemLink)
        if ok and ns.IsAccessibleString(converted) then
            itemStr = converted
        end
    end
    if not itemStr and itemID then
        itemStr = "i:" .. tostring(itemID)
    end
    if not itemStr then return nil end

    for _, src in ipairs({ "DBMarket", "DBMinBuyout", "DBHistorical" }) do
        local ok, price = pcall(TSM_API.GetCustomPriceValue, src, itemStr)
        if ok and not ns.IsSecret(price) and type(price) == "number" and price > 0 then
            return price
        end
    end
    return nil
end

local function GetItemUnitValueCopper(itemLink, itemID, quality, vendorPrice)
    local db = ns.db
    local source = (db and db.gphPriceSource) or "auto"
    local vPrice = (type(vendorPrice) == "number" and vendorPrice > 0) and vendorPrice or 0

    if source == "vendor" or (type(quality) == "number" and quality == 0) then
        return vPrice
    end

    local ahPrice = nil
    if source == "auctionator" then
        ahPrice = GetAuctionatorPrice(itemLink, itemID)
    elseif source == "tsm" then
        ahPrice = GetTSMPrice(itemLink, itemID)
    else
        ahPrice = GetAuctionatorPrice(itemLink, itemID) or GetTSMPrice(itemLink, itemID)
    end

    if ahPrice and ahPrice > 0 then
        return math.max(ahPrice, vPrice)
    end
    return vPrice
end

local function EnsureSession()
    local db = ns.db
    if not db then return nil end
    if type(db.gphSession) ~= "table" then
        db.gphSession = {
            char = st.charKey,
            zone = GetSafeZoneName(),
            running = false,
            autoPaused = false,
            elapsed = 0,
            lastTick = nil,
            rawGold = 0,
            lootValue = 0,
            itemCount = 0,
            samples = {},
            lastSampleElapsed = -SAMPLE_INTERVAL,
        }
    end
    local s = db.gphSession
    if type(s.samples) ~= "table" then s.samples = {} end
    s.elapsed = tonumber(s.elapsed) or 0
    s.rawGold = tonumber(s.rawGold) or 0
    s.lootValue = tonumber(s.lootValue) or 0
    s.itemCount = tonumber(s.itemCount) or 0
    s.lastSampleElapsed = tonumber(s.lastSampleElapsed) or -SAMPLE_INTERVAL
    return s
end

local function IsSessionActiveForPlayer(s)
    if not s or not s.running or s.autoPaused then return false end
    if s.char and st.charKey and s.char ~= st.charKey then return false end
    return true
end

local function CommitSessionElapsed(s, now)
    if not s then return end
    now = now or time()
    if IsSessionActiveForPlayer(s) and s.lastTick then
        local delta = now - s.lastTick
        if delta > 0 and delta < 300 then
            s.elapsed = s.elapsed + delta
        end
    end
    if IsSessionActiveForPlayer(s) then
        s.lastTick = now
    else
        s.lastTick = nil
    end
end

local function GetSessionMetrics(s)
    if not s then return 0, 0, 0 end
    local totalCopper = (s.rawGold or 0) + (s.lootValue or 0)
    local elapsed = math.max(0, s.elapsed or 0)
    local gph = 0
    if elapsed >= MIN_GPH_SECONDS and totalCopper > 0 then
        gph = math.floor((totalCopper * 3600) / elapsed + 0.5)
    end
    return totalCopper, gph, elapsed
end

local function GetSessionPeakGPH(s, liveGPH)
    local peak = liveGPH or 0
    if s and s.samples then
        for i = 1, #s.samples do
            local v = s.samples[i].gph or 0
            if v > peak then peak = v end
        end
    end
    return peak
end

local function PushSample(s, force)
    if not s then return end
    local _, gph, elapsed = GetSessionMetrics(s)
    if (not force) and (elapsed - (s.lastSampleElapsed or -SAMPLE_INTERVAL)) < SAMPLE_INTERVAL then
        return
    end
    if elapsed <= 0 and #s.samples > 0 then
        return
    end

    local samples = s.samples
    local last = samples[#samples]
    if last and last.t == elapsed then
        last.gph = gph
    else
        table.insert(samples, { t = elapsed, gph = gph })
    end
    s.lastSampleElapsed = elapsed

    if #samples > MAX_SAMPLES then
        local compacted = {}
        local stride = 2
        for i = 1, #samples, stride do
            table.insert(compacted, samples[i])
        end
        if compacted[#compacted] ~= samples[#samples] then
            table.insert(compacted, samples[#samples])
        end
        s.samples = compacted
    end
end

local function RecordRawGold(copper, source)
    if not copper or copper <= 0 then return end
    local db = ns.db
    if not db or not db.gphTrackRawGold then return end
    local s = EnsureSession()
    if not IsSessionActiveForPlayer(s) then return end

    local nowPrecise = GetTime()
    if (nowPrecise - pendingChatMoneyTime) > MONEY_DEDUPE_WINDOW then
        pendingChatMoney = 0
    end
    if (nowPrecise - pendingPlayerMoneyTime) > MONEY_DEDUPE_WINDOW then
        pendingPlayerMoney = 0
    end

    local toAdd = copper
    if source == "chat" then
        if pendingPlayerMoney > 0 then
            local matched = math.min(toAdd, pendingPlayerMoney)
            pendingPlayerMoney = pendingPlayerMoney - matched
            toAdd = toAdd - matched
        end
        if toAdd > 0 then
            pendingChatMoney = pendingChatMoney + toAdd
            pendingChatMoneyTime = nowPrecise
        end
    else
        if pendingChatMoney > 0 then
            local matched = math.min(toAdd, pendingChatMoney)
            pendingChatMoney = pendingChatMoney - matched
            toAdd = toAdd - matched
        end
        if toAdd > 0 then
            pendingPlayerMoney = pendingPlayerMoney + toAdd
            pendingPlayerMoneyTime = nowPrecise
        end
    end

    if toAdd <= 0 then return end

    CommitSessionElapsed(s, time())
    s.rawGold = (s.rawGold or 0) + toAdd
    PushSample(s, false)
    ns.UpdateGPHWindow()
end

function ns.StartGPHSession()
    local s = EnsureSession()
    if not s then return end
    local now = time()
    if s.char and st.charKey and s.char ~= st.charKey then
        s.char = st.charKey
    elseif not s.char then
        s.char = st.charKey
    end
    s.zone = GetSafeZoneName()
    s.running = true
    s.autoPaused = false
    s.lastTick = now
    lastKnownMoney = SafeGetMoney()
    pendingChatMoney = 0
    pendingPlayerMoney = 0
    if #s.samples == 0 then
        PushSample(s, true)
    end
    ns.UpdateGPHWindow()
end

function ns.PauseGPHSession(isAuto)
    local s = EnsureSession()
    if not s then return end
    CommitSessionElapsed(s, time())
    if isAuto then
        s.autoPaused = true
    else
        s.running = false
        s.autoPaused = false
    end
    s.lastTick = nil
    ns.UpdateGPHWindow()
end

function ns.ToggleGPHPause()
    local s = EnsureSession()
    if not s then return end
    if IsSessionActiveForPlayer(s) then
        ns.PauseGPHSession(false)
    else
        ns.StartGPHSession()
    end
end

function ns.ResetGPHSession()
    local db = ns.db
    if not db then return end
    local wasRunning = db.gphSession and db.gphSession.running and (not db.gphSession.autoPaused)
    db.gphSession = {
        char = st.charKey,
        zone = GetSafeZoneName(),
        running = wasRunning and true or false,
        autoPaused = false,
        elapsed = 0,
        lastTick = wasRunning and time() or nil,
        rawGold = 0,
        lootValue = 0,
        itemCount = 0,
        samples = {},
        lastSampleElapsed = -SAMPLE_INTERVAL,
    }
    lastKnownMoney = SafeGetMoney()
    pendingChatMoney = 0
    pendingPlayerMoney = 0
    if wasRunning then
        PushSample(db.gphSession, true)
    end
    ns.UpdateGPHWindow()
end

function ns.ResetGPHPosition()
    local db = ns.db
    local def = ns.defaults
    if not db then return end
    db.gphPoint, db.gphRelPoint = def.gphPoint, def.gphRelPoint
    db.gphX, db.gphY = def.gphX, def.gphY
    db.gphWidth, db.gphHeight = def.gphWidth, def.gphHeight
    db.gphGraphHeight = def.gphGraphHeight
    db.gphScale = def.gphScale
    ns.ApplyGPHLayout()
end

local function GetGraphColor()
    local db = ns.db
    if db and db.gphUseAccentColor then
        local r, g, b = ns.GetAccentColor()
        return r, g, b
    elseif db then
        return db.gphGraphR or 0.95, db.gphGraphG or 0.80, db.gphGraphB or 0.20
    end
    return 0.95, 0.80, 0.20
end

local function GetActivePriceSourceLabel()
    local db = ns.db
    local src = (db and db.gphPriceSource) or "auto"
    if src == "vendor" then return "Vendor" end
    if src == "auctionator" then
        return (Auctionator and Auctionator.API and Auctionator.API.v1) and "Auctionator" or "Vendor (No Auctionator)"
    end
    if src == "tsm" then
        return (TSM_API and TSM_API.GetCustomPriceValue) and "TSM" or "Vendor (No TSM)"
    end
    if Auctionator and Auctionator.API and Auctionator.API.v1 then
        return "Auctionator"
    elseif TSM_API and TSM_API.GetCustomPriceValue then
        return "TSM"
    end
    return "Vendor"
end

local NICE_GOLD_STEPS = { 1, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 10 }
local NICE_SILVER_STEPS = { 1000, 2000, 4000, 5000, 8000, 10000 }
local LOG10 = math.log(10)

local function ComputeNiceCeiling(rawPeakCopper)
    if not rawPeakCopper or rawPeakCopper <= 0 then
        return 10000
    end
    local target = rawPeakCopper * 1.12
    if target <= 10000 then
        for _, step in ipairs(NICE_SILVER_STEPS) do
            if target <= step then
                return step
            end
        end
        return 10000
    end

    local targetGold = target / 10000
    local mag = 10 ^ math.floor(math.log(targetGold) / LOG10)
    local norm = targetGold / mag
    for _, step in ipairs(NICE_GOLD_STEPS) do
        if norm <= step then
            return math.floor((step * mag * 10000) + 0.5)
        end
    end
    return math.floor((10 * mag * 10000) + 0.5)
end

local function FormatAxisMoney(copper, useSilverZero)
    copper = math.max(0, math.floor((copper or 0) + 0.5))
    if copper == 0 then
        return useSilverZero and "0s" or "0g"
    end
    if copper >= 10000000 then
        return string.format("%.1fk", copper / 10000000)
    elseif copper >= 100000 then
        return string.format("%dg", math.floor(copper / 10000 + 0.5))
    elseif copper >= 10000 then
        if (copper % 10000) == 0 then
            return string.format("%dg", copper / 10000)
        end
        return string.format("%.1fg", copper / 10000)
    elseif copper >= 100 then
        return string.format("%ds", math.floor(copper / 100 + 0.5))
    end
    return string.format("%dc", copper)
end

local plotPoints = {}

local function DrawGraph(graphFrame, s, liveGPH, liveElapsed)
    if not graphFrame or not graphFrame:IsShown() then return end

    local gw = graphFrame:GetWidth()
    local gh = graphFrame:GetHeight()
    if ns.IsSecret(gw) or type(gw) ~= "number" or gw <= 10 then
        gw = math.max(100, ((ns.db and ns.db.gphWidth) or 310) - LEFT_AXIS_W - RIGHT_AXIS_W - 28)
    end
    if ns.IsSecret(gh) or type(gh) ~= "number" or gh <= 10 then
        gh = math.max(36, (ns.db and ns.db.gphGraphHeight) or 76)
    end

    local padX = 2
    local padY = 4
    local innerW = math.max(10, gw - (padX * 2))
    local innerH = math.max(10, gh - (padY * 2))

    local gr, gg, gb = GetGraphColor()
    local samples = (s and s.samples) or {}

    wipe(plotPoints)
    for i = 1, #samples do
        plotPoints[i] = samples[i].gph or 0
    end
    if #samples > 0 and liveElapsed and liveElapsed >= MIN_GPH_SECONDS then
        local lastSample = samples[#samples]
        if not lastSample or liveElapsed > (lastSample.t or 0) then
            plotPoints[#plotPoints + 1] = liveGPH or 0
        else
            plotPoints[#plotPoints] = liveGPH or 0
        end
    end

    local n = #plotPoints
    local cols = graphFrame.cols
    local lines = graphFrame.lines

    for _, col in ipairs(cols) do
        col.fill:Hide()
        col.cap:Hide()
    end
    for _, line in ipairs(lines) do
        line:Hide()
    end

    if graphFrame.peakLine then
        graphFrame.peakLine:Hide()
    end

    if n == 0 then
        graphFrame.emptyText:Show()
        graphFrame.yTopLabel:SetText("1g")
        graphFrame.yMidLabel:SetText("50s")
        graphFrame.yBotLabel:SetText("0g")
        graphFrame.yTopLabel:SetAlpha(0.35)
        graphFrame.yMidLabel:SetAlpha(0.35)
        graphFrame.yBotLabel:SetAlpha(0.35)
        graphFrame.rCurLabel:Hide()
        graphFrame.rPeakLabel:Hide()
        return
    end
    graphFrame.emptyText:Hide()

    local peakGPH = 0
    for i = 1, n do
        if plotPoints[i] > peakGPH then
            peakGPH = plotPoints[i]
        end
    end

    local maxGPH = ComputeNiceCeiling(peakGPH)
    local useSilverZero = (maxGPH < 10000)

    graphFrame.yTopLabel:SetText(FormatAxisMoney(maxGPH, useSilverZero))
    graphFrame.yMidLabel:SetText(FormatAxisMoney(math.floor(maxGPH * 0.5 + 0.5), useSilverZero))
    graphFrame.yBotLabel:SetText(FormatAxisMoney(0, useSilverZero))
    graphFrame.yTopLabel:SetAlpha(1)
    graphFrame.yMidLabel:SetAlpha(1)
    graphFrame.yBotLabel:SetAlpha(1)

    local numCols = math.max(12, math.min(MAX_SAMPLES, math.floor(innerW / 3)))
    local colW = innerW / numCols
    local rightEdge = padX + innerW
    local hasLines = (type(graphFrame.CreateLine) == "function")

    local prevX, prevY = nil, nil
    local lastY = padY
    for i = 1, numCols do
        local frac = (numCols > 1) and ((i - 1) / (numCols - 1)) or 0
        local val
        if n == 1 then
            val = plotPoints[1]
        else
            local pos = 1 + (frac * (n - 1))
            local lo = math.floor(pos)
            local hi = math.min(n, lo + 1)
            local t = pos - lo
            local vLo = plotPoints[lo]
            local vHi = plotPoints[hi]
            val = vLo + ((vHi - vLo) * t)
        end

        local norm = math.max(0, math.min(1, val / maxGPH))
        local h = math.max(2, norm * innerH)
        local xLeft = padX + ((i - 1) * colW)
        local drawW = math.min(colW + 1, rightEdge - xLeft)
        local xMid = xLeft + (colW * 0.5)
        local yTop = padY + h
        lastY = yTop

        local col = cols[i]
        if not col then
            local fill = graphFrame:CreateTexture(nil, "ARTWORK")
            local cap = graphFrame:CreateTexture(nil, "OVERLAY")
            col = { fill = fill, cap = cap }
            cols[i] = col
        end

        col.fill:ClearAllPoints()
        col.fill:SetPoint("BOTTOMLEFT", graphFrame, "BOTTOMLEFT", xLeft, padY)
        col.fill:SetSize(math.max(1, drawW), h)
        col.fill:SetColorTexture(gr, gg, gb, 0.24)
        col.fill:Show()

        if hasLines then
            if prevX and prevY then
                local lineIdx = i - 1
                local seg = lines[lineIdx]
                if not seg then
                    seg = graphFrame:CreateLine(nil, "OVERLAY")
                    seg:SetThickness(2)
                    lines[lineIdx] = seg
                end
                seg:SetColorTexture(gr, gg, gb, 0.95)
                seg:SetStartPoint("BOTTOMLEFT", graphFrame, prevX, prevY)
                seg:SetEndPoint("BOTTOMLEFT", graphFrame, xMid, yTop)
                seg:Show()
            end
        else
            col.cap:ClearAllPoints()
            col.cap:SetPoint("BOTTOMLEFT", graphFrame, "BOTTOMLEFT", xLeft, yTop - 2)
            col.cap:SetSize(math.max(1, drawW), 2)
            col.cap:SetColorTexture(gr, gg, gb, 0.95)
            col.cap:Show()
        end

        prevX, prevY = xMid, yTop
    end

    local curVal = plotPoints[n] or 0
    local clampedCurY = math.max(padY + 5, math.min(gh - padY - 5, lastY))
    graphFrame.rCurLabel:ClearAllPoints()
    graphFrame.rCurLabel:SetPoint("LEFT", graphFrame, "BOTTOMRIGHT", 4, clampedCurY)
    graphFrame.rCurLabel:SetText(FormatAxisMoney(curVal, useSilverZero))
    graphFrame.rCurLabel:SetTextColor(gr, gg, gb, 1)
    graphFrame.rCurLabel:Show()

    if peakGPH > 0 and peakGPH > (curVal * 1.04) then
        local peakY = padY + math.max(2, math.min(1, peakGPH / maxGPH) * innerH)
        local clampedPeakY = math.max(padY + 5, math.min(gh - padY - 5, peakY))
        if graphFrame.peakLine then
            graphFrame.peakLine:ClearAllPoints()
            graphFrame.peakLine:SetPoint("BOTTOMLEFT", graphFrame, "BOTTOMLEFT", padX, peakY)
            graphFrame.peakLine:SetPoint("BOTTOMRIGHT", graphFrame, "BOTTOMRIGHT", -padX, peakY)
            graphFrame.peakLine:SetColorTexture(gr, gg, gb, 0.28)
            graphFrame.peakLine:Show()
        end
        if math.abs(clampedPeakY - clampedCurY) >= 11 then
            graphFrame.rPeakLabel:ClearAllPoints()
            graphFrame.rPeakLabel:SetPoint("LEFT", graphFrame, "BOTTOMRIGHT", 4, clampedPeakY)
            graphFrame.rPeakLabel:SetText(FormatAxisMoney(peakGPH, useSilverZero))
            graphFrame.rPeakLabel:Show()
        else
            graphFrame.rPeakLabel:Hide()
        end
    else
        graphFrame.rPeakLabel:Hide()
    end
end

local function FormatFooterElapsed(seconds)
    seconds = math.max(0, math.floor((seconds or 0) + 0.5))
    if seconds < 60 then
        return string.format("%ds", seconds)
    elseif seconds < 3600 then
        return string.format("%dm %ds", math.floor(seconds / 60), seconds % 60)
    end
    return string.format("%d min", math.floor(seconds / 60))
end

local function CreateSmallHeaderBtn(parent, labelText, tooltipTitle, tooltipDesc, onClick)
    local btn = ns.CreateElvButton(parent, labelText, 20, 18, onClick, 10)
    btn:HookScript("OnEnter", function(self)
        local r, g, b = ns.GetAccentColor()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(tooltipTitle, r, g, b)
        if tooltipDesc then
            GameTooltip:AddLine(tooltipDesc, 0.85, 0.85, 0.85, true)
        end
        GameTooltip:Show()
    end)
    btn:HookScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    return btn
end

local function ShowGPHBreakdownTooltip(owner)
    local s = EnsureSession()
    if not s then return end
    local totalCopper, gph, elapsed = GetSessionMetrics(s)
    local peakGPH = GetSessionPeakGPH(s, gph)
    local r, g, b = ns.GetAccentColor()
    GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("GPH Session Breakdown", r, g, b)
    GameTooltip:AddDoubleLine("Gold Per Hour:", ns.FormatMoney(gph, false) .. " / hr", 0.8, 0.8, 0.8, 1, 1, 1)
    if peakGPH > 0 then
        GameTooltip:AddDoubleLine("Peak GPH:", ns.FormatMoney(peakGPH, false) .. " / hr", 0.8, 0.8, 0.8, 1, 0.88, 0.45)
    end
    GameTooltip:AddDoubleLine("Session Total:", ns.FormatMoney(totalCopper, true), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddDoubleLine("Raw Gold:", ns.FormatMoney(s.rawGold or 0, true), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddDoubleLine("Loot Value:", ns.FormatMoney(s.lootValue or 0, true), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddDoubleLine("Items Looted:", tostring(s.itemCount or 0), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddDoubleLine("Active Time:", ns.FormatShortDuration(elapsed), 0.8, 0.8, 0.8, 1, 1, 1)
    GameTooltip:AddDoubleLine("Price Source:", GetActivePriceSourceLabel(), 0.7, 0.7, 0.7, 0.85, 0.85, 0.85)
    GameTooltip:Show()
end

function ns.CreateGPHWindow()
    if gphFrame then return gphFrame end
    local db = ns.db

    local MIN_W, MIN_H = 240, 136
    local MAX_W, MAX_H = 540, 340

    gphFrame = CreateFrame("Frame", "InstanceHistoryGPHFrame", UIParent)
    gphFrame:SetSize(db.gphWidth or 310, (db.gphGraphHeight or 76) + GRAPH_CHROME_H)
    gphFrame:SetPoint(db.gphPoint or "CENTER", UIParent, db.gphRelPoint or "CENTER", db.gphX or 280, db.gphY or 0)
    gphFrame:SetFrameStrata("MEDIUM")
    gphFrame:SetClampedToScreen(true)
    gphFrame:SetMovable(true)
    gphFrame:SetResizable(true)
    gphFrame:EnableMouse(true)
    ns.SkinElvFrame(gphFrame, { ns.ELV_BG[1], ns.ELV_BG[2], ns.ELV_BG[3], db.gphBgAlpha or 0.92 }, ns.ELV_BORDER)
    ns.gphFrame = gphFrame

    if gphFrame.SetResizeBounds then
        gphFrame:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
    else
        if gphFrame.SetMinResize then gphFrame:SetMinResize(MIN_W, MIN_H) end
        if gphFrame.SetMaxResize then gphFrame:SetMaxResize(MAX_W, MAX_H) end
    end

    local header = CreateFrame("Frame", nil, gphFrame)
    header:SetPoint("TOPLEFT", gphFrame, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", gphFrame, "TOPRIGHT", -1, -1)
    header:SetHeight(24)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if ns.db and not ns.db.gphLocked then
            gphFrame:StartMoving()
        end
    end)
    header:SetScript("OnDragStop", function()
        gphFrame:StopMovingOrSizing()
        local p, _, rp, x, y = gphFrame:GetPoint()
        if ns.db and not ns.IsSecret(x) and not ns.IsSecret(y) and type(x) == "number" and type(y) == "number" then
            ns.db.gphPoint, ns.db.gphRelPoint = p, rp
            ns.db.gphX, ns.db.gphY = math.floor(x + 0.5), math.floor(y + 0.5)
        end
    end)

    local headerBg = header:CreateTexture(nil, "BACKGROUND")
    headerBg:SetAllPoints(header)
    headerBg:SetColorTexture(0.11, 0.11, 0.11, 0.95)

    local headerLine = header:CreateTexture(nil, "ARTWORK")
    headerLine:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerLine:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerLine:SetHeight(1)

    local title = header:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(title, 11)
    title:SetPoint("LEFT", header, "LEFT", 8, 0)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)

    local closeBtn = CreateSmallHeaderBtn(header, "X", "Close GPH Window", "Re-open anytime with /ih gph or Middle-Click on the minimap button.", function()
        if ns.db then ns.db.gphShown = false end
        gphFrame:Hide()
    end)
    closeBtn:SetPoint("RIGHT", header, "RIGHT", -3, 0)

    local lockBtn = CreateSmallHeaderBtn(header, "U", "Lock / Unlock Window", "Locks the GPH window position and size.", function()
        if not ns.db then return end
        ns.db.gphLocked = not ns.db.gphLocked
        if ns.ui.optGphLockCB then ns.ui.optGphLockCB:Refresh() end
        ns.ApplyGPHLayout()
    end)
    lockBtn:SetPoint("RIGHT", closeBtn, "LEFT", -3, 0)

    local resetBtn = CreateSmallHeaderBtn(header, "R", "Reset Session", "Clears the current GPH session gold, loot value, timer, and graph.", function()
        ns.ResetGPHSession()
    end)
    resetBtn:SetPoint("RIGHT", lockBtn, "LEFT", -3, 0)

    local playBtn = CreateSmallHeaderBtn(header, ">", "Start / Pause Session", "Starts or pauses the active GPH farming timer.", function()
        ns.ToggleGPHPause()
    end)
    playBtn:SetPoint("RIGHT", resetBtn, "LEFT", -3, 0)

    title:SetPoint("RIGHT", playBtn, "LEFT", -6, 0)

    local summaryHit = CreateFrame("Frame", nil, gphFrame)
    summaryHit:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
    summaryHit:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, 0)
    summaryHit:SetHeight(44)
    summaryHit:EnableMouse(true)
    summaryHit:SetScript("OnEnter", ShowGPHBreakdownTooltip)
    summaryHit:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local totalText = summaryHit:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(totalText, 11)
    totalText:SetPoint("TOPRIGHT", summaryHit, "TOPRIGHT", -10, -10)
    totalText:SetJustifyH("RIGHT")
    totalText:SetWordWrap(false)

    local gphText = summaryHit:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(gphText, 17)
    gphText:SetPoint("TOPLEFT", summaryHit, "TOPLEFT", 10, -7)
    gphText:SetPoint("RIGHT", totalText, "LEFT", -6, 0)
    gphText:SetJustifyH("LEFT")
    gphText:SetWordWrap(false)

    local breakdownText = summaryHit:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(breakdownText, 10)
    breakdownText:SetPoint("TOPLEFT", summaryHit, "TOPLEFT", 10, -29)
    breakdownText:SetPoint("TOPRIGHT", summaryHit, "TOPRIGHT", -10, -29)
    breakdownText:SetJustifyH("LEFT")
    breakdownText:SetWordWrap(false)
    breakdownText:SetTextColor(0.75, 0.75, 0.75, 1)

    local graphFrame = CreateFrame("Frame", nil, gphFrame)
    graphFrame:SetPoint("TOPLEFT", header, "BOTTOMLEFT", LEFT_AXIS_W + 10, -46)
    graphFrame:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -(RIGHT_AXIS_W + 10), -46)
    graphFrame:SetHeight(db.gphGraphHeight or 76)
    graphFrame:EnableMouse(true)
    ns.SkinElvFrame(graphFrame, { 0.05, 0.05, 0.05, 0.85 }, ns.ELV_BORDER)
    graphFrame.cols = {}
    graphFrame.lines = {}

    graphFrame.gridLines = {}
    for idx, frac in ipairs({ 0.25, 0.50, 0.75 }) do
        local gl = graphFrame:CreateTexture(nil, "BACKGROUND", nil, 1)
        gl:SetHeight(1)
        gl:SetColorTexture(1, 1, 1, frac == 0.50 and 0.10 or 0.05)
        gl.frac = frac
        graphFrame.gridLines[idx] = gl
    end

    local peakLine = graphFrame:CreateTexture(nil, "ARTWORK", nil, 2)
    peakLine:SetHeight(1)
    peakLine:Hide()
    graphFrame.peakLine = peakLine

    local function CreateAxisLabel(justifyH, r, g, b)
        local fs = graphFrame:CreateFontString(nil, "OVERLAY")
        ns.ApplyConfiguredFont(fs, 9)
        fs:SetJustifyH(justifyH)
        fs:SetWordWrap(false)
        fs:SetTextColor(r, g, b, 1)
        return fs
    end

    local yTopLabel = CreateAxisLabel("RIGHT", 0.68, 0.68, 0.68)
    yTopLabel:SetWidth(LEFT_AXIS_W)
    yTopLabel:SetPoint("RIGHT", graphFrame, "TOPLEFT", -4, -5)

    local yMidLabel = CreateAxisLabel("RIGHT", 0.56, 0.56, 0.56)
    yMidLabel:SetWidth(LEFT_AXIS_W)
    yMidLabel:SetPoint("RIGHT", graphFrame, "LEFT", -4, 0)

    local yBotLabel = CreateAxisLabel("RIGHT", 0.52, 0.52, 0.52)
    yBotLabel:SetWidth(LEFT_AXIS_W)
    yBotLabel:SetPoint("RIGHT", graphFrame, "BOTTOMLEFT", -4, 5)

    local rCurLabel = CreateAxisLabel("LEFT", 0.95, 0.80, 0.20)
    rCurLabel:SetWidth(RIGHT_AXIS_W)
    rCurLabel:Hide()

    local rPeakLabel = CreateAxisLabel("LEFT", 0.85, 0.76, 0.48)
    rPeakLabel:SetWidth(RIGHT_AXIS_W)
    rPeakLabel:Hide()

    graphFrame.yTopLabel = yTopLabel
    graphFrame.yMidLabel = yMidLabel
    graphFrame.yBotLabel = yBotLabel
    graphFrame.rCurLabel = rCurLabel
    graphFrame.rPeakLabel = rPeakLabel

    local graphEmpty = graphFrame:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(graphEmpty, 10)
    graphEmpty:SetPoint("CENTER", graphFrame, "CENTER", 0, 0)
    graphEmpty:SetTextColor(0.50, 0.50, 0.50, 1)
    graphEmpty:SetText("Press > to start tracking")
    graphFrame.emptyText = graphEmpty

    graphFrame:SetScript("OnEnter", ShowGPHBreakdownTooltip)
    graphFrame:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local footerLeft = gphFrame:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(footerLeft, 10)
    footerLeft:SetPoint("BOTTOMLEFT", gphFrame, "BOTTOMLEFT", 10, 7)
    footerLeft:SetTextColor(0.95, 0.78, 0.25, 1)

    local footerRight = gphFrame:CreateFontString(nil, "OVERLAY")
    ns.ApplyConfiguredFont(footerRight, 10)
    footerRight:SetPoint("BOTTOMRIGHT", gphFrame, "BOTTOMRIGHT", -16, 7)
    footerRight:SetTextColor(0.75, 0.75, 0.75, 1)

    local resizeGrip = CreateFrame("Button", nil, gphFrame)
    resizeGrip:SetSize(14, 14)
    resizeGrip:SetPoint("BOTTOMRIGHT", gphFrame, "BOTTOMRIGHT", -2, 2)
    resizeGrip:SetFrameLevel(gphFrame:GetFrameLevel() + 10)

    local gripLines = {}
    for idx, spec in ipairs({ { 9, 2 }, { 5, 5 }, { 2, 8 } }) do
        local line = resizeGrip:CreateTexture(nil, "OVERLAY")
        line:SetSize(spec[1], 2)
        line:SetPoint("BOTTOMRIGHT", resizeGrip, "BOTTOMRIGHT", -1, spec[2])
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
        if btn == "LeftButton" and ns.db and not ns.db.gphLocked then
            gphFrame:StartSizing("BOTTOMRIGHT")
        end
    end)
    resizeGrip:SetScript("OnMouseUp", function()
        gphFrame:StopMovingOrSizing()
        local w = gphFrame:GetWidth()
        local h = gphFrame:GetHeight()
        if ns.db and not ns.IsSecret(w) and not ns.IsSecret(h) and type(w) == "number" and type(h) == "number" then
            ns.db.gphWidth = math.floor(w + 0.5)
            ns.db.gphHeight = math.floor(h + 0.5)
            if ns.db.gphShowGraph then
                ns.db.gphGraphHeight = math.max(36, math.min(200, ns.db.gphHeight - GRAPH_CHROME_H))
            end
        end
        if ns.ui.RefreshGPHOptions then ns.ui.RefreshGPHOptions() end
        ns.ApplyGPHLayout()
    end)

    gphFrame.header = header
    gphFrame.headerBg = headerBg
    gphFrame.headerLine = headerLine
    gphFrame.title = title
    gphFrame.playBtn = playBtn
    gphFrame.resetBtn = resetBtn
    gphFrame.lockBtn = lockBtn
    gphFrame.gphText = gphText
    gphFrame.totalText = totalText
    gphFrame.breakdownText = breakdownText
    gphFrame.graphFrame = graphFrame
    gphFrame.footerLeft = footerLeft
    gphFrame.footerRight = footerRight
    gphFrame.resizeGrip = resizeGrip
    gphFrame.ColorGripLines = ColorGripLines

    gphFrame:SetScript("OnSizeChanged", function()
        if gphFrame:IsShown() then
            ns.UpdateGPHWindow()
        end
    end)

    ns.RegisterThemeCallback(function()
        ns.ApplyGPHLayout()
    end)

    if db.gphShown then
        gphFrame:Show()
    else
        gphFrame:Hide()
    end

    ns.ApplyGPHLayout()
    return gphFrame
end

function ns.ApplyGPHLayout()
    local db = ns.db
    if not db or not gphFrame then return end

    local r, g, b = ns.GetAccentColor()
    local alpha = math.max(0.15, math.min(1.0, db.gphBgAlpha or 0.92))
    local showGraph = (db.gphShowGraph ~= false)
    local graphH = math.max(36, math.min(200, db.gphGraphHeight or 76))
    local targetW = math.max(240, math.min(540, db.gphWidth or 310))
    local targetH = showGraph and math.max(136, graphH + GRAPH_CHROME_H) or COMPACT_H

    gphFrame:SetScale(db.gphScale or 1.0)
    gphFrame:SetSize(targetW, targetH)
    gphFrame:ClearAllPoints()
    gphFrame:SetPoint(db.gphPoint or "CENTER", UIParent, db.gphRelPoint or "CENTER", db.gphX or 280, db.gphY or 0)

    gphFrame._elvBg:SetColorTexture(ns.ELV_BG[1], ns.ELV_BG[2], ns.ELV_BG[3], alpha)
    gphFrame.headerBg:SetColorTexture(0.11, 0.11, 0.11, math.min(1, alpha + 0.05))
    gphFrame.headerLine:SetColorTexture(r, g, b, 0.9)
    gphFrame.ColorGripLines(r, g, b, 0.85)

    ns.ApplyConfiguredFont(gphFrame.title, 11)
    ns.ApplyConfiguredFont(gphFrame.gphText, 17)
    ns.ApplyConfiguredFont(gphFrame.totalText, 11)
    ns.ApplyConfiguredFont(gphFrame.breakdownText, 10)
    ns.ApplyConfiguredFont(gphFrame.footerLeft, 10)
    ns.ApplyConfiguredFont(gphFrame.footerRight, 10)
    ns.ApplyConfiguredFont(gphFrame.graphFrame.emptyText, 10)
    ns.ApplyConfiguredFont(gphFrame.graphFrame.yTopLabel, 9)
    ns.ApplyConfiguredFont(gphFrame.graphFrame.yMidLabel, 9)
    ns.ApplyConfiguredFont(gphFrame.graphFrame.yBotLabel, 9)
    ns.ApplyConfiguredFont(gphFrame.graphFrame.rCurLabel, 9)
    ns.ApplyConfiguredFont(gphFrame.graphFrame.rPeakLabel, 9)

    local gf = gphFrame.graphFrame
    if showGraph then
        local padY = 4
        local innerH = math.max(10, graphH - (padY * 2))
        gf:ClearAllPoints()
        gf:SetPoint("TOPLEFT", gphFrame.header, "BOTTOMLEFT", LEFT_AXIS_W + 10, -46)
        gf:SetPoint("TOPRIGHT", gphFrame.header, "BOTTOMRIGHT", -(RIGHT_AXIS_W + 10), -46)
        gf:SetHeight(graphH)
        gf:Show()
        for _, gl in ipairs(gf.gridLines) do
            gl:ClearAllPoints()
            local yPos = math.floor(padY + (innerH * gl.frac) + 0.5)
            gl:SetPoint("BOTTOMLEFT", gf, "BOTTOMLEFT", 2, yPos)
            gl:SetPoint("BOTTOMRIGHT", gf, "BOTTOMRIGHT", -2, yPos)
        end
    else
        gf:Hide()
    end

    gphFrame.lockBtn.label:SetText(db.gphLocked and "L" or "U")
    if db.gphLocked then
        ns.SetButtonRestBorder(gphFrame.lockBtn, r, g, b, 0.9)
        gphFrame.resizeGrip:Hide()
    else
        ns.SetButtonRestBorder(gphFrame.lockBtn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
        gphFrame.resizeGrip:SetShown(showGraph)
    end

    ns.UpdateGPHWindow()
end

function ns.UpdateGPHWindow()
    local db = ns.db
    if not db or not gphFrame then return end

    local s = EnsureSession()
    local now = time()
    CommitSessionElapsed(s, now)
    if IsSessionActiveForPlayer(s) then
        PushSample(s, false)
    end

    if not gphFrame:IsShown() then return end

    local _, _, _, hex = ns.GetAccentColor()
    local totalCopper, gph, elapsed = GetSessionMetrics(s)
    local active = IsSessionActiveForPlayer(s)

    local zoneLabel = (s.zone and s.zone ~= "") and s.zone or "Gold Per Hour"
    gphFrame.title:SetText(string.format("|cff%sGPH|r |cff888888•|r %s", hex, zoneLabel))

    if active then
        gphFrame.playBtn.label:SetText("||||")
        ns.SetButtonRestBorder(gphFrame.playBtn, 0.25, 0.90, 0.25, 1)
    elseif s.running and s.autoPaused then
        gphFrame.playBtn.label:SetText(">")
        ns.SetButtonRestBorder(gphFrame.playBtn, 0.85, 0.65, 0.15, 1)
    else
        gphFrame.playBtn.label:SetText(">")
        ns.SetButtonRestBorder(gphFrame.playBtn, ns.ELV_BORDER[1], ns.ELV_BORDER[2], ns.ELV_BORDER[3], 1)
    end

    gphFrame.gphText:SetText(string.format("%s |cffffffffan hour|r", ns.FormatMoney(gph, false)))
    gphFrame.totalText:SetText(string.format("|cff999999Total:|r %s", ns.FormatMoney(totalCopper, totalCopper < 10000)))

    local rawGold = s.rawGold or 0
    local lootVal = s.lootValue or 0
    local itemCount = s.itemCount or 0
    gphFrame.breakdownText:SetText(string.format(
        "|cff888888Gold:|r %s  |cff555555•|r  |cff888888Loot:|r %s |cff777777(%d)|r",
        ns.FormatMoney(rawGold, rawGold < 10000),
        ns.FormatMoney(lootVal, lootVal < 10000),
        itemCount
    ))

    if active then
        gphFrame.footerLeft:SetText("")
    elseif s.running and s.autoPaused then
        gphFrame.footerLeft:SetText("Paused (Outside)")
        gphFrame.footerLeft:SetTextColor(0.95, 0.78, 0.25, 1)
    elseif s.char and st.charKey and s.char ~= st.charKey and (s.running or elapsed > 0) then
        gphFrame.footerLeft:SetText("Paused (Alt)")
        gphFrame.footerLeft:SetTextColor(0.75, 0.75, 0.75, 1)
    elseif elapsed > 0 then
        gphFrame.footerLeft:SetText("Paused")
        gphFrame.footerLeft:SetTextColor(0.95, 0.78, 0.25, 1)
    else
        gphFrame.footerLeft:SetText("")
    end

    gphFrame.footerRight:SetText(FormatFooterElapsed(elapsed))

    if gphFrame.graphFrame:IsShown() then
        DrawGraph(gphFrame.graphFrame, s, gph, elapsed)
    end
end

function ns.ToggleGPHWindow()
    ns.CreateGPHWindow()
    local nextState = not gphFrame:IsShown()
    if ns.db then ns.db.gphShown = nextState end
    gphFrame:SetShown(nextState)
    if nextState then
        ns.ApplyGPHLayout()
    end
end

function ns.OnInstanceStateChanged(inInstance, instanceType, instanceName)
    local db = ns.db
    if not db then return end
    local s = EnsureSession()
    if not s then return end

    ClearBlockedMoneyWindows()
    lastKnownMoney = SafeGetMoney()

    local isSameChar = (not s.char) or (not st.charKey) or (s.char == st.charKey)

    if inInstance and (instanceType == "party" or instanceType == "raid") then
        if isSameChar then
            if ns.IsAccessibleString(instanceName) and instanceName ~= "" then
                s.zone = instanceName
            end
            if s.running and s.autoPaused then
                s.autoPaused = false
                s.lastTick = time()
                lastKnownMoney = SafeGetMoney()
            elseif (not s.running) and db.gphAutoStartInInstance and instanceType == "party" then
                ns.StartGPHSession()
            end
        end
    else
        if isSameChar and s.running and (not s.autoPaused) and db.gphAutoPauseOutside then
            ns.PauseGPHSession(true)
        end
    end

    ns.UpdateGPHWindow()
end

local function RecordLootValue(itemLink, count, attempt)
    local db = ns.db
    local s = EnsureSession()
    if not db or not s or not IsSessionActiveForPlayer(s) then return end

    local itemID = tonumber(itemLink:match("item:(%d+)"))
    local name, _, quality, sellPrice = GetItemInfoSafe(itemLink)
    if not name then
        attempt = attempt or 1
        if attempt <= 2 then
            if itemID and C_Item and C_Item.RequestLoadItemDataByID then
                pcall(C_Item.RequestLoadItemDataByID, itemID)
            end
            C_Timer.After(0.5, function()
                RecordLootValue(itemLink, count, attempt + 1)
            end)
        end
        return
    end

    local minQ = db.gphMinQuality or 0
    if quality < minQ then return end

    local unitVal = GetItemUnitValueCopper(itemLink, itemID, quality, sellPrice)
    if unitVal > 0 then
        CommitSessionElapsed(s, time())
        s.lootValue = (s.lootValue or 0) + (unitVal * count)
        s.itemCount = (s.itemCount or 0) + count
        PushSample(s, false)
        ns.UpdateGPHWindow()
    end
end

local gphTickFrame = CreateFrame("Frame")
local tickAccum = 0
gphTickFrame:SetScript("OnUpdate", function(_, elapsed)
    tickAccum = tickAccum + elapsed
    if tickAccum < 1.0 then return end
    tickAccum = 0

    local db = ns.db
    if not db then return end
    local s = db.gphSession
    local active = IsSessionActiveForPlayer(s)
    if active or (gphFrame and gphFrame:IsShown()) then
        ns.UpdateGPHWindow()
    end
end)

ns.RegisterInitCallback(function()
    ClearBlockedMoneyWindows()
    lastKnownMoney = SafeGetMoney()
    local s = EnsureSession()
    if s then
        s.lastTick = nil
        if IsSessionActiveForPlayer(s) then
            s.lastTick = time()
        end
    end
    ns.CreateGPHWindow()
end)

ns.RegisterEventHandler("PLAYER_ENTERING_WORLD", function()
    ClearBlockedMoneyWindows()
    lastKnownMoney = SafeGetMoney()
    local s = EnsureSession()
    if s and IsSessionActiveForPlayer(s) then
        s.lastTick = time()
    end
    ns.UpdateGPHWindow()
end)

ns.RegisterEventHandler("ZONE_CHANGED_NEW_AREA", function()
    ClearBlockedMoneyWindows()
    lastKnownMoney = SafeGetMoney()
end)

ns.RegisterEventHandler("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function()
    ClearBlockedMoneyWindows()
    lastKnownMoney = SafeGetMoney()
end)

ns.RegisterEventHandler("PLAYER_LOGOUT", function()
    local s = ns.db and ns.db.gphSession
    if s then
        CommitSessionElapsed(s, time())
        s.lastTick = nil
    end
end)

ns.RegisterEventHandler("CHAT_MSG_MONEY", function(_, msg)
    if not ns.IsAccessibleString(msg) then return end
    local amount = ParseMoneyFromChat(msg)
    if amount > 0 then
        RecordRawGold(amount, "chat")
    end
end)

ns.RegisterEventHandler("PLAYER_MONEY", function()
    local cur = SafeGetMoney()
    if not cur then return end
    local prev = lastKnownMoney
    lastKnownMoney = cur
    if not prev then return end

    if IsMoneyBlocked() then return end

    local delta = cur - prev
    if delta <= 0 then return end

    RecordRawGold(delta, "money")
end)

ns.RegisterEventHandler("CHAT_MSG_LOOT", function(_, msg)
    if not ns.IsAccessibleString(msg) then return end
    local s = ns.db and ns.db.gphSession
    if not IsSessionActiveForPlayer(s) then return end

    local itemLink, count = ExtractSelfLoot(msg)
    if itemLink then
        RecordLootValue(itemLink, count, 1)
    end
end)

local function BindBlockEvents(flagKey, openEv, closeEv)
    ns.RegisterEventHandler(openEv, function()
        blockedMoneyWindows[flagKey] = true
        lastKnownMoney = SafeGetMoney()
    end)
    ns.RegisterEventHandler(closeEv, function()
        blockedMoneyWindows[flagKey] = false
        lastKnownMoney = SafeGetMoney()
    end)
end

BindBlockEvents("merchant", "MERCHANT_SHOW", "MERCHANT_CLOSED")
BindBlockEvents("mail", "MAIL_SHOW", "MAIL_CLOSED")
BindBlockEvents("auction", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED")
BindBlockEvents("trade", "TRADE_SHOW", "TRADE_CLOSED")
BindBlockEvents("bank", "BANKFRAME_OPENED", "BANKFRAME_CLOSED")
