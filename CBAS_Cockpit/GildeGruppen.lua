-- CBAS Cockpit › Features › Gilde: "Gildies in Gruppensuche & Gruppe" (seit 2.84.0)
-- Spielerwunsch (19.12.2026): "Ich will sehen, wenn sich ein Gildie im LFG-Tool anmeldet oder in einer Gruppe ist."
-- Nachgeschoben: Anzeige an der Gruppensuche (Taste I / LFGForever), nicht im Gildenfenster. Und: "Ich will mein
-- Addon nicht verteilen, es soll an andere Addons anknuepfen" -> es muss OHNE CBAS bei den Gildies gehen.
--
-- Das Spiel verraet nicht direkt, ob ein anderer Spieler in einer Gruppe oder eingetragen ist, und eine Suche darf ein
-- Addon nur auf Knopfdruck starten (C_LFGList.Search ist geschuetzt, siehe LFGForever). CBAS setzt es deshalb aus
-- dem zusammen, was ohnehin da ist - nur mithoeren, nie abfragen:
--   zone   Gildenliste: Zone des Mitglieds ist eine Instanz (ns.ZoneToInstance + selbst besuchte) -> in einer Gruppe
--   lfg    Suchergebnisse der Gruppensuche (Blizzard oder LFGForever), sobald irgendwer sucht -> eingetragen
--   chat   Gildie schreibt im Suche-/LFG-Kanal oder Gildenchat "LFM Strat, suchen Heal" -> sucht
--   dbm    DBM meldet Bosskaempfe an die Gilde (Prefix D5, GCB/GCE) -> in einer Instanz-Gruppe
--   party  Gildie ist in deiner eigenen Gruppe
--   map    OpenMap (Prefix OpenMapLoc, "L1 map x y Klasse Stufe", nur wer "Standort teilen" an hat, nie aus Instanzen):
--          stehen 2+ Gildies ueber 1 Min. nah beieinander (nicht in Hauptstaedten) -> vermutlich zusammen in einer
--          Gruppe; steht einer an einem Instanzeingang -> sammelt vermutlich eine Gruppe. Spieler (19.12.): "OpenMap
--          sendet die Location der Leute, ich seh sie auf der Map."
--   cbas   Zugabe: andere CBAS-Nutzer melden ihren Stand (CBASg "S1:...", opt-out guildLFGShare)
-- Anzeige: Seitenfenster rechts an der Gruppensuche, Hinweis in der Cockpit-Uebersicht, Chatzeile beim Eintragen.
-- Alles nur im Speicher (nichts in SavedVariables ausser selbst gelernten Instanznamen), Eintraege verfallen.
local ADDON = ...
local ns = _G.CBAS
local GG = {}
ns.GuildGroups = GG

local S = ns.S
local PREFIX = "CBASg"
local DBM_PREFIX = "D5"
local OPENMAP_PREFIX = "OpenMapLoc"
GG.PRIO = { "cbas", "lfg", "chat", "dbm", "zone", "map", "party" }   -- wessen Text ("what") gewinnt
GG.EXPIRE = { cbas = 25 * 60, lfg = 15 * 60, chat = 10 * 60, dbm = 20 * 60, zone = 6 * 60, map = 3 * 60, party = 3 * 60 }
GG.SRCNAME = { cbas = "CBAS", lfg = "Gruppensuche", chat = "Chat", dbm = "DBM", zone = "Gildenliste", map = "OpenMap", party = "deine Gruppe" }
GG.BEAT = 600                                   -- eigener Stand: Bestaetigung alle 10 Min., solange etwas laeuft
GG.MIN_SEND = 10                                -- hoechstens alle 10 s senden
GG.ANNOUNCE_HOLD = 30 * 60                      -- dieselbe Person hoechstens alle 30 Min. im Chat melden

GG.data = {}        -- [Name][Quelle] = { lfg, n, raid, inst, what, t, rid }
GG.guild = {}       -- [Name] = Klasse (englisch), nur Online-Mitglieder
GG.cbasSeen = {}    -- [Name] = true: hat diese Sitzung schon einen CBAS-Stand gesendet
local announced = {}

local function Set() return ns.db and ns.db.settings or {} end
function GG.On() return Set().guildLFG ~= false end
function GG.ChatOn() return Set().guildLFGChat ~= false end
function GG.ShareOn() return Set().guildLFGShare ~= false end

local function Readable(v)
    if v == nil then return nil end
    if canaccessvalue and not canaccessvalue(v) then return nil end
    return S(v)
end

local function Key(name)
    name = Readable(name)
    if type(name) ~= "string" or name == "" then return nil end
    return (ns.NormFull and ns.NormFull(name)) or name
end
GG.Key = Key

local function MyKey()
    if ns.GuildPlus and ns.GuildPlus.MyKey then return ns.GuildPlus.MyKey() end
    return Key(UnitName and UnitName("player"))
end

local function Now() return time() end

local function InGuild() return IsInGuild and IsInGuild() and true or false end

function GG.OnlineCount()
    local c = 0
    for _ in pairs(GG.guild) do c = c + 1 end
    return c
end

---------------------------------------------------------------------------
-- Stand je Gildie: mehrere Quellen, zusammengefasst
---------------------------------------------------------------------------
function GG.Put(name, src, rec)
    if not name or name == MyKey() then return end
    local old = GG.Get(name)
    local was = old and GG.Phase(old)
    rec.t = rec.t or Now()
    GG.data[name] = GG.data[name] or {}
    GG.data[name][src] = rec
    local r = GG.Get(name)
    local ph = r and GG.Phase(r)
    if (ph == "form" or ph == "seek") and ph ~= was then GG.Announce(name, r, ph) end
end

function GG.Drop(name, src)
    local d = GG.data[name]
    if not d then return false end
    local had = d[src] ~= nil
    d[src] = nil
    if not next(d) then GG.data[name] = nil end
    return had
end

function GG.Clear(name) GG.data[name] = nil end

