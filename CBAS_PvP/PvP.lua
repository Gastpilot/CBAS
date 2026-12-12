-- CBAS - PvP: Weg zum hoechsten PvP-Titel (Hochkriegsfuerst / Grossmarschall, Rang 14)
-- WoW Forever: Ehre = Waehrung (Ausruestung), Rangpunkte = Fortschritt (kein Verfall, Saison-Reset).
-- Rangpunkte liest das Spiel selbst ueber C_MajorFactions (Fraktion 2800, wie Blizzards
-- PVPRankFrame.lua im Forever-Client). Fehlt die API, rechnet CBAS mit den Tabellen unten.
-- Jede Saisonwoche hebt eine Grenze (Rang/Punkte) an; Rang 14 geht fruehestens in Woche 10.
-- CBAS misst zusaetzlich jedes BG (Rangpunkte, Ehre, Dauer inkl. Wartezeit, Sieg) und zeigt,
-- welches BG dir die meisten Rangpunkte pro Stunde bringt. Nur lesen, nie selbst anmelden.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local S = ns.S
local PV = {}
ns.PvP = PV

PV.FACTION = 2800                -- PVP_RANK_POINTS_FACTION_ID (Blizzard, Camelot/PVPRankFrame.lua)
PV.HONOR = 1792                  -- Ehre (Constants.CurrencyConsts.HONOR_CURRENCY_ID)
PV.HONOR_CAP = 25000
PV.MAXRANK = 14
PV.WEEKS = 10
PV.WEEK = 7 * 86400
PV.START = (ns.Tracker and ns.Tracker.FOH_START) or time({ year = 2026, month = 11, day = 4, hour = 4 })
-- Rangpunkte gesamt je Rang (Datamining, Stand 12/2026) - nur Ersatz, wenn die API fehlt
PV.TOTAL = { [0] = 0, 750, 1650, 2700, 3900, 5250, 6750, 8400, 10200, 12150, 14250, 16600, 19100, 21750, 24750 }
-- hoechster erlaubter Rang je Saisonwoche (Woche 1..10)
PV.CAP = { 3, 5, 6, 7, 8, 9, 11, 12, 13, 14 }
-- unter Stufe 60: Rang-Grenze nach Stufe (Spielerberichte)
PV.LVL_CAP = { { 60, 14 }, { 50, 7 }, { 40, 5 }, { 10, 3 } }
PV.LEGACY_RANK = { [3] = true, [7] = true, [10] = true, [13] = true, [14] = true }
PV.UNLOCK = {
    "Fraktionswappenrock", "Insignien-Schmuckstück", "Fraktionsumhang", "Fraktionshalskette", "Kampftränke",
    "Elite-Wappenrock", "Schlachtstandarte", "Elite-Upgrade: Handgelenke + Taille", "Elite-Upgrade: Stiefel",
    "Elite-Upgrade: Handschuhe", "Schwarze Kriegsreittiere", "Elite-Upgrade: Beine + Schultern",
    "Elite-Upgrade: Brust + Kopf", "Waffenarsenal (epische Waffen)",
}
PV.TITLE = {
    Horde = { "Scout", "Grunt", "Sergeant", "Senior Sergeant", "First Sergeant", "Stone Guard", "Blood Guard",
        "Legionnaire", "Centurion", "Champion", "Lieutenant General", "General", "Warlord", "High Warlord" },
    Alliance = { "Private", "Corporal", "Sergeant", "Master Sergeant", "Sergeant Major", "Knight", "Knight-Lieutenant",
        "Knight-Captain", "Knight-Champion", "Lieutenant Commander", "Commander", "Marshal", "Field Marshal", "Grand Marshal" },
}
-- BG-Ruf (je 1 Legacy-Punkt bei Ehrfuerchtig). Darkspear Raiders hat keine bekannte ID -> Suche ueber den Namen.
PV.BGREP = {
    Horde = { { 889, "Kriegshymnenschlucht" }, { 510, "Arathibecken" }, { 729, "Alteractal" }, { "Darkspear Raiders", "Darkspear-Inseln" } },
    Alliance = { { 890, "Kriegshymnenschlucht" }, { 509, "Arathibecken" }, { 730, "Alteractal" }, { "Theramore Expeditionary Force", "Darkspear-Inseln" } },
}
PV.GAMES_MAX = 300
PV.GAMES_DAYS = 70

