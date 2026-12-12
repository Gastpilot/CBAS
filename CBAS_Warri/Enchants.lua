-- CBAS - Verzauberungen fuer die Ausruestungs-Tabellen (Warri Tank/Fury, Jaeger)
-- Zeigt je Platz: welche Verzauberung drauf ist (aus dem Tooltip), ob sie die empfohlene ist,
-- und was die empfohlene kostet (Materialien, wie viele du hast, AH-Preis, Formel-Quelle).
-- Quellen (WoW Forever, Stand 08.12.2026):
--   Empfehlungen: Method.gg Fury/Protection Warrior Enchants (Babyhoof), conquestcapped.com (Fury, Arkana)
--   Materialien:  Method.gg "All Enchanting Recipes" (Forever hat viele Rezepte guenstiger gemacht)
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local S = ns.S
local TK = ns.Tank

TK.ENCH_SRC = "Method.gg (Empfehlungen, Materialien), conquestcapped.com (Arkana) – Dez. 2026"

-- Materialien: { Item-ID (nil = unbekannt), Anzahl, Name (falls das Spiel ihn noch nicht kennt) }
local ID = { dust = 16204, gee = 16203, lee = 16202, lbs = 14344, sbs = 14343, nexus = 20725, dream = 11176,
    gne = 11175, lne = 11174, lrs = 11178, srs = 11177, orb = 12811, earth = 7076, air = 7082, fire = 7078,
    black = 11754, pblack = 18562, aqua = 7909, tuber = 11951, ndb = 11952, lung = 8411 }
local NAME = { dust = "Illusionsstaub", gee = "Große ewige Essenz", lee = "Geringe ewige Essenz", lbs = "Großer glänzender Splitter",
    sbs = "Kleiner glänzender Splitter", nexus = "Nexuskristall", dream = "Traumstaub", gne = "Große Netheressenz",
    lne = "Geringe Netheressenz", lrs = "Großer strahlender Splitter", srs = "Kleiner strahlender Splitter",
    orb = "Rechtschaffene Kugel", earth = "Essenz der Erde", air = "Essenz der Luft", fire = "Essenz des Feuers",
    black = "Schwarzer Diamant", pblack = "Makelloser schwarzer Diamant", aqua = "Aquamarin", tuber = "Peitschenwurzelknolle",
    ndb = "Nachtdrachenodem", lung = "Lungensaftcocktail" }
local function M(key, n) return { ID[key], n, NAME[key] or key } end
local function X(name, n) return { nil, n, name } end   -- Material ohne bekannte ID (neu in Forever)

