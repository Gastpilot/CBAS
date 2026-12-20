-- CBAS - Ruf im Mob-Tooltip (seit 2.39.0)
-- WoW verraet keinem Addon, welcher Mob Ruf gibt. CBAS lernt es: Stirbt dein Ziel und kommt kurz danach
-- "Euer Ruf bei X hat sich um N verbessert", merkt es sich Mob (NPC-ID) -> Fraktion, Menge und deinen Rang.
-- Bleibt der Ruf danach bei weiteren Kills aus, steht im Tooltip "kein Ruf mehr (ab <Rang>)".
-- Leichtgewichtig: nur Ziel-Tod (UNIT_HEALTH nur fuer "target"), keine Kampflog-Auswertung,
-- hoechstens 3000 Mobs, alte Eintraege fliegen nach 180 Tagen raus.
local ADDON, ns = ...
local S = ns.S
local MR = {}
ns.MobRep = MR

MR.WINDOW = 3          -- Sekunden zwischen Tod und Ruf-Meldung
MR.MISS_AFTER = 2      -- so viele Kills ohne Ruf -> "kein Ruf mehr"
MR.MAX = 3000

local function DB()
    ns.db.mobRep = ns.db.mobRep or {}
    ns.db.mobRepName = ns.db.mobRepName or {}
    return ns.db.mobRep, ns.db.mobRepName
end

local function Enabled() return ns.db and ns.db.settings and ns.db.settings.mobRep ~= false end

-- NPC-ID aus der GUID ("Creature-0-xxxx-xxxx-xxxx-<npcID>-<spawn>")
function MR.NpcID(guid)
    guid = S(guid)
    if type(guid) ~= "string" then return nil end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

---------------------------------------------------------------------------
-- Ruf-Meldung lesen: Muster aus den Spieltexten bauen (jede Client-Sprache)
---------------------------------------------------------------------------
local function Pattern(fmt)
    if type(fmt) ~= "string" or fmt == "" then return nil end
    -- Platzhalter zuerst durch Marker ersetzen, dann Sonderzeichen schuetzen, dann Fangmuster einsetzen
    local p = fmt:gsub("%%%d%$s", "\1"):gsub("%%%d%$d", "\2"):gsub("%%s", "\1"):gsub("%%d", "\2"):gsub("%%%.%df", "\3")
    p = p:gsub("([%(%)%.%+%-%*%?%[%]%^%$%%])", "%%%1")
    p = p:gsub("\1", "(.-)"):gsub("\2", "(%%d+)"):gsub("\3", "([%%d%%.]+)")
    return "^" .. p .. "$"
end

