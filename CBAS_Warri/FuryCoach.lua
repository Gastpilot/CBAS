-- CBAS - Warri: Fury-Coach (Logik)
-- 1. Live: naechste Taste nach der Prioritaet von Icy Veins (Forever, Nov. 2026):
--    Schlachtruf > Wirbelwind > Blutdurst > Hinrichten (unter 20 %) > Reckless Swings / Berserkerwut bei Wutmangel
--    > Ueberwaeltigen (nur Kampfhaltung, wenig Wut) > Heldenhafter Stoss ab 65 Wut.
-- 2. Aufzeichnung je Kampf (nur eigene Daten, das Kampflog ist in Forever gesperrt): Wut, Zeit am Wut-Anschlag,
--    Leerlauf von Blutdurst/Wirbelwind, Haltung, Schlachtruf/Schlaghagel, eigene Zauber.
-- 3. Nach dem Kampf: Blizzards Schadensmesser (C_DamageMeter, ausserhalb des Kampfes lesbar) -> eigene DPS,
--    Platz, bester anderer Krieger, Schaden je Faehigkeit. Daraus die Diagnose mit grob geschaetztem DPS-Verlust.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local S = ns.S
local FC = {}
TK.FC = FC

local function now() return GetTime and GetTime() or 0 end
local function P(f, ...)
    if type(f) ~= "function" then return nil end
    local r = { pcall(f, ...) }
    if not r[1] then return nil end
    return r[2], r[3], r[4], r[5], r[6]
end
local function N(v) v = S(v); return type(v) == "number" and v or nil end

---------------------------------------------------------------------------
-- Zauber (Classic-IDs Rang 1; Abfragen ueber den Namen -> alle Raenge, jede Sprache)
---------------------------------------------------------------------------
FC.SPELLS = {
    bt     = { id = 23881, cd = 6,   cost = 30, label = "Blutdurst" },
    ww     = { id = 1680,  cd = 10,  cost = 25, label = "Wirbelwind" },
    ex     = { id = 5308,  cost = 15, label = "Hinrichten" },
    hs     = { id = 78,    cost = 15, label = "Heldenhafter Stoß" },
    cleave = { id = 845,   cost = 20, label = "Spalten" },
    op     = { id = 7384,  cost = 5,  label = "Überwältigen" },
    ham    = { id = 1715,  cost = 10, label = "Kniesehne" },
    bs     = { id = 6673,  cost = 10, label = "Schlachtruf", aura = true },
    dw     = { id = 12328, cd = 180, cost = 10, label = "Todeswunsch", aura = true },
    reck   = { id = 1719,  cd = 1800, label = "Tollkühnheit" },
    br     = { id = 18499, cd = 30,  label = "Berserkerwut" },
    blood  = { id = 2687,  cd = 60,  label = "Blutrausch" },
    sunder = { id = 7386,  cost = 15, label = "Rüstung zerreißen" },
    rend   = { id = 772,   cost = 10, label = "Verwunden" },
    rs     = { words = { "reckless swing", "rücksichtslose" }, cd = 15, label = "Reckless Swings" },
}
FC.AURAS = {
    flurry = { id = 12966, words = { "flurry", "schlaghagel" }, label = "Schlaghagel" },
    enrage = { id = 12880, words = { "enrage", "wutanfall" }, label = "Wutanfall" },
}
-- Schaden je Faehigkeit aus dem Schadensmesser -> Gruppe
FC.GROUPS = {
    { key = "white", label = "Auto-Angriff", ids = { [6603] = true, [1] = true }, words = { "auto attack", "automatischer angriff", "nahkampf", "melee", "angriff" } },
    { key = "bt", label = "Blutdurst", ids = { [23881] = true, [23892] = true, [23893] = true, [23894] = true, [23888] = true, [23885] = true, [23880] = true }, words = { "bloodthirst", "blutdurst" } },
    { key = "ww", label = "Wirbelwind", ids = { [1680] = true }, words = { "whirlwind", "wirbelwind" } },
    { key = "hs", label = "Heldenh. Stoß", ids = { [78] = true, [284] = true, [285] = true, [1608] = true, [11564] = true, [11565] = true, [11566] = true, [11567] = true, [25286] = true }, words = { "heroic strike", "heldenhafter stoß" } },
    { key = "cleave", label = "Spalten", ids = { [845] = true, [7369] = true, [11608] = true, [11609] = true, [20569] = true }, words = { "cleave", "spalten" } },
    { key = "ex", label = "Hinrichten", ids = { [5308] = true, [20647] = true, [20658] = true, [20660] = true, [20661] = true, [20662] = true }, words = { "execute", "hinrichten" } },
    { key = "dwounds", label = "Tiefe Wunden", ids = { [12721] = true, [12162] = true, [12850] = true, [12868] = true }, words = { "deep wound", "tiefe wunde" } },
    { key = "op", label = "Überwältigen", ids = { [7384] = true, [7887] = true, [11584] = true, [11585] = true }, words = { "overpower", "überwältigen" } },
}
FC.STANCE = { battle = 1, def = 2, bers = 3 }

function FC.db()
    local t = TK.db()
    t.fury = t.fury or {}
    local d = t.fury
    if d.hud == nil then d.hud = true end
    if d.combatOnly == nil then d.combatOnly = false end
    if d.hsRage == nil then d.hsRage = 65 end
    if d.sunder == nil then d.sunder = false end
    if d.overpower == nil then d.overpower = false end
    return d
