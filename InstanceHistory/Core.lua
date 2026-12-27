local addonName, ns = ...

ns.addonName = addonName

ns.HOUR_SECONDS = 3600
ns.LOCK_SAFETY_BUFFER = 120
ns.LOCK_DURATION = ns.HOUR_SECONDS + ns.LOCK_SAFETY_BUFFER
ns.MAX_LEVEL = 60
ns.INSTANCE_CAP = 5
ns.INSTANCE_WARN = 4
ns.LEADER_SWAP_SECONDS = 120
ns.MAX_DYNAMIC_PACE = 780
ns.SESSION_AVG_WINDOW = 9000

ns.DEFAULT_ACCENT = { r = 0.09, g = 0.52, b = 0.82 }
ns.DEFAULT_BAR_TEX = "Interface\\TargetingFrame\\UI-StatusBar"
ns.PREVIEW_REMAINING = { 1745, 2074, 2466, 2850, 3211 }

ns.ELV_BG        = { 0.08, 0.08, 0.08, 0.95 }
ns.ELV_WIDGET_BG = { 0.12, 0.12, 0.12, 1.00 }
ns.ELV_BORDER    = { 0.22, 0.22, 0.22, 1.00 }

ns.AUTO_LOG_RAIDS = {
    { key = "hyjal",  name = "Hyjal Summit",     mapID = 2981, patterns = { "hyjal summit" } },
    { key = "barrow", name = "The Barrow Deeps", mapID = 3052, patterns = { "barrow deeps" } },
    { key = "onyxia", name = "Onyxia's Lair",    mapID = 249,  patterns = { "onyxia" } },
}

ns.VISIBILITY_DUNGEONS = {
    { key = "scholo",    name = "Scholomance",               levels = "58-60", mapID = 289,  patterns = { "scholomance" } },
    { key = "shapers",   name = "Shaper's Terrace",          levels = "58-60", mapID = 3001, patterns = { "shaper's terrace", "shapers terrace" } },
    { key = "strat",     name = "Stratholme",                levels = "58-60", mapID = 329,  patterns = { "stratholme" } },
    { key = "blackmaw",  name = "Blackmaw Hold",             levels = "55-60", mapID = 2974, patterns = { "blackmaw hold" } },
    { key = "brs",       name = "Blackrock Spire",           levels = "55-60", mapID = 229,  patterns = { "blackrock spire" } },
    { key = "dm",        name = "Dire Maul",                 levels = "54-60", mapID = 429,  patterns = { "dire maul" } },
    { key = "brd",       name = "Blackrock Depths",          levels = "52-60", mapID = 230,  patterns = { "blackrock depths" } },
    { key = "st",        name = "Sunken Temple",             levels = "50-60", mapID = 109,  patterns = { "sunken temple", "atal'hakkar" } },
    { key = "alcaz",     name = "Alcaz Prison",              levels = "48-53", mapID = 2994, patterns = { "alcaz prison" } },
    { key = "mara",      name = "Maraudon",                  levels = "46-55", mapID = 349,  patterns = { "maraudon" } },
    { key = "zf",        name = "Zul'Farrak",                levels = "44-54", mapID = 209,  patterns = { "zul'farrak", "zulfarrak" } },
    { key = "ulda",      name = "Uldaman",                   levels = "41-51", mapID = 70,   patterns = { "uldaman" } },
    { key = "kroldok",   name = "Krol'dok Stronghold",       levels = "40-45", mapID = 3039, patterns = { "krol'dok", "kroldok" } },
    { key = "rfd",       name = "Razorfen Downs",            levels = "37-46", mapID = 129,  patterns = { "razorfen downs" } },
    { key = "drowned",   name = "The Drowned City",          levels = "35-40", mapID = 2970, patterns = { "drowned city" } },
    { key = "sm",        name = "Scarlet Monastery",         levels = "30-46", mapID = 189,  patterns = { "scarlet monastery" } },
    { key = "gnomer",    name = "Gnomeregan",                levels = "29-38", mapID = 90,   patterns = { "gnomeregan" } },
    { key = "rfk",       name = "Razorfen Kraul",            levels = "29-38", mapID = 47,   patterns = { "razorfen kraul" } },
    { key = "dalaran",   name = "City of Dalaran",           levels = "28-35", mapID = nil,  patterns = { "city of dalaran", "dalaran" } },
    { key = "bfd",       name = "Blackfathom Deeps",         levels = "24-32", mapID = 48,   patterns = { "blackfathom deeps" } },
    { key = "stockade",  name = "The Stockade",              levels = "24-32", mapID = 34,   patterns = { "stockade" } },
    { key = "wetlands",  name = "Excavation Site: Wetlands", levels = "24-29", mapID = nil,  patterns = { "excavation site" } },
    { key = "sfk",       name = "Shadowfang Keep",           levels = "20-30", mapID = 33,   patterns = { "shadowfang keep" } },
    { key = "vc",        name = "The Deadmines",             levels = "17-26", mapID = 36,   patterns = { "deadmines" } },
    { key = "wc",        name = "Wailing Caverns",           levels = "15-24", mapID = 43,   patterns = { "wailing caverns" } },
    { key = "lordaeron", name = "Ruins of Lordaeron",        levels = "15-20", mapID = nil,  patterns = { "ruins of lordaeron" } },
    { key = "thanes",    name = "Hall of Thanes",            levels = "13-18", mapID = nil,  patterns = { "hall of thanes" } },
    { key = "rfc",       name = "Ragefire Chasm",            levels = "13-18", mapID = 389,  patterns = { "ragefire chasm" } },
}

