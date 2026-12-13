-- CBAS Klassen-Basis: Ausruestung - BiS-Listen-Mechanik und Upgrade-Suche (fuer alle Klassen)
-- Die Listen selbst bringen die Klassen-Module mit (CBAS_Warri: WarriBiS.lua, CBAS_Jaeger: JaegerBiS.lua).
-- Jede Rolle meldet sich in TK.ROLES[rolle] an (Plaetze, Ausrichtungen, Bewertung, Texte) und ihre Listen in
-- TK.BIS_ROLE[rolle]. Hier steht nichts Klassen-spezifisches.
-- Raenge: 5 BiS, 4.5 Offensiv-BiS, 4 sehr gut, 3 gut, 2 Option.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen

TK.RANK = { [5] = "BiS", [4.5] = "Off-BiS", [4] = "Sehr gut", [3] = "Gut", [2] = "Option" }
-- Rollen melden sich hier an (CBAS_Warri: tank, fury; CBAS_Jaeger: hunter):
-- TK.ROLES[role] = { slots, slotList, focus, focusOrder, focusKey, focusDefault, swap(fx, base, out, inn, sid),
--   base(base, s, L, o, focus), listGain(base, out, inn, sid), otherLists(), sync(), skip(sid), skipEnchant(sid),
--   useful, ready(s), onFocus(key), projText(r), listLabel, dollCap, src, listName, consCap, statOrder, statsTitle,
--   colKey, topText, capsText, source, class }
TK.ROLES = TK.ROLES or {}
TK.WHERE_X = TK.WHERE_X or {}