local function N(v) v = S(v); return type(v) == "number" and v or nil end

function PV.db()
    local d = ns.db.pvp or {}
    ns.db.pvp = d
    d.chars = d.chars or {}
    d.games = d.games or {}
    return d
end

function PV.Key()
    if ns.Chars and ns.Chars.Key then return ns.Chars.Key() end
    return S(UnitName("player")) or "?"
end

function PV.Faction()
    local ok, f = pcall(UnitFactionGroup, "player")
    f = ok and S(f) or nil
    return (f == "Alliance") and "Alliance" or "Horde"
end

-- Rangtitel in der Spielsprache (Blizzard-Texte PVP_RANK_<n>_<0 Horde|1 Allianz>), sonst Englisch
function PV.Title(rank, faction)
    rank = rank or 0
    if rank <= 0 then return (S(_G.PVP_RANK_0_NAME) or "Zivilist") end
    faction = faction or PV.Faction()
    local base = (Enum and Enum.PvPRanks and N(Enum.PvPRanks.Rank_1)) or 5
    local key = "PVP_RANK_" .. (base + rank - 1) .. "_" .. (faction == "Alliance" and 1 or 0)
    local txt
    if GetText then
        local ok, t = pcall(GetText, key, N(UnitSex and UnitSex("player")) or 2)
        if ok and type(t) == "string" and t ~= "" and t ~= key then txt = t end
    end
    txt = txt or S(_G[key])
    if type(txt) ~= "string" or txt == "" then txt = PV.TITLE[faction][rank] or ("Rang " .. rank) end
    return txt
end

-- Rangpunkte gesamt fuer einen Rang
function PV.TotalFor(rank)
    rank = math.max(0, math.min(PV.MAXRANK, rank or 0))
    local MF = C_MajorFactions
    if MF and MF.GetTotalReputationForRenownLevel then
        local ok, v = pcall(MF.GetTotalReputationForRenownLevel, PV.FACTION, rank)
        v = ok and N(v) or nil
        if v and (v > 0 or rank == 0) then return v end
    end
    return PV.TOTAL[rank] or 0
end

function PV.Week(now)
    return math.max(1, math.floor(((now or time()) - PV.START) / PV.WEEK) + 1)
end
function PV.WeekStart(w) return PV.START + (w - 1) * PV.WEEK end

-- hoechster Rang einer Saisonwoche (Spiel-Wert hat Vorrang)
function PV.CapRank(w, apiMax)
    if apiMax and apiMax > 0 and w == PV.Week() then return apiMax end
    return PV.CAP[math.min(w, PV.WEEKS)] or PV.MAXRANK
end

function PV.LevelCap()
    local lvl = N(UnitLevel and UnitLevel("player")) or 60
    for _, e in ipairs(PV.LVL_CAP) do if lvl >= e[1] then return e[2], lvl end end
    return 0, lvl
end

function PV.Honor()
    local CI = C_CurrencyInfo
    if CI and CI.GetCurrencyInfo then
        local ok, info = pcall(CI.GetCurrencyInfo, PV.HONOR)
        if ok and type(info) == "table" then
            local m = N(info.maxQuantity)
            return N(info.quantity) or 0, (m and m > 0) and m or PV.HONOR_CAP
        end
    end
    if GetHonorCurrency then
        local ok, v = pcall(GetHonorCurrency)
        if ok and N(v) then return N(v), PV.HONOR_CAP end
    end
    return nil, PV.HONOR_CAP
end

function PV.SeasonEnd()
    if C_SeasonInfo and C_SeasonInfo.GetTimeUntilCurrentPVPSeasonEnd then
        local ok, v = pcall(C_SeasonInfo.GetTimeUntilCurrentPVPSeasonEnd)
        v = ok and N(v) or nil
        if v and v > 0 then return v end
    end
