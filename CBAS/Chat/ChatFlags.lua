-- CBAS - Laenderflaggen im Chat:  [Gruppe] <Flagge> Name: ...
-- WoW verraet keinem Addon, wo ein Spieler wirklich sitzt. Das Land wird abgeleitet, in dieser Rangfolge:
--  1) CBAS-Spieler nennen ihr Land selbst (unsichtbare Addon-Nachricht)          -> sicher
--  2) eigene Angabe im Chat ("bin aus Oesterreich", "from Sweden", "[AT]")         -> sehr wahrscheinlich
--  2b) Client-Sprache aus DBM (seit 2.38.0): DBM schickt bei jedem Gruppen-/Raid-Beitritt seine Version
--      samt GetLocale() an alle (Kanal "D5", Nachricht "V"). CBAS hoert nur mit.     -> Sprache sicher, Land nicht
--      (deDE = DE/AT/CH, englische EU-Clients melden sich als enUS)
--  3) Sprache der eigenen Chatnachrichten (Deutsch -> DE, Franzoesisch -> FR ...)  -> wahrscheinlich
--  3b) Gruppensuche (LFGForever / Blizzard-Gruppensuche): Client-Sprache der Spieler,
--      wenn nach genau einer Sprache gesucht wurde; sonst Sprache des Anzeigentextes
--  4) Sprache der Gilde (GScout)                                                   -> Notnagel
-- Englisch bekommt keine Flagge, sondern die Kennzeichnung "EN" (abschaltbar). Unklar = nichts.
local ADDON, ns = ...
local S = ns.S
local CF = {}
ns.ChatFlags = CF

local PATH = "Interface\\AddOns\\" .. ADDON .. "\\Flags\\"
CF.CODES = { "DE", "AT", "CH", "FR", "BE", "NL", "GB", "IE", "ES", "PT", "IT", "PL", "CZ", "HU", "RO", "LT",
    "SE", "NO", "DK", "FI", "RU", "UA", "GR", "TR", "US", "BR" }
CF.NAMES = { DE = "Deutschland", AT = "Österreich", CH = "Schweiz", FR = "Frankreich", BE = "Belgien", NL = "Niederlande",
    GB = "Großbritannien", IE = "Irland", ES = "Spanien", PT = "Portugal", IT = "Italien", PL = "Polen", CZ = "Tschechien",
    HU = "Ungarn", RO = "Rumänien", LT = "Litauen", SE = "Schweden", NO = "Norwegen", DK = "Dänemark", FI = "Finnland",
    RU = "Russland", UA = "Ukraine", GR = "Griechenland", TR = "Türkei", US = "USA", BR = "Brasilien" }
local VALID = {}
for _, c in ipairs(CF.CODES) do VALID[c] = true end
VALID.EN = true          -- Sprach-Kennzeichnung, kein Land

-- Sprache -> Land (Englisch bewusst nicht)
local LANG2C = { DE = "DE", FR = "FR", ES = "ES", IT = "IT", PT = "PT", PL = "PL", NL = "NL", RU = "RU", EN = "EN" }
-- Client-Sprache (Gruppensuche) -> Sprache
local LOC2LANG = { deDE = "DE", enUS = "EN", enGB = "EN", frFR = "FR", esES = "ES", esMX = "ES", itIT = "IT",
    ptBR = "PT", ptPT = "PT", ruRU = "RU" }
local LOCALE2C = { deDE = "DE", frFR = "FR", esES = "ES", itIT = "IT", ptPT = "PT", ptBR = "BR", ruRU = "RU", enGB = "GB" }