end
-- Kaempfe liegen nicht in den Einstellungen, sondern in CBASDB.furyFights (max. 40)
function FC.Fights()
    local l = ns.db.furyFights or {}
    ns.db.furyFights = l
    return l
end
FC.MAX_FIGHTS = 40
FC.MIN_DUR = 12

---------------------------------------------------------------------------
-- Zauber-Helfer
---------------------------------------------------------------------------
local nameCache, rsName = {}, nil
function FC.SpellName(key)
    local sp = FC.SPELLS[key]
    if not sp then return nil end
    if sp.id then
        if nameCache[sp.id] ~= nil then return nameCache[sp.id] or nil end
        local n = (C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, sp.id)) or (GetSpellInfo and P(GetSpellInfo, sp.id))
        n = S(n)
        nameCache[sp.id] = n or false
        return n
    end
    if key == "rs" then return rsName end
end

-- Reckless Swings ist neu in Forever (ID unbekannt): im Zauberbuch per Namensteil suchen
function FC.FindRecklessSwings()
    rsName = nil
    local words = FC.SPELLS.rs.words
    local function test(n)
        n = S(n)
        if type(n) ~= "string" then return false end
        local l = n:lower()
        for _, w in ipairs(words) do if l:find(w, 1, true) then rsName = n; return true end end
        return false
    end
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookSkillLineInfo and C_SpellBook.GetSpellBookItemName then
        local nl = N(P(C_SpellBook.GetNumSpellBookSkillLines)) or 0
        for i = 1, nl do
            local info = P(C_SpellBook.GetSpellBookSkillLineInfo, i)
            if type(info) == "table" then
                local off, cnt = N(info.itemIndexOffset) or 0, N(info.numSpellBookItems) or 0
                for j = off + 1, off + cnt do
                    if test(P(C_SpellBook.GetSpellBookItemName, j, 0)) then return rsName end
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        local nt = N(P(GetNumSpellTabs)) or 0
        for i = 1, nt do
            local _, _, off, cnt = P(GetSpellTabInfo, i)
            off, cnt = N(off) or 0, N(cnt) or 0
            for j = off + 1, off + cnt do
                if test(P(GetSpellBookItemName, j, "spell")) then return rsName end
            end
        end
    end
    return rsName
end

local known, knownT = {}, -99
function FC.Known(key)
    local t = now()
    if t - knownT > 15 then known = {}; knownT = t end
    if known[key] ~= nil then return known[key] end
    local sp = FC.SPELLS[key]
    local n = FC.SpellName(key)
    local k = false
    if n then
        if C_Spell and C_Spell.GetSpellInfo then k = P(C_Spell.GetSpellInfo, n) ~= nil end
        if not k and GetSpellInfo then k = P(GetSpellInfo, n) ~= nil end
    end
    if not k and sp and sp.id and IsPlayerSpell then k = S(P(IsPlayerSpell, sp.id)) and true or false end
    known[key] = k and true or false
    return known[key]
end
function FC.ResetKnown() known, knownT = {}, -99; nameCache = {}; FC.FindRecklessSwings() end

local lastCast = {}
FC.lastCast = lastCast
local function BaseCD(key)
    local sp = FC.SPELLS[key]
    if sp and sp.id and GetSpellBaseCooldown then
        local ms = N(P(GetSpellBaseCooldown, sp.id))
        if ms and ms > 0 then return ms / 1000 end
    end
    return sp and sp.cd
end
-- Rest-Abklingzeit in s (0 = bereit), nil = unbekannt
function FC.Cooldown(key)
    local n = FC.SpellName(key)
    if not n then return nil end
    if C_Spell and C_Spell.GetSpellCooldown then
        local cd = P(C_Spell.GetSpellCooldown, n)
        if type(cd) == "table" then
            local st, du = N(cd.startTime), N(cd.duration)
            if st and du then
                if du <= 1.6 then return 0 end
                return math.max(0, st + du - now())
            end
        end
    elseif GetSpellCooldown then
        local st, du = P(GetSpellCooldown, n)
        st, du = N(st), N(du)
        if st and du then
            if du <= 1.6 then return 0 end
            return math.max(0, st + du - now())
        end
    end
    local t = lastCast[key]
    local base = BaseCD(key)
    if base then return t and math.max(0, t + base - now()) or 0 end
    return nil
end
function FC.Usable(key)
    local n = FC.SpellName(key)
    if not n then return nil end
    local f = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
    local u = P(f, n)
    if u == nil then return nil end
    u = S(u)
    if u == nil then return nil end
    return u and true or false
end
function FC.Queued(key)
    local n = FC.SpellName(key)
    if not n then return nil end
    local f = (C_Spell and C_Spell.IsCurrentSpell) or IsCurrentSpell
    local v = P(f, n)
    if v == nil then return nil end
    return S(v) and true or false
end
function FC.Icon(key)
    local sp = FC.SPELLS[key]
    local t
    if sp and sp.id then
        t = (C_Spell and C_Spell.GetSpellTexture and P(C_Spell.GetSpellTexture, sp.id)) or (GetSpellTexture and P(GetSpellTexture, sp.id))
    elseif key == "rs" and rsName then
        t = (C_Spell and C_Spell.GetSpellTexture and P(C_Spell.GetSpellTexture, rsName)) or (GetSpellTexture and P(GetSpellTexture, rsName))
    end
    t = S(t)
    if type(t) ~= "number" and type(t) ~= "string" then t = "Interface\\Icons\\INV_Misc_QuestionMark" end
    return t
