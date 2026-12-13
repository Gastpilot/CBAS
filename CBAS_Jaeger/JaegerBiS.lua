-- CBAS - Jaeger: Pre-Raid-BiS und Anmeldung als Rolle "hunter" bei den Warri-Bausteinen
-- Quelle: conquestcapped.com "WoW Forever Hunter BiS" (Treffsicherheit/Lone Wolf) und
-- "WoW Forever Beast Mastery Hunter BiS", Stand 21.11.2026. Wowhead/Icy Veins hatten noch keine Stufe-60-Liste.
-- Raenge: 5 = Teil des BiS-Satzes (beide Seiten zusammengefuehrt), 4 = realistische Wahl / starke Alternative,
-- 3 = gute Alternative, 2 = Option. Nur Teile mit bekannter Quelle.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local HU = ns.Hunter

HU.BIS_SOURCE = "conquestcapped (MM + BM Pre-Raid), Stand 21.11.2026"

local L = {
    head = {
        { 5, 252605, "Black Dragonscale Helm", "Leatherworking" },
        { 4, 226887, "Beastmaster's Cap", "Tier 0.5 Questline" },
        { 4, 13404, "Mask of the Unforgiven", "Timmy the Cruel" },
    },
    neck = {
        { 5, 15411, "Mark of Fordring", "Quest: In Dreams" },
        { 4, 22340, "Pendant of Celerity", "Lord Valthalak" },
        { 3, 22150, "Beads of Ogre Might", "Falrin's Vendetta" },
    },
    shoulder = {
        { 5, 272106, "Darkspear Epaulets", "Exalted with Darkspear Raiders", "H" },
        { 4, 12927, "Truestrike Shoulders", "Pyroguard Emberseer" },
        { 4, 226884, "Beastmaster's Mantle", "Tier 0.5 Questline" },
        { 3, 15051, "Black Dragonscale Shoulders", "Leatherworking" },
    },
    back = {
        { 5, 272414, "Howler's Furs", "75x Tarnished Undermine Real" },
        { 4, 13340, "Cape of the Black Baron", "Baron Rivendare" },
    },
    chest = {
        { 5, 252483, "Dawn Armor", "Crafted: Leatherworking" },
        { 4, 226886, "Beastmaster's Tunic", "Tier 0.5 Questline" },
        { 3, 11726, "Savage Gladiator Chain", "Gorosh the Dervish" },
        { 3, 15050, "Black Dragonscale Breastplate", "Leatherworking" },
        { 2, 18530, "Ogre Forged Hauberk", "Mizzle the Crafty" },
    },
    wrist = {
        { 5, 13211, "Slashclaw Bracers", "Halycon" },
        { 5, 18375, "Bracers of the Eclipse", "Prince Tortheldrin" },
        { 4, 226885, "Beastmaster's Bindings", "Tier 0.5 Questline" },
        { 3, 19587, "Forest Stalker's Bracers", "Warsong Gulch Revered", "A" },
    },
    hands = {
        { 5, 15063, "Devilsaur Gauntlets", "Leatherworking" },
        { 4, 13963, "Voone's Vice Grips", "Quest: Warlord's Command / Maxwell's Mission" },
        { 4, 226883, "Beastmaster's Gauntlets", "Tier 0.5 Questline" },
    },
    waist = {
        { 5, 22232, "Marksman's Girdle", "Urok Doomhowl" },
        { 4, 272397, "Ranger's Belt", "Pix Xizzix" },
        { 3, 226888, "Beastmaster's Belt", "Tier 0.5 Questline" },
        { 2, 20150, "Defiler's Chain Girdle", "Friendly with The Defilers", "H" },
    },
    legs = {
        { 5, 15062, "Devilsaur Leggings", "Leatherworking" },
        { 4, 22673, "Outrider's Chain Leggings", "Warsong Gulch Exalted", "H" },
        { 4, 226882, "Beastmaster's Pants", "Tier 0.5 Questline" },
        { 3, 15052, "Black Dragonscale Leggings", "Leatherworking" },
    },
    feet = {
        { 5, 13967, "Windreaver Greaves", "Kirtonos the Herald" },
        { 5, 226881, "Beastmaster's Treads", "Tier 0.5 Questline" },
    },
    ring = {
        { 5, 272408, "Cutthroat's Signet", "75 Tarnished Undermine Real" },
        { 5, 18500, "Tarnished Elven Ring", "Mizzle the Crafty" },
        { 4, 19325, "Don Julio's Band", "Exalted with Stormpike Guard" },
        { 4, 17713, "Blackstone Ring", "Princess Theradras" },
        { 3, 13098, "Painweaver Band", "General Drakkisath" },
    },
    trinket = {
        { 5, 13965, "Blackhand's Breadth", "Quests: General Drakkisath's Demise; For The Horde!" },
        { 5, 22321, "Heart of Wyrmthalak", "Overlord Wyrmthalak" },
        { 4, 280071, "Flamebreak Talisman", "Unbound Spirit" },
        { 4, 280065, "Behemoth Bones", "Blackmaw Behemoth" },
        { 3, 13213, "Smolderweb's Eye", "Mother Smolderweb" },
        { 2, 272438, "Weakness Analyzer", "Pix Xizzix" },
    },
    -- Nahkampf: Zweihand (Tierherrschaft) oder Haupthand (Dolch-Paar mit Heartseeker)
    weapon = {
        { 5, 274419, "Bear Poking Stick", "Revered with Barkskin Burrow" },
        { 5, 280021, "Tooth of the Matriarch", "Direhorn Matriarch" },
        { 4, 279910, "Beastslayer's Trident", "Quest: Mapping the Way Forward / The Dark Crystal" },
        { 3, 12784, "Arcanite Reaper", "Blacksmithing" },
    },
    offhand = {
        { 5, 12783, "Heartseeker", "Blacksmithing" },
    },
    ranged = {
        { 5, 12653, "Riphook", "Shadow Hunter Vosh'gajin" },
        { 5, 18680, "Ancient Bone Bow", "Scholomance" },
        { 4, 280020, "Deep Jungle Rifle", "Thunderhoof" },
        { 4, 18388, "Stoneshatter", "Dire Maul" },
        { 3, 13023, "Eaglehorn Long Bow", "World BOE" },
        { 3, 19107, "Bloodseeker", "Quest: Hero of the Stormpike" },
        { 3, 18323, "Satyr's Bow", "Zevrim Thornhoof" },
        { 2, 2099, "Dwarven Hand Cannon", "World BOE" },
    },
}
HU.BIS = L
TK.BIS_ROLE.hunter = L