-- eigene Angaben im Chat (klein geschrieben, ohne Muster - schnell)
local SAYS = {
    { "aus österreich", "AT" }, { "aus oesterreich", "AT" }, { "from austria", "AT" }, { "[at]", "AT" },
    { "aus der schweiz", "CH" }, { "from switzerland", "CH" }, { "[ch]", "CH" },
    { "aus deutschland", "DE" }, { "from germany", "DE" },
    { "from the uk", "GB" }, { "from uk", "GB" }, { "from england", "GB" }, { "from scotland", "GB" },
    { "from wales", "GB" }, { "[uk]", "GB" }, { "from ireland", "IE" },
    { "from france", "FR" }, { "aus frankreich", "FR" }, { "from belgium", "BE" }, { "aus belgien", "BE" },
    { "from the netherlands", "NL" }, { "from holland", "NL" }, { "aus holland", "NL" }, { "aus den niederlanden", "NL" },
    { "from spain", "ES" }, { "aus spanien", "ES" }, { "from portugal", "PT" }, { "from italy", "IT" }, { "aus italien", "IT" },
    { "from poland", "PL" }, { "aus polen", "PL" }, { "from czech", "CZ" }, { "aus tschechien", "CZ" },
    { "from hungary", "HU" }, { "aus ungarn", "HU" }, { "from romania", "RO" }, { "from lithuania", "LT" },
    { "from sweden", "SE" }, { "aus schweden", "SE" }, { "from norway", "NO" }, { "aus norwegen", "NO" },
    { "from denmark", "DK" }, { "aus dänemark", "DK" }, { "from finland", "FI" }, { "aus finnland", "FI" },
    { "from russia", "RU" }, { "from ukraine", "UA" }, { "from greece", "GR" }, { "aus griechenland", "GR" },
    { "from turkey", "TR" }, { "aus der türkei", "TR" }, { "from the us", "US" }, { "from usa", "US" },
    { "from america", "US" }, { "from brazil", "BR" }, { "from brasil", "BR" },
}

local function Enabled() return ns.db and ns.db.settings.chatFlags ~= false end

function CF.My()
    local s = ns.db and ns.db.settings
    if s and s.myCountry and VALID[s.myCountry] then return s.myCountry end
    return LOCALE2C[GetLocale and GetLocale() or ""]
end

function CF.Icon(code, size)
    if not code or not VALID[code] then return "" end
    if code == "EN" then return "|cff9fc5ffEN|r" end
    size = size or 11
    -- Textur 32x32, Flagge in den oberen 21 Zeilen
    return string.format("|T%s%s:%d:%d:0:0:32:32:0:32:0:21|t", PATH, code:lower(), size, math.floor(size * 1.5 + 0.5))
end

local function DB()
    ns.db.country = ns.db.country or {}
    return ns.db.country
end

-- Land eines Spielers bestimmen: Code, Quelle
function CF.CountryOf(full)
    if not full then return nil end
    full = ns.NormFull(full)
    if not CF.me then
        CF.me = ns.playerFull
    end
    if CF.me and full == CF.me then return CF.My(), "selbst" end
    local e = ns.db.country and ns.db.country[full]
    if e then
        if e.e then return e.e, "eigene Angabe" end
        if e.d then
            local l = LOC2LANG[e.d]
            if e.d == "ptBR" then return "BR", "DBM" end
            if l and LANG2C[l] and (l ~= "EN" or ns.db.settings.flagEN ~= false) then return LANG2C[l], "DBM" end
        end
        if e.c and LANG2C[e.c] and (e.c ~= "EN" or ns.db.settings.flagEN ~= false) then return LANG2C[e.c], "Gruppensuche" end
        if e.v then
            local best, bv, second = nil, 0, 0
            for c, v in pairs(e.v) do
                if v > bv then second = bv; best, bv = c, v elseif v > second then second = v end
            end
            if best and bv >= 2 and bv > second * 2 and LANG2C[best] and (best ~= "EN" or ns.db.settings.flagEN ~= false) then
                return LANG2C[best], "Sprache"
            end
        end
    end
    local key = ns.db.players and ns.db.players[full]
    local g = key and ns.db.guilds[key]
    if g then
        local only
        for c in pairs(g.countries or {}) do
            if only then only = false break end
            only = c
        end
        if only and VALID[only] then return only, "Gilde" end
        local l = g.langTag or g.lang
        if l and LANG2C[l] and (l ~= "EN" or ns.db.settings.flagEN ~= false) then return LANG2C[l], "Gilde" end
    end
end

