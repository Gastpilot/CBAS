-- CBAS - Mara-Farm: Lernen aus deinen Runs
-- Je Bosskampf: Weg-Zeit, Kampfzeit, niedrigste HP, Tod, knapp (< 15 %), gezogene Adds, Ausruestung,
-- Beute (Haendlerwert + Geld), Luffa-Stapel. Daraus:
--  * Zwischenzeiten (Schnitt/Bestzeit) live im Overlay
--  * eigene Grenzen je Boss (Verband/Trank frueher, wenn es oft knapp wird; Luffa-Grenze nach Ergebnis)
--  * bestes Set je Boss, Beute je Boss, Tod-Protokoll
--  * "perfekte Runde": alle 4 Bosse, kein Tod, nichts knapp, keine Adds, Zeit hoechstens 15 % ueber Bestzeit
-- Speicher: CBASDB.mara.learn (je Boss die letzten 40 Kaempfe, 30 Tode, 100 Runs).
local ADDON = ...
local ns = _G.CBAS
local M = ns.Mara
local S = ns.S
local L = {}
M.Learn = L

L.KEEP, L.DEATHS, L.RUNS = 40, 30, 100
L.CLOSE = 15          -- HP-% darunter = knapp

local function now() return GetTime and GetTime() or 0 end
local function N(v) v = S(v); return type(v) == "number" and v or nil end

function L.db()
    local d = M.db()
    d.learn = d.learn or {}
    local l = d.learn
    l.f = l.f or {}           -- [bossId] = { Kaempfe }
    l.deaths = l.deaths or {}
    l.runs = l.runs or {}     -- Run-Zusammenfassungen
    l.perfect = l.perfect or 0
    l.streak = l.streak or 0
    return l
end

local R, F = nil, nil         -- laufender Run / laufender Bosskampf

function L.Value()
    return (N(GetMoney and GetMoney()) or 0) + M.BagValue()
end
local function Count(key)
    local it = M.ITEMS[key]
    local n = 0
    for _, id in ipairs(it.ids) do
        local c = (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id)) or (GetItemCount and GetItemCount(id))
        n = n + (N(c) or 0)
    end
    return n
end
function L.GearHash()
    local g = M.GearNow()
    return table.concat({ g[13] or 0, g[14] or 0, g[16] or 0, g[17] or 0 }, "-")
