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
--   * CBAS-Gildenliste rechts am Fenster: Suche, "Nur online", Berufe-Filter, sortierbare Spalten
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
    local now = GetTime and GetTime() or 0
    if now - lastAsk < 15 then return end
    lastAsk = now
    if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster)
    elseif GuildRoster then pcall(GuildRoster) end
end

-- Aufraeumen beim Einloggen: wer 90 Tage nicht mehr in einer Gildenliste stand, fliegt raus
function GP.Cleanup()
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

-- Mitglied fuer die Anzeige: Itemlevel (GScout), eigene Notiz/Wertung/Blacklist
function GP.Ilvl(name)
    local db = ns.db
    local key = db and db.players and db.players[name]
    local g = key and db.guilds and db.guilds[key]
    local m = g and g.members and g.members[name]
    if m and m.ilvl then return m.ilvl, m.inspT end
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

function GP.DecorateEntry(entry)
    local ic = icons[entry]
    local mi = GP.On() and entry and entry.expanded and GuildMember(entry)
    local profs = mi and GP.Profs(GP.Key(mi.name)) or {}
    if #profs == 0 then
        if ic then ic[1]:Hide(); ic[2]:Hide() end
        return
    end
    if not ic then
        ic = {}
        for k = 1, 2 do
            local t = entry:CreateTexture(nil, "OVERLAY")
            t:SetSize(14, 14)
            if t.SetTexCoord then t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
            ic[k] = t
        end
        icons[entry] = ic
    end
    local gi = entry.GuildInfo
    if type(gi) ~= "table" or type(gi.IsShown) ~= "function" then gi = nil end
    local right = (gi and gi:IsShown()) and gi or nil
    ic[2]:ClearAllPoints()
    if right then ic[2]:SetPoint("RIGHT", right, "LEFT", -4, 0) else ic[2]:SetPoint("RIGHT", entry, "RIGHT", -6, 0) end
    ic[1]:ClearAllPoints()
    -- ein Beruf: ganz rechts; zwei: der wichtigere links davon
    local show = {}
    for _, x in ipairs(profs) do if #show < 2 and not x.p.second then show[#show + 1] = x end end
    if #show == 0 then show[1] = profs[1] end
    if #show == 1 then
        ic[2]:SetTexture(show[1].p.tex); ic[2]:Show(); ic[1]:Hide()
    else
        ic[1]:SetPoint("RIGHT", ic[2], "LEFT", -2, 0)
        ic[1]:SetTexture(show[1].p.tex); ic[1]:Show()
        ic[2]:SetTexture(show[2].p.tex); ic[2]:Show()
    end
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
    local il, it = GP.Ilvl(name)
    if il then tip:AddLine("Itemlevel " .. il .. (it and ns.Ago and (" (inspiziert vor " .. ns.Ago(it) .. ")") or ""), 1, 1, 1) end
    local pe = ns.People and ns.People.DB and ns.People.DB()
    local p = pe and pe[name]
    if p and p.note and p.note ~= "" then tip:AddLine("Deine Notiz: " .. p.note, 1, 0.82, 0, true) end
    if p and (p.rate or 0) > 0 then tip:AddLine("Deine Wertung: " .. string.rep("★", p.rate), 1, 0.82, 0) end
    if ns.People and ns.People.IsBlack and ns.People.IsBlack(name) then tip:AddLine("Auf deiner Blacklist", 1, 0.33, 0.33) end
    tip:AddLine("CBAS-Gildenliste: Rechtsklick auf eine Zeile = Beruf eintragen", dim[1], dim[2], dim[3], true)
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
    GP.AttachButton()
end

---------------------------------------------------------------------------
-- CBAS-Gildenliste (rechts am Gildenfenster)
---------------------------------------------------------------------------
local L = { rows = {}, scroll = 0, sort = "online", rev = false }
GP.List = L
local ROW_H, HEAD_Y, ROWS_Y = 20, -66, -88

