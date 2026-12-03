-- CBAS - Spieler-Datenbank (seit 2.43.0)
-- Ein Eintrag je Spieler, den CBAS gesehen hat (mit und ohne Gilde):
--   db.people["Vorname Nachname"] = {
--     l = Stufe, c = Klasse (classFile), r = Rasse, f = Fraktion ("Alliance"/"Horde"), z = Zone,
--     g = Gilden-Schluessel (false = ohne Gilde, nil = unbekannt), gn = Gildenname,
--     s = zuletzt gesehen, fs = erstmals gesehen, src = Quelle (who/unit/chat/guild),
--     h = Gilden-Historie { { n = Gildenname, a = ab, b = bis (nil = aktuell), x = true wenn "ab" nur geschaetzt } } (max. 6),
--     note = Notiz, rate = Wertung 1-5, bl = Blacklist }
-- Speist sich aus ns.AddMember (Spieler in Gilde) und ns.NoteGuildless (Spieler ohne Gilde) –
-- also aus /who, Mauszeiger/Namensplaketten, Gruppe, Gildenliste, Chat.
-- Grenzen (Spielerwunsch 03.12.): hoechstens 100.000 Spieler (bis 2.47.1: 20.000), wer 90 Tage nicht
-- gesehen wurde, fliegt raus. Seit 2.48.0 nur Chars auf Max-Level (bzw. mit noch unbekannter Stufe):
-- wer bekannt darunter ist, wird nicht gespeichert. Eigene Markierungen (Notiz, Wertung, Blacklist) bleiben immer.
local ADDON, ns = ...
local PE = {}
ns.People = PE

PE.MAX = 100000
PE.DAYS = 90
PE.HIST = 6

local function DB()
    local db = ns.db
    if not db then return nil end
    db.people = db.people or {}
    return db.people
end
PE.DB = DB

-- Blacklist = Markierung der Geierwacht (eine Liste fuer alles: Gruppensuche-Warnung, Geierwacht, Spieler)
function PE.Blacklist()
    local GW = ns.Geier
    if not (GW and GW.db) then return {} end
    local ok, d = pcall(GW.db)
    return (ok and d and d.marked) or {}
end
function PE.IsBlack(full)
    return PE.Blacklist()[full] and true or false
end
function PE.SetBlack(full, on, note)
    local GW = ns.Geier
    if GW and GW.Mark then GW.Mark(full, on, note) end
    local p = DB() and DB()[full]
    if p then p.bl = on or nil end
end

function PE.Marked(p, full)
    if not p then return false end
    if (p.note and p.note ~= "") or (p.rate or 0) > 0 or p.bl then return true end
    return full and PE.IsBlack(full) or false
end

local function MaxLvl() return (ns.MaxLevel and ns.MaxLevel()) or 60 end
PE.MaxLvl = MaxLvl
-- bekannt unter Max-Level?
function PE.Low(level) return type(level) == "number" and level > 0 and level < MaxLvl() end

local count = nil
function PE.Count()
    if count then return count end
    local n = 0
    for _ in pairs(DB() or {}) do n = n + 1 end
    count = n
    return n
end