-- name = Rezept (englisch), short = Wirkung kurz, match = Teilwoerter im Tooltip (klein, de/en)
TK.ENCH = {
    crusader   = { name = "Enchant Weapon - Crusader", short = "Kreuzfahrer", match = { "kreuzfahrer", "crusader" },
        skill = 300, src = "Formel: Drop (Scarlet Spellbinder, Westliche Pestländer)", mats = { M("lbs", 4), M("orb", 2) } },
    wstr       = { name = "Enchant Weapon - Strength", short = "+15 Stärke", match = { "15 stärke", "15 strength" },
        skill = 290, src = "Formel: Lokhtos Darkbargainer (Thoriumbruderschaft)", mats = { M("lbs", 6), M("gee", 6), M("dust", 4), M("earth", 2) } },
    wagi       = { name = "Enchant Weapon - Agility", short = "+15 Beweglichkeit", match = { "15 beweglichkeit", "15 agility" },
        skill = 290, src = "Formel: Händler Meilosh (Holzschlundfeste)", mats = { M("lbs", 6), M("gee", 6), M("dust", 4), M("air", 2) } },
    nstr       = { name = "Enchant Necklace - Strength", short = "+5 Stärke", match = { "5 stärke", "5 strength" },
        skill = 210, src = "Formel: Händler/Ruf (mehrere, neu in Forever)",
        mats = { M("gne", 4), M("lrs", 4), M("dream", 10), X("Sulfuric Acid", 4), X("Bauxite", 4) } },
    nagi       = { name = "Enchant Necklace - Agility", short = "+5 Beweglichkeit", match = { "5 beweglichkeit", "5 agility" },
        skill = 210, src = "Formel: Händler/Ruf (mehrere, neu in Forever)",
        mats = { M("gne", 2), M("lrs", 8), M("dream", 6), X("Sulfuric Acid", 4), X("Magenta Dye", 4) } },
    ndef       = { name = "Enchant Necklace - Deflection", short = "+5 Verteidigung", match = { "verteidigung", "defense" },
        skill = 210, src = "Formel: Händler/Ruf (mehrere, neu in Forever)",
        mats = { M("gne", 8), M("lrs", 2), M("dream", 2), X("Cerulean Dye", 4), X("Magenta Dye", 4) } },
    cagi       = { name = "Enchant Cloak - Agility", short = "+5 Beweglichkeit", match = { "beweglichkeit", "agility" },
        skill = 300, src = "Formel: Händler/Ruf (mehrere)", mats = { M("gee", 3), M("dust", 9), M("fire", 1) } },
    cdef       = { name = "Enchant Cloak - Superior Defense", short = "+70 Rüstung", match = { "70 rüstung", "70 armor" },
        skill = 285, src = "Formel: Händler Lorelae Wintersong (Teufelswald)", mats = { M("dust", 8) } },
    stats      = { name = "Enchant Chest - Greater Stats", short = "+4 alle Werte", match = { "alle werte", "all stats" },
        skill = 300, src = "Formel: Drop (mehrere)", mats = { M("lbs", 4), M("dust", 15), M("gee", 10) } },
    csta       = { name = "Enchant Chest - Major Stamina", short = "+Ausdauer", match = { "ausdauer", "stamina" },
        skill = 275, src = "Formel: Händler Qia (Ewige Warte)", mats = { M("dust", 6), M("sbs", 1) } },
    bstr       = { name = "Enchant Bracer - Superior Strength", short = "+9 Stärke", match = { "9 stärke", "9 strength" },
        skill = 295, src = "Formel: Drop (Deadwind Warlock, Gebirgspass der Totenwinde)", mats = { M("dust", 6), M("gee", 6) } },
    bstr7      = { name = "Enchant Bracer - Greater Strength", short = "+7 Stärke", match = { "7 stärke", "7 strength" },
        skill = 240, src = "Lehrer", mats = { M("dream", 1), M("lne", 2) } },
    bsta       = { name = "Enchant Bracer - Superior Stamina", short = "+9 Ausdauer", match = { "9 ausdauer", "9 stamina" },
        skill = 300, src = "Formel: Drop (mehrere)", mats = { M("dust", 15) } },
    bdef       = { name = "Enchant Bracer - Deflection", short = "+Verteidigung", match = { "verteidigung", "defense" },
        skill = 235, src = "Formel: Händler (mehrere)", mats = { M("lne", 2), M("dream", 1) } },
    gstr       = { name = "Enchant Gloves - Superior Strength", short = "+15 Stärke", match = { "15 stärke", "15 strength" },
        skill = 300, src = "Formel: Händler/Ruf (mehrere, neu in Forever)", mats = { M("nexus", 4), M("gee", 8), M("earth", 4) } },
    gstr10     = { name = "Enchant Gloves - Greater Strength", short = "+10 Stärke", match = { "10 stärke", "10 strength", "7 stärke", "7 strength" },
        skill = 295, src = "Formel: Drop (Spirestone Mystic, Schwarzfelsspitze)", mats = { M("gee", 4), M("dust", 4) } },
    gagi       = { name = "Enchant Gloves - Superior Agility", short = "+15 Beweglichkeit", match = { "15 beweglichkeit", "15 agility" },
        skill = 300, src = "Formel: Quelle unbekannt", mats = { M("nexus", 3), M("lbs", 8), M("air", 4) } },
    gagi10     = { name = "Enchant Gloves - Greater Agility", short = "+10 Beweglichkeit", match = { "10 beweglichkeit", "10 agility", "7 beweglichkeit", "7 agility" },
        skill = 270, src = "Formel: Drop (Legashi Rogue, Azshara)", mats = { M("lee", 2), M("dust", 2) } },
    fagi       = { name = "Enchant Boots - Greater Agility", short = "+7 Beweglichkeit", match = { "7 beweglichkeit", "7 agility" },
        skill = 295, src = "Formel: Drop (mehrere)", mats = { M("gee", 8) } },
    fsta       = { name = "Enchant Boots - Greater Stamina", short = "+7 Ausdauer", match = { "7 ausdauer", "7 stamina" },
        skill = 260, src = "Formel: Drop (mehrere)", mats = { M("dream", 6) } },
    speed      = { name = "Enchant Boots - Minor Speed", short = "Lauftempo", match = { "lauftempo", "tempo", "speed", "bewegungsgeschw" },
        skill = 225, src = "Lehrer", mats = { M("srs", 1), M("aqua", 1), M("lne", 1) } },
    ssta       = { name = "Enchant Shield - Greater Stamina", short = "+7 Ausdauer", match = { "7 ausdauer", "7 stamina" },
        skill = 265, src = "Formel: Händler (mehrere)", mats = { M("dream", 6) } },
    -- Arkana (Kopf + Beine): Libram + Zutaten + 30 Gold + Schwarzer Diamant bei Mathredis Firestar (Brennende Steppe 65, 23)
    vora       = { name = "Lesser Arcanum of Voracity", short = "+8 Wert (Wahl)", arcanum = true, match = { "8 stärke", "8 strength", "8 beweglichkeit", "8 agility", "8 ausdauer", "8 stamina" },
        src = "Mathredis Firestar, Brennende Steppe (65, 23)", gold = 300000,
        mats = { X("Libram of Voracity", 1), M("tuber", 4), X("Crystal Force", 4), M("black", 1) } },
    const      = { name = "Lesser Arcanum of Constitution", short = "+100 Leben", arcanum = true, match = { "100 leben", "100 health", "100 gesundheit" },
        src = "Mathredis Firestar, Brennende Steppe (65, 23)", gold = 300000,
        mats = { X("Libram of Constitution", 1), M("ndb", 4), M("lung", 1), M("black", 1) } },
    rapid      = { name = "Arcanum of Rapidity", short = "+1 % Tempo", arcanum = true, match = { "tempo", "haste", "angriffsgeschw", "attack speed" },
        src = "Lorekeeper Lydros, Düsterbruch West (Athenaeum)",
        mats = { X("Libram of Rapidity", 1), M("pblack", 1), M("lbs", 2), X("Blood of Heroes (gebunden)", 2) } },
    prot       = { name = "Arcanum of Protection", short = "+1 % Ausweichen", arcanum = true, match = { "ausweichen", "dodge" },
        src = "Lorekeeper Lydros, Düsterbruch West (Athenaeum)",
        mats = { X("Libram of Protection", 1), M("pblack", 1), M("lbs", 2), X("Frayed Abomination Stitching (gebunden)", 1) } },
    none       = { name = "–", short = "keine VZ verfügbar", none = true, note = "Schulter-Verzauberungen (Zandalar) kommen erst mit Zul'Gurub." },
}