L.COLS = {
    { key = "name", title = "Name", w = 130 },
    { key = "level", title = "St.", w = 30 },
    { key = "p1", title = "Beruf 1", w = 120 },
    { key = "p2", title = "Beruf 2", w = 120 },
    { key = "rank", title = "Rang", w = 80 },
    { key = "seen", title = "Online / Zone", w = 110 },
}

local function ClassHex(cf)
    local c = cf and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cf]
    if c and c.colorStr then return "|c" .. c.colorStr end
    return "|cffffffff"
end

local function ProfText(x, hiKey)
    if not x then return "" end
    local hi = hiKey and x.key == hiKey
    return "|T" .. x.p.tex .. ":14|t " .. (hi and "|cffffffff" or "") .. x.p.de .. (hi and "|r" or "")
        .. (x.v > 0 and (" |cff8f949f" .. x.v .. "|r") or "")
end

-- gefilterte und sortierte Liste
function L.Rows()
    local out = {}
    local q = L.query and L.query ~= "" and Low(L.query) or nil
    for _, r in ipairs(GP.roster or {}) do
        local ok = true
        if L.onlineOnly and not r.online then ok = false end
        if ok and L.prof and not GP.Has(r.name, L.prof) then ok = false end
        if ok and q then
            local hay = Low((r.name or "") .. " " .. (r.note or "") .. " " .. (r.rank or "") .. " " .. (r.zone or "") .. " " .. (r.class or ""))
            if not hay:find(q, 1, true) then
                local hit = false
                for _, x in ipairs(GP.Profs(r.name)) do if Low(x.p.de):find(q, 1, true) or Low(x.p.en):find(q, 1, true) then hit = true end end
                ok = hit
            end
        end
        if ok then out[#out + 1] = r end
    end
    local sort, rev = L.sort, L.rev
    -- Berufs-Werte einmal je Zeile ausrechnen, nicht bei jedem Vergleich
    if sort == "p1" or sort == "p2" then
        local pos = sort == "p1" and 1 or 2
        for _, r in ipairs(out) do
            local v = -1
            if L.prof then
                local x = GP.Has(r.name, L.prof)
                v = x and (x.v or 0) or -1
            else
                local prim = {}
                for _, x in ipairs(GP.Profs(r.name)) do if not x.p.second then prim[#prim + 1] = x end end
                local x = prim[pos]
                v = x and x.v or -1
            end
            r.sv = v
        end
    end
    local function lt(a, b)
        if sort == "name" then return a.name < b.name end
        if sort == "level" then if a.level ~= b.level then return a.level > b.level end return a.name < b.name end
        if sort == "rank" then if a.ri ~= b.ri then return a.ri < b.ri end return a.name < b.name end
        if sort == "p1" or sort == "p2" then
            if a.sv ~= b.sv then return a.sv > b.sv end
            return a.name < b.name
        end
        -- "online" / "seen": online zuerst, dann zuletzt gesehen
        if a.online ~= b.online then return a.online end
        local oa, ob = a.off or 0, b.off or 0
        if oa ~= ob then return oa < ob end
        return a.name < b.name
    end
    table.sort(out, function(a, b) if rev then return lt(b, a) end return lt(a, b) end)
    return out
end

local function Cell(row, font)
    local fs = row:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    row.cells[#row.cells + 1] = fs
    return fs
end

function L.ProfMenu(owner, name)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        ns.Print("Beruf eintragen: /crap beruf " .. name .. " <Beruf> [Stufe]   (z. B. /crap beruf " .. name .. " Alchemie 300)")
        return
    end
    pcall(MenuUtil.CreateContextMenu, owner, function(_, root)
        root:CreateTitle(name .. ": Berufe")
        for _, p in ipairs(GP.PROFS) do
            root:CreateCheckbox("|T" .. p.tex .. ":14|t " .. p.de,
                function() return GP.Has(name, p.key) and true or false end,
                function() GP.SetHand(name, p.key, not GP.Has(name, p.key)) end)
        end
        root:CreateDivider()
        root:CreateButton("Von Hand Eingetragenes löschen", function() GP.SetHand(name, "alch", nil) end)
    end)
end

function L.FilterMenu(owner)
    local function set(k) L.prof = k; L.scroll = 0; L.Refresh() end
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        -- ohne Menue: der Reihe nach durchschalten
        local idx = 0
        for i, p in ipairs(GP.PROFS) do if p.key == L.prof then idx = i end end
        local nxt = GP.PROFS[idx + 1]
        set(nxt and nxt.key or nil)
        return
    end
    pcall(MenuUtil.CreateContextMenu, owner, function(_, root)
        root:CreateRadio("Alle Berufe", function() return L.prof == nil end, function() set(nil) end)
        for _, p in ipairs(GP.PROFS) do
            root:CreateRadio("|T" .. p.tex .. ":14|t " .. p.de .. "  |cff8f949f" .. L.CountProf(p.key) .. "|r",
                function() return L.prof == p.key end, function() set(p.key) end)
        end
    end)
end

function L.CountProf(key)
    local n = 0
    for _, r in ipairs(GP.roster or {}) do if GP.Has(r.name, key) then n = n + 1 end end
    return n
end

function L.Create()
    if L.frame then return L.frame end
    local T = ns.T
    local f = T.Window("CBASGuildPlusFrame", UIParent)
    f:SetSize(620, 480)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) s:StartMoving() end)
    f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); L.docked = false end)
    f:Hide()
    f.title:SetText("CBAS-Gildenliste")
    f:HookScript("OnHide", function() if not L.closingWithGuild and ns.db then ns.db.settings.guildPlusList = false end end)
    L.frame = f

    -- Suche
    local e = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    e:SetSize(150, 20)
    e:SetPoint("TOPLEFT", 20, -38)
    e:SetAutoFocus(false)
    e:SetScript("OnEscapePressed", e.ClearFocus)
    e:SetScript("OnEnterPressed", e.ClearFocus)
    e:SetScript("OnTextChanged", function(s) L.query = s:GetText(); L.scroll = 0; L.Refresh() end)
    L.search = e
    local ph = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 4, 0)
    ph:SetText("Suchen: Name, Beruf, Notiz …")
    L.ph = ph
    e:HookScript("OnEditFocusGained", function() ph:Hide() end)
    e:HookScript("OnEditFocusLost", function(s) ph:SetShown((s:GetText() or "") == "") end)

    local on = T.Chip(f, "Nur online")
    on:SetPoint("LEFT", e, "RIGHT", 12, 0)
    on:SetScript("OnClick", function(s) L.onlineOnly = s:GetChecked() and true or false; L.scroll = 0; L.Refresh() end)
    L.onChip = on
    local pf = T.Button(f, "Beruf: alle  ▾", 150, 22)
    pf:SetPoint("LEFT", on, "RIGHT", 8, 0)
    pf:SetScript("OnClick", function(b) L.FilterMenu(b) end)
    L.profBtn = pf
    local sum = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sum:SetPoint("TOPRIGHT", -18, -42)
    sum:SetJustifyH("RIGHT")
    L.sum = sum

    -- Spaltenkoepfe (Klick = sortieren)
    L.heads = {}
    for _, c in ipairs(L.COLS) do
        local h = CreateFrame("Button", nil, f)
        h:SetHeight(18)
        local fs = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("LEFT", 2, 0)
        fs:SetText(T.Upper(c.title))
        fs:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
        h.fs, h.key = fs, c.key
        h:SetScript("OnClick", function(s)
            if L.sort == s.key then L.rev = not L.rev else L.sort, L.rev = s.key, false end
            L.Refresh()
        end)
        L.heads[#L.heads + 1] = h
    end
    local line = f:CreateTexture(nil, "ARTWORK")
    line:SetTexture(T.WHITE)
    line:SetVertexColor(unpack(T.C.line))
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", 16, HEAD_Y - 20)
    line:SetPoint("TOPRIGHT", -16, HEAD_Y - 20)

    -- Fusszeile
    local foot = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    foot:SetPoint("BOTTOMLEFT", 18, 12)
    foot:SetPoint("BOTTOMRIGHT", -30, 12)
    foot:SetJustifyH("LEFT")
    foot:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    L.foot = foot
    local empty = f:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    empty:SetPoint("TOP", 0, ROWS_Y - 30)
    L.empty = empty

    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, d) L.scroll = math.max(0, L.scroll - (d or 0) * 3); L.Refresh() end)
    T.MakeResizable(f, "gplus", 520, 300, function() L.Layout() end)
    L.Layout()
    return f