ns.defaults = {
    locked = false,
    histLocked = false,
    showMinimap = true,
    showAltResetHelper = true,
    altPacingAuto = true,
    altPacingSeconds = 270,
    minimapPos = 225,
    onlyMaxLevel = false,
    onlyInGroup = false,
    hideInRaid = false,
    showOutsideInstances = true,
    visibilityAlwaysShowChars = "",
    visibilityInstances = {},
    autoLogRaids = true,
    autoLogWhitelist = {
        hyjal = true,
        barrow = true,
        onyxia = true,
    },
    autoLogActiveSession = nil,
    announceReset = true,
    announceFailed = true,
    notifyNearLimit = true,
    alwaysShowTimer = true,
    accountWide = false,
    showTooltip = true,
    minInstancesToShow = 1,
    maxInstances = ns.INSTANCE_CAP,
    barWidth = 260,
    barHeight = 16,
    fontSize = 12,
    fontName = "Friz Quadrata TT",
    fontPath = STANDARD_TEXT_FONT,
    fontOutline = "OUTLINE",
    barTextureName = "Blizzard",
    barTexturePath = ns.DEFAULT_BAR_TEX,
    useClassColor = false,
    accentR = ns.DEFAULT_ACCENT.r,
    accentG = ns.DEFAULT_ACCENT.g,
    accentB = ns.DEFAULT_ACCENT.b,
    scale = 1.0,
    point = "CENTER",
    relativePoint = "CENTER",
    xOfs = 0,
    yOfs = 180,
    altPoint = "CENTER",
    altRelPoint = "CENTER",
    altX = 0,
    altY = 80,
    history = {},
    fullHistory = {},
    lastResetByName = {},
    lastResetByChar = {},
    lastGroupLeaveByChar = {},
    lastResetTime = 0,
    lastResetSender = nil,
    histWidth = 700,
    histHeight = 360,
    histPoint = "CENTER",
    histRelPoint = "CENTER",
    histX = 0,
    histY = 0,
    histCurrentCharOnly = false,
    histSortAsc = false,
    gphShown = false,
    gphLocked = false,
    gphWidth = 310,
    gphHeight = 170,
    gphScale = 1.0,
    gphBgAlpha = 0.92,
    gphGraphHeight = 76,
    gphPoint = "CENTER",
    gphRelPoint = "CENTER",
    gphX = 280,
    gphY = 0,
    gphPriceSource = "auto",
    gphMinQuality = 0,
    gphTrackRawGold = true,
    gphAutoPauseOutside = true,
    gphAutoStartInInstance = false,
    gphShowGraph = true,
    gphUseAccentColor = false,
    gphGraphR = 0.95,
    gphGraphG = 0.80,
    gphGraphB = 0.20,
    gphSession = nil,
}

