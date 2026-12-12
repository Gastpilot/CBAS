-- CBAS - Warri: Consumables je Rolle (Tank / Fury)
-- Quellen: conquestcapped.com Prot- und Fury-Consumables (Stand 26.11.2026),
-- Item-IDs der Forever-Neuheiten aus dem Warcraft Wiki (Wowhead-Links).
-- Wowhead hat fuer Forever noch keine Stufe-60-Liste fuer Schutz/Furor.
--
-- Erkennung (nur lesen, nichts benutzen/kaufen):
--   * Taschen: Item-ID; ohne bekannte ID ueber den Namen (de/en) -> ID wird gemerkt
--   * aktiv:   Buff der Benutzen-Faehigkeit des Items (GetItemSpell) oder gleicher Name
--   * Essen:   Buff "Satt"/"Well Fed"; Waffensteine: temporaere Waffenverzauberung
-- Die Werte im Tooltip kommen aus dem Spiel (SetItemByID), die Kurztexte hier sind nur Hinweise.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Tank
local S = ns.S
local C = {}
TK.Cons = C

C.SOURCE = "conquestcapped, 26.11. · IDs: Warcraft Wiki"

-- Gruppen in Anzeige-Reihenfolge
C.CATS = {
    { key = "flask", name = "Fläschchen" },
    { key = "elixir", name = "Elixiere" },
    { key = "potion", name = "Tränke" },
    { key = "food", name = "Essen" },
    { key = "weapon", name = "Waffe" },
    { key = "other", name = "Sonstiges" },
    { key = "bomb", name = "Sprengstoff" },
}

