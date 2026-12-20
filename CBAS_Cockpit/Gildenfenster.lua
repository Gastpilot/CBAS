-- CBAS Cockpit › Gildenfenster erweitert (seit 2.66.0, Spielerwunsch: "das Gildenfenster muss einfach erweitert werden")
-- Schalter: Cockpit › Features › "Gildenfenster erweitert" (settings.guildPlus, Standard aus).
--
-- Forever nutzt Blizzards Gilden-/Communities-Fenster. Dessen Berufe-Spalte erscheint nur, wenn der Server
-- Gilden-Berufe freischaltet (C_TradeSkillUI.IsGuildTradeSkillsEnabled) - auf Forever nicht. CBAS sammelt die
-- Berufe deshalb selbst, nur durch Mitlesen (nie fragt CBAS jemanden aktiv ab):
--   1. eigene Chars (GetProfessions bzw. GetSkillLineInfo)            Quelle "me"
--   2. andere CBAS-Nutzer der Gilde (Addon-Nachricht CBASg, opt-out)  Quelle "cbas"
--   3. Berufs-Links im Gilden- und Offizierschat (|Htrade:...|h)       Quelle "link"
--   4. oeffentliche Notiz und Offiziersnotiz ("Alchi 300 / Kräuter")   Quelle "note"
--   5. von Hand (Rechtsklick in der CBAS-Gildenliste, /crap beruf)    Quelle "hand" - schlaegt alles
-- Anzeige:
--   * Blizzard-Mitgliederliste (erweiterte Ansicht): bis zu 2 Berufs-Symbole rechts in der Zeile (nur Nachhaken,
--     hooksecurefunc - Blizzards Funktionen werden nie ersetzt)
--   * Tooltip der Zeile: Berufe mit Stufe und Quelle, zuletzt online, Itemlevel (GScout), deine Notiz/Wertung/Blacklist
--   * Reiter "CBAS" im Gildenfenster selbst (seit 2.72.0; vorher eigenes Fenster daneben): Suche, "Nur online",
--     Berufe-Filter, sortierbare Spalten (Spec aus der Notiz, Beruf 1/2, iLvl, online/zuletzt, Notiz, Rang)
-- Leichtgewichtig: Gildenliste wird nur bei GUILD_ROSTER_UPDATE (gedrosselt 2 s) gelesen und nur, wenn der
-- Schalter an ist; Notizen werden zwischengespeichert; Speicher je Gilde max. 2000 Eintraege, 90 Tage.
local ADDON = ...
local ns = _G.CBAS
local GP = {}
ns.GuildPlus = GP

local S = ns.S
local PREFIX = "CBASg"
local SHARE_EVERY = 600
local MAX_MEMBERS, DAYS = 2000, 90
local unpack = unpack or table.unpack

