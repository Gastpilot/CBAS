-- CBAS - Warri: Fury (2x Einhand)
-- Angriffstafel gegen einen Gegner der gewaehlten Stufe, von HINTEN (keine Paraden/Blocks):
--   Faehigkeiten (gelb): Verfehlen 8 % (Boss) - Treffer, Ausweichen 6,5 % - Waffenkunde, Rest Krit/Treffer
--   Auto-Angriffe (weiss): Verfehlen + 19 % Zwei-Waffen-Strafe (27 % Boss), Ausweichen,
--     gestreifte Schlaege (Boss 40 %), Krit, Treffer. Nebenhand zusaetzlich - Furious Precision.
-- Zahlen: Icy Veins "Forever Fury Warrior Stat Priority" (Okt./Nov. 2026).
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local S = ns.S

TK.DW_PENALTY = 19
TK.BERSERKER_ID = 2458

local function call(f, ...)
    if type(f) ~= "function" then return nil end
    local r = { pcall(f, ...) }
    if not r[1] then return nil end
    table.remove(r, 1)
    return r
end

local function Loc(link)
    if not link then return nil end
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local r = call(f, link)
    return r and r[4]
end
local ONEH = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true }

-- Furious Precision: bis 10 % Treffer nur fuer die Nebenhand (4/7/10 je Rang)
local FP_WORDS = { "furious precision", "wütende präzision", "rasende präzision" }
local FP_HIT = { 4, 7, 10 }
function TK.FuriousPrecision()
    if not (GetNumTalentTabs and GetNumTalents and GetTalentInfo) then return 0, nil end
    local n = call(GetNumTalentTabs)
    for tab = 1, (n and S(n[1]) or 0) do
        local c = call(GetNumTalents, tab)
        for i = 1, (c and S(c[1]) or 0) do
            local t = call(GetTalentInfo, tab, i)
            local name, rank = t and S(t[1]), t and S(t[5])
            if type(name) == "string" then
                local l = name:lower()
                for _, w in ipairs(FP_WORDS) do
                    if l == w then
                        rank = tonumber(rank) or 0
                        return FP_HIT[rank] or (rank > 0 and FP_HIT[#FP_HIT] or 0), rank
                    end
                end
            end
        end
    end
    return 0, nil
end

function TK.FuryStats()
    local s = TK.Stats()
    local mh = GetInventoryItemLink and GetInventoryItemLink("player", 16)
    local oh = GetInventoryItemLink and GetInventoryItemLink("player", 17)
    s.mhLink, s.ohLink = mh, oh
    s.mhLoc, s.ohLoc = Loc(mh), Loc(oh)
    s.dw = (s.mhLoc and ONEH[s.mhLoc] and s.ohLoc and ONEH[s.ohLoc]) and true or false
    local sp = call(UnitAttackSpeed, "player")
    s.mhSpeed, s.ohSpeed = sp and S(sp[1]), sp and S(sp[2])
    s.fp, s.fpRank = TK.FuriousPrecision()
    return s
end

function TK.InBerserker()
    if not (GetShapeshiftForm and GetShapeshiftFormInfo) then return nil end
    local f = call(GetShapeshiftForm)
    f = f and S(f[1])
    if not f or f == 0 then return false end
    local info = call(GetShapeshiftFormInfo, f)
    local id = info and S(info[4])
    if id == TK.BERSERKER_ID then return true end
    local nm = id and ((C_Spell and C_Spell.GetSpellName and call(C_Spell.GetSpellName, id)) or call(GetSpellInfo, id))
    nm = nm and S(nm[1])
    if type(nm) == "string" then return nm:lower():find("berserker", 1, true) ~= nil end
    return nil
end

-- Tafel fuer eine Angriffsart. kind: "yellow", "mh", "oh"
function TK.FuryTable(s, L, kind)
    local o = TK.Offense(L, s.level)
    local miss = o.miss
    if kind ~= "yellow" and s.dw then miss = miss + TK.DW_PENALTY end
    local hit = s.hit + ((kind == "oh") and (s.fp or 0) or 0)
    local raw = {
        miss = math.max(0, miss - hit),
        dodge = math.max(0, o.dodge - s.exp),
        glance = (kind == "yellow") and 0 or o.glance,
        crit = math.max(0, s.crit),
    }
    local t, left = { raw = raw }, 100
    for _, k in ipairs({ "miss", "dodge", "glance", "crit" }) do
        local v = math.min(raw[k], left)
        t[k] = v
        left = left - v
    end
    t.hit = left
    t.cap = miss
    return t
end

function TK.FuryBreakpoints(s, L)
    L = L or TK.TargetLevel(s)
    local o = TK.Offense(L, s.level)
    local list = {}
    local function add(e) list[#list + 1] = e end
    local white = o.miss + (s.dw and TK.DW_PENALTY or 0)
    add({ key = "hit", name = "Treffer (Fähigkeiten)", now = TK.Pct(s.hit), goal = TK.Pct(o.miss), ok = s.hit >= o.miss - 0.001,
        miss = s.hit >= o.miss - 0.001 and "erreicht" or ("noch " .. TK.Pct(o.miss - s.hit)),
        why = "Blutdurst, Wirbelwind und Co. verfehlen einen Gegner der Stufe " .. L .. " ohne Treffer zu " .. TK.Pct(o.miss) .. ". Das ist der wichtigste Cap." })
    add({ key = "white", name = "Treffer (Auto-Angriffe)", now = TK.Pct(s.hit), goal = TK.Pct(white), ok = s.hit >= white - 0.001, info = s.hit < white,
        miss = s.hit >= white - 0.001 and "erreicht" or ("noch " .. TK.Pct(white - s.hit) .. " – Bonus, kein Muss"),
        why = "Mit zwei Waffen bekommen die weißen Schläge beider Hände " .. TK.DW_PENALTY .. " % Verfehl-Strafe (zusammen " .. TK.Pct(white) .. " gegen Stufe " .. L .. "). Treffer über dem Fähigkeiten-Cap hilft hier weiter, ist aber selten das Wichtigste." })
    local ohHit = s.hit + (s.fp or 0)
    add({ key = "oh", name = "Nebenhand mit Furious Precision", now = TK.Pct(ohHit), goal = TK.Pct(white), ok = ohHit >= white - 0.001, info = true,
        miss = (s.fpRank and s.fpRank > 0) and ("Talent " .. s.fpRank .. "/3: +" .. TK.Pct(s.fp, 0)) or "Talent nicht gefunden",
        why = "Furious Precision gibt bis zu 10 % Treffer – aber nur für die Nebenhand. Für Fähigkeiten zählt es nicht." })
    add({ key = "exp", name = "Waffenkunde (von hinten)", now = TK.Pct(s.exp), goal = TK.Pct(o.dodge), ok = s.exp >= o.dodge - 0.001,
        miss = s.exp >= o.dodge - 0.001 and (s.exp > o.dodge + 0.5 and "über der Grenze – bringt von hinten nichts" or "erreicht") or ("noch " .. TK.Pct(o.dodge - s.exp)),
        why = "Von hinten kann der Boss nur ausweichen (nicht parieren/blocken). Bei " .. TK.Pct(o.dodge) .. " Waffenkunde ist Ausweichen weg; mehr bringt von hinten nichts." })
    local tw = TK.FuryTable(s, L, "mh")
    local critCap = 100 - tw.raw.miss - tw.raw.dodge - tw.raw.glance
    add({ key = "critcap", name = "Krit-Cap (weiße Schläge)", now = TK.Pct(s.crit), goal = TK.Pct(critCap), ok = s.crit < critCap,
        miss = s.crit < critCap and ("noch " .. TK.Pct(critCap - s.crit) .. " Luft") or "darüber – Krit verpufft bei Auto-Angriffen",
        why = "Weiße Schläge können nur so oft kritisch treffen, wie in der Tafel Platz ist: 100 % minus Verfehlen, Ausweichen und " .. TK.Pct(o.glance, 0) .. " gestreifte Schläge. Mehr Treffer hebt den Cap an." })
    local wtxt = s.dw and ("Haupthand " .. (s.mhSpeed and (string.format("%.2f", s.mhSpeed):gsub("%.", ",")) or "?") .. " · Nebenhand " .. (s.ohSpeed and (string.format("%.2f", s.ohSpeed):gsub("%.", ",")) or "?"))
        or (s.shield and "Schild angelegt" or "keine zwei Einhänder")
    add({ key = "weap", name = "Waffen", now = s.dw and "2× Einhand" or "–", goal = "2× Einhand", ok = s.dw, info = s.dw,
        miss = wtxt,
        why = "Wut pro Schlag hängt in Forever nur vom Tempo ab: Haupthand Tempo × 3,46, Nebenhand Tempo × 1,73. Wähle Waffen trotzdem nach Schaden, nicht nur nach Tempo." })
    return list
end

local BUFFS_FURY = {
    { name = "Fläschchen", words = { "fläschchen", "flask" } },
    { name = "Elixier", words = { "elixier", "elixir" } },
    { name = "Essen (Satt)", words = { "satt", "well fed" } },
    { name = "Schlachtruf", words = { "schlachtruf", "battle shout" } },
    { name = "Segen der Macht", words = { "der macht", "of might" } },
    { name = "Segen der Könige", words = { "könige", "kings" } },
    { name = "Mal/Gabe der Wildnis", words = { "der wildnis", "of the wild" } },
}
local TAL_FURY = {
    { name = "Blutdurst", words = { "bloodthirst", "blutdurst" } },
    { name = "Schlaghagel", words = { "flurry", "schlaghagel" } },
    { name = "Grausamkeit", words = { "cruelty", "grausamkeit" } },
    { name = "Durchbohren", words = { "impale", "durchbohren" } },
    { name = "Tiefe Wunden", words = { "deep wounds", "tiefe wunden" } },
    { name = "Furious Precision", words = FP_WORDS },
}

local function Has(names, words)
    for _, n in ipairs(names) do
        local l = n:lower()
        for _, w in ipairs(words) do if l:find(w, 1, true) then return n end end
    end
end

function TK.FuryReady(s)
    local out = {}
    local function add(state, text, tip) out[#out + 1] = { state = state, text = text, tip = tip } end
    local b = TK.InBerserker()
    if b == true then add("ok", "Berserkerhaltung")
    elseif b == false then add("warn", "Nicht in Berserkerhaltung", "In der Gruppe ist Berserkerhaltung für Fury rein positiv (mehr Krit).") end
    if s.dw then add("ok", "Zwei Einhänder") else add("bad", s.shield and "Schild statt Nebenhand" or "Keine zwei Einhänder", "Fury spielt hier mit zwei Einhandwaffen.") end
    local names = TK.AuraNames()
    local miss = {}
    for _, bf in ipairs(BUFFS_FURY) do
        if Has(names, bf.words) then add("ok", bf.name) else miss[#miss + 1] = bf.name end
    end
    if #miss > 0 then add("dim", "fehlt: " .. table.concat(miss, ", "), "Fläschchen, Elixier und Essen nimmst du selbst; Schlachtruf, Macht, Könige und Wildnis kommen aus der Gruppe.") end
    if Has(names, TK.SALV) then add("ok", "Segen der Rettung", "Für DD gut: weniger Bedrohung.") end
    local _, _, missE, _, repair = TK.Gear("fury")
    if missE > 0 then add("warn", missE .. (missE == 1 and " Verzauberung fehlt" or " Verzauberungen fehlen"), "Details unter Warri › Fury-Ausrüstung.")
    else add("ok", "Alle Pflicht-Verzauberungen drauf") end
    if repair and repair < 0.3 then add(repair < 0.1 and "bad" or "warn", "Reparieren! (" .. math.floor(repair * 100 + 0.5) .. " %)") end
    -- Kern-Talente
    if GetNumTalentTabs and GetNumTalents and GetTalentInfo then
        local gaps = {}
        local n = call(GetNumTalentTabs)
        for tab = 1, (n and S(n[1]) or 0) do
            local c = call(GetNumTalents, tab)
            for i = 1, (c and S(c[1]) or 0) do
                local t = call(GetTalentInfo, tab, i)
                local name, rank, max = t and S(t[1]), t and S(t[5]), t and S(t[6])
                if type(name) == "string" and type(rank) == "number" and type(max) == "number" and rank < max then
                    local l = name:lower()
                    for _, tf in ipairs(TAL_FURY) do
                        for _, w in ipairs(tf.words) do if l == w then gaps[#gaps + 1] = tf.name .. " " .. rank .. "/" .. max end end
                    end
                end
            end
        end
        if #gaps > 0 then add("dim", "Talente: " .. table.concat(gaps, ", ", 1, math.min(3, #gaps)), "Wichtige Fury-Talente, die noch nicht voll sind.") end
    end
    return out
end

-- Lage-Zeile in DD-Skillung
local cache, cacheT = nil, 0
function TK.FuryHomeRow()
    if not TK.db().home then return nil end
    if not TK.IsWarrior() then return nil end
    if not TK.SpecRole or TK.SpecRole() ~= "fury" then return nil end
    local now = GetTime and GetTime() or 0
    if cache and now - cacheT < 10 then return cache end
    local s = TK.FuryStats()
    local L = TK.TargetLevel(s)
    local o = TK.Offense(L, s.level)
    local Hx = ns.T.HEX
    local r = { cat = "Warri · Fury", target = "fury" }
    local _, _, missE, _, repair = TK.Gear("fury")
    local extra = {}
    if not s.dw then extra[#extra + 1] = Hx.bad .. "keine zwei Einhänder|r" end
    if missE > 0 then extra[#extra + 1] = Hx.warn .. missE .. " Verz. fehlen|r" end
    if repair and repair < 0.3 then extra[#extra + 1] = Hx.bad .. "reparieren|r" end
    if s.hit < o.miss - 0.001 then
        r.prio, r.state = 85, "warn"
        r.title = "Noch " .. TK.Pct(o.miss - s.hit) .. " Treffer bis zum Fähigkeiten-Cap"
    else
        r.prio, r.state = 35, "ok"
        r.title = "Treffer-Cap für Fähigkeiten erreicht"
    end
    r.detail = Hx.dim .. "Treffer |r" .. TK.Pct(s.hit) .. Hx.dim .. "/" .. TK.Pct(o.miss) .. "  ·  Waffenkunde |r" .. TK.Pct(s.exp) .. Hx.dim .. "/" .. TK.Pct(o.dodge)
        .. "  ·  Krit |r" .. TK.Pct(s.crit) .. (#extra > 0 and ("  ·  " .. table.concat(extra, " · ")) or "")
    cache, cacheT = r, now
    return r
end
function TK.FuryDirty() cache = nil end