-- ein Eintrag: key, cat, ids, en, de (Namen fuer die Erkennung ohne ID), fx (kurz), note, core (Pflicht-Gruppe)
-- special: "fed" = Satt-Buff, "mh"/"oh" = temporaere Waffenverzauberung
local I = {
    titans   = { ids = { 13510 }, en = { "flask of the titans" }, de = { "fläschchen der titanen" }, fx = "+1200 Leben, 2 h, bleibt beim Tod" },
    natprec  = { ids = { 274275 }, en = { "flask of natural precision" }, de = { "fläschchen der natürlichen präzision" }, fx = "Ausdauer; in Hyjal & Barrow Deeps weniger Ausweichen/Parieren", note = "Außerhalb von Hyjal, Hyjalgipfel und Barrow Deeps nur Ausdauer – dort ist Titanen besser." },
    nataggr  = { ids = { 274274 }, en = { "flask of natural aggression" }, de = { "fläschchen der natürlichen aggression" }, fx = "Ausdauer; in Hyjal & Barrow Deeps + Krit", note = "Nur in Hyjal, Hyjalgipfel und Barrow Deeps mit Krit-Bonus, sonst nur Ausdauer." },
    natacc   = { ids = { 274273 }, en = { "flask of natural accuracy" }, de = { "fläschchen der natürlichen genauigkeit", "fläschchen der natürlichen treffsicherheit" }, fx = "Ausdauer; in Hyjal & Barrow Deeps + Treffer", note = "Nur in Hyjal, Hyjalgipfel und Barrow Deeps mit Treffer-Bonus – dort zählt er zum Cap." },
    def      = { ids = { 13445, 8951 }, en = { "elixir of greater defense", "elixir of superior defense" }, de = { "elixier der großen verteidigung", "elixier der überragenden verteidigung" }, fx = "+450 Rüstung, 1 h" },
    gfort    = { label = "Elixier der großen Standhaftigkeit", ids = {}, en = { "elixir of greater fortitude" }, de = { "elixier der großen standhaftigkeit" }, fx = "+400 Leben, 30 min" },
    brute    = { ids = { 13453 }, en = { "elixir of brute force" }, de = { "elixier der rohen gewalt" }, fx = "+18 Stärke, +18 Ausdauer, 1 h" },
    troll    = { ids = { 20004 }, en = { "major troll's blood elixir", "major troll's blood potion" }, de = { "großes trollblutelixier", "großer trollbluttrank" }, fx = "+20 Leben alle 5 s" },
    grizzly  = { ids = { 250351 }, en = { "elixir of the grizzly" }, de = { "elixier des grizzlys", "elixier des grizzlybären" }, fx = "+25 Stärke, +2 % Krit, 30 min", note = "Haupt-Elixier für Fury. Nicht zusammen mit Mungo (beides Krit)." },
    gstr     = { ids = { 9206 }, en = { "elixir of greater strength", "elixir of giants" }, de = { "elixier der großen stärke", "elixier der riesen" }, fx = "+25 Stärke, 1 h", note = "Nicht mit einem zweiten Stärke-Elixier/Juju der Macht stapeln." },
    mongoose = { ids = { 13452 }, en = { "elixir of the mongoose" }, de = { "elixier des mungos" }, fx = "+25 Beweglichkeit, +2 % Krit, 30 min", note = "Nur Beute. Statt Grizzly, nicht zusätzlich." },
    gagi     = { ids = { 9187 }, en = { "elixir of greater agility" }, de = { "elixier der großen beweglichkeit" }, fx = "+25 Beweglichkeit, 1 h" },
    ferocity = { ids = { 250350 }, en = { "elixir of ferocity" }, de = { "elixier der wildheit", "elixier der grausamkeit" }, fx = "+18 Stärke, +18 Beweglichkeit, 30 min", note = "Nicht zusätzlich zu einem Stärke- oder Beweglichkeits-Elixier." },
    firewater = { ids = { 12820 }, en = { "distilled firewater", "winterfall firewater" }, de = { "destilliertes feuerwasser", "winterfell-feuerwasser" }, fx = "+35 Angriffskraft, 20 min" },
    stone    = { ids = { 13455 }, en = { "greater stoneshield potion" }, de = { "großer steinschildtrank" }, fx = "+2000 Rüstung, 2 min", note = "Tränke teilen sich 2 min Abklingzeit. Für Tanks der wichtigste Trank (ca. 10 pro Raid)." },
    rage     = { ids = { 13442 }, en = { "mighty rage potion" }, de = { "mächtiger wuttrank" }, fx = "45–75 Wut, +60 Stärke, 20 s", note = "Tränke teilen sich 2 min Abklingzeit." },
    frenzy   = { label = "Großer Trank der Raserei", ids = {}, en = { "major frenzy potion" }, de = { "großer trank der raserei" }, fx = "+80 Angriffskraft, 30 s", note = "Alternative zum Wuttrank, gleiche Abklingzeit." },
    heal     = { ids = { 13446 }, en = { "major healing potion" }, de = { "erheblicher heiltrank" }, fx = "1050–1750 Leben" },
    lip      = { ids = { 3387 }, en = { "limited invulnerability potion" }, de = { "trank der begrenzten unverwundbarkeit" }, fx = "6 s immun gegen körperliche Angriffe", note = "Als Tank nur zum Weglaufen – du verlierst die Bedrohung nicht, aber der Boss trifft dich nicht." },
    fap      = { ids = { 5634 }, en = { "free action potion" }, de = { "trank der freien aktion" }, fx = "30 s immun gegen Bewegungs-Effekte" },
    hstone   = { ids = { 9421, 19012, 19013 }, en = { "major healthstone" }, de = { "erheblicher gesundheitsstein" }, fx = "1440 Leben, eigene Abklingzeit", note = "Vom Hexenmeister. Zählt nicht zur Trank-Abklingzeit." },
    chops    = { ids = { 21023 }, en = { "dirge's kickin' chimaerok chops" }, de = { "dirges kickin' chimaerokkoteletts" }, fx = "+25 Ausdauer", note = "Nur ein Essen-Buff gleichzeitig." },
    turtle   = { label = "Würziger Schildkröteneintopf", ids = {}, en = { "savory turtle stew" }, de = { "würziger schildkröteneintopf", "herzhafter schildkröteneintopf" }, fx = "+20 Ausdauer" },
    armorfish = { label = "Plated Armorfish", ids = {}, en = { "plated armorfish" }, de = { "gepanzerter panzerfisch" }, fx = "+150 Rüstung" },
    dumplings = { ids = { 20452 }, en = { "smoked desert dumplings" }, de = { "geräucherte wüstenknödel" }, fx = "+20 Stärke, 15 min" },
    bruscitti = { label = "Bear Bruscitti", ids = {}, en = { "bear bruscitti" }, de = { "bärenbruscitti" }, fx = "+20 Stärke" },
    stag     = { label = "Steaming Stag Steak", ids = {}, en = { "steaming stag steak" }, de = { "dampfendes hirschsteak" }, fx = "+20 Stärke" },
    mightfish = { ids = { 13934 }, en = { "mightfish steak" }, de = { "machtfischsteak" }, fx = "+40 Angriffskraft" },
    squid    = { ids = { 13928 }, en = { "grilled squid" }, de = { "gegrillter tintenfisch" }, fx = "+1 % Krit" },
    sunfruit = { ids = { 13810 }, en = { "blessed sunfruit" }, de = { "gesegnete sonnenfrucht" }, fx = "+10 Stärke, kein Satt-Buff", note = "Stapelt mit Essen. Braucht Argentumdämmerung respektvoll." },
    rumsey   = { ids = { 21151 }, en = { "rumsey rum black label" }, de = { "rumsey rum schwarzes etikett" }, fx = "+15 Ausdauer, stapelt mit Essen" },
    dsharp   = { ids = { 12404 }, en = { "dense sharpening stone" }, de = { "verdichteter wetzstein" }, fx = "+8 Schaden (Schwert/Axt/Dolch)" },
    dweight  = { ids = { 12643 }, en = { "dense weightstone" }, de = { "verdichteter gewichtsstein" }, fx = "+8 Schaden (Streitkolben)" },
    elem     = { ids = { 18262 }, en = { "elemental sharpening stone" }, de = { "elementarwetzstein" }, fx = "+2 % Krit, 30 min", note = "Standard für Fury, je eine Waffe." },
    consec   = { ids = { 23122 }, en = { "consecrated sharpening stone" }, de = { "geweihter wetzstein" }, fx = "+100 Angriffskraft gegen Untote" },
    jpower   = { ids = { 12451 }, en = { "juju power" }, de = { "juju der stärke", "juju-macht" }, fx = "+30 Stärke, 30 min", note = "Winterquell. Im Original nicht mit Elixier der großen Stärke kombinierbar." },
    jmight   = { ids = { 12460 }, en = { "juju might" }, de = { "juju der macht" }, fx = "+40 Angriffskraft, 10 min", note = "Winterquell. Im Original nicht mit Feuerwasser kombinierbar." },
    roids    = { ids = { 8410 }, en = { "r.o.i.d.s." }, de = { "r.o.i.d.s." }, fx = "+25 Stärke, 1 h", note = "Verwüstete Lande (Skorpok-Quest)." },
    dynamite = { ids = { 18641 }, en = { "dense dynamite" }, de = { "verdichtetes dynamit" }, fx = "Flächenschaden (Ingenieur)" },
    sapper   = { ids = { 10646 }, en = { "goblin sapper charge" }, de = { "goblin-pioniersprengladung" }, fx = "starker Flächenschaden, kostet Leben" },
    manapot  = { ids = { 13444 }, en = { "major mana potion" }, de = { "erheblicher manatrank" }, fx = "1350–2250 Mana", note = "Tränke teilen sich 2 min Abklingzeit. Jäger gehen in langen Kämpfen das Mana aus." },
    nightfin = { ids = { 13931 }, en = { "nightfin soup" }, de = { "nachtflossensuppe" }, fx = "+8 Mana alle 5 s", note = "Nur ein Essen-Buff gleichzeitig – für lange Kämpfe statt Beweglichkeits-Essen." },
    thorium  = { ids = { 15993 }, en = { "thorium grenade", "ez-thro thorium grenade" }, de = { "thoriumgranate" }, fx = "Schaden + 3 s Betäubung" },
}
C.ITEMS = I