end

-- Spieler-Aura: true/false, nil = gesperrt/unbekannt
local function PlayerAura(name, words)
    if name and C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", name, "HELPFUL")
        if ok then
            if a == nil then
                if not words then return false end
            else
                return true
            end
        end
    end
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    local lname = name and name:lower()
    for i = 1, 40 do
        local a = P(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not a then break end
        local n = S(a.name)
        if n == nil then return nil end
        local l = n:lower()
        if lname and l == lname then return true end
        for _, w in ipairs(words or {}) do if l:find(w, 1, true) then return true end end
    end
    return false
end
function FC.Aura(key)
    local sp = FC.SPELLS[key]
    if sp then return PlayerAura(FC.SpellName(key), nil) end
    local a = FC.AURAS[key]
    if not a then return nil end
    local n = (C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, a.id)) or (GetSpellInfo and P(GetSpellInfo, a.id))
    return PlayerAura(S(n), a.words)
end

---------------------------------------------------------------------------
-- Live-Zustand und naechste Taste
---------------------------------------------------------------------------
local function ready(v) return v ~= nil and v <= 0.3 end

-- Werte (Angriffskraft, zwei Einhaender) hoechstens alle 5 s neu lesen
local statsC, statsT = nil, -99
function FC.CachedStats()
    local t = now()
    if not statsC or t - statsT > 5 then
        statsC = TK.FuryStats and TK.FuryStats() or nil
        statsT = t
    end
    return statsC
end
function FC.StatsDirty() statsC = nil end

function FC.Live()
    local L = { t = now() }
    L.rage = N(P(UnitPower, "player", 1))
    L.stance = N(P(GetShapeshiftForm))
    local hp, hpm = N(P(UnitHealth, "player")), N(P(UnitHealthMax, "player"))
    L.hp = (hp and hpm and hpm > 0) and (hp / hpm * 100) or nil
    L.combat = S(P(UnitAffectingCombat, "player")) and true or false
    L.target = (S(P(UnitExists, "target")) and S(P(UnitCanAttack, "player", "target")) and not S(P(UnitIsDead, "target"))) and true or false
    for _, k in ipairs({ "bt", "ww", "ex", "op", "br", "rs", "dw", "bs", "blood", "reck" }) do
        if FC.Known(k) then
            L["k_" .. k] = true
            L["c_" .. k] = FC.Cooldown(k)
            L["u_" .. k] = FC.Usable(k)
        end
    end
    L.hsQ = FC.Queued("hs") or FC.Queued("cleave")
    L.bsUp = FC.Aura("bs")
    L.exec = L.target and L.u_ex == true
    local st = FC.CachedStats()
    L.ap = st and st.ap
    L.dw = st and st.dw
    return L
end

-- liefert { key, text, why } (key = Zauber fuer das Symbol) oder nil
function FC.NextKey(L)
    if not L or not L.target then return nil end
    local d = FC.db()
    local rage = L.rage
    local function has(r) return rage == nil or rage >= r end
    local function rdy(k) return L["k_" .. k] and L["u_" .. k] ~= false and ready(L["c_" .. k]) end
    local soon = function(k, s) local c = L["c_" .. k]; return L["k_" .. k] and c ~= nil and c <= s end
    if L.k_bs and L.bsUp == false and has(10) then
        return { key = "bs", text = "Schlachtruf", why = "Fehlt: kostet dich rund 6 % Schaden." }
    end
    if L.stance and L.stance ~= FC.STANCE.bers and L.stance ~= FC.STANCE.battle then
        return { key = "br", text = "Berserkerhaltung", why = "In Verteidigungshaltung machst du deutlich weniger Schaden." }
    end
    if rdy("ww") and has(25) then return { key = "ww", text = "Wirbelwind", why = "Immer zuerst, sobald er bereit ist." } end
    if L.exec then
        if rdy("bt") and has(30) and (L.ap or 0) >= 2000 then return { key = "bt", text = "Blutdurst", why = "Über 2000 Angriffskraft schlägt Blutdurst auch unter 20 % Hinrichten." } end
        if soon("ww", 1.5) and rage and rage < 40 then return { key = "ww", text = "Wut sparen für Wirbelwind", why = "Wirbelwind kommt gleich, Hinrichten danach." } end
        return { key = "ex", text = "Hinrichten", why = "Ziel unter 20 %: Hinrichten nimmt die ganze Wut mit." }
    end
    if rdy("bt") and has(30) then return { key = "bt", text = "Blutdurst", why = "Auf Abklingzeit halten (alle 6 s)." } end
    if (soon("ww", 1.5) and not has(25)) or (soon("bt", 1.5) and not has(30)) then
        return { key = soon("ww", 1.5) and "ww" or "bt", text = "Wut sparen", why = "Wirbelwind/Blutdurst sind gleich wieder bereit." }
    end
    if rage and rage < 30 then
        if rdy("rs") and (L.hp or 100) > 50 then return { key = "rs", text = "Reckless Swings", why = "Wut knapp: nächste 4 Schläge +5 Wut (kostet Leben)." } end
        if rdy("br") then return { key = "br", text = "Berserkerwut", why = "Wut knapp (bringt Wut mit dem Talent)." } end
    end
    if d.overpower and rdy("op") and rage and rage < 25 then
        return { key = "op", text = (L.stance == FC.STANCE.battle) and "Überwältigen" or "Kampfhaltung > Überwältigen", why = "Ausweichen erkannt, wenig Wut: lohnt den Haltungswechsel." }
    end
    if rage and rage >= (d.hsRage or 65) then
        if L.hsQ then return { key = "hs", text = "HS ist eingereiht", why = "Gut so. Nicht zweimal drücken." } end
        return { key = "hs", text = "Heldenhafter Stoß", why = "Über " .. (d.hsRage or 65) .. " Wut: sonst verfällt Wut am Anschlag." }
    end
    return { key = "auto", text = "Wut sammeln", why = "Nichts Wichtiges bereit. Hinter dem Ziel bleiben." }