end

-- Stand lesen. st.live = Werte kommen vom Spiel; sonst letzter gespeicherter Stand.
function PV.Read()
    local st = { faction = PV.Faction(), week = PV.Week() }
    local MF = C_MajorFactions
    if MF and MF.GetMajorFactionProgressionInfo then
        local ok, info = pcall(MF.GetMajorFactionProgressionInfo, PV.FACTION)
        if ok and type(info) == "table" and N(info.renownLevel) then
            st.live = true
            st.rank = N(info.renownLevel) or 0
            st.inRank = N(info.renownReputationEarned) or 0
            st.need = N(info.renownLevelThreshold) or 0
            st.apiWeekMax = N(info.currentWeekProgressiveMaxLevel)
            st.maxRank = N(info.maxLevel) or PV.MAXRANK
            st.total = PV.TotalFor(st.rank) + st.inRank
        end
    end
    local c = PV.db().chars[PV.Key()]
    if not st.live then
        if c and c.total then
            st.total, st.rank, st.stale = c.total, c.rank or 0, c.t
        else
            st.total, st.rank = 0, 0
        end
        st.inRank = st.total - PV.TotalFor(st.rank)
        st.need = PV.TotalFor(st.rank + 1) - PV.TotalFor(st.rank)
        st.maxRank = PV.MAXRANK
    end
    st.maxRank = math.max(1, math.min(PV.MAXRANK, st.maxRank or PV.MAXRANK))
    st.goal = PV.TotalFor(PV.MAXRANK)
    st.left = math.max(0, st.goal - st.total)
    -- Grenze dieser Woche (Saison und Stufe)
    st.capRank = PV.CapRank(st.week, st.apiWeekMax)
    st.lvlCap, st.level = PV.LevelCap()
    if st.lvlCap < st.capRank then st.capRank, st.byLevel = st.lvlCap, true end
    st.capPts = PV.TotalFor(st.capRank)
    st.toCap = math.max(0, st.capPts - st.total)
    st.capped = st.capRank > 0 and st.total >= st.capPts
    st.done = st.rank >= PV.MAXRANK or st.total >= st.goal
    st.honor, st.honorMax = PV.Honor()
    st.seasonEnd = PV.SeasonEnd()
    -- verdient diese Woche: letzter Stand einer frueheren Woche (oder erster Stand dieser Woche)
    if c and c.w then
        local prev
        for w = st.week - 1, 1, -1 do if c.w[w] then prev = c.w[w]; break end end
        if prev then st.weekGain = math.max(0, st.total - prev)
        elseif c.w0 and c.w0[st.week] then st.weekGain, st.weekGainPart = math.max(0, st.total - c.w0[st.week]), true end
    end
    return st
end

-- Stand merken (je Char, je Saisonwoche); nur mit echten Spielwerten
function PV.Save(st)
    st = st or PV.Read()
    if not st.live then return st end
    local d = PV.db()
    local key = PV.Key()
    local c = d.chars[key] or { w = {}, w0 = {} }
    c.w, c.w0 = c.w or {}, c.w0 or {}
    -- neue Saison (Punkte gesunken) -> Verlauf neu
    if c.total and st.total < c.total - 50 then c.w, c.w0 = {}, {} end
    c.total, c.rank, c.t, c.faction = st.total, st.rank, time(), st.faction
    c.w[st.week] = st.total
    if not c.w0[st.week] then c.w0[st.week] = st.total end
    for w in pairs(c.w) do if w < st.week - 12 or w > st.week then c.w[w] = nil end end
    for w in pairs(c.w0) do if w < st.week - 12 or w > st.week then c.w0[w] = nil end end
    d.chars[key] = c
    return st
end