ns.state = {
    charKey = nil,
    pendingReset = false,
    resetRollback = nil,
    wasInInstance = false,
    wasInGroupLastCheck = false,
    currentSessionEntry = nil,
    currentFullEntry = nil,
    currentZoneInTime = nil,
    initialLoginTime = 0,
    dismissedAltSessionTime = 0,
    instanceCheckSeq = 0,
    autoLoggingActive = false,
    autoLoggedRaidName = nil,
    lastAutoLogZoneKey = nil,
    warnedAdvancedLog = false,
    recentResetNames = {},
    recentResetTime = 0,
    cachedGroupMembers = {},
    cachedGroupMemberCount = 0,
    activeHistory = {},
    accountActiveHistory = {},
    remainingList = {},
}

ns.ui = {}

local themeCallbacks = {}
local initCallbacks = {}
local eventHandlers = {}

function ns.RegisterThemeCallback(fn)
    table.insert(themeCallbacks, fn)
end

function ns.RegisterInitCallback(fn)
    table.insert(initCallbacks, fn)
end

function ns.IsSecret(val)
    if issecretvalue and issecretvalue(val) then
        return true
    end
    if canaccessvalue and not canaccessvalue(val) then
        return true
    end
    return false
end

function ns.IsAccessibleString(val)
    if ns.IsSecret(val) then
        return false
    end
    return type(val) == "string"
end

function ns.IsSafeGroupLeader()
    local leader = UnitIsGroupLeader("player")
    if ns.IsSecret(leader) then return false end
    return leader and true or false
end

function ns.GetSafePlayerLevel()
    local lvl = UnitLevel("player")
    if ns.IsSecret(lvl) or type(lvl) ~= "number" then
        return 0
    end
    return lvl
end

function ns.GetShortName(name)
    if not ns.IsAccessibleString(name) then return nil end
    return name:match("^([^%-]+)") or name
end

function ns.RGBToHex(r, g, b)
    r = math.max(0, math.min(255, math.floor((r or 0) * 255 + 0.5)))
    g = math.max(0, math.min(255, math.floor((g or 0) * 255 + 0.5)))
    b = math.max(0, math.min(255, math.floor((b or 0) * 255 + 0.5)))
    return string.format("%02x%02x%02x", r, g, b)
end

function ns.GetClassColorTable(classFile)
    if not ns.IsAccessibleString(classFile) then return nil end
    return (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classFile])
        or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile])
        or (C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(classFile))
end

function ns.GetPlayerClassColor()
    local _, classFile = UnitClass("player")
    local c = ns.GetClassColorTable(classFile)
    if c then return c.r, c.g, c.b end
    return ns.DEFAULT_ACCENT.r, ns.DEFAULT_ACCENT.g, ns.DEFAULT_ACCENT.b
end

function ns.GetAccentColor()
    local db = ns.db
    local r, g, b
    if db and db.useClassColor then
        r, g, b = ns.GetPlayerClassColor()
    elseif db then
        r = db.accentR or ns.DEFAULT_ACCENT.r
        g = db.accentG or ns.DEFAULT_ACCENT.g
        b = db.accentB or ns.DEFAULT_ACCENT.b
    else
        r, g, b = ns.DEFAULT_ACCENT.r, ns.DEFAULT_ACCENT.g, ns.DEFAULT_ACCENT.b
    end
    return r, g, b, ns.RGBToHex(r, g, b)
end

function ns.RefreshTheme()
    if ns.ApplyLayout then
        ns.ApplyLayout()
    end
    for _, fn in ipairs(themeCallbacks) do
        fn()
    end
    if ns.UpdateDisplay then
        ns.UpdateDisplay()
    end
end

local builtinFonts = {
    { name = "Friz Quadrata TT", path = "Fonts\\FRIZQT__.TTF" },
    { name = "Arial Narrow",     path = "Fonts\\ARIALN.TTF" },
    { name = "Skurri",           path = "Fonts\\SKURRI.TTF" },
    { name = "Morpheus",         path = "Fonts\\MORPHEUS.TTF" },
}