end
function L.GearText(hash)
    if not hash then return "?" end
    local parts = {}
    for sid in hash:gmatch("%d+") do
        local id = tonumber(sid)
        if id and id > 0 then
            local n = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id))
            parts[#parts + 1] = S(n) or ("#" .. id)
        end
    end
    return table.concat(parts, ", ")
end

---------------------------------------------------------------------------
-- Haken aus Mara.lua
---------------------------------------------------------------------------
function L.OnRunStart(cur)
    R = { cur = cur, t0 = now(), seg = now(), deaths = 0, close = 0, adds = 0, splits = {} }
    F = nil
end
local function EnsureRun()
    if not R then L.OnRunStart(M.Cur()) end
    return R
end

function L.OnPull(id)
    if not M.Set("learn") then return end
    EnsureRun()
    if F and F.id == id and not F.done then return end
    F = { id = id, t = now(), path = now() - R.seg, minHp = 100, gear = L.GearHash(), v0 = L.Value(),
        pot0 = Count("potion"), band0 = Count("bandage"), w = time() }
end

local lastLuffaCD, lastStacks = 0, 0
function L.Sample(st)
    if not F or F.done then
        lastStacks = st.stacks or 0
        return
    end
    if st.hp and st.hp < F.minHp then F.minHp = st.hp end
    if st.inCombat and st.adds and st.adds > 0 then F.adds = true end
    -- Luffa benutzt: Abklingzeit springt von bereit auf laeuft
    local cd = st.cd and st.cd.luffa
    if cd and cd > 1 and (lastLuffaCD or 0) <= 0.5 then F.luffaAt = lastStacks end
    lastLuffaCD = cd or 0
    if st.stacks and st.stacks > (F.maxStacks or 0) then F.maxStacks = st.stacks end
    lastStacks = st.stacks or lastStacks
    F.lastSt = { hp = st.hp, stacks = st.stacks, cd = st.cd }
end

local function Store(f)
    local l = L.db()
    local list = l.f[f.id] or {}
    l.f[f.id] = list
    list[#list + 1] = { w = f.w, path = f.path and math.floor(f.path + 0.5), dur = f.dur and math.floor(f.dur + 0.5),
        min = math.floor(f.minHp + 0.5), died = f.died or nil, adds = f.adds or nil, gear = f.gear,
        v = f.v, luffa = f.luffaAt, stacks = f.maxStacks, pot = f.pot, band = f.band }
    while #list > L.KEEP do table.remove(list, 1) end
    return list[#list]
end

function L.OnKill(id)
    if not F or F.id ~= id or F.done then return end
    F.done = true
    F.dur = now() - F.t
    F.pot = math.max(0, F.pot0 - Count("potion"))
    F.band = math.max(0, F.band0 - Count("bandage"))
    local rec = Store(F)
    local f = F
    R = EnsureRun()
    R.splits[id] = { path = f.path, dur = f.dur }
    if f.minHp < L.CLOSE then R.close = R.close + 1 end
    if f.adds then R.adds = R.adds + 1 end
    R.seg = now()
    -- Beute: nach dem Pluendern (12 s) den Zuwachs messen
    local function loot() rec.v = math.max(0, L.Value() - f.v0) end
    if ns.After then ns.After("Mara", 12, loot) else loot() end
    F = nil
end

function L.OnFightEnd(id)
    -- Kampf vorbei ohne Kill (weggelaufen/Tod): nicht als Zeit werten
    if F and F.id == id and not F.done and not F.died then F = nil end
end

function L.OnDeath()
    local l = L.db()
    local st = M.Step()
    local e = { w = time(), step = st.id, boss = M.fight }
    if F and not F.done then
        F.died = true
        F.dur = now() - F.t
        e.stacks = F.maxStacks
        local s = F.lastSt
        if s and s.cd then
            local miss = {}
            for k, label in pairs({ band = "Verband", pot = "Trank", ls = "Letztes Gefecht", sw = "Schildwall", luffa = "Luffa" }) do
                if s.cd[k] and s.cd[k] > 0.5 then miss[#miss + 1] = label end
            end
            table.sort(miss)
            e.cds = #miss > 0 and table.concat(miss, ", ") or nil
            e.unused = {}
            for k, label in pairs({ pot = "Trank", ls = "Letztes Gefecht", sw = "Schildwall" }) do
                if s.cd[k] ~= nil and s.cd[k] <= 0.5 then e.unused[#e.unused + 1] = label end
            end
            table.sort(e.unused)
            e.unused = #e.unused > 0 and table.concat(e.unused, ", ") or nil
        end
        e.adds = F.adds
        Store(F)
        F = nil
    end
    e.why = L.DeathWhy(e)
    l.deaths[#l.deaths + 1] = e
    while #l.deaths > L.DEATHS do table.remove(l.deaths, 1) end
    if R then R.deaths = R.deaths + 1 end
end

-- verstaendlicher Grund + Tipp
function L.DeathWhy(e)
    if e.adds then return "Extra-Gegner gezogen. Weg langsamer laufen, Patrouillen abwarten." end
    if e.boss == 13596 and (e.stacks or 0) >= 10 then return "Blutung zu hoch (" .. e.stacks .. " Stapel). Luffa früher drücken." end
    if e.unused then return "Nicht benutzt: " .. e.unused .. ". Beim nächsten Mal früher drücken." end
    if e.boss == 12201 then return "Princess: früher raus + Verband, oder um den Felsen kiten." end
    if e.boss then return "Alles war auf Abklingzeit. Mehr HP/Verteidigung oder Elixiere." end
    return "Unterwegs gestorben: Patrouille oder Sturz?"
end

function L.OnRunEnd(cur)
    local l = L.db()
    local r = R or { deaths = 0, close = 0, adds = 0, splits = {} }
    local all = true
    for _, id in ipairs(M.ORDER) do if not (cur.k[id] and cur.k[id] >= 0) then all = false end end
    local best = L.BestRun()
    local sum = { w = cur.t, d = cur.d, deaths = r.deaths, close = r.close, adds = r.adds, all = all, splits = r.splits }
    sum.perfect = all and r.deaths == 0 and r.close == 0 and r.adds == 0 and (not best or (cur.d or 0) <= best * 1.15)
    cur.perfect = sum.perfect or nil
    if sum.perfect then l.perfect = l.perfect + 1; l.streak = l.streak + 1 else l.streak = 0 end
    l.best = l.best or 0
    if sum.perfect and l.streak > (l.bestStreak or 0) then l.bestStreak = l.streak end
    l.runs[#l.runs + 1] = sum
    while #l.runs > L.RUNS do table.remove(l.runs, 1) end
    R = nil
    F = nil
    return sum
end

---------------------------------------------------------------------------
-- Auswertung
---------------------------------------------------------------------------
function L.BestRun()
    local best
    for _, r in ipairs(L.db().runs) do
        if r.all and r.deaths == 0 and r.d and r.d > 120 and (not best or r.d < best) then best = r.d end
    end
    return best
end

function L.Stats(id)
    local list = L.db().f[id] or {}
    local s = { n = 0, deaths = 0, close = 0, adds = 0 }
    local sd, nd, sp, np, sv, nv = 0, 0, 0, 0, 0, 0
    local byGear = {}
    for _, f in ipairs(list) do
        s.n = s.n + 1
        if f.died then s.deaths = s.deaths + 1 end
        if not f.died and (f.min or 100) < L.CLOSE then s.close = s.close + 1 end
        if f.adds then s.adds = s.adds + 1 end
        if f.dur and not f.died then
            sd, nd = sd + f.dur, nd + 1
            if not s.best or f.dur < s.best then s.best = f.dur end
            local g = byGear[f.gear or "?"] or { n = 0, dur = 0, min = 0, died = 0 }
            g.n, g.dur, g.min = g.n + 1, g.dur + f.dur, g.min + (f.min or 0)
            byGear[f.gear or "?"] = g
        elseif f.died and f.gear then
            local g = byGear[f.gear] or { n = 0, dur = 0, min = 0, died = 0 }
            g.died = g.died + 1
            byGear[f.gear] = g
        end
        if f.path and f.path < 900 then
            sp, np = sp + f.path, np + 1
            if not s.bestPath or f.path < s.bestPath then s.bestPath = f.path end
        end
        if f.v then sv, nv = sv + f.v, nv + 1 end
    end
    s.avg = nd > 0 and sd / nd or nil
    s.avgPath = np > 0 and sp / np or nil
    s.value = nv > 0 and sv / nv or nil
    s.closeRate = s.n > 0 and (s.close + s.deaths) / s.n or 0
    -- bestes Set: mindestens 3 Kaempfe, Tode zaehlen schwer, dann schnell + viel Rest-HP
    local bestG, bestScore
    for hash, g in pairs(byGear) do
        if g.n >= 3 then
            local score = (g.dur / g.n) - (g.min / g.n) * 0.5 + g.died * 120
            if not bestScore or score < bestScore then bestG, bestScore = hash, score end
        end
    end
    if bestG then s.bestGear = bestG; s.bestGearN = byGear[bestG].n end
    s.gears = 0
    for _ in pairs(byGear) do s.gears = s.gears + 1 end
    return s
end

-- gelernte Grenze je Boss (nil = Einstellung gilt)
function L.Limit(key, boss)
    if not boss or not M.Set("learn") then return nil end
    local list = L.db().f[boss]
    if not list or #list < 3 then return nil end
    local base = M.db().set[key]
    if type(base) ~= "number" then return nil end
    local recent = {}
    for i = math.max(1, #list - 9), #list do recent[#recent + 1] = list[i] end
    if key == "band" or key == "pot" or key == "wall" then
        local bad, calm = 0, 0
        for _, f in ipairs(recent) do
            if f.died or (f.min or 100) < L.CLOSE then bad = bad + 1 end
            if not f.died and (f.min or 0) >= 50 then calm = calm + 1 end
        end
        if bad / #recent >= 0.3 then return math.min(base + 10, 80) end
        if #recent >= 5 and calm == #recent then return math.max(base - 5, 15) end
        return nil
    elseif key == "luffa" and boss == 13596 then
        local last3bad = false
        for i = math.max(1, #recent - 2), #recent do
            local f = recent[i]
            if f.died or (f.min or 100) < L.CLOSE then last3bad = true end
        end
        if last3bad then return math.max(5, base - 1) end
        local good = 0
        for _, f in ipairs(recent) do if f.luffa and f.luffa >= base and not f.died and (f.min or 0) >= 40 then good = good + 1 end end
        if good >= 4 then return math.min(9, base + 1) end
        return nil
    end
    return nil
end

function L.LimitText(boss)
    local out = {}
    for _, k in ipairs({ "band", "pot", "wall", "luffa" }) do
        local v = L.Limit(k, boss)
        local base = M.db().set[k]
        if v and v ~= base then
            local name = ({ band = "Verband", pot = "Trank", wall = "LG/SW", luffa = "Luffa" })[k]
            out[#out + 1] = name .. " " .. (k == "luffa" and (v .. " St.") or (v .. " %")) .. (v > base and " (früher)" or " (später)")
        end
    end
    return #out > 0 and table.concat(out, ", ") or nil
end

-- Zwischenzeit fuer das Overlay
function L.SplitText(st)
    if not M.Set("learn") then return nil end
    local step = st.step
    local id = st.boss or step.boss
    if not id or not R then return nil end
    local s = L.Stats(id)
    local t = now()
    if F and not F.done and F.id == id then
        local d = t - F.t
        local ref = s.best or s.avg
        local diff = ref and (d - ref)
        return "Kampf " .. M.Clock(d) .. (s.avg and ("  ·  Ø " .. M.Clock(s.avg)) or "") .. (s.best and ("  ·  Best " .. M.Clock(s.best)) or "")
            .. (diff and diff > 15 and ("  |cffffc738+" .. M.Clock(diff) .. "|r") or ""), diff
    end
    local d = t - R.seg
    return "Weg " .. M.Clock(d) .. (s.avgPath and ("  ·  Ø " .. M.Clock(s.avgPath)) or "") .. (s.bestPath and ("  ·  Best " .. M.Clock(s.bestPath)) or ""), s.bestPath and (d - s.bestPath)
end

-- Haupttipp aus allen Daten: wo verlierst du am meisten?
function L.Focus()
    local worst, worstScore
    for _, id in ipairs(M.ORDER) do
        local s = L.Stats(id)
        if s.n >= 3 then
            local score = s.closeRate * 300 + ((s.avg and s.best) and (s.avg - s.best) or 0)
            if not worstScore or score > worstScore then worst, worstScore = id, score end
        end
    end
    if not worst then return nil end
    local s = L.Stats(worst)
    local b = M.BOSS[worst].short
    if s.deaths > 0 or s.close > 0 then
        local lim = L.LimitText(worst)
        return b .. ": " .. (s.deaths + s.close) .. " von " .. s.n .. " Kämpfen tot oder knapp. Hier zuerst ansetzen"
            .. (lim and (" (CBAS warnt dort jetzt früher: " .. lim .. ").") or ": Tränke/Verbände früher, Abklingzeiten nicht aufsparen.")
    end
    if s.avg and s.best and s.avg - s.best > 20 then
        return b .. ": im Schnitt " .. M.Clock(s.avg - s.best) .. " langsamer als deine Bestzeit. Opener sauber, Debuffs halten, Rache nie liegen lassen."
    end
    return b .. " ist dein langsamster Boss. Läuft aber sauber."
end

function L.Reset()
    M.db().learn = nil
    R, F = nil, nil
end

-- Tod
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_DEAD")
ns.TimeFrame(ev, "Mara")
ev:SetScript("OnEvent", function(_, event)
    if ns.Off(event) or event ~= "PLAYER_DEAD" then return end
    if M.InMara() and M.Set("learn") then pcall(L.OnDeath) end
end)
