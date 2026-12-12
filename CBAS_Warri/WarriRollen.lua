-- CBAS Warri: meldet die Krieger-Rollen (tank, fury) bei der Klassen-Basis an
-- Plaetze, Ausrichtungen, Bewertung, Texte, Verzauberungs-Empfehlungen, Consumables und die Skillungs-Erkennung.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen

TK.BIS_SOURCE = "Wowhead (Riyani), Phase 1 Pre-Raid, Stand 22.11.2026"

-- Texte der Ausrichtungs-Knoepfe
TK.FOCUS.surv.tip = "Verteidigung, Ausdauer, Ausweichen, Parieren, Blocken zählen am meisten; Treffer nur bis zum Cap. Nur Teile aus der Wowhead-Liste."
TK.FOCUS.bal.tip = "Erst die Caps: Verteidigung bis krit-immun und Treffer bis zum Cap zählen voll, darüber kaum. Danach Ausdauer und Vermeidung. Nur Teile aus der Wowhead-Liste."
TK.FOCUS.threat.tip = "Treffer bis zum Cap und Waffenkunde bis keine Paraden mehr zählen am meisten, dazu Stärke und Krit. Verteidigung bis krit-immun zählt weiter. Nur Teile aus der Wowhead-Liste."
TK.FOCUS.wowhead.tip = "Genau die Reihenfolge der Wowhead-Liste, ohne CBAS-Bewertung (eher Bedrohung, z. B. Lionheart Helm)."
TK.FOCUS.wowhead.list = true
TK.FFOCUS.wowhead.tip = "Liste von Wowhead (Babyhoof, Stand 05.12.2026): BiS / Great / Good / Option. Wowhead hat nur diese eine Liste."
TK.FFOCUS.wowtbc.tip = "Liste von wowtbc.gg (Pre-Raid, gesimmt): absolutes BiS mit allen Alternativen. Ohne Ranked-PvP und epische BoE-Weltdrops."
TK.FFOCUS.real.tip = "Realistische wowtbc-Liste: zusätzlich ohne alle Epics und BoE-Weltdrops. Nochmal klicken = zurück zur absoluten Liste."
TK.FFOCUS.real.active = function(db, f) return f == "wowtbc" and db.fReal end

-- Kurzname der aktuellen Fury-Liste (Dashboard, Tabellen-Kopf)
function TK.FuryListName()
    local k = TK.FuryListKey and TK.FuryListKey() or "wowhead"
    return (k == "wowtbcR" and "wowtbc realistisch") or (k == "wowtbc" and "wowtbc absolut") or "Wowhead 05.12."
end

local function ScoreGain(base, out, inn)
    local a = TK.Score(inn)
    if not a then return nil end
    return a - (TK.Score(out) or 0)
end

TK.ROLES.tank = {
    class = "WARRIOR", slots = TK.SLOTS, slotList = TK.SLOT_LISTS.tank,
    focus = TK.FOCUS, focusOrder = TK.FOCUS_ORDER, focusKey = "focus", focusDefault = "bal",
    -- Tank-Grenzen: Verteidigung bis krit-immun; Waffenkunde bei "Bedrohung" bis keine Paraden mehr
    base = function(b, s, L, o, focus)
        b.defCap = 5 * L + 125
        if focus == "threat" then b.expCap = o.parry end
    end,
    swap = TK.SwapValue,
    listGain = ScoreGain,
    skipEnchant = function(sid) return sid == 17 and not TK.HasShield() end,
    useful = TK.TANKY, statOrder = TK.STAT_ORDER, colKey = "cols",
    ready = function(s) return TK.Ready(s) end,
    projParts = { "def", "hit" },
    dollCap = "Ausrüstung · Tank-BiS", listName = "Tank-Liste: ", src = "Liste: Wowhead, Phase 1, Stand 22.11.",
    consCap = "Consumables · Tank", source = TK.BIS_SOURCE,
    capsText = "Bewertet bis zu deinen Caps (Verteidigung krit-immun, Treffer-Cap).",
}