---------------------------------------------------------------------------
-- Daten sammeln (leichtgewichtig: hoechstens eine Auswertung je Spieler und 10 Sek.)
---------------------------------------------------------------------------
local lastSeen, seenN = {}, 0
local function Learn(text, author)
    text, author = S(text), S(author)
    if type(text) ~= "string" or type(author) ~= "string" or #text < 12 then return end
    local full = ns.NormFull(author)
    local now = GetTime()
    if lastSeen[full] and now - lastSeen[full] < 10 then return end
    lastSeen[full] = now
    seenN = seenN + 1
    if seenN > 400 then seenN = 0; wipe(lastSeen) end
    local low = text:lower()
    local db = DB()
    local e = db[full]
    for _, s in ipairs(SAYS) do
        if low:find(s[1], 1, true) then
            e = e or {}
            e.e, e.t = s[2], time()
            db[full] = e
            CF.Forget(full)
            return
        end
    end
    local lang = ns.DetectLanguage and ns.DetectLanguage(text)
    if lang then
        e = e or {}
        e.v = e.v or {}
        e.v[lang] = math.min(20, (e.v[lang] or 0) + 1)
        e.t = time()
        db[full] = e
        CF.Forget(full)
    end
end

-- Laender-Austausch zwischen CBAS-Nutzern: abgeschaltet seit 2.39.3 (Spielerwunsch)
function CF.OnAddon() end