local X = TK.WHERE_X
X["Halycon"] = "Unterer Schwarzfels"
X["Mother Smolderweb"] = "Unterer Schwarzfels"
X["Thunderhoof"] = "Terrasse des Formers"
X["Direhorn Matriarch"] = "Terrasse des Formers"
X["Quest: Mapping the Way Forward / The Dark Crystal"] = "Terrasse des Formers (Quest)"
X["Unbound Spirit"] = "Blackmaw Hold"
X["Exalted with Darkspear Raiders"] = "Dunkelspeer (Ruf)"
X["Revered with Barkskin Burrow"] = "Barkskin Burrow (Ruf)"
X["Dire Maul"] = "Düsterbruch"
X["Scholomance"] = "Scholomance"
X["Warsong Gulch Revered"] = "Kriegshymnenschlucht (Ruf)"
X["Timmy the Cruel"] = "Stratholme"

-- Plaetze: Nahkampf/Nebenhand/Fernkampf statt Waffe/Schild
HU.SLOTS = {
    { id = 1, name = "Kopf", ench = "opt", tip = "Arkanum mit Beweglichkeit (Ruf-Verzauberung)" },
    { id = 2, name = "Hals", ench = "yes", tip = "+5 Beweglichkeit (neu in Forever)" },
    { id = 3, name = "Schultern", ench = "opt", tip = "Ruf-Verzauberung (Angriffskraft)" },
    { id = 15, name = "Rücken", ench = "yes", tip = "+3 Beweglichkeit" },
    { id = 5, name = "Brust", ench = "yes", tip = "+4 alle Werte" },
    { id = 9, name = "Handgelenke", ench = "yes", tip = "+7 Intelligenz oder +9 Ausdauer" },
    { id = 10, name = "Hände", ench = "yes", tip = "+7 Beweglichkeit" },
    { id = 6, name = "Taille" },
    { id = 7, name = "Beine", ench = "opt", tip = "Arkanum (wie Kopf)" },
    { id = 8, name = "Füße", ench = "yes", tip = "+7 Beweglichkeit" },
    { id = 11, name = "Ring 1" },
    { id = 12, name = "Ring 2" },
    { id = 13, name = "Schmuck 1" },
    { id = 14, name = "Schmuck 2" },
    { id = 16, name = "Nahkampf", ench = "yes", tip = "Zweihand +25 Beweglichkeit, Einhand +15 Beweglichkeit (zählt auch für Schüsse)" },
    { id = 17, name = "Nebenhand" },
    { id = 18, name = "Fernkampf", ench = "yes", tip = "Zielfernrohr: Biznicks Accurascope (+3 % Treffer) oder Sniper-Zielfernrohr (+7 Schaden)" },
}
HU.SLOT_LIST = { [1] = "head", [2] = "neck", [3] = "shoulder", [15] = "back", [5] = "chest", [9] = "wrist", [10] = "hands",
    [6] = "waist", [7] = "legs", [8] = "feet", [11] = "ring", [12] = "ring", [13] = "trinket", [14] = "trinket",
    [16] = "weapon", [17] = "offhand", [18] = "ranged" }

