-- CBAS - Raid: Softres, Wuerfe, Beute, Consumables
-- * Softres.it: CSV-Export einfuegen (Raid-Seite > "CSV") -> wer hat was reserviert; Item-Tooltip zeigt die Reservierer
-- * Wuerfe: /roll-Ergebnisse (Systemnachricht) werden dem zuletzt angesagten Gegenstand zugeordnet
--   (Item-Link in Raidwarnung/Raid/Gruppe oder Bedarfswurf-Fenster). Bei Softres zaehlen nur Reservierer.
--   Doppelte Wuerfe und falscher Bereich werden markiert.
-- * Beute: wer hat was bekommen (Beute-Chat), mit Softres-Abgleich ("ging an Nicht-SR")
-- * Consumables: Buffs aller Raidmitglieder (Flaeschchen, Elixiere, Essen, Weltbuffs, Sonstiges),
--   bei Bereitschaftscheck, auf Knopfdruck und alle 60 s ausserhalb des Kampfes. Gespeichert je Raid.
-- Nur lesen und anzeigen: nichts wird in den Chat geschrieben.
local ADDON = ...
local ns = _G.CBAS
local S = ns.S
local R = {}
ns.Raid = R

R.MAX_RAIDS, R.MAX_LISTS, R.MAX_SESS, R.MAX_LOOT = 30, 10, 150, 200
R.ROLL_WINDOW = 90        -- Sekunden nach der Ansage, in denen Wuerfe zum Gegenstand zaehlen

local function pk(ok, ...) if ok then return ... end end
local function P(f, ...) if f then return pk(pcall(f, ...)) end end
local function N(v) v = S(v); return type(v) == "number" and v or nil end
local function now() return GetTime and GetTime() or 0 end

---------------------------------------------------------------------------
-- Speicher
---------------------------------------------------------------------------
R.DEFAULTS = { rollPopup = true, tooltip = true, autoScan = true, minQuality = 3, gargulSR = true }
function R.db()
    local d = ns.db.raid or {}
    ns.db.raid = d
    d.set = d.set or {}
    for k, v in pairs(R.DEFAULTS) do if d.set[k] == nil then d.set[k] = v end end
    d.lists = d.lists or {}       -- Softres-Listen
    d.raids = d.raids or {}       -- Raid-Abende
    return d
end
function R.Set(k) return R.db().set[k] end