-- Listen je Rolle. core = Pflicht-Gruppe fuer den Raid-Satz (eine Gruppe ist erfuellt, wenn eins davon da ist)
C.LIST = {
    tank = {
        { "flask", "titans", core = "Fläschchen" }, { "flask", "natprec", core = "Fläschchen" },
        { "elixir", "def", core = "Rüstungs-Elixier" }, { "elixir", "gfort", core = "Leben-Elixier" }, { "elixir", "brute" }, { "elixir", "troll" },
        { "potion", "stone", core = "Steinschild" }, { "potion", "rage", core = "Wuttrank" }, { "potion", "heal", core = "Heiltrank" },
        { "potion", "fap", core = "Freie Aktion" }, { "potion", "lip" }, { "potion", "hstone" },
        { "food", special = "fed", core = "Essen" }, { "food", "chops" }, { "food", "turtle" }, { "food", "armorfish" }, { "food", "dumplings" }, { "food", "rumsey" },
        { "weapon", special = "mh", core = "Waffenstein" }, { "weapon", "dsharp" }, { "weapon", "dweight" },
        { "bomb", "dynamite" }, { "bomb", "sapper" }, { "bomb", "thorium" },
    },
    fury = {
        { "flask", "titans", core = "Fläschchen" }, { "flask", "nataggr", core = "Fläschchen" }, { "flask", "natacc", core = "Fläschchen" },
        { "elixir", "grizzly", core = "Krit-Elixier" }, { "elixir", "mongoose", core = "Krit-Elixier" }, { "elixir", "gstr" }, { "elixir", "gagi" }, { "elixir", "ferocity" },
        { "elixir", "firewater", core = "Feuerwasser" },
        { "potion", "rage", core = "Wuttrank" }, { "potion", "frenzy" }, { "potion", "heal", core = "Heiltrank" }, { "potion", "fap" }, { "potion", "lip" }, { "potion", "hstone" },
        { "food", special = "fed", core = "Essen" }, { "food", "dumplings" }, { "food", "bruscitti" }, { "food", "stag" }, { "food", "mightfish" }, { "food", "squid" }, { "food", "sunfruit" },
        { "weapon", special = "mh", core = "Stein Haupthand" }, { "weapon", special = "oh", core = "Stein Nebenhand" },
        { "weapon", "elem" }, { "weapon", "dsharp" }, { "weapon", "dweight" }, { "weapon", "consec" },
        { "other", "jpower" }, { "other", "jmight" }, { "other", "roids" },
        { "bomb", "dynamite" }, { "bomb", "sapper" },
    },
    -- Jaeger (Fernkampf): Beweglichkeit, Treffer, Mana
    hunter = {
        { "flask", "titans", core = "Fläschchen" }, { "flask", "natacc", core = "Fläschchen" }, { "flask", "nataggr", core = "Fläschchen" },
        { "elixir", "mongoose", core = "Beweglichkeits-Elixier" }, { "elixir", "gagi", core = "Beweglichkeits-Elixier" }, { "elixir", "ferocity", core = "Beweglichkeits-Elixier" },
        { "potion", "manapot", core = "Manatrank" }, { "potion", "heal", core = "Heiltrank" }, { "potion", "fap" }, { "potion", "lip" }, { "potion", "hstone" },
        { "food", special = "fed", core = "Essen" }, { "food", "squid" }, { "food", "nightfin" },
        { "bomb", "dynamite" }, { "bomb", "thorium" },
    },
}