-- Gewichte je Einheit (Treffer/Krit in %, Rest in Punkten). Grob: 1 % Krit = 53 Beweglichkeit (Wowhead, Nov. 2026)
-- -> ~20 Bew. Wert, 1 Bewegl. = 2 Fernkampf-AP. Treffer bis zum Cap etwas ueber Krit, darueber nichts.
-- Waffen-DPS zaehlt nur auf der Fernkampfwaffe (Nahkampf-DPS bringt dem Jaeger nichts).
HU.FOCUS = {
    caps = { name = "Treffer zuerst", hit = 22, hitOver = 0, agi = 1, ap = 0.45, crit = 20, int = 0.3, wdps = 7, sta = 0.05,
        tip = "Treffer bis 8 % zählt am meisten, darüber nichts. Dann Fernkampf-DPS der Waffe, Beweglichkeit, Krit, Angriffskraft; Intelligenz ein wenig. Nur Teile aus der Liste." },
    wowhead = { name = "Liste", list = true, tip = "Genau die Reihenfolge der conquestcapped-Liste, ohne CBAS-Bewertung." },
}
HU.FOCUS_ORDER = { "caps", "wowhead" }

function HU.SwapValue(fx, base, out, inn, sid)
    local function d(k) return (inn[k] or 0) - (out[k] or 0) end
    local v = 0
    for _, k in ipairs({ "agi", "ap", "crit", "int", "sta" }) do v = v + (fx[k] or 0) * d(k) end
    if sid == 18 then v = v + (fx.wdps or 0) * d("wdps") end
    local dHit = d("hit") * TK.HIT_UNIT
    local function H(t) return fx.hit * math.min(t, base.hitCap) + fx.hitOver * math.max(0, t - base.hitCap) end
    v = v + H(base.hit + dHit) - H(base.hit)
    return v
end

-- Nebenhand zaehlt nicht, wenn eine Zweihandwaffe getragen wird (oder gar keine Nebenhand)
function HU.SkipSlot(sid)
    if sid ~= 17 then return false end
    local mh = GetInventoryItemLink and GetInventoryItemLink("player", 16)
    local info = mh and HU.ItemInstant(mh)
    if info and info.loc == "INVTYPE_2HWEAPON" then return true end
    return false
end

TK.ROLES.hunter = {
    bis = L, slots = HU.SLOTS, slotList = HU.SLOT_LIST,
    focus = HU.FOCUS, focusOrder = HU.FOCUS_ORDER, focusKey = "hfocus", focusDefault = "caps",
    swap = HU.SwapValue, skip = HU.SkipSlot,
    ready = function(s) return HU.Ready(HU.Stats()) end,
    useful = { hit = true, crit = true, agi = true, ap = true, int = true, wdps = true },
    statOrder = { "wdps", "hit", "agi", "crit", "ap", "int", "sta" },
    statsTitle = "Jäger-Werte", colKey = "hcols",
    dollCap = "Ausrüstung · Jäger-BiS", src = "Liste: conquestcapped, 21.11.", listName = "Jäger-Liste: ",
    consCap = "Consumables · Jäger", source = HU.BIS_SOURCE,
    capsText = "Bewertet bis zu deinem Treffer-Cap (8 % gegen Raid-Bosse); Waffen-DPS nur bei der Fernkampfwaffe.",
    projParts = { "hit" },
}

-- Verzauberungs-Empfehlungen und Consumables des Jaegers
TK.ENCH_REC.hunter = { [1] = { "vora", "rapid" }, [2] = { "nagi" }, [3] = { "none" }, [15] = { "cagi" }, [5] = { "stats" },
        [10] = { "gagi", "gagi10" }, [7] = { "vora", "rapid" }, [8] = { "fagi", "speed" } }
-- Jaeger (Fernkampf): Beweglichkeit, Treffer, Mana
TK.Cons.LIST.hunter = {
        { "flask", "titans", core = "Fläschchen" }, { "flask", "natacc", core = "Fläschchen" }, { "flask", "nataggr", core = "Fläschchen" },
        { "elixir", "mongoose", core = "Beweglichkeits-Elixier" }, { "elixir", "gagi", core = "Beweglichkeits-Elixier" }, { "elixir", "ferocity", core = "Beweglichkeits-Elixier" },
        { "potion", "manapot", core = "Manatrank" }, { "potion", "heal", core = "Heiltrank" }, { "potion", "fap" }, { "potion", "lip" }, { "potion", "hstone" },
        { "food", special = "fed", core = "Essen" }, { "food", "squid" }, { "food", "nightfin" },
        { "bomb", "dynamite" }, { "bomb", "thorium" },
    }

-- Skillung des Jaegers: Baeume 1 Tierherrschaft, 2 Treffsicherheit, 3 Ueberleben (alle Fernkampf-DD)
TK.CLASS_SPECS.HUNTER = {
    trees = { "Tierherrschaft", "Treffsicherheit", "Überleben" },
    specIds = { [253] = 1, [254] = 2, [255] = 3 },
    core = { { 19574, 1 }, { 19506, 2 }, { 19386, 3 } },   -- Zorn des Wildtiers, Volltreffer-Aura, Stich des Flügeldrachen
    names = { { { "tierherrschaft", "beast" }, 1 }, { { "treffsicherheit", "marksman" }, 2 }, { { "überleben", "survival" }, 3 } },
    role = function() return "hunter" end,
}