-- Fundort -> Gruppe fuer "Wohin?" (Dungeon, Beruf, Ruf, Haendler ...)
local W = {
    ["Baron Rivendare"] = "Stratholme", ["Stonespine"] = "Stratholme", ["Timmy the Cruel"] = "Stratholme",
    ["Ramstein the Gorger"] = "Stratholme", ["Sothos and Jarien's Heirlooms"] = "Stratholme", ["Aurius' Reckoning"] = "Stratholme",
    ["Princess Moira Bronzebeard"] = "Schwarzfelstiefen", ["Gorosh the Dervish"] = "Schwarzfelstiefen",
    ["Emperor Dagran Thaurissan"] = "Schwarzfelstiefen", ["General Angerforge"] = "Schwarzfelstiefen",
    ["Quest: The Princess's Surprise"] = "Schwarzfelstiefen",
    ["Warchief Rend Blackhand"] = "Oberer Schwarzfels", ["General Drakkisath"] = "Oberer Schwarzfels",
    ["Goraluk Anvilcrack"] = "Oberer Schwarzfels", ["Quest: Breastplate of the Chromatic Flight"] = "Oberer Schwarzfels",
    ["Quests: General Drakkisath's Demise; For The Horde!"] = "Oberer Schwarzfels",
    ["Overlord Wyrmthalak"] = "Unterer Schwarzfels", ["Urok Doomhowl"] = "Unterer Schwarzfels",
    ["Shadow Hunter Vosh'gajin"] = "Unterer Schwarzfels",
    ["King Gordok"] = "Düsterbruch Nord", ["Mizzle the Crafty"] = "Düsterbruch Nord",
    ["Zevrim Thornhoof"] = "Düsterbruch Ost", ["Falrin's Vendetta"] = "Düsterbruch West", ["Quest: Codex of Defense"] = "Düsterbruch",
    ["Ras Frostwhisper"] = "Scholomance", ["Quest: Kirtonos the Herald"] = "Scholomance",
    ["Princess Theradras"] = "Maraudon", ["Quest: Corruption of Earth and Seed"] = "Maraudon",
    ["Alcaz Prison"] = "Alcaz Prison", ["Blackmaw Hold"] = "Blackmaw Hold", ["Blackmaw Behemoth"] = "Blackmaw Hold",
    ["Blacksmithing"] = "Beruf: Schmiedekunst", ["Leatherworking"] = "Beruf: Lederverarbeitung",
    ["Tier 0.5 Questline"] = "T0,5-Questreihe",
    ["Exalted with Stormpike Guard"] = "Alteractal (Ruf)", ["Quest: Hero of the Stormpike"] = "Alteractal (Ruf)",
    ["Exalted with Silverwing Sentinels"] = "Kriegshymnenschlucht (Ruf)", ["Exalted with Warsong Outriders"] = "Kriegshymnenschlucht (Ruf)",
    ["Friendly with The Defilers"] = "Arathibecken (Ruf)",
    ["Friendly with The League of Arathor"] = "Arathibecken (Ruf)",
    ["10x Arathi Basin Mark of Honor & 6350 Honor Points"] = "PvP-Händler",
    ["World BOE"] = "Weltdrop / Auktionshaus", ["World Drop"] = "Weltdrop / Auktionshaus",
    ["Quest: 1200 Tickets - Amulet of the Darkmoon"] = "Dunkelmond-Jahrmarkt", ["Elementals Deck"] = "Dunkelmond-Jahrmarkt",
    ["Quest: In Dreams"] = "Quest: In Dreams (Pestländer)",
    ["Quest: The Scarlet Oracle, Demetria"] = "Quest (Östliche Pestländer)",
    ["Avalanchion"] = "Azshara (Elite)",
    -- weitere Fundorte
    ["Warder Stilgiss"] = "Schwarzfelstiefen", ["Hurley Blackbreath"] = "Schwarzfelstiefen",
    ["High Interrogator Gerstahn"] = "Schwarzfelstiefen", ["Blackrock Depths"] = "Schwarzfelstiefen",
    ["Pyroguard Emberseer"] = "Oberer Schwarzfels", ["Lord Valthalak"] = "Oberer Schwarzfels",
    ["Darkmaster Gandling"] = "Scholomance", ["Kirtonos the Herald"] = "Scholomance", ["Quest: The Active Agent"] = "Scholomance",
    ["Prince Tortheldrin"] = "Düsterbruch West",
    ["Pix Xizzix"] = "Undermine-Händler (Reals)",
    ["Quest: Warlord's Command / Maxwell's Mission"] = "Unterer Schwarzfels",
    ["Alterac Valley Revered"] = "Alteractal (Ruf)", ["Exalted with Alterac Valley"] = "Alteractal (Ruf)",
    ["Warsong Gulch Revered"] = "Kriegshymnenschlucht (Ruf)", ["Warsong Gulch Exalted"] = "Kriegshymnenschlucht (Ruf)",
    ["Rank 9 PvP"] = "PvP-Rang 9",
    ["Crafted"] = "Beruf (Handwerk)", ["Crafted: Leatherworking"] = "Beruf: Lederverarbeitung",
}
local function Where(src)
    if src:find("Tarnished Undermine Real", 1, true) then return "Undermine-Händler (Reals)" end
    return W[src] or TK.WHERE_X[src] or src
end
TK.Where = Where

local function Src(src)
    local s = src:gsub("Tier 0.5 Questline", "T0,5-Questreihe"):gsub("Blacksmithing", "Schmiedekunst")
        :gsub("Leatherworking", "Lederverarbeitung"):gsub("World BOE", "Weltdrop (BoE)"):gsub("World Drop", "Weltdrop")
        :gsub("Exalted with ", "Ehrfürchtig: "):gsub("Friendly with ", "Freundlich: ")
        :gsub("(%d+)x Tarnished Undermine Real", "%1 Undermine-Reals"):gsub("(%d+) Tarnished Undermine Real", "%1 Undermine-Reals")
    return s
end
TK.Src = Src

TK.BIS_ROLE = TK.BIS_ROLE or {}   -- Listen je Rolle melden die Klassen-Module an (CBAS_Warri, CBAS_Jaeger)

TK.SLOT_LIST = { [1] = "head", [2] = "neck", [3] = "shoulder", [15] = "back", [5] = "chest", [9] = "wrist", [10] = "hands",
    [6] = "waist", [7] = "legs", [8] = "feet", [11] = "ring", [12] = "ring", [13] = "trinket", [14] = "trinket",
    [16] = "weapon", [17] = "shield", [18] = "ranged" }