TK.ROLES.fury = {
    class = "WARRIOR", slots = TK.SLOTS_FURY, slotList = TK.SLOT_LISTS.fury,
    focus = TK.FFOCUS, focusOrder = TK.FFOCUS_ORDER, focusKey = "ffocus", focusDefault = "wowhead",
    -- Schalter "Realistisch": gilt fuer die wowtbc-Liste (Wowhead hat keine realistische Liste)
    onFocus = function(key, db)
        if key == "real" then
            if db.ffocus ~= "wowtbc" then db.ffocus = "wowtbc"; db.fReal = true else db.fReal = not db.fReal end
        else
            db.ffocus = key
        end
    end,
    sync = function() TK.SyncFury() end,
    otherLists = function() return TK.FURY_LISTS or {} end,
    swap = TK.FurySwapValue,
    -- Gewinn in den Listen-Modi: Fury-Gewichte bis zu den Caps (nicht Tank-Punkte)
    listGain = function(base, out, inn) return TK.FurySwapValue(TK.FURY_WEIGHTS, base, out, inn) end,
    skipEnchant = function(sid) return sid == 17 and TK.HasShield() end,
    useful = TK.DPSY, statOrder = TK.STAT_ORDER_FURY, colKey = "fcols",
    ready = function(s) return TK.FuryReady(s) end,
    projParts = { "hit", "exp" },
    dollCap = "Ausrüstung · Fury-BiS", listName = "Fury-Liste: ",
    src = function() return "Liste: " .. TK.FuryListName() end,
    consCap = "Consumables · Fury",
    source = function() TK.SyncFury(); return TK.BIS_SOURCE_FURY end,
    topText = function()
        TK.SyncFury()
        return "Rang = wo dein Teil in der Liste steht (– = nicht drin). Ziel = nächstbesseres Teil der Liste, das dir noch fehlt. Quelle: " .. TK.BIS_SOURCE_FURY .. "."
    end,
    capsText = "Bewertet bis zu deinen Caps (Treffer 8 %, Auto-Angriffe 27 %, Waffenkunde 6,5 %).",
}

-- Verzauberungs-Empfehlungen: { beste, Alternative }
TK.ENCH_REC.fury = { [1] = { "vora", "rapid" }, [2] = { "nstr", "nagi" }, [3] = { "none" }, [15] = { "cagi" }, [5] = { "stats" },
        [9] = { "bstr", "bstr7" }, [10] = { "gstr", "gstr10" }, [7] = { "vora", "rapid" }, [8] = { "fagi", "speed" },
        [16] = { "crusader", "wstr" }, [17] = { "crusader", "wstr" } }
TK.ENCH_REC.tank = { [1] = { "const", "prot" }, [2] = { "nagi", "ndef" }, [3] = { "none" }, [15] = { "cagi", "cdef" }, [5] = { "stats", "csta" },
        [9] = { "bsta", "bdef" }, [10] = { "gagi", "gagi10" }, [7] = { "const", "prot" }, [8] = { "speed", "fsta" },
        [16] = { "crusader", "wstr" }, [17] = { "ssta" } }

-- Consumables je Rolle
TK.Cons.LIST.tank = {
        { "flask", "titans", core = "Fläschchen" }, { "flask", "natprec", core = "Fläschchen" },
        { "elixir", "def", core = "Rüstungs-Elixier" }, { "elixir", "gfort", core = "Leben-Elixier" }, { "elixir", "brute" }, { "elixir", "troll" },
        { "potion", "stone", core = "Steinschild" }, { "potion", "rage", core = "Wuttrank" }, { "potion", "heal", core = "Heiltrank" },
        { "potion", "fap", core = "Freie Aktion" }, { "potion", "lip" }, { "potion", "hstone" },
        { "food", special = "fed", core = "Essen" }, { "food", "chops" }, { "food", "turtle" }, { "food", "armorfish" }, { "food", "dumplings" }, { "food", "rumsey" },
        { "weapon", special = "mh", core = "Waffenstein" }, { "weapon", "dsharp" }, { "weapon", "dweight" },
        { "bomb", "dynamite" }, { "bomb", "sapper" }, { "bomb", "thorium" },
    }