local SPECIAL = {
    fed = { name = "Satt-Buff", fx = "Essen-Buff aktiv?", words = { "satt", "well fed" } },
    mh = { name = "Waffe: Haupthand", fx = "Wetzstein/Gewichtsstein auf der Haupthand" },
    oh = { name = "Waffe: Nebenhand", fx = "Wetzstein/Gewichtsstein auf der Nebenhand" },
}
C.SPECIAL = SPECIAL

local function pc(f, ...)
    if type(f) ~= "function" then return nil end
    local r = { pcall(f, ...) }
    if not r[1] then return nil end
    table.remove(r, 1)
    return r
end

local function learned()
    local d = TK.db()
    d.consIds = d.consIds or {}
    return d.consIds
end

-- lokaler Name aus dem Spiel, sonst deutsch/englisch aus der Liste
function C.Name(key)
    local it = I[key]
    if not it then return key end
    local id = it.ids[1] or learned()[key]
    if id then
        local n = C_Item and C_Item.GetItemNameByID and pc(C_Item.GetItemNameByID, id)
        n = n and S(n[1])
        if not n and GetItemInfo then local r = pc(GetItemInfo, id); n = r and S(r[1]) end
        if type(n) == "string" and n ~= "" then return n end
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    if it.label then return it.label end
    local n = it.de[1] or it.en[1]
    return (n:gsub("^%l", string.upper))