local patterns
local function Patterns()
    if patterns then return patterns end
    patterns = {}
    for _, k in ipairs({ "FACTION_STANDING_INCREASED", "FACTION_STANDING_INCREASED_BONUS", "FACTION_STANDING_INCREASED_ACH_BONUS",
        "FACTION_STANDING_INCREASED_DOUBLE_BONUS", "FACTION_STANDING_INCREASED_ACCOUNT_WIDE" }) do
        local p = Pattern(_G[k])
        if p then patterns[#patterns + 1] = p end
    end
    -- Notnagel, falls die Spieltexte fehlen
    patterns[#patterns + 1] = "^Euer Ruf bei der Fraktion (.-) hat sich um (%d+) verbessert"
    patterns[#patterns + 1] = "^Euer Ruf bei (.-) hat sich um (%d+) verbessert"
    patterns[#patterns + 1] = "^Reputation with (.-) increased by (%d+)"
    return patterns
end

function MR.ParseGain(msg)
    msg = S(msg)
    if type(msg) ~= "string" then return nil end
    for _, p in ipairs(Patterns()) do
        local f, n = msg:match(p)
        if f and tonumber(n) then
            f = f:gsub("^['\"„“]", ""):gsub("['\"“”]$", "")
            return f, tonumber(n)
        end
    end
end

---------------------------------------------------------------------------
-- Rang bei einer Fraktion (1 Hasserfuellt ... 8 Ehrfuerchtig), 10 s Cache
---------------------------------------------------------------------------
local standCache, standT = {}, -100
local function ReadStandings()
    wipe(standCache)
    if C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex then
        local ok, n = pcall(C_Reputation.GetNumFactions)
        for i = 1, (ok and n or 0) do
            local ok2, d = pcall(C_Reputation.GetFactionDataByIndex, i)
            if ok2 and type(d) == "table" and d.name and not d.isHeader then standCache[d.name] = d.reaction end
        end
    elseif GetNumFactions and GetFactionInfo then
        local ok, n = pcall(GetNumFactions)
        for i = 1, (ok and n or 0) do
            local ok2, name, _, standing, _, _, _, _, _, isHeader = pcall(GetFactionInfo, i)
            if ok2 and name and not isHeader then standCache[name] = standing end
        end
    end
end

function MR.Standing(faction)
    if not faction then return nil end
    if GetTime() - standT > 10 then standT = GetTime(); pcall(ReadStandings) end
    return standCache[faction]
end

function MR.StandingName(id)
    if not id then return "?" end
    return _G["FACTION_STANDING_LABEL" .. id] or tostring(id)
end

---------------------------------------------------------------------------
-- Kills und Ruf zusammenfuehren
---------------------------------------------------------------------------
local pending          -- letzter Kill { id, name, t }
local seenDead = setmetatable({}, { __mode = "k" })
local seenN, seenG = 0, {}

function MR.OnKill(id, name)
    if not id then return end
    local db, byName = DB()
    local e = db[id] or { n = name, k = 0 }
    e.k = (e.k or 0) + 1
    e.t = time()
    e.n = e.n or name
    db[id] = e
    if name then byName[name] = id end
    local p = { id = id, t = GetTime(), credited = false }
    pending = p
    if C_Timer and C_Timer.After then
        ns.After("MobRep", MR.WINDOW, function() MR.Settle(p) end)
    end
end

-- Kill ohne Ruf-Meldung: bei allen bekannten Fraktionen dieses Mobs "kein Ruf" mitzaehlen
function MR.Settle(p)
    if not p or p.credited then return end
    local e = DB()[p.id]
    if not e then return end
    if e.f and next(e.f) then
        for fac, f in pairs(e.f) do
            f.miss = (f.miss or 0) + 1
            f.missStd = MR.Standing(fac) or f.missStd
        end
    else
        e.z = (e.z or 0) + 1
    end
end

function MR.OnGain(faction, amount)
    local p = pending
    if not p or p.credited or GetTime() - p.t > MR.WINDOW then return end
    p.credited = true
    local e = DB()[p.id]
    if not e then return end
    e.f = e.f or {}
    local f = e.f[faction] or {}
    f.a, f.n, f.t = amount, (f.n or 0) + 1, time()
    f.std = MR.Standing(faction)
    f.miss, f.missStd = 0, nil
    e.f[faction] = f
    e.z = nil
end

-- Ziel gestorben? (nur angreifbare NPCs, die dir gehoeren - fremd getappte geben keinen Ruf)
function MR.CheckTarget()
    if not UnitExists("target") then return end
    if S(UnitIsPlayer("target")) then return end
    if not S(UnitIsDead("target")) then return end
    local guid = S(UnitGUID("target"))
    if not guid or seenG[guid] then return end
    if UnitIsTapDenied and S(UnitIsTapDenied("target")) then return end
    seenG[guid] = true
    seenN = seenN + 1
    if seenN > 200 then seenN = 0; wipe(seenG) end
    MR.OnKill(MR.NpcID(guid), S(UnitName("target")))
end

---------------------------------------------------------------------------
-- Tooltip
---------------------------------------------------------------------------
function MR.Lines(id, name)
    local db, byName = DB()
    local e = (id and db[id]) or (name and byName[name] and db[byName[name]])
    if not e then return nil end
    local out = {}
    if e.f and next(e.f) then
        local list = {}
        for fac, f in pairs(e.f) do list[#list + 1] = { fac = fac, f = f } end
        table.sort(list, function(a, b) return (a.f.t or 0) > (b.f.t or 0) end)
        for i = 1, math.min(2, #list) do
            local fac, f = list[i].fac, list[i].f
            local now = MR.Standing(fac)
            local stopped = (f.miss or 0) >= MR.MISS_AFTER and (not f.missStd or not now or now >= f.missStd)
            if stopped then
                out[#out + 1] = { string.format("Ruf: %s – kein Ruf mehr%s", fac,
                    f.missStd and (" (ab " .. MR.StandingName(f.missStd) .. ")") or ""), 0.56, 0.58, 0.63 }
            else
                out[#out + 1] = { string.format("Ruf: +%d %s%s", f.a or 0, fac,
                    now and ("  |cff8f949f· du: " .. MR.StandingName(now) .. "|r") or ""), 0.33, 0.86, 0.47 }
            end
        end
    elseif (e.z or 0) >= 3 then
        out[#out + 1] = { string.format("Ruf: keiner (%dx getötet)", e.z), 0.56, 0.58, 0.63 }
    end
    return #out > 0 and out or nil
end

local function OnTooltip(tooltip)
    if tooltip ~= GameTooltip or not Enabled() then return end
    local _, unit = tooltip:GetUnit()
    unit = S(unit)
    if not unit or S(UnitIsPlayer(unit)) then return end
    local guid = S(UnitGUID(unit))
    local id = MR.NpcID(guid)
    if not id then return end
    local lines = MR.Lines(id, S(UnitName(unit)))
    if not lines then return end
    for _, l in ipairs(lines) do tooltip:AddLine(l[1], l[2], l[3], l[4]) end
end
MR.OnTooltip = OnTooltip

-- Haushalt: alte Eintraege raus, hoechstens MR.MAX
function MR.Cleanup()
    local db, byName = DB()
    local limit, n = time() - 180 * 86400, 0
    for id, e in pairs(db) do
        if (e.t or 0) < limit then db[id] = nil else n = n + 1 end
    end
    if n > MR.MAX then
        local arr = {}
        for id, e in pairs(db) do arr[#arr + 1] = { id = id, t = e.t or 0 } end
        table.sort(arr, function(a, b) return a.t > b.t end)
        for i = MR.MAX + 1, #arr do db[arr[i].id] = nil end
    end
    for nm, id in pairs(byName) do if not db[id] then byName[nm] = nil end end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ns.TimeFrame(ev, "MobRep")
ev:SetScript("OnEvent", function(_, event, a1) if ns.Off(event) then return end
    if event == "PLAYER_LOGIN" then
        DB()
        if ev.RegisterUnitEvent then pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "target")
        else pcall(ev.RegisterEvent, ev, "UNIT_HEALTH") end
        pcall(ev.RegisterEvent, ev, "PLAYER_TARGET_CHANGED")
        pcall(ev.RegisterEvent, ev, "CHAT_MSG_COMBAT_FACTION_CHANGE")
        pcall(ev.RegisterEvent, ev, "UPDATE_FACTION")
        if TooltipDataProcessor and Enum and Enum.TooltipDataType then
            ns.TooltipPostCall("MobRep", Enum.TooltipDataType.Unit, function(tt) if ns.off then return end pcall(OnTooltip, tt) end)
        end
        if C_Timer and C_Timer.After then ns.After("MobRep", 25, function() pcall(MR.Cleanup) end) end
    elseif not Enabled() then
        return
    elseif event == "UNIT_HEALTH" then
        if S(a1) == "target" and not ns.Busy() then pcall(MR.CheckTarget) end   -- Raid: aus (feuert dauernd)
    elseif event == "PLAYER_TARGET_CHANGED" then
        -- schon totes Ziel anklicken (Pluendern) zaehlt nicht als Kill
        pcall(function()
            local guid = UnitExists("target") and S(UnitGUID("target"))
            if guid and S(UnitIsDead("target")) then seenG[guid] = true end
        end)
    elseif event == "CHAT_MSG_COMBAT_FACTION_CHANGE" then
        local fac, n = MR.ParseGain(a1)
        if fac then standT = -100; pcall(MR.OnGain, fac, n) end
    elseif event == "UPDATE_FACTION" then
        standT = -100
    end
end)