end

-- Warnungen fuer das Overlay: { text, lvl } (3 = rot, 2 = gelb, 1 = Hinweis)
function FC.Alerts(L)
    local out = {}
    if not L then return out end
    local function add(lvl, t) out[#out + 1] = { lvl = lvl, text = t } end
    if L.rage and L.rage >= 95 then add(3, "WUT AM ANSCHLAG: Heldenhafter Stoß!") end
    if L.combat and L.target and L.k_dw and ready(L.c_dw) and FC.cur and (now() - FC.cur.start) > 3 then add(1, "Todeswunsch bereit") end
    if L.k_bs and L.bsUp == false then add(2, "Schlachtruf fehlt") end
    if L.dw == false then add(2, "Keine zwei Einhänder") end
    return out
end

---------------------------------------------------------------------------
-- Aufzeichnung eines Kampfes
---------------------------------------------------------------------------
FC.cur = nil
local GRACE = 0.4

local function AuraWords(list)
    local names = TK.AuraNames and TK.AuraNames() or {}
    local res = {}
    for k, words in pairs(list) do
        res[k] = false
        for _, n in ipairs(names) do
            local l = n:lower()
            for _, w in ipairs(words) do if l:find(w, 1, true) then res[k] = true end end
        end
    end
    return res, #names > 0
end
FC.CONS = {
    flask = { "fläschchen", "flask" }, elixir = { "elixier", "elixir", "mungo", "riesen", "giants" },
    food = { "satt", "well fed" }, might = { "der macht", "of might" }, kings = { "könige", "kings" },
    wild = { "der wildnis", "of the wild" },
}
-- ausserhalb des Kampfes regelmaessig merken (im Kampf koennen Auren gesperrt sein)
FC.lastCons, FC.lastConsT = nil, 0
function FC.SnapCons()
    local r, ok = AuraWords(FC.CONS)
    if ok then FC.lastCons, FC.lastConsT = r, now() end
    return FC.lastCons
end

function FC.IsFury()
    if not TK.IsWarrior or not TK.IsWarrior() then return false end
    return TK.SpecRole and TK.SpecRole() == "fury"
end

function FC.Start()
    if FC.cur or not FC.IsFury() then return end
    local s = TK.FuryStats and TK.FuryStats() or {}
    local L = TK.TargetLevel and TK.TargetLevel(s) or 63
    local o = TK.Offense and TK.Offense(L, s.level or 60) or { miss = 8, dodge = 6.5 }
    local cons = FC.SnapCons()
    if (not cons or now() - FC.lastConsT > 120) then cons = nil end
    FC.cur = {
        start = now(), w = time and time() or 0,
        rageSum = 0, rageN = 0, capT = 0, highT = 0,
        idle = { bt = 0, ww = 0 }, since = {},
        stance = { bers = 0, battle = 0, other = 0 },
        up = { bs = 0, flurry = 0, enrage = 0 }, upN = { bs = 0, flurry = 0, enrage = 0 },
        execT = 0, sampT = 0,
        casts = {}, target = nil, boss = nil,
        gear = { hit = s.hit, exp = s.exp, crit = s.crit, ap = s.ap, dw = s.dw, missCap = o.miss, dodgeCap = o.dodge,
            mh = s.mhSpeed, oh = s.ohSpeed, fp = s.fp },
        cons = cons, dwKnown = FC.Known("dw"),
    }
    FC.NoteTarget()
    FC.sampler:Show()
end

function FC.NoteTarget()
    local c = FC.cur
    if not c then return end
    if not (S(P(UnitExists, "target")) and S(P(UnitCanAttack, "player", "target"))) then return end
    local n = S(P(UnitName, "target"))
    local cl = S(P(UnitClassification, "target"))
    local lv = N(P(UnitLevel, "target"))
    local boss = cl == "worldboss" or lv == -1
    if n and (not c.target or (boss and not c.boss)) then
        c.target = n
        if boss then c.boss = true end
    end
end

-- alle 0,1 s waehrend des Kampfes
function FC.Sample(dt)
    local c = FC.cur
    if not c then return end
    dt = math.min(dt or 0.1, 0.5)
    local L = FC.Live()
    FC.live = L
    c.sampT = c.sampT + dt
    if L.rage then
        c.rageSum = c.rageSum + L.rage * dt
        c.rageN = c.rageN + dt
        if L.rage >= 95 then c.capT = c.capT + dt end
        if L.rage >= (FC.db().hsRage or 65) and not L.hsQ then c.highT = c.highT + dt end
    end
    if L.stance == FC.STANCE.bers then c.stance.bers = c.stance.bers + dt
    elseif L.stance == FC.STANCE.battle then c.stance.battle = c.stance.battle + dt
    elseif L.stance then c.stance.other = c.stance.other + dt end
    if L.target then
        for _, k in ipairs({ "bt", "ww" }) do
            local sp = FC.SPELLS[k]
            local isReady = L["k_" .. k] and ready(L["c_" .. k]) and L["u_" .. k] ~= false and (L.rage == nil or L.rage >= sp.cost)
            if k == "bt" and L.exec and (L.ap or 0) < 2000 then isReady = false end
            if isReady then
                c.since[k] = c.since[k] or L.t
                if L.t - c.since[k] > GRACE then c.idle[k] = c.idle[k] + dt end
            else
                c.since[k] = nil
            end
        end
        if L.exec then c.execT = c.execT + dt end
    end
    for _, k in ipairs({ "bs", "flurry", "enrage" }) do
        local v = FC.Aura(k)
        if v ~= nil then
            c.upN[k] = c.upN[k] + dt
            if v then c.up[k] = c.up[k] + dt end
        end
    end
    if c.sampT % 2 < dt then FC.NoteTarget() end
end

function FC.OnCast(spellID)
    spellID = N(spellID)
    local n
    if spellID then n = S((C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, spellID)) or (GetSpellInfo and P(GetSpellInfo, spellID))) end
    for k, sp in pairs(FC.SPELLS) do
        local sn = FC.SpellName(k)
        if (sp.id and sp.id == spellID) or (n and sn and n == sn) then
            lastCast[k] = now()
            if FC.cur then FC.cur.casts[k] = (FC.cur.casts[k] or 0) + 1 end
        end
    end
