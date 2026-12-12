-- CBAS - Warri: Pre-Raid-BiS (Tank) und Upgrade-Suche
-- Quelle: Wowhead "Protection Warrior Tank Best in Slot Gear - WoW: Forever" (Riyani),
-- Phase 1 = Pre-Raid, Stand 22.11.2026 (Patch 1.60.1), eher defensiv ausgelegt.
-- Raenge: 5 BiS, 4.5 Offensiv-BiS, 4 sehr gut, 3 gut, 2 Option.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Tank

TK.BIS_SOURCE = "Wowhead (Riyani), Phase 1 Pre-Raid, Stand 22.11.2026"
TK.RANK = { [5] = "BiS", [4.5] = "Off-BiS", [4] = "Sehr gut", [3] = "Gut", [2] = "Option" }
-- weitere Rollen (z. B. Jaeger) melden sich hier an:
-- TK.ROLES[role] = { bis, slots, slotList, focus, focusOrder, focusKey, focusDefault, swap(fx, base, out, inn, sid),
--   skip(sid), ready(s), dollCap, src, listName, consCap, statOrder, capsText }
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
    -- Fury-Liste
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

-- { rank, id, name, src, fraktion }  fraktion: "A" nur Allianz, "H" nur Horde, nil = beide
local L = {
    head = {
        { 5, 12640, "Lionheart Helm", "Blacksmithing" },
        { 4, 22411, "Helm of the Executioner", "Baron Rivendare" },
        { 4, 226869, "Faceguard of Heroism", "Tier 0.5 Questline" },
        { 4, 226860, "Crown of Heroism", "Tier 0.5 Questline" },
        { 3, 12620, "Enchanted Thorium Helm", "Blacksmithing" },
        { 2, 287019, "Defias Enforcer's Mask", "Alcaz Prison" },
    },
    shoulder = {
        { 5, 226867, "Pauldrons of Heroism", "Tier 0.5 Questline" },
        { 4.5, 287022, "Spaulders of Containment", "Alcaz Prison" },
        { 4, 12557, "Ebonsteel Spaulders", "Princess Moira Bronzebeard" },
        { 4, 20517, "Razorsteel Shoulders", "Quest: Voodoo Feathers" },
        { 3, 272637, "Premier Mortarplate Shoulders", "10x Arathi Basin Mark of Honor & 6350 Honor Points" },
        { 2, 250577, "Sentinel's Pauldrons", "Blacksmithing" },
    },
    back = {
        { 5, 272415, "Stalwart Cloak", "75x Tarnished Undermine Real" },
        { 4.5, 272414, "Howler's Furs", "75x Tarnished Undermine Real" },
        { 4, 18511, "Shifting Cloak", "Leatherworking" },
        { 3, 13397, "Stoneskin Gargoyle Cape", "Stonespine" },
        { 2, 276737, "Cloak of the Tidemistress", "Tidemistress Ca'zass" },
    },
    chest = {
        { 5, 12895, "Breastplate of the Chromatic Flight", "Quest: Breastplate of the Chromatic Flight" },
        { 4.5, 226862, "Breastplate of Heroism", "Tier 0.5 Questline" },
        { 4, 11726, "Savage Gladiator Chain", "Gorosh the Dervish" },
        { 4, 226872, "Chestguard of Heroism", "Tier 0.5 Questline" },
        { 3, 280073, "Burnished Pridescales", "Unbound Spirit" },
        { 2, 15413, "Ornate Adamantium Breastplate", "Quest: In Dreams" },
    },
    wrist = {
        { 5, 226865, "Wristguards of Heroism", "Tier 0.5 Questline" },
        { 4.5, 12936, "Battleborn Armbraces", "Warchief Rend Blackhand" },
        { 4, 280010, "Gargantuan Wristguards", "Titanosaur" },
        { 3, 13400, "Vambraces of the Sadist", "Timmy the Cruel" },
        { 2, 280061, "Spike Crested Bracers", "Bonesnout the Unbroken" },
    },
    hands = {
        { 5, 226870, "Handguards of Heroism", "Tier 0.5 Questline" },
        { 4.5, 226861, "Gauntlets of Heroism", "Tier 0.5 Questline" },
        { 4.5, 14551, "Edgemaster's Handguards", "World BOE" },
        { 4, 13162, "Reiver Claws", "Overlord Wyrmthalak" },
        { 3, 280086, "Octofinger Gauntlets", "Tunnelweb Matriarch" },
        { 2, 12639, "Stronghold Gauntlets", "Blacksmithing" },
        { 2, 867, "Gloves of Holy Might", "World BOE" },
    },
    waist = {
        { 5, 272403, "Valiant's Waistguard", "100x Tarnished Undermine Real" },
        { 4.5, 276742, "Girdle of Extracted Answers", "The Questioner" },
        { 4, 13142, "Brigam Girdle", "General Drakkisath" },
        { 3, 226866, "Waistguard of Heroism", "Tier 0.5 Questline" },
        { 2, 13502, "Handcrafted Mastersmith Girdle", "Goraluk Anvilcrack" },
    },
    legs = {
        { 5, 13498, "Handcrafted Mastersmith Leggings", "Goraluk Anvilcrack" },
        { 4, 22672, "Sentinel's Plate Legguards", "Exalted with Silverwing Sentinels", "A" },
        { 4, 22651, "Outrider's Plate Legguards", "Exalted with Warsong Outriders", "H" },
        { 3, 226868, "Legguards of Heroism", "Tier 0.5 Questline" },
        { 3, 280024, "Legplates of Reinforced Crystal", "Nanaya" },
        { 2, 22328, "Legplates of Vigilance", "Sothos and Jarien's Heirlooms" },
    },
    feet = {
        { 5, 287033, "Furbolg Berserker's Boots", "Blackmaw Hold" },
        { 4, 226871, "Sabatons of Heroism", "Tier 0.5 Questline" },
        { 3, 13259, "Ribsteel Footguards", "Urok Doomhowl" },
        { 3, 13070, "Sapphiron's Scale Boots", "World Drop" },
        { 2, 18521, "Grimy Metal Boots", "King Gordok" },
    },
    neck = {
        { 5, 19491, "Amulet of the Darkmoon", "Quest: 1200 Tickets - Amulet of the Darkmoon" },
        { 4, 22150, "Beads of Ogre Might", "Falrin's Vendetta" },
        { 4, 15411, "Mark of Fordring", "Quest: In Dreams" },
        { 4, 275736, "Horn of Ve'han", "Quest: Work Well Done" },
        { 3, 17044, "Will of the Martyr", "Aurius' Reckoning" },
        { 2, 13091, "Medallion of Grand Marshal Morris", "World BOE" },
    },
    ring = {
        { 5, 19325, "Don Julio's Band", "Exalted with Stormpike Guard" },
        { 4, 272408, "Cutthroat's Signet", "75 Tarnished Undermine Real" },
        { 4, 17713, "Blackstone Ring", "Princess Theradras" },
        { 4, 12548, "Magni's Will", "Quest: The Princess's Surprise", "A" },
        { 4, 13098, "Painweaver Band", "General Drakkisath" },
        { 3, 2246, "Myrmidon's Signet", "World BOE" },
        { 2, 13373, "Band of Flesh", "Ramstein the Gorger" },
        { 2, 280015, "Venomvessel Ring", "Venomridge" },
    },
    trinket = {
        { 5, 272437, "Adaptive Combat Assistant", "125x Tarnished Undermine Real" },
        { 4, 18466, "Royal Seal of Eldre'Thalas", "Quest: Codex of Defense" },
        { 4, 22321, "Heart of Wyrmthalak", "Overlord Wyrmthalak" },
        { 4, 19289, "Darkmoon Card: Maelstrom", "Elementals Deck" },
        { 3, 272440, "Defender's Grip Stabilizer", "125x Tarnished Undermine Real" },
        { 3, 280065, "Behemoth Bones", "Blackmaw Behemoth" },
        { 3, 11815, "Hand of Justice", "Emperor Dagran Thaurissan" },
        { 3, 13965, "Blackhand's Breadth", "Quests: General Drakkisath's Demise; For The Horde!" },
        { 3, 14557, "The Lion Horn of Stormwind", "World BOE" },
        { 2, 11810, "Force of Will", "General Angerforge" },
        { 2, 20071, "Talisman of Arathor", "Friendly with The League of Arathor", "A" },
        { 2, 20072, "Defiler's Talisman", "Friendly with The Defilers", "H" },
    },
    weapon = {
        { 5, 11684, "Ironfoe", "Emperor Dagran Thaurissan" },
        { 4, 22384, "Persuader", "Blacksmithing" },
        { 4, 13952, "Iceblade Hacker", "Ras Frostwhisper" },
        { 4, 12590, "Felstriker", "Warchief Rend Blackhand" },
        { 4, 15806, "Mirah's Song", "Quest: Kirtonos the Herald" },
        { 4, 280022, "Scaleguard Scimitar", "Direhorn Matriarch" },
        { 4, 12940, "Dal'Rend's Sacred Charge", "Warchief Rend Blackhand" },
        { 3, 280012, "Talon of Tor'Rel", "Tor'Rel" },
        { 3, 2244, "Krol Blade", "World BOE" },
        { 3, 17705, "Thrash Blade", "Quest: Corruption of Earth and Seed" },
        { 2, 280029, "Cinderedge Crescent", "Cinder" },
    },
    shield = {
        { 5, 19321, "The Immovable Object", "Exalted with Stormpike Guard" },
        { 4.5, 1169, "Blackskull Shield", "World BOE" },
        { 4, 18696, "Intricately Runed Shield", "Ras Frostwhisper" },
        { 4, 18673, "Avalanchion's Stony Hide", "Avalanchion" },
        { 4, 280063, "Bloodfur Bulwark", "Withermaw" },
        { 3, 18499, "Barrier Shield", "Mizzle the Crafty" },
        { 2, 12602, "Draconian Deflector", "General Drakkisath" },
    },
    ranged = {
        { 5, 18323, "Satyr's Bow", "Zevrim Thornhoof" },
        { 4, 280020, "Deep Jungle Rifle", "Thunderhoof" },
        { 3, 19107, "Bloodseeker", "Quest: Hero of the Stormpike" },
        { 3, 12651, "Blackcrow", "Shadow Hunter Vosh'gajin" },
        { 3, 280083, "Truesight Rifle", "Sabella No-Eyes" },
        { 3, 16996, "Gorewood Bow", "Quest: The Scarlet Oracle, Demetria" },
        { 2, 2100, "Precisely Calibrated Boomstick", "World BOE" },
    },
}
TK.BIS = L