-- Empfehlung je Rolle und Platz: { beste, Alternative }
TK.ENCH_REC = {
    fury = { [1] = { "vora", "rapid" }, [2] = { "nstr", "nagi" }, [3] = { "none" }, [15] = { "cagi" }, [5] = { "stats" },
        [9] = { "bstr", "bstr7" }, [10] = { "gstr", "gstr10" }, [7] = { "vora", "rapid" }, [8] = { "fagi", "speed" },
        [16] = { "crusader", "wstr" }, [17] = { "crusader", "wstr" } },
    tank = { [1] = { "const", "prot" }, [2] = { "nagi", "ndef" }, [3] = { "none" }, [15] = { "cagi", "cdef" }, [5] = { "stats", "csta" },
        [9] = { "bsta", "bdef" }, [10] = { "gagi", "gagi10" }, [7] = { "const", "prot" }, [8] = { "speed", "fsta" },
        [16] = { "crusader", "wstr" }, [17] = { "ssta" } },
    hunter = { [1] = { "vora", "rapid" }, [2] = { "nagi" }, [3] = { "none" }, [15] = { "cagi" }, [5] = { "stats" },
        [10] = { "gagi", "gagi10" }, [7] = { "vora", "rapid" }, [8] = { "fagi", "speed" } },
}

function TK.EnchRec(role, slotId)
    local t = TK.ENCH_REC[role] or TK.ENCH_REC[role == "fury" and "fury" or "tank"]
    local r = t and t[slotId]
    if not r then return nil end
    return TK.ENCH[r[1]], r[2] and TK.ENCH[r[2]] or nil
end

-- Text der Verzauberung aus dem Tooltip ("Verzaubert: +5 Stärke"), gecacht je Link
local textCache, textN = {}, 0
local PERM = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemEnchantmentPermanent
function TK.EnchantText(link, slotId)
    if not link or not TK.Enchant(link) then return nil end
    -- Treffer bleiben, Fehlschlaege nur 10 s (Tooltip-Daten koennen noch fehlen)
    local key = link .. "#" .. tostring(slotId or 0)
    local c = textCache[key]
    if c and (c.v or GetTime() - c.t < 10) then return c.v or nil end
    local data
    if C_TooltipInfo then
        if slotId and C_TooltipInfo.GetInventoryItem then
            local ok, d = pcall(C_TooltipInfo.GetInventoryItem, "player", slotId)
            if ok and type(d) == "table" then data = d end
        end
        if not data and C_TooltipInfo.GetHyperlink then
            local ok, d = pcall(C_TooltipInfo.GetHyperlink, link)
            if ok and type(d) == "table" then data = d end
        end
    end
    local out = false
    if data and type(data.lines) == "table" then
        for _, ln in ipairs(data.lines) do
            local t = S(ln.leftText)
            if type(t) == "string" and t ~= "" then
                local rest = t:match("^[Vv]erzaubert:%s*(.+)") or t:match("^[Ee]nchanted:%s*(.+)")
                if rest then out = rest; break end
                if PERM and S(ln.type) == PERM then out = t; break end
            end
        end
    end
    if textN > 300 then wipe(textCache); textN = 0 end
    textN = textN + 1
    textCache[key] = { v = out, t = GetTime() }
    return out or nil