end

function C.Id(key)
    local it = I[key]
    return it and (it.ids[1] or learned()[key]) or nil
end

-- Taschen lesen (Tasche 0-4), gepuffert bis BAG_UPDATE
local bag, bagDirty = nil, true
local function ScanBags()
    local byId, byName = {}, {}
    local CC = C_Container or {}
    local numSlots = CC.GetContainerNumSlots or GetContainerNumSlots
    local info = CC.GetContainerItemInfo
    local idOf = CC.GetContainerItemID or GetContainerItemID
    if not numSlots then return { id = byId, name = byName } end
    for b = 0, 4 do
        local n = pc(numSlots, b)
        for sl = 1, (n and S(n[1]) or 0) do
            local id, cnt
            if info then
                local r = pc(info, b, sl)
                local t = r and r[1]
                if type(t) == "table" then id, cnt = S(t.itemID), S(t.stackCount) end
            end
            if not id and idOf then local r = pc(idOf, b, sl); id = r and S(r[1]) end
            if type(id) == "number" then
                cnt = type(cnt) == "number" and cnt or 1
                byId[id] = (byId[id] or 0) + cnt
            end
        end
    end
    for id, cnt in pairs(byId) do
        local r = C_Item and C_Item.GetItemNameByID and pc(C_Item.GetItemNameByID, id)
        local nm = r and S(r[1])
        if not nm and GetItemInfo then local g = pc(GetItemInfo, id); nm = g and S(g[1]) end
        if type(nm) == "string" then byName[nm:lower()] = { id = id, n = cnt } end
    end
    return { id = byId, name = byName }
end
function C.Bags()
    if bagDirty or not bag then bag, bagDirty = ScanBags(), false end
    return bag
end
function C.Dirty() bagDirty = true end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE", "PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED" }) do pcall(ev.RegisterEvent, ev, e) end
ns.TimeFrame(ev, "Consumables")
ev:SetScript("OnEvent", function(_, __cbasEv) if ns.Off(__cbasEv) then return end bagDirty = true end)