---------------------------------------------------------------------------
-- Namen
---------------------------------------------------------------------------
-- "Vorname Nachname" kleingeschrieben ohne Farbcodes -> Vergleichsschluessel
function R.Key(name)
    name = S(name)
    if type(name) ~= "string" then return nil end
    name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
    name = name:gsub("%-", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return name:lower()
end
-- nur der Vorname (Softres oder der Chat zeigen manchmal nur den)
local function First(key) return key and key:match("^(%S+)") end
-- gleicher Spieler? exakt, oder Vorname gleich und eine Seite kennt nur den Vornamen
local function Same(a, b)
    if not a or not b then return false end
    if a == b then return true end
    return First(a) == First(b) and (not a:find(" ", 1, true) or not b:find(" ", 1, true))
end
R.Same = Same

function R.UnitFull(unit)
    local n, r = P(UnitName, unit)
    n, r = S(n), S(r)
    if not n then return nil end
    if ns.FullName then return ns.FullName(n, r) end
    return r and r ~= "" and (n .. " " .. r) or n
end

-- Raidmitglieder: { key = { name, class, unit } }
function R.Roster()
    local out = {}
    local units = {}
    if IsInRaid and S(IsInRaid()) then
        for i = 1, 40 do units[#units + 1] = "raid" .. i end
    else
        units[1] = "player"
        for i = 1, 4 do units[#units + 1] = "party" .. i end
    end
    for _, u in ipairs(units) do
        if S(P(UnitExists, u)) then
            local full = R.UnitFull(u)
            local key = R.Key(full)
            if key then
                local _, cls = P(UnitClass, u)
                out[key] = { name = full, class = S(cls), unit = u }
            end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Softres.it CSV
-- Kopf: Item Name,Item ID,From,Raider Name,Raider Class,Raider Spec,Raider Note,Extra Reserves,Date
-- Itemnamen koennen Kommas enthalten -> Feld "Item ID" ist das erste reine Zahlenfeld.
---------------------------------------------------------------------------
local function SplitCSV(line)
    local out, cur, q = {}, {}, false
    local i = 1
    while i <= #line do
        local c = line:sub(i, i)
        if q then
            if c == '"' and line:sub(i + 1, i + 1) == '"' then cur[#cur + 1] = '"'; i = i + 1
            elseif c == '"' then q = false
            else cur[#cur + 1] = c end
        elseif c == '"' then q = true
        elseif c == "," then out[#out + 1] = table.concat(cur); cur = {}
        else cur[#cur + 1] = c end
        i = i + 1
    end
    out[#out + 1] = table.concat(cur)
    return out
end
R.SplitCSV = SplitCSV

-- liefert Liste oder nil, Fehlertext
function R.ParseSoftres(text, title)
    if type(text) ~= "string" or text == "" then return nil, "Nichts eingefügt." end
    local list = { t = time(), title = title, items = {}, players = {}, n = 0 }
    local rows = 0
    for raw in (text .. "\n"):gmatch("([^\r\n]*)\r?\n") do
        local line = raw:gsub("^%s+", ""):gsub("%s+$", "")
        if line ~= "" and not line:lower():find("^item name,") then
            local f = SplitCSV(line)
            local idPos
            for i = 2, #f do if f[i]:match("^%d+$") then idPos = i; break end end
            if idPos and #f >= idPos + 4 then
                local item = table.concat(f, ",", 1, idPos - 1)
                local id = tonumber(f[idPos])
                local from, name, class, spec = f[idPos + 1], f[idPos + 2], f[idPos + 3], f[idPos + 4]
                local last = #f
                local date = f[last]
                local extra = tonumber(f[last - 1]) or 0
                local note = (last - 2 >= idPos + 5) and table.concat(f, ",", idPos + 5, last - 2) or ""
                local key = R.Key(name)
                if id and key and key ~= "" then
                    rows = rows + 1
                    local it = list.items[id] or { name = item, from = from, by = {} }
                    list.items[id] = it
                    it.by[#it.by + 1] = key
                    local p = list.players[key] or { name = name, class = class, spec = spec, note = note, items = {}, plus = extra }
                    list.players[key] = p
                    p.items[#p.items + 1] = id
                    if extra > (p.plus or 0) then p.plus = extra end
                    if not list.date or date > list.date then list.date = date end
                end
            end
        end
    end
    if rows == 0 then return nil, "Keine Reservierungen erkannt. Auf softres.it bei deinem Raid auf „CSV“ klicken, alles kopieren und hier einfügen." end
    list.n = rows
    if not list.title then
        -- Titel aus den Bossen raten (erster Boss reicht als Erkennung)
        local boss
        for _, it in pairs(list.items) do if it.from and it.from ~= "Trash" then boss = it.from; break end end
        list.title = boss and ("Softres (" .. boss .. " …)") or "Softres"
    end
    return list
end

function R.ImportSoftres(text, title)
    local list, err = R.ParseSoftres(text, title)
    if not list then return nil, err end
    local d = R.db()
    table.insert(d.lists, 1, list)
    while #d.lists > R.MAX_LISTS do table.remove(d.lists) end
    d.active = 1
    R.srCache = nil
    return list
end

---------------------------------------------------------------------------
-- Softres aus Gargul (2.76.0). Gargul verteilt die softres.it-Liste im Raid: der Leiter/Plündermeister
-- importiert sie ("Gargul"-Knopf auf softres.it) und sendet sie, jeder Gargul-Nutzer fragt sie beim
-- Gruppenbeitritt an. Gargul speichert sie in GargulDB.SoftRes { MetaData{id, url, importedAt, updatedAt},
-- SoftReserves{ {name, class, note, plusOnes, Items{itemID...}} } } und loescht sie nach 10 Std. selbst.
-- CBAS liest nur (aendert nichts an Gargul) und uebernimmt die Liste als eigene, damit sie auch danach bleibt.
---------------------------------------------------------------------------
function R.GargulData()
    local G = _G.Gargul
    local sr = (type(G) == "table" and type(G.DB) == "table" and type(G.DB.SoftRes) == "table" and G.DB.SoftRes)
        or (type(_G.GargulDB) == "table" and type(_G.GargulDB.SoftRes) == "table" and _G.GargulDB.SoftRes)
    if not sr then return nil, (G or _G.GargulDB) and "leer" or "fehlt" end
    local meta = type(sr.MetaData) == "table" and sr.MetaData or {}
    local res = type(sr.SoftReserves) == "table" and sr.SoftReserves or nil
    if not res or next(res) == nil then return nil, "leer" end
    return sr, meta
end
function R.GargulSig(sr, meta)
    local n = 0
    for _, e in pairs(sr.SoftReserves) do n = n + #(type(e.Items) == "table" and e.Items or {}) end
    return table.concat({ tostring(meta.id or "?"), tostring(meta.updatedAt or 0), tostring(meta.importedAt or 0), n }, ":")
end
function R.FromGargul(sr, meta)
    local list = { t = tonumber(meta.importedAt) or time(), src = "gargul", gid = meta.id, url = meta.url,
        items = {}, players = {}, n = 0 }
    list.title = "Gargul" .. (meta.id and (" · softres.it/" .. tostring(meta.id)) or "")
    for _, e in pairs(sr.SoftReserves) do
        local name = type(e) == "table" and S(e.name)
        local key = R.Key(name)
        if key and key ~= "" then
            -- Gargul schreibt Namen klein -> fuer die Anzeige gross
            local shown = name:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end)
            local p = list.players[key] or { name = shown, class = type(e.class) == "string" and e.class:upper() or nil,
                spec = "", note = e.note or "", items = {}, plus = tonumber(e.plusOnes) or 0 }
            for _, id in pairs(type(e.Items) == "table" and e.Items or {}) do
                id = tonumber(id)
                if id and id > 0 then
                    list.players[key] = p
                    local it = list.items[id] or { by = {} }
                    list.items[id] = it
                    it.by[#it.by + 1] = key
                    p.items[#p.items + 1] = id
                    list.n = list.n + 1
                end
            end
        end
    end
    if list.n == 0 then return nil end
    return list
end
-- neue/geaenderte Gargul-Liste uebernehmen; true wenn etwas uebernommen wurde
function R.SyncGargul(force)
    if not R.Set("gargulSR") and not force then return false end
    local sr, meta = R.GargulData()
    R.gargulState = sr and "da" or meta
    if not sr then return false end
    local d = R.db()
    local sig = R.GargulSig(sr, meta)
    if sig == d.gargulSig and not force then return false end
    local list = R.FromGargul(sr, meta)
    if not list then return false end
    d.gargulSig = sig
    list.sig = sig
    -- gleiche softres-Liste aus Gargul ersetzen, sonst vorne einfuegen
    local at
    for i, l in ipairs(d.lists) do if l.src == "gargul" and l.gid == list.gid then at = i; break end end
    if at then table.remove(d.lists, at) end
    table.insert(d.lists, 1, list)
    while #d.lists > R.MAX_LISTS do table.remove(d.lists) end
    d.active = 1
    R.srCache = nil
    local np = 0
    for _ in pairs(list.players) do np = np + 1 end
    ns.Print("Raid: Softres aus Gargul übernommen – " .. list.n .. " Reservierungen von " .. np .. " Spielern"
        .. (list.gid and (" (softres.it/" .. tostring(list.gid) .. ")") or "") .. ".")
    if R.Refresh then pcall(R.Refresh) end
    return true
end

function R.SR()
    local d = R.db()
    return d.active and d.lists[d.active] or nil
end

-- Reservierer eines Gegenstands: Liste von { key, name, inRaid, plus }
function R.SRFor(itemID)
    local list = R.SR()
    itemID = tonumber(itemID)
    if not list or not itemID then return nil end
    local it = list.items[itemID]
    if not it then return nil end
    local roster = R.Roster()
    local out = {}
    for _, key in ipairs(it.by) do
        local p = list.players[key]
        local inRaid = roster[key] ~= nil
        if not inRaid then
            for rk in pairs(roster) do if Same(rk, key) then inRaid = true; break end end
        end
        out[#out + 1] = { key = key, name = p and p.name or key, inRaid = inRaid, plus = p and p.plus or 0, class = p and p.class }
    end
    return out, it
end

-- hat dieser Spieler den Gegenstand reserviert?
function R.HasSR(itemID, key)
    local list = R.SR()
    local it = list and list.items[tonumber(itemID) or 0]
    if not it or not key then return false end
    for _, k in ipairs(it.by) do if Same(k, key) then return true end end
    return false
end

-- Abgleich Softres <-> Raid
function R.SRCheck()
    local list = R.SR()
    if not list then return nil end
    local roster = R.Roster()
    local missing, noSR = {}, {}
    for key, p in pairs(list.players) do
        local found = roster[key]
        if not found then for rk in pairs(roster) do if Same(rk, key) then found = true; break end end end
        if not found then missing[#missing + 1] = p.name end
    end
    for key, m in pairs(roster) do
        local has = list.players[key]
        if not has then for pk2 in pairs(list.players) do if Same(pk2, key) then has = true; break end end end
        if not has then noSR[#noSR + 1] = m.name end
    end
    table.sort(missing); table.sort(noSR)
    return missing, noSR
end

---------------------------------------------------------------------------
-- Raid-Abend (Speicher je Raid)
---------------------------------------------------------------------------
function R.InRaidInstance()
    local _, typ = P(IsInInstance)
    return S(typ) == "raid"
end
function R.Place()
    local name = P(GetInstanceInfo)
    return S(name) or (GetRealZoneText and S(GetRealZoneText())) or "?"
end

-- aktueller Raid-Abend; neu, wenn letzter > 6 Std. alt oder andere Instanz
function R.Cur(create)
    local d = R.db()
    local r = d.raids[#d.raids]
    local inRaid = IsInRaid and S(IsInRaid())
    if not create then return r end
    local place = R.InRaidInstance() and R.Place() or nil
    if r and time() - (r.last or r.t) < 6 * 3600 and (not place or not r.zone or r.zone == place) then
        r.last = time()
        if place and not r.zone then r.zone = place end
        return r
    end
    if not inRaid and not place then return r end
    r = { t = time(), last = time(), zone = place, sess = {}, loot = {}, cons = {}, checks = 0 }
    d.raids[#d.raids + 1] = r
    while #d.raids > R.MAX_RAIDS do table.remove(d.raids, 1) end
    return r
end

---------------------------------------------------------------------------
-- Wuerfe
---------------------------------------------------------------------------
local function FmtToPattern(fmt)
    if type(fmt) ~= "string" then return nil end
    -- 2.81.1: auch "%" maskieren (vorher blieb "%1$s" stehen -> "invalid capture index" bei jeder Systemmeldung,
    -- deutsche /roll-Zeilen wurden nie erkannt)
    local pat = fmt:gsub("([%%%^%$%(%)%.%[%]%*%+%-%?])", "%%%1")
    pat = pat:gsub("%%%%s", "(.-)"):gsub("%%%%d", "(%%d+)")
    -- %1$s-Formen
    pat = pat:gsub("%%%%%d%%%$s", "(.-)"):gsub("%%%%%d%%%$d", "(%%d+)")
    return "^" .. pat .. "$"
end
R.FmtToPattern = FmtToPattern
local ROLL_PATS
local function RollPatterns()
    if ROLL_PATS then return ROLL_PATS end
    ROLL_PATS = {}
    local p = FmtToPattern(_G.RANDOM_ROLL_RESULT)
    if p then ROLL_PATS[#ROLL_PATS + 1] = p end
    ROLL_PATS[#ROLL_PATS + 1] = "^(.-) würfelt%. Ergebnis: (%d+) %((%d+)%-(%d+)%)$"
    ROLL_PATS[#ROLL_PATS + 1] = "^(.-) rolls (%d+) %((%d+)%-(%d+)%)$"
    return ROLL_PATS
end

function R.ParseRoll(msg)
    msg = S(msg)
    if type(msg) ~= "string" then return nil end
    for _, p in ipairs(RollPatterns()) do
        local ok, who, roll, lo, hi = pcall(string.match, msg, p)
        if ok and who and roll then return who, tonumber(roll), tonumber(lo), tonumber(hi) end
    end
end

-- Ansage eines Gegenstands -> neue Wurf-Runde
function R.Announce(link, by, source)
    link = S(link)
    if type(link) ~= "string" then return nil end
    local id = tonumber(link:match("|Hitem:(%d+)"))
    if not id then return nil end
    local raid = R.Cur(true)
    if not raid then return nil end
    local cur = R.sess
    if cur and cur.id == id and now() - cur.at < 20 then return cur end   -- gleiche Ansage doppelt
    local sr = R.SRFor(id)
    local s = { id = id, link = link:match("(|c%w+:?|Hitem:.-|h.-|h|r)") or link, t = time(), at = now(), by = by, src = source,
        rolls = {}, sr = sr and #sr or 0 }
    raid.sess[#raid.sess + 1] = s
    while #raid.sess > R.MAX_SESS do table.remove(raid.sess, 1) end
    R.sess = s
    if R.OnSession then pcall(R.OnSession, s) end
    return s
end

function R.OnRoll(msg)
    local who, roll, lo, hi = R.ParseRoll(msg)
    if not who then return nil end
    local raid = R.Cur(true)
    if not raid then return nil end
    local s = R.sess
    if not s or now() - s.at > R.ROLL_WINDOW then
        -- loser Wurf ohne Ansage: eigene Runde
        if not s or s.id ~= 0 or now() - s.at > R.ROLL_WINDOW then
            s = { id = 0, t = time(), at = now(), rolls = {}, sr = 0 }
            raid.sess[#raid.sess + 1] = s
            R.sess = s
        end
    end
    local key = R.Key(who:find(" ", 1, true) and who or (ns.FullName and ns.FullName(who) or who))
    local e = { key = key, name = who, roll = roll, lo = lo, hi = hi, t = time() }
    for _, o in ipairs(s.rolls) do if o.key == key then e.dup = true end end
    if lo ~= 1 or hi ~= 100 then e.range = true end
    if s.id ~= 0 and s.sr > 0 and not R.HasSR(s.id, key) then e.noSR = true end
    s.rolls[#s.rolls + 1] = e
    if R.OnSession then pcall(R.OnSession, s) end
    return e, s
end

-- Rangliste: gueltige zuerst (bei Softres nur Reservierer), hoechster Wurf oben
function R.Ranking(s)
    local list = {}
    for _, e in ipairs(s.rolls) do list[#list + 1] = e end
    local function valid(e) return not e.dup and not e.range and not e.noSR end
    table.sort(list, function(a, b)
        local va, vb = valid(a), valid(b)
        if va ~= vb then return va end
        if a.roll ~= b.roll then return a.roll > b.roll end
        return a.t < b.t
    end)
    local top = list[1] and valid(list[1]) and list[1] or nil
    local tie = top and list[2] and valid(list[2]) and list[2].roll == top.roll
    return list, top, tie
end

-- Reservierer, die noch nicht gewuerfelt haben
function R.Pending(s)
    if not s or s.id == 0 then return {} end
    local sr = R.SRFor(s.id) or {}
    local out = {}
    for _, p in ipairs(sr) do
        local rolled = false
        for _, e in ipairs(s.rolls) do if Same(e.key, p.key) then rolled = true end end
        if not rolled and p.inRaid then out[#out + 1] = p.name end
    end
    return out
end

---------------------------------------------------------------------------
-- Beute
---------------------------------------------------------------------------
local LOOT_PATS
local function LootPatterns()
    if LOOT_PATS then return LOOT_PATS end
    LOOT_PATS = {}
    for _, k in ipairs({ "LOOT_ITEM_MULTIPLE", "LOOT_ITEM" }) do
        local p = FmtToPattern(_G[k]); if p then LOOT_PATS[#LOOT_PATS + 1] = { p, false } end
    end
    for _, k in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF" }) do
        local p = FmtToPattern(_G[k]); if p then LOOT_PATS[#LOOT_PATS + 1] = { p, true } end
    end
    -- Ersatz, falls die Spieltexte fehlen (de/en)
    for _, p in ipairs({ "^(.-) receives loot: (.-)x?%d*%.$", "^(.-) bekommt Beute: (.-)x?%d*%.$", "^(.-) erhält Beute: (.-)x?%d*%.$" }) do
        LOOT_PATS[#LOOT_PATS + 1] = { p, false }
    end
    for _, p in ipairs({ "^You receive loot: (.-)x?%d*%.$", "^Ihr erhaltet Beute: (.-)x?%d*%.$", "^Ihr bekommt Beute: (.-)x?%d*%.$" }) do
        LOOT_PATS[#LOOT_PATS + 1] = { p, true }
    end
    return LOOT_PATS
end

local function Quality(link, id)
    local q = id and C_Item and C_Item.GetItemQualityByID and N(P(C_Item.GetItemQualityByID, id))
    if q then return q end
    -- Forever-Links: "|cnIQ4:|Hitem:..." (Qualitaet direkt im Code)
    local iq = link and tonumber(link:match("|cnIQ(%d):"))
    if iq then return iq end
    local col = link and link:match("|c(%x%x%x%x%x%x%x%x)")
    local map = { ff9d9d9d = 0, ffffffff = 1, ff1eff00 = 2, ff0070dd = 3, ffa335ee = 4, ffff8000 = 5 }
    return col and map[col:lower()] or 1
end

R.Quality = Quality
-- Beutezeile zerlegen: wer, Link, Item-ID, Qualitaet (oder nil)
function R.ParseLoot(msg)
    msg = S(msg)
    if type(msg) ~= "string" then return nil end
    local who, link
    if ns.Geier and ns.Geier.ParseLootMessage then
        local kind, player, l = ns.Geier.ParseLootMessage(msg)
        if kind == "got" then who, link = player, l end
    end
    if not link then
        for _, p in ipairs(LootPatterns()) do
            local ok, a, b = pcall(string.match, msg, p[1])
            if not ok then a, b = nil, nil end
            if a then
                if p[2] then who, link = ns.playerFull or R.UnitFull("player"), a else who, link = a, b end
                break
            end
        end
    end
    if not link or not who then return nil end
    link = link:match("(|c%w+:?|Hitem:.-|h.-|h|r)") or link
    local id = tonumber(link:match("|Hitem:(%d+)"))
    if not id then return nil end
    return who, link, id, Quality(link, id)
end

function R.OnLoot(msg)
    local who, link, id, q = R.ParseLoot(msg)
    if not who then return nil end
    if q < (R.Set("minQuality") or 3) then return nil end
    -- 2.81.0: nur im Raid (vorher landete Dungeon-Beute nach dem Raid-Abend noch 6 Std. im Raid)
    if not ((IsInRaid and S(IsInRaid())) or R.InRaidInstance()) then return nil end
    local raid = R.Cur(true)
    if not raid then return nil end
    local key = R.Key(who)
    local sr = R.SRFor(id)
    local e = { t = time(), id = id, link = link, key = key, name = S(who), q = q, sr = sr and #sr or 0 }
    if sr and #sr > 0 then
        e.srOk = R.HasSR(id, key)
        if not e.srOk then
            local names = {}
            for _, p in ipairs(sr) do if p.inRaid then names[#names + 1] = p.name end end
            e.srOthers = #names > 0 and table.concat(names, ", ") or nil
        end
    end
    -- Wurf dazu (letzte Runde fuer diesen Gegenstand)
    for i = #raid.sess, math.max(1, #raid.sess - 10), -1 do
        local s = raid.sess[i]
        if s.id == id then
            for _, r in ipairs(s.rolls) do if R.Same(r.key, key) then e.roll = r.roll; break end end
            s.winner = key
            break
        end
    end
    raid.loot[#raid.loot + 1] = e
    while #raid.loot > R.MAX_LOOT do table.remove(raid.loot, 1) end
    return e
end

---------------------------------------------------------------------------
-- Consumables
---------------------------------------------------------------------------
-- Weltbuffs (Classic-Zauber-IDs) + Namensteile; Kategorien ueber Namensteile (de/en)
R.WORLD_IDS = { [22888] = "Ony/Nef", [16609] = "Häuptling", [15366] = "Songflower", [22817] = "DM Fengus",
    [22818] = "DM Mol'dar", [22820] = "DM Slip'kik", [24425] = "Zandalar", [23768] = "DMF", [23766] = "DMF",
    [23738] = "DMF", [23737] = "DMF", [23735] = "DMF", [23736] = "DMF", [23767] = "DMF", [23769] = "DMF" }
-- Fläschchen-Buffs (Classic-Zauber-IDs): Titanen, Destillierte Weisheit, Höchste Macht, Chromatischer Widerstand,
-- Versteinerung. Die Buffs heissen oft OHNE "Fläschchen" (2.71.1: Caster-Fläschchen wurden nicht erkannt).
R.FLASK_IDS = { [17626] = true, [17627] = true, [17628] = true, [17629] = true, [17624] = true }
-- Elixier-Buffs, deren Name anders lautet als der Trank (Classic-Zauber-IDs): Mungo, Riesen, Überragende/Große
-- Verteidigung, Große Beweglichkeit, Große Intelligenz, Standhaftigkeit, Rohe Gewalt, Großes Trollblut, Magierblut,
-- Schattenmacht, Große Feuermacht, Frostmacht, Großes Arkanelixier, Weise
R.ELIXIR_IDS = { [17538] = true, [11405] = true, [11348] = true, [11349] = true, [11334] = true, [11396] = true,
    [3593] = true, [17537] = true, [24361] = true, [24363] = true, [11474] = true, [26276] = true, [21920] = true,
    [17539] = true, [17535] = true, [11390] = true, [11328] = true, [7844] = true, [11406] = true }
-- Sonstiges (Classic-Zauber-IDs): Zanza (Geist/Schnelligkeit/Schimmer), R.O.I.D.S./Skorpok/Lungensaft/Großhirnrinde/
-- Muskelmagen-Kaugummi, Jujus (Macht, Stärke, Raserei, List, Kälte, Glut), Winterfell-Feuerwasser, Gr. Steinschild,
-- Gr. Schutztränke (Feuer, Frost, Natur, Schatten, Arkan), Gordoks Grüner Grog, Rumsey Rum, Gesegnete Sonnenfrucht,
-- Geschenk von Arthas
R.OTHER_IDS = { [24382] = true, [24383] = true, [24417] = true, [10667] = true, [10669] = true, [10668] = true,
    [10692] = true, [10693] = true, [16323] = true, [16329] = true, [16322] = true, [16327] = true, [16325] = true,
    [16326] = true, [17038] = true, [17540] = true, [17543] = true, [17544] = true, [17546] = true, [17548] = true,
    [17549] = true, [22789] = true, [25804] = true, [18125] = true, [11371] = true }
-- 2.71.4: Namen kommen aus dem Spiel selbst (C_Spell.GetSpellName in der Client-Sprache) -> kein Tippfehler bei
-- deutschen Buff-Namen ("Oberste Macht" statt "Höchste Macht"), und es klappt auch, wenn die Aura-ID gesperrt ist.
R.byName = nil
local function SpellName(id)
    local n
    if C_Spell and C_Spell.GetSpellName then n = S(P(C_Spell.GetSpellName, id)) end
    if not n and GetSpellInfo then n = S(P(GetSpellInfo, id)) end
    return type(n) == "string" and n ~= "" and n or nil
end
function R.BuildNames()
    local map, n = {}, 0
    for _, set in ipairs({ { R.FLASK_IDS, "flask" }, { R.ELIXIR_IDS, "elixir" }, { R.OTHER_IDS, "other" }, { R.WORLD_IDS, "world" } }) do
        for id in pairs(set[1]) do
            local nm = SpellName(id)
            if nm and not map[nm:lower()] then map[nm:lower()] = set[2]; n = n + 1 end
        end
    end
    if n > 0 then R.byName = map end
    return n
end
R.CAT_WORDS = {
    { "flask", { "flask", "fläschchen", "distilled wisdom", "destillierte weisheit", "supreme power", "höchste macht", "oberste macht", "obersten macht",
        "chromatic resistance", "chromatischer widerstand", "petrification", "versteinerung" } },
    { "elixir", { "elixir", "elixier", "mungo", "mongoose", "riesen", "giants", "trollblut", "troll's blood", "mageblood", "magierblut",
        "arkanelixier", "feuermacht", "firepower", "frostmacht", "frost power", "schattenmacht", "shadow power", "grizzly", "wildheit", "ferocity",
        "große rüstung", "greater armor", "große beweglichkeit", "greater agility", "große intelligenz", "greater intellect",
        "gesundheit ii", "health ii", "manaregeneration", "mana regeneration", "große feuermacht", "greater firepower" } },
    { "food", { "well fed", "satt", "gesättigt" } },
    { "world", { "rallying cry", "schlachtruf des drachen", "warchief", "häuptling", "songflower", "liedblume", "fengus", "mol'dar",
        "slip'kik", "zandalar", "sayge", "darkmoon", "dunkelmond", "might of orgrimmar", "macht von orgrimmar", "might of stormwind" } },
    { "other", { "zanza", "juju", "scorpok", "skorpok", "rage of ages", "wut der zeitalter", "firewater", "feuerwasser",
        "rumsey", "gordok", "stoneshield", "steinschild", "protection", "schutz vor" } },
}
R.CAT_NAME = { flask = "Fläschchen", elixir = "Elixiere", food = "Essen", world = "Weltbuffs", other = "Sonstiges" }

-- 2.71.5: Ergebnis je Buff-Name merken (vorher bei jedem Buff ~250 Vergleiche -> Ruckler im Raid)
R.classCache = {}
local ClassifyRaw
function R.Classify(name, spellId)
    if spellId then
        if R.WORLD_IDS[spellId] then return "world" end
        if R.FLASK_IDS[spellId] then return "flask" end
        if R.ELIXIR_IDS[spellId] then return "elixir" end
        if R.OTHER_IDS[spellId] then return "other" end
    end
    if type(name) ~= "string" then return nil end
    local c = R.classCache[name]
    if c == nil then
        c = ClassifyRaw(name) or false
        R.classCache[name] = c
    end
    return c or nil
end
ClassifyRaw = function(name, spellId)
    if spellId and R.WORLD_IDS[spellId] then return "world" end
    if spellId and R.FLASK_IDS[spellId] then return "flask" end
    if spellId and R.ELIXIR_IDS[spellId] then return "elixir" end
    if spellId and R.OTHER_IDS[spellId] then return "other" end
    if type(name) ~= "string" then return nil end
    local l = name:lower()
    if not R.byName and (R.namesTried or -999) < now() - 30 then R.namesTried = now(); if R.BuildNames() > 0 then R.classCache = {} end end
    if R.byName and R.byName[l] then return R.byName[l] end
    -- Klassen-Basis kennt Forever-Fläschchen/Elixiere beim Namen
    for _, c in ipairs(R.CAT_WORDS) do
        for _, w in ipairs(c[2]) do if l:find(w, 1, true) then return c[1] end end
    end
    local TK = ns.Klassen and ns.Klassen.Cons
    if TK and TK.ITEMS then
        for _, it in pairs(TK.ITEMS) do
            local cat = (it.cat == "flask") and "flask" or "elixir"
            for _, nm in ipairs(it.de or {}) do if l == nm then return cat end end
            for _, nm in ipairs(it.en or {}) do if l == nm then return cat end end
        end
    end
    return nil
end

-- gespeicherte Eintraege mit der aktuellen Erkennung neu pruefen (z. B. "Arkane Brillanz" ist ein Buff, kein Elixier)
function R.Clean(t, cat)
    if type(t) ~= "table" then return t end
    local o = {}
    for _, n in ipairs(t) do
        local c = R.Classify(n)
        if c == cat or (c == nil and cat ~= "elixir" and cat ~= "flask") then o[#o + 1] = n end
    end
    return o
end

-- Kurzname fuer enge Spalten: "Großes Arkanelixier" -> "Gr. Arkan", "Elixier des Mungos" -> "Mungo"
function R.Short(name)
    if type(name) ~= "string" then return name end
    local n = name
    n = n:gsub("^Fläschchen der natürlichen ", "Nat. "):gsub("^Fläschchen der ", ""):gsub("^Fläschchen des ", "")
    n = n:gsub("^Flask of the ", ""):gsub("^Flask of ", ""):gsub("^Elixir of the ", ""):gsub("^Elixir of ", "")
    n = n:gsub("^Elixier des (.-)s$", "%1"):gsub("^Elixier der ", ""):gsub("^Elixier des ", ""):gsub("^Elixier von ", ""):gsub("^Elixier ", "")
    n = n:gsub("^Großes ", "Gr. "):gsub("^Großer ", "Gr. "):gsub("^Große ", "Gr. "):gsub("^Greater ", "Gr. ")
    n = n:gsub("elixier$", ""):gsub(" Elixir$", "")
    n = n:gsub("^Gr%. (%l)", function(c) return "Gr. " .. c:upper() end)
    if n == "" then return name end
    return n
end

-- Buffs einer Einheit: { flask = {..}, elixir = {..}, food = {..}, world = {..}, other = {..} } oder nil (gesperrt)
function R.ScanUnit(unit)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    local res = { flask = {}, elixir = {}, food = {}, world = {}, other = {} }
    for i = 1, 40 do
        local a = P(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
        if not a then break end
        local name = S(a.name)
        if a.name ~= nil and name == nil then return nil end   -- gesperrt
        local cat = R.Classify(name, N(a.spellId))
        if not cat and name then
            local u = R.unknown
            if not u then
                local d = ns.db.raid or R.db()
                d.unknownBuffs = d.unknownBuffs or {}
                u = d.unknownBuffs; R.unknown = u
                R.unknownN = 0
                for _ in pairs(u) do R.unknownN = R.unknownN + 1 end
            end
            if u[name] then u[name] = u[name] + 1
            elseif R.unknownN < 300 then u[name] = 1; R.unknownN = R.unknownN + 1 end
        end
        if cat then
            local label = (cat == "world" and R.WORLD_IDS[N(a.spellId) or 0]) or name
            local dup = false
            for _, x in ipairs(res[cat]) do if x == label then dup = true end end
            if not dup then res[cat][#res[cat] + 1] = label end
        end
    end
    return res
end

-- alle Mitglieder pruefen und speichern; liefert Anzahl geprueft, gesperrt
function R.ScanRaid(reason)
    local raid = R.Cur(true)
    if not raid then return 0, 0 end
    local roster = R.Roster()
    local n, locked = 0, 0
    for key, m in pairs(roster) do
        local inRange = true
        if m.unit ~= "player" and UnitIsVisible then inRange = S(P(UnitIsVisible, m.unit)) ~= false end
        if inRange and S(P(UnitIsConnected, m.unit)) ~= false then
            local res = R.ScanUnit(m.unit)
            if res then
                n = n + 1
                local c = raid.cons[key] or { name = m.name, class = m.class, n = 0, flask = 0, elixir = 0, food = 0, world = 0 }
                raid.cons[key] = c
                c.name, c.class = m.name, m.class or c.class
                c.n = c.n + 1
                for _, cat in ipairs({ "flask", "elixir", "food", "world" }) do
                    if #res[cat] > 0 then c[cat] = c[cat] + 1 end
                end
                c.last = { t = time(), flask = res.flask, elixir = res.elixir, food = res.food, world = res.world, other = res.other }
            else
                locked = locked + 1
            end
        end
    end
    raid.checks = (raid.checks or 0) + 1
    raid.lastCheck = time()
    raid.lastWhy = reason
    R.lastScan = now()
    return n, locked
end

-- Zeilen fuer die Anzeige: Fehlende zuerst
function R.ConsRows(raid)
    raid = raid or R.Cur()
    local out = {}
    if not raid then return out end
    for key, c in pairs(raid.cons) do
        local l = c.last or {}
        l = { flask = R.Clean(l.flask, "flask"), elixir = R.Clean(l.elixir, "elixir"), food = l.food }
        local miss = (#(l.flask or {}) == 0 and 1 or 0) + (#(l.elixir or {}) == 0 and 1 or 0) + (#(l.food or {}) == 0 and 1 or 0)
        out[#out + 1] = { key = key, c = c, miss = miss, score = c.n > 0 and ((c.flask + c.elixir + c.food) / (3 * c.n)) or 0 }
    end
    table.sort(out, function(a, b)
        if a.miss ~= b.miss then return a.miss > b.miss end
        return (a.c.name or "") < (b.c.name or "")
    end)
    return out
end

---------------------------------------------------------------------------
-- Item-Tooltip: Softres-Reservierer
---------------------------------------------------------------------------
function R.TooltipLines(itemID)
    local sr = R.SRFor(itemID)
    if not sr or #sr == 0 then return nil end
    local me = R.Key(R.UnitFull("player"))
    local names = {}
    local mine = false
    for _, p in ipairs(sr) do
        if Same(p.key, me) then mine = true end
        names[#names + 1] = (p.inRaid and "" or "|cff8f949f") .. p.name .. ((p.plus or 0) > 0 and (" +" .. p.plus) or "") .. (p.inRaid and "" or "|r")
    end
    local head = mine and "|cff55dd77Softres: DU hast reserviert|r" or ("|cffffc738Softres (" .. #sr .. ")|r")
    return { head, table.concat(names, ", ") }
end

local function OnItemTooltip(tt, data)
    if not R.Set("tooltip") or not R.SR() then return end
    local id = data and N(data.id)
    if not id and tt.GetItem then
        local _, link = tt:GetItem()
        link = S(link)
        id = link and tonumber(link:match("|Hitem:(%d+)"))
    end
    local lines = id and R.TooltipLines(id)
    if not lines then return end
    tt:AddLine(lines[1])
    tt:AddLine(lines[2], 0.85, 0.85, 0.88, true)
end
R.OnItemTooltip = OnItemTooltip

---------------------------------------------------------------------------
-- Cockpit-Zeile
---------------------------------------------------------------------------
function R.CockpitRow()
    local raid = R.Cur()
    local inRaid = IsInRaid and S(IsInRaid())
    if not inRaid and not (raid and time() - (raid.last or raid.t) < 3 * 3600) then return nil end
    local list = R.SR()
    local missing = list and select(1, R.SRCheck()) or nil
    local lowCons = 0
    if raid then for _, r in ipairs(R.ConsRows(raid)) do if r.miss >= 2 then lowCons = lowCons + 1 end end end
    return {
        prio = inRaid and 180 or 40, state = (lowCons > 0) and "warn" or "ok", cat = "Raid",
        title = "Raid: " .. ((raid and raid.zone) or R.Place()) .. (list and (" · Softres " .. list.n .. " Reservierungen") or " · keine Softres-Liste"),
        detail = (raid and (#raid.loot .. " Beute · " .. #raid.sess .. " Würfelrunden · " .. (raid.checks or 0) .. " Consumable-Checks") or "")
            .. (lowCons > 0 and (" · " .. lowCons .. " ohne Fläschchen/Elixier/Essen") or "")
            .. (missing and #missing > 0 and (" · " .. #missing .. " Reservierer fehlen") or ""),
        target = "raid",
    }
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ns.TimeFrame(ev, "Raid")
local CHATS = { CHAT_MSG_RAID_WARNING = "Raidwarnung", CHAT_MSG_RAID = "Raid", CHAT_MSG_RAID_LEADER = "Raidleiter",
    CHAT_MSG_PARTY = "Gruppe", CHAT_MSG_PARTY_LEADER = "Gruppe" }
R.lockedChat = 0
ev:SetScript("OnEvent", function(_, event, a1, a2)
    if ns.Off(event) then return end
    if event == "PLAYER_LOGIN" then
        R.db()
        for _, e in ipairs({ "CHAT_MSG_SYSTEM", "CHAT_MSG_LOOT", "START_LOOT_ROLL", "READY_CHECK", "GROUP_ROSTER_UPDATE",
            "PLAYER_ENTERING_WORLD", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_PARTY",
            "CHAT_MSG_PARTY_LEADER" }) do pcall(ev.RegisterEvent, ev, e) end
        if TooltipDataProcessor and Enum and Enum.TooltipDataType then
            ns.TooltipPostCall("Raid", Enum.TooltipDataType.Item, function(tt, data) if ns.off then return end pcall(OnItemTooltip, tt, data) end)
        end
        -- Gargul: eigenes Ereignis nutzen, wenn vorhanden; sonst/zusaetzlich alle 10 s in der Gruppe nachsehen (billig)
        local G = _G.Gargul
        if type(G) == "table" and type(G.Events) == "table" and G.Events.register then
            pcall(G.Events.register, G.Events, "CBASRaidSoftRes", "GL.SOFTRES_IMPORTED", function() ns.After("Raid", 0.5, function() pcall(R.SyncGargul) end) end)
        end
        ns.After("Raid", 5, function() pcall(R.SyncGargul) end)
        ns.NewTicker("Raid", 10, function()
            if ns.off or not (IsInGroup and S(IsInGroup())) then return end
            pcall(R.SyncGargul)
        end)
        -- alle 60 s ausserhalb des Kampfes Buffs pruefen (nur im Raid)
        ns.NewTicker("Raid", 60, function()
            if ns.off or not R.Set("autoScan") then return end
            if not (IsInRaid and S(IsInRaid())) then return end
            if S(P(InCombatLockdown)) then return end
            pcall(R.ScanRaid, "automatisch")
            if R.Refresh then pcall(R.Refresh) end
        end)
        return
    end
    if ns.InBG and ns.InBG() then return end
    if event == "CHAT_MSG_SYSTEM" then
        if a1 ~= nil and S(a1) == nil then R.lockedChat = R.lockedChat + 1; return end
        if not IsInGroup or not S(IsInGroup()) then return end
        R.OnRoll(a1)
    elseif CHATS[event] then
        local msg = S(a1)
        if a1 ~= nil and msg == nil then R.lockedChat = R.lockedChat + 1; return end
        if msg and msg:find("|Hitem:", 1, true) then
            -- nur Ansagen mit genau einem Gegenstand (Listen mit vielen Links sind keine Wurf-Ansage)
            local _, count = msg:gsub("|Hitem:", "")
            -- Gargul meldet Handel ("I received X from Y") – keine Wurf-Ansage
            local low = msg:lower()
            if low:find("i received", 1, true) or low:find("traded", 1, true) or low:find("erhalten von", 1, true) then count = 0 end
            if count == 1 then R.Announce(msg:match("(|c%w+:?|Hitem:.-|h.-|h|r)") or msg, S(a2), CHATS[event]) end
        end
    elseif event == "START_LOOT_ROLL" then
        local link = GetLootRollItemLink and S(P(GetLootRollItemLink, a1))
        if link then R.Announce(link, nil, "Würfelfenster") end
    elseif event == "CHAT_MSG_LOOT" then
        if a1 ~= nil and S(a1) == nil then R.lockedChat = R.lockedChat + 1; return end
        R.OnLoot(a1)
    elseif event == "READY_CHECK" then
        ns.After("Raid", 1, function() pcall(R.ScanRaid, "Bereitschaftscheck"); if R.Refresh then pcall(R.Refresh) end end)
    elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
        if (IsInRaid and S(IsInRaid())) or R.InRaidInstance() then R.Cur(true) end
    end
    if R.Refresh then pcall(R.Refresh) end
end)

---------------------------------------------------------------------------
-- Encounter-Hilfen (2.75.0, Spieler: "Raid-Sachen ins Raidmodul, geordnet nach Raid / Encountern in einem Reiter").
-- Jede Boss-Hilfe traegt sich hier ein; der Reiter "Encounter" zeigt sie nach Raid gruppiert.
-- R.AddEncounter{ raid, boss, icon, desc, items = { {key, name, desc} }, actions = { {label, fn} }, status = fn }
-- items schalten R.db().set[key] (Standard aus R.DEFAULTS).
---------------------------------------------------------------------------
R.ENC = R.ENC or {}
function R.AddEncounter(e)
    if type(e) ~= "table" or not e.raid or not e.boss then return end
    for i, x in ipairs(R.ENC) do if x.raid == e.raid and x.boss == e.boss then R.ENC[i] = e; return e end end
    R.ENC[#R.ENC + 1] = e
    return e
end
-- Raids in Reihenfolge des ersten Eintrags: { {name, list = {encounter...}} }
function R.EncRaids()
    local out, by = {}, {}
    for _, e in ipairs(R.ENC) do
        local r = by[e.raid]
        if not r then r = { name = e.raid, list = {} }; by[e.raid] = r; out[#out + 1] = r end
        r.list[#r.list + 1] = e
    end
    return out
end

ns.CockpitRow(function() return R.CockpitRow() end)