TK.PAIR = { [11] = 12, [12] = 11, [13] = 14, [14] = 13 }
TK.SLOT_LISTS = TK.SLOT_LISTS or {}   -- Rollen mit eigener Platz->Liste-Zuordnung (sonst TK.SLOT_LIST)

-- schneller Zugriff id -> Eintrag je Liste (erst bei Bedarf, damit spaeter angemeldete Rollen mitkommen)
local byIdRole = {}
function TK.ResetById(role) byIdRole[role] = nil end
local function ById(role)
    local R = TK.ROLES[role]
    if R and R.sync then R.sync() end
    local b = byIdRole[role]
    if b then return b end
    b = {}
    for key, list in pairs(TK.BIS_ROLE[role] or {}) do
        b[key] = {}
        for _, e in ipairs(list) do b[key][e[2]] = e end
    end
    byIdRole[role] = b
    return b
end

local function IdOf(link)
    return link and tonumber(link:match("item:(%d+)"))
end
TK.IdOf = IdOf

-- Daten eines Kandidaten anfragen (nur fuer die wenigen, die wir zeigen)
local asked = {}
local function Ask(id)
    if asked[id] then return end
    asked[id] = true
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
end

local function NameOf(e)
    if GetItemInfo then
        local ok, n = pcall(GetItemInfo, e[2])
        if ok and type(n) == "string" then return n end
    end
    return e[3]
end
TK.NameOf = NameOf

-- Werte eines Kandidaten; fehlen sie noch, beim Spiel anfragen
local function CandStats(e)
    local st = TK.ItemStats("item:" .. e[2])
    if not (st and next(st)) then Ask(e[2]) end
    return st
end

local function MyFaction()
    if not UnitFactionGroup then return nil end
    local ok, f = pcall(UnitFactionGroup, "player")
    if not ok then return nil end
    return (f == "Alliance" and "A") or (f == "Horde" and "H") or nil
end
TK.MyFaction = MyFaction

