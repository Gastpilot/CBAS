-- CBAS - Tank-Helfer (Krieger, geht aber fuer jeden Schildtraeger)
-- Liest die eigenen Werte live aus dem Spiel und rechnet die Kampftafel gegen
-- einen Gegner der gewaehlten Stufe (Standard: Boss = eigene Stufe + 3).
-- Formeln wie in Classic (Forever baut darauf auf):
--   * je Punkt Verteidigung ueber dem Angriffswert des Gegners: +0,04 % Verfehlen/
--     Ausweichen/Parieren/Blocken, -0,04 % Krit
--   * Krit-immun gegen Stufe L: Verteidigung >= 5*L + 125 (Boss 63: 440)
--   * Schmetterschlaege: nur Gegner 3+ Stufen hoeher, 15 %, nicht durch Verteidigung senkbar
--   * Unschmetterbar: Verfehlen + Ausweichen + Parieren + Blocken >= 100 % (gegen diese Stufe)
--   * Ruestung: Schaden - A / (A + 400 + 85*L), hoechstens 75 % (Boss: 17 265)
--   * eigene Angriffe von vorn gegen Boss: 8 % Verfehlen, 6,5 % Ausweichen, 14 % Parieren,
--     weisse Schlaege 40 % gestreift (Werte von Icy Veins fuer Forever, Stand Okt. 2026)
-- Alles nur bei offener Ansicht bzw. fuer die Lage-Zeile (gedrosselt).
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = {}
ns.Tank = TK
local S = ns.S

TK.SHIELD_BLOCK = 75      -- Schildblock: +75 % Blocken (Forever: bis zu 7 s, 2 Aufladungen)
TK.CRUSH = 15             -- Schmetterschlag-Chance gegen Gegner >= 3 Stufen hoeher

function TK.db()
    local s = ns.db.settings
    s.tank = s.tank or {}
    local t = s.tank
    if t.diff == nil then t.diff = 3 end
    if t.home == nil then t.home = true end
    return t
end

