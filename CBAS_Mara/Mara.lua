-- CBAS - Mara-Farm: Logik
-- * Bereit-Check (Zepter, Luffa, Verbaende, Traenke, Wetzstein, HP, Haltbarkeit, Taschen)
-- * Run-Zaehler (5 Instanzen pro Stunde) und Gold pro Stunde (Geld + Haendlerwert der Taschen)
-- * aktueller Schritt der Route (aus erledigten Bossen + Kampf), Weiter/Zurueck von Hand
-- * Kampf-Coach: M.Advice(st) macht aus dem Live-Zustand klare Anweisungen (rein rechnend, testbar)
-- * Mob-Tooltip mit Rolle/Gefahr in Maraudon, Lage-Zeile
-- Nur lesen und anzeigen. Ausruestung wird nur auf Tastendruck und ausserhalb des Kampfes angelegt.
-- Werte, die das Spiel im Kampf sperrt ("secret"), fallen still weg: die Anleitung laeuft trotzdem.
local ADDON = ...
local ns = _G.CBAS
local M = ns.Mara
local S = ns.S

local function now() return GetTime and GetTime() or 0 end
local function N(v) v = S(v); return type(v) == "number" and v or nil end
local function pk(ok, ...) if ok then return ... end end
local function P(f, ...) if f then return pk(pcall(f, ...)) end end

---------------------------------------------------------------------------
-- Speicher
---------------------------------------------------------------------------
function M.db()
    local d = ns.db.mara or {}
    ns.db.mara = d
    d.set = d.set or {}
    for k, v in pairs(M.DEFAULTS) do if d.set[k] == nil then d.set[k] = v end end
    d.runs = d.runs or {}
    d.gear = d.gear or {}
    return d
end
function M.Set(k) return M.db().set[k] end

-- alte Runs raus (30 Tage, max. 500)
function M.Trim()
    local d = M.db()
    local lim, keep = time() - 30 * 86400, {}
    for _, r in ipairs(d.runs) do if (r.t or 0) >= lim then keep[#keep + 1] = r end end
    while #keep > 500 do table.remove(keep, 1) end
    d.runs = keep
end

---------------------------------------------------------------------------
-- Ort
---------------------------------------------------------------------------
function M.InMara()
    if not GetInstanceInfo then return false end
    local name, _, _, _, _, _, _, id = P(GetInstanceInfo)
    id = N(id); name = S(name)
    if id == M.MAP_ID then return true end
    return type(name) == "string" and name:lower():find("maraudon", 1, true) ~= nil
end

function M.NpcID(guid)
    guid = S(guid)
    if type(guid) ~= "string" then return nil end
    local kind, id = guid:match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)")
    if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
    return tonumber(id)
end
function M.UnitNpc(unit)
    if not UnitExists or not S(UnitExists(unit)) then return nil end
    return M.NpcID(UnitGUID(unit))
end

function M.BossByName(name)
    name = S(name)
    if type(name) ~= "string" then return nil end
    local l = name:lower()
    for id, b in pairs(M.BOSS) do
        for _, m in ipairs(b.match) do if l:find(m, 1, true) then return id end end
    end
end

---------------------------------------------------------------------------
-- Gegenstaende & Bereit-Check
---------------------------------------------------------------------------
local function ItemCount(id)
    local c = (C_Item and C_Item.GetItemCount and P(C_Item.GetItemCount, id)) or (GetItemCount and P(GetItemCount, id))
    return N(c) or 0
end
local function Equipped(slot) return N(GetInventoryItemID and P(GetInventoryItemID, "player", slot)) end
local function ItemName(id)
    local n = (C_Item and C_Item.GetItemNameByID and P(C_Item.GetItemNameByID, id)) or (GetItemInfo and P(GetItemInfo, id))
    return S(n)
end

-- Bag-Suche nach Namensteil (fuer Forever-Gegenstaende ohne bekannte ID)
local function BagsByName(pat)
    pat = pat:lower()
    if not (C_Container and C_Container.GetContainerNumSlots) then return 0 end
    local n = 0
    for bag = 0, 4 do
        for slot = 1, N(P(C_Container.GetContainerNumSlots, bag)) or 0 do
            local info = P(C_Container.GetContainerItemInfo, bag, slot)
            local id = info and N(info.itemID)
            local nm = id and ItemName(id)
            if nm and nm:lower():find(pat, 1, true) then n = n + (N(info.stackCount) or 1) end
        end
    end
    for _, slot in ipairs({ 13, 14 }) do
        local id = Equipped(slot)
        local nm = id and ItemName(id)
        if nm and nm:lower():find(pat, 1, true) then n = n + 1 end
    end
    return n
end

function M.Have(key)
    local it = M.ITEMS[key]
    local n = 0
    for _, id in ipairs(it.ids) do
        n = n + ItemCount(id)
        for _, slot in ipairs({ 13, 14 }) do if Equipped(slot) == id then n = n + 1 end end
    end
    if n == 0 and it.names then for _, nm in ipairs(it.names) do n = n + BagsByName(nm) end end
    return n
end

function M.HP()
    return N(P(UnitHealth, "player")), N(P(UnitHealthMax, "player"))
end

function M.Durability()
    if not GetInventoryItemDurability then return nil end
    local low
    for slot = 1, 18 do
        local cur, max = P(GetInventoryItemDurability, slot)
        cur, max = N(cur), N(max)
        if cur and max and max > 0 then
            local p = cur / max * 100
            if not low or p < low then low = p end
        end
    end
    return low
end

function M.BagFree()
    if not (C_Container and C_Container.GetContainerNumFreeSlots) then return nil end
    local n = 0
    for bag = 0, 4 do n = n + (N(P(C_Container.GetContainerNumFreeSlots, bag)) or 0) end
    return n
end

function M.WeaponStone()
    if not GetWeaponEnchantInfo then return nil end
    local has = P(GetWeaponEnchantInfo)
    return S(has) and true or false
end

local function Known(id)
    if IsPlayerSpell then local k = P(IsPlayerSpell, id); if k then return true end end
    if IsSpellKnown then local k = P(IsSpellKnown, id); if k then return true end end
    local n = C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, id)
    if n and C_Spell.GetSpellInfo then return P(C_Spell.GetSpellInfo, n) ~= nil end
    return false
end
M.Known = Known