TK.Cons.LIST.fury = {
        { "flask", "titans", core = "Fläschchen" }, { "flask", "nataggr", core = "Fläschchen" }, { "flask", "natacc", core = "Fläschchen" },
        { "elixir", "grizzly", core = "Krit-Elixier" }, { "elixir", "mongoose", core = "Krit-Elixier" }, { "elixir", "gstr" }, { "elixir", "gagi" }, { "elixir", "ferocity" },
        { "elixir", "firewater", core = "Feuerwasser" },
        { "potion", "rage", core = "Wuttrank" }, { "potion", "frenzy" }, { "potion", "heal", core = "Heiltrank" }, { "potion", "fap" }, { "potion", "lip" }, { "potion", "hstone" },
        { "food", special = "fed", core = "Essen" }, { "food", "dumplings" }, { "food", "bruscitti" }, { "food", "stag" }, { "food", "mightfish" }, { "food", "squid" }, { "food", "sunfruit" },
        { "weapon", special = "mh", core = "Stein Haupthand" }, { "weapon", special = "oh", core = "Stein Nebenhand" },
        { "weapon", "elem" }, { "weapon", "dsharp" }, { "weapon", "dweight" }, { "weapon", "consec" },
        { "other", "jpower" }, { "other", "jmight" }, { "other", "roids" },
        { "bomb", "dynamite" }, { "bomb", "sapper" },
    }

-- Skillung: Krieger-Baeume 1 Waffen, 2 Furor, 3 Schutz
TK.CLASS_SPECS.WARRIOR = {
    trees = { "Waffen", "Furor", "Schutz" },
    specIds = { [71] = 1, [72] = 2, [73] = 3 },
    core = { { 23922, 3 }, { 23881, 2 }, { 12294, 1 } },    -- Schildschlag, Blutdurst, Toedlicher Stoss
    names = { { { "schutz", "protection" }, 3 }, { { "furor", "fury" }, 2 }, { { "waffen", "arms" }, 1 } },
    role = function(tree, specRole) return (specRole == "TANK" or tree == 3) and "tank" or "fury" end,
}

-- Rolle nach Skillung (Ausruestung nur, wenn die Talente nicht lesbar sind)
function TK.SpecRole(s)
    local sp = TK.Spec()
    if sp and (sp.role == "tank" or sp.role == "fury") then return sp.role, sp end
    s = s or TK.Stats()
    return s.shield and "tank" or "fury", nil
end

-- passt die Ausruestung zur Skillung?
function TK.Role(s)
    local role = TK.SpecRole(s)
    local oh = GetInventoryItemLink and GetInventoryItemLink("player", 17)
    local dw = false
    if oh and not s.shield then
        local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
        local ok, _, _, _, loc = pcall(f, oh)
        dw = ok and (loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND")
    end
    local Hx = ns.T.HEX
    if role == "tank" then
        if not s.shield then return "Tank", Hx.bad .. "Schutz-Skillung, aber kein Schild!|r" end
        local st = TK.InDefStance()
        return "Tank", st == true and "Schild + Verteidigungshaltung" or (Hx.warn .. "nicht in Verteidigungshaltung|r")
    end
    if s.shield then return "Fury", Hx.warn .. "DD-Skillung, aber Schild angelegt|r" end
    return "Fury", dw and "zwei Einhänder" or (Hx.warn .. "keine zwei Einhänder|r")
end

-- Caches und Ansichten bei Aenderungen
TK.OnDirty(function() if TK.FuryDirty then TK.FuryDirty() end end)
TK.OnChanged(function()
    if TK.FuryUI and TK.FuryUI.panel and TK.FuryUI.panel:IsVisible() then TK.FuryUI:Refresh() end
    if TK.Dash and TK.Dash.panel and TK.Dash.panel:IsVisible() then TK.Dash:Refresh() end
end)

-- Lage: Tank-Zeile (Verteidigung, Schmetterschlaege, Verzauberungen) oder Fury-Zeile
ns.LageRow(function() return TK.HomeRow() or (TK.FuryHomeRow and TK.FuryHomeRow()) end)