local builtinTextures = {
    { name = "Blizzard",         path = ns.DEFAULT_BAR_TEX },
    { name = "Flat (ElvUI)",     path = "Interface\\Buttons\\WHITE8X8" },
    { name = "Raid Bar",         path = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
    { name = "Skills Bar",       path = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar" },
}

ns.outlineOptions = {
    { name = "Outline",            value = "OUTLINE" },
    { name = "Thick Outline",      value = "THICKOUTLINE" },
    { name = "Monochrome Outline", value = "MONOCHROME, OUTLINE" },
    { name = "None",               value = "" },
}

function ns.GetLSM()
    return LibStub and LibStub("LibSharedMedia-3.0", true) or nil
end

local function SortByNameLower(a, b)
    return a.name:lower() < b.name:lower()
end

local function GetMediaList(mediaType, builtins)
    local list, seen = {}, {}
    local lsm = ns.GetLSM()
    if lsm then
        for _, name in ipairs(lsm:List(mediaType)) do
            local path = lsm:Fetch(mediaType, name, true)
            if path then
                table.insert(list, { name = name, path = path })
                seen[name] = true
            end
        end
    end
    for _, item in ipairs(builtins) do
        if not seen[item.name] then
            table.insert(list, item)
        end
    end
    table.sort(list, SortByNameLower)
    return list
end

function ns.GetFontList() return GetMediaList("font", builtinFonts) end
function ns.GetTextureList() return GetMediaList("statusbar", builtinTextures) end

local function ResolveMediaPath(mediaType, nameKey, pathKey, fallback)
    local db = ns.db
    if not db then return fallback end
    local lsm = ns.GetLSM()
    if lsm and db[nameKey] then
        local fetched = lsm:Fetch(mediaType, db[nameKey], true)
        if fetched then
            db[pathKey] = fetched
            return fetched
        end
    end
    return db[pathKey] or fallback
end

function ns.ResolveFontPath()
    return ResolveMediaPath("font", "fontName", "fontPath", STANDARD_TEXT_FONT)
end

function ns.ResolveTexturePath()
    return ResolveMediaPath("statusbar", "barTextureName", "barTexturePath", ns.DEFAULT_BAR_TEX)
end

function ns.ApplyConfiguredFont(fontString, size, overrideOutline)
    if not fontString then return end
    local db = ns.db
    local fontPath = ns.ResolveFontPath()
    local outline = overrideOutline ~= nil and overrideOutline or (db and db.fontOutline or "OUTLINE")
    local fontSize = size or (db and db.fontSize) or 11
    if not fontString:SetFont(fontPath, fontSize, outline) then
        fontString:SetFont(STANDARD_TEXT_FONT, fontSize, outline)
    end
end

function ns.MakeSystemPattern(globalString, unanchored)
    if not ns.IsAccessibleString(globalString) then return nil end
    local body = globalString:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"):gsub("%%%%s", "(.+)")
    return unanchored and body or ("^" .. body .. "$")
end

ns.PAT_RESET_SUCCESS       = ns.MakeSystemPattern(INSTANCE_RESET_SUCCESS, false)
ns.PAT_RESET_SUCCESS_LOOSE = ns.MakeSystemPattern(INSTANCE_RESET_SUCCESS, true)
ns.PAT_RESET_FAILED        = ns.MakeSystemPattern(INSTANCE_RESET_FAILED, false)
ns.PAT_RESET_OFFLINE       = ns.MakeSystemPattern(INSTANCE_RESET_FAILED_OFFLINE, false)
ns.PAT_RESET_ZONING        = ns.MakeSystemPattern(INSTANCE_RESET_FAILED_ZONING, false)

function ns.GetCharKey()
    local name = UnitName("player")
    local realm = GetRealmName()
    name = (ns.IsAccessibleString(name) and name ~= "" and name ~= "Unknown") and name or "Unknown"
    realm = (ns.IsAccessibleString(realm) and realm ~= "") and realm or "Realm"
    return name .. "-" .. realm
end

function ns.RefreshCharKey()
    local key = ns.GetCharKey()
    if not ns.state.charKey or not key:match("^Unknown%-") then
        ns.state.charKey = key
    end
end

function ns.GetPlayerNameCandidates()
    local candidates = {}

    local function AddCandidate(val)
        if not ns.IsAccessibleString(val) then return end
        local normalized = val:match("^%s*(.-)%s*$")
        if not normalized or normalized == "" or normalized == "Unknown" then return end
        normalized = normalized:gsub("%s+", " "):lower()
        candidates[normalized] = true
    end

    local function AddNamePair(first, second)
        if not ns.IsAccessibleString(first) or first == "" or first == "Unknown" then return end
        AddCandidate(first)
        if ns.IsAccessibleString(second) and second ~= "" and second ~= "Unknown" then
            AddCandidate(first .. " " .. second)
            AddCandidate(first .. "-" .. second)
        end
    end

    if type(UnitFullName) == "function" then
        local ok, n1, n2 = pcall(UnitFullName, "player")
        if ok then AddNamePair(n1, n2) end
    end
    if type(UnitNameUnmodified) == "function" then
        local ok, n1, n2 = pcall(UnitNameUnmodified, "player")
        if ok then AddNamePair(n1, n2) end
    end
    if type(UnitName) == "function" then
        local ok, n1, n2 = pcall(UnitName, "player")
        if ok then AddNamePair(n1, n2) end
    end
    if type(UnitPVPName) == "function" then
        local ok, pvpName = pcall(UnitPVPName, "player")
        if ok then AddCandidate(pvpName) end
    end
    if ns.IsAccessibleString(ns.state.charKey) then
        AddCandidate(ns.state.charKey)
    end

    return candidates
end

function ns.IsAlwaysShowCharacter()
    local db = ns.db
    if not db or not ns.IsAccessibleString(db.visibilityAlwaysShowChars) then return false end
    local raw = db.visibilityAlwaysShowChars
    if raw == "" then return false end

    local candidates = ns.GetPlayerNameCandidates()
    if not next(candidates) then return false end

    for token in raw:gmatch("[^,;\r\n]+") do
        local cleaned = token:match("^%s*(.-)%s*$")
        if cleaned and cleaned ~= "" then
            local tokenLower = cleaned:gsub("%s+", " "):lower()
            if candidates[tokenLower] then
                return true
            end
        end
    end
    return false
end

function ns.FormatTimeRemaining(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    local mins = math.floor(seconds / 60)
    local secs = seconds % 60
    local sLabel = (secs == 1) and "Sec" or "Secs"
    if mins > 0 then
        return string.format("%d %s %d %s", mins, (mins == 1) and "Min" or "Mins", secs, sLabel)
    end
    return string.format("%d %s", secs, sLabel)
end

function ns.FormatShortDuration(seconds)
    if not seconds or seconds <= 0 then return "< 1m" end
    seconds = math.floor(seconds + 0.5)
    local hrs = math.floor(seconds / 3600)
    local mins = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60
    if hrs > 0 then
        return string.format("%dh %dm", hrs, mins)
    elseif mins > 0 then
        return string.format("%dm %ds", mins, secs)
    end
    return string.format("%ds", secs)
end

function ns.FormatPacingSetting(secs)
    if not secs or secs <= 0 then return "Off" end
    secs = math.floor(secs + 0.5)
    local mins = math.floor(secs / 60)
    local rem = secs % 60
    if mins > 0 and rem > 0 then
        return string.format("%dm %ds", mins, rem)
    elseif mins > 0 then
        return string.format("%dm", mins)
    end
    return string.format("%ds", rem)
end

function ns.FormatClockTime(timestamp)
    local str = date("%I:%M:%S %p", timestamp)
    return str and str:gsub("^0", "") or ""
end

function ns.FormatMoney(copper, showCopper)
    copper = math.max(0, math.floor((copper or 0) + 0.5))
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    if g > 0 then
        if showCopper and c > 0 then
            return string.format("|cffffd700%dg|r |cffc7c7cf%ds|r |cffeda55f%dc|r", g, s, c)
        end
        return string.format("|cffffd700%dg|r |cffc7c7cf%ds|r", g, s)
    elseif s > 0 then
        if showCopper then
            return string.format("|cffc7c7cf%ds|r |cffeda55f%dc|r", s, c)
        end
        return string.format("|cffc7c7cf%ds|r", s)
    end
    return string.format("|cffeda55f%dc|r", c)
end

function ns.FormatColoredChar(charStr, classFile, level)
    local shortName = ns.GetShortName(charStr) or "Unknown"
    local c = ns.GetClassColorTable(classFile)
    local colorHex = c and (c.colorStr or ("ff" .. ns.RGBToHex(c.r, c.g, c.b))) or "ffcccccc"
    if type(level) == "number" and not ns.IsSecret(level) and level > 0 then
        return string.format("|c%s%s|r |cff888888(%d)|r", colorHex, shortName, level)
    end
    return string.format("|c%s%s|r", colorHex, shortName)
end

function ns.IsEntryCurrentlyActive(entry)
    local st = ns.state
    return st.wasInInstance and entry ~= nil and (entry == st.currentSessionEntry or entry == st.currentFullEntry)
end

function ns.GetEntryLockStart(entry, now)
    if not entry then return 0 end
    if ns.IsEntryCurrentlyActive(entry) then
        return now or time()
    end
    local left = entry.leftTime or entry.exitTime
    if left and left > 0 then
        return left
    end
    if entry.time then
        if entry.duration and entry.duration > 0 then
            return entry.time + entry.duration
        end
        return entry.time
    end
    return 0
end

function ns.GetEntryExpiryTime(entry, now)
    return ns.GetEntryLockStart(entry, now) + ns.LOCK_DURATION
end

function ns.GetEntryDuration(e, now)
    if not e then return nil end
    local st = ns.state
    if st.wasInInstance and e == st.currentFullEntry and e.time then
        return math.max(e.duration or 0, (now or time()) - e.time)
    end
    return e.duration
end

function ns.SortByLockExpiry(a, b)
    return ns.GetEntryLockStart(a) < ns.GetEntryLockStart(b)
end

function ns.DeduplicateSameTimestampEntries(list)
    if not list or #list < 2 then return end
    local kept = {}
    for _, e in ipairs(list) do
        if e and e.char and e.name and e.time then
            local dupIdx = nil
            for idx = #kept, 1, -1 do
                local prev = kept[idx]
                if prev.char == e.char and prev.name == e.name and math.abs((e.time or 0) - (prev.time or 0)) <= 2 then
                    dupIdx = idx
                    break
                end
            end
            if dupIdx then
                if (e.duration or 0) >= (kept[dupIdx].duration or 0) then
                    kept[dupIdx] = e
                end
            else
                table.insert(kept, e)
            end
        elseif e then
            table.insert(kept, e)
        end
    end
    wipe(list)
    for i, e in ipairs(kept) do
        list[i] = e
    end
end

function ns.PruneAndGetActiveHistory(forceAccountWide, outTable)
    local st = ns.state
    local db = ns.db
    local target = outTable or st.activeHistory
    wipe(target)
    if not db or not db.history then return target end

    local now = time()
    local removed = false
    for i = #db.history, 1, -1 do
        local entry = db.history[i]
        if not entry or not entry.time or now >= ns.GetEntryExpiryTime(entry, now) then
            if st.currentSessionEntry == entry then
                st.currentSessionEntry = nil
            end
            table.remove(db.history, i)
            removed = true
        end
    end

    if removed then
        table.sort(db.history, ns.SortByLockExpiry)
    end

    local includeAll = forceAccountWide or db.accountWide
    for _, entry in ipairs(db.history) do
        if includeAll or entry.char == st.charKey then
            table.insert(target, entry)
        end
    end

    return target
end

function ns.AddActiveLocksToTooltip(active)
    if #active == 0 then
        GameTooltip:AddLine("No instances entered in the last hour.", 0.7, 0.7, 0.7)
        return
    end
    local now = time()
    for i, entry in ipairs(active) do
        local rightText
        if ns.IsEntryCurrentlyActive(entry) then
            rightText = "In Instance"
        else
            local rem = math.max(0, ns.GetEntryExpiryTime(entry, now) - now)
            rightText = ns.FormatTimeRemaining(rem)
        end
        GameTooltip:AddDoubleLine(
            string.format("%d. %s", i, entry.name or "Unknown Instance"),
            rightText,
            0.92, 0.92, 0.92,
            0.75, 0.75, 0.75
        )
    end
end

function ns.CloneEntry(src, fallbackClass, fallbackLevel)
    return {
        name = src.name,
        mapID = src.mapID,
        difficulty = src.difficulty,
        difficultyName = src.difficultyName,
        time = src.time,
        leftTime = src.leftTime or src.exitTime,
        char = src.char,
        class = src.class or fallbackClass,
        level = src.level or fallbackLevel,
        duration = src.duration or 0,
    }
end

function ns.FindFullEntry(matchField, matchVal, char)
    local db = ns.db
    if not db or not db.fullHistory or ns.IsSecret(matchVal) then return nil end
    for i = #db.fullHistory, 1, -1 do
        local fe = db.fullHistory[i]
        if fe and fe[matchField] == matchVal and fe.char == char then
            return fe
        end
    end
    return nil
end

function ns.GetLastCharActiveEntry(activeList)
    local best = nil
    local charKey = ns.state.charKey
    for _, entry in ipairs(activeList) do
        if entry.char == charKey and (not best or (entry.time or 0) > (best.time or 0)) then
            best = entry
        end
    end
    return best
end

function ns.AddUniqueName(list, name)
    if not list or not ns.IsAccessibleString(name) or name == "" then return end
    for _, existing in ipairs(list) do
        if existing == name then return end
    end
    table.insert(list, name)
end

function ns.CopyStringSet(src)
    if not src or not next(src) then return nil end
    local copy = {}
    for k in pairs(src) do
        copy[k] = true
    end
    return copy
end

function ns.HasGroupOverlap(a, b)
    if not a or not b then return false end
    for name in pairs(a) do
        if b[name] then return true end
    end
    return false
end

function ns.MatchInstanceInList(list, instanceName, instanceMapID)
    local lowerName = ns.IsAccessibleString(instanceName) and instanceName:lower() or nil
    local mapID = (not ns.IsSecret(instanceMapID) and type(instanceMapID) == "number") and instanceMapID or nil

    for _, item in ipairs(list) do
        if mapID and item.mapID and mapID == item.mapID then
            return item
        end
        if lowerName and item.patterns then
            for _, pat in ipairs(item.patterns) do
                if lowerName:find(pat, 1, true) then
                    return item
                end
            end
        end
    end
    return nil
end

function ns.GetMatchedAutoLogRaid(instanceType, instanceName, instanceMapID)
    if instanceType ~= "raid" then return nil end
    return ns.MatchInstanceInList(ns.AUTO_LOG_RAIDS, instanceName, instanceMapID)
end

function ns.GetMatchedVisibilityInstance(instanceType, instanceName, instanceMapID)
    if instanceType == "raid" then
        return ns.MatchInstanceInList(ns.AUTO_LOG_RAIDS, instanceName, instanceMapID)
            or ns.MatchInstanceInList(ns.VISIBILITY_DUNGEONS, instanceName, instanceMapID)
    elseif instanceType == "party" then
        return ns.MatchInstanceInList(ns.VISIBILITY_DUNGEONS, instanceName, instanceMapID)
            or ns.MatchInstanceInList(ns.AUTO_LOG_RAIDS, instanceName, instanceMapID)
    end
    return nil
end

function ns.GetGroupChatChannel()
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        return "INSTANCE_CHAT"
    elseif IsInRaid() then
        return "RAID"
    elseif IsInGroup(LE_PARTY_CATEGORY_HOME) or IsInGroup() then
        return "PARTY"
    end
    return nil
end

function ns.SendGroupChat(msg)
    if not ns.IsAccessibleString(msg) or IsInInstance() then return end
    local channel = ns.GetGroupChatChannel()
    if not channel then return end
    if C_ChatInfo and C_ChatInfo.SendChatMessage then
        pcall(C_ChatInfo.SendChatMessage, msg, channel)
    elseif SendChatMessage then
        pcall(SendChatMessage, msg, channel)
    end
end

function ns.PrintAddonMsg(text)
    local _, _, _, hex = ns.GetAccentColor()
    print(string.format("|cff%sInstanceHistory:|r %s", hex, text))
end

function ns.TriggerLimitNotification(count)
    local msg
    local isCap = false
    if count == ns.INSTANCE_WARN then
        msg = "You are nearing the instances per hour limit."
    elseif count >= ns.INSTANCE_CAP then
        msg = string.format("You have reached the %d instances per hour limit!", ns.INSTANCE_CAP)
        isCap = true
    else
        return
    end

    ns.PrintAddonMsg(string.format("|cff%s%s (%d/%d in the last hour)|r", isCap and "ff4444" or "ffcc00", msg, count, ns.INSTANCE_CAP))
end

function ns.IsCombatLoggingEnabled()
    if type(LoggingCombat) ~= "function" then return false end
    local ok, state = pcall(LoggingCombat)
    if not ok or ns.IsSecret(state) then return false end
    return state and true or false
end

local eventFrame = CreateFrame("Frame", "InstanceHistoryEventFrame")
ns.eventFrame = eventFrame

function ns.RegisterEventHandler(event, fn)
    if not eventHandlers[event] then
        eventHandlers[event] = {}
        eventFrame:RegisterEvent(event)
    end
    table.insert(eventHandlers[event], fn)
end

local function InitSavedVariables()
    InstanceHistoryDB = InstanceHistoryDB or {}
    local db = InstanceHistoryDB
    ns.db = db

    for k, v in pairs(ns.defaults) do
        if db[k] == nil then
            if type(v) == "table" then
                db[k] = {}
                for tk, tv in pairs(v) do
                    db[k][tk] = tv
                end
            else
                db[k] = v
            end
        end
    end

    if type(db.autoLogWhitelist) ~= "table" then
        db.autoLogWhitelist = {}
    end
    for _, raid in ipairs(ns.AUTO_LOG_RAIDS) do
        if db.autoLogWhitelist[raid.key] == nil then
            db.autoLogWhitelist[raid.key] = true
        end
    end

    if type(db.visibilityInstances) ~= "table" then
        db.visibilityInstances = {}
    end
    for _, raid in ipairs(ns.AUTO_LOG_RAIDS) do
        if db.visibilityInstances[raid.key] == nil then
            db.visibilityInstances[raid.key] = true
        end
    end
    for _, dung in ipairs(ns.VISIBILITY_DUNGEONS) do
        if db.visibilityInstances[dung.key] == nil then
            db.visibilityInstances[dung.key] = true
        end
    end

    if db.autoLogActiveSession and not ns.IsCombatLoggingEnabled() then
        db.autoLogActiveSession = nil
    elseif db.autoLogActiveSession then
        ns.state.autoLoggingActive = true
        ns.state.autoLoggedRaidName = db.autoLogActiveSession
    end

    if db.maxInstances ~= ns.INSTANCE_CAP then
        db.maxInstances = ns.INSTANCE_CAP
    end
    if (db.minInstancesToShow or 1) > ns.INSTANCE_CAP then
        db.minInstancesToShow = ns.INSTANCE_CAP
    end

    ns.RefreshCharKey()

    local now = time()
    for _, entry in ipairs(db.history) do
        if entry.exitTime and not entry.leftTime then
            entry.leftTime = entry.exitTime
        end
        entry.exitTime = nil
        entry.awaitingResetStamp = nil
    end
    for _, fe in ipairs(db.fullHistory) do
        if fe.exitTime and not fe.leftTime then
            fe.leftTime = fe.exitTime
        end
        fe.exitTime = nil
    end

    ns.DeduplicateSameTimestampEntries(db.history)
    ns.DeduplicateSameTimestampEntries(db.fullHistory)
    table.sort(db.history, ns.SortByLockExpiry)

    for _, mapTbl in ipairs({ db.lastResetByName, db.lastResetByChar, db.lastGroupLeaveByChar }) do
        for k, t in pairs(mapTbl) do
            if type(t) ~= "number" or (now - t) >= ns.LOCK_DURATION then
                mapTbl[k] = nil
            end
        end
    end
    if type(db.lastResetTime) ~= "number" or (now - db.lastResetTime) >= ns.LOCK_DURATION then
        db.lastResetTime = 0
        db.lastResetSender = nil
    end

    local _, playerClass = UnitClass("player")
    if not ns.IsAccessibleString(playerClass) then playerClass = nil end
    local playerLevel = ns.GetSafePlayerLevel()

    if #db.fullHistory == 0 and #db.history > 0 then
        for _, entry in ipairs(db.history) do
            local isSelf = (entry.char == ns.state.charKey)
            table.insert(db.fullHistory, ns.CloneEntry(entry, isSelf and playerClass or nil, isSelf and playerLevel or nil))
        end
    end

    if playerClass then
        for _, fe in ipairs(db.fullHistory) do
            if fe.char == ns.state.charKey and not fe.class then
                fe.class = playerClass
            end
        end
    end

    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        C_ChatInfo.RegisterAddonMessagePrefix("InstHist")
    end

    ns.state.wasInGroupLastCheck = IsInGroup() and true or false
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        local loadedName = ...
        if not ns.IsAccessibleString(loadedName) or loadedName ~= addonName then
            return
        end
        InitSavedVariables()
        for _, fn in ipairs(initCallbacks) do
            fn()
        end
        ns.RefreshTheme()
        return
    end

    local list = eventHandlers[event]
    if not list then return end
    for i = 1, #list do
        list[i](event, ...)
    end
end)