-- Zusammenfassung: lfg = irgendeine Quelle sagt "sucht", n = groesste Gruppe, what nach GG.PRIO
function GG.Get(name)
    local d = GG.data[name]
    if not d then return nil end
    local now = Now()
    local r
    for _, src in ipairs(GG.PRIO) do
        local x = d[src]
        if x and now - (x.t or 0) > (GG.EXPIRE[src] or 600) then d[src] = nil; x = nil end
        if x then
            r = r or { n = 0, srcs = {}, t = 0 }
            r.srcs[#r.srcs + 1] = src
            if x.lfg then r.lfg = true end
            if x.raid then r.raid = true end
            if x.inst then r.inst = true end
            if x.near then r.near = true end
            if x.lfm then r.lfm = true end
            if x.gather then r.gather = true end
            if x.need then r.need = r.need or {}; for role, v in pairs(x.need) do if v then r.need[role] = true end end end
            if (x.n or 0) > r.n then r.n = x.n end
            if (not r.what or r.what == "") and x.what and x.what ~= "" then r.what = x.what end
            if (x.t or 0) > r.t then r.t = x.t end
            r.src = r.src or src
        end
    end
    if not next(d) then GG.data[name] = nil end
    if r then r.place = GG.PlaceText(name) end
    return r
end

-- Verfallenes aufraeumen; true = es hat sich etwas geaendert
function GG.Sweep()
    local any = false
    for k, d in pairs(GG.data) do
        local before = 0
        for _ in pairs(d) do before = before + 1 end
        GG.Get(k)
        local after = 0
        for _ in pairs(GG.data[k] or {}) do after = after + 1 end
        if after ~= before then any = true end
    end
    return any
end

function GG.Sources(r)
    local t = {}
    for _, s in ipairs(r and r.srcs or {}) do t[#t + 1] = GG.SRCNAME[s] or s end
    return table.concat(t, ", ")
end

-- Phase: "form" = Gruppe bildet sich (LFM, Eintrag mit 2-4 Leuten, sammelt am Eingang), "seek" = sucht allein eine
-- Gruppe, "run" = ist in einer Gruppe/Instanz (laeuft schon)
function GG.Phase(r)
    if not r then return nil end
    if r.inst then return "run" end
    if r.lfm or r.gather then return "form" end
    if r.lfg then return "seek" end
    if (r.n or 0) > 1 or r.near then return "run" end
    return nil
end

GG.ROLES = { "tank", "heal", "dd" }
GG.ROLENAME = { tank = "Tank", heal = "Heal", dd = "DD" }
GG.CLASSROLES = { WARRIOR = { tank = true, dd = true }, PALADIN = { tank = true, heal = true, dd = true }, DRUID = { tank = true, heal = true, dd = true },
    PRIEST = { heal = true, dd = true }, SHAMAN = { heal = true, dd = true } }

-- deine Rollen: was du in der Gruppensuche angehakt hast, sonst was deine Klasse kann
function GG.MyRoles()
    if GetLFGRoles then
        local ok, _, t, h, d = pcall(GetLFGRoles)
        if ok and (S(t) or S(h) or S(d)) then return { tank = S(t) and true or nil, heal = S(h) and true or nil, dd = S(d) and true or nil } end
    end
    local cls
    if UnitClass then local _, c = UnitClass("player"); cls = c end   -- (nie "a and f()": liefert nur einen Wert)
    return GG.CLASSROLES[S(cls) or ""] or { dd = true }
end

-- passt du in die Luecke? -> Rollenname oder nil
function GG.Fits(r)
    if not (r and r.need) then return nil end
    local my = GG.MyRoles()
    for _, role in ipairs(GG.ROLES) do if r.need[role] and my[role] then return GG.ROLENAME[role] end end
    return nil
end

function GG.NeedText(r)
    if not (r and r.need) then return nil end
    local t = {}
    for _, role in ipairs(GG.ROLES) do if r.need[role] then t[#t + 1] = GG.ROLENAME[role] end end
    return #t > 0 and table.concat(t, ", ") or nil
end

-- Kurzform fuer Anzeigen: "sucht · Die Todesminen · Gruppe 3/5"
function GG.Text(r, long)
    if not r then return nil end
    local ph = GG.Phase(r)
    local parts = {}
    if ph == "form" then parts[#parts + 1] = long and "Gruppe bildet sich" or "bildet sich"
    elseif ph == "seek" then parts[#parts + 1] = long and "sucht eine Gruppe" or "sucht" end
    if r.what and r.what ~= "" then parts[#parts + 1] = r.what end
    local need = GG.NeedText(r)
    if need and ph == "form" then parts[#parts + 1] = "sucht " .. need end
    if (r.n or 0) > 1 then
        parts[#parts + 1] = r.raid and ("Schlachtzug " .. r.n) or ("Gruppe " .. r.n .. "/5")
    elseif r.inst and ph == "run" then
        parts[#parts + 1] = "in der Instanz"
    end
    if long and r.place then parts[#parts + 1] = r.place end
    return table.concat(parts, " · ")
end

local function NameLink(name)
    local cls = GG.guild[name]
    local cc = type(cls) == "string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
    local col = cc and cc.colorStr or "ffffffff"
    return "|Hplayer:" .. name .. "|h|c" .. col .. "[" .. name .. "]|r|h"
end

function GG.Announce(name, r, ph)
    if not (GG.On() and GG.ChatOn()) then return end
    local t = Now()
    local key = name .. ":" .. (ph or "")
    if announced[key] and t - announced[key] < GG.ANNOUNCE_HOLD then return end
    announced[key] = t
    local what = (r.what and r.what ~= "") and (": " .. r.what) or ""
    if ph == "form" then
        local need = GG.NeedText(r)
        local fit = GG.Fits(r)
        local size = (r.n or 0) > 1 and (" (" .. r.n .. "/5)") or ""
        ns.Print("Gilde: " .. NameLink(name) .. " |cffff40a0bildet eine Gruppe|r" .. what .. size
            .. (need and (" – sucht " .. need) or "") .. (fit and (" – |cff55dc78du passt als " .. fit .. "!|r") or "")
            .. "  |cff8f949f(Gruppensuche › CBAS-Fenster: Klick = anfragen)|r")
        if fit and Set().guildLFGSound ~= false and PlaySound then
            pcall(PlaySound, (SOUNDKIT and SOUNDKIT.READY_CHECK) or 8960, "Master")
        end
    else
        local grp = (r.n or 0) > 1 and (" (als Gruppe, " .. r.n .. " Spieler)") or ""
        ns.Print("Gilde: " .. NameLink(name) .. " sucht eine Gruppe" .. what .. grp .. ".")
    end
end

---------------------------------------------------------------------------
-- Instanznamen: CBAS-Liste (ns.INSTANCES) + selbst besuchte (fuer Forever-eigene Dungeons), gespeichert
---------------------------------------------------------------------------
local function Learned()
    if not ns.db then return {} end
    ns.db.ggInst = ns.db.ggInst or {}
    return ns.db.ggInst
end

function GG.InstanceOf(zone)
    zone = Readable(zone)
    if type(zone) ~= "string" or zone == "" then return nil end
    local key = ns.ZoneToInstance and ns.ZoneToInstance(zone)
    if key then return (ns.InstanceName and ns.InstanceName(key)) or zone end
    if Learned()[zone:lower()] then return zone end
    return nil
end

function GG.LearnInstance()
    if not (IsInInstance and GetInstanceInfo) then return end
    local ok, inInst, kind = pcall(IsInInstance)
    if not (ok and S(inInst) and (S(kind) == "party" or S(kind) == "raid")) then return end
    local okN, name = pcall(GetInstanceInfo)
    name = okN and Readable(name)
    if type(name) == "string" and name ~= "" then
        local L = Learned()
        local n = 0
        for _ in pairs(L) do n = n + 1 end
        if not L[name:lower()] and n < 200 then L[name:lower()] = true end
    end
end

---------------------------------------------------------------------------
-- Quelle "zone": Gildenliste (nur Online-Mitglieder) - gedrosselt bei GUILD_ROSTER_UPDATE
---------------------------------------------------------------------------
function GG.ScanRoster()
    local g = {}
    local me = MyKey()
    if InGuild() and GetNumGuildMembers and GetGuildRosterInfo then
        local ok, n = pcall(GetNumGuildMembers)
        n = ok and S(n) or 0
        local now = Now()
        for i = 1, math.min(n or 0, 2000) do
            local okR, name, _, _, _, _, zone, _, _, online, _, classFile = pcall(GetGuildRosterInfo, i)
            local k = okR and Key(name)
            if k and S(online) then
                g[k] = S(classFile) or true
                local inst = k ~= me and GG.InstanceOf(zone)
                if inst then GG.Put(k, "zone", { inst = true, what = inst, t = now })
                else GG.Drop(k, "zone") end
            end
        end
    end
    GG.guild = g
    -- wer offline ging oder die Gilde verliess: alles weg
    for k in pairs(GG.data) do if not g[k] then GG.data[k] = nil end end
end

local rosterQueued = false
function GG.ScanSoon()
    if rosterQueued then return end
    rosterQueued = true
    ns.After("Gildies", 3, function() rosterQueued = false; pcall(GG.ScanRoster); GG.Changed() end)
end

local lastAsk = 0
function GG.RequestRoster()
    if InCombatLockdown and InCombatLockdown() then return end   -- seit 2.84.4: nie im Kampf
    if ns.GuildPlus and ns.GuildPlus.RequestRoster then pcall(ns.GuildPlus.RequestRoster) return end
    local now = GetTime and GetTime() or 0
    if now - lastAsk < 15 then return end
    lastAsk = now
    if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) end
end

---------------------------------------------------------------------------
-- Quelle "party": Gildies in deiner eigenen Gruppe
---------------------------------------------------------------------------
function GG.ScanParty()
    local inGroup = IsInGroup and IsInGroup()
    local raid = IsInRaid and IsInRaid() and true or false
    local n = inGroup and GetNumGroupMembers and (S(GetNumGroupMembers()) or 0) or 0
    local here = {}
    if inGroup and next(GG.guild) then
        local now = Now()
        local units = raid and 40 or 4
        for i = 1, units do
            local u = (raid and "raid" or "party") .. i
            local nm, rl
            if UnitFullName then local ok, a, b = pcall(UnitFullName, u); if ok then nm, rl = Readable(a), Readable(b) end end
            if not nm and UnitName then nm = Readable(UnitName(u)) end
            local k = nm and Key((rl and rl ~= "" and ns.FullName) and ns.FullName(nm, rl) or nm)
            if k and GG.guild[k] then
                here[k] = true
                GG.Put(k, "party", { n = n, raid = raid, what = "mit dir", t = now })
            end
        end
    end
    local any = false
    for k, d in pairs(GG.data) do
        if d.party and not here[k] then GG.Drop(k, "party"); any = true end
    end
    if any or next(here) then GG.Changed() end
end

---------------------------------------------------------------------------
-- Quelle "chat": Gildie schreibt im Suche-/LFG-Kanal oder Gildenchat, dass er eine Gruppe sucht
---------------------------------------------------------------------------
GG.SEEK_STRONG = { "%f[%a]lf[gm]%f[%A]", "%f[%a]lf%d+m?%f[%A]", "%f[%a]lfg?%d*m%f[%A]" }
GG.SEEK = { "%f[%a]such[e]?[nt]?%f[%A]", "%f[%a]gesucht%f[%A]", "%f[%a]need%f[%A]", "%f[%a]brauch[ent]+%f[%A]", "%f[%a]noch %d", "%f[%a]looking for%f[%A]" }
GG.ROLE = { "%f[%a]tank%f[%A]", "%f[%a]heal", "%f[%a]heiler", "%f[%a]dds?%f[%A]", "%f[%a]dps%f[%A]", "%f[%a]gruppe%f[%A]", "%f[%a]grp%f[%A]",
    "%f[%a]mitspieler", "%f[%a]leute%f[%A]", "%f[%a]run%f[%A]", "%f[%a]dungeon", "%f[%a]ini%f[%A]", "%f[%a]instanz" }

local function AnyFind(low, list)
    for _, p in ipairs(list) do if low:find(p) then return true end end
    return false
end

-- Text -> "Was" (Instanzen) oder nil, wenn es keine Gruppensuche ist
-- Text -> was, Art ("lfm" = sucht Mitspieler, Gruppe bildet sich; "lfg" = sucht selbst eine Gruppe), fehlende Rollen
-- oder nil, wenn es keine Gruppensuche ist
function GG.ChatLFG(text)
    if type(text) ~= "string" or text == "" then return nil end
    local low = text:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|h[^|]*|h", " ")
    -- Gildenwerbung / Gildensuche / Handel ist keine Gruppensuche
    if low:find("gilde") or low:find("guild") or low:find("%f[%a]wt[bs]%f[%A]") or low:find("verkauf") or low:find("kaufe") then return nil end
    if ns.IsGuildSeeker and ns.IsGuildSeeker(low) then return nil end
    local inst = ns.MatchInstances and ns.MatchInstances(low)
    local strong = AnyFind(low, GG.SEEK_STRONG)
    if not strong and not (AnyFind(low, GG.SEEK) and (inst or AnyFind(low, GG.ROLE))) then return nil end
    local names = {}
    for i = 1, math.min(#(inst or {}), 2) do names[#names + 1] = ns.InstanceName and ns.InstanceName(inst[i]) or inst[i] end
    -- sucht er selbst eine Gruppe (LFG) oder Leute fuer seine (LFM)?
    local lfm = low:find("%f[%a]lfm%f[%A]") or low:find("%f[%a]lf%d+m%f[%A]") or low:find("%f[%a]noch %d")
        or low:find("%f[%a]suchen%f[%A]") or low:find("%f[%a]brauch") or low:find("%f[%a]need%f[%A]") or low:find("%f[%a]gesucht")
    local solo = low:find("%f[%a]lfg%f[%A]") or low:find("%f[%a]looking for group") or (low:find("%f[%a]suche%f[%A]") and (low:find("gruppe") or low:find("%f[%a]grp%f[%A]")))
    local kind = (lfm or not solo) and "lfm" or "lfg"
    local need
    if kind == "lfm" then
        need = {}
        if low:find("%f[%a]tank") then need.tank = true end
        if low:find("%f[%a]heal") or low:find("%f[%a]heiler") then need.heal = true end
        if low:find("%f[%a]dds?%f[%A]") or low:find("%f[%a]dps%f[%A]") or low:find("%f[%a]damage") then need.dd = true end
        if not next(need) then need = nil end
    end
    return table.concat(names, ", "), kind, need
end

function GG.OnChat(text, sender, event)
    local k = Key(sender)
    if not k or not GG.guild[k] or k == MyKey() then return end   -- nur Gildies: billig vorab pruefen
    local what, kind, need = GG.ChatLFG(Readable(text))
    if not what then return end
    GG.Put(k, "chat", { lfg = true, lfm = kind == "lfm" or nil, need = need,
        what = what ~= "" and what or (event == "CHAT_MSG_GUILD" and "im Gildenchat" or "im Chat") })
    GG.Changed()
end

---------------------------------------------------------------------------
-- Quelle "dbm": DBM meldet Bosskaempfe an die Gilde ("\t5\tGCB\tmodId\tdiff\tmod\tBoss\tLeiter")
---------------------------------------------------------------------------
function GG.OnDBM(msg, channel, sender)
    msg, channel = Readable(msg), Readable(channel)
    if channel ~= "GUILD" or type(msg) ~= "string" then return end
    local f = {}
    for x in (msg .. "\t"):gmatch("([^\t]*)\t") do f[#f + 1] = x end
    local kind = f[3]
    if kind ~= "GCB" and kind ~= "GCE" then return end
    local k = Key(sender)
    if not k or not GG.guild[k] then return end
    local boss = kind == "GCB" and f[7] or f[9]
    local what = (boss and boss ~= "") and ("Bosskampf: " .. boss) or "Bosskampf"
    if kind == "GCE" then what = what .. (f[5] == "1" and " (Wipe)" or " (besiegt)") end
    GG.Put(k, "dbm", { inst = true, what = what })
    GG.Changed()
end

---------------------------------------------------------------------------
-- Quelle "map": OpenMap-Standorte der Gildies (nur mithoeren; CBAS sendet nichts)
---------------------------------------------------------------------------
GG.pos = {}                 -- [Name] = { map, x, y, at, cont, wx, wy, zone }
GG.NEAR, GG.TOGETHER, GG.GATE, GG.POS_GONE = 40, 60, 60, 150   -- Yards, Sekunden, Yards, Sekunden
local together = {}         -- [Name] = seit wann mit anderen zusammen
local gates = {}            -- [uiMapID] = { { name, cont, wx, wy }, ... } (Instanzeingaenge, einmal je Karte)

local function World(m, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local ok, cont, v = pcall(C_Map.GetWorldPosFromMapPos, m, CreateVector2D(x, y))
    if not ok or not cont or type(v) ~= "table" then return nil end
    local wx, wy
    if v.GetXY then wx, wy = v:GetXY() else wx, wy = v.x, v.y end
    if type(wx) ~= "number" or type(wy) ~= "number" then return nil end
    return cont, wx, wy
end

local function ZoneName(m)
    if not (C_Map and C_Map.GetMapInfo) then return nil end
    local ok, mi = pcall(C_Map.GetMapInfo, m)
    return ok and type(mi) == "table" and Readable(mi.name) or nil
end

-- Instanzeingaenge einer Karte (Blizzard-Daten, falls der Client sie hat)
function GG.Gates(m)
    if gates[m] then return gates[m] end
    local list = {}
    local EJ = C_EncounterJournal
    if EJ and EJ.GetDungeonEntrancesForMap then
        local ok, es = pcall(EJ.GetDungeonEntrancesForMap, m)
        if ok and type(es) == "table" then
            for _, e in ipairs(es) do
                local pos = type(e) == "table" and e.position
                local px, py
                if type(pos) == "table" then if pos.GetXY then px, py = pos:GetXY() else px, py = pos.x, pos.y end end
                local cont, wx, wy
                if px and py then cont, wx, wy = World(m, px, py) end
                if cont and Readable(e.name) then list[#list + 1] = { name = Readable(e.name), cont = cont, wx = wx, wy = wy } end
            end
        end
    end
    gates[m] = list
    return list
end

function GG.OnOpenMap(msg, channel, sender)
    msg, channel = Readable(msg), Readable(channel)
    if channel ~= "GUILD" or type(msg) ~= "string" then return end
    local k = Key(sender)
    if not k or not GG.guild[k] or k == MyKey() then return end
    local f = {}
    for v in (msg .. "\t"):gmatch("([^\t]*)\t") do f[#f + 1] = v end   -- (nie "a and f() or g()": kappt auf einen Wert)
    local kind, m, x, y = f[1], f[2], f[3], f[4]
    if kind == "L0" then
        GG.pos[k], together[k] = nil, nil
        if GG.Drop(k, "map") then GG.Changed() end
        return
    end
    if kind ~= "L1" then return end
    m, x, y = tonumber(m), tonumber(x), tonumber(y)
    if not (m and x and y) or x < 0 or x > 1 or y < 0 or y > 1 then return end
    local cont, wx, wy = World(m, x, y)
    GG.pos[k] = { map = m, x = x, y = y, at = GetTime and GetTime() or 0, cont = cont, wx = wx, wy = wy, zone = ZoneName(m) }
    GG.MapSoon()
end

-- "Tanaris (52, 28)" fuer den Tooltip
function GG.PlaceText(name)
    local p = GG.pos[name]
    if not p then return nil end
    return string.format("%s (%d, %d)", p.zone or "?", math.floor(p.x * 100 + 0.5), math.floor(p.y * 100 + 0.5))
end

local mapQueued = false
function GG.MapSoon()
    if mapQueued then return end
    mapQueued = true
    ns.After("Gildies", 5, function() mapQueued = false; pcall(GG.ScanMap) end)
end

function GG.ScanMap()
    local t = GetTime and GetTime() or 0
    local live = {}
    for k, p in pairs(GG.pos) do
        if t - (p.at or 0) > GG.POS_GONE or not GG.guild[k] then GG.pos[k], together[k] = nil, nil
        elseif p.cont then live[#live + 1] = k end
    end
    local any = false
    for _, k in ipairs(live) do
        local p = GG.pos[k]
        local town = p.zone and ns.IsCapital and ns.IsCapital(p.zone)
        local near = {}
        if not town then
            for _, o in ipairs(live) do
                local q = GG.pos[o]
                if o ~= k and q.cont == p.cont then
                    local dx, dy = q.wx - p.wx, q.wy - p.wy
                    if dx * dx + dy * dy <= GG.NEAR * GG.NEAR then near[#near + 1] = o end
                end
            end
        end
        table.sort(near)
        local gate
        for _, g in ipairs(GG.Gates(p.map)) do
            if g.cont == p.cont then
                local dx, dy = g.wx - p.wx, g.wy - p.wy
                if dx * dx + dy * dy <= GG.GATE * GG.GATE then gate = g.name; break end
            end
        end
        if #near > 0 then together[k] = together[k] or t else together[k] = nil end
        local grouped = together[k] and t - together[k] >= GG.TOGETHER
        if grouped or gate then
            local what = {}
            if gate then what[#what + 1] = "am Eingang: " .. gate end
            if grouped then
                local first = near[1]:match("^(%S+)") or near[1]
                what[#what + 1] = "vermutlich Gruppe mit " .. first .. (#near > 1 and (" +" .. (#near - 1)) or "")
            end
            GG.Put(k, "map", { near = true, gather = gate and true or nil, what = table.concat(what, ", ") })
            any = true
        elseif GG.Drop(k, "map") then
            any = true
        end
    end
    if any then GG.Changed() end
end

---------------------------------------------------------------------------
-- Quelle "cbas" (Zugabe): Addon-Nachricht anderer CBAS-Nutzer   "S1:<lfg 0/1>:<Anzahl>:<raid 0/1>:<Text>"
---------------------------------------------------------------------------
function GG.Parse(msg)
    if type(msg) ~= "string" then return nil end
    local lfg, n, raid, what = msg:match("^S1:([01]):(%d+):([01]):(.*)$")
    if not lfg then return nil end
    n = math.max(0, math.min(40, tonumber(n) or 0))
    what = (what or ""):gsub("|", ""):sub(1, 48)
    return { lfg = lfg == "1", n = n, raid = raid == "1", what = what }
end

function GG.OnAddonMsg(msg, channel, sender)
    msg, channel = Readable(msg), Readable(channel)
    if channel ~= "GUILD" then return end
    local r = GG.Parse(msg)
    local name = Key(sender)
    if not r or not name or name == MyKey() then return end
    GG.cbasSeen[name] = true
    if not r.lfg and r.n <= 1 then GG.Drop(name, "cbas"); GG.Changed(); return end
    GG.Put(name, "cbas", r)
    GG.Changed()
end

---------------------------------------------------------------------------
-- Quelle "lfg": Ergebnisse der Gruppensuche (nur lesen, wenn sowieso gesucht wurde)
---------------------------------------------------------------------------
function GG.Activity(info)
    if not (C_LFGList and type(info) == "table") then return nil end
    local ids = Readable(info.activityIDs)
    local id = type(ids) == "table" and ids[1] or Readable(info.activityID)
    if not id then return nil end
    local name
    if C_LFGList.GetActivityInfoTable then
        local ok, a = pcall(C_LFGList.GetActivityInfoTable, id)
        if ok and type(a) == "table" then name = Readable(a.fullName) or Readable(a.shortName) end
    end
    if not name and C_LFGList.GetActivityFullName then
        local ok, n = pcall(C_LFGList.GetActivityFullName, id)
        if ok then name = Readable(n) end
    end
    if type(name) ~= "string" then return nil end
    if type(ids) == "table" and #ids > 1 then name = name .. " +" .. (#ids - 1) end
    return name
end

-- fehlende Rollen einer 5er-Gruppe aus der Gruppensuche (1 Tank, 1 Heal, 3 DD)
function GG.MissingRoles(id)
    if not (C_LFGList and C_LFGList.GetSearchResultMemberCounts) then return nil end
    local ok, c = pcall(C_LFGList.GetSearchResultMemberCounts, id)
    if not ok or type(c) ~= "table" then return nil end
    local tank, heal, dd = tonumber(Readable(c.TANK)) or 0, tonumber(Readable(c.HEALER)) or 0, tonumber(Readable(c.DAMAGER)) or 0
    local need = {}
    if tank < 1 then need.tank = true end
    if heal < 1 then need.heal = true end
    if dd < 3 then need.dd = true end
    return next(need) and need or nil
end

function GG.ScanResults()
    if not (GG.On() and InGuild() and next(GG.guild)) then return 0 end
    if not (C_LFGList and C_LFGList.GetSearchResults and C_LFGList.GetSearchResultInfo) then return 0 end
    local ok, a, b = pcall(C_LFGList.GetSearchResults)
    if not ok then return 0 end
    local list = type(a) == "table" and a or (type(b) == "table" and b) or {}
    local hits, now, me = 0, Now(), MyKey()
    for i = 1, math.min(#list, 300) do
        local id = Readable(list[i])
        local okI, info = pcall(C_LFGList.GetSearchResultInfo, id)
        if okI and type(info) == "table" and not Readable(info.isDelisted) then
            local n = tonumber(Readable(info.numMembers)) or 1
            local names = {}
            local leader = Key(info.leaderName)
            if leader then names[leader] = true end
            if C_LFGList.GetSearchResultPlayerInfo then
                for m = 1, math.min(n, 40) do
                    local okM, pi = pcall(C_LFGList.GetSearchResultPlayerInfo, id, m)
                    local k = okM and type(pi) == "table" and Key(pi.name)
                    if k then names[k] = true end
                end
            end
            local what, need
            for k in pairs(names) do
                if GG.guild[k] and k ~= me then
                    what = what or GG.Activity(info) or ""
                    if need == nil then need = (n > 1 and n < 5) and GG.MissingRoles(id) or false end
                    GG.Put(k, "lfg", { lfg = true, lfm = (n > 1 and n < 5) or nil, need = need or nil, n = n, raid = n > 5, what = what, t = now, rid = id })
                    hits = hits + 1
                end
            end
        end
    end
    if hits > 0 then GG.Changed() end
    return hits
end

function GG.OnResultUpdated(id)
    id = Readable(id)
    if not id or not (C_LFGList and C_LFGList.GetSearchResultInfo) then return end
    local ok, info = pcall(C_LFGList.GetSearchResultInfo, id)
    if ok and type(info) == "table" and not Readable(info.isDelisted) then return end
    local any = false
    for k, d in pairs(GG.data) do
        if d.lfg and d.lfg.rid == id then GG.Drop(k, "lfg"); any = true end
    end
    if any then GG.Changed() end
end

---------------------------------------------------------------------------
-- Eigener Stand (CBAS-Zugabe): senden, wenn er sich aendert (nur, was man selbst hat - nie abfragen)
---------------------------------------------------------------------------
function GG.MyStatus()
    local lfg, what = false, ""
    if C_LFGList and C_LFGList.HasActiveEntryInfo then
        local ok, has = pcall(C_LFGList.HasActiveEntryInfo)
        lfg = ok and Readable(has) and true or false
        if lfg and C_LFGList.GetActiveEntryInfo then
            local okE, e = pcall(C_LFGList.GetActiveEntryInfo)
            if okE then what = GG.Activity(e) or "" end
        end
    end
    local n = (IsInGroup and IsInGroup() and GetNumGroupMembers) and (S(GetNumGroupMembers()) or 0) or 0
    local raid = IsInRaid and IsInRaid() and true or false
    if what == "" and n > 1 and IsInInstance then
        local okI, inInst, kind = pcall(IsInInstance)
        if okI and S(inInst) and (S(kind) == "party" or S(kind) == "raid") and GetInstanceInfo then
            local okN, iname = pcall(GetInstanceInfo)
            if okN and type(S(iname)) == "string" then what = S(iname) end
        end
    end
    what = what:gsub("|", ""):gsub(":", " "):sub(1, 48)
    return string.format("S1:%d:%d:%d:%s", lfg and 1 or 0, n, raid and 1 or 0, what), (lfg or n > 1)
end

local lastSent, lastMsg, lastActive, sendQueued = -1000, nil, false, false
function GG.SendStatus(force)
    if not (GG.On() and GG.ShareOn() and InGuild()) then return false end
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
    local msg, active = GG.MyStatus()
    local t = GetTime and GetTime() or 0
    if not active and not lastActive then return false end
    if msg == lastMsg and not force and t - lastSent < GG.BEAT then return false end
    if t - lastSent < GG.MIN_SEND or (InCombatLockdown and InCombatLockdown()) then
        if not sendQueued then
            sendQueued = true
            ns.After("Gildies", GG.MIN_SEND, function() sendQueued = false; pcall(GG.SendStatus) end)
        end
        return false
    end
    pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, "GUILD")
    lastSent, lastMsg, lastActive = t, msg, active
    return true
end

function GG.StatusChanged()
    ns.After("Gildies", 1, function() pcall(GG.SendStatus) end)
end

---------------------------------------------------------------------------
-- Listen fuer die Anzeige
---------------------------------------------------------------------------
-- drei Listen: Gruppen im Aufbau (passende zuerst), suchen allein, laufen schon
function GG.List()
    local form, seek, run = {}, {}, {}
    local fit = {}
    for k in pairs(GG.data) do
        local r = GG.Get(k)
        local ph = GG.Phase(r)
        if ph == "form" then form[#form + 1] = k; fit[k] = GG.Fits(r) and 0 or 1
        elseif ph == "seek" then seek[#seek + 1] = k
        elseif ph == "run" then run[#run + 1] = k end
    end
    table.sort(form, function(a, b) if fit[a] ~= fit[b] then return fit[a] < fit[b] end return a < b end)
    table.sort(seek); table.sort(run)
    return form, seek, run
end

---------------------------------------------------------------------------
-- Seitenfenster an der Gruppensuche (Blizzard, Taste I, und LFGForever)
-- Spieler (19.12.): "Die Info will ich haben, wenn ich I drücke, im LFG-Tool - nicht im Gildenfenster."
-- Blizzards Gruppensuche ist "secure": CBAS fasst sie NICHT an (kein Hook, kein Kind-Frame, kein Oeffnen - sonst
-- liest Blizzard danach gesperrte Daten "tainted" und die Suche geht kaputt, siehe LFGForever/core/blizzardtab.lua).
-- Ein eigenes Fenster an UIParent schaut 4x pro Sekunde nur, ob eins der beiden Fenster offen ist, und dockt
-- rechts daneben an.
---------------------------------------------------------------------------
GG.ICON = { lfg = "Interface\\Icons\\INV_Misc_GroupLooking", grp = "Interface\\Icons\\INV_Misc_GroupNeedMore" }
GG.HOSTS = { "LFGForeverFrame", "LFGParentFrame" }   -- LFGForever zuerst
GG.PANEL_W, GG.ROW_H, GG.MAX_ROWS = 236, 30, 12
local P = {}
GG.P = P

local function Whisper(name, text)
    if ChatFrameUtil and ChatFrameUtil.SendTell then pcall(ChatFrameUtil.SendTell, name)
    elseif ChatFrame_SendTell then pcall(ChatFrame_SendTell, name) end
    if not text then return end
    -- nur in die Eingabezeile schreiben - abschicken tut der Spieler selbst (Enter)
    local eb = (ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow())
        or (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow())
    if eb and eb.Insert then pcall(eb.Insert, eb, text) end
end

-- "Hi! Hast du noch Platz? Ich komme als Heal mit (Stratholme)."
function GG.AskText(r)
    local fit = GG.Fits(r) or (function() local my = GG.MyRoles() for _, ro in ipairs(GG.ROLES) do if my[ro] then return GG.ROLENAME[ro] end end end)()
    local what = (r and r.what and r.what ~= "" and not r.what:find("^im ") and not r.what:find("^am Eingang")) and (" (" .. r.what .. ")") or ""
    return "Hi! Noch Platz in deiner Gruppe? Ich komme gern" .. (fit and (" als " .. fit) or "") .. " mit" .. what .. "."
end

local function ClassColor(name)
    local cls = GG.guild[name]
    local cc = type(cls) == "string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
    if cc then return cc.r, cc.g, cc.b end
    return 1, 1, 1
end

local function MakeRow(f, i)
    local r = CreateFrame("Button", nil, f)
    r:SetHeight(GG.ROW_H)
    r:SetPoint("TOPLEFT", 8, -30 - (i - 1) * GG.ROW_H)
    r:SetPoint("TOPRIGHT", -8, -30 - (i - 1) * GG.ROW_H)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.06)
    r.stripe = r:CreateTexture(nil, "BACKGROUND")
    r.stripe:SetPoint("TOPLEFT", -6, -1)
    r.stripe:SetPoint("BOTTOMLEFT", -6, 1)
    r.stripe:SetWidth(3)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("LEFT", 2, 0)
    if r.icon.SetTexCoord then r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetPoint("TOPLEFT", 28, -3)
    r.name:SetPoint("RIGHT", -2, 0)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.info = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.info:SetPoint("TOPLEFT", 28, -16)
    r.info:SetPoint("RIGHT", -2, 0)
    r.info:SetJustifyH("LEFT")
    r.info:SetWordWrap(false)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, btn)
        if not self.who then return end
        local rr = GG.Get(self.who)
        if btn == "RightButton" and C_PartyInfo and C_PartyInfo.InviteUnit then pcall(C_PartyInfo.InviteUnit, self.who)
        elseif GG.Phase(rr) == "form" then Whisper(self.who, GG.AskText(rr))   -- Gruppe im Aufbau: Anfrage vorschreiben
        else Whisper(self.who) end
    end)
    r:SetScript("OnEnter", function(self)
        if not self.who then return end
        local rr = GG.Get(self.who)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.who, ClassColor(self.who))
        if rr then
            GameTooltip:AddLine(GG.Text(rr, true), 1, 1, 1, true)
            GameTooltip:AddLine("Quelle: " .. GG.Sources(rr) .. " · vor " .. (ns.Ago and ns.Ago(rr.t) or "?"), 0.56, 0.58, 0.63, true)
        end
        local fit = GG.Fits(rr)
        if fit then GameTooltip:AddLine("Du passt als " .. fit .. "!", 0.33, 0.86, 0.47) end
        GameTooltip:AddLine(GG.Phase(rr) == "form" and "Linksklick: Anfrage in die Eingabezeile (Enter schickt) · Rechtsklick: einladen"
            or "Linksklick: anflüstern · Rechtsklick: einladen", 0.56, 0.58, 0.63, true)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
end

function P.Create()
    if P.f then return P.f end
    local f = CreateFrame("Frame", "CBASGuildLFGPanel", UIParent)
    f:SetSize(GG.PANEL_W, 200)
    f:SetFrameStrata("HIGH")
    f:Hide()
    if ns.T and ns.T.Box then ns.T.Box(f, ns.T.C.bg, ns.T.C.line)
    else local bg = f:CreateTexture(nil, "BACKGROUND") bg:SetAllPoints() bg:SetColorTexture(0.07, 0.075, 0.09, 0.95) end
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("TOPLEFT", 10, -9)
    f.title:SetText("|cffff40a0CBAS|r  Gilde")
    f.count = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.count:SetPoint("TOPRIGHT", -10, -11)
    f.empty = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.empty:SetPoint("TOPLEFT", 12, -34)
    f.empty:SetPoint("RIGHT", -12, 0)
    f.empty:SetJustifyH("LEFT")
    f.empty:SetText("Gerade sucht kein Gildie und keiner ist in einer Gruppe – soweit CBAS es sieht.")
    f.foot = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.foot:SetPoint("BOTTOMLEFT", 10, 8)
    f.foot:SetPoint("RIGHT", -10, 0)
    f.foot:SetJustifyH("LEFT")
    f.foot:SetText("Aus Gildenliste (Instanz), Chat, Suchergebnissen, OpenMap, DBM und deiner Gruppe.")
    f.rows = {}
    P.f = f
    return f
end

-- welches Gruppensuche-Fenster ist gerade offen?
function P.Host()
    for _, n in ipairs(GG.HOSTS) do
        local h = _G[n]
        if h and h.IsShown and h:IsShown() and h:IsVisible() then return h end
    end
    return nil
end

GG.ICON.form = "Interface\\Icons\\Ability_Warrior_RallyingCry"
function P.Refresh()
    local f = P.f
    if not f or not f:IsShown() then return end
    local form, seek, run = GG.List()
    local all = {}
    for _, l in ipairs({ form, seek, run }) do for _, k in ipairs(l) do all[#all + 1] = k end end
    local n = math.min(#all, GG.MAX_ROWS)
    for i = 1, n do
        local r = f.rows[i] or MakeRow(f, i)
        f.rows[i] = r
        local k, rr = all[i], GG.Get(all[i])
        local ph = GG.Phase(rr)
        local fit = GG.Fits(rr)
        r.who = k
        r.icon:SetTexture(ph == "form" and GG.ICON.form or ph == "seek" and GG.ICON.lfg or GG.ICON.grp)
        r.name:SetText(k .. (fit and "  |cff55dc78★ du passt|r" or ""))
        r.name:SetTextColor(ClassColor(k))
        local info = {}
        if ph == "form" then info[#info + 1] = "|cffff40a0bildet sich|r"
        elseif ph == "seek" then info[#info + 1] = "|cff55dc78sucht|r" end
        if rr and rr.what and rr.what ~= "" then info[#info + 1] = rr.what end
        local need = GG.NeedText(rr)
        if ph == "form" and need then info[#info + 1] = "sucht " .. need end
        if rr and (rr.n or 0) > 1 then info[#info + 1] = rr.raid and ("Raid " .. rr.n) or (rr.n .. "/5")
        elseif rr and ph == "run" and rr.inst then info[#info + 1] = "in der Instanz" end
        r.info:SetText(table.concat(info, " · "))
        if ph == "form" then
            local c = fit and { 0.33, 0.86, 0.47 } or { 1, 0.25, 0.63 }
            r.stripe:SetColorTexture(c[1], c[2], c[3], 0.9); r.stripe:Show()
        else r.stripe:Hide() end
        r:Show()
    end
    for i = n + 1, #f.rows do f.rows[i]:Hide(); f.rows[i].who = nil end
    f.empty:SetShown(#all == 0)
    local cnt = {}
    if #form > 0 then cnt[#cnt + 1] = "|cffff40a0" .. #form .. " bilden sich|r" end
    if #seek > 0 then cnt[#cnt + 1] = #seek .. " sucht" end
    if #run > 0 then cnt[#cnt + 1] = #run .. " in Gruppe" end
    f.count:SetText(table.concat(cnt, " · ") .. (#all > GG.MAX_ROWS and ("  (+" .. (#all - GG.MAX_ROWS) .. ")") or ""))
    local h = 30 + math.max(1, n) * GG.ROW_H + (#all == 0 and 20 or 0) + 34
    f:SetHeight(h)
end

-- Andocken / Verstecken (laeuft nur als OnUpdate des eigenen Waechters, alle 0,25 s)
function P.Check()
    local host = GG.On() and InGuild() and P.Host() or nil
    local f = P.f
    if not host then
        if f and f:IsShown() then f:Hide() end
        P.host = nil
        return
    end
    f = f or P.Create()
    if P.host ~= host or not f:IsShown() then
        P.host = host
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", host, "TOPRIGHT", 4, -2)
        f:Show()
        GG.OnLFGOpen()
        P.Refresh()
    end
end

-- Gruppensuche wurde geoeffnet: Gildenliste frisch holen (Online-Stand) und vorhandene Ergebnisse lesen
function GG.OnLFGOpen()
    if ns.GuildPlus and ns.GuildPlus.RequestRoster then pcall(ns.GuildPlus.RequestRoster)
    elseif C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) end
    pcall(GG.ScanRoster)
    pcall(GG.ScanParty)
    pcall(GG.ScanResults)
end

local watch = CreateFrame("Frame")
local acc = 0
watch:SetScript("OnUpdate", function(_, dt)
    acc = acc + (dt or 0)
    if acc < 0.25 then return end
    acc = 0
    if ns.off then return end
    pcall(P.Check)
end)
GG.watch = watch

local changeQueued = false
function GG.Changed()
    if changeQueued then return end
    changeQueued = true
    ns.After("Gildies", 0.5, function()
        changeQueued = false
        pcall(P.Refresh)
        local FE = ns.Features
        if FE and FE.UI and FE.UI.panel and FE.UI.panel:IsVisible() then pcall(FE.UI.Refresh, FE.UI) end
    end)
end

-- Gruppensuche oeffnen: nur LFGForever (Blizzards Fenster darf ein Addon nicht oeffnen, siehe oben)
function GG.OpenLFG()
    if type(_G.LFGForever_ToggleWindow) == "function" then
        if not (_G.LFGForeverFrame and _G.LFGForeverFrame:IsShown()) then pcall(_G.LFGForever_ToggleWindow) end
        return
    end
    ns.Print("Öffne die Gruppensuche mit I – rechts daneben steht dann die Gildenliste.")
end

local function Names(list, max)
    local out = {}
    for i = 1, math.min(#list, max) do
        local r = GG.Get(list[i])
        local w = r and r.what and r.what ~= "" and (" (" .. r.what .. ")") or ""
        out[#out + 1] = list[i] .. w
    end
    if #list > max then out[#out + 1] = "+" .. (#list - max) end
    return table.concat(out, ", ")
end

-- Hinweis in der Cockpit-Uebersicht (nur wenn etwas los ist)
function GG.CockpitRow()
    if not (GG.On() and InGuild()) then return nil end
    local form, seek, run = GG.List()
    if #form + #seek + #run == 0 then return nil end
    local r = { cat = "Gilde", state = "info", fn = GG.OpenLFG }
    if #form > 0 then
        local top = GG.Get(form[1])
        local fit = GG.Fits(top)
        r.prio, r.state = fit and 140 or 120, fit and "ok" or "info"
        r.title = #form == 1 and (form[1] .. " bildet eine Gruppe") or (#form .. " Gruppen bilden sich in der Gilde")
        if fit then r.title = r.title .. " – du passt als " .. fit end
        r.detail = Names(form, 2) .. (#seek > 0 and ("  ·  sucht: " .. Names(seek, 2)) or "")
    elseif #seek > 0 then
        r.prio = 110
        r.title = #seek == 1 and (seek[1] .. " sucht eine Gruppe") or (#seek .. " Gildies suchen eine Gruppe")
        r.detail = Names(seek, 3) .. (#run > 0 and ("  ·  in Gruppe: " .. Names(run, 2)) or "")
    else
        r.prio = 35
        r.title = #run == 1 and (run[1] .. " ist in einer Gruppe") or (#run .. " Gildies sind in Gruppen")
        r.detail = Names(run, 3)
    end
    return r
end
ns.CockpitRow(function() return GG.CockpitRow() end)

-- Text fuer die Features-Karte
function GG.StatusText()
    local H = ns.T.HEX
    if not GG.On() then return H.dim .. "Aus|r" end
    if not InGuild() then return H.dim .. "An – du bist in keiner Gilde|r" end
    local form, seek, run = GG.List()
    local now = (#form + #seek + #run == 0) and "gerade nichts los"
        or string.format("%d bilden sich, %d suchen, %d in Gruppe", #form, #seek, #run)
    return string.format("%sAn|r%s – %s · %d online|r", H.ok, H.dim, now, GG.OnlineCount())
end

-- /crap gildies
function GG.Slash()
    if not GG.On() then ns.Print("Aus – einschalten unter Cockpit › Features › Gilde.") return end
    local form, seek, run = GG.List()
    if #form + #seek + #run == 0 then ns.Print("Gerade bildet sich keine Gruppe, keiner sucht und keiner ist in einer Gruppe (soweit CBAS es weiß).") return end
    for _, l in ipairs({ form, seek, run }) do
        for _, k in ipairs(l) do
            local r = GG.Get(k)
            local fit = GG.Fits(r)
            ns.Print(NameLink(k) .. " – " .. (GG.Text(r, true) or "") .. (fit and (" |cff55dc78(du passt als " .. fit .. ")|r") or ""))
        end
    end
end

function GG.SetEnabled(v)
    if v then Set().guildLFG = nil else Set().guildLFG = false end
    if v then
        if ns.GuildPlus and ns.GuildPlus.RequestRoster then pcall(ns.GuildPlus.RequestRoster) end
        GG.ScanSoon()
        GG.StatusChanged()
    else
        GG.data = {}
    end
    GG.Changed()
end

function GG.SetShare(v)
    if v then Set().guildLFGShare = nil else Set().guildLFGShare = false end
    if v then GG.SendStatus(true)
    elseif lastActive and C_ChatInfo and C_ChatInfo.SendAddonMessage and InGuild() then
        -- Teilen aus: einmal "nichts los" senden, damit niemand einen alten Stand behaelt
        pcall(C_ChatInfo.SendAddonMessage, PREFIX, "S1:0:0:0:", "GUILD")
        lastActive, lastMsg = false, nil
    end
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE", "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE",
    "LFG_LIST_ACTIVE_ENTRY_UPDATE", "PLAYER_ENTERING_WORLD", "LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_SEARCH_RESULT_UPDATED",
    "CHAT_MSG_CHANNEL", "CHAT_MSG_GUILD" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ns.TimeFrame(ev, "Gildies")
local tick = 0
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
    if ns.Off(event) then return end
    if event == "PLAYER_LOGIN" then
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
            pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
            pcall(C_ChatInfo.RegisterAddonMessagePrefix, DBM_PREFIX)       -- DBM mithoeren (nur lesen)
            pcall(C_ChatInfo.RegisterAddonMessagePrefix, OPENMAP_PREFIX)   -- OpenMap mithoeren (nur lesen)
        end
        ns.NewTicker("Gildies", 60, function()
            if not GG.On() then return end
            tick = tick + 1
            -- Zonen in der Gildenliste frisch halten: jede Minute bei offener Gruppensuche, sonst alle 3 Min.
            if (P.f and P.f:IsShown()) or tick % 3 == 0 then GG.RequestRoster() end
            pcall(GG.ScanParty)
            pcall(GG.ScanMap)
            pcall(GG.SendStatus)        -- CBAS-Zugabe: Bestaetigung alle 10 Min. (SendStatus prueft selbst)
            if GG.Sweep() then GG.Changed() end
        end)
        if GG.On() then ns.After("Gildies", 20, function() GG.RequestRoster(); pcall(GG.ScanRoster); pcall(GG.SendStatus) end) end
        return
    end
    if not GG.On() then return end
    if event == "CHAT_MSG_CHANNEL" or event == "CHAT_MSG_GUILD" then
        pcall(GG.OnChat, a1, a2, event)
    elseif event == "CHAT_MSG_ADDON" then
        local pre = Readable(a1)
        if pre == PREFIX then pcall(GG.OnAddonMsg, a2, a3, a4)
        elseif pre == DBM_PREFIX then pcall(GG.OnDBM, a2, a3, a4)
        elseif pre == OPENMAP_PREFIX then pcall(GG.OnOpenMap, a2, a3, a4) end
    elseif event == "GUILD_ROSTER_UPDATE" or event == "PLAYER_GUILD_UPDATE" then
        GG.ScanSoon()
    elseif event == "GROUP_ROSTER_UPDATE" or event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
        if event == "PLAYER_ENTERING_WORLD" then pcall(GG.LearnInstance) end
        if event ~= "LFG_LIST_ACTIVE_ENTRY_UPDATE" then ns.After("Gildies", 1, function() pcall(GG.ScanParty) end) end
        GG.StatusChanged()
    elseif event == "LFG_LIST_SEARCH_RESULTS_RECEIVED" then
        ns.After("Gildies", 0.5, function() pcall(GG.ScanResults) end)
    elseif event == "LFG_LIST_SEARCH_RESULT_UPDATED" then
        pcall(GG.OnResultUpdated, a1)
    end
end)