---------------------------------------------------------------------------
-- Berufe (Classic). pat: Anfang eines Wortes in der Notiz; "=xx" = nur genau dieses Wort
---------------------------------------------------------------------------
GP.PROFS = {
    { key = "alch", de = "Alchemie", en = "Alchemy", icon = "Trade_Alchemy", pat = { "alchem", "alchi", "alchy", "=alch" } },
    { key = "bs", de = "Schmiedekunst", en = "Blacksmithing", icon = "Trade_BlackSmithing", pat = { "schmied", "blacksmith", "waffenschmied", "rüstungsschmied", "=bs" } },
    { key = "ench", de = "Verzauberkunst", en = "Enchanting", icon = "Trade_Engraving", pat = { "verzaub", "enchant", "=vz", "=verz", "=ench", "=enc" } },
    { key = "eng", de = "Ingenieurskunst", en = "Engineering", icon = "Trade_Engineering", pat = { "ingenieur", "ingi", "engineer", "engin", "=engi", "=eng" } },
    { key = "herb", de = "Kräuterkunde", en = "Herbalism", icon = "Trade_Herbalism", pat = { "kräuter", "kraeuter", "herbal", "=kraut", "=herb", "=herbs", "=kk" } },
    { key = "lw", de = "Lederverarbeitung", en = "Leatherworking", icon = "Trade_LeatherWorking", pat = { "lederver", "lederer", "leatherwork", "=leder", "=lw" } },
    { key = "mine", de = "Bergbau", en = "Mining", icon = "Trade_Mining", pat = { "bergbau", "mining", "=miner", "=bb" } },
    { key = "skin", de = "Kürschnerei", en = "Skinning", icon = "INV_Misc_Pelt_Wolf_01", pat = { "kürschn", "kuerschn", "skinning", "skinner", "=skin", "=kürsch" } },
    { key = "tail", de = "Schneiderei", en = "Tailoring", icon = "Trade_Tailoring", pat = { "schneider", "tailor", "=schnei" } },
    { key = "cook", de = "Kochkunst", en = "Cooking", icon = "INV_Misc_Food_15", second = true, pat = { "kochkunst", "cooking", "=koch", "=kochen", "=cook" } },
    { key = "fish", de = "Angeln", en = "Fishing", icon = "Trade_Fishing", second = true, pat = { "angeln", "angler", "fishing", "=fish" } },
    { key = "aid", de = "Erste Hilfe", en = "First Aid", icon = "Spell_Holy_SealOfSacrifice", second = true, pat = { "erstehilfe", "firstaid" } },
}
GP.BYKEY, GP.BYNAME = {}, {}
local EXACT, PREF = {}, {}
for i, p in ipairs(GP.PROFS) do
    p.order = i
    p.tex = "Interface\\Icons\\" .. p.icon
    GP.BYKEY[p.key] = p
    GP.BYNAME[p.de:lower()] = p.key
    GP.BYNAME[p.en:lower()] = p.key
    for _, pt in ipairs(p.pat) do
        if pt:sub(1, 1) == "=" then EXACT[pt:sub(2)] = p.key else PREF[#PREF + 1] = { pt, p.key } end
    end
end
-- deutsche Umlaut-Grossbuchstaben fuer den Vergleich klein machen
local function Low(s) return (s:lower():gsub("Ä", "ä"):gsub("Ö", "ö"):gsub("Ü", "ü")) end

GP.SRC = { hand = "von Hand", me = "eigener Char", cbas = "CBAS", link = "Berufs-Link", note = "Notiz" }
local RANK = { hand = 5, me = 4, cbas = 3, link = 2, note = 1 }

-- Beruf aus einem Wort (oder nil)
function GP.WordProf(w)
    if not w or #w < 2 then return nil end
    if EXACT[w] then return EXACT[w] end
    for _, e in ipairs(PREF) do
        if #w >= #e[1] and w:sub(1, #e[1]) == e[1] then return e[2] end
    end
    return nil
end

-- Name eines Berufs ("Schneiderei", "Alchemy") -> Schluessel
function GP.NameKey(name)
    if type(name) ~= "string" then return nil end
    local l = Low(name):gsub("^%s+", ""):gsub("%s+$", "")
    return GP.BYNAME[l] or GP.BYNAME[(l:match("^([^:]+)") or l):gsub("%s+$", "")]
end

---------------------------------------------------------------------------
-- Notizen lesen: "Alchi 300 / Kräuter", "VZ300 Schneider 280", "Main: Bergbau+Schmied"
---------------------------------------------------------------------------
local noteCache, noteN = {}, 0
function GP.ParseNote(text)
    if type(text) ~= "string" or text == "" then return nil end
    local c = noteCache[text]
    if c ~= nil then return c or nil end
    local s = Low(text):gsub("erste%s*hilfe", "erstehilfe"):gsub("first%s*aid", "firstaid")
    local res, pending, any = {}, nil, false
    for tok in s:gmatch("[%w\128-\255]+") do
        local word, num = tok:match("^([^%d]*)(%d*)$")
        if not word then word, num = tok, "" end
        local key = word ~= "" and GP.WordProf(word) or nil
        if key then
            res[key] = res[key] or 0
            any = true
            pending = key
            local n = tonumber(num)
            if n and n > 0 and n <= 450 then res[key] = n; pending = nil end
        elseif word == "" and pending then
            local n = tonumber(num)
            if n and n > 0 and n <= 450 then res[pending] = n end
            pending = nil
        elseif word ~= "" then
            pending = nil
        end
    end
    if noteN > 800 then noteCache, noteN = {}, 0 end
    noteN = noteN + 1
    noteCache[text] = any and res or false
    return any and res or nil
end

---------------------------------------------------------------------------
-- Speicher: ns.db.gplus.g[Gilde][Name] = { p = { [beruf] = { v = Stufe (0 = unbekannt, -1 = hat nicht), s = Quelle, t } }, t }
---------------------------------------------------------------------------
local function DB()
    local d = ns.db.gplus
    if type(d) ~= "table" then d = { g = {} }; ns.db.gplus = d end
    d.g = d.g or {}
    return d
end
GP.DB = DB

function GP.On() return ns.db and ns.db.settings and ns.db.settings.guildPlus and true or false end
function GP.ShareOn() return ns.db and ns.db.settings.guildShare ~= false end

function GP.Guild()
    if not (IsInGuild and IsInGuild()) or not GetGuildInfo then return nil end
    local ok, n = pcall(GetGuildInfo, "player")
    n = ok and S(n)
    return (type(n) == "string" and n ~= "") and n or nil
end

function GP.GDB(gname)
    gname = gname or GP.Guild()
    if not gname then return nil end
    local d = DB()
    d.g[gname] = d.g[gname] or {}
    return d.g[gname]
end

function GP.Key(name)
    name = S(name)
    if type(name) ~= "string" or name == "" then return nil end
    return (ns.NormFull and ns.NormFull(name)) or name
end

function GP.MyKey()
    local n, r = UnitName and UnitName("player")
    if UnitFullName then local ok, a, b = pcall(UnitFullName, "player"); if ok and a then n, r = a, b end end
    n, r = S(n), S(r)
    if not n then return nil end
    if ns.FullName then return GP.Key(ns.FullName(n, r)) end
    return GP.Key(n)
end

-- Eintrag setzen; niedrigere Quelle ueberschreibt keine hoehere
function GP.Store(gdb, name, key, v, src)
    if not gdb or not name or not GP.BYKEY[key] then return false end
    local e = gdb[name]
    if not e then e = { p = {}, t = time() }; gdb[name] = e end
    e.p = e.p or {}
    local old = e.p[key]
    if old and old.s ~= src and (RANK[old.s] or 0) > (RANK[src] or 0) then return false end
    -- gleiche Stufe aus einer schwaecheren Quelle: bekannte Stufe nicht mit "unbekannt" ueberschreiben
    if old and src ~= "hand" and (v or 0) == 0 and (old.v or 0) > 0 then v = old.v end
    e.p[key] = { v = v or 0, s = src, t = time() }
    e.t = time()
    return true
end

-- alle Eintraege einer Quelle, die nicht mehr in keep stehen, entfernen
function GP.Drop(gdb, name, src, keep)
    local e = gdb and gdb[name]
    if not e or not e.p then return end
    for k, x in pairs(e.p) do
        if x.s == src and not (keep and keep[k]) then e.p[k] = nil end
    end
    if not next(e.p) then gdb[name] = nil end
end

-- Berufe eines Mitglieds: Liste { key, v, s, p (Beruf) } - Hauptberufe zuerst, dann nach Stufe
function GP.Profs(name, gname)
    local gdb = GP.GDB(gname)
    local e = gdb and name and gdb[name]
    local out = {}
    if not e or not e.p then return out end
    for k, x in pairs(e.p) do
        local p = GP.BYKEY[k]
        if p and (x.v or 0) >= 0 then out[#out + 1] = { key = k, v = x.v or 0, s = x.s, p = p } end
    end
    table.sort(out, function(a, b)
        if (a.p.second or false) ~= (b.p.second or false) then return not a.p.second end
        if a.v ~= b.v then return a.v > b.v end
        return a.p.order < b.p.order
    end)
    return out
end

function GP.Has(name, key, gname)
    local gdb = GP.GDB(gname)
    local x = gdb and gdb[name] and gdb[name].p and gdb[name].p[key]
    return x and (x.v or 0) >= 0 and x or nil
end

-- von Hand: on = true (hat den Beruf, Stufe v), false (hat ihn nicht - Notizen zaehlen dann nicht mehr), nil (Hand-Eintrag weg)
function GP.SetHand(name, key, on, v)
    local gdb = GP.GDB()
    if not gdb or not name or not GP.BYKEY[key] then return false end
    if on == nil then
        GP.Drop(gdb, name, "hand", nil)
        GP.ScanSoon()
        return true
    end
    GP.Store(gdb, name, key, on and (v or 0) or -1, "hand")
    GP.Changed()
    return true
end

---------------------------------------------------------------------------
-- Eigene Berufe
---------------------------------------------------------------------------
function GP.MyProfs()
    local out = {}
    if GetProfessions and GetProfessionInfo then
        local ok, a, b, c, d, e = pcall(GetProfessions)
        if ok then
            local ids = { a, b, c, d, e }
            for i = 1, 5 do
                local idx = S(ids[i])
                if idx then
                    local ok2, name, _, lvl = pcall(GetProfessionInfo, idx)
                    local key = ok2 and GP.NameKey(S(name))
                    if key then out[key] = S(lvl) or 0 end
                end
            end
        end
    end
    if not next(out) and GetNumSkillLines and GetSkillLineInfo then
        local ok, n = pcall(GetNumSkillLines)
        n = ok and S(n) or 0
        for i = 1, math.min(n, 80) do
            local ok2, name, isHeader, _, rank = pcall(GetSkillLineInfo, i)
            if ok2 and not S(isHeader) then
                local key = GP.NameKey(S(name))
                if key then out[key] = S(rank) or 0 end
            end
        end
    end
    return out
end

function GP.UpdateMine()
    local gdb, me = GP.GDB(), GP.MyKey()
    if not gdb or not me then return end
    local mine = GP.MyProfs()
    if not next(mine) then return end
    for k, v in pairs(mine) do GP.Store(gdb, me, k, v, "me") end
    GP.Drop(gdb, me, "me", mine)
end

---------------------------------------------------------------------------
-- Gildenliste lesen (Blizzard-API, gedrosselt)
---------------------------------------------------------------------------
GP.roster, GP.byName = {}, {}

function GP.ApplyNotes(gdb, name, note, onote)
    local a = GP.ParseNote(note)
    local b = GP.ParseNote(onote)
    local found
    if a or b then
        found = {}
        for k, v in pairs(a or {}) do found[k] = v end
        for k, v in pairs(b or {}) do if (found[k] or 0) < v then found[k] = v end end
        for k, v in pairs(found) do GP.Store(gdb, name, k, v, "note") end
    end
    GP.Drop(gdb, name, "note", found)
end

function GP.ScanRoster()
    if not GP.On() then return end
    local gname = GP.Guild()
    if not gname or not GetNumGuildMembers or not GetGuildRosterInfo then GP.roster, GP.byName = {}, {}; return end
    local ok, n = pcall(GetNumGuildMembers)
    n = ok and S(n) or 0
    local gdb, now = GP.GDB(gname), time()
    local list, by, online = {}, {}, 0
    for i = 1, math.min(n, MAX_MEMBERS) do
        local okR, name, rank, rankIndex, level, class, zone, note, onote, isOnline, status, classFile, _, _, isMobile = pcall(GetGuildRosterInfo, i)
        local key = okR and GP.Key(name)
        if key then
            local r = { name = key, raw = S(name), rank = S(rank), ri = S(rankIndex) or 99, level = S(level) or 0, class = S(class), cf = S(classFile),
                zone = S(zone), note = S(note), onote = S(onote), online = S(isOnline) and true or false, mobile = S(isMobile) and true or false,
                status = S(status), i = i }
            if r.online then online = online + 1
            elseif GetGuildRosterLastOnline then
                local okL, y, m, d, h = pcall(GetGuildRosterLastOnline, i)
                if okL then r.off = (((S(y) or 0) * 365 + (S(m) or 0) * 30 + (S(d) or 0)) * 24) + (S(h) or 0) end
            end
            GP.ApplyNotes(gdb, key, r.note, r.onote)
            if gdb[key] then gdb[key].t = now end
            list[#list + 1] = r
            by[key] = r
        end
    end
    GP.roster, GP.byName, GP.rosterGuild, GP.rosterT, GP.online = list, by, gname, now, online
    pcall(GP.UpdateMine)
    GP.Changed()
end

local scanQueued = false
function GP.ScanSoon()
    if scanQueued then return end
    scanQueued = true
    ns.After("Gilde+", 2, function() scanQueued = false; pcall(GP.ScanRoster) end)
end

-- Server um eine frische Gildenliste bitten (wie Blizzards Fenster; hoechstens alle 15 s)
local lastAsk = 0
function GP.RequestRoster()
    if InCombatLockdown and InCombatLockdown() then return end   -- seit 2.84.4: nie im Kampf
    local now = GetTime and GetTime() or 0
    if now - lastAsk < 15 then return end
    lastAsk = now
    if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster)
    elseif GuildRoster then pcall(GuildRoster) end
end

-- Aufraeumen beim Einloggen: wer 90 Tage nicht mehr in einer Gildenliste stand, fliegt raus
function GP.Cleanup()
    if ns.db and ns.db.settings then ns.db.settings.guildPlusTab = nil end   -- Reiter gibt es seit 2.73.0 nicht mehr
    local d = ns.db and ns.db.gplus
    if type(d) ~= "table" or type(d.g) ~= "table" then return end
    local cut = time() - DAYS * 86400
    for gname, gdb in pairs(d.g) do
        local n = 0
        for name, e in pairs(gdb) do
            if type(e) ~= "table" or (e.t or 0) < cut then gdb[name] = nil else n = n + 1 end
        end
        if n == 0 then d.g[gname] = nil end
    end
end

---------------------------------------------------------------------------
-- Spec aus der Notiz (2.72.0, Spielerwunsch: "in der Notiz steht die Spec - Mainspec und Offspec")
-- "Furor/Schutz", "MS Heal OS Shadow", "Tank | DD", "main: holy, off: ret". Erstes Spec-Wort = Main,
-- zweites = Off; "ms/main/haupt" bzw. "os/off/zweit" davor legen es fest. Kurze Woerter nur exakt.
---------------------------------------------------------------------------
GP.SPECW = {
    -- Krieger
    fury = "Furor", furor = "Furor", arms = "Waffen", waffen = "Waffen", prot = "Schutz", protection = "Schutz", schutz = "Schutz",
    -- Paladin
    holy = "Heilig", heilig = "Heilig", ret = "Vergelter", retri = "Vergelter", retribution = "Vergelter", vergelter = "Vergelter", vergeltung = "Vergelter",
    -- Priester
    disc = "Disziplin", diszi = "Disziplin", disziplin = "Disziplin", shadow = "Schatten", schatten = "Schatten", sp = "Schatten",
    -- Druide
    resto = "Wiederherst.", wiederherstellung = "Wiederherst.", feral = "Wilder Kampf", katze = "Wilder Kampf", cat = "Wilder Kampf",
    bear = "Wilder Kampf", ["bär"] = "Wilder Kampf", balance = "Gleichgewicht", eule = "Gleichgewicht", moonkin = "Gleichgewicht",
    boomkin = "Gleichgewicht", gleichgewicht = "Gleichgewicht",
    -- Schamane
    ele = "Elementar", elementar = "Elementar", elemental = "Elementar", enh = "Verstärkung", enhancement = "Verstärkung",
    ["verstärker"] = "Verstärkung", ["verstärkung"] = "Verstärkung",
    -- Magier
    frost = "Frost", fire = "Feuer", feuer = "Feuer", arcane = "Arkan", arkan = "Arkan",
    -- Hexenmeister
    affli = "Gebrechen", affliction = "Gebrechen", gebrechen = "Gebrechen", demo = "Dämonologie", ["dämo"] = "Dämonologie",
    ["dämonologie"] = "Dämonologie", destro = "Zerstörung", destruction = "Zerstörung", ["zerstörung"] = "Zerstörung",
    -- Jaeger
    mm = "Treffsicherheit", marks = "Treffsicherheit", marksman = "Treffsicherheit", treffsicherheit = "Treffsicherheit",
    bm = "Tierherrschaft", beastmaster = "Tierherrschaft", tierherrschaft = "Tierherrschaft", sv = "Überleben",
    survival = "Überleben", ["überleben"] = "Überleben",
    -- Schurke
    combat = "Kampf", assa = "Meucheln", assassination = "Meucheln", meucheln = "Meucheln", sub = "Täuschung",
    subtlety = "Täuschung", ["täuschung"] = "Täuschung",
    -- Rollen
    tank = "Tank", heal = "Heiler", heals = "Heiler", heiler = "Heiler", healer = "Heiler", heilung = "Heiler",
    dd = "DD", dps = "DD", damage = "DD", def = "Tank", deff = "Tank",
}
GP.SPEC_MAIN = { ms = true, main = true, mainspec = true, haupt = true, hauptspec = true }
GP.SPEC_OFF = { os = true, off = true, offspec = true, zweit = true, zweitspec = true, second = true }

local specCache, specN = {}, 0
function GP.ParseSpec(text)
    if type(text) ~= "string" or text == "" then return nil end
    local c = specCache[text]
    if c ~= nil then if c then return c[1], c[2] end return nil end
    local main, off, want
    for tok in Low(text):gmatch("[%a\128-\255]+") do
        if GP.SPEC_MAIN[tok] then want = "main"
        elseif GP.SPEC_OFF[tok] then want = "off"
        else
            local sp = GP.SPECW[tok]
            if sp then
                if want == "off" then off = off or sp
                elseif want == "main" then main = main or sp
                elseif not main then main = sp
                elseif not off and sp ~= main then off = sp end
                want = nil
            end
        end
    end
    if specN > 800 then specCache, specN = {}, 0 end
    specN = specN + 1
    specCache[text] = (main or off) and { main, off } or false
    return main, off
end

-- Spec eines Mitglieds: oeffentliche Notiz zuerst, sonst Offiziersnotiz
function GP.Spec(name)
    local r = GP.byName and GP.byName[name]
    if not r then return nil end
    local m, o = GP.ParseSpec(r.note)
    if not m and not o then m, o = GP.ParseSpec(r.onote) end
    return m, o
end

local function NoteIlvl(text)
    if type(text) ~= "string" then return nil end
    local t = Low(text)
    local v = tonumber(t:match("%f[%a]ilvl%s*[:=]?%s*(%d+)") or t:match("%f[%a]ilv%s*[:=]?%s*(%d+)")
        or t:match("%f[%a]il%s*[:=]?%s*(%d+)") or t:match("%f[%a]itemlevel%s*[:=]?%s*(%d+)") or "")
    if v and v >= 1 and v <= 400 then return v end
end
GP.NoteIlvl = NoteIlvl

-- Itemlevel: GScout (inspiziert) zuerst, sonst aus der Notiz ("ilvl 62"). Rueckgabe: Wert, Zeit, Quelle
function GP.Ilvl(name)
    local db = ns.db
    local key = db and db.players and db.players[name]
    local g = key and db.guilds and db.guilds[key]
    local m = g and g.members and g.members[name]
    if m and m.ilvl then return m.ilvl, m.inspT, "inspiziert" end
    local r = GP.byName and GP.byName[name]
    local v = r and (NoteIlvl(r.note) or NoteIlvl(r.onote))
    if v then return v, nil, "Notiz" end
end

---------------------------------------------------------------------------
-- Austausch mit anderen CBAS-Nutzern der Gilde (nur senden, was man selbst hat - nie abfragen)
---------------------------------------------------------------------------
local lastShare = -SHARE_EVERY
local function CanSend()
    if InCombatLockdown and InCombatLockdown() then return false end
    local inInst = IsInInstance and S(IsInInstance())
    return not inInst
end

function GP.ShareText()
    local mine = GP.MyProfs()
    local parts = {}
    for _, p in ipairs(GP.PROFS) do
        if mine[p.key] then parts[#parts + 1] = p.key .. "=" .. tostring(mine[p.key] or 0) end
    end
    if #parts == 0 then return nil end
    return "P1:" .. table.concat(parts, ",")
end

function GP.Share(force)
    if not (GP.On() and GP.ShareOn()) then return false end
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) or not CanSend() or not GP.Guild() then return false end
    local now = GetTime and GetTime() or 0
    if not force and now - lastShare < SHARE_EVERY then return false end
    local msg = GP.ShareText()
    if not msg then return false end
    lastShare = now
    pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, "GUILD")
    return true
end

function GP.OnAddonMsg(msg, channel, sender)
    msg, sender = S(msg), S(sender)
    if channel ~= "GUILD" or type(msg) ~= "string" or not sender then return end
    local body = msg:match("^P1:(.*)$")
    if not body then return end
    local name = GP.Key(sender)
    if not name or name == GP.MyKey() then return end
    local gdb = GP.GDB()
    if not gdb then return end
    local keep = {}
    for k, v in body:gmatch("(%a+)=(%-?%d+)") do
        if GP.BYKEY[k] then
            keep[k] = true
            GP.Store(gdb, name, k, math.max(0, math.min(450, tonumber(v) or 0)), "cbas")
        end
    end
    GP.Drop(gdb, name, "cbas", keep)
    GP.Changed()
end

-- Berufs-Links im Gilden-/Offizierschat: |Htrade:...|h[Schneiderei]|h
function GP.OnGuildChat(msg, sender)
    msg = S(msg)
    if type(msg) ~= "string" or not msg:find("|Htrade:", 1, true) then return end
    local name = GP.Key(S(sender))
    local gdb = GP.GDB()
    if not name or not gdb then return end
    local hit = false
    for txt in msg:gmatch("|Htrade:[^|]*|h%[([^%]]+)%]|h") do
        local key = GP.NameKey(txt)
        if key then GP.Store(gdb, name, key, 0, "link"); hit = true end
    end
    if hit then GP.Changed() end
end

---------------------------------------------------------------------------
-- Blizzard-Mitgliederliste: Symbole + Tooltip (nur nachhaken)
---------------------------------------------------------------------------
local icons = setmetatable({}, { __mode = "k" })
local hookedEntries = setmetatable({}, { __mode = "k" })

local function GuildMember(entry)
    if not entry or type(entry.GetMemberInfo) ~= "function" then return nil end
    local ok, mi = pcall(entry.GetMemberInfo, entry)
    if not ok or type(mi) ~= "table" or not S(mi.name) then return nil end
    local okL, list = pcall(entry.GetMemberList, entry)
    if not okL or not list or type(list.GetSelectedClubInfo) ~= "function" then return nil end
    local okC, ci = pcall(list.GetSelectedClubInfo, list)
    if not (okC and type(ci) == "table" and Enum and Enum.ClubType and ci.clubType == Enum.ClubType.Guild) then return nil end
    return mi
end
GP.GuildMember = GuildMember

-- Spec -> Symbol (Rollen als Atlas)
GP.SPECICON = {
    Furor = "Interface\\Icons\\Ability_Warrior_InnerRage", Waffen = "Interface\\Icons\\Ability_Warrior_SavageBlow",
    Schutz = "Interface\\Icons\\Ability_Warrior_DefensiveStance", Heilig = "Interface\\Icons\\Spell_Holy_HolyBolt",
    Vergelter = "Interface\\Icons\\Spell_Holy_AuraOfLight", Disziplin = "Interface\\Icons\\Spell_Holy_WordFortitude",
    Schatten = "Interface\\Icons\\Spell_Shadow_ShadowWordPain", ["Wiederherst."] = "Interface\\Icons\\Spell_Nature_HealingTouch",
    ["Wilder Kampf"] = "Interface\\Icons\\Ability_Racial_BearForm", Gleichgewicht = "Interface\\Icons\\Spell_Nature_StarFall",
    Elementar = "Interface\\Icons\\Spell_Nature_Lightning", ["Verstärkung"] = "Interface\\Icons\\Spell_Nature_LightningShield",
    Frost = "Interface\\Icons\\Spell_Frost_FrostBolt02", Feuer = "Interface\\Icons\\Spell_Fire_FireBolt02",
    Arkan = "Interface\\Icons\\Spell_Holy_MagicalSentry", Gebrechen = "Interface\\Icons\\Spell_Shadow_DeathCoil",
    ["Dämonologie"] = "Interface\\Icons\\Spell_Shadow_Metamorphosis", ["Zerstörung"] = "Interface\\Icons\\Spell_Shadow_RainOfFire",
    Treffsicherheit = "Interface\\Icons\\Ability_Marksmanship", Tierherrschaft = "Interface\\Icons\\Ability_Hunter_BeastTaming",
    ["Überleben"] = "Interface\\Icons\\Ability_Hunter_SwiftStrike", Kampf = "Interface\\Icons\\Ability_BackStab",
    Meucheln = "Interface\\Icons\\Ability_Rogue_Eviscerate", ["Täuschung"] = "Interface\\Icons\\Ability_Stealth",
}
GP.ROLEATLAS = { Tank = "roleicon-tiny-tank", Heiler = "roleicon-tiny-healer", DD = "roleicon-tiny-dps" }

-- Zeile in Blizzards Mitgliederliste ergaenzen (2.73.0, Spielerwunsch: "kein eigener Reiter - smart in die
-- Mitgliederliste einfuegen, Bestehendes mit Icons erweitern"). Vor der Notiz-Spalte drei feste "Spalten"
-- ohne Ueberschrift (2.73.1: "die Symbole sollen geordnet untereinander stehen"): iLvl | Spec | Beruf 1 Beruf 2.
-- Jeder Platz hat einen festen Abstand vom rechten Rand - leere Plaetze bleiben leer, nichts rueckt nach.
GP.SLOT = { p2 = -4, p1 = -20, spec = -40, il = -58 }   -- rechte Kante je Platz, von der Notiz-Spalte aus
local IL_W = 26
local function Icon(entry)
    local t = entry:CreateTexture(nil, "OVERLAY")
    t:SetSize(14, 14)
    return t
end

function GP.DecorateEntry(entry)
    local ic = icons[entry]
    local mi = GP.On() and entry and entry.expanded and GuildMember(entry)
    if not mi then
        if ic then for _, t in ipairs(ic.all) do t:Hide() end end
        return
    end
    local name = GP.Key(mi.name)
    if not ic then
        ic = { p1 = Icon(entry), p2 = Icon(entry), spec = Icon(entry), il = entry:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall") }
        ic.il:SetWidth(IL_W)
        if ic.il.SetJustifyH then ic.il:SetJustifyH("RIGHT") end
        ic.all = { ic.p1, ic.p2, ic.spec, ic.il }
        icons[entry] = ic
    end
    local gi = entry.GuildInfo
    if type(gi) ~= "table" or type(gi.IsShown) ~= "function" then gi = nil end
    local right = (gi and gi:IsShown()) and gi or nil
    -- fester Platz je Teil, gemessen von der Notiz-Spalte (sonst vom rechten Zeilenrand)
    local function Put(t, slot)
        t:ClearAllPoints()
        if right then t:SetPoint("RIGHT", right, "LEFT", GP.SLOT[slot], 0)
        else t:SetPoint("RIGHT", entry, "RIGHT", GP.SLOT[slot] - 2, 0) end
        t:Show()
    end
    -- Berufe: Hauptberufe zuerst, hoechstens zwei (Beruf 1 links, Beruf 2 rechts)
    local profs = GP.Profs(name)
    local show = {}
    for _, x in ipairs(profs) do if #show < 2 and not x.p.second then show[#show + 1] = x end end
    if #show == 0 and profs[1] then show[1] = profs[1] end
    ic.p1:Hide(); ic.p2:Hide()
    for k = #show, 1, -1 do
        local t = k == 1 and ic.p1 or ic.p2
        t:SetTexture(show[k].p.tex)
        if t.SetTexCoord then t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        Put(t, k == 1 and "p1" or "p2")
    end
    -- Spec
    local sm, so = GP.Spec(name)
    local sp = sm or so
    ic.spec:Hide()
    if sp and GP.SPECICON[sp] then
        ic.spec:SetTexture(GP.SPECICON[sp])
        if ic.spec.SetTexCoord then ic.spec:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        if ic.spec.SetDesaturated then ic.spec:SetDesaturated(sm == nil) end   -- nur Offspec bekannt: blass
        Put(ic.spec, "spec")
    elseif sp and GP.ROLEATLAS[sp] and ic.spec.SetAtlas then
        if ic.spec.SetTexCoord then ic.spec:SetTexCoord(0, 1, 0, 1) end
        ic.spec:SetAtlas(GP.ROLEATLAS[sp])
        if ic.spec.SetDesaturated then ic.spec:SetDesaturated(false) end
        Put(ic.spec, "spec")
    end
    -- Itemlevel
    local il = GP.Ilvl(name)
    ic.il:Hide()
    if il then ic.il:SetText(tostring(il)); Put(ic.il, "il") end
end

local function Ago(hours)
    if not hours then return nil end
    if hours < 1 then return "vor weniger als 1 Std." end
    if hours < 48 then return "vor " .. math.floor(hours) .. " Std." end
    local d = math.floor(hours / 24)
    if d < 60 then return "vor " .. d .. " Tagen" end
    return "vor " .. math.floor(d / 30) .. " Monaten"
end
GP.Ago = Ago

-- CBAS-Zeilen fuer einen Tooltip
function GP.AddLines(tip, name)
    local T = ns.T
    local dim = T.C.dim
    tip:AddLine(" ")
    tip:AddLine("CBAS", T.C.accent[1], T.C.accent[2], T.C.accent[3])
    local profs = GP.Profs(name)
    if #profs == 0 then
        tip:AddLine("Berufe: noch unbekannt", dim[1], dim[2], dim[3])
    else
        for _, x in ipairs(profs) do
            tip:AddDoubleLine("|T" .. x.p.tex .. ":14|t " .. x.p.de .. (x.v > 0 and (" |cffffffff" .. x.v .. "|r") or ""),
                GP.SRC[x.s] or x.s, 1, 0.82, 0, dim[1], dim[2], dim[3])
        end
    end
    local r = GP.byName[name]
    if r and not r.online and r.off then tip:AddLine("Zuletzt online: " .. Ago(r.off), 1, 1, 1) end
    local sm, so = GP.Spec(name)
    if sm or so then tip:AddLine("Spec: " .. (sm or "?") .. (so and (" · Offspec " .. so) or "") .. "  |cff8f949f(aus der Notiz)|r", 1, 1, 1) end
    local il, it, isrc = GP.Ilvl(name)
    if il then tip:AddLine("Itemlevel " .. il .. ((it and ns.Ago) and (" (inspiziert vor " .. ns.Ago(it) .. ")") or (isrc == "Notiz" and " |cff8f949f(aus der Notiz)|r" or "")), 1, 1, 1) end
    local pe = ns.People and ns.People.DB and ns.People.DB()
    local p = pe and pe[name]
    if p and p.note and p.note ~= "" then tip:AddLine("Deine Notiz: " .. p.note, 1, 0.82, 0, true) end
    if p and (p.rate or 0) > 0 then tip:AddLine("Deine Wertung: " .. string.rep("★", p.rate), 1, 0.82, 0) end
    if ns.People and ns.People.IsBlack and ns.People.IsBlack(name) then tip:AddLine("Auf deiner Blacklist", 1, 0.33, 0.33) end
    tip:AddLine("Rechtsklick › CBAS: Beruf eintragen", dim[1], dim[2], dim[3], true)
end

function GP.EntryTooltip(entry)
    if not GP.On() then return end
    local mi = GuildMember(entry)
    if not mi then return end
    local tip = GameTooltip
    local owned = tip:IsShown() and tip.GetOwner and tip:GetOwner() == entry
    if not owned then
        -- Blizzard zeigt in der erweiterten Ansicht nur bei abgeschnittenem Text einen Tooltip
        tip:SetOwner(entry, "ANCHOR_RIGHT")
        local c = mi.classID and C_CreatureInfo and C_CreatureInfo.GetClassInfo and C_CreatureInfo.GetClassInfo(mi.classID)
        local cc = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.classFile]
        tip:AddLine(mi.name, cc and cc.r or 1, cc and cc.g or 1, cc and cc.b or 1)
        if mi.guildRank then tip:AddLine(mi.guildRank, 1, 1, 1) end
        if mi.level then tip:AddLine("Stufe " .. tostring(mi.level) .. (c and c.className and (" " .. c.className) or ""), 1, 1, 1) end
        if mi.memberNote and mi.memberNote ~= "" then tip:AddLine("Notiz: " .. mi.memberNote, 1, 0.82, 0, true) end
        if mi.officerNote and mi.officerNote ~= "" then tip:AddLine("Offiziersnotiz: " .. mi.officerNote, 1, 0.82, 0, true) end
    end
    GP.AddLines(tip, GP.Key(mi.name))
    tip:Show()
end

local function ForEachEntry(fn)
    local cf = _G.CommunitiesFrame
    local ml = cf and cf.MemberList
    local sb = ml and ml.ScrollBox
    if sb and type(sb.ForEachFrame) == "function" then pcall(sb.ForEachFrame, sb, fn) end
end

function GP.RefreshEntries()
    ForEachEntry(function(e) pcall(GP.DecorateEntry, e) end)
end

function GP.HookBlizzard()
    local M = _G.CommunitiesMemberListEntryMixin
    if GP.hooked or type(M) ~= "table" then return end
    GP.hooked = true
    local function deco(self) pcall(GP.DecorateEntry, self) end
    local function tipf(self) pcall(GP.EntryTooltip, self) end
    -- schon erzeugte Zeilen haben eine Kopie der Mixin-Funktion: einzeln nachhaken
    ForEachEntry(function(e)
        if hookedEntries[e] then return end
        hookedEntries[e] = true
        if type(e.RefreshExpandedColumns) == "function" then ns.HookSecure("Gilde+", e, "RefreshExpandedColumns", deco) end
        if type(e.OnEnter) == "function" then ns.HookSecure("Gilde+", e, "OnEnter", tipf) end
    end)
    if type(M.RefreshExpandedColumns) == "function" then ns.HookSecure("Gilde+", M, "RefreshExpandedColumns", deco) end
    if type(M.OnEnter) == "function" then ns.HookSecure("Gilde+", M, "OnEnter", tipf) end
    local cf = _G.CommunitiesFrame
    if cf and cf.HookScript then cf:HookScript("OnShow", function() pcall(GP.OnGuildFrame, true) end) end
    pcall(GP.HookMenu)
end

---------------------------------------------------------------------------
-- Rechtsklick auf ein Mitglied: Blizzards Menue bekommt unten "CBAS: Beruf eintragen" (Menu.ModifyMenu ist
-- Blizzards offizieller Weg, Menues zu ergaenzen - nichts wird ersetzt). Ohne diese API: /crap beruf.
---------------------------------------------------------------------------
GP.MENUS = { "MENU_UNIT_COMMUNITIES_GUILD_MEMBER", "MENU_UNIT_GUILD", "MENU_UNIT_COMMUNITIES_MEMBER" }

function GP.FillMenu(root, name)
    if not (root and name and GP.On() and GP.GDB()) then return end
    name = GP.Key(name)
    if root.CreateDivider then root:CreateDivider() end
    local sub = root:CreateButton("CBAS: Beruf eintragen")
    for _, p in ipairs(GP.PROFS) do
        sub:CreateCheckbox("|T" .. p.tex .. ":14|t " .. p.de,
            function() return GP.Has(name, p.key) and true or false end,
            function() GP.SetHand(name, p.key, not GP.Has(name, p.key)) end)
    end
end

function GP.HookMenu()
    if GP.menuHooked or not (Menu and type(Menu.ModifyMenu) == "function") then return end
    GP.menuHooked = true
    for _, tag in ipairs(GP.MENUS) do
        pcall(Menu.ModifyMenu, tag, function(_, root, ctx)
            local n = type(ctx) == "table" and (ctx.name or (type(ctx.clubMemberInfo) == "table" and ctx.clubMemberInfo.name))
            if type(n) ~= "string" or not GP.byName then return end
            if not GP.byName[GP.Key(n)] and not GP.byName[n] then return end   -- nur Gildenmitglieder
            pcall(GP.FillMenu, root, n)
        end)
    end
end


function GP.OnGuildFrame(shown)
    if not shown or not GP.On() then return end
    GP.RequestRoster()
    GP.ScanSoon()
end

-- Gildenfenster (J) oeffnen (Features-Karte, /crap gildenfenster)
function GP.Open()
    if not GP.On() then GP.SetEnabled(true) end
    if not GP.Guild() then ns.Print("Du bist in keiner Gilde.") return end
    local cf = _G.CommunitiesFrame
    if not (cf and cf:IsShown()) then
        if ToggleGuildFrame then pcall(ToggleGuildFrame)
        elseif C_AddOns and C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn, "Blizzard_Communities"); if _G.CommunitiesFrame then _G.CommunitiesFrame:Show() end end
    end
    GP.HookBlizzard()
end

-- Aenderung an den Daten: Anzeigen nachziehen (gedrosselt ueber den Takt der Aufrufer)
function GP.Changed()
    if GP.On() then GP.RefreshEntries() end
    local FE = ns.Features
    if FE and FE.UI and FE.UI.panel and FE.UI.panel:IsVisible() then pcall(FE.UI.Refresh, FE.UI) end
end

function GP.SetEnabled(v)
    if v then ns.db.settings.guildPlus = true else ns.db.settings.guildPlus = nil end
    if v then
        GP.HookBlizzard()
        GP.RequestRoster()
        GP.ScanSoon()
        ns.After("Gilde+", 5, function() pcall(GP.Share) end)
    end
    GP.RefreshEntries()
end

-- Text fuer die Features-Karte
function GP.StatusText()
    local H = ns.T.HEX
    if not GP.On() then return H.dim .. "Aus|r" end
    if not GP.Guild() then return H.dim .. "An – du bist in keiner Gilde|r" end
    local all = #(GP.roster or {})
    if all == 0 then return H.ok .. "An|r" .. H.dim .. " – Gildenfenster einmal öffnen (J), dann füllt sich die Liste|r" end
    local c = GP.Counts()
    return string.format("%sAn|r%s – Berufe bei %d von %d Mitgliedern bekannt|r", H.ok, H.dim, c.known, all)
end

-- /crap beruf <Name> <Beruf> [Stufe]  ·  /crap beruf <Name> weg <Beruf>
function GP.Slash(rest)
    rest = rest or ""
    if rest == "" then
        ns.Print("Benutzung: /crap beruf <Name> <Beruf> [Stufe]  ·  /crap beruf <Name> kein <Beruf>  ·  Berufe: Alchemie, Schmied, VZ, Ingi, Kräuter, Leder, Bergbau, Kürschner, Schneider, Kochen, Angeln, Erste Hilfe")
        return
    end
    local toks = {}
    for w in rest:gmatch("%S+") do toks[#toks + 1] = w end
    -- Name = alles bis zum ersten Beruf ("Vorname Nachname")
    local nameParts, i = {}, 1
    while i <= #toks and not GP.WordProf(Low(toks[i])) and toks[i]:lower() ~= "kein" and toks[i]:lower() ~= "weg" do
        nameParts[#nameParts + 1] = toks[i]; i = i + 1
    end
    local name = table.concat(nameParts, " ")
    local neg = toks[i] and (toks[i]:lower() == "kein" or toks[i]:lower() == "weg")
    if neg then i = i + 1 end
    local key = toks[i] and GP.WordProf(Low(toks[i]))
    if name == "" or not key then GP.Slash(""); return end
    local v = tonumber(toks[i + 1] or "")
    -- Schreibweise aus der Gildenliste uebernehmen
    for _, r in ipairs(GP.roster or {}) do if Low(r.name) == Low(name) then name = r.name end end
    if not GP.GDB() then ns.Print("Du bist in keiner Gilde.") return end
    GP.SetHand(name, key, not neg, v)
    ns.Print(string.format("%s: %s %s%s.", name, GP.BYKEY[key].de, neg and "gestrichen" or "eingetragen", (v and not neg) and (" (" .. v .. ")") or ""))
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE", "CHAT_MSG_ADDON",
    "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "SKILL_LINES_CHANGED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ns.TimeFrame(ev, "Gilde+")
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
    if ns.Off(event) then return end
    if event == "PLAYER_LOGIN" then
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
        pcall(GP.Cleanup)
        local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded and select(2, pcall(C_AddOns.IsAddOnLoaded, "Blizzard_Communities")))
        if loaded == true or _G.CommunitiesMemberListEntryMixin then pcall(GP.HookBlizzard) end
        if GP.On() then
            ns.After("Gilde+", 25, function() pcall(GP.ScanRoster); pcall(GP.Share) end)
        end
        return
    end
    if event == "ADDON_LOADED" then
        if a1 == "Blizzard_Communities" then pcall(GP.HookBlizzard) end
        return
    end
    if event == "CHAT_MSG_ADDON" then
        if a1 == PREFIX and GP.On() then pcall(GP.OnAddonMsg, a2, a3, a4) end
        return
    end
    if not GP.On() then return end
    if event == "GUILD_ROSTER_UPDATE" or event == "PLAYER_GUILD_UPDATE" then
        GP.ScanSoon()
    elseif event == "CHAT_MSG_GUILD" or event == "CHAT_MSG_OFFICER" then
        pcall(GP.OnGuildChat, a1, a2)
    elseif event == "SKILL_LINES_CHANGED" then
        ns.After("Gilde+", 3, function() pcall(GP.UpdateMine); pcall(GP.Share) end)
    end
end)