-- Liste: { ok = true/false/nil(Hinweis), need, text, detail, tip }
function M.Ready()
    local out = {}
    local function add(ok, need, text, detail, tip) out[#out + 1] = { ok = ok, need = need, text = text, detail = detail, tip = tip } end
    local _, cls = P(UnitClass, "player")
    local lvl = N(P(UnitLevel, "player")) or 0
    add(cls == "WARRIOR" and lvl >= 60, true, "Krieger Stufe 60", (cls == "WARRIOR" and "" or "anderer Char · ") .. "Stufe " .. lvl,
        "Die Route ist für Krieger auf 60 geschrieben (Fury/Prot mit Goredrinker).")
    local bt, ls = Known(M.SPELLS.bt), Known(M.SPELLS.ls)
    add(bt and ls, true, "Skillung Fury/Prot", (bt and "Blutdurst" or "kein Blutdurst") .. " · " .. (ls and "Letztes Gefecht" or "kein Letztes Gefecht"),
        "Guides: 5 Umlenken, 5 Schildspezialisierung, Verb. Rache, Meister der Verteidigung, Letztes Gefecht, 4 Vorahnung; Grausamkeit, Wutentbrannt, Wutanfall, Blutrausch, Goredrinker (Herzstück: heilt dich), Durchdringendes Heulen, Todeswunsch, Verb. Berserkerwut, Verb. Wirbelwind, Schlaghagel, Blutdurst.")
    local hp, hpMax = M.HP()
    local minHP = M.Set("minHP")
    local hpOk = false
    if not hpMax then hpOk = nil elseif hpMax >= minHP then hpOk = true elseif hpMax >= 4600 then hpOk = nil end
    add(hpOk, true, "Mindestens " .. minHP .. " HP",
        hpMax and (hpMax .. " HP" .. (hpMax < minHP and hpMax >= 4600 and " · knapp, nimm Elixiere/Trollblut" or "")) or "unbekannt",
        "Goredrinker heilt prozentual: mehr HP = mehr Heilung. Ab 4600 geht es, ab 5000 entspannt (Kootwigs). Ausdauer-Buff vom Erste-Hilfe-Kasten zählt mit.")
    for _, key in ipairs(M.ITEM_ORDER) do
        local it = M.ITEMS[key]
        local n = M.Have(key)
        local min = it.min or 1
        local ok = n >= min
        if not ok and not it.need then ok = nil end
        add(ok, it.need, it.label, n > 0 and (n .. (it.min and (" / " .. it.min) or "") .. " dabei") or "fehlt", it.tip)
    end
    local stone = M.WeaponStone()
    if stone ~= nil then add(stone or nil, false, "Waffe geschliffen", stone and "aktiv" or "kein Stein auf der Waffe", "Wetzstein vor dem ersten Boss auftragen.") end
    local dur = M.Durability()
    local durOk = nil
    if dur then durOk = dur >= 50 end
    add(durOk, true, "Haltbarkeit", dur and (math.floor(dur + 0.5) .. " % (niedrigstes Teil)") or "unbekannt",
        "Unter 50 % reparieren: 4 Bosse + vielleicht ein Tod müssen reinpassen.")
    local free = M.BagFree()
    if free then add(nil, false, "Taschen", free .. " frei", "Voll ist ok: was du nicht aufheben kannst, kommt per Post (Steamwheedle Lost & Found). Händlerkram trotzdem regelmäßig verkaufen.") end
    local lk = M.Lockout()
    add(lk.left > 0, true, "Instanz-Sperre", lk.used .. " / " .. M.LOCK_MAX .. " diese Stunde" .. (lk.left == 0 and (" · frei in " .. M.Clock(lk.wait)) or ""),
        "Blizzard erlaubt 5 neue Instanzen pro Stunde. Wartezeit sinnvoll nutzen: Hauptstadt-Buff, verkaufen, reparieren.")
    return out
end

function M.ReadySummary()
    local bad, warn = 0, 0
    for _, e in ipairs(M.Ready()) do
        if e.ok == false and e.need then bad = bad + 1 elseif e.ok == false or e.ok == nil then warn = warn + 1 end
    end
    return bad, warn
end

---------------------------------------------------------------------------
-- Runs, Sperre, Gold
---------------------------------------------------------------------------
function M.Clock(sec)
    sec = math.max(0, math.floor(sec or 0))
    return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end
function M.Gold(c)
    c = math.floor((c or 0) / 100) / 100
    return (c >= 100 and string.format("%d", c) or string.format("%.1f", c)):gsub("%.", ",") .. " g"
end

function M.Cur()
    local d = M.db()
    return d.cur and d.runs[#d.runs] or nil
end

function M.Lockout(t)
    t = t or time()
    local used, oldest = 0, nil
    for _, r in ipairs(M.db().runs) do
        if (r.t or 0) > t - M.LOCK_SEC then
            used = used + 1
            if not oldest or r.t < oldest then oldest = r.t end
        end
    end
    local wait = used >= M.LOCK_MAX and oldest and (oldest + M.LOCK_SEC - t) or 0
    return { used = used, left = math.max(0, M.LOCK_MAX - used), wait = wait }
end

-- neuer Run beim Betreten, wenn der letzte fertig ist oder lange her
function M.OnEnter()
    local d = M.db()
    local cur = M.Cur()
    local t = time()
    if cur and not cur.done and t - (cur.last or cur.t) < 45 * 60 then
        cur.last = t
        return cur, false
    end
    if cur and not cur.done then cur.done = true end
    cur = { t = t, last = t, k = {} }
    d.runs[#d.runs + 1] = cur
    M.ResetSubs()
    if M.Learn then pcall(M.Learn.OnRunStart, cur) end
    d.cur = true
    M.SessionStart(true)
    M.manual = nil
    return cur, true
end

function M.FinishRun(reason)
    local cur = M.Cur()
    if not cur or cur.done then return end
    cur.done = true
    cur.d = time() - cur.t
    cur.why = reason
    if M.Learn then pcall(M.Learn.OnRunEnd, cur) end
    M.SessionUpdate()
end

function M.OnBossKill(id)
    if not M.BOSS[id] then return end
    local cur = M.Cur()
    if not cur or cur.done then cur = M.OnEnter() end
    if cur.k[id] then return end
    cur.k[id] = time() - cur.t
    if M.Learn then pcall(M.Learn.OnKill, id) end
    cur.last = time()
    M.manual = nil
    local all = true
    for _, b in ipairs(M.ORDER) do if not cur.k[b] then all = false end end
    if all then M.FinishRun("alle Bosse") end
    if M.HUD and M.HUD.Bump then M.HUD.Bump() end
end

-- Haendlerwert der Taschen (Kupfer)
function M.BagValue()
    if not (C_Container and C_Container.GetContainerNumSlots) then return 0 end
    local v = 0
    for bag = 0, 4 do
        for slot = 1, N(P(C_Container.GetContainerNumSlots, bag)) or 0 do
            local info = P(C_Container.GetContainerItemInfo, bag, slot)
            local id = info and N(info.itemID)
            if id and not S(info.hasNoValue) then
                local sell = N(select(11, P(GetItemInfo, id)))
                if not sell and C_Item and C_Item.GetItemInfo then sell = N(select(11, P(C_Item.GetItemInfo, id))) end
                if sell then v = v + sell * (N(info.stackCount) or 1) end
            end
        end
    end
    return v
end

-- Sitzung: beginnt mit dem ersten Run, endet nach 30 Min. ohne Run
function M.SessionStart(soft)
    local d = M.db()
    local s = d.sess
    if soft and s and time() - (s.last or s.t) < 30 * 60 then s.last = time(); return s end
    s = { t = time(), last = time(), money = N(P(GetMoney)) or 0, bags = M.BagValue(), gain = 0, runs = 0 }
    d.sess = s
    return s
end

function M.SessionUpdate()
    local s = M.db().sess
    if not s then return nil end
    local money = N(P(GetMoney)) or s.money
    s.gain = (money - s.money) + (M.BagValue() - s.bags)
    local n = 0
    for _, r in ipairs(M.db().runs) do if r.t >= s.t then n = n + 1 end end
    s.runs = n
    return s
end

function M.Session()
    local s = M.db().sess
    if not s then return nil end
    local dur = math.max(60, time() - s.t)
    return { gain = s.gain or 0, runs = s.runs or 0, dur = dur, gph = (s.gain or 0) / dur * 3600, t = s.t }
end

function M.AvgRun()
    local sum, n = 0, 0
    for _, r in ipairs(M.db().runs) do if r.d and r.d > 120 and r.d < 3600 then sum, n = sum + r.d, n + 1 end end
    return n > 0 and sum / n or nil, n
end

---------------------------------------------------------------------------
-- Schritt
---------------------------------------------------------------------------
-- naechster offener Boss im aktuellen Run
function M.NextBoss()
    local cur = M.Cur()
    for i, id in ipairs(M.ORDER) do
        if not (cur and cur.k[id]) then return id, i end
    end
end

M.fight = nil       -- npcID des Bosses im Kampf
-- Kampf mit einem Farm-Boss beginnt / endet (einziger Weg, M.fight zu setzen)
function M.SetFight(id)
    if id == M.fight then return end
    local old = M.fight
    M.fight = id
    if id and M.BOSS[id] then
        M.manual = nil
        local cur = M.Cur()
        if M.InMara() and (not cur or cur.done) then M.OnEnter() end
        if M.Learn then pcall(M.Learn.OnPull, id) end
    elseif old and M.Learn then
        pcall(M.Learn.OnFightEnd, old)
    end
end
function M.Step()
    if M.fight then M.manual = nil end
    if M.manual then return M.STEPS[M.manual] end
    local inMara = M.InMara()
    local cur = M.Cur()
    if not inMara then
        if cur and cur.done and time() - (cur.last or cur.t) < 20 * 60 then return M.STEP_BY_ID.reset end
        return M.STEP_BY_ID.prep
    end
    -- im Kampf mit einem Farm-Boss: dessen Schritt, auch wenn du die Reihenfolge aenderst
    if M.fight and M.BOSS[M.fight] then return M.STEP_BY_ID[M.BOSS[M.fight].key] end
    local id = M.NextBoss()
    if not id then return M.STEP_BY_ID.reset end
    return M.STEP_BY_ID["go_" .. M.BOSS[id].key]
end

-- Weiter/Zurueck: verschiebt den Schritt von Hand (Boss als erledigt markieren / zuruecknehmen)
function M.Move(dir)
    local st = M.Step()
    local n = math.max(1, math.min(#M.STEPS, st.n + dir))
    local target = M.STEPS[n]
    local cur = M.Cur()
    if cur and not cur.done and M.InMara() then
        -- Bosse vor dem Zielschritt gelten als erledigt (-1 = von Hand), danach wieder offen
        for _, id in ipairs(M.ORDER) do
            local bs = M.STEP_BY_ID[M.BOSS[id].key]
            if bs.n < n then cur.k[id] = cur.k[id] or -1
            elseif cur.k[id] == -1 then cur.k[id] = nil end
        end
    end
    M.manual = n
    if M.HUD and M.HUD.Bump then M.HUD.Bump() end
    return target
end
function M.Auto() M.manual = nil end

---------------------------------------------------------------------------
-- Feinschritte (Pull fuer Pull). done[stepId][i] = Anzahl (bei spell-Schritten) bzw. true
---------------------------------------------------------------------------
M.subDone = {}
function M.ResetSubs() M.subDone = {} end
local function SubNeed(sub) return sub.n or 1 end
local function SubIsDone(d, i, sub) local v = d[i]; return v == true or (type(v) == "number" and v >= SubNeed(sub)) end
-- aktueller Feinschritt: erster nicht erledigter
function M.SubIndex(step)
    step = step or M.Step()
    local subs = step.subs
    if not subs then return nil end
    local d = M.subDone[step.id] or {}
    for i, sub in ipairs(subs) do if not SubIsDone(d, i, sub) then return i, sub end end
    return #subs + 1, nil
end
function M.SubProgress(step, i)
    local d = M.subDone[step.id] or {}
    local v = d[i]
    return type(v) == "number" and v or (v and SubNeed(step.subs[i]) or 0)
end
-- eigener Zauber hakt passende Feinschritte ab (Opener auch in anderer Reihenfolge)
function M.SubCast(key, step)
    step = step or M.Step()
    if not step.subs then return end
    M.subDone[step.id] = M.subDone[step.id] or {}
    local d = M.subDone[step.id]
    for i, sub in ipairs(step.subs) do
        if sub.spell == key and not SubIsDone(d, i, sub) then
            d[i] = (type(d[i]) == "number" and d[i] or 0) + 1
            if SubIsDone(d, i, sub) and M.HUD and M.HUD.Bump then M.HUD.Bump() end
            return true
        end
    end
end
-- Taste "naechster Schritt": erst Feinschritte, dann der naechste Abschnitt
function M.Next()
    local step = M.Step()
    local i, sub = M.SubIndex(step)
    if sub then
        M.subDone[step.id] = M.subDone[step.id] or {}
        M.subDone[step.id][i] = true
        if M.HUD and M.HUD.Bump then M.HUD.Bump() end
        return step, i + 1
    end
    return M.Move(1), 1
end
function M.Back()
    local step = M.Step()
    local i = M.SubIndex(step)
    if i and i > 1 then
        M.subDone[step.id][i - 1] = nil
        if M.HUD and M.HUD.Bump then M.HUD.Bump() end
        return step, i - 1
    end
    local prev = M.Move(-1)
    M.subDone[prev.id] = nil
    return prev, 1
end

---------------------------------------------------------------------------
-- Ausruestung je Boss
---------------------------------------------------------------------------
function M.GearNow()
    local g = {}
    for _, s in ipairs(M.SLOTS) do g[s] = Equipped(s) or 0 end
    return g
end
function M.SaveGear(boss)
    M.db().gear[boss] = M.GearNow()
end
-- Liste der Plaetze, die nicht passen
function M.GearDiff(boss)
    local want = boss and M.db().gear[boss]
    if not want then return nil end
    local diff = {}
    for _, s in ipairs(M.SLOTS) do
        local w = want[s]
        if w and w ~= 0 and Equipped(s) ~= w then diff[#diff + 1] = s end
    end
    return diff
end
-- nur auf Tastendruck, nie im Kampf
function M.EquipFor(boss)
    if InCombatLockdown and InCombatLockdown() then return false, "im Kampf nicht möglich" end
    local diff = M.GearDiff(boss)
    if not diff then return false, "für " .. M.BOSS[boss].short .. " noch nichts gemerkt" end
    if #diff == 0 then return true, "passt schon" end
    local want = M.db().gear[boss]
    -- erst Waffenhand, dann Nebenhand (Einhand + Schild / zwei Einhaender), dann Schmuck
    for _, s in ipairs({ 16, 17, 13, 14 }) do
        for _, x in ipairs(diff) do
            if x == s and EquipItemByName then pcall(EquipItemByName, want[s], s) end
        end
    end
    return true, "angelegt"
end

---------------------------------------------------------------------------
-- Live-Zustand (fuer das Overlay)
---------------------------------------------------------------------------
local last = {}          -- eigene Zauber: key -> Zeit
local sunder = { n = 0, t = 0, guid = nil }
local cast = nil         -- { name, endT, boss }
local breathEnd = nil
local spellKey = nil
local function SpellKeys()
    if spellKey then return spellKey end
    spellKey = {}
    for k, id in pairs(M.SPELLS) do
        local n = C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, id)
        if not n and GetSpellInfo then n = P(GetSpellInfo, id) end
        n = S(n)
        if n then spellKey[n] = k end
        spellKey[id] = k
    end
    return spellKey
end

function M.OnOwnCast(spellID)
    spellID = N(spellID)
    if not spellID then return end
    local keys = SpellKeys()
    local key = keys[spellID]
    if not key then
        local n = C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, spellID)
        if not n and GetSpellInfo then n = P(GetSpellInfo, spellID) end
        key = S(n) and keys[S(n)]
    end
    if not key then return end
    local t = now()
    last[key] = t
    -- Sturmangriff/Zauber auf einen Farm-Boss: Kampf beginnt schon jetzt (Opener zaehlt mit)
    local tid = M.UnitNpc("target")
    if tid and M.BOSS[tid] and not S(P(UnitIsDead, "target")) then M.SetFight(tid) end
    M.SubCast(key)
    if M.Learn then pcall(M.Learn.OnCast, key) end
    if key == "sunder" then
        local g = S(P(UnitGUID, "target"))
        if g ~= sunder.guid or t - sunder.t > 30 then sunder.n = 0; sunder.guid = g end
        sunder.n = math.min(5, sunder.n + 1)
        sunder.t = t
    end
end

-- Aura am Ziel (Stapel/Restzeit), nil = unbekannt
local function TargetAura(key)
    local id = M.SPELLS[key]
    local n = id and C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, id)
    n = S(n)
    if not n or not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return nil end
    local a = P(C_UnitAuras.GetAuraDataBySpellName, "target", n, "HARMFUL")
    if a == nil then return false end
    local exp = N(a.expirationTime)
    if not exp then return nil end
    return true, math.max(0, exp - now()), N(a.applications)
end

local function Remain(key)
    local ok, rem = TargetAura(key)
    if ok == true then return rem end
    if ok == false then return 0 end
    local t = last[key]
    if not t then return 0 end
    return math.max(0, t + (M.DEBUFF_DUR[key] or 30) - now())
end

local function SpellCD(key)
    local id = M.SPELLS[key]
    if not Known(id) then return nil end
    local n = C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, id)
    if C_Spell and C_Spell.GetSpellCooldown then
        local cd = P(C_Spell.GetSpellCooldown, n or id)
        if type(cd) == "table" then
            local st, du = N(cd.startTime), N(cd.duration)
            if st and du then return du <= 1.6 and 0 or math.max(0, st + du - now()) end
        end
    elseif GetSpellCooldown then
        local st, du = P(GetSpellCooldown, n or id)
        st, du = N(st), N(du)
        if st and du then return du <= 1.6 and 0 or math.max(0, st + du - now()) end
    end
    return nil
end

local function ItemCD(ids)
    local best, have
    for _, id in ipairs(ids) do
        if ItemCount(id) > 0 or Equipped(13) == id or Equipped(14) == id then
            have = true
            local f = C_Container and C_Container.GetItemCooldown or GetItemCooldown
            local st, du = P(f, id)
            st, du = N(st), N(du)
            local rem = (st and du and du > 1.6) and math.max(0, st + du - now()) or 0
            if not best or rem < best then best = rem end
        end
    end
    if not have then return nil end
    return best or 0
end

local function BandageCD()
    if M.Have("bandage") == 0 then return nil end
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        local a = P(C_UnitAuras.GetPlayerAuraBySpellID, M.BANDAGE_DEBUFF)
        if a then
            local exp = N(a.expirationTime)
            return exp and math.max(0, exp - now()) or 30
        end
        if last.bandage and now() - last.bandage < 60 then return 60 - (now() - last.bandage) end
        return 0
    end
    if last.bandage then return math.max(0, last.bandage + 60 - now()) end
    return 0
end

-- hoechster Stapel eines Schwaechungszaubers auf dir (Rotgrip-Blutung)
local function MaxStacks()
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    local best = 0
    for i = 1, 40 do
        local a = P(C_UnitAuras.GetAuraDataByIndex, "player", i, "HARMFUL")
        if not a then break end
        local s = a.applications
        if s ~= nil and S(s) == nil then return nil end
        s = N(s) or 0
        if s > best then best = s end
    end
    return best
end

-- weitere Gegner im Kampf mit dir (Namensplaketten)
local function Adds(boss)
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return nil end
    local plates = P(C_NamePlate.GetNamePlates)
    if type(plates) ~= "table" then return nil end
    local n, names = 0, {}
    for _, pl in ipairs(plates) do
        local u = pl.namePlateUnitToken or (pl.UnitFrame and pl.UnitFrame.unit)
        if u and not S(P(UnitIsUnit, u, "target")) then
            local id = M.UnitNpc(u)
            local inc = S(P(UnitAffectingCombat, u))
            local thr = S(P(UnitThreatSituation, "player", u))
            local expected = id == boss or (boss == 12203 and id == 11783) or id == 13321 or id == 2914
            if inc and thr ~= nil and not expected and not S(P(UnitIsDead, u)) then
                n = n + 1
                names[#names + 1] = S(P(UnitName, u)) or "?"
            end
        end
    end
    return n, names
end

function M.OnCastStart(unit)
    local f = UnitChannelInfo
    local name, _, _, _, endMs = P(f, unit)
    if not S(name) then name, _, _, _, endMs = P(UnitCastingInfo, unit) end
    name, endMs = S(name), N(endMs)
    if not name then return end
    cast = { name = name:lower(), endT = endMs and endMs / 1000 or now() + 5, boss = M.UnitNpc(unit) }
end
function M.OnCastStop() cast = nil end
function M.OnBreath(sec) breathEnd = sec and (now() + sec) or nil end
function M.OnBandage() last.bandage = now() end

-- alles zusammen
function M.State()
    local st = { step = M.Step(), inMara = M.InMara() }
    st.boss = M.fight
    st.inCombat = S(P(UnitAffectingCombat, "player")) and true or false
    local hp, hpMax = M.HP()
    st.hpAbs, st.hpMax = hp, hpMax
    st.hp = (hp and hpMax and hpMax > 0) and (hp / hpMax * 100) or nil
    st.stacks = MaxStacks()
    if cast and now() > cast.endT + 0.5 then cast = nil end
    st.cast = cast and cast.name
    local full = HasFullControl and S(P(HasFullControl))
    st.lostControl = full == false
    if st.lostControl then last.fearSeen = now() end
    st.breath = breathEnd and math.max(0, breathEnd - now()) or nil
    st.adds, st.addNames = Adds(st.boss or (st.step and st.step.boss))
    st.cd = {
        band = BandageCD(), pot = ItemCD(M.ITEMS.potion.ids), luffa = ItemCD(M.ITEMS.luffa.ids),
        flask = ItemCD(M.ITEMS.flask.ids),
        ls = SpellCD("ls"), sw = SpellCD("sw"), dw = SpellCD("dw"), br = SpellCD("br"),
    }
    if st.cd.luffa == nil and M.Have("luffa") > 0 then st.cd.luffa = 0 end
    local tAlive = S(P(UnitExists, "target")) and not S(P(UnitIsDead, "target"))
    st.deb = {
        sunder = (sunder.guid and sunder.guid == S(P(UnitGUID, "target")) and now() - sunder.t < 30) and sunder.n or 0,
        clap = tAlive and Remain("clap") or 0, demo = tAlive and Remain("demo") or 0,
    }
    local ok, _, apps = TargetAura("sunder")
    if ok == true and apps then st.deb.sunder = apps elseif ok == false then st.deb.sunder = 0 end
    st.gearDiff = st.step and st.step.boss and M.GearDiff(st.step.boss)
    st.dur = M.Durability()
    st.dead = S(P(UnitIsDeadOrGhost, "player")) and true or false
    st.lock = M.Lockout()
    if st.boss and st.inCombat then st.live = M.Live() end
    if not st.inCombat and M.Set("nearby") then st.near, st.charge = M.Nearby() end
    if M.Learn then pcall(M.Learn.Sample, st) end
    return st
end

---------------------------------------------------------------------------
-- Kampf-Coach: Zustand -> Anweisungen
-- liefert { head = "...", lines = {...}, alerts = { {text, lvl 3=kritisch/2=warnung/1=info, key} } }
---------------------------------------------------------------------------
local function ready(v) return v ~= nil and v <= 0.5 end

---------------------------------------------------------------------------
-- Krieger: naechste Taste im Bosskampf (Prioritaet aus den Guides)
---------------------------------------------------------------------------
local function SpellNameOf(key)
    local id = M.SPELLS[key]
    local n = id and C_Spell and C_Spell.GetSpellName and P(C_Spell.GetSpellName, id)
    if not n and id and GetSpellInfo then n = P(GetSpellInfo, id) end
    return S(n)
end
local function Usable(key)
    local n = SpellNameOf(key) or M.SPELLS[key]
    if C_Spell and C_Spell.IsSpellUsable then
        local u = P(C_Spell.IsSpellUsable, n)
        if u ~= nil then return S(u) and true or false end
    end
    if IsUsableSpell then local u = P(IsUsableSpell, n); if u ~= nil then return S(u) and true or false end end
    return nil
end
M.Usable = Usable
function M.SpellIcon(key)
    local id = M.SPELLS[key]
    local t = id and C_Spell and C_Spell.GetSpellTexture and P(C_Spell.GetSpellTexture, id)
    if not t and id and GetSpellTexture then t = P(GetSpellTexture, id) end
    return S(t)
end
-- Goredrinker-Stapel (Buff-Name enthaelt "drinker"/"trinker"/"saeufer")
local function GoreStacks()
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    for i = 1, 40 do
        local a = P(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not a then break end
        local n = S(a.name)
        if n == nil then return nil end
        local l = n:lower()
        if l:find("drinker", 1, true) or l:find("trinker", 1, true) or l:find("säufer", 1, true) then return N(a.applications) or 1 end
    end
    return 0
end

function M.Live()
    local L = {}
    L.rage = N(P(UnitPower, "player", 1))
    L.stance = N(P(GetShapeshiftForm))
    local th, tm = N(P(UnitHealth, "target")), N(P(UnitHealthMax, "target"))
    L.tHP = (th and tm and tm > 0) and (th / tm * 100) or nil
    L.gore = GoreStacks()
    L.shield = false
    local oh = Equipped(17)
    if oh and C_Item and C_Item.GetItemInventoryTypeByID then
        local t = P(C_Item.GetItemInventoryTypeByID, oh)
        L.shield = (t == 14)     -- Enum.InventoryType.IndexShieldType
    elseif oh and GetItemInfo then
        local _, _, _, _, _, _, _, _, equip = P(GetItemInfo, oh)
        L.shield = S(equip) == "INVTYPE_SHIELD"
    end
    for _, k in ipairs({ "revenge", "block", "bt", "execute", "hs", "dw", "br" }) do
        L["u_" .. k] = Usable(k)
        L["c_" .. k] = SpellCD(k)
    end
    L.rendLeft = (last.rend and now() - last.rend < 21) and (21 - (now() - last.rend)) or 0
    L.fearSeen = last.fearSeen and now() - last.fearSeen < 120
    return L
end

-- liefert { key, text, why } oder nil
function M.NextKey(st, L)
    local boss = st.boss
    if not boss or not st.inCombat or st.lostControl then return nil end
    L = L or {}
    local rage = L.rage
    local function ok(k) return L["u_" .. k] ~= false and ready(L["c_" .. k]) end
    local d = st.deb or {}
    -- Ende: Hinrichten
    if L.tHP and L.tHP < M.EXEC_AT and (st.hp or 100) > M.EXEC_SAFE then
        if L.stance and L.stance ~= 1 then return { key = "execute", text = "Kampfhaltung > Hinrichten", why = "Boss unter " .. M.EXEC_AT .. " %, du hast genug HP." } end
        return { key = "execute", text = "Hinrichten", why = "Boss fast tot." }
    end
    if L.u_revenge and ready(L.c_revenge) then return { key = "revenge", text = "Rache", why = "Leuchtet: immer zuerst drücken." } end
    if L.shield and L.stance == 2 and ok("block") and boss ~= 13601 and (not rage or rage >= 10) then
        return { key = "block", text = "Schildblock", why = "Auf Abklingzeit halten: mehr Rache, weniger Schaden." }
    end
    if (d.sunder or 0) < 5 then return { key = "sunder", text = "Rüstung zerreißen (" .. (d.sunder or 0) .. "/5)", why = "Erst 5 Stapel, dann Schaden." } end
    if (d.demo or 0) < 3 then return { key = "demo", text = "Demo-Ruf", why = "Weniger Schaden an dir." } end
    if (d.clap or 0) < 3 then return { key = "clap", text = "Donnerknall", why = "Langsamere Angriffe auf dich." } end
    if not M.NO_REND[boss] and (L.rendLeft or 0) < 2 then return { key = "rend", text = "Verwunden", why = "Blutung (nicht bei Elementaren)." } end
    if ok("dw") and (L.tHP or 100) > 30 and not (boss == 12201 and not L.fearSeen) then
        return { key = "dw", text = "Todeswunsch (+ Schmuck)", why = boss == 12201 and "Nach der ersten Furcht: macht furchtimmun." or "Mehr Schaden, Boss liegt schneller." }
    end
    if ok("bt") and (not rage or rage >= 40) and (L.gore == nil or L.gore <= 1) then
        return { key = "bt", text = "Blutdurst", why = "Wenig Goredrinker-Stapel: Blutdurst heilt dich darüber." }
    end
    if rage and rage >= 60 then return { key = "hs", text = "Heldenhafter Stoß", why = "Wut über 60: nicht verfallen lassen." } end
    return { key = "sunder", text = "Rüstung zerreißen (Füller)", why = "Wut sparen für Rache/Blutdurst." }
end

---------------------------------------------------------------------------
-- Gegner in der Naehe (Namensplaketten, nur ausserhalb des Kampfes)
---------------------------------------------------------------------------
function M.Nearby()
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return nil end
    local plates = P(C_NamePlate.GetNamePlates)
    if type(plates) ~= "table" then return nil end
    local worst, charge
    local chargeName = SpellNameOf("charge")
    for _, pl in ipairs(plates) do
        local u = pl.namePlateUnitToken or (pl.UnitFrame and pl.UnitFrame.unit)
        local id = u and M.UnitNpc(u)
        local m = id and M.MOBS[id]
        if m and not S(P(UnitIsDead, u)) then
            if m.lvl >= 2 and not M.BOSS[id] and (not worst or m.lvl > worst.m.lvl) then worst = { id = id, m = m, name = S(P(UnitName, u)) } end
            if m.lvl == 0 and chargeName and C_Spell and C_Spell.IsSpellInRange then
                local r = P(C_Spell.IsSpellInRange, chargeName, u)
                if S(r) == true then charge = { id = id, name = S(P(UnitName, u)) } end
            end
        end
    end
    return worst, charge
end

function M.Advice(st)
    local set0 = M.db().set
    local step = st.step or M.STEPS[1]
    local bossFor = st.boss or step.boss
    -- Grenzen: eingestellt, ggf. aus deinen Runs gelernt (je Boss)
    local set = setmetatable({}, { __index = function(_, k)
        if M.Learn and M.Learn.Limit then local v = M.Learn.Limit(k, bossFor); if v then return v end end
        return set0[k]
    end })
    local A = { head = step.todo, lines = {}, alerts = {} }
    local si, sub = M.SubIndex(step)
    if sub then
        A.sub = sub.t .. (sub.n and sub.n > 1 and (" (" .. M.SubProgress(step, si) .. "/" .. sub.n .. ")") or "")
        A.subN, A.subMax = si, #step.subs
        local nx = step.subs[si + 1]
        A.subNext = nx and nx.t
        if not st.inCombat or step.kind == "boss" then A.head = A.sub end
    end
    if M.Set("nextKey") then A.key = M.NextKey(st, st.live) end
    local function alert(lvl, key, text) A.alerts[#A.alerts + 1] = { lvl = lvl, key = key, text = text } end
    local function line(t) A.lines[#A.lines + 1] = t end
    local boss = st.boss or step.boss
    local hp = st.hp
    local fighting = st.inCombat and step.kind == "boss"

    -- tot: erst wieder hochkommen
    if st.dead then
        A.head = "Tot: zur Leiche laufen, wiederbeleben, HP voll machen"
        alert(2, "dead", "Danach weiter bei: " .. step.title)
        line("Haltbarkeit prüfen. Wenn es zweimal am selben Boss passiert: Bereit-Check und Ausrüstung ansehen.")
        return A
    end

    -- Atemnot hat immer Vorrang
    if st.breath and st.breath < 20 then
        alert(3, "breath", "LUFT! Sofort auftauchen (" .. math.floor(st.breath) .. " s)")
    end

    -- Extra-Gegner
    if st.adds and st.adds > 0 and st.inCombat then
        local who = st.addNames and st.addNames[1] or "Gegner"
        if step.kind == "boss" then
            alert(3, "adds", "EXTRA-GEGNER (" .. st.adds .. "): " .. who .. "! Letztes Gefecht + Schildwall bereit halten")
        else
            alert(3, "adds", "GEZOGEN: " .. who .. (st.adds > 1 and (" +" .. (st.adds - 1)) or "") .. " · Demo-Ruf, Donnerknall, Schildblock, durchziehen")
        end
    end

    -- Leben
    if hp and st.inCombat then
        if hp < set.wall and ready(st.cd.ls) then
            alert(3, "ls", "LETZTES GEFECHT" .. (ready(st.cd.sw) and " + SCHILDWALL" or "") .. " (" .. math.floor(hp) .. " %)")
        elseif hp < set.wall and ready(st.cd.sw) then
            alert(3, "sw", "SCHILDWALL (" .. math.floor(hp) .. " %)")
        end
        if hp < set.pot and ready(st.cd.pot) then
            alert(3, "pot", "HEILTRANK (" .. math.floor(hp) .. " %)")
        elseif hp < set.pot and st.cd.pot == nil then
            alert(2, "nopot", "Keine Heiltränke dabei!")
        end
    end

    -- Bossspezifisch
    if boss == 13601 then
        local gun = st.cast and (st.cast:find("gun", 1, true) or st.cast:find("flamm", 1, true) or st.cast:find("drach", 1, true) or st.cast:find("fire", 1, true))
        if gun and hp and hp < set.band and ready(st.cd.band) then
            alert(2, "giz_out", "Flammenwerfer: 10 m RAUS + Verband")
        elseif gun then
            alert(1, "giz_in", "Flammenwerfer: HP reicht, drinbleiben")
        end
        if fighting then line("Rache auf Abklingzeit · Blutdurst nur mit viel Wut ohne Goredrinker-Stapel") end
    elseif boss == 12203 then
        if fighting then
            line("Nur den Boss schlagen · Demo-Ruf nach jeder Betäubung")
            if st.adds and st.adds == 0 and st.cast then alert(1, "land_cast", "Er zaubert: gleich Adds/Betäubung > danach Demo-Ruf") end
        end
    elseif boss == 12201 then
        local dust = st.cast and (st.cast:find("dust", 1, true) or st.cast:find("staub", 1, true))
        if dust then
            if hp and hp < set.band + 15 and (ready(st.cd.band) or ready(st.cd.flask)) then
                alert(2, "prin_out", "STAUBWOLKE: raus + " .. (ready(st.cd.band) and "Verband" or "Diamond Flask"))
            else
                alert(1, "prin_in", "Staubwolke: HP reicht, stehen bleiben")
            end
        end
        if st.lostControl then
            alert(2, "fear", "Furcht/Betäubt: warten" .. (ready(st.cd.br) and " · danach BERSERKERWUT" or ""))
        elseif fighting and ready(st.cd.br) and last.fearSeen and now() - last.fearSeen < 25 then
            alert(1, "br", "Berserkerwut drücken (nächste Furcht immun)")
        end
        if fighting and hp and hp < 20 and not ready(st.cd.pot) and not ready(st.cd.band) then
            alert(3, "kite", "UM DEN FELSEN KITEN bis Verband/Trank bereit")
        end
        if fighting then line("Schildblock + Rache auf Abklingzeit · kein Verwunden") end
    elseif boss == 13596 then
        local s = st.stacks or 0
        if s >= set.luffa and ready(st.cd.luffa) then
            alert(3, "luffa", "LUFFA JETZT (" .. s .. " Stapel) · im Wasser, NICHT springen")
        elseif s >= set.luffaMax then
            alert(3, "bleed", "BLUTUNG " .. s .. "! " .. (ready(st.cd.sw) and "Schildwall" or "") .. (ready(st.cd.ls) and " + Letztes Gefecht" or "") .. (ready(st.cd.pot) and " + Trank" or ""))
        elseif s >= 4 then
            alert(1, "stacks", "Blutung " .. s .. " Stapel (Luffa bei " .. set.luffa .. ")")
        end
        if st.cd.luffa == nil and step.kind ~= "prep" then alert(2, "noluffa", "Keine Luffa gefunden! Ohne Luffa sehr riskant") end
        if fighting then line("Nicht springen, nicht abtauchen · Hinrichten in Kampfhaltung") end
    end

    -- Verband ausserhalb der Boss-Mechaniken
    if hp and st.inCombat and hp < set.band and ready(st.cd.band) and step.kind ~= "boss" then
        alert(2, "band", "Verband, sobald nichts mehr an dir haut")
    end

    -- Debuffs halten (nur Bosskampf)
    if fighting and not A.key then
        local d = st.deb or {}
        if (d.demo or 0) < 3 then alert(1, "demo", "Demo-Ruf erneuern") end
        if (d.clap or 0) < 3 then alert(1, "clap", "Donnerknall erneuern") end
        if (d.sunder or 0) < 5 then alert(1, "sunder", "Rüstung zerreißen (" .. (d.sunder or 0) .. "/5)") end
    end

    -- Gegner in Sicht / Charge-Ziel
    if not st.inCombat and st.near then
        local m = st.near.m
        alert(m.lvl, "near" .. st.near.id, "In Sicht: " .. (st.near.name or "Gegner") .. " · " .. m.role .. " · Abstand halten")
    end
    if not st.inCombat and st.charge then
        alert(1, "charge", (st.charge.name or "Kleintier") .. " in Reichweite: anvisieren + Sturmangriff")
    end

    -- vor dem Pull / unterwegs
    if not st.inCombat then
        if step.kind == "path" or step.kind == "boss" then
            if st.gearDiff and #st.gearDiff > 0 then
                alert(2, "gear", "Ausrüstung für " .. M.BOSS[step.boss].short .. " anlegen (" .. #st.gearDiff .. " Teile)")
            end
            if hp and hp < 90 then alert(1, "hpfull", "Erst HP voll machen (" .. math.floor(hp) .. " %)") end
            if step.boss == 13596 and st.cd.sw and st.cd.sw > 0 then alert(1, "swwait", "Auf Schildwall warten (" .. M.Clock(st.cd.sw) .. ")") end
        end
        if st.dur and st.dur < 25 then alert(2, "dur", "Haltbarkeit " .. math.floor(st.dur) .. " %: nach diesem Run reparieren") end
        if (step.kind == "reset" or step.kind == "prep") and st.lock and st.lock.left == 0 then
            alert(2, "lock", "Instanz-Sperre: nächster Run in " .. M.Clock(st.lock.wait) .. " · Zeit für Buff, Verkaufen, Reparieren")
        end
    end

    for _, t in ipairs(step.tips or {}) do if #A.lines < 4 then line(t) end end
    table.sort(A.alerts, function(a, b) return a.lvl > b.lvl end)
    return A
end

function M.SeenFear() last.fearSeen = now() end

---------------------------------------------------------------------------
-- Mob-Tooltip
---------------------------------------------------------------------------
function M.TooltipLines(id)
    local m = id and M.MOBS[id]
    if not m then return nil end
    local c = M.LVL_COL[m.lvl] or M.LVL_COL[1]
    local out = { { "Mara-Farm: " .. m.role .. "  |cff8f949f(" .. M.LVL_TEXT[m.lvl] .. ")|r", c[1], c[2], c[3] } }
    out[#out + 1] = { m.tip, 0.85, 0.85, 0.88, true }
    if M.BOSS[id] then
        local cur = M.Cur()
        local nxt = M.NextBoss()
        if cur and cur.k[id] then out[#out + 1] = { "In diesem Run schon erledigt.", 0.56, 0.58, 0.63 }
        elseif nxt == id then out[#out + 1] = { "Das ist dein nächstes Ziel.", 0.33, 0.86, 0.47 }
        elseif nxt then out[#out + 1] = { "Noch nicht: erst " .. M.BOSS[nxt].short .. ".", 1, 0.78, 0.22 } end
    end
    return out
end

local function OnTooltip(tt)
    if tt ~= GameTooltip or not M.Set("tooltip") or not M.InMara() then return end
    local _, unit = tt:GetUnit()
    unit = S(unit)
    if not unit or S(P(UnitIsPlayer, unit)) then return end
    local lines = M.TooltipLines(M.UnitNpc(unit))
    if not lines then return end
    for _, l in ipairs(lines) do tt:AddLine(l[1], l[2], l[3], l[4], l[5]) end
end
M.OnTooltip = OnTooltip

---------------------------------------------------------------------------
-- Lage
---------------------------------------------------------------------------
function M.HomeRow()
    local s = M.Session()
    local inMara = M.InMara()
    if not inMara and not (s and time() - s.t < 3 * 3600) then return nil end
    local lk = M.Lockout()
    local st = M.Step()
    return {
        prio = inMara and 200 or 60, state = lk.left == 0 and "warn" or "ok", cat = "Mara-Farm",
        title = (inMara and ("Mara: " .. st.title) or "Mara-Farm") .. " · " .. lk.used .. "/" .. M.LOCK_MAX .. " Runs diese Stunde",
        detail = (s and (M.Gold(s.gph) .. "/Std. · " .. s.runs .. " Runs · " .. M.Gold(s.gain) .. " gesamt") or "")
            .. (lk.left == 0 and (" · nächster Run in " .. M.Clock(lk.wait)) or ""),
        target = "mara",
    }
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ns.TimeFrame(ev, "Mara")
local bagT = 0
local function Safe(e) pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4, a5)
    if ns.Off(event) then return end
    if event == "PLAYER_LOGIN" then
        M.db(); M.Trim()
        for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED",
            "PLAYER_REGEN_DISABLED", "ENCOUNTER_START", "ENCOUNTER_END", "MIRROR_TIMER_START", "MIRROR_TIMER_STOP",
            "BAG_UPDATE_DELAYED", "LOSS_OF_CONTROL_ADDED", "CHAT_MSG_SYSTEM" }) do Safe(e) end
        if ev.RegisterUnitEvent then
            pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
            pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "target")
            for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_STOP" }) do
                pcall(ev.RegisterUnitEvent, ev, e, "target", "boss1")
            end
        end
        if TooltipDataProcessor and Enum and Enum.TooltipDataType then
            ns.TooltipPostCall("Mara", Enum.TooltipDataType.Unit, function(tt) if ns.off then return end pcall(OnTooltip, tt) end)
        end
        return
    end
    local inMara = M.InMara()
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        if inMara and not M.wasIn then M.OnEnter() end
        M.wasIn = inMara
        M.fight = nil
        M.manual = nil
        M.subWasIn = nil
        if M.HUD and M.HUD.Auto then M.HUD.Auto() end
        return
    end
    if event == "CHAT_MSG_SYSTEM" then
        local msg = S(a1)
        if type(msg) == "string" and msg:find("Maraudon", 1, true) and (msg:find("reset", 1, true) or msg:find("zurückgesetzt", 1, true)) then
            M.FinishRun("Reset")
        end
        return
    end
    if not inMara then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        M.OnOwnCast(a3)
    elseif event == "PLAYER_TARGET_CHANGED" or event == "UNIT_HEALTH" then
        local id = M.UnitNpc("target")
        if id and M.BOSS[id] then
            if S(P(UnitIsDead, "target")) then M.OnBossKill(id); if M.fight == id then M.SetFight(nil) end
            elseif S(P(UnitAffectingCombat, "target")) then M.SetFight(id) end
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        local id = M.UnitNpc("target") or M.UnitNpc("boss1")
        if id and M.BOSS[id] then M.SetFight(id) end
    elseif event == "PLAYER_REGEN_ENABLED" then
        M.SetFight(nil)
    elseif event == "ENCOUNTER_START" then
        local id = M.BossByName(a2)
        if id then M.SetFight(id) end
    elseif event == "ENCOUNTER_END" then
        local id = M.BossByName(a2)
        if id and S(a5) == 1 then M.OnBossKill(id) end
        if id and M.fight == id then M.SetFight(nil) end
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
        M.OnCastStart(a1)
    elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        M.OnCastStop()
    elseif event == "MIRROR_TIMER_START" then
        if S(a1) == "BREATH" then local v = N(a2); M.OnBreath(v and v / 1000 or nil) end
    elseif event == "MIRROR_TIMER_STOP" then
        if S(a1) == "BREATH" then M.OnBreath(nil) end
    elseif event == "LOSS_OF_CONTROL_ADDED" then
        M.SeenFear()
    elseif event == "BAG_UPDATE_DELAYED" then
        if now() - bagT > 3 then bagT = now(); M.SessionUpdate() end
    end
end)

ns.LageRow(function() return M.HomeRow() end)