-- Fury (2x Einhand): Wowhead "Fury Warrior DPS Best in Slot Gear - WoW: Forever" (Babyhoof),
-- Pre-Raid, Stand 23.11.2026 – laut Autor "komplett spekulativ, nicht bestaetigt".
-- Mehrere "BiS" je Platz sind dort gleichwertig. Zweihaender-Tabelle bewusst weggelassen.
TK.BIS_SOURCE_FURY = "Wowhead (Babyhoof), Pre-Raid, Stand 23.11.2026 – laut Autor spekulativ"
local F = {
    head = {
        { 5, 12640, "Lionheart Helm", "Blacksmithing" },
        { 4, 12587, "Eye of Rend", "Warchief Rend Blackhand" },
        { 3, 20521, "Fury Visor", "Quest: Voodoo Feathers" },
        { 3, 11735, "Ragefury Eyepatch", "Hurley Blackbreath" },
    },
    shoulder = {
        { 5, 22241, "Dark Warder's Pauldrons", "Warder Stilgiss" },
        { 4, 12927, "Truestrike Shoulders", "Pyroguard Emberseer" },
        { 3, 14503, "Death's Clutch", "Ras Frostwhisper" },
        { 2, 20517, "Razorsteel Shoulders", "Quest: Voodoo Feathers" },
    },
    back = {
        { 5, 272414, "Howler's Furs", "75x Tarnished Undermine Real" },
        { 4, 13340, "Cape of the Black Baron", "Baron Rivendare" },
        { 3, 11626, "Blackveil Cape", "High Interrogator Gerstahn" },
        { 2, 22337, "Shroud of Domination", "Lord Valthalak" },
    },
    chest = {
        { 5, 252484, "Timbermaw Tunic", "Crafted" },
        { 4, 252483, "Dawn Armor", "Crafted" },
        { 3, 11726, "Savage Gladiator Chain", "Gorosh the Dervish" },
        { 2, 13944, "Tombstone Breastplate", "Darkmaster Gandling" },
    },
    wrist = {
        { 5, 12936, "Battleborn Armbraces", "Warchief Rend Blackhand" },
        { 5, 19578, "Berserker Bracers", "Warsong Gulch Revered" },
        { 3, 13400, "Vambraces of the Sadist", "Timmy the Cruel" },
        { 2, 18375, "Bracers of the Eclipse", "Prince Tortheldrin" },
    },
    hands = {
        { 5, 272095, "Raider Gauntlets", "Creeg Bothunk" },
        { 5, 15063, "Devilsaur Gauntlets", "Leatherworking" },
        { 3, 226861, "Gauntlets of Heroism", "Tier 0.5 Questline" },
        { 2, 19049, "Timbermaw Brawlers", "Leatherworking" },
    },
    waist = {
        { 5, 272403, "Valiant's Waistguard", "100x Tarnished Undermine Real" },
        { 5, 16482, "Marshal's Plate Girdle", "Rank 9 PvP", "A" },
        { 5, 16547, "General's Plate Girdle", "Rank 9 PvP", "H" },
        { 3, 13959, "Omokk's Girth Restrainer", "Quest: Warlord's Command / Maxwell's Mission" },
    },
    legs = {
        { 5, 15062, "Devilsaur Leggings", "Leatherworking" },
        { 5, 22672, "Sentinel's Plate Legguards", "Warsong Gulch Exalted", "A" },
        { 5, 22651, "Outrider's Plate Legguards", "Warsong Gulch Exalted", "H" },
        { 3, 13498, "Handcrafted Mastersmith Leggings", "Goraluk Anvilcrack" },
        { 2, 226859, "Legplates of Heroism", "Tier 0.5 Questline" },
    },
    feet = {
        { 5, 287033, "Furbolg Berserker's Boots", "Blackmaw Hold" },
        { 5, 226857, "Battleboots of Heroism", "Tier 0.5 Questline" },
        { 3, 12555, "Battlechaser's Greaves", "Blackrock Depths" },
        { 3, 13967, "Windreaver Greaves", "Kirtonos the Herald" },
    },
    neck = {
        { 5, 15411, "Mark of Fordring", "Quest: In Dreams" },
        { 5, 19491, "Amulet of the Darkmoon", "Quest: 1200 Tickets - Amulet of the Darkmoon" },
        { 3, 22150, "Beads of Ogre Might", "Falrin's Vendetta" },
        { 2, 12929, "Emberfury Talisman", "Pyroguard Emberseer" },
    },
    ring = {
        { 5, 272408, "Cutthroat's Signet", "75 Tarnished Undermine Real" },
        { 5, 19325, "Don Julio's Band", "Exalted with Stormpike Guard" },
        { 3, 12548, "Magni's Will", "Quest: The Princess's Surprise", "A" },
        { 3, 13098, "Painweaver Band", "General Drakkisath" },
        { 3, 17713, "Blackstone Ring", "Princess Theradras" },
    },
    trinket = {
        { 5, 13965, "Blackhand's Breadth", "Quests: General Drakkisath's Demise; For The Horde!" },
        { 5, 22321, "Heart of Wyrmthalak", "Overlord Wyrmthalak" },
        { 3, 13209, "Seal of the Dawn", "Quest: The Active Agent" },
        { 2, 272437, "Adaptive Combat Assistant", "125x Tarnished Undermine Real" },
        { 2, 11815, "Hand of Justice", "Emperor Dagran Thaurissan" },
        { 2, 260205, "Highborne Research Tablet", "Quest: Your Final Reward" },
    },
    mainhand = {
        { 5, 22384, "Persuader", "Blacksmithing" },
        { 5, 11684, "Ironfoe", "Emperor Dagran Thaurissan" },
        { 4, 12940, "Dal'Rend's Sacred Charge", "Warchief Rend Blackhand" },
        { 3, 19104, "Stormstrike Hammer", "Alterac Valley Revered" },
        { 3, 19103, "Frostbite", "Alterac Valley Revered" },
        { 3, 6622, "Sword of Zeal", "World Drop" },
        { 3, 13361, "Skullforge Reaver", "Baron Rivendare" },
    },
    offhand = {
        { 5, 22384, "Persuader", "Blacksmithing" },
        { 5, 871, "Flurry Axe", "World Drop" },
        { 3, 19104, "Stormstrike Hammer", "Alterac Valley Revered" },
        { 3, 19103, "Frostbite", "Alterac Valley Revered" },
        { 3, 12939, "Dal'Rend's Tribal Guardian", "Warchief Rend Blackhand" },
        { 3, 15806, "Mirah's Song", "Quest: Kirtonos the Herald" },
    },
    ranged = {
        { 5, 19107, "Bloodseeker", "Quest: Hero of the Stormpike" },
        { 5, 12651, "Blackcrow", "Shadow Hunter Vosh'gajin" },
        { 4, 18323, "Satyr's Bow", "Zevrim Thornhoof" },
        { 4, 280020, "Deep Jungle Rifle", "Thunderhoof" },
    },
}
TK.BIS_FURY = F
TK.BIS_ROLE = { tank = L, fury = F }