-- Gilde wechseln: Historie fortschreiben
local function SetGuild(p, key, name, now, guess)
    local old = p.g
    if old == key and (key == false or p.gn == name) then return end
    p.h = p.h or {}
    local cur = p.h[#p.h]
    if cur and not cur.b and cur.n ~= name then cur.b = now end
    if key then
        if not (cur and not cur.b and cur.n == name) then
            p.h[#p.h + 1] = { n = name, a = now, x = guess or nil }
        end
    end
    while #p.h > PE.HIST do table.remove(p.h, 1) end
    p.g, p.gn = key, key and name or nil
end

-- info: level, class, race, faction, zone; key/gname = Gilde (false = ohne Gilde)
function PE.Touch(full, info, key, gname, src)
    local db = DB()
    if not db or not full or full == "" then return nil end
    full = ns.NormFull and ns.NormFull(full) or full
    if full == ns.playerFull then return nil end
    local now = time()
    local p = db[full]
    info = info or {}
    -- nur Max-Level speichern (seit 2.48.0); markierte Spieler bleiben trotzdem
    if PE.Low(info.level) and not PE.Marked(p, full) then
        if p then db[full] = nil; if count then count = count - 1 end end
        return nil
    end
    if not p then
        p = { fs = now }
        db[full] = p
        if count then count = count + 1 end
    end
    if type(info.level) == "number" and info.level > 0 then p.l = info.level end
    p.c = info.class or p.c
    p.r = info.race or p.r
    p.f = info.faction or p.f or (ns.FactionOfRace and ns.FactionOfRace(p.r)) or nil
    p.z = info.zone or p.z
    p.s = now
    p.src = src or p.src
    if key ~= nil then SetGuild(p, key, gname, now, p.g == nil) end
    return p
end

---------------------------------------------------------------------------
-- Einhaken (nur eigene Funktionen umhuellen)
---------------------------------------------------------------------------
local origAdd = ns.AddMember
ns.AddMember = function(g, key, full, info, ...)
    local r = origAdd(g, key, full, info, ...)
    if g and key and full then PE.Touch(full, info, key, g.name, (info and info.src) or "guild") end
    return r
end

local origNoGuild = ns.NoteGuildless
ns.NoteGuildless = function(full, info, source, ...)
    local r = origNoGuild(full, info, source, ...)
    if full then PE.Touch(full, info, false, nil, source) end
    return r
end

---------------------------------------------------------------------------
-- Uebernahme der vorhandenen Daten (einmalig) und Aufraeumen
---------------------------------------------------------------------------
function PE.Migrate()
    local db = ns.db
    if not db or db.peopleVersion == 1 then return 0 end
    local people = DB()
    local n = 0
    for key, g in pairs(db.guilds or {}) do
        for full, m in pairs(g.members or {}) do
            local p = people[full]
            if not p then
                p = { fs = m.seen or time() }
                people[full] = p
                n = n + 1
            end
            if not p.s or (m.seen or 0) >= p.s then
                p.l, p.c, p.r, p.z = m.level or p.l, m.class or p.c, m.race or p.r, m.zone or p.z
                p.f = m.faction or p.f
                p.s = m.seen or p.s or time()
                p.g, p.gn = key, g.name
                p.h = { { n = g.name, a = m.seen or time(), x = true } }
            end
        end
    end
    for full, u in pairs(db.unguilded or {}) do
        local p = people[full]
        if not p or (u.seen or 0) > (p.s or 0) then
            if not p then p = {}; people[full] = p; n = n + 1 end
            p.fs = u.first or u.seen or time()
            p.l, p.c, p.r, p.z, p.f = u.level, u.class, u.race, u.zone, u.faction
            p.s = u.seen or time()
            p.src = u.src
            p.g, p.gn = false, nil
            p.h = p.h or {}
            if u.leftGuild then p.h[#p.h + 1] = { n = u.leftGuild, b = u.seen, x = true } end
        end
        if u.note and not p.note then p.note = u.note end
    end
    db.peopleVersion = 1
    count = nil
    return n
end

function PE.Trim(now)
    local db = DB()
    if not db then return 0 end
    now = now or time()
    local limit = now - PE.DAYS * 86400
    local removed, n = 0, 0
    local rest = {}
    local black = PE.Blacklist()
    local function Marked(p, full)
        return (p.note and p.note ~= "") or (p.rate or 0) > 0 or p.bl or black[full]
    end
    for full, p in pairs(db) do
        if not Marked(p, full) and ((p.s or 0) < limit or PE.Low(p.l)) then
            db[full] = nil
            removed = removed + 1
        else
            n = n + 1
            if not Marked(p, full) then rest[#rest + 1] = { full = full, s = p.s or 0 } end
        end
    end
    if n > PE.MAX then
        table.sort(rest, function(a, b) return a.s < b.s end)
        for i = 1, math.min(#rest, n - PE.MAX) do
            db[rest[i].full] = nil
            removed = removed + 1
        end
    end
    count = nil
    return removed
end

-- aus der Liste loeschen (Knopf "Entfernen")
function PE.Remove(full)
    local db = DB()
    if db and db[full] then db[full] = nil; if count then count = count - 1 end end
end

-- Land/Sprache (aus Chat-Flaggen: eigene Angabe, DBM, Gruppensuche, Sprache, Gilde)
function PE.Country(full)
    local CF = ns.ChatFlags
    if not (CF and CF.CountryOf) then return nil end
    local ok, code, src = pcall(CF.CountryOf, full)
    if ok then return code, src end
    return nil
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
if ns.TimeFrame then ns.TimeFrame(ev, "People") end
ev:SetScript("OnEvent", function(_, e)
    if ns.Off and ns.Off(e) then return end
    if not ns.db then return end
    PE.Migrate()
    PE.Trim()
    if C_Timer and C_Timer.NewTicker then
        -- alle 10 Minuten nur, wenn die Grenze ueberschritten ist (bei 100.000 Eintraegen sonst unnoetig teuer)
        ns.NewTicker("People", 600, function() if not (ns.off) and PE.Count() > PE.MAX then PE.Trim() end end)
    end
end)