end

function L.Row(i)
    local r = L.rows[i]
    if r then return r end
    local T = ns.T
    r = CreateFrame("Button", nil, L.frame)
    r:SetHeight(ROW_H)
    r.cells = {}
    local hl = r:CreateTexture(nil, "BACKGROUND")
    hl:SetTexture(T.WHITE)
    hl:SetAllPoints()
    hl:SetVertexColor(1, 1, 1, (i % 2 == 0) and 0.025 or 0)
    r.hl, r.base = hl, (i % 2 == 0) and 0.025 or 0
    for _ = 1, #L.COLS do Cell(r) end
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(s, button)
        local m = s.m
        if not m then return end
        if button == "RightButton" then L.ProfMenu(s, m.name)
        elseif ChatFrame_OpenChat then ChatFrame_OpenChat("/w " .. (m.raw or m.name) .. " ") end
    end)
    r:SetScript("OnEnter", function(s)
        s.hl:SetVertexColor(1, 1, 1, 0.07)
        local m = s.m
        if not m then return end
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        GameTooltip:AddLine(ClassHex(m.cf) .. m.name .. "|r")
        GameTooltip:AddLine((m.rank or "") .. " · Stufe " .. tostring(m.level or "?") .. (m.class and (" " .. m.class) or ""), 1, 1, 1)
        if m.note and m.note ~= "" then GameTooltip:AddLine("Notiz: " .. m.note, 1, 0.82, 0, true) end
        if m.onote and m.onote ~= "" then GameTooltip:AddLine("Offiziersnotiz: " .. m.onote, 1, 0.82, 0, true) end
        GP.AddLines(GameTooltip, m.name)
        GameTooltip:AddLine("Linksklick = anflüstern", T.C.dim[1], T.C.dim[2], T.C.dim[3])
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function(s) s.hl:SetVertexColor(1, 1, 1, s.base); GameTooltip_Hide() end)
    L.rows[i] = r
    return r