TK.SLOT_LIST = { [1] = "head", [2] = "neck", [3] = "shoulder", [15] = "back", [5] = "chest", [9] = "wrist", [10] = "hands",
    [6] = "waist", [7] = "legs", [8] = "feet", [11] = "ring", [12] = "ring", [13] = "trinket", [14] = "trinket",
    [16] = "weapon", [17] = "shield", [18] = "ranged" }
TK.PAIR = { [11] = 12, [12] = 11, [13] = 14, [14] = 13 }
TK.SLOT_LISTS = { tank = TK.SLOT_LIST, fury = {} }
for k, v in pairs(TK.SLOT_LIST) do TK.SLOT_LISTS.fury[k] = v end
TK.SLOT_LISTS.fury[16], TK.SLOT_LISTS.fury[17] = "mainhand", "offhand"
-- Fury: Haupt- und Nebenhand duerfen dasselbe Teil vorschlagen (z. B. zwei Persuader)

-- schneller Zugriff id -> Eintrag je Liste (erst bei Bedarf, damit spaeter angemeldete Rollen mitkommen)
local byIdRole = {}
function TK.ResetById(role) byIdRole[role] = nil end
local function ById(role)
    if role == "fury" and TK.SyncFury then TK.SyncFury() end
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

---------------------------------------------------------------------------
-- Tank-Punkte: gewichtete Werte eines Teils (Gewichte wie wow4ever "Tank Warrior",
-- Stand 19.11.2026; nur zum Vergleichen, keine Simulation)
---------------------------------------------------------------------------
TK.WEIGHTS = { def = 1.5, dodge = 1.2, parry = 1.1, sta = 1, agi = 0.6, block = 0.6, str = 0.5, hit = 0.5,
    bv = 0.3, armor = 0.06, exp = 0.5, crit = 0.3 }