end

function FC.OnEncounter(name)
    if FC.cur and type(name) == "string" and name ~= "" then FC.cur.target, FC.cur.boss = name, true end
end

function FC.Stop()
    local c = FC.cur
    FC.cur = nil
    if FC.sampler then FC.sampler:Hide() end
    if not c then return end
    local dur = now() - c.start
    if dur < FC.MIN_DUR then return end
    local f = {
        w = c.w, dur = dur, target = c.target or "?", boss = c.boss,
        rage = c.rageN > 0 and (c.rageSum / c.rageN) or nil, rageKnown = c.rageN / dur,
        capT = c.capT, highT = c.highT, idle = c.idle, execT = c.execT,
        bers = (c.sampT > 0) and (c.stance.bers / c.sampT) or nil, battle = (c.sampT > 0) and (c.stance.battle / c.sampT) or nil,
        stanceKnown = (c.sampT > 0) and ((c.stance.bers + c.stance.battle + c.stance.other) / c.sampT) or 0,
        casts = c.casts, gear = c.gear, cons = c.cons, dwKnown = c.dwKnown,
        up = {},
    }
    for k, v in pairs(c.up) do f.up[k] = (c.upN[k] or 0) > 1 and (v / c.upN[k]) or nil end
    local l = FC.Fights()
    l[#l + 1] = f
    while #l > FC.MAX_FIGHTS do table.remove(l, 1) end
    FC.sel = #l
    -- Schadensmesser erst nach dem Kampf (vorher gesperrt)
    FC.pending = f
    ns.After("Fury-Coach", 1.5, function() FC.ReadMeter(f, 1) end)
    if FC.OnFightDone then FC.OnFightDone(f) end
end

---------------------------------------------------------------------------
-- Blizzards Schadensmesser (C_DamageMeter, SecretWhenInCombat)
---------------------------------------------------------------------------
FC.DM_DAMAGE = 0
local function SpellLabel(id)
    local n = id and ((C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, id)) or (GetSpellInfo and P(GetSpellInfo, id)))
    return S(n)