-- Durchschnitt Rangpunkte je abgeschlossener Woche (nur Wochen mit bekanntem Vorwert)
function PV.Pace()
    local c = PV.db().chars[PV.Key()]
    if not (c and c.w) then return nil end
    local cur, sum, n = PV.Week(), 0, 0
    for w = 1, cur - 1 do
        local v = c.w[w]
        if v then
            local prev = 0
            if w > 1 then prev = nil; for k = w - 1, 1, -1 do if c.w[k] then prev = c.w[k]; break end end end
            if prev then sum, n = sum + math.max(0, v - prev), n + 1 end
        end
    end
    if n == 0 then return nil end
    return sum / n, n
end

-- In welcher Saisonwoche ist Rang 14 erreichbar?
-- earliest: wenn du ab jetzt jede Woche die Grenze holst; pace: bei deinem bisherigen Tempo
function PV.Forecast(st, pace)
    local res = {}
    if st.done then res.done = true; return res end
    -- fruehestens: die Woche, deren Grenze Rang 14 zulaesst (und nicht vor jetzt)
    res.earliest = math.max(st.week, PV.WEEKS)
    if st.lvlCap < PV.MAXRANK then res.needLevel = true end
    if pace and pace > 0 then
        local t, w = st.total, st.week
        local gainNow = st.weekGain or 0
        for _ = 1, 80 do
            local cap = PV.TotalFor(w >= PV.WEEKS and PV.MAXRANK or PV.CAP[w])
            local add = (w == st.week) and math.max(0, pace - gainNow) or pace
            t = math.min(cap, t + add)
            if t >= st.goal then break end
            w = w + 1
        end
        res.paceWeek = w
    end
    return res
end

function PV.Date(w)
    return date("%d.%m.", PV.WeekStart(w))
end