function TK.Score(st)
    if not st then return nil end
    local s, any = 0, false
    for k, w in pairs(TK.WEIGHTS) do
        if st[k] then s = s + st[k] * w; any = true end
    end
    return any and s or nil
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

local function CandScore(e)
    local st = TK.ItemStats("item:" .. e[2])
    local sc = TK.Score(st)
    if not sc then Ask(e[2]) end
    return sc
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
    if role == "fury" and TK.SyncFury then TK.SyncFury() end
    local fac, out = MyFaction(), {}
    for _, e in ipairs((TK.BIS_ROLE[role or "tank"] or L)[key] or {}) do
        if not e[5] or not fac or e[5] == fac then out[#out + 1] = e end
    end
    return out
end

-- Ausrichtung: "bal" ausgewogen (Standard), "surv" Ueberleben, "threat" Bedrohung, "wowhead" = Original-Reihenfolge
-- Gewichte je Einheit, wie GetItemStats/Tooltip sie liefert (Treffer/Waffenkunde in %, siehe TK.HIT_UNIT).
-- Verteidigung, Treffer und Waffenkunde zaehlen bis zum Cap voll, darueber nur noch wenig.
TK.FOCUS = {
    bal  = { name = "Ausgewogen", def = 2.0, defOver = 0.5, hit = 10, hitOver = 0, exp = 6, expOver = 2,
             sta = 1.2, dodge = 1.0, parry = 0.9, block = 0.6, bv = 0.3, armor = 0.05, str = 0.6, agi = 0.7, crit = 0.5 },
    surv = { name = "Überleben", def = 2.5, defOver = 1.0, hit = 3, hitOver = 0, exp = 1, expOver = 0.5,
             sta = 1.5, dodge = 1.3, parry = 1.2, block = 0.8, bv = 0.4, armor = 0.08, str = 0.3, agi = 0.6, crit = 0.1 },
    threat = { name = "Bedrohung", def = 1.2, defOver = 0.2, hit = 15, hitOver = 0, exp = 6, expOver = 0,
             sta = 0.5, dodge = 0.4, parry = 0.4, block = 0.3, bv = 0.4, armor = 0.02, str = 1.0, agi = 0.8, crit = 1.0 },
    wowhead = { name = "Wowhead" },
}
TK.FOCUS_ORDER = { "surv", "bal", "threat", "wowhead" }
TK.HIT_UNIT = 1     -- 1 Punkt "hit" auf dem Teil = 1 % (Forever: Treffer auf Ausruestung ist ein Prozentwert)
-- Fury: Listen-Modi "wowhead" / "wowtbc" (+ Schalter "real"), siehe Tank/FuryLists.lua
-- Treffer: bis zum Faehigkeiten-Cap (8 %) voll, darueber bis zum Auto-Angriff-Cap (27 %) noch etwas.
-- Seit 2.54.0 (Spielerwunsch): zwei Quellen statt "Caps zuerst" – Wowhead und wowtbc (Listen in Tank/FuryLists.lua).
-- "real" ist kein eigener Modus, sondern der Schalter "Realistisch" fuer die wowtbc-Liste.
TK.FFOCUS = {
    wowhead = { name = "Wowhead", list = true },
    wowtbc  = { name = "wowtbc", list = true },
    real    = { name = "Realistisch", toggle = true },
}
TK.FFOCUS_ORDER = { "wowhead", "wowtbc", "real" }
-- Fury-Gewichte (frueher "Caps zuerst"): nur noch fuer die Zahl "Gewinn" in den Listen-Modi
TK.FURY_WEIGHTS = { hit = 25, hitWhite = 6, exp = 15, expOver = 0, wdps = 7, str = 1, ap = 0.5, agi = 0.8, crit = 15, sta = 0.1, armor = 0 }
function TK.FocusTable(role)
    local R = TK.ROLES[role]
    if R then return R.focus end
    return role == "fury" and TK.FFOCUS or TK.FOCUS
end
function TK.FocusOrder(role)
    local R = TK.ROLES[role]
    if R then return R.focusOrder end
    return role == "fury" and TK.FFOCUS_ORDER or TK.FOCUS_ORDER
end
function TK.Focus(role)
    local R = TK.ROLES[role]
    if R then
        local f = TK.db()[R.focusKey]
        return R.focus[f] and f or R.focusDefault
    end
    if role == "fury" then
        local f = TK.db().ffocus
        return (f == "wowtbc") and "wowtbc" or "wowhead"
    end
    local f = TK.db().focus
    return TK.FOCUS[f] and f or "bal"
end

-- Wert eines Stat-Satzes unter einer Ausrichtung, mit Caps (Gesamtwerte des Charakters)
local function Capped(total, cap, w, wOver)
    return w * math.min(total, cap) + wOver * math.max(0, total - cap)
end
-- Unterschied, wenn "out" gegen "inn" getauscht wird
function TK.SwapValue(fx, base, out, inn)
    local function d(k) return (inn[k] or 0) - (out[k] or 0) end
    local v = 0
    for _, k in ipairs({ "sta", "dodge", "parry", "block", "bv", "armor", "str", "agi", "crit" }) do v = v + fx[k] * d(k) end
    local dDef = d("def")
    v = v + Capped(base.def + dDef, base.defCap, fx.def, fx.defOver) - Capped(base.def, base.defCap, fx.def, fx.defOver)
    local dHit = d("hit") * TK.HIT_UNIT
    v = v + Capped(base.hit + dHit, base.hitCap, fx.hit, fx.hitOver) - Capped(base.hit, base.hitCap, fx.hit, fx.hitOver)
    local dExp = d("exp")
    v = v + Capped(base.exp + dExp, base.expCap, fx.exp, fx.expOver) - Capped(base.exp, base.expCap, fx.exp, fx.expOver)
    return v
end

local function HasStats(st) return st and next(st) ~= nil end

-- je Platz:
--   rank   Rang des getragenen Teils in der Wowhead-Liste (-1 leer, 0 nicht gelistet)
--   cand   Ziel. Wowhead: naechstbesseres Teil der Wowhead-Reihenfolge.
--          Ueberleben/Ausgewogen/Bedrohung: das Listen-Teil mit dem groessten Gewinn bis zu deinen Caps.
--   gain   Gewinn (Tank-Punkte der Ausrichtung) – nur aus echten Werten, sonst nil
--   jump   Rang-Sprung (Sortierung, solange Werte fehlen)
-- Fury-Wert eines Tauschs (Treffer zweistufig: 8 % Faehigkeiten, 27 % weisse Schlaege)
function TK.FurySwapValue(fx, base, out, inn)
    local function d(k) return (inn[k] or 0) - (out[k] or 0) end
    local v = 0
    for _, k in ipairs({ "wdps", "str", "ap", "agi", "crit", "sta" }) do v = v + (fx[k] or 0) * d(k) end
    local function H(t) return fx.hit * math.min(t, base.hitCap) + fx.hitWhite * math.max(0, math.min(t, base.whiteCap) - base.hitCap) end
    local dHit = d("hit") * TK.HIT_UNIT
    v = v + H(base.hit + dHit) - H(base.hit)
    local dExp = d("exp")
    v = v + Capped(base.exp + dExp, base.expCap, fx.exp, fx.expOver) - Capped(base.exp, base.expCap, fx.exp, fx.expOver)
    return v
end

function TK.Upgrades(focus, role)
    role = role or "tank"
    focus = focus or TK.Focus(role)
    local fx = TK.FocusTable(role)[focus]
    local byId = ById(role)
    local R = TK.ROLES[role]
    local slotList = (R and R.slotList) or TK.SLOT_LISTS[role]
    local s = TK.Stats()
    local L = TK.TargetLevel(s)
    local o = TK.Offense(L, s.level)
    local base = { def = s.def, defCap = 5 * L + 125, hit = s.hit, hitCap = o.miss, exp = s.exp,
        expCap = (focus == "threat") and o.parry or o.dodge, whiteCap = o.miss + 19 }
    local swap = (R and R.swap) or (role == "fury" and TK.FurySwapValue or TK.SwapValue)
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
        -- Fury: getragenes Teil fehlt in der gewaehlten Liste (z. B. Epic in "Realistisch")? Dann gilt sein Rang
        -- aus den anderen Fury-Listen – so wird nie ein schwaecheres Teil als Ziel vorgeschlagen.
        if role == "fury" and r.rank == 0 and TK.FURY_LISTS then
            for _, L2 in pairs(TK.FURY_LISTS) do
                for _, e in ipairs(L2[key] or {}) do
                    if e[2] == w.id and e[1] > r.rank then r.rank = e[1]; r.otherList = true end
                end
            end
        end
        local curSt = w.link and TK.ItemStats(w.link) or {}
        local curKnown = not w.link or HasStats(curSt)
        r.curScore = w.link and TK.Score(curSt) or 0
        local partner = TK.PAIR[sid]
        local function free(e)
            local id = e[2]
            return not ((partner and worn[partner].id == id) or taken[key .. id]) and id ~= w.id
        end
        if focus == "wowhead" or (fx and fx.list) then
            for _, e in ipairs(list) do
                if free(e) and e[1] > r.rank then r.cand = e; break end
            end
            if r.cand and role == "fury" then
                -- Fury: Gewinn mit Fury-Gewichten bis zu den Caps (nicht mit Tank-Punkten)
                local st = TK.ItemStats("item:" .. r.cand[2])
                if HasStats(st) and curKnown then
                    local g = TK.FurySwapValue(TK.FURY_WEIGHTS, base, curSt, st)
                    if g > 0 then r.gain, r.exact = g, true else r.odd = true end
                    r.candStats, r.curStats = st, curSt
                else
                    CandScore(r.cand)
                end
            elseif r.cand then
                local cs = CandScore(r.cand)
                if cs and r.curScore and curKnown then
                    local g = cs - r.curScore
                    if g > 0 then r.gain, r.exact = g, true else r.odd = true end
                end
            end
        else
            -- alle Listen-Teile mit Werten bewerten; fehlen Werte, nach Wowhead-Reihenfolge
            local best, bestV, missing = nil, 0, false
            for _, e in ipairs(list) do
                if free(e) then
                    local st = TK.ItemStats("item:" .. e[2])
                    if HasStats(st) and curKnown then
                        local v = swap(fx, base, curSt, st, sid) + e[1] * 0.01   -- Gleichstand: Wowhead-Rang
                        if v > bestV then best, bestV = e, v end
                    else
                        missing = true
                        CandScore(e)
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
    local def, hit, exp, n = base.def, base.hit, base.exp, 0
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
    return { def = def, defCap = base.defCap, hit = hit, hitCap = base.hitCap, exp = exp, expCap = base.expCap, n = n,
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
        proj = TK.Projection(res), focus = res[1] and res[1].focus or TK.Focus(role), role = role or "tank" }
end

-- Rang-Sprung als Text (wenn noch keine Werte da sind)
function TK.JumpText(r)
    return TK.RankText(r.rank) .. " › " .. TK.RankText(r.cand and r.cand[1])
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local pend
ns.TimeFrame(ev, "TankBiS")
ev:SetScript("OnEvent", function(_, __cbasEv) if ns.Off(__cbasEv) then return end
    if pend then return end
    pend = true
    local function go() pend = nil; if TK.UI and TK.UI.Changed then TK.UI.Changed() end end
    if C_Timer and C_Timer.After then ns.After("TankBiS", 0.5, go) else go() end
end)