end

-- Vergleich unabhaengig von der Reihenfolge: "9 stärke" passt auf "+9 Stärke" und "Stärke +9"
local function Matches(e, text)
    if not (e and e.match and text) then return false end
    local l = text:lower()
    for _, m in ipairs(e.match) do
        local num, word = m:match("^(%d+)%s+(.+)$")
        if num then
            if l:find(word, 1, true) and l:find("%f[%d]" .. num .. "%f[%D]") then return true end
        elseif l:find(m, 1, true) then
            return true
        end
    end
    return false
end
TK.EnchMatches = Matches

-- Zustand je Platz: none (keine Empfehlung) / best / alt / other / missing / unknown (drauf, Text nicht lesbar)
function TK.EnchState(r, role)
    local best, alt = TK.EnchRec(role, r.slot.id)
    local has = r.enchant ~= nil
    local text = has and TK.EnchantText(r.link, r.slot.id) or nil
    local st
    if not has then st = "missing"
    elseif not text then st = "unknown"
    elseif best and Matches(best, text) then st = "best"
    elseif alt and Matches(alt, text) then st = "alt"
    else st = "other" end
    return { state = st, text = text, best = best, alt = alt }
end

-- Materialien: Name (aus dem Spiel, sonst unserer), Bestand (Taschen + Bank), AH-Preis
function TK.MatInfo(m)
    local id, n, fallback = m[1], m[2], m[3]
    local name = id and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    local have
    if id then
        local f = (C_Item and C_Item.GetItemCount) or GetItemCount
        if f then local ok, c = pcall(f, id, true); have = ok and tonumber(S(c)) or nil end
    end
    local price
    local F = ns.Flip
    if id and F and F.Prices then
        local p = F.Prices("item:" .. id)
        price = p and (p.ahMin or p.market) or nil
    end
    return { id = id, n = n, name = name or fallback, have = have, price = price }
end

function TK.EnchCost(e, times)
    times = times or 1
    local total, known, all = e.gold or 0, true, {}
    for _, m in ipairs(e.mats or {}) do
        local mi = TK.MatInfo(m)
        mi.n = mi.n * times
        all[#all + 1] = mi
        if mi.price then total = total + mi.price * mi.n
        elseif not (mi.have and mi.have >= mi.n) then known = false end
    end
    return all, total, known
end

-- Tooltip-Block fuer eine Verzauberung
function TK.EnchTipBlock(e, head, times)
    local C = ns.T.C
    local F = ns.Flip
    if not e then return end
    if e.none then
        GameTooltip:AddLine(head .. ": " .. e.short, C.dim[1], C.dim[2], C.dim[3])
        if e.note then GameTooltip:AddLine(e.note, C.dim[1], C.dim[2], C.dim[3], true) end
        return
    end
    GameTooltip:AddDoubleLine(head .. ": " .. e.short, e.name .. ((times or 1) > 1 and (" ×" .. times) or ""),
        C.accentHi[1], C.accentHi[2], C.accentHi[3], 1, 1, 1)
    local mats, total, known = TK.EnchCost(e, times)
    for _, mi in ipairs(mats) do
        local col = (mi.have and mi.have >= mi.n) and C.ok or (mi.have and mi.have > 0 and C.warn or C.text)
        GameTooltip:AddDoubleLine("  " .. mi.n .. "× " .. mi.name,
            (mi.have and (mi.have .. "/" .. mi.n .. " da") or "") .. (mi.price and ("  " .. F.Money(mi.price * mi.n, true)) or ""),
            col[1], col[2], col[3], C.dim[1], C.dim[2], C.dim[3])
    end
    if e.gold then GameTooltip:AddDoubleLine("  + Gebühr", F.Money(e.gold * (times or 1), true), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1) end
    if total > 0 then
        GameTooltip:AddDoubleLine("  Kosten (AH)", (known and "" or "mind. ") .. F.Money(total, true), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
    end
    local src = e.src or ""
    if e.skill then src = src .. " · Verzauberkunst " .. e.skill end
    if src ~= "" then GameTooltip:AddLine("  " .. src, C.dim[1], C.dim[2], C.dim[3], true) end
end