-- Naechste Belohnung (Spiel-Daten, sonst Tabelle)
function PV.NextReward(rank)
    local MF = C_MajorFactions
    for r = (rank or 0) + 1, PV.MAXRANK do
        if MF and MF.GetRenownRewardsForLevel then
            local ok, list = pcall(MF.GetRenownRewardsForLevel, PV.FACTION, r)
            if ok and type(list) == "table" and #list > 0 then
                local names, icon = {}, nil
                for _, info in ipairs(list) do
                    local t = type(info) == "table" and (S(info.name) or S(info.description)) or nil
                    if t then names[#names + 1] = t end
                    icon = icon or (type(info) == "table" and S(info.icon)) or nil
                end
                if #names > 0 then return r, table.concat(names, ", "), icon end
            end
        end
        if PV.UNLOCK[r] then return r, PV.UNLOCK[r] end
    end
end

---------------------------------------------------------------------------
-- Legacy-Punkte (12): Raenge 3/7/10/13/14, Field of Honor Woche 4/7/10, BG-Ruf Ehrfuerchtig (4)
---------------------------------------------------------------------------
local repCache = { t = -99 }
local function FactionByName(name)
    local CR = C_Reputation
    local n = CR and CR.GetNumFactions and N(CR.GetNumFactions()) or (GetNumFactions and N(GetNumFactions())) or 0
    for i = 1, math.min(n, 300) do
        local nm, reaction, id
        if CR and CR.GetFactionDataByIndex then
            local ok, d = pcall(CR.GetFactionDataByIndex, i)
            if ok and type(d) == "table" then nm, reaction, id = S(d.name), N(d.reaction), N(d.factionID) end
        elseif GetFactionInfo then
            local ok, a, _, c, _, _, _, _, _, _, _, _, _, fid = pcall(GetFactionInfo, i)
            if ok then nm, reaction, id = S(a), N(c), N(fid) end
        end
        if nm and (nm == name
            or (name:find("^Darkspear") and (nm:find("Darkspear") or nm:find("Dunkelspeer")) and not nm:lower():find("troll"))
            or (name:find("^Theramore") and nm:find("Theramore"))) then
            return id, reaction, nm
        end
    end
end
local function Standing(id)
    local CR = C_Reputation
    if CR and CR.GetFactionDataByID then
        local ok, d = pcall(CR.GetFactionDataByID, id)
        if ok and type(d) == "table" then return N(d.reaction), S(d.name) end
    end
    if GetFactionInfoByID then
        local ok, nm, _, st = pcall(GetFactionInfoByID, id)
        if ok then return N(st), S(nm) end
    end
end

-- { {name, reaction (8 = Ehrfuerchtig) or nil} x4 }
function PV.BGRep()
    local now = GetTime and GetTime() or 0
    if now - repCache.t < 10 and repCache.list then return repCache.list end
    local list = {}
    for _, e in ipairs(PV.BGREP[PV.Faction()]) do
        local reaction
        if type(e[1]) == "number" then reaction = Standing(e[1])
        else
            local _, r = FactionByName(e[1])
            reaction = r
        end
        list[#list + 1] = { map = e[2], reaction = reaction }
    end
    repCache.t, repCache.list = now, list
    return list
end

function PV.Legacy(st)
    local have, total, parts = 0, 12, {}
    local rk = 0
    for r in pairs(PV.LEGACY_RANK) do if st.rank >= r then rk = rk + 1 end end
    have = have + rk
    parts[#parts + 1] = { "Ränge 3/7/10/13/14", rk, 5 }
    local foh = 0
    local TR = ns.Tracker
    for _, w in ipairs({ 4, 7, 10 }) do
        local id = (TR and TR.FOH_FIRST or 96912) + w - 1
        local ok, done = pcall(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or function() return false end, id)
        if ok and S(done) then foh = foh + 1 end
    end
    have = have + foh
    parts[#parts + 1] = { "Field of Honor W4/7/10", foh, 3 }
    local rep = 0
    for _, e in ipairs(PV.BGRep()) do if e.reaction and e.reaction >= 8 then rep = rep + 1 end end
    have = have + rep
    parts[#parts + 1] = { "BG-Ruf Ehrfürchtig", rep, 4 }
    return have, total, parts
end

-- Feiertags-BG dieser Woche (mehr Ehre und Rangpunkte), falls das Spiel es verraet
function PV.HolidayBG()
    if not (GetNumBattlegroundTypes and GetBattlegroundInfo) then return nil end
    local ok, n = pcall(GetNumBattlegroundTypes)
    n = ok and N(n) or 0
    for i = 1, math.min(n, 12) do
        local ok2, name, _, isHoliday = pcall(GetBattlegroundInfo, i)
        if ok2 and S(isHoliday) and S(name) then return S(name) end
    end
end

---------------------------------------------------------------------------
-- BG-Protokoll: Rangpunkte, Ehre, Dauer, Wartezeit, Sieg je Spiel
---------------------------------------------------------------------------
PV.qStart = {}

function PV.CurGame() return PV.db().cur end

local function Honor0() local h = PV.Honor(); return h end

function PV.StartGame(map)
    local d = PV.db()
    if d.cur then return end
    local st = PV.Read()
    local q
    for _, t in pairs(PV.qStart) do q = math.min(q or t, t) end
    local now = time()
    d.cur = { c = PV.Key(), m = map or "?", t = now, q = q and math.max(0, now - q) or 0,
        rp0 = st.live and st.total or nil, h0 = Honor0(), cap0 = st.capPts }
    for k in pairs(PV.qStart) do PV.qStart[k] = nil end
end

function PV.FinishGame()
    local d = PV.db()
    local g = d.cur
    if not g then return end
    d.cur = nil
    local st = PV.Read()
    if st.live then PV.Save(st) end
    local now = time()
    local e = { c = g.c, m = g.m, t = g.t, d = math.max(0, now - g.t), q = g.q or 0, win = g.win }
    if g.rp0 and st.live then e.rp = math.max(0, st.total - g.rp0) end
    local h = Honor0()
    if g.h0 and h then e.h = math.max(0, h - g.h0) end
    -- an der Wochengrenze: Spiel zaehlt nicht fuer "RP pro Stunde"
    if g.cap0 and st.live and st.total >= g.cap0 then e.cap = true end
    if e.d < 60 then return end   -- nur kurz drin (z. B. /reload-Rest) -> nicht zaehlen
    table.insert(d.games, e)
    PV.TrimGames()
    if PV.Changed then PV.Changed() end
    return e
end

function PV.TrimGames()
    local d = PV.db()
    local cut = time() - PV.GAMES_DAYS * 86400
    for i = #d.games, 1, -1 do if (d.games[i].t or 0) < cut then table.remove(d.games, i) end end
    while #d.games > PV.GAMES_MAX do table.remove(d.games, 1) end
end

-- Kurzname fuer Karten (Spielnamen sind lang)
function PV.Short(m)
    m = m or "?"
    local L = m:lower()
    if L:find("warsong") or L:find("kriegshymnen") then return "Kriegshymnen" end
    if L:find("arathi") then return "Arathibecken" end
    if L:find("alterac") then return "Alteractal" end
    if L:find("darkspear") or L:find("dunkelspeer") then return "Darkspear-Inseln" end
    return m
end

-- Auswertung je Karte (nur dieser Char): n, win, rp, sec, rph (RP pro Stunde inkl. Wartezeit)
function PV.MapStats()
    local key, by, list = PV.Key(), {}, {}
    for _, g in ipairs(PV.db().games) do
        if g.c == key then
            local m = PV.Short(g.m)
            local s = by[m]
            if not s then s = { map = m, n = 0, win = 0, known = 0, rp = 0, sec = 0, rpN = 0, h = 0 }; by[m] = s; list[#list + 1] = s end
            s.n = s.n + 1
            if g.win ~= nil then s.known = s.known + 1; if g.win then s.win = s.win + 1 end end
            s.h = s.h + (g.h or 0)
            if g.rp and not g.cap then
                s.rp, s.rpN = s.rp + g.rp, s.rpN + 1
                s.sec = s.sec + (g.d or 0) + (g.q or 0)
            end
        end
    end
    for _, s in ipairs(list) do
        s.avg = s.rpN > 0 and s.rp / s.rpN or nil
        s.rph = (s.sec > 0 and s.rpN > 0) and s.rp / s.sec * 3600 or nil
        s.mins = s.rpN > 0 and s.sec / s.rpN / 60 or nil
    end
    table.sort(list, function(a, b)
        if (a.rph or -1) ~= (b.rph or -1) then return (a.rph or -1) > (b.rph or -1) end
        return a.n > b.n
    end)
    return list
end

function PV.Best()
    local list = PV.MapStats()
    for _, s in ipairs(list) do if s.rph and s.rpN >= 2 then return s end end
    return list[1] and list[1].rph and list[1] or nil
end

-- Dauer kurz
function PV.Dur(sec)
    if not sec then return "?" end
    if sec >= 86400 then
        local d, h = math.floor(sec / 86400), math.floor(sec % 86400 / 3600)
        return d .. " T." .. (h > 0 and (" " .. h .. " Std.") or "")
    end
    if sec >= 3600 then
        local h, m = math.floor(sec / 3600), math.floor(sec % 3600 / 60 + 0.5)
        return h .. " Std." .. (m > 0 and (" " .. m .. " Min.") or "")
    end
    return math.max(1, math.floor(sec / 60 + 0.5)) .. " Min."
end

function PV.Num(n)
    n = math.floor((n or 0) + 0.5)
    local s = tostring(math.abs(n))
    s = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
    return (n < 0 and "-" or "") .. s
end

-- Wie viele Spiele / wie lange bis zur Wochengrenze? (beste Karte)
function PV.ToCapPlan(st)
    if st.capped or st.toCap <= 0 then return nil end
    local b = PV.Best()
    if not (b and b.avg and b.avg > 0) then return nil end
    local games = math.ceil(st.toCap / b.avg)
    local sec = b.rph and b.rph > 0 and st.toCap / b.rph * 3600 or nil
    return games, sec, b
end

---------------------------------------------------------------------------
-- Lage-Zeile
---------------------------------------------------------------------------
function PV.HomeRow()
    if not ns.db then return nil end
    local st = PV.Read()
    if st.total <= 0 and (st.level or 0) < ns.MaxLevel() then return nil end
    local Hx = ns.T.HEX
    local r = { cat = "PvP", target = "pvp" }
    if st.done then
        r.prio, r.state = 8, "ok"
        r.title = PV.Title(PV.MAXRANK, st.faction) .. " erreicht"
        r.detail = "Rang 14 – alles drin. Ehre ausgeben, Legacy-Punkte prüfen."
        return r
    end
    if st.capped then
        r.prio, r.state = 12, "ok"
        r.title = "PvP-Wochengrenze erreicht"
        local nw = st.week + 1
        r.detail = "Rang " .. st.rank .. " · nächste Woche bis Rang " .. PV.CapRank(nw) .. Hx.dim .. " (ab " .. PV.Date(nw) .. ")|r"
        if st.byLevel then r.detail = "Rang " .. st.rank .. " · weiter erst mit höherer Stufe (Grenze nach Stufe)" end
        return r
    end
    r.prio, r.state = 60, "warn"
    r.title = "PvP: noch " .. PV.Num(st.toCap) .. " Rangpunkte bis zur Wochengrenze"
    local games, sec, b = PV.ToCapPlan(st)
    r.detail = "Rang " .. st.rank .. " › Grenze Rang " .. st.capRank
        .. (games and (Hx.dim .. "  ·  ≈ " .. games .. " Spiele " .. b.map .. (sec and (" (~" .. PV.Dur(sec) .. ")") or "") .. "|r") or "")
    return r
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "UPDATE_BATTLEFIELD_STATUS", "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED",
    "CURRENCY_DISPLAY_UPDATE", "PVP_MATCH_COMPLETE", "UPDATE_BATTLEFIELD_SCORE", "PLAYER_LOGOUT" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local saveQueued = false
local function QueueSave()
    if saveQueued then return end
    saveQueued = true
    ns.After("PvP", 2, function()
        saveQueued = false
        pcall(PV.Save)
        if PV.Changed then PV.Changed() end
    end)
end

function PV.CheckWinner()
    local g = PV.db().cur
    if not g or g.win ~= nil or not GetBattlefieldWinner then return end
    local ok, w = pcall(GetBattlefieldWinner)
    w = ok and N(w) or nil
    if w == 0 or w == 1 then
        g.win = (w == 0) == (PV.Faction() == "Horde")
    end
end

function PV.OnStatus()
    if not (GetMaxBattlefieldID and GetBattlefieldStatus) then return end
    local ok, n = pcall(GetMaxBattlefieldID)
    n = ok and N(n) or 0
    local active
    for i = 1, math.min(n, 6) do
        local ok2, status, map = pcall(GetBattlefieldStatus, i)
        status, map = ok2 and S(status) or nil, ok2 and S(map) or nil
        if status == "queued" or status == "confirm" then
            if not PV.qStart[i] then
                local waited = GetBattlefieldTimeWaited and N(select(2, pcall(GetBattlefieldTimeWaited, i))) or 0
                PV.qStart[i] = time() - math.floor((waited or 0) / 1000)
            end
        elseif status == "active" then
            active = map
        elseif PV.qStart[i] and status == "none" then
            PV.qStart[i] = nil
        end
    end
    if active and ns.InBG() then PV.StartGame(active) end
end

ns.TimeFrame(ev, "PvP")
ev:SetScript("OnEvent", function(_, event)
    if ns.Off(event) then return end
    if event == "UPDATE_BATTLEFIELD_STATUS" then
        PV.OnStatus()
    elseif event == "UPDATE_BATTLEFIELD_SCORE" or event == "PVP_MATCH_COMPLETE" then
        PV.CheckWinner()
    elseif event == "PLAYER_ENTERING_WORLD" then
        if ns.InBG() then
            PV.OnStatus()
        elseif PV.db().cur then
            -- BG verlassen: Rangpunkte kommen evtl. etwas spaeter an
            ns.After("PvP", 4, function() pcall(PV.FinishGame) end)
        end
        QueueSave()
    elseif event == "PLAYER_LOGOUT" then
        pcall(PV.Save)
    else
        QueueSave()
    end
end)