-- Liste fuer einen Platz, ohne Teile der anderen Fraktion
function TK.ListFor(key, role)
    local R = TK.ROLES[role]
    if R and R.sync then R.sync() end
    local fac, out = MyFaction(), {}
    for _, e in ipairs((TK.BIS_ROLE[role] or {})[key] or {}) do
        if not e[5] or not fac or e[5] == fac then out[#out + 1] = e end
    end
    return out
end

-- Ausrichtung je Rolle: TK.ROLES[rolle].focus (Tabelle), focusOrder, focusKey (Speicher), focusDefault.
-- Eintraege mit list = true sind reine Listen-Reihenfolgen, toggle = true sind Schalter (keine Ausrichtung).
TK.HIT_UNIT = 1     -- 1 Punkt "hit" auf dem Teil = 1 % (Forever: Treffer auf Ausruestung ist ein Prozentwert)
function TK.FocusTable(role)
    local R = TK.ROLES[role]
    return (R and R.focus) or {}
end
function TK.FocusOrder(role)
    local R = TK.ROLES[role]
    return (R and R.focusOrder) or {}
end
function TK.Focus(role)
    local R = TK.ROLES[role]
    if not R then return nil end
    local f = TK.db()[R.focusKey]
    return (R.focus[f] and not R.focus[f].toggle) and f or R.focusDefault
end

-- Wert bis zu einer Grenze voll, darueber mit eigenem Gewicht (fuer die swap-Funktionen der Rollen)
function TK.Capped(total, cap, w, wOver)
    return w * math.min(total, cap) + (wOver or 0) * math.max(0, total - cap)
end
local function HasStats(st) return st and next(st) ~= nil end

-- je Platz:
--   rank   Rang des getragenen Teils in der Liste der Rolle (-1 leer, 0 nicht gelistet)
--   cand   Ziel. Wowhead: naechstbesseres Teil der Wowhead-Reihenfolge.
--          Ueberleben/Ausgewogen/Bedrohung: das Listen-Teil mit dem groessten Gewinn bis zu deinen Caps.
--   gain   Gewinn (Tank-Punkte der Ausrichtung) – nur aus echten Werten, sonst nil
--   jump   Rang-Sprung (Sortierung, solange Werte fehlen)
function TK.Upgrades(focus, role)
    local R = TK.ROLES[role]
    focus = focus or TK.Focus(role)
    local fx = TK.FocusTable(role)[focus]
    local byId = ById(role)
    local slotList = (R and R.slotList) or TK.SLOT_LISTS[role] or TK.SLOT_LIST
    local s = TK.Stats()
    local L = TK.TargetLevel(s)
    local o = TK.Offense(L, s.level)
    -- Grenzen fuer die Bewertung: allgemein Treffer/Waffenkunde; die Rolle kann eigene setzen (z. B. Verteidigung)
    local base = { def = s.def, hit = s.hit, hitCap = o.miss, exp = s.exp, expCap = o.dodge, whiteCap = o.miss + 19 }
    if R and R.base then R.base(base, s, L, o, focus) end
    local swap = R and R.swap
    local res = {}
    local worn = {}
    for sid in pairs(slotList) do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", sid)
        worn[sid] = { link = link, id = IdOf(link) }
    end
    local taken = {}
    local order = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
    for _, sid in ipairs(order) do
      local key = slotList[sid]
      if R and R.skip and R.skip(sid) then
        -- Platz zaehlt fuer diese Rolle gerade nicht (z. B. Nebenhand bei Zweihandwaffe)
        res[sid] = { slot = sid, key = key, rank = -1, skip = true, focus = focus, role = role }
      else
        local list = TK.ListFor(key, role)
        local w = worn[sid]
        local cur = w.id and (byId[key] or {})[w.id]
        local r = { slot = sid, key = key, link = w.link, id = w.id, cur = cur, rank = cur and cur[1] or (w.id and 0 or -1), focus = focus, role = role }
        -- getragenes Teil fehlt in der gewaehlten Liste (z. B. Epic in "Realistisch")? Dann gilt sein Rang
        -- aus den anderen Listen der Rolle – so wird nie ein schwaecheres Teil als Ziel vorgeschlagen.
        if r.rank == 0 and R and R.otherLists then
            for _, L2 in pairs(R.otherLists()) do
                for _, e in ipairs(L2[key] or {}) do
                    if e[2] == w.id and e[1] > r.rank then r.rank = e[1]; r.otherList = true end
                end
            end
        end
        local curSt = w.link and TK.ItemStats(w.link) or {}
        local curKnown = not w.link or HasStats(curSt)
        local partner = TK.PAIR[sid]
        local function free(e)
            local id = e[2]
            return not ((partner and worn[partner].id == id) or taken[key .. id]) and id ~= w.id
        end
        if fx and fx.list then
            for _, e in ipairs(list) do
                if free(e) and e[1] > r.rank then r.cand = e; break end
            end
            -- Gewinn in der Listen-Reihenfolge: rechnet die Rolle selbst (R.listGain), sonst nur Rang
            if r.cand then
                local st = CandStats(r.cand)
                if R and R.listGain and HasStats(st) and curKnown then
                    local g = R.listGain(base, curSt, st, sid)
                    if g and g > 0 then r.gain, r.exact = g, true elseif g then r.odd = true end
                    r.candStats, r.curStats = st, curSt
                end
            end
        else
            -- alle Listen-Teile mit Werten bewerten; fehlen Werte, nach Wowhead-Reihenfolge
            local best, bestV, missing = nil, 0, false
            for _, e in ipairs(list) do
                if free(e) then
                    local st = TK.ItemStats("item:" .. e[2])
                    if HasStats(st) and curKnown and swap then
                        local v = swap(fx, base, curSt, st, sid) + e[1] * 0.01   -- Gleichstand: Wowhead-Rang
                        if v > bestV then best, bestV = e, v end
                    else
                        missing = true
                        CandStats(e)
                    end
                end
            end
            if best then
                r.cand, r.gain, r.exact = best, bestV, true
                r.candStats = TK.ItemStats("item:" .. best[2])
            elseif missing then
                for _, e in ipairs(list) do
                    if free(e) and e[1] > r.rank then r.cand = e; break end
                end
                r.pending = true
            end
            r.curStats = curSt
        end
        if r.cand then
            if partner then taken[key .. r.cand[2]] = true end
            r.jump = r.cand[1] - math.max(0, r.rank) + (r.rank < 0 and 1 or 0)
            r.where = Where(r.cand[4])
        end
        res[sid] = r
      end
    end
    res._base = base
    res._role = role
    return res, order
end

-- Caps, wenn du alle Ziele holst (nur Ziele mit bekannten Werten)
function TK.Projection(res)
    local base = res._base
    local def, hit, exp, n = base.def or 0, base.hit, base.exp, 0
    for sid, r in pairs(res) do
        if type(sid) == "number" and r.cand and r.exact then
            local inn = r.candStats or TK.ItemStats("item:" .. r.cand[2])
            local out = r.curStats or (r.link and TK.ItemStats(r.link)) or {}
            def = def + (inn.def or 0) - (out.def or 0)
            hit = hit + ((inn.hit or 0) - (out.hit or 0)) * TK.HIT_UNIT
            exp = exp + (inn.exp or 0) - (out.exp or 0)
            n = n + 1
        end
    end
    return { def = def or 0, defCap = base.defCap, hit = hit, hitCap = base.hitCap, exp = exp, expCap = base.expCap, n = n,
        def0 = base.def, hit0 = base.hit, exp0 = base.exp, whiteCap = base.whiteCap, role = res._role }
end

-- Ueberblick: BiS-Zaehler, Top-Upgrades, Ziele nach Fundort
-- Sortierung: echter Gewinn zuerst; ohne geladene Werte nach Rang-Sprung
local function Key(r) return r.exact and (1000 + r.gain) or (r.jump or 0) end
function TK.UpgradePlan(focus, role)
    local res, order = TK.Upgrades(focus, role)
    local nBis, nGood, nAll = 0, 0, 0
    local ups, places = {}, {}
    for _, sid in ipairs(order) do
        local r = res[sid]
      if not r.skip then
        nAll = nAll + 1
        if r.rank >= 5 then nBis = nBis + 1 end
        if r.rank >= 3 then nGood = nGood + 1 end
        if r.cand then
            ups[#ups + 1] = r
            local p = places[r.where]
            if not p then p = { name = r.where, n = 0, gain = 0, exactN = 0, jump = 0, items = {} }; places[r.where] = p end
            p.n = p.n + 1
            p.jump = p.jump + (r.jump or 0)
            if r.exact then p.gain = p.gain + r.gain; p.exactN = p.exactN + 1 end
            p.items[#p.items + 1] = r
        end
      end
    end
    table.sort(ups, function(a, b) return Key(a) > Key(b) end)
    local pl = {}
    for _, p in pairs(places) do pl[#pl + 1] = p end
    table.sort(pl, function(a, b)
        if a.gain ~= b.gain then return a.gain > b.gain end
        if a.n ~= b.n then return a.n > b.n end
        return a.jump > b.jump
    end)
    return { res = res, order = order, bis = nBis, good = nGood, all = nAll, ups = ups, places = pl,
        proj = TK.Projection(res), focus = res[1] and res[1].focus or TK.Focus(role), role = role }
end

-- Rang-Sprung als Text (wenn noch keine Werte da sind)
function TK.JumpText(r)
    return TK.RankText(r.rank) .. " › " .. TK.RankText(r.cand and r.cand[1])
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local pend
ns.TimeFrame(ev, "KlassenBiS")
ev:SetScript("OnEvent", function(_, __cbasEv) if ns.Off(__cbasEv) then return end
    if pend then return end
    pend = true
    local function go() pend = nil; TK.Changed() end
    if C_Timer and C_Timer.After then ns.After("KlassenBiS", 0.5, go) else go() end
end)
