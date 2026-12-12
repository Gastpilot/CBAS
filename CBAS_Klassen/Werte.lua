-- CBAS Klassen-Basis: Werte
-- Liest die eigenen Werte live aus dem Spiel (Leben, Werte, Verteidigung, Vermeidung, Treffer,
-- Waffenkunde, Krit, Angriffskraft), die Werte einzelner Gegenstaende, die angelegte Ausruestung je Rolle
-- und die eigenen Buffs. Dazu die allgemeinen Kampfwerte gegen einen Gegner der gewaehlten Stufe
-- (Treffer-/Ausweich-/Parier-Grenzen, Streifschlaege, Ruestung). Klassen-spezifisches (Kampftafel des Tanks,
-- Haltung, Talente, Lage-Zeile) bringen die Klassen-Module mit.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = {}
ns.Klassen = TK
TK.ROLES = TK.ROLES or {}       -- je Rolle (tank, fury, hunter ...) melden sich die Klassen-Module an
local S = ns.S


function TK.db()
    local s = ns.db.settings
    if not s.klassen then s.klassen = s.tank or {}; s.tank = nil end    -- seit 2.63.0: settings.klassen (vorher settings.tank)
    local t = s.klassen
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

-- Stufe des Gegners: eigene Stufe + Abstand (Einstellung, Standard 3 = Raid-Boss)
function TK.TargetLevel(s)
    return (s and s.level or 60) + (TK.db().diff or 3)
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
-- Ausruestung
---------------------------------------------------------------------------
-- Plaetze ohne Klassen-Tipps (jede Rolle bringt in TK.ROLES[rolle].slots eigene mit)
TK.SLOTS_BASE = {
    { id = 1, name = "Kopf", ench = "opt" }, { id = 2, name = "Hals", ench = "yes" }, { id = 3, name = "Schultern", ench = "opt" },
    { id = 15, name = "Rücken", ench = "yes" }, { id = 5, name = "Brust", ench = "yes" }, { id = 9, name = "Handgelenke", ench = "yes" },
    { id = 10, name = "Hände", ench = "yes" }, { id = 6, name = "Taille" }, { id = 7, name = "Beine", ench = "opt" },
    { id = 8, name = "Füße", ench = "yes" }, { id = 11, name = "Ring 1" }, { id = 12, name = "Ring 2" },
    { id = 13, name = "Schmuck 1" }, { id = 14, name = "Schmuck 2" }, { id = 16, name = "Haupthand", ench = "yes" },
    { id = 17, name = "Nebenhand" }, { id = 18, name = "Fernkampf" },
}
function TK.SlotsFor(role)
    local R = TK.ROLES[role]
    return (R and R.slots) or TK.SLOTS_BASE
end
-- Werte-Schluessel aus GetItemStats auf Kurznamen abbilden
local STAT_KEYS = {
    { "DAMAGE_PER_SECOND", "wdps" }, { "ATTACK_POWER", "ap" },
    { "STAMINA", "sta" }, { "DEFENSE", "def" }, { "DODGE", "dodge" }, { "PARRY", "parry" },
    { "BLOCK_VALUE", "bv" }, { "BLOCK", "block" }, { "RESISTANCE0", "armor" }, { "HIT", "hit" },
    { "EXPERTISE", "exp" }, { "STRENGTH", "str" }, { "AGILITY", "agi" }, { "CRIT", "crit" }, { "INTELLECT", "int" },
}
TK.STAT_ORDER_BASE = { "sta", "str", "agi", "int", "hit", "crit", "ap", "wdps", "exp", "def", "dodge", "parry", "block", "bv", "armor" }
TK.STAT_SHORT = { wdps = "DPS", ap = "AP", sta = "Ausd.", def = "Vert.", dodge = "Ausw.", parry = "Par.", block = "Block", bv = "Blockw.",
    armor = "Rüst.", hit = "Treff.", exp = "Wfk.", str = "Stä.", agi = "Bew.", crit = "Krit", int = "Int." }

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
            local R = TK.ROLES[role]
            local skipE = R and R.skipEnchant and R.skipEnchant(sl.id)
            if sl.ench == "yes" and not r.enchant and not skipE then missing = missing + 1; r.needEnchant = true end
            if sl.ench == "opt" and not r.enchant then missOpt = missOpt + 1; r.optEnchant = true end
            local tanky = false
            for k in pairs((R and R.useful) or {}) do if r.stats[k] then tanky = true end end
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
-- eigene Buffs (Namen) - fuer die Bereit?-Listen der Klassen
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
function TK.HasAura(names, words)
    for _, n in ipairs(names) do
        local l = n:lower()
        for _, w in ipairs(words) do if l:find(w, 1, true) then return n end end
    end
end

-- Caches der Klassen-Module verwerfen (Lage-Zeilen, Fury ...): TK.OnDirty(fn)
local dirtyHooks = {}
function TK.OnDirty(fn) dirtyHooks[#dirtyHooks + 1] = fn end
function TK.Dirty() for _, fn in ipairs(dirtyHooks) do pcall(fn) end end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
if ev.RegisterUnitEvent then ev:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player") else ev:RegisterEvent("UNIT_INVENTORY_CHANGED") end
ns.TimeFrame(ev, "Klassen")
ev:SetScript("OnEvent", function(_, __cbasEv) if ns.Off(__cbasEv) then return end TK.Dirty() TK.Changed() end)