-- DBM-Versionsnachricht: "<leer>\t<Protokoll>\tV\t<Rev>\t<Ver>\t<Anzeige>\t<Locale>\t..."
-- Nur lesen, nichts antworten. Gleiche Absender hoechstens alle 60 s auswerten.
local dbmSeen, dbmN = {}, 0
function CF.OnDBM(msg, sender)
    if type(msg) ~= "string" or type(sender) ~= "string" or #msg > 255 then return end
    local f = {}
    for part in (msg .. "\t"):gmatch("([^\t]*)\t") do
        f[#f + 1] = part
        if #f > 8 then break end
    end
    if f[3] ~= "V" then return end
    local loc = f[7]
    if not (loc and LOC2LANG[loc]) then return end
    local full = ns.NormFull(sender)
    local now = GetTime()
    if dbmSeen[full] and now - dbmSeen[full] < 60 then return end
    dbmSeen[full] = now
    dbmN = dbmN + 1
    if dbmN > 500 then dbmN = 0; wipe(dbmSeen) end
    local db = DB()
    local e = db[full] or {}
    e.d, e.t = loc, time()
    db[full] = e
    CF.Forget(full)
    CF.dbmCount = (CF.dbmCount or 0) + 1
    CF.dbmLast = { full = full, loc = loc, t = time() }
    if CF.box then pcall(CF.UpdateSettings) end
end

-- Wie viele Spieler kennt CBAS ueber DBM? (fuer Einstellungen und /crap land)
function CF.DBMStats()
    local n, newest, nf, nl = 0, 0
    for full, e in pairs(DB()) do
        if e.d then
            n = n + 1
            if (e.t or 0) > newest then newest, nf, nl = e.t or 0, full, e.d end
        end
    end
    return n, nf, nl, newest > 0 and newest or nil
end

function CF.DBMText()
    local n, nf, nl, t = CF.DBMStats()
    if n == 0 then
        return "DBM: noch niemand erkannt. DBM meldet die Spielsprache, wenn jemand einer Gruppe beitritt – nicht in Dungeons/Raids (dort ist der Addon-Funk gesperrt)."
    end
    return string.format("DBM: %d Spieler erkannt · zuletzt %s (%s) vor %s · diese Sitzung: %d", n, nf or "?", nl or "?",
        ns.Ago and ns.Ago(t) or "?", CF.dbmCount or 0)
end

---------------------------------------------------------------------------
-- Gruppensuche (LFGForever nutzt die Blizzard-Gruppensuche): Wird nach genau EINER Sprache
-- gesucht, haben alle Treffer diese Client-Sprache. Sonst: Sprache des Anzeigentextes (nur Anfuehrer).
---------------------------------------------------------------------------
CF.lfgLang = nil
local function OnLFGSearch(_, _, _, langFilter)
    if ns.off then return end
    local t = langFilter
    if t == nil and C_LFGList and C_LFGList.GetDefaultLanguageSearchFilter then
        local ok, d = pcall(C_LFGList.GetDefaultLanguageSearchFilter)
        if ok then t = d end
    end
    local one, n = nil, 0
    if type(t) == "table" then
        for code, on in pairs(t) do if on then n = n + 1; one = code end end
    end
    CF.lfgLang = (n == 1 and LOC2LANG[one]) or false
end

local function Readable(v)
    if v == nil then return nil end
    if canaccessvalue and not canaccessvalue(v) then return nil end
    return S(v)
end

local lfgSeen, lfgSeenN = {}, 0
local function NoteLFG(name, lang, field)
    name = Readable(name)
    if type(name) ~= "string" or name == "" or not lang then return end
    local full = ns.NormFull(name)
    -- dieselbe Anzeige nicht bei jeder neuen Suche erneut zaehlen
    local key = full .. field .. lang
    if lfgSeen[key] then return end
    lfgSeen[key] = true
    lfgSeenN = lfgSeenN + 1
    if lfgSeenN > 2000 then wipe(lfgSeen); lfgSeenN = 0 end
    local db = DB()
    local e = db[full] or {}
    if field == "c" then
        e.c = lang
    else
        e.v = e.v or {}
        e.v[lang] = math.min(20, (e.v[lang] or 0) + 2)
    end
    e.t = time()
    db[full] = e
    CF.Forget(full)
end

local lfgBusy = false
function CF.OnLFGResults()
    if lfgBusy or not (C_LFGList and C_LFGList.GetSearchResults) then return end
    lfgBusy = true
    C_Timer.After(0.5, function()
        lfgBusy = false
        local ok, _, results = pcall(C_LFGList.GetSearchResults)
        if not ok or type(results) ~= "table" then return end
        local lang = CF.lfgLang
        for i, id in ipairs(results) do
            if i > 200 then break end
            local ok2, info = pcall(C_LFGList.GetSearchResultInfo, id)
            if ok2 and type(info) == "table" then
                if lang then
                    local nm = Readable(info.numMembers) or 1
                    for m = 1, math.min(40, tonumber(nm) or 1) do
                        local ok3, mi = pcall(C_LFGList.GetSearchResultPlayerInfo, id, m)
                        if ok3 and type(mi) == "table" then NoteLFG(mi.name, lang, "c") end
                    end
                    NoteLFG(info.leaderName, lang, "c")
                elseif ns.DetectLanguage then
                    local txt = (Readable(info.name) or "") .. " " .. (Readable(info.comment) or "")
                    if #txt > 12 then
                        local tl = ns.DetectLanguage(txt)
                        if tl then NoteLFG(info.leaderName, tl, "v") end
                    end
                end
            end
        end
    end)
end

-- Haushalt: Eintraege aelter als 60 Tage weg, hoechstens 4000
function CF.Cleanup()
    local db = DB()
    local limit, n = time() - 60 * 86400, 0
    for k, e in pairs(db) do
        if (e.t or 0) < limit then db[k] = nil else n = n + 1 end
    end
    if n > 4000 then
        local arr = {}
        for k, e in pairs(db) do arr[#arr + 1] = { k = k, t = e.t or 0 } end
        table.sort(arr, function(a, b) return a.t > b.t end)
        for i = 4001, #arr do db[arr[i].k] = nil end
    end
end

---------------------------------------------------------------------------
-- Anzeige: Flagge vor den Spielerlink setzen
---------------------------------------------------------------------------
local cache, cacheT = {}, 0
function CF.Forget(full) cache[full] = nil end
function CF.ClearCache() wipe(cache) end

local function FlagFor(name)
    local now = GetTime()
    if now - cacheT > 60 then wipe(cache); cacheT = now end
    local full = ns.NormFull(name)
    local v = cache[full]
    if v == nil then
        local c = CF.CountryOf(full)
        v = c and (CF.Icon(c) .. " ") or false
        cache[full] = v
    end
    return v
end

local function Decorate(text)
    if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return text end
    local s = text:find("|Hplayer:", 1, true)
    if not s then return text end
    local name = text:match("|Hplayer:([^:|]+)", s)
    if not name then return text end
    local flag = FlagFor(name)
    if not flag then return text end
    return text:sub(1, s - 1) .. flag .. text:sub(s)
end
CF.Decorate = Decorate

-- Flagge per offiziellem Nachrichten-Filter (seit 2.34.1).
-- Frueher wurde ChatFrame.AddMessage ersetzt - das "verseucht" (taint) Blizzards Chat-Code:
-- in Battlegrounds/Instanzen kam dann "attempted to iterate a table that cannot be accessed
-- while tainted". Der Filter fasst keine Blizzard-Funktion an. Die Flagge steht jetzt vor dem
-- Nachrichtentext. Gesperrte Texte (Instanzen, Kampf) bleiben unveraendert.
local function Filter(_, _, msg, author, ...)
    if ns.off or not Enabled() then return false end
    if type(msg) ~= "string" or type(author) ~= "string" then return false end
    if issecretvalue and (issecretvalue(msg) or issecretvalue(author)) then return false end
    if IsInInstance and select(1, IsInInstance()) then return false end
    local ok, flag = pcall(FlagFor, author)
    if not ok or not flag then return false end
    return false, flag .. msg, author, ...
end
CF.Filter = Filter

local filtered = false
local function HookAll()
    if filtered then return end
    local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
    if not add then return end
    for _, e in ipairs({ "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY",
        "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
        "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_WHISPER", "CHAT_MSG_CHANNEL" }) do
        pcall(add, e, Filter)
    end
    filtered = true
end

---------------------------------------------------------------------------
-- Einstellungen (rechte Spalte unter "Version")
---------------------------------------------------------------------------
-- Einstellungen > Chat & Flaggen; baut ab Hoehe y in page und gibt die naechste freie Hoehe zurueck
function CF.BuildSettings(page, y, width)
    local T = ns.T
    y = y or -36
    width = width or 600
    local box = {}
    local function Add(label, desc, onChange)
        local cb = T.Toggle(page, label, desc, onChange, width)
        cb:SetPoint("TOPLEFT", 0, y)
        y = y - cb.rowHeight
        return cb
    end
    box.cb = Add("Länderflaggen vor Spielernamen", "Im Chat steht vor jedem Namen die Flagge, sobald CBAS das Land kennt.",
        function(c) ns.db.settings.chatFlags = c:GetChecked() and true or false end)
    box.en = Add("Englisch mit |cff9fc5ffEN|r kennzeichnen", "Englisch verrät kein Land – deshalb gibt es dafür ein blaues EN statt einer Flagge.",
        function(c) ns.db.settings.flagEN = c:GetChecked() and true or false; wipe(cache) end)
    box.li = Add("CBAS-Infos in der Gruppensuche", "Zusatzfenster unter jedem Eintrag: Warnstufe, Sprachen, Gilden, Geier-Zahlen, gemeinsame Runs.",
        function(c) ns.db.settings.lfgInfo = c:GetChecked() and true or false; if ns.LFGInfo then pcall(ns.LFGInfo.RefreshRows) end end)
    box.lb = Add("Warn-Symbole in der Ergebnisliste", "Rot = Blacklist, markiert oder Geier · gelb = fragwürdiger Bedarf. Streifen links, Symbol rechts oben, Zahl = wie viele Spieler.",
        function(c) ns.db.settings.lfgBadges = c:GetChecked() and true or false; if ns.LFGInfo then pcall(ns.LFGInfo.RefreshRows) end end)

    y = y - 10
    local h = T.Section(page, "Mein Land", width)
    h:SetPoint("TOPLEFT", 0, y)
    y = y - 26
    local prev = T.Button(page, "<", 26, 22)
    prev:SetPoint("TOPLEFT", 0, y)
    local cur = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    cur:SetPoint("LEFT", prev, "RIGHT", 10, 0)
    cur:SetWidth(170)
    cur:SetJustifyH("LEFT")
    local nxt = T.Button(page, ">", 26, 22)
    nxt:SetPoint("LEFT", prev, "RIGHT", 190, 0)
    local function Step(d)
        local c = CF.My()
        local idx = 0
        for i, x in ipairs(CF.CODES) do if x == c then idx = i end end
        idx = (idx + d - 1) % #CF.CODES + 1
        ns.db.settings.myCountry = CF.CODES[idx]
        wipe(cache)
        CF.UpdateSettings()
    end
    prev:SetScript("OnClick", function() Step(-1) end)
    nxt:SetScript("OnClick", function() Step(1) end)
    box.cur = cur
    local tip = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tip:SetPoint("TOPLEFT", 0, y - 30)
    tip:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    tip:SetText("Nur für deine eigenen Nachrichten. Auch per Befehl: /crap land DE")
    CF.box = box
    CF.UpdateSettings()
    -- DBM-Stand: sieht man, ob ueberhaupt etwas ankommt (seit 2.39.3)
    y = y - 56
    local dh = T.Section(page, "Quelle DBM", width)
    dh:SetPoint("TOPLEFT", 0, y)
    local dbm = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dbm:SetPoint("TOPLEFT", 0, y - 22)
    dbm:SetWidth(width)
    dbm:SetJustifyH("LEFT")
    box.dbm = dbm
    CF.UpdateSettings()
    return y - 64
end

function CF.UpdateSettings()
    local box = CF.box
    if not box then return end
    box.cb:SetChecked(Enabled())
    box.en:SetChecked(ns.db.settings.flagEN ~= false)
    box.li:SetChecked(ns.db.settings.lfgInfo ~= false)
    box.lb:SetChecked(ns.db.settings.lfgBadges ~= false)
    local c = CF.My()
    box.cur:SetText(c and (CF.Icon(c, 14) .. " " .. (CF.NAMES[c] or c)) or "|cff888888nicht gesetzt|r")
    if box.dbm then box.dbm:SetText(CF.DBMText()) end
end

function CF.Slash(arg)
    local c = (arg or ""):upper():match("^(%u%u)$")
    if c and VALID[c] then
        ns.db.settings.myCountry = c
        wipe(cache)
        ns.Print("Dein Land: " .. CF.Icon(c, 14) .. " " .. CF.NAMES[c])
    elseif arg == "aus" or arg == "off" then
        ns.db.settings.chatFlags = false
        ns.Print("Länderflaggen im Chat: aus.")
    elseif arg == "an" or arg == "on" then
        ns.db.settings.chatFlags = true
        ns.Print("Länderflaggen im Chat: an.")
    else
        local L = {}
        for _, x in ipairs(CF.CODES) do L[#L + 1] = CF.Icon(x, 12) .. x end
        ns.Print("Benutzung: /crap land DE  ·  /crap land an|aus\n" .. table.concat(L, " "))
        ns.Print(CF.DBMText())
    end
    CF.UpdateSettings()
end

-- Spieler-Tooltip: "Land: <Flagge> Deutsch (DBM)" - sichtbar auch dort, wo der Chat keine Flaggen bekommt
function CF.OnTooltip(tooltip)
    if tooltip ~= GameTooltip or not Enabled() then return end
    local _, unit = tooltip:GetUnit()
    unit = S(unit)
    if not unit or not S(UnitIsPlayer(unit)) or S(UnitIsUnit(unit, "player")) then return end
    local n, r = UnitName(unit)
    n, r = S(n), S(r)
    if not n then return end
    local c, src = CF.CountryOf(ns.FullName(n, r))
    if not c then return end
    tooltip:AddLine(string.format("|cff8f949fLand:|r %s %s |cff8f949f(%s)|r", CF.Icon(c, 12), CF.NAMES[c] or c, src or "?"), 1, 1, 1)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local CHAT = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_INSTANCE_CHAT",
    "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_WHISPER", "CHAT_MSG_CHANNEL" }
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ns.TimeFrame(ev, "ChatFlags")
ev:SetScript("OnEvent", function(_, event, text, author, a3, a4) if ns.Off(event) then return end
    if event == "PLAYER_LOGIN" then
        for _, e in ipairs(CHAT) do pcall(ev.RegisterEvent, ev, e) end
        HookAll()
        if hooksecurefunc and C_LFGList and C_LFGList.Search then pcall(hooksecurefunc, C_LFGList, "Search", OnLFGSearch) end
        pcall(ev.RegisterEvent, ev, "LFG_LIST_SEARCH_RESULTS_RECEIVED")
        -- DBM mithoeren: Prefix anmelden, damit die Nachrichten auch ohne eigenes DBM ankommen
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, "D5") end
        pcall(ev.RegisterEvent, ev, "CHAT_MSG_ADDON")
        if TooltipDataProcessor and Enum and Enum.TooltipDataType then
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tt) if ns.off then return end pcall(CF.OnTooltip, tt) end)
        end
        C_Timer.After(15, function() pcall(CF.Cleanup) end)
    elseif event == "LFG_LIST_SEARCH_RESULTS_RECEIVED" then
        if Enabled() then pcall(CF.OnLFGResults) end
    elseif event == "CHAT_MSG_ADDON" then
        -- Argumente hier: prefix, msg, channel, sender
        -- geschuetzte (secret) Werte nie vergleichen: erst S() pruefen
        if S(text) == "D5" and Enabled() then pcall(CF.OnDBM, S(author), S(a4)) end
    elseif Enabled() then
        pcall(Learn, text, author)
    end
end)