-- eigene Buffs mit Restzeit
local function Auras()
    local out = {}
    local now = GetTime and GetTime() or 0
    for i = 1, 40 do
        local name, sid, exp
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local r = pc(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
            local a = r and r[1]
            if not a then break end
            name, sid, exp = S(a.name), S(a.spellId), S(a.expirationTime)
        elseif UnitBuff then
            local r = pc(UnitBuff, "player", i)
            if not r or not r[1] then break end
            name, exp, sid = S(r[1]), S(r[6]), S(r[10])
        else
            break
        end
        if type(name) == "string" then
            local left = (type(exp) == "number" and exp > 0) and (exp - now) or nil
            out[#out + 1] = { name = name, low = name:lower(), id = sid, left = left }
        end
    end
    return out
end
C.Auras = Auras

local spellCache = {}
local function ItemSpell(id)
    local c = spellCache[id]
    if c then return c[1], c[2] end
    local f = (C_Item and C_Item.GetItemSpell) or GetItemSpell
    local r = pc(f, id)
    local nm, sid = r and S(r[1]), r and S(r[2])
    if nm or sid then spellCache[id] = { nm, sid } end
    return nm, sid
end

local function FindAura(auras, key, ids)
    local it = I[key]
    for _, id in ipairs(ids) do
        local nm, sid = ItemSpell(id)
        local low = type(nm) == "string" and nm:lower() or nil
        for _, a in ipairs(auras) do
            if (sid and a.id == sid) or (low and a.low == low) then return a end
        end
    end
    for _, a in ipairs(auras) do
        for _, n in ipairs(it.en) do if a.low == n then return a end end
        for _, n in ipairs(it.de) do if a.low == n then return a end end
    end
end

-- temporaere Waffenverzauberung: true/false, Restzeit in s
local function WeaponEnchant(hand)
    local r = pc(GetWeaponEnchantInfo)
    if not r then return nil end
    if hand == "mh" then
        local has, ms = S(r[1]), S(r[2])
        return has and true or false, type(ms) == "number" and ms / 1000 or nil
    end
    local has, ms = S(r[5]), S(r[6])
    return has and true or false, type(ms) == "number" and ms / 1000 or nil
end
C.WeaponEnchant = WeaponEnchant

-- Status je Eintrag der Rolle:
-- { cat, key, special, name, fx, note, core, id, count, active (bool), left (s), state = "active"/"have"/"none" }
function C.Status(role)
    role = C.LIST[role] and role or "tank"
    local bags = C.Bags()
    local auras = Auras()
    local L = learned()
    local rows = {}
    for _, e in ipairs(C.LIST[role]) do
        local r = { cat = e[1], key = e[2], special = e.special, core = e.core }
        if e.special then
            local sp = SPECIAL[e.special]
            r.name, r.fx = sp.name, sp.fx
            if e.special == "fed" then
                for _, a in ipairs(auras) do
                    for _, w in ipairs(sp.words) do if a.low:find(w, 1, true) then r.active, r.left = true, a.left end end
                end
            else
                local has, left = WeaponEnchant(e.special)
                if e.special == "oh" then
                    local oh = GetInventoryItemLink and GetInventoryItemLink("player", 17)
                    r.noOH = not oh
                end
                r.active, r.left = has, left
            end
            r.state = r.active and "active" or "none"
        else
            local it = I[e[2]]
            r.fx, r.note = it.fx, it.note
            local ids = {}
            for _, id in ipairs(it.ids) do ids[#ids + 1] = id end
            if L[e[2]] then ids[#ids + 1] = L[e[2]] end
            local cnt = 0
            for _, id in ipairs(ids) do
                local n = bags.id[id]
                if n then cnt = cnt + n; r.id = r.id or id end
            end
            if cnt == 0 then
                -- ohne (passende) ID: ueber den Namen in den Taschen, ID merken
                for _, list in ipairs({ it.de, it.en }) do
                    for _, nm in ipairs(list) do
                        local b = bags.name[nm]
                        if b then cnt, r.id = b.n, b.id; L[e[2]] = b.id; ids[#ids + 1] = b.id; break end
                    end
                    if cnt > 0 then break end
                end
            end
            r.id = r.id or ids[1]
            r.count = cnt
            r.name = C.Name(e[2])
            if it ~= nil and e[1] ~= "food" and e[1] ~= "weapon" and e[1] ~= "bomb" and e[2] ~= "heal" and e[2] ~= "hstone" and e[2] ~= "lip" and e[2] ~= "fap" then
                local a = FindAura(auras, e[2], ids)
                if a then r.active, r.left = true, a.left end
            end
            r.state = r.active and "active" or (cnt > 0 and "have" or "none")
        end
        rows[#rows + 1] = r
    end
    -- Raid-Satz: Pflicht-Gruppen
    local groups, order = {}, {}
    for _, r in ipairs(rows) do
        if r.core and not (r.special == "oh" and r.noOH) then
            if not groups[r.core] then groups[r.core] = { name = r.core, ok = false, active = false }; order[#order + 1] = r.core end
            local g = groups[r.core]
            if r.state ~= "none" then g.ok = true end
            if r.state == "active" then g.active = true end
        end
    end
    local sum = { ok = 0, all = #order, active = 0, missing = {} }
    for _, k in ipairs(order) do
        local g = groups[k]
        if g.ok then sum.ok = sum.ok + 1 else sum.missing[#sum.missing + 1] = g.name end
        if g.active then sum.active = sum.active + 1 end
    end
    return rows, sum
end

-- Restzeit kurz: "42 min", "1:20 h", "35 s"
function C.Left(sec)
    if type(sec) ~= "number" or sec <= 0 then return nil end
    if sec >= 3600 then return string.format("%d:%02d h", math.floor(sec / 3600), math.floor(sec % 3600 / 60)) end
    if sec >= 60 then return math.floor(sec / 60 + 0.5) .. " min" end
    return math.floor(sec) .. " s"
end