local function num(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(f, ...)
    if not ok then return nil end
    return S(a), S(b), S(c), S(d)
end

function TK.IsWarrior()
    if not UnitClass then return false end
    local _, file = UnitClass("player")
    return file == "WARRIOR"
end

-- Komma statt Punkt
function TK.Pct(v, dec)
    if v == nil then return "?" end
    return (string.format("%." .. (dec or 1) .. "f", v):gsub("%.", ",")) .. " %"
end
function TK.Num(v)
    if v == nil then return "?" end
    v = math.floor(v + 0.5)
    local s = tostring(math.abs(v)):reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
    return (v < 0 and "-" or "") .. s
end

---------------------------------------------------------------------------
-- Werte lesen
---------------------------------------------------------------------------
local CR_DEFENSE, CR_HIT_MELEE, CR_EXPERTISE = 2, 6, 24

function TK.HasShield()
    if not GetInventoryItemLink then return false end
    local link = GetInventoryItemLink("player", 17)
    if not link then return false end
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not f then return false end
    local ok, _, _, _, loc = pcall(f, link)
    return ok and loc == "INVTYPE_SHIELD"
end

-- im Kampf koennen Werte "secret" sein: dann den letzten bekannten Wert nehmen
local last = {}
local function keep(k, v)
    if v ~= nil then last[k] = v return v end
    return last[k]
end

function TK.Stats()
    local s = {}
    s.level = num(UnitLevel, "player") or 60
    s.hp = keep("hp", num(UnitHealthMax, "player")) or 0
    local _, sta = num(UnitStat, "player", 3)
    s.sta = sta
    local _, str = num(UnitStat, "player", 1)
    local _, agi = num(UnitStat, "player", 2)
    s.str, s.agi = str, agi
    local _, armor = num(UnitArmor, "player")
    s.armor = keep("armor", armor) or 0
    -- Verteidigung: Grundwert + Bonus (Ausruestung, Talente)
    local base, mod = num(UnitDefense, "player")
    if base then last.defBase, last.defMod = base, mod elseif last.defBase then base, mod = last.defBase, last.defMod end
    if not base then
        base = 5 * s.level
        mod = num(GetCombatRatingBonus, CR_DEFENSE) or 0
    end
    s.defBase, s.defMod = base, mod or 0
    s.def = base + (mod or 0)
    s.dodge = keep("dodge", num(GetDodgeChance)) or 0
    s.parry = keep("parry", num(GetParryChance)) or 0
    s.shield = TK.HasShield()
    s.block = s.shield and (keep("block", num(GetBlockChance)) or 0) or 0
    s.blockValue = s.shield and num(GetShieldBlock) or nil
    -- Trefferchance: Classic-Wert + ggf. Wertung
    local hit = num(GetHitModifier) or 0
    local hr = num(GetCombatRatingBonus, CR_HIT_MELEE) or 0
    s.hit = hit + hr
    local exp = num(GetExpertisePercent)
    if not exp then
        local e = num(GetExpertise)
        exp = e and e * 0.25 or (num(GetCombatRatingBonus, CR_EXPERTISE) or 0)
    end
    s.exp = exp or 0
    s.crit = keep("crit", num(GetCritChance)) or 0
    local apb, app, apn = num(UnitAttackPower, "player")
    s.ap = apb and (apb + (app or 0) + (apn or 0)) or nil
    return s
end

---------------------------------------------------------------------------
-- Kampftafel: was trifft dich (Gegner der Stufe L, von vorn)
---------------------------------------------------------------------------
function TK.TargetLevel(s)
    return (s and s.level or 60) + (TK.db().diff or 3)
end

-- Rueckgabe: Tafel {miss,dodge,parry,block,crit,crush,hit} in %, mit Verdraengung
function TK.Table(s, L, shieldBlock)
    local P = s.level
    local adj = 0.2 * (L - P)                -- Anzeige gilt gegen gleiche Stufe
    local defDelta = s.def - 5 * L
    local raw = {
        miss  = math.max(0, 5 + defDelta * 0.04),
        dodge = math.max(0, s.dodge - adj),
        parry = math.max(0, s.parry - adj),
        block = s.shield and math.max(0, s.block - adj + (shieldBlock and TK.SHIELD_BLOCK or 0)) or 0,
        crit  = math.max(0, 5 - defDelta * 0.04),
        crush = (L - P >= 3) and TK.CRUSH or 0,
    }
    local order = { "miss", "dodge", "parry", "block", "crit", "crush" }
    local t, left = { raw = raw }, 100
    for _, k in ipairs(order) do
        local v = math.min(raw[k], left)
        t[k] = v
        left = left - v
    end
    t.hit = left
    t.avoid = raw.miss + raw.dodge + raw.parry + raw.block
    return t
end

-- eigene Angriffe von vorn gegen Stufe L
function TK.Offense(L, P)
    local d = math.max(0, L - P)
    local skill = 5 * d
    local miss = skill <= 10 and (5 + skill * 0.1) or (5 + skill * 0.2)
    local dodge = 5 + skill * 0.1
    local parry = d >= 3 and 14 or (5 + skill * 0.1)
    local glance = 10 + d * 10
    return { miss = miss, dodge = dodge, parry = parry, glance = glance }
end

function TK.ArmorDR(armor, L)
    local k = 400 + 85 * L
    return math.min(75, 100 * armor / (armor + k)), 3 * k
end

---------------------------------------------------------------------------
-- Grenzen (Breakpoints)
---------------------------------------------------------------------------
-- je Eintrag: key, name, now, goal, ok, missing (Text), why
function TK.Breakpoints(s, L)
    L = L or TK.TargetLevel(s)
    local P = s.level
    local list = {}
    local function add(e) list[#list + 1] = e end
    -- 1. Krit-immun
    local defGoal = 5 * L + 125
    add({ key = "def", name = "Verteidigung (Krit-immun)", now = TK.Num(s.def), goal = TK.Num(defGoal),
        ok = s.def >= defGoal, miss = s.def < defGoal and ("noch " .. TK.Num(defGoal - s.def) .. " Verteidigung") or "erreicht",
        why = "Gegner der Stufe " .. L .. " treffen dich kritisch, bis du " .. defGoal .. " Verteidigung hast. Jeder Punkt über "
            .. (5 * L) .. " senkt die Krit-Chance um 0,04 %. Schildblock deckt die Lücke nur, solange er läuft." })
    -- 2. Unschmetterbar
    local t0 = TK.Table(s, L, false)
    local t1 = TK.Table(s, L, true)
    if L - P >= 3 then
        local okB = t0.avoid >= 100
        add({ key = "crush", name = "Unschmetterbar", now = TK.Pct(t0.avoid), goal = "100 %",
            ok = okB, partial = (not okB) and t1.avoid >= 100,
            miss = okB and "auch ohne Schildblock" or (t1.avoid >= 100 and "nur mit Schildblock" or ("noch " .. TK.Pct(100 - t1.avoid) .. " (mit Schildblock)")),
            why = "Schmetterschläge (+50 % Schaden, " .. TK.CRUSH .. " %) kommen nur von Gegnern 3+ Stufen höher. Weg sind sie erst, wenn Verfehlen + Ausweichen + Parieren + Blocken zusammen 100 % ergeben. Schildblock (+" .. TK.SHIELD_BLOCK .. " % Blocken) schafft das meist – nur während er läuft." })
    end
    -- 3. Trefferchance / Waffenkunde (Bedrohung)
    local o = TK.Offense(L, P)
    add({ key = "hit", name = "Trefferchance", now = TK.Pct(s.hit), goal = TK.Pct(o.miss), ok = s.hit >= o.miss - 0.001,
        miss = s.hit >= o.miss - 0.001 and (s.hit > o.miss + 1 and "über der Grenze" or "erreicht") or ("noch " .. TK.Pct(o.miss - s.hit)),
        why = "Mit Waffe und Schild verfehlst du einen Gegner der Stufe " .. L .. " zu " .. TK.Pct(o.miss) .. ". Verfehlte Schläge machen keine Bedrohung und keine Wut. Mehr als die Grenze bringt nichts." })
    add({ key = "expD", name = "Waffenkunde (Ausweichen)", now = TK.Pct(s.exp), goal = TK.Pct(o.dodge), ok = s.exp >= o.dodge - 0.001,
        miss = s.exp >= o.dodge - 0.001 and "erreicht" or ("noch " .. TK.Pct(o.dodge - s.exp)),
        why = "Waffenkunde senkt, wie oft der Gegner ausweicht oder pariert. Ausweichen ist bei " .. TK.Pct(o.dodge) .. " weg." })
    add({ key = "expP", name = "Waffenkunde (Parieren)", now = TK.Pct(s.exp), goal = TK.Pct(o.parry), ok = s.exp >= o.parry - 0.001,
        miss = s.exp >= o.parry - 0.001 and "erreicht" or ("noch " .. TK.Pct(o.parry - s.exp)),
        why = "Von vorn pariert ein Gegner der Stufe " .. L .. " " .. TK.Pct(o.parry) .. " deiner Schläge. Jede Parade des Bosses beschleunigt außerdem seinen nächsten Schlag gegen dich (bis zu 40 %)." })
    -- 4. Ruestung
    local dr, cap = TK.ArmorDR(s.armor, L)
    add({ key = "armor", name = "Rüstung (75 %)", now = TK.Num(s.armor), goal = TK.Num(cap), ok = s.armor >= cap,
        miss = TK.Pct(dr) .. " weniger Schaden", info = true,
        why = "Rüstung senkt körperlichen Schaden: " .. TK.Num(s.armor) .. " Rüstung gegen Stufe " .. L .. " = " .. TK.Pct(dr) .. ". Höchstens 75 % (" .. TK.Num(cap) .. " Rüstung) – das erreicht praktisch niemand." })
    -- 5. Krit-Cap (weisse Schlaege)
    local critCap = 100 - math.max(0, o.miss - s.hit) - math.max(0, o.dodge - s.exp) - math.max(0, o.parry - s.exp) - o.glance
    add({ key = "critcap", name = "Krit-Cap (weiße Schläge)", now = TK.Pct(s.crit), goal = TK.Pct(critCap), ok = s.crit < critCap,
        miss = s.crit < critCap and ("noch " .. TK.Pct(critCap - s.crit) .. " Luft") or "darüber – Krit verpufft",
        why = "Automatische Schläge können nur so oft kritisch treffen, wie in der Tafel Platz ist: 100 % minus Verfehlen, Ausweichen, Parieren (je nach deiner Trefferchance/Waffenkunde) und " .. TK.Pct(o.glance, 0) .. " gestreifte Schläge. Fähigkeiten (Schildschlag, Rache) streifen nie." })
    return list, t0, t1
end

---------------------------------------------------------------------------
-- Ausruestung
---------------------------------------------------------------------------
TK.SLOTS = {
    { id = 1, name = "Kopf", ench = "opt", tip = "Arkanum (z. B. +100 Leben) oder Ruf-Verzauberung mit Verteidigung" },
    { id = 2, name = "Hals", ench = "yes", tip = "+5 Stärke oder +5 Beweglichkeit (neu in Forever)" },
    { id = 3, name = "Schultern", ench = "opt", tip = "Ruf-Verzauberung (Ausdauer/Verteidigung)" },
    { id = 15, name = "Rücken", ench = "yes", tip = "+70 Rüstung oder +3 Beweglichkeit" },
    { id = 5, name = "Brust", ench = "yes", tip = "+100 Leben oder +4 alle Werte" },
    { id = 9, name = "Handgelenke", ench = "yes", tip = "+9 Ausdauer" },
    { id = 10, name = "Hände", ench = "yes", tip = "+7 Beweglichkeit" },
    { id = 6, name = "Taille" },
    { id = 7, name = "Beine", ench = "opt", tip = "Arkanum (wie Kopf)" },
    { id = 8, name = "Füße", ench = "yes", tip = "+7 Ausdauer oder +7 Beweglichkeit" },
    { id = 11, name = "Ring 1" },
    { id = 12, name = "Ring 2" },
    { id = 13, name = "Schmuck 1" },
    { id = 14, name = "Schmuck 2" },
    { id = 16, name = "Waffe", ench = "yes", tip = "Kreuzfahrer oder Beweglichkeit" },
    { id = 17, name = "Schild", ench = "yes", tip = "+7 Ausdauer" },
    { id = 18, name = "Fernkampf" },
}
-- Fury: andere Verzauberungs-Tipps, Haupt-/Nebenhand statt Waffe/Schild
TK.SLOTS_FURY = {}
local FURY_TIP = { [1] = "Arkanum (z. B. +1 % Tempo) oder Ruf-Verzauberung", [3] = "Ruf-Verzauberung (Angriffskraft)",
    [15] = "+3 Beweglichkeit", [5] = "+4 alle Werte", [9] = "+9 Stärke", [10] = "+7 Stärke oder +7 Beweglichkeit",
    [7] = "Arkanum (wie Kopf)", [8] = "+7 Beweglichkeit", [16] = "Kreuzfahrer", [17] = "Kreuzfahrer" }
for _, sl in ipairs(TK.SLOTS) do
    local c = { id = sl.id, name = sl.name, ench = sl.ench, tip = FURY_TIP[sl.id] or sl.tip }
    if sl.id == 16 then c.name = "Haupthand" end
    if sl.id == 17 then c.name = "Nebenhand" end
    TK.SLOTS_FURY[#TK.SLOTS_FURY + 1] = c
end
function TK.SlotsFor(role)
    local R = TK.ROLES and TK.ROLES[role]
    if R and R.slots then return R.slots end
    return role == "fury" and TK.SLOTS_FURY or TK.SLOTS
end

-- Werte-Schluessel aus GetItemStats auf Kurznamen abbilden
local STAT_KEYS = {
    { "DAMAGE_PER_SECOND", "wdps" }, { "ATTACK_POWER", "ap" },
    { "STAMINA", "sta" }, { "DEFENSE", "def" }, { "DODGE", "dodge" }, { "PARRY", "parry" },
    { "BLOCK_VALUE", "bv" }, { "BLOCK", "block" }, { "RESISTANCE0", "armor" }, { "HIT", "hit" },
    { "EXPERTISE", "exp" }, { "STRENGTH", "str" }, { "AGILITY", "agi" }, { "CRIT", "crit" }, { "INTELLECT", "int" },
}
TK.STAT_SHORT = { wdps = "DPS", ap = "AP", sta = "Ausd.", def = "Vert.", dodge = "Ausw.", parry = "Par.", block = "Block", bv = "Blockw.",
    armor = "Rüst.", hit = "Treff.", exp = "Wfk.", str = "Stä.", agi = "Bew.", crit = "Krit", int = "Int." }
TK.STAT_ORDER = { "sta", "def", "dodge", "parry", "block", "bv", "armor", "hit", "exp", "str", "agi", "crit", "ap", "wdps" }
TK.STAT_ORDER_FURY = { "wdps", "hit", "exp", "crit", "str", "agi", "ap", "sta" }
local TANKY = { sta = true, def = true, dodge = true, parry = true, block = true, bv = true }

-- "Anlegen:"-Effekte aus dem Tooltip-Text (de/en), nur Werte mit fester Zahl
local EQUIP_PAT = {
    def = { "verteidigung um (%d+)", "%+(%d+) verteidigung", "defense %+(%d+)", "defense by (%d+)", "%+(%d+) defense" },
    bv  = { "blockwert[^%d]-(%d+)", "%+(%d+) blockwert", "block value[^%d]-(%d+)", "%+(%d+) block value" },
}
local statCache, statN = {}, 0
local function TooltipExtra(link, out)
    if not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then return end
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return end
    for _, ln in ipairs(data.lines) do
        local t = S(ln.leftText)
        if type(t) == "string" and t ~= "" then
            local l = t:lower()
            for key, pats in pairs(EQUIP_PAT) do
                if not out[key] then
                    for _, pt in ipairs(pats) do
                        local n = tonumber(l:match(pt))
                        if n then out[key] = n; break end
                    end
                end
            end
        end
    end
end

function TK.ItemStats(link)
    if not link then return {} end
    local c = statCache[link]
    if c then return c end
    local f = (C_Item and C_Item.GetItemStats) or GetItemStats
    local out = {}
    local got = false
    if f then
        local ok, st = pcall(f, link)
        if ok and type(st) == "table" then
            for key, v in pairs(st) do
                if type(key) == "string" and type(v) == "number" then
                    got = true
                    for _, m in ipairs(STAT_KEYS) do
                        if key:find(m[1], 1, true) then
                            out[m[2]] = (out[m[2]] or 0) + v
                            break
                        end
                    end
                end
            end
        end
    end
    TooltipExtra(link, out)
    -- nur merken, wenn das Spiel die Daten schon hatte (sonst beim naechsten Mal neu)
    if got or next(out) then
        if statN > 300 then statCache, statN = {}, 0 end
        statCache[link] = out
        statN = statN + 1
    end
    return out
end

local function Enchant(link)
    local e = link and link:match("item:%-?%d+:(%-?%d*)")
    e = tonumber(e)
    return e and e > 0 and e or nil
end
TK.Enchant = Enchant

local DPSY = { hit = true, exp = true, crit = true, str = true, agi = true, ap = true, wdps = true }
function TK.Gear(role)
    local rows, sum = {}, {}
    local missing, missOpt, repair = 0, 0, nil
    for _, sl in ipairs(TK.SlotsFor(role)) do
        local r = { slot = sl }
        local link = GetInventoryItemLink and GetInventoryItemLink("player", sl.id)
        r.link = link
        if link then
            local name, _, q, ilvl = nil, nil, nil, nil
            if GetItemInfo then
                local ok, a, _, c, d = pcall(GetItemInfo, link)
                if ok then name, q, ilvl = a, c, d end
            end
            local dl = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
            if dl then local ok, v = pcall(dl, link); if ok and v then ilvl = v end end
            r.name = name or link:match("%[(.-)%]") or "?"
            r.quality, r.ilvl = q, ilvl
            r.stats = TK.ItemStats(link)
            for k, v in pairs(r.stats) do sum[k] = (sum[k] or 0) + v end
            r.enchant = Enchant(link)
            local skip17 = sl.id == 17 and ((role ~= "fury" and not TK.HasShield()) or (role == "fury" and TK.HasShield()))
            if sl.ench == "yes" and not r.enchant and not skip17 then missing = missing + 1; r.needEnchant = true end
            if sl.ench == "opt" and not r.enchant then missOpt = missOpt + 1; r.optEnchant = true end
            local tanky = false
            for k in pairs((TK.ROLES and TK.ROLES[role] and TK.ROLES[role].useful) or (role == "fury" and DPSY or TANKY)) do if r.stats[k] then tanky = true end end
            r.tanky = tanky
            if GetInventoryItemDurability then
                local ok, cur, max = pcall(GetInventoryItemDurability, sl.id)
                if ok and cur and max and max > 0 then
                    r.dur = cur / max
                    if not repair or r.dur < repair then repair = r.dur end
                end
            end
        end
        rows[#rows + 1] = r
    end
    return rows, sum, missing, missOpt, repair
end

---------------------------------------------------------------------------
-- Bereit? Haltung, Schild, Buffs, Verbrauchsgueter, Talente
---------------------------------------------------------------------------
local function AuraNames()
    local names = {}
    for i = 1, 40 do
        local name
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            if ok and a then name = S(a.name) elseif not ok or not a then break end
        elseif UnitBuff then
            local ok, n = pcall(UnitBuff, "player", i)
            name = ok and S(n) or nil
            if not name then break end
        else
            break
        end
        if type(name) == "string" then names[#names + 1] = name end
    end
    return names
end
TK.AuraNames = AuraNames

local function Has(names, words)
    for _, n in ipairs(names) do
        local l = n:lower()
        for _, w in ipairs(words) do if l:find(w, 1, true) then return n end end
    end
end

TK.BUFFS = {
    { key = "flask", name = "Fläschchen", words = { "fläschchen", "flask" } },
    { key = "elixir", name = "Elixier", words = { "elixier", "elixir" } },
    { key = "food", name = "Essen (Satt)", words = { "satt", "well fed" } },
    { key = "fort", name = "Seelenstärke", words = { "seelenstärke", "fortitude" } },
    { key = "motw", name = "Mal/Gabe der Wildnis", words = { "der wildnis", "of the wild" } },
    { key = "kings", name = "Segen der Könige", words = { "könige", "kings" } },
    { key = "shout", name = "Schlachtruf", words = { "schlachtruf", "battle shout" } },
}
TK.SALV = { "rettung", "salvation" }

TK.TALENTS = {
    { key = "anti", name = "Vorahnung", words = { "anticipation", "vorahnung" }, why = "+20 Verteidigung bei 5/5" },
    { key = "spec", name = "Schildspezialisierung", words = { "shield specialization", "schildspezialisierung" }, why = "+5 % Blocken, Wut beim Blocken" },
    { key = "tough", name = "Zähigkeit", words = { "toughness", "zähigkeit" }, why = "mehr Rüstung aus Ausrüstung" },
    { key = "mod", name = "Meister der Verteidigung", words = { "master of defense", "meister der verteidigung" }, why = "Wut bei Ausweichen/Parieren mit Schild" },
    { key = "defi", name = "Trotz", words = { "defiance", "trotz" }, why = "mehr Bedrohung in Verteidigungshaltung" },
    { key = "last", name = "Letztes Gefecht", words = { "last stand", "letztes gefecht" }, why = "Notfall: +30 % Leben" },
    { key = "slam", name = "Schildschlag", words = { "shield slam", "schildschlag" }, why = "starker Bedrohungsschlag" },
}

function TK.Talents()
    if not (GetNumTalentTabs and GetNumTalents and GetTalentInfo) then return nil end
    local found = {}
    local okT, tabs = pcall(GetNumTalentTabs)
    if not okT or not tabs then return nil end
    for tab = 1, tabs do
        local okN, n = pcall(GetNumTalents, tab)
        for i = 1, (okN and n or 0) do
            local ok, name, _, _, _, rank, maxRank = pcall(GetTalentInfo, tab, i)
            if ok and type(name) == "string" then
                local l = name:lower()
                for _, t in ipairs(TK.TALENTS) do
                    for _, w in ipairs(t.words) do
                        if l == w then found[t.key] = { rank = rank or 0, max = maxRank or 0, name = name } end
                    end
                end
            end
        end
    end
    return found
end

TK.DEF_STANCE_ID = 71
function TK.InDefStance()
    if not (GetShapeshiftForm and GetShapeshiftFormInfo) then return nil end
    local ok, form = pcall(GetShapeshiftForm)
    if not ok or not form or form == 0 then return false end
    local ok2, _, active, _, spellID = pcall(GetShapeshiftFormInfo, form)
    if not ok2 then return nil end
    if spellID == TK.DEF_STANCE_ID then return true end
    local nm
    if spellID and C_Spell and C_Spell.GetSpellName then local o, v = pcall(C_Spell.GetSpellName, spellID); nm = o and v or nil end
    if not nm and spellID and GetSpellInfo then local o, v = pcall(GetSpellInfo, spellID); nm = o and v or nil end
    if type(nm) == "string" then
        local l = nm:lower()
        return l:find("verteidigung", 1, true) ~= nil or l:find("defensive", 1, true) ~= nil
    end
    return active and nil
end

-- Liste: { text, state ("ok"/"warn"/"bad"/"dim"), tip }
function TK.Ready(s)
    local out = {}
    local function add(state, text, tip) out[#out + 1] = { state = state, text = text, tip = tip } end
    local stance = TK.InDefStance()
    if TK.IsWarrior() then
        if stance == true then add("ok", "Verteidigungshaltung")
        elseif stance == false then add("bad", "Nicht in Verteidigungshaltung", "Nur dort bekommst du die Bedrohung und den Schutz zum Tanken.")
        end
    end
    if s.shield then add("ok", "Schild angelegt") else add("bad", "Kein Schild angelegt", "Ohne Schild kein Blocken, kein Schildblock, kein Schildschlag.") end
    local names = AuraNames()
    local salv = Has(names, TK.SALV)
    if salv then add("bad", "Segen der Rettung aktiv!", "Senkt deine Bedrohung – als Tank Rechtsklick auf den Buff und entfernen.") end
    local miss = {}
    for _, b in ipairs(TK.BUFFS) do
        if Has(names, b.words) then add("ok", b.name) else miss[#miss + 1] = b.name end
    end
    if #miss > 0 then add("dim", "fehlt: " .. table.concat(miss, ", "), "Fläschchen, Elixier und Essen nimmst du selbst; Seelenstärke, Wildnis, Könige und Schlachtruf kommen aus der Gruppe.") end
    local _, _, missE, missO, repair = TK.Gear()
    if missE > 0 then add("warn", missE .. (missE == 1 and " Verzauberung fehlt" or " Verzauberungen fehlen"), "Details unter Warri › Tank-Ausrüstung.")
    else add("ok", "Alle Pflicht-Verzauberungen drauf") end
    if repair and repair < 0.3 then add(repair < 0.1 and "bad" or "warn", "Reparieren! (" .. math.floor(repair * 100 + 0.5) .. " %)", "Mindestens ein Teil ist fast kaputt.") end
    local tal = TK.Talents()
    if tal then
        local gaps = {}
        for _, t in ipairs(TK.TALENTS) do
            local f = tal[t.key]
            if f and f.rank < f.max then gaps[#gaps + 1] = t.name .. " " .. f.rank .. "/" .. f.max end
        end
        if #gaps > 0 then add("dim", "Talente: " .. table.concat(gaps, ", ", 1, math.min(3, #gaps)), "Wichtige Schutz-Talente, die noch nicht voll sind.") end
    end
    return out
end

---------------------------------------------------------------------------
-- Lage-Zeile (nur Krieger oder mit Schild, Einstellung tank.home)
---------------------------------------------------------------------------
local cache, cacheT = nil, 0
function TK.HomeRow()
    if not TK.db().home then return nil end
    if not (TK.IsWarrior() or TK.HasShield()) then return nil end
    -- nur in Tank-Skillung (Talente nicht lesbar: mit Schild)
    if TK.SpecRole and TK.SpecRole() ~= "tank" then return nil end
    local now = GetTime and GetTime() or 0
    if cache and now - cacheT < 10 then return cache end
    local s = TK.Stats()
    local L = TK.TargetLevel(s)
    local bps, t0, t1 = TK.Breakpoints(s, L)
    local Hx = ns.T.HEX
    local r = { cat = "Warri · Tank", target = "tank" }
    local defGoal = 5 * L + 125
    local _, _, missE, _, repair = TK.Gear()
    local extra = {}
    if missE > 0 then extra[#extra + 1] = Hx.warn .. missE .. " Verz. fehlen|r" end
    if repair and repair < 0.3 then extra[#extra + 1] = Hx.bad .. "reparieren|r" end
    if not s.shield then extra[#extra + 1] = Hx.bad .. "kein Schild|r" end
    local ex = #extra > 0 and ("  ·  " .. table.concat(extra, " · ")) or ""
    if s.def < defGoal then
        r.prio, r.state = 90, "warn"
        r.title = "Noch " .. (defGoal - math.floor(s.def)) .. " Verteidigung bis Krit-immun"
    else
        r.prio, r.state = 35, "ok"
        r.title = "Krit-immun gegen Stufe " .. L
    end
    r.detail = Hx.dim .. "Verteidigung |r" .. TK.Num(s.def) .. "/" .. defGoal .. Hx.dim .. "  ·  Unschmetterbar |r"
        .. (t0.avoid >= 100 and Hx.ok .. "ja|r" or (t1.avoid >= 100 and Hx.warn .. "mit Schildblock|r" or Hx.bad .. TK.Pct(t1.avoid) .. "|r"))
        .. Hx.dim .. "  ·  Leben |r" .. TK.Num(s.hp) .. ex
    cache, cacheT = r, now
    return r
end
function TK.Dirty() cache = nil; if TK.FuryDirty then TK.FuryDirty() end end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
if ev.RegisterUnitEvent then ev:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player") else ev:RegisterEvent("UNIT_INVENTORY_CHANGED") end
ns.TimeFrame(ev, "Tank")
ev:SetScript("OnEvent", function(_, __cbasEv) if ns.Off(__cbasEv) then return end TK.Dirty() if TK.UI and TK.UI.Changed then TK.UI.Changed() end end)

---------------------------------------------------------------------------
-- Daten-Check: echte Spielwerte festhalten (fuer den Abgleich mit dem Charakterfenster)
-- Schreibt nach ns.db.tankDiag (wird bei /reload bzw. Logout gespeichert).
-- Ausgeloest beim Oeffnen des Charakterfensters (C) und per /crap warri check.
---------------------------------------------------------------------------
local function packAll(f, ...)
    if type(f) ~= "function" then return "fehlt" end
    local r = { pcall(f, ...) }
    if not r[1] then return "Fehler" end
    local out = {}
    for i = 2, #r do local v = S(r[i]); out[#out + 1] = v == nil and "nil" or tostring(v) end
    return table.concat(out, ", ")
end

local function PaneTexts()
    local pane = _G.CharacterStatsPane or _G.PaperDollFrame
    if not pane then return nil end
    local out, seen = {}, 0
    local function walk(f, depth)
        if seen > 200 or depth > 8 or not f then return end
        if f.IsVisible and not f:IsVisible() then return end
        if f.GetRegions then
            for _, r in ipairs({ f:GetRegions() }) do
                if r.GetObjectType and r:GetObjectType() == "FontString" and r:IsVisible() then
                    local t = S(r:GetText())
                    if type(t) == "string" and t ~= "" then out[#out + 1] = t; seen = seen + 1 end
                end
            end
        end
        if f.GetChildren then for _, c in ipairs({ f:GetChildren() }) do walk(c, depth + 1) end end
    end
    pcall(walk, pane, 0)
    return out
end

function TK.Snapshot(why)
    local d = {}
    d.when = date and date("%Y-%m-%d %H:%M:%S") or tostring(time())
    d.why = why
    d.version = ns.VERSION
    d.api = {
        GetHitModifier = packAll(GetHitModifier), GetSpellHitModifier = packAll(GetSpellHitModifier),
        GetExpertise = packAll(GetExpertise), GetExpertisePercent = packAll(GetExpertisePercent),
        GetCritChance = packAll(GetCritChance), GetDodgeChance = packAll(GetDodgeChance),
        GetParryChance = packAll(GetParryChance), GetBlockChance = packAll(GetBlockChance),
        GetShieldBlock = packAll(GetShieldBlock), UnitDefense = packAll(UnitDefense, "player"),
        UnitArmor = packAll(UnitArmor, "player"), UnitAttackPower = packAll(UnitAttackPower, "player"),
        UnitHealthMax = packAll(UnitHealthMax, "player"), UnitLevel = packAll(UnitLevel, "player"),
        GetActiveTalentGroup = packAll(GetActiveTalentGroup), UnitFullName = packAll(UnitFullName, "player"),
        GetMeleeHaste = packAll(GetMeleeHaste), GetHaste = packAll(GetHaste),
        GetSpecialization = packAll(GetSpecialization), GetNumTalentTabs = packAll(GetNumTalentTabs),
        CSpec_GetSpecialization = packAll(C_SpecializationInfo and C_SpecializationInfo.GetSpecialization),
        GetSpecializationInfo1 = packAll(GetSpecializationInfo, 1), GetPrimaryTalentTree = packAll(GetPrimaryTalentTree),
        IsPlayerSpell_ShieldSlam = packAll(IsPlayerSpell, 23922), IsPlayerSpell_Bloodthirst = packAll(IsPlayerSpell, 23881),
        IsPlayerSpell_MortalStrike = packAll(IsPlayerSpell, 12294),
        CBAS_Spec = (function() local sp = TK.Spec and TK.Spec(true); return sp and (tostring(sp.main) .. " / " .. tostring(sp.role) .. " / " .. tostring(sp.src) .. " / " .. tostring(sp.points)) or "nicht lesbar" end)(),
    }
    d.cr = {}
    for i = 1, 40 do
        local a = S(select(2, pcall(GetCombatRating or function() end, i)))
        local b = S(select(2, pcall(GetCombatRatingBonus or function() end, i)))
        if (type(a) == "number" and a ~= 0) or (type(b) == "number" and b ~= 0) then d.cr[i] = tostring(a) .. " / " .. tostring(b) end
    end
    d.talents = {}
    if GetNumTalentTabs then
        local ok, n = pcall(GetNumTalentTabs)
        for i = 1, (ok and n or 0) do d.talents[i] = packAll(GetTalentTabInfo, i, false, false, (GetActiveTalentGroup and select(2, pcall(GetActiveTalentGroup))) or nil) end
    end
    d.items = {}
    for _, sl in ipairs(TK.SLOTS) do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", sl.id)
        if link then
            local f = (C_Item and C_Item.GetItemStats) or GetItemStats
            local raw = {}
            if f then
                local ok, st = pcall(f, link)
                if ok and type(st) == "table" then for k, v in pairs(st) do raw[#raw + 1] = tostring(k) .. "=" .. tostring(v) end end
            end
            table.sort(raw)
            d.items[sl.name] = (link:match("item:[%-%d:]+") or "?") .. "  " .. table.concat(raw, " ")
        end
    end
    local s = TK.Stats()
    d.cbas = string.format("def %s (%s+%s) dodge %.2f parry %.2f block %.2f hit %.2f exp %.2f crit %.2f armor %s hp %s",
        tostring(s.def), tostring(s.defBase), tostring(s.defMod), s.dodge, s.parry, s.block, s.hit, s.exp, s.crit, tostring(s.armor), tostring(s.hp))
    d.pane = PaneTexts()
    ns.db.tankDiag = d
    return d
end

do
    local hooked = false
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    ns.TimeFrame(f, "Tank2")
    f:SetScript("OnEvent", function(_, __cbasEv) if ns.Off(__cbasEv) then return end
        if hooked then return end
        local cf = _G.CharacterFrame
        if cf and cf.HookScript then
            hooked = true
            cf:HookScript("OnShow", function()
                if ns.off then return end
                if C_Timer and C_Timer.After then ns.After("Tank", 0.8, function() pcall(TK.Snapshot, "Charakterfenster") end) end
            end)
        end
    end)
end

-- Daten-Check als Text (zum Kopieren in den Chat mit Claude)
function TK.DiagText(d)
    d = d or ns.db.tankDiag
    if not d then return "Noch kein Daten-Check. /crap warri check" end
    local L = { "CBAS-Daten-Check " .. tostring(d.version) .. " · " .. tostring(d.when) .. " · " .. tostring(d.why) }
    L[#L + 1] = "CBAS rechnet: " .. tostring(d.cbas)
    local keys = {}
    for k in pairs(d.api or {}) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do L[#L + 1] = "api " .. k .. " = " .. tostring(d.api[k]) end
    for i = 1, 40 do if d.cr and d.cr[i] then L[#L + 1] = "cr " .. i .. " = " .. d.cr[i] end end
    for i, t in ipairs(d.talents or {}) do L[#L + 1] = "talent " .. i .. " = " .. t end
    for _, sl in ipairs(TK.SLOTS) do if d.items and d.items[sl.name] then L[#L + 1] = "item " .. sl.name .. " = " .. d.items[sl.name] end end
    if d.pane then L[#L + 1] = "charfenster = " .. table.concat(d.pane, " | ") else L[#L + 1] = "charfenster = (nicht gelesen – Charakterfenster C einmal öffnen)" end
    return table.concat(L, "\n")
end
