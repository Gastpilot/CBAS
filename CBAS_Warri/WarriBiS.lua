-- CBAS - Warri: Pre-Raid-BiS-Listen (Tank und Fury). Mechanik: CBAS_Klassen/Ausruestung.lua
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
ns.Warri = TK                 -- Merker: Krieger-Modul ist geladen (Lage, Befehle, Minimap)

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
TK.BIS_ROLE.tank, TK.BIS_ROLE.fury = L, F

TK.SLOT_LISTS.tank = TK.SLOT_LIST
TK.SLOT_LISTS.fury = {}
for k, v in pairs(TK.SLOT_LIST) do TK.SLOT_LISTS.fury[k] = v end
TK.SLOT_LISTS.fury[16], TK.SLOT_LISTS.fury[17] = "mainhand", "offhand"