end
function FC.GroupOf(id, name)
    local l = type(name) == "string" and name:lower() or nil
    for _, g in ipairs(FC.GROUPS) do
        if id and g.ids[id] then return g.key end
    end
    if l then
        for _, g in ipairs(FC.GROUPS) do
            for _, w in ipairs(g.words) do
                if l == w or (#w > 6 and l:find(w, 1, true)) then return g.key end
            end
        end
    end
    return "other"
end

local function LastSessionID()
    local DM = C_DamageMeter
    if not (DM and DM.GetAvailableCombatSessions) then return nil end
    local list = P(DM.GetAvailableCombatSessions)
    if type(list) ~= "table" then return nil end
    local best, bestDur
    for _, e in ipairs(list) do
        local id = type(e) == "table" and N(e.sessionID or e.id) or N(e)
        if id and (not best or id > best) then best = id; bestDur = type(e) == "table" and N(e.durationSeconds) or nil end
    end
    return best, bestDur
end

local function ReadSpells(sid, guid)
    local DM = C_DamageMeter
    local src
    if sid and DM.GetCombatSessionSourceFromID then src = P(DM.GetCombatSessionSourceFromID, sid, FC.DM_DAMAGE, guid) end
    if type(src) ~= "table" and DM.GetCombatSessionSourceFromType then src = P(DM.GetCombatSessionSourceFromType, 1, FC.DM_DAMAGE, guid) end
    if type(src) ~= "table" or type(src.combatSpells) ~= "table" then return nil end
    local out, total, locked = {}, 0, false
    for _, sp in ipairs(src.combatSpells) do
        local id, amt = N(sp.spellID), N(sp.totalAmount)
        if sp.totalAmount ~= nil and amt == nil then locked = true end
        if amt and amt > 0 then
            local name = SpellLabel(id)
            local g = FC.GroupOf(id, name)
            out[#out + 1] = { id = id, n = name, a = amt, g = g }
            total = total + amt
        end
    end
    if locked then return nil, true end
    table.sort(out, function(a, b) return a.a > b.a end)
    while #out > 14 do table.remove(out) end
    -- Felder merken (zum Lernen, was Forever liefert)
    local first = src.combatSpells[1]
    local fields
    if type(first) == "table" then fields = {}; for k in pairs(first) do fields[#fields + 1] = tostring(k) end; table.sort(fields) end
    return { list = out, total = total, fields = fields }
end

function FC.Groups(sp)
    local g = {}
    if not sp then return g end
    for _, e in ipairs(sp.list) do g[e.g] = (g[e.g] or 0) + e.a end
    return g
end

-- liest die zuletzt beendete Sitzung; versucht es bis zu 4x, solange Werte gesperrt sind
function FC.ReadMeter(f, try)
    local DM = C_DamageMeter
    if not DM then f.dm = { err = "Der Schadensmesser des Spiels fehlt (C_DamageMeter)." } return end
    if DM.IsDamageMeterAvailable then
        local ok = P(DM.IsDamageMeterAvailable)
        if S(ok) == false then f.dm = { err = "Schadensmesser des Spiels ist aus (Optionen > Kampf > Schadensanzeige)." } return end
    end
    local sid, sdur = LastSessionID()
    local sess
    if sid and DM.GetCombatSessionFromID then sess = P(DM.GetCombatSessionFromID, sid, FC.DM_DAMAGE) end
    if type(sess) ~= "table" and DM.GetCombatSessionFromType then sess = P(DM.GetCombatSessionFromType, 1, FC.DM_DAMAGE) end
    local function retry(why)
        if (try or 1) < 4 then ns.After("Fury-Coach", 3, function() FC.ReadMeter(f, (try or 1) + 1) end)
        else f.dm = { err = why } end
        if FC.OnFightDone then FC.OnFightDone(f) end
    end
    if type(sess) ~= "table" or type(sess.combatSources) ~= "table" then return retry("Keine Sitzung im Schadensmesser gefunden.") end
    local dur = N(sess.durationSeconds) or sdur or f.dur
    local srcs, me, locked = {}, nil, false
    for _, s in ipairs(sess.combatSources) do
        local amt = N(s.totalAmount)
        if s.totalAmount ~= nil and amt == nil then locked = true end
        local cls = S(s.classFilename)
        local isPet = S(s.isPet) or S(s.isMob)
        if amt and amt > 0 and not isPet then
            local e = { name = S(s.name) or "?", cls = cls, a = amt, dps = N(s.amountPerSecond) or (dur and dur > 0 and amt / dur) or 0,
                guid = S(s.sourceGUID), me = S(s.isLocalPlayer) and true or false }
            srcs[#srcs + 1] = e
            if e.me then me = e end
        end
    end
    if locked then return retry("Werte noch gesperrt (Kampf läuft noch?).") end
    if not me then return retry("Du stehst nicht im Schadensmesser.") end
    table.sort(srcs, function(a, b) return a.dps > b.dps end)
    local dm = { dur = dur, n = #srcs, sid = sid, me = { dps = me.dps, a = me.a } }
    local war, wRank = {}, 0
    for i, e in ipairs(srcs) do
        if e.me then dm.rank = i end
        if e.cls == "WARRIOR" then
            war[#war + 1] = { name = e.name, dps = e.dps, me = e.me }
            if e.me then wRank = #war end
            if not e.me and not dm.best then dm.best = { name = e.name, dps = e.dps, guid = e.guid } end
        end
    end
    dm.warriors, dm.wRank = war, wRank
    dm.top = srcs[1] and { name = srcs[1].name, dps = srcs[1].dps, cls = srcs[1].cls }
    if dm.best and dm.best.dps <= me.dps then dm.best.slower = true end
    -- ohne anderen Krieger: bester Nahkaempfer zum Vergleich
    if not dm.best then
        for _, e in ipairs(srcs) do
            if not e.me and (e.cls == "ROGUE" or e.cls == "PALADIN" or e.cls == "SHAMAN") and e.dps > me.dps then
                dm.best = { name = e.name, dps = e.dps, guid = e.guid, cls = e.cls, other = true }
                break
            end
        end
    end
    local spMe, lk = ReadSpells(sid, me.guid)
    if lk then return retry("Fähigkeiten noch gesperrt.") end
    dm.spells = spMe
    if dm.best and dm.best.guid then dm.best.spells = ReadSpells(sid, dm.best.guid) end
    if dm.best then dm.best.guid = nil end
    f.dm = dm
    FC.pending = nil
    if FC.OnFightDone then FC.OnFightDone(f) end
end

---------------------------------------------------------------------------
-- Diagnose: was hat am meisten gekostet? { key, title, text, loss (DPS, grob), lvl }
---------------------------------------------------------------------------
local function pct(v, d) return TK.Pct and TK.Pct(v, d) or (string.format("%." .. (d or 1) .. "f %%", v)) end
local function int(v) return tostring(math.floor((v or 0) + 0.5)) end
FC.int = int

function FC.Diagnose(f)
    local out = {}
    if not f then return out end
    local function add(e) out[#out + 1] = e end
    local dur = f.dur or 1
    local dm = f.dm
    local dps = dm and dm.me and dm.me.dps
    local g = dm and dm.spells and FC.Groups(dm.spells) or {}
    local casts = f.casts or {}
    local function avg(key) local c = casts[key] or 0; return (c > 0 and g[key]) and g[key] / c or nil end
    local gear = f.gear or {}

    if gear.dw == false then
        add({ key = "dw", lvl = 3, loss = dps and dps * 0.25, title = "Keine zwei Einhänder",
            text = "Fury lebt von zwei Waffen (mehr Schläge, mehr Wut, mehr Schlaghagel). Mit Schild oder Zweihand fehlt ein großer Teil." })
    end
    -- Treffer
    if gear.hit and gear.missCap and gear.hit < gear.missCap - 0.05 then
        local miss = gear.missCap - gear.hit
        add({ key = "hit", lvl = 3, loss = dps and dps * miss * 0.012, title = "Treffer-Cap fehlt: " .. pct(gear.hit) .. " von " .. pct(gear.missCap),
            text = "Jeder " .. pct(1, 0) .. " Treffer bis zum Cap ist der wertvollste Wert überhaupt: Blutdurst und Wirbelwind verfehlen sonst. Upgrades unter Warri › Fury-Ausrüstung." })
    end
    if gear.exp and gear.dodgeCap and gear.exp < gear.dodgeCap - 0.5 then
        local miss = gear.dodgeCap - gear.exp
        add({ key = "exp", lvl = 2, loss = dps and dps * miss * 0.008, title = "Waffenkunde: " .. pct(gear.exp) .. " von " .. pct(gear.dodgeCap),
            text = "Der Boss weicht dir aus. Waffenkunde (bzw. Waffenfertigkeit, Rasse) senkt das. Gleich nach dem Treffer-Cap." })
    end
    -- Blutdurst / Wirbelwind im Leerlauf
    for _, k in ipairs({ "bt", "ww" }) do
        local sp = FC.SPELLS[k]
        local idle = f.idle and f.idle[k] or 0
        if idle >= 3 then
            local lost = idle / (sp.cd or 6)
            local a = avg(k)
            local loss = a and (lost * a / dur) or nil
            local share = idle / dur
            add({ key = "idle_" .. k, lvl = share > 0.15 and 3 or 2, loss = loss,
                title = sp.label .. " " .. int(idle) .. " s lang bereit, aber nicht gedrückt",
                text = "Das sind etwa " .. int(lost) .. " " .. sp.label .. (a and (" à ~" .. int(a) .. " Schaden") or "") .. ". "
                    .. (k == "bt" and "Blutdurst alle 6 s ist dein Hauptschaden." or "Wirbelwind kommt vor Blutdurst.")
                    .. " Der Coach zeigt dir, wann." })
        end
    end
    -- Wut verschenkt
    if (f.capT or 0) >= 3 then
        local swings = f.capT / math.max(1.2, gear.mh or 2.6)
        local a = avg("hs")
        add({ key = "cap", lvl = f.capT / dur > 0.08 and 3 or 2, loss = a and swings * a * 0.4 / dur or (dps and dps * math.min(0.08, f.capT / dur * 0.25)),
            title = int(f.capT) .. " s mit voller Wut (ab 95)",
            text = "Volle Wut heißt: jede weitere Wut verfällt. Ab " .. (FC.db().hsRage or 65) .. " Wut Heldenhafter Stoß einreihen (bei mehreren Gegnern Spalten). Tipp: HS auf eine Taste neben Blutdurst legen." })
    elseif (f.highT or 0) >= 8 and (casts.hs or 0) < (f.highT / 4) then
        add({ key = "high", lvl = 1, loss = nil, title = int(f.highT) .. " s über " .. (FC.db().hsRage or 65) .. " Wut ohne Heldenhaften Stoß",
            text = "Noch nicht verschenkt, aber knapp davor. Bei viel Wut lohnt der HS fast immer." })
    end
    -- Haltung
    if f.bers and f.stanceKnown and f.stanceKnown > 0.5 and f.bers < 0.85 then
        local off = 1 - f.bers
        add({ key = "stance", lvl = 2, loss = dps and dps * 0.03 * off, title = "Nur " .. pct(f.bers * 100, 0) .. " in Berserkerhaltung",
            text = "Berserkerhaltung gibt +3 % Krit. Für Überwältigen kurz in Kampfhaltung ist ok, aber gleich zurück." })
    end
    -- Schlachtruf
    if f.up and f.up.bs and f.up.bs < 0.9 then
        add({ key = "bs", lvl = 2, loss = dps and dps * 0.06 * (1 - f.up.bs), title = "Schlachtruf nur " .. pct(f.up.bs * 100, 0) .. " aktiv",
            text = "Schlachtruf ist ein großer Angriffskraft-Buff. Vor dem Pull rufen und im Kampf erneuern, bevor er ausläuft." })
    end
    -- Todeswunsch
    if dur >= 40 and (casts.dw or 0) == 0 and f.dwKnown then
        add({ key = "dw_cd", lvl = 2, loss = dps and dps * 0.2 * 0.8 * math.min(1, 30 / dur), title = "Todeswunsch nicht benutzt",
            text = "+20 % körperlicher Schaden für 30 s, alle 3 Min. Bei Bossen spätestens zur Hinrichten-Phase zünden, mit Schmuck zusammen." })
    end
    -- Verbrauchsgueter
    if f.cons then
        local miss = {}
        if not f.cons.flask and not f.cons.elixir then miss[#miss + 1] = "Fläschchen/Elixier" end
        if not f.cons.food then miss[#miss + 1] = "Essen" end
        if #miss > 0 then
            add({ key = "cons", lvl = 1, loss = dps and dps * 0.03 * #miss, title = "Ohne " .. table.concat(miss, " und ") .. " gepullt",
                text = "Elixier der Riesen/Mungos, Satt-Essen (Stärke oder Beweglichkeit): billige Prozente. Liste unter Warri › Übersicht › Consumables." })
        end
    end
    -- Vergleich mit dem besten Krieger
    if dm and dm.best and dm.best.spells and dm.spells and not dm.best.slower and not dm.best.other then
        local gb = FC.Groups(dm.best.spells)
        local tm, tb = dm.spells.total, dm.best.spells.total
        if tm > 0 and tb > 0 then
            local function sh(gr, t, k) return (gr[k] or 0) / t * 100 end
            local hsMe, hsB = sh(g, tm, "hs") + sh(g, tm, "cleave"), sh(gb, tb, "hs") + sh(gb, tb, "cleave")
            if hsB - hsMe >= 6 then
                add({ key = "cmp_hs", lvl = 1, loss = nil, title = dm.best.name .. ": " .. pct(hsB, 0) .. " Schaden aus Heldenh. Stoß, du " .. pct(hsMe, 0),
                    text = "Er setzt seine Wut konsequent in Heldenhaften Stoß um. Das ist meist mehr Wut (Treffer, Waffen) und weniger verschenkte Wut." })
            end
            local wMe, wB = sh(g, tm, "white"), sh(gb, tb, "white")
            if wMe - wB >= 10 then
                add({ key = "cmp_white", lvl = 1, loss = nil, title = "Dein Schaden ist zu " .. pct(wMe, 0) .. " Auto-Angriff (" .. dm.best.name .. ": " .. pct(wB, 0) .. ")",
                    text = "Du nutzt deine Fähigkeiten zu wenig. Blutdurst und Wirbelwind auf Abklingzeit, Wut in Heldenhaften Stoß." })
            end
        end
    end
    table.sort(out, function(a, b)
        local la, lb = a.loss or -1, b.loss or -1
        if la ~= lb then return la > lb end
        return (a.lvl or 0) > (b.lvl or 0)
    end)
    return out
end

-- Kopfzeile: "412 DPS · Platz 9/38 · 3. von 5 Kriegern"
function FC.Verdict(f)
    local dm = f and f.dm
    if not dm or not dm.me then return nil end
    local t = int(dm.me.dps) .. " DPS"
    if dm.rank then t = t .. "  ·  Platz " .. dm.rank .. "/" .. dm.n end
    if dm.warriors and #dm.warriors > 1 then t = t .. "  ·  " .. dm.wRank .. ". von " .. #dm.warriors .. " Kriegern" end
    return t
end

-- Verlauf: DPS je Kampf + Abstand zum besten Krieger (fuer "wird es besser?")
function FC.Trend(n)
    local l = FC.Fights()
    local out = {}
    for i = #l, math.max(1, #l - (n or 8) + 1), -1 do
        local f = l[i]
        local dm = f.dm
        out[#out + 1] = { f = f, i = i, dps = dm and dm.me and dm.me.dps, gap = (dm and dm.best and dm.me and dm.best.dps > 0 and not dm.best.other) and (dm.me.dps / dm.best.dps * 100) or nil }
    end
    return out
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED", "ENCOUNTER_START", "SPELLS_CHANGED", "PLAYER_ENTERING_WORLD" }) do
    pcall(ev.RegisterEvent, ev, e)
end
if ev.RegisterUnitEvent then pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
else pcall(ev.RegisterEvent, ev, "UNIT_SPELLCAST_SUCCEEDED") end
ns.TimeFrame(ev, "Fury-Coach")
ev:SetScript("OnEvent", function(_, e, a1, a2, a3)
    if ns.Off(e) then return end
    if e == "UNIT_SPELLCAST_SUCCEEDED" then
        if a1 == "player" then FC.OnCast(a3) end
    elseif e == "PLAYER_REGEN_DISABLED" then
        FC.Start()
    elseif e == "PLAYER_REGEN_ENABLED" then
        FC.Stop()
    elseif e == "PLAYER_TARGET_CHANGED" then
        FC.NoteTarget()
    elseif e == "ENCOUNTER_START" then
        FC.OnEncounter(S(a2))
    elseif e == "SPELLS_CHANGED" or e == "PLAYER_ENTERING_WORLD" then
        FC.ResetKnown()
        FC.StatsDirty()
    end
    if FC.OnState then FC.OnState(e) end
end)
-- Messung nur im Kampf (eigener Rahmen, laeuft sonst nicht)
local sampler = CreateFrame("Frame")
FC.sampler = sampler
sampler:Hide()
ns.TimeFrame(sampler, "Fury-Coach Messung")
local acc = 0
sampler:SetScript("OnUpdate", function(_, el)
    if not FC.cur then return end
    acc = acc + (el or 0)
    if acc >= 0.1 then FC.Sample(acc); acc = 0 end
end)