end

function L.Layout()
    local f = L.frame
    if not f then return end
    local w, h = f:GetWidth(), f:GetHeight()
    local pos, total = ns.T.FlexCols(L.COLS, w - 36, "name", 4)
    L.pos, L.total = pos, total
    for i, hd in ipairs(L.heads) do
        hd:ClearAllPoints()
        hd:SetPoint("TOPLEFT", 18 + pos[i].x, HEAD_Y)
        hd:SetWidth(pos[i].w)
    end
    L.nRows = ns.T.RowsFor(h + ROWS_Y - 40, ROW_H, 3)
    for i = 1, L.nRows do
        local r = L.Row(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 18, ROWS_Y - (i - 1) * ROW_H)
        r:SetWidth(total)
        for ci, fs in ipairs(r.cells) do
            local p = pos[ci]
            fs:ClearAllPoints()
            fs:SetPoint("LEFT", p.x + 2, 0)
            fs:SetSize(p.w - 4, ROW_H)
        end
    end
    for i = L.nRows + 1, #L.rows do L.rows[i]:Hide() end
    L.Refresh()
end

function L.Refresh()
    local f = L.frame
    if not f or not f:IsShown() then return end
    local T = ns.T
    local list = L.Rows()
    local n = L.nRows or 10
    local maxS = math.max(0, #list - n)
    if L.scroll > maxS then L.scroll = maxS end
    for i = 1, n do
        local r = L.Row(i)
        local m = list[L.scroll + i]
        r.m = m
        if m then
            local profs = GP.Profs(m.name)
            local p1, p2
            if L.prof then
                p1 = GP.Has(m.name, L.prof) and { key = L.prof, v = GP.Has(m.name, L.prof).v or 0, p = GP.BYKEY[L.prof] }
                for _, x in ipairs(profs) do if x.key ~= L.prof and not x.p.second then p2 = x; break end end
            else
                local prim = {}
                for _, x in ipairs(profs) do if not x.p.second then prim[#prim + 1] = x end end
                p1, p2 = prim[1], prim[2]
            end
            local off = not m.online
            local dimA = off and "|cff8f949f" or ""
            r.cells[1]:SetText((off and "|cff8f949f" or ClassHex(m.cf)) .. m.name .. "|r")
            r.cells[2]:SetText(dimA .. tostring(m.level or "") .. (off and "|r" or ""))
            r.cells[3]:SetText(ProfText(p1, L.prof))
            r.cells[4]:SetText(ProfText(p2))
            r.cells[5]:SetText(dimA .. (m.rank or "") .. (off and "|r" or ""))
            if m.online then
                r.cells[6]:SetText((m.mobile and "Mobil" or (m.zone or "")))
            else
                r.cells[6]:SetText("|cff8f949f" .. (Ago(m.off) or "offline") .. "|r")
            end
            r:Show()
        else
            r:Hide()
        end
    end
    -- Spaltenkoepfe: aktive Sortierung markieren
    for _, hd in ipairs(L.heads) do
        local c
        for _, col in ipairs(L.COLS) do if col.key == hd.key then c = col end end
        local act = (L.sort == hd.key) or (L.sort == "online" and hd.key == "seen")
        hd.fs:SetText(T.Upper(c.title) .. (act and (L.rev and " ▴" or " ▾") or ""))
        if act then hd.fs:SetTextColor(T.C.accentHi[1], T.C.accentHi[2], T.C.accentHi[3]) else hd.fs:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3]) end
    end
    local pk = L.prof and GP.BYKEY[L.prof]
    L.profBtn:SetText(pk and ("|T" .. pk.tex .. ":14|t " .. pk.de .. "  ▾") or "Beruf: alle  ▾")
    if ns.T.SetActive then ns.T.SetActive(L.profBtn, pk and true or false) end
    L.onChip:SetChecked(L.onlineOnly and true or false)
    local all = #(GP.roster or {})
    f.title:SetText("CBAS-Gildenliste" .. (GP.rosterGuild and (" · " .. GP.rosterGuild) or ""))
    L.sum:SetText(string.format("%s%d|r online · %d Mitglieder%s", T.HEX.ok, GP.online or 0, all,
        (#list ~= all) and (" · " .. #list .. " gefiltert") or ""))
    if all == 0 then
        L.empty:SetText(GP.Guild() and "Gildenliste wird geladen …" or "Du bist in keiner Gilde.")
    elseif #list == 0 then
        L.empty:SetText("Niemand passt zum Filter.")
    else
        L.empty:SetText("")
    end
    local c = GP.Counts()
    L.foot:SetText(string.format("Berufe bekannt: %d von %d  ·  Notizen %d · CBAS %d · Links %d · eigene %d · von Hand %d%s\nLinksklick = anflüstern · Rechtsklick = Beruf eintragen · Spaltenkopf = sortieren · Mausrad = blättern",
        c.known, all, c.note, c.cbas, c.link, c.me, c.hand, (maxS > 0) and string.format("  ·  %d–%d von %d", L.scroll + 1, math.min(#list, L.scroll + n), #list) or ""))
end

-- wie viele Mitglieder haben einen bekannten Beruf, aus welcher Quelle (je Mitglied die staerkste)
function GP.Counts()
    local c = { known = 0, note = 0, cbas = 0, link = 0, me = 0, hand = 0 }
    for _, r in ipairs(GP.roster or {}) do
        local best
        for _, x in ipairs(GP.Profs(r.name)) do
            if not best or (RANK[x.s] or 0) > (RANK[best] or 0) then best = x.s end
        end
        if best then c.known = c.known + 1; c[best] = (c[best] or 0) + 1 end
    end
    return c
end

-- an das Gildenfenster andocken
function L.Dock()
    local f, cf = L.frame, _G.CommunitiesFrame
    if not f or not cf or not cf.IsShown or not cf:IsShown() then return end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", cf, "TOPRIGHT", 6, 0)
    local h = cf:GetHeight()
    if h and h > 300 and not (ns.db.settings.winSize and ns.db.settings.winSize.gplus) then f:SetHeight(h) end
    L.docked = true
end

function L.Show()
    L.Create()
    L.frame:Show()
    L.Dock()
    L.Layout()
    if ns.db then ns.db.settings.guildPlusList = true end
    GP.RequestRoster()
    GP.ScanSoon()
end

function L.Toggle()
    if L.frame and L.frame:IsShown() then L.frame:Hide() else L.Show() end
end

-- Knopf oben rechts am Gildenfenster
function GP.AttachButton()
    local cf = _G.CommunitiesFrame
    if GP.btn or not cf then return end
    local T = ns.T
    local b = T.Button(cf, "CBAS-Gildenliste", 140, 20, "primary")
    b:SetPoint("BOTTOMRIGHT", cf, "TOPRIGHT", -4, 2)
    b:SetScript("OnClick", function() L.Toggle() end)
    T.Tip(b, "CBAS-Gildenliste", "Alle Mitglieder mit Berufen, Suche und Berufe-Filter – rechts neben dem Gildenfenster. Abschalten: CBAS › Cockpit › Features.")
    GP.btn = b
    cf:HookScript("OnShow", function() pcall(GP.OnGuildFrame, true) end)
    cf:HookScript("OnHide", function() pcall(GP.OnGuildFrame, false) end)
    GP.OnGuildFrame(cf:IsShown())
end

function GP.OnGuildFrame(shown)
    if GP.btn then GP.btn:SetShown(shown and GP.On() and GP.Guild() ~= nil) end
    if not GP.On() then return end
    if shown then
        GP.RequestRoster()
        GP.ScanSoon()
        if ns.db.settings.guildPlusList ~= false and GP.Guild() then L.Show() end
    elseif L.frame and L.frame:IsShown() and L.docked then
        L.closingWithGuild = true
        L.frame:Hide()
        L.closingWithGuild = false
    end
end

-- Gildenfenster oeffnen (Features-Karte, /crap gildenfenster)
function GP.Open()
    if not GP.On() then GP.SetEnabled(true) end
    if not GP.Guild() then ns.Print("Du bist in keiner Gilde.") return end
    local cf = _G.CommunitiesFrame
    if not (cf and cf:IsShown()) then
        if ToggleGuildFrame then pcall(ToggleGuildFrame)
        elseif C_AddOns and C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn, "Blizzard_Communities"); if _G.CommunitiesFrame then _G.CommunitiesFrame:Show() end end
    end
    GP.HookBlizzard()
    L.Show()
end

-- Aenderung an den Daten: Anzeigen nachziehen (gedrosselt ueber den Takt der Aufrufer)
function GP.Changed()
    if GP.On() then GP.RefreshEntries() end
    if L.frame and L.frame:IsShown() then L.Refresh() end
    local FE = ns.Features
    if FE and FE.UI and FE.UI.panel and FE.UI.panel:IsVisible() then pcall(FE.UI.Refresh, FE.UI) end
end

function GP.SetEnabled(v)
    ns.db.settings.guildPlus = v and true or nil
    if v then
        GP.HookBlizzard()
        GP.RequestRoster()
        GP.ScanSoon()
        ns.After("Gilde+", 5, function() pcall(GP.Share) end)
    else
        if L.frame then L.closingWithGuild = true; L.frame:Hide(); L.closingWithGuild = false end
    end
    if GP.btn then GP.OnGuildFrame(_G.CommunitiesFrame and _G.CommunitiesFrame:IsShown()) end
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
