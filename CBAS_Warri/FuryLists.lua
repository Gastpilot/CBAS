-- CBAS - Fury-BiS-Listen (2x Einhand), umschaltbar: Wowhead | wowtbc (+ "Realistisch")
-- Eintrag: { Rang, Item-ID, Name (englisch), Quelle, Fraktion "A"/"H" (optional) }
-- Raenge: 5 BiS, 4 sehr gut, 3 gut, 2 Option.
--   Wowhead:  BiS / Great / Good / Option aus der Seite.
--   wowtbc:   Hauptwahl = 5; Alternativen nach wowtbc-"delta" (gesimmter Abstand zur Hauptwahl):
--             delta >= 0 -> 4, bis -1 -> 3, darunter -> 2. Delta steht als Kommentar dahinter.
-- Quellen (abgerufen 08.12.2026):
--   https://www.wowhead.com/forever/de/guide/classes/warrior/fury/bis-gear (Babyhoof, aktualisiert 05.12.2026)
--     -> nur EINE Liste (keine realistische Variante)
--   https://wowtbc.gg/warcraftforever/bis-list/fury-warrior/ (Pre Raid; Schalter "Realistic" aus/an)
--     -> Absolut: ohne Ranked-PvP und epische BoE-Weltdrops; Realistisch: zusaetzlich ohne alle Epics und BoE-Weltdrops
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen

TK.FURY_SRC = {
    wowhead = "Wowhead (Babyhoof), Pre-Raid, Stand 05.12.2026",
    wowtbc  = "wowtbc.gg, Pre-Raid (absolutes BiS), abgerufen 08.12.2026",
    wowtbcR = "wowtbc.gg, Pre-Raid realistisch (ohne Epics und BoE-Weltdrops), abgerufen 08.12.2026",
}

---------------------------------------------------------------------------
-- Wowhead (05.12.2026)
---------------------------------------------------------------------------
local WH = {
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
        { 5, 252484, "Timbermaw Tunic", "Leatherworking" },
        { 4, 252483, "Dawn Armor", "Crafted" },
        { 3, 11726, "Savage Gladiator Chain", "Gorosh the Dervish" },
        { 2, 13944, "Tombstone Breastplate", "Darkmaster Gandling" },
    },
    wrist = {
        { 5, 12936, "Battleborn Armbraces", "Warchief Rend Blackhand" },
        { 5, 19578, "Berserker Bracers", "Warsong Gulch Exalted" },
        { 3, 13400, "Vambraces of the Sadist", "Timmy the Cruel" },
        { 2, 18375, "Bracers of the Eclipse", "Prince Tortheldrin" },
    },
    hands = {
        { 5, 272095, "Reaver's Gauntlets", "Creeg Bothunk" },
        { 5, 15063, "Devilsaur Gauntlets", "Leatherworking" },
        { 3, 226861, "Gauntlets of Heroism", "Tier 0.5 Questline" },
        { 2, 19049, "Timbermaw Brawlers", "Leatherworking" },
    },
    waist = {
        { 5, 272403, "Valiant's Waistguard", "100x Tarnished Undermine Real" },
        { 3, 272791, "Erstklassiger Plattengurt des Kürassiers", "Rank 9 PvP" },
        { 3, 13959, "Omokk's Girth Restrainer", "Quest: Warlord's Command / Maxwell's Mission" },
    },
    legs = {
        { 5, 15062, "Devilsaur Leggings", "Leatherworking" },
        { 5, 22651, "Outrider's Plate Legguards", "Warsong Gulch Exalted", "H" },
        { 5, 22672, "Sentinel's Plate Legguards", "Warsong Gulch Exalted", "A" },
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
        { 5, 272408, "Cutthroat's Signet", "75x Tarnished Undermine Real" },
        { 5, 19325, "Don Julio's Band", "Exalted with Alterac Valley" },
        { 3, 12548, "Magni's Will", "Quest: The Princess's Surprise", "A" },
        { 3, 13098, "Painweaver Band", "General Drakkisath" },
        { 3, 17713, "Blackstone Ring", "Princess Theradras" },
    },
    trinket = {
        { 5, 13965, "Blackhand's Breadth", "Quests: General Drakkisath's Demise; For The Horde!" },
        { 5, 22321, "Heart of Wyrmthalak", "Overlord Wyrmthalak" },
        { 3, 13209, "Seal of the Dawn", "Quest: The Active Agent" },
        { 2, 272437, "Adaptive Combat Assistant", "Pix Xizzix (Tarnished Undermine Real)" },
        { 2, 11815, "Hand of Justice", "Emperor Dagran Thaurissan" },
        { 2, 260205, "Highborne Research Tablet", "Quest: Your Final Reward", "A" },
    },
    mainhand = {
        { 5, 22384, "Persuader", "Blacksmithing" },
        { 5, 11684, "Ironfoe", "Emperor Dagran Thaurissan" },
        { 4, 12940, "Dal'Rend's Sacred Charge", "Warchief Rend Blackhand" },
        { 3, 19104, "Stormstrike Hammer", "Alterac Valley Revered", "A" },
        { 3, 19103, "Frostbite", "Alterac Valley Revered", "H" },
        { 3, 6622, "Sword of Zeal", "World Drop" },
        { 3, 13361, "Skullforge Reaver", "Baron Rivendare" },
    },
    offhand = {
        { 5, 22384, "Persuader", "Blacksmithing" },
        { 5, 871, "Flurry Axe", "World Drop" },
        { 3, 19104, "Stormstrike Hammer", "Alterac Valley Revered", "A" },
        { 3, 19103, "Frostbite", "Alterac Valley Revered", "H" },
        { 3, 12939, "Dal'Rend's Tribal Guardian", "Warchief Rend Blackhand" },
        { 3, 15806, "Mirah's Song", "Quest: Kirtonos the Herald" },
    },
    ranged = {
        { 5, 19107, "Bloodseeker", "Quest: Hero of the Stormpike" },
        { 5, 12651, "Blackcrow", "Shadow Hunter Vosh'gajin" },
        { 4, 18323, "Satyr's Bow", "Zevrim Thornhoof" },
        { 4, 280020, "Deep Jungle Rifle", "Thunderhoof" },
    },
    -- Zweihand (nur gespeichert, die Fury-Tabelle rechnet mit 2x Einhand)
    twohand = {
        { 5, 647, "Destiny", "World Drop" },
        { 5, 12592, "Blackblade of Shahram", "General Drakkisath" },
        { 4, 19323, "The Unstoppable Force", "Exalted with Alterac Valley" },
        { 4, 13505, "Runeblade of Baron Rivendare", "Baron Rivendare" },
        { 3, 18520, "Barbarous Blade", "King Gordok" },
    },
}

---------------------------------------------------------------------------
-- wowtbc.gg absolut (Pre Raid, "Realistic" aus)
---------------------------------------------------------------------------
local TA = {
    head = {
        { 5, 12640, "Lionheart Helm", "Blacksmithing" },
        { 2, 20521, "Fury Visor", "Voodoo Feathers" }, -- -2
        { 2, 12587, "Eye of Rend", "Warchief Rend Blackhand" }, -- -2
        { 2, 284086, "Scarlet Executioner's Guise", "Scarlet Executioner (Rare, Western Plaguelands)" }, -- -2
        { 2, 11735, "Ragefury Eyepatch", "Hurley Blackbreath" }, -- -2.5
        { 2, 13404, "Mask of the Unforgiven", "The Unforgiven" }, -- -2.5
        { 2, 13359, "Crown of Tyranny", "Balnazzar" }, -- -2.5
        { 2, 226860, "Crown of Heroism", "Saving the Best for Last" }, -- -2.5
        { 2, 272507, "Premier Warlord's Mortarplate Headpiece", "PvP (Ehrenhändler)" }, -- -2.5
        { 2, 18421, "Backwood Helm", "The Treasure of the Shen'dralar" }, -- -2.5
    },
    neck = {
        { 5, 15411, "Mark of Fordring", "In Dreams" },
        { 4, 19491, "Amulet of the Darkmoon", "1200 Tickets - Amulet of the Darkmoon" },
        { 3, 22150, "Beads of Ogre Might", "Falrin's Vendetta" }, -- -0.5
        { 3, 277202, "Artifact Seeker's Pendant", "Greater Friend of the Library" }, -- -1
        { 3, 22340, "Pendant of Celerity", "Lord Valthalak" }, -- -1
        { 3, 13089, "Skibi's Pendant", "World drop" }, -- -1
        { 3, 276740, "Sentimental Locket", "Katerina the Cleaner" }, -- -1
        { 3, 11933, "Imperial Jewel", "Emperor Dagran Thaurissan" }, -- -1
        { 3, 12059, "Conqueror's Medallion", "Operation: Death to Angerforge", "H" }, -- -1
        { 3, 19159, "Woven Ivy Necklace", "Wanted: Vile Priestess Hexx and Her Minions", "H" }, -- -1
    },
    shoulder = {
        { 5, 22241, "Dark Warder's Pauldrons", "Warder Stilgiss" },
        { 4, 271956, "Theramore Epaulets", "Theramore Expeditionary Force - Exalted", "A" }, -- +1
        { 4, 20057, "Highlander's Plate Spaulders", "The League of Arathor - Exalted", "A" }, -- +0.5
        { 4, 272509, "Premier General's Mortarplate Shoulders", "PvP (Ehrenhändler)" }, -- +0.5
        { 4, 19058, "Golden Mantle of the Dawn", "Leatherworking" },
        { 4, 226858, "Spaulders of Heroism", "Anthion's Parting Words" },
        { 3, 14503, "Death's Clutch", "Ras Frostwhisper" }, -- -0.5
        { 3, 284105, "Wildhammer Soldier's Spaulders", "Duggan Wildhammer (Rare, Eastern Plaguelands)", "H" }, -- -0.5
        { 3, 11874, "Clouddrift Mantle", "Ancient Spirit", "A" }, -- -0.5
        { 3, 12927, "Truestrike Shoulders", "Pyroguard Emberseer" }, -- -0.5
    },
    back = {
        { 5, 13340, "Cape of the Black Baron", "Baron Rivendare" },
        { 4, 20068, "Deathguard's Cloak", "The Defilers - Exalted", "H" },
        { 4, 272414, "Howler's Furs", "Pix Xizzix (75 Tarnished Undermine Real)" },
        { 3, 11626, "Blackveil Cape", "High Interrogator Gerstahn" }, -- -0.5
        { 3, 22337, "Shroud of Domination", "Lord Valthalak" }, -- -0.5
        { 3, 272578, "Premier Sergeant's Cloak", "PvP (Ehrenhändler)" }, -- -0.5
        { 3, 18496, "Heliotrope Cloak", "Trash (Dire Maul)" }, -- -0.5
        { 3, 22269, "Shadow Prowler's Cloak", "General Drakkisath" }, -- -0.5
        { 3, 13397, "Stoneskin Gargoyle Cape", "Stonespine" }, -- -0.5
        { 3, 18511, "Shifting Cloak", "Leatherworking" }, -- -0.5
    },
    chest = {
        { 5, 252484, "Timbermaw Tunic", "Leatherworking" },
        { 3, 11726, "Savage Gladiator Chain", "Gorosh the Dervish" }, -- -1
        { 2, 13944, "Tombstone Breastplate", "Darkmaster Gandling" }, -- -1.5
        { 2, 18530, "Ogre Forged Hauberk", "Gordok Mastiff" }, -- -2
        { 2, 226862, "Breastplate of Heroism", "Saving the Best for Last" }, -- -2
        { 2, 272506, "Premier Warlord's Mortarplate Armor", "PvP (Ehrenhändler)" }, -- -2.5
        { 2, 272479, "Premier Mortarplate Armor", "PvP (Ehrenhändler)" }, -- -2.5
        { 2, 11926, "Deathdealer Breastplate", "Trash (Blackrock Depths)" }, -- -2.5
        { 2, 287020, "Defias Enforcer's Chest", "World drop" }, -- -2.5
        { 2, 12895, "Breastplate of the Chromatic Flight", "Breastplate of the Chromatic Flight" }, -- -2.5
    },
    wrist = {
        { 5, 12936, "Battleborn Armbraces", "Warchief Rend Blackhand" },
        { 4, 19587, "Forest Stalker's Bracers", "Silverwing Sentinels / Warsong Outriders - Exalted" },
        { 4, 13400, "Vambraces of the Sadist", "Timmy the Cruel" },
        { 3, 18375, "Bracers of the Eclipse", "Prince Tortheldrin" }, -- -0.5
        { 3, 270124, "Warpwood Bracers", "Lethtendris's Web" }, -- -0.5
        { 3, 280061, "Spike Crested Bracers", "Bonesnout the Unbroken" }, -- -0.5
        { 3, 22204, "Wristguards of Renown", "Emperor Dagran Thaurissan" }, -- -0.5
        { 3, 280010, "Gargantuan Wristguards", "Titanosaur" }, -- -0.5
        { 3, 13120, "Deepfury Bracers", "World drop" }, -- -0.5
        { 3, 18533, "Gordok Bracers of Power", "Gordok Mastiff" }, -- -0.5
    },
    hands = {
        { 5, 15063, "Devilsaur Gauntlets", "Leatherworking" },
        { 4, 271940, "Theramore Gauntlets", "Theramore Expeditionary Force - Exalted", "A" },
        { 3, 272478, "Premier Mortarplate Gloves", "PvP (Ehrenhändler)" }, -- -0.5
        { 3, 272513, "Premier Champion's Mortarplate Gauntlets", "PvP (Ehrenhändler)" }, -- -0.5
        { 3, 226861, "Gauntlets of Heroism", "Just Compensation" }, -- -0.5
        { 3, 19049, "Timbermaw Brawlers", "Leatherworking" }, -- -0.5
        { 3, 18722, "Death Grips", "Magistrate Barthilas" }, -- -1
        { 3, 13162, "Reiver Claws", "Overlord Wyrmthalak" }, -- -1
        { 3, 14615, "Bloodmail Gauntlets", "Trash (Scholomance)" }, -- -1
        { 3, 13957, "Gargoyle Slashers", "Kirtonos the Herald" }, -- -1
    },
    waist = {
        { 5, 272403, "Valiant's Waistguard", "Pix Xizzix (100 Tarnished Undermine Real)" },
        { 4, 19044, "Might of the Timbermaw", "Leatherworking" },
        { 4, 20041, "Highlander's Plate Girdle", "The League of Arathor - Honored", "A" },
        { 3, 13959, "Omokk's Girth Restrainer", "Warlord's Command / Maxwell's Mission" }, -- -0.5
        { 3, 18393, "Warpwood Binding", "Tendris Warpwood" }, -- -0.5
        { 3, 22232, "Marksman's Girdle", "Urok Doomhowl" }, -- -0.5
        { 3, 272512, "Premier Legionnaire's Mortarplate Girdle", "PvP (Ehrenhändler)" }, -- -0.5
        { 3, 13252, "Cloudrunner Girdle", "Quartermaster Zigris" }, -- -0.5
        { 3, 252473, "Prowler's Leather Waistguard", "Leatherworking" }, -- -1
        { 3, 252474, "Skulker's Leather Waistguard", "Leatherworking" }, -- -1
    },
    legs = {
        { 5, 15062, "Devilsaur Leggings", "Leatherworking" },
        { 4, 22651, "Outrider's Plate Legguards", "Warsong Outriders - Exalted", "H" }, -- +0.5
        { 3, 14554, "Cloudkeeper Legplates", "World drop" }, -- -0.5
        { 3, 226859, "Legplates of Heroism", "Anthion's Parting Words" }, -- -0.5
        { 3, 15065, "Warbear Woolies", "Leatherworking" }, -- -0.5
        { 3, 12963, "Blademaster Leggings", "The Beast" }, -- -1
        { 3, 12903, "Legguards of the Chromatic Defier", "Legplates of the Chromatic Defier" }, -- -1
        { 2, 280024, "Legplates of Reinforced Crystal", "Nanaya" }, -- -1.5
        { 2, 13498, "Handcrafted Mastersmith Leggings", "Goraluk Anvilcrack" }, -- -1.5
        { 2, 18736, "Plaguehound Leggings", "Trash (Stratholme)" }, -- -1.5
    },
    feet = {
        { 5, 226857, "Battleboots of Heroism", "Anthion's Parting Words" },
        { 3, 287033, "Furbolg Berserker's Boots", "Trash (Azshara)" }, -- -0.5
        { 3, 14616, "Bloodmail Boots", "Trash (Scholomance)" }, -- -0.5
        { 3, 275618, "Scalegut Treaders", "Leatherworking" }, -- -0.5
        { 3, 13967, "Windreaver Greaves", "Kirtonos the Herald" }, -- -0.5
        { 3, 12555, "Battlechaser's Greaves", "Trash (Blackrock Depths)" }, -- -0.5
        { 3, 20048, "Highlander's Plate Greaves", "The League of Arathor - Revered", "A" }, -- -0.5
        { 3, 272510, "Premier Centurion's Mortarplate Boots", "PvP (Ehrenhändler)" }, -- -1
        { 3, 282071, "Shin Slicers", "Hahk'Zor (Rare, Burning Steppes)" }, -- -1
        { 3, 252468, "Prowler's Leather Boots", "Leatherworking" }, -- -1
    },
    ring = {
        { 5, 19325, "Don Julio's Band", "Stormpike Guard / Frostwolf Clan - Exalted" },
        { 4, 12548, "Magni's Will", "The Princess's Surprise", "A" },
        { 4, 19510, "Legionnaire's Band", "Warsong Outriders - Honored", "H" },
        { 4, 13098, "Painweaver Band", "General Drakkisath" },
        { 4, 272408, "Cutthroat's Signet", "Pix Xizzix (75 Tarnished Undermine Real)" },
        { 3, 284282, "Queen Guard's Royal Seal", "Varo'then's Ghost (Rare, Azshara)" }, -- -0.5
        { 3, 17713, "Blackstone Ring", "Princess Theradras" }, -- -0.5
        { 3, 20721, "Band of the Cultist", "World drop" }, -- -0.5
        { 3, 22255, "Magma Forged Band", "Trash (Blackrock Depths)" }, -- -0.5
        { 3, 18500, "Tarnished Elven Ring", "Mizzle the Crafty" }, -- -0.5
    },
    ring2 = {
        { 5, 260219, "Engraved Band", "Blackmaw Reclamation" },
        { 4, 12548, "Magni's Will", "The Princess's Surprise", "A" },
        { 4, 19510, "Legionnaire's Band", "Warsong Outriders - Honored", "H" },
        { 4, 13098, "Painweaver Band", "General Drakkisath" },
        { 4, 272408, "Cutthroat's Signet", "Pix Xizzix (75 Tarnished Undermine Real)" },
        { 3, 284282, "Queen Guard's Royal Seal", "Varo'then's Ghost (Rare, Azshara)" }, -- -0.5
        { 3, 17713, "Blackstone Ring", "Princess Theradras" }, -- -0.5
        { 3, 20721, "Band of the Cultist", "World drop" }, -- -0.5
        { 3, 22255, "Magma Forged Band", "Trash (Blackrock Depths)" }, -- -0.5
        { 3, 18500, "Tarnished Elven Ring", "Mizzle the Crafty" }, -- -0.5
    },
    trinket = {
        { 5, 22321, "Heart of Wyrmthalak", "Overlord Wyrmthalak" },
        { 4, 19289, "Darkmoon Card: Maelstrom", "Darkmoon Elementals Deck" },
        { 3, 260205, "Highborne Research Tablet", "Your Final Reward", "A" }, -- -0.5
        { 3, 11815, "Hand of Justice", "Emperor Dagran Thaurissan" }, -- -0.5
        { 3, 280065, "Behemoth Bones", "Blackmaw Behemoth" }, -- -1
        { 3, 18537, "Counterattack Lodestone", "Mizzle the Crafty" }, -- -1
        { 3, 280060, "Lucky Shovelnose Tuft", "Bonesnout the Unbroken" }, -- -1
        { 3, 19120, "Rune of the Guard Captain", "Job Opening: Guard Captain of Revantusk Village", "H" }, -- -1
        { 3, 270275, "Cleansed Vilebranch Medallion", "Saving Sharpbeak", "A" }, -- -1
        { 3, 280032, "Bolt's Charged Eyeball", "Bolt / Vitrix" }, -- -1
        { 2, 18370, "Vigilance Charm", "Immol'thar" }, -- -1.5
    },
    trinket2 = {
        { 5, 13965, "Blackhand's Breadth", "For The Horde! / General Drakkisath's Demise" },
        { 4, 19289, "Darkmoon Card: Maelstrom", "Darkmoon Elementals Deck" },
        { 3, 260205, "Highborne Research Tablet", "Your Final Reward", "A" }, -- -0.5
        { 3, 11815, "Hand of Justice", "Emperor Dagran Thaurissan" }, -- -0.5
        { 3, 280065, "Behemoth Bones", "Blackmaw Behemoth" }, -- -1
        { 3, 18537, "Counterattack Lodestone", "Mizzle the Crafty" }, -- -1
        { 3, 280060, "Lucky Shovelnose Tuft", "Bonesnout the Unbroken" }, -- -1
        { 3, 19120, "Rune of the Guard Captain", "Job Opening: Guard Captain of Revantusk Village", "H" }, -- -1
        { 3, 270275, "Cleansed Vilebranch Medallion", "Saving Sharpbeak", "A" }, -- -1
        { 3, 280032, "Bolt's Charged Eyeball", "Bolt / Vitrix" }, -- -1
        { 2, 18370, "Vigilance Charm", "Immol'thar" }, -- -1.5
    },
    mainhand = {
        { 5, 22384, "Persuader", "Blacksmithing" },
        { 4, 272600, "Premier High Warlord's Bludgeon", "PvP (Ehrenhändler)" }, -- +1.5
        { 3, 11684, "Ironfoe", "Emperor Dagran Thaurissan" }, -- -0.5
        { 2, 1728, "Teebu's Blazing Longsword", "World drop" }, -- -2
        { 2, 19104, "Stormstrike Hammer", "Stormpike Guard - Revered", "A" }, -- -2.5
        { 2, 6622, "Sword of Zeal", "World drop" }, -- -2.5
        { 2, 13006, "Mass of McGowan", "World drop" }, -- -3
        { 2, 2244, "Krol Blade", "World drop" }, -- -3
        { 2, 272091, "Darkspear Skirmisher's Bludgeon", "Darkspear Raiders - Revered", "H" }, -- -3
        { 2, 250618, "Bagh Nakh", "Blacksmithing" }, -- -3
    },
    offhand = {
        { 5, 12590, "Felstriker", "Warchief Rend Blackhand" },
        { 4, 272684, "Premier High Warlord's Quickblade", "PvP (Ehrenhändler)" }, -- +1
        { 4, 871, "Flurry Axe", "World drop" },
        { 3, 280012, "Talon of Tor'Rel", "Tor'Rel" }, -- -0.5
        { 3, 15806, "Mirah's Song", "Kirtonos the Herald" }, -- -0.5
        { 3, 10847, "Dragon's Call", "Shade of Eranikus" }, -- -1
        { 3, 13246, "Argent Avenger", "The Argent Hold" }, -- -1
        { 3, 18737, "Bone Slicing Hatchet", "Maleki the Pallid" }, -- -1
        { 3, 19103, "Frostbite", "Frostwolf Clan - Revered", "H" }, -- -1
        { 3, 13368, "Bonescraper", "Baron Rivendare" }, -- -1
    },
    ranged = {
        { 5, 19107, "Bloodseeker", "The Legend of Korrak / Korrak the Bloodrager / Hero of the Stormpike / Hero of the Frostwolf" },
        { 4, 272594, "Premier High Warlord's Recurve", "PvP (Ehrenhändler)" },
        { 4, 2100, "Precisely Calibrated Boomstick", "World drop" },
        { 3, 280083, "Truesight Rifle", "Sabella No-Eyes" }, -- -0.5
        { 3, 12653, "Riphook", "Shadow Hunter Vosh'gajin" }, -- -0.5
        { 3, 18323, "Satyr's Bow", "Zevrim Thornhoof" }, -- -0.5
        { 3, 12651, "Blackcrow", "Shadow Hunter Vosh'gajin" }, -- -0.5
        { 3, 287070, "Skypierce Javelin", "World drop" }, -- -0.5
        { 3, 280020, "Deep Jungle Rifle", "Thunderhoof" }, -- -0.5
        { 3, 13139, "Guttbuster", "World drop" }, -- -0.5
    },
}

---------------------------------------------------------------------------
-- wowtbc.gg realistisch (Pre Raid, "Realistic" an)
---------------------------------------------------------------------------
local TR = {
    head = {
        { 5, 20521, "Fury Visor", "Voodoo Feathers" },
        { 4, 12587, "Eye of Rend", "Warchief Rend Blackhand" },
        { 3, 284086, "Scarlet Executioner's Guise", "Scarlet Executioner (Rare, Western Plaguelands)" }, -- -0.5
        { 3, 11735, "Ragefury Eyepatch", "Hurley Blackbreath" }, -- -1
        { 3, 13404, "Mask of the Unforgiven", "The Unforgiven" }, -- -1
        { 3, 13359, "Crown of Tyranny", "Balnazzar" }, -- -1
        { 3, 22411, "Helm of the Executioner", "Baron Rivendare" }, -- -1
        { 3, 18421, "Backwood Helm", "The Treasure of the Shen'dralar" }, -- -1
        { 2, 280019, "Dinofrill Casque", "Thunderhoof" }, -- -1.5
        { 2, 252482, "Blue Suede Hat", "Leatherworking" }, -- -1.5
    },
    neck = {
        { 5, 15411, "Mark of Fordring", "In Dreams" },
        { 3, 22150, "Beads of Ogre Might", "Falrin's Vendetta" }, -- -0.5
        { 3, 22340, "Pendant of Celerity", "Lord Valthalak" }, -- -1
        { 3, 276740, "Sentimental Locket", "Katerina the Cleaner" }, -- -1
        { 3, 277202, "Artifact Seeker's Pendant", "Greater Friend of the Library" }, -- -1
        { 3, 11933, "Imperial Jewel", "Emperor Dagran Thaurissan" }, -- -1
        { 3, 12059, "Conqueror's Medallion", "Operation: Death to Angerforge", "H" }, -- -1
        { 2, 19159, "Woven Ivy Necklace", "Wanted: Vile Priestess Hexx and Her Minions", "H" }, -- -1.5
        { 2, 281657, "Corrupted Riverglades Pendant", "Mad Marrius (Rare, Riverglades)" }, -- -1.5
        { 2, 17044, "Will of the Martyr", "Aurius' Reckoning" }, -- -1.5
    },
    shoulder = {
        { 5, 12927, "Truestrike Shoulders", "Pyroguard Emberseer" },
        { 4, 22241, "Dark Warder's Pauldrons", "Warder Stilgiss" },
        { 4, 14503, "Death's Clutch", "Ras Frostwhisper" },
        { 4, 275737, "Hermit's Pauldron", "Work Well Done" },
        { 3, 19058, "Golden Mantle of the Dawn", "Leatherworking" }, -- -0.5
        { 3, 16729, "Lightforge Spaulders", "The Beast" }, -- -0.5
        { 3, 277117, "Savage Gladiator Shoulders", "Grizzle" }, -- -0.5
        { 3, 284105, "Wildhammer Soldier's Spaulders", "Duggan Wildhammer (Rare, Eastern Plaguelands)", "H" }, -- -0.5
        { 3, 11874, "Clouddrift Mantle", "Ancient Spirit", "A" }, -- -0.5
        { 3, 16708, "Shadowcraft Spaulders", "Cannon Master Willey" }, -- -0.5
    },
    back = {
        { 5, 272414, "Howler's Furs", "Pix Xizzix (75 Tarnished Undermine Real)" },
        { 4, 13340, "Cape of the Black Baron", "Baron Rivendare" },
        { 3, 11626, "Blackveil Cape", "High Interrogator Gerstahn" }, -- -0.5
        { 3, 22337, "Shroud of Domination", "Lord Valthalak" }, -- -0.5
        { 3, 272578, "Premier Sergeant's Cloak", "PvP (Ehrenhändler)" }, -- -0.5
        { 3, 18496, "Heliotrope Cloak", "Trash (Dire Maul)" }, -- -0.5
        { 3, 284866, "Windserpent Scaled Cloak", "Arash-ethis (Rare, Feralas)" }, -- -1
        { 3, 22269, "Shadow Prowler's Cloak", "General Drakkisath" }, -- -1
        { 3, 13397, "Stoneskin Gargoyle Cape", "Stonespine" }, -- -1
        { 3, 274612, "Waterlogged Burial Shroud", "Primeval Elemental" }, -- -1
    },
    chest = {
        { 5, 13944, "Tombstone Breastplate", "Darkmaster Gandling" },
        { 3, 18530, "Ogre Forged Hauberk", "Gordok Mastiff" }, -- -0.5
        { 3, 11926, "Deathdealer Breastplate", "Trash (Blackrock Depths)" }, -- -1
        { 3, 15056, "Stormshroud Armor", "Leatherworking" }, -- -1
        { 3, 280084, "Furbolg Rib Protector", "Sabella No-Eyes" }, -- -1
        { 3, 16721, "Shadowcraft Tunic", "General Drakkisath" }, -- -1
        { 2, 282094, "Blackheart's Vest", "Slave Master Blackheart (Rare, Searing Gorge)" }, -- -1.5
        { 2, 12603, "Nightbrace Tunic", "Solakar Flamewreath" }, -- -1.5
        { 2, 272479, "Premier Mortarplate Armor", "PvP (Ehrenhändler)" }, -- -1.5
        { 2, 280073, "Burnished Pridescales", "Unbound Spirit" }, -- -1.5
    },
    wrist = {
        { 5, 12936, "Battleborn Armbraces", "Warchief Rend Blackhand" },
        { 3, 13400, "Vambraces of the Sadist", "Timmy the Cruel" }, -- -0.5
        { 3, 18375, "Bracers of the Eclipse", "Prince Tortheldrin" }, -- -0.5
        { 3, 270124, "Warpwood Bracers", "Lethtendris's Web" }, -- -0.5
        { 3, 280061, "Spike Crested Bracers", "Bonesnout the Unbroken" }, -- -0.5
        { 3, 280010, "Gargantuan Wristguards", "Titanosaur" }, -- -0.5
        { 3, 13211, "Slashclaw Bracers", "Halycon" }, -- -0.5
        { 3, 12966, "Blackmist Armguards", "The Beast" }, -- -0.5
        { 3, 22204, "Wristguards of Renown", "Emperor Dagran Thaurissan" }, -- -0.5
        { 3, 274599, "Oathbound Bracers", "Zul'Alai" }, -- -1
    },
    hands = {
        { 5, 15063, "Devilsaur Gauntlets", "Leatherworking" },
        { 3, 19049, "Timbermaw Brawlers", "Leatherworking" }, -- -1
        { 3, 18722, "Death Grips", "Magistrate Barthilas" }, -- -1
        { 2, 272478, "Premier Mortarplate Gloves", "PvP (Ehrenhändler)" }, -- -1.5
        { 2, 13162, "Reiver Claws", "Overlord Wyrmthalak" }, -- -1.5
        { 2, 14615, "Bloodmail Gauntlets", "Trash (Scholomance)" }, -- -1.5
        { 2, 21278, "Stormshroud Gloves", "Leatherworking" }, -- -1.5
        { 2, 13957, "Gargoyle Slashers", "Kirtonos the Herald" }, -- -1.5
        { 2, 18366, "Gordok's Handguards", "Unfinished Gordok Business" }, -- -1.5
        { 2, 18349, "Gauntlets of Accuracy", "Illyanna Ravenoak" }, -- -1.5
    },
    waist = {
        { 5, 19044, "Might of the Timbermaw", "Leatherworking" },
        { 4, 20041, "Highlander's Plate Girdle", "The League of Arathor - Honored", "A" },
        { 3, 13959, "Omokk's Girth Restrainer", "Warlord's Command / Maxwell's Mission" }, -- -0.5
        { 3, 22232, "Marksman's Girdle", "Urok Doomhowl" }, -- -0.5
        { 3, 18393, "Warpwood Binding", "Tendris Warpwood" }, -- -0.5
        { 3, 13252, "Cloudrunner Girdle", "Quartermaster Zigris" }, -- -0.5
        { 3, 252473, "Prowler's Leather Waistguard", "Leatherworking" }, -- -1
        { 3, 252474, "Skulker's Leather Waistguard", "Leatherworking" }, -- -1
        { 3, 260196, "Belt of Shadows", "Vek'zol", "H" }, -- -1
        { 3, 19087, "Frostwolf Plate Belt", "Frostwolf Clan - Honored", "H" }, -- -1
        { 3, 19091, "Stormpike Plate Girdle", "Stormpike Guard - Honored", "A" }, -- -1
    },
    legs = {
        { 5, 15062, "Devilsaur Leggings", "Leatherworking" },
        { 3, 15065, "Warbear Woolies", "Leatherworking" }, -- -1
        { 2, 12963, "Blademaster Leggings", "The Beast" }, -- -1.5
        { 2, 18736, "Plaguehound Leggings", "Trash (Stratholme)" }, -- -1.5
        { 2, 280024, "Legplates of Reinforced Crystal", "Nanaya" }, -- -1.5
        { 2, 13498, "Handcrafted Mastersmith Leggings", "Goraluk Anvilcrack" }, -- -1.5
        { 2, 21316, "Leggings of the Ursa", "Deadwood of the North" }, -- -1.5
        { 2, 16732, "Legplates of Valor", "Baron Rivendare" }, -- -2
        { 2, 18380, "Eldritch Reinforced Legplates", "Prince Tortheldrin" }, -- -2
        { 2, 276746, "Defias Enforcer's Legguards", "Blazeroar" }, -- -2
    },
    feet = {
        { 5, 287033, "Furbolg Berserker's Boots", "Trash (Azshara)" },
        { 4, 14616, "Bloodmail Boots", "Trash (Scholomance)" },
        { 3, 275618, "Scalegut Treaders", "Leatherworking" }, -- -0.5
        { 3, 13967, "Windreaver Greaves", "Kirtonos the Herald" }, -- -0.5
        { 3, 12555, "Battlechaser's Greaves", "Trash (Blackrock Depths)" }, -- -0.5
        { 3, 20048, "Highlander's Plate Greaves", "The League of Arathor - Revered", "A" }, -- -0.5
        { 3, 282071, "Shin Slicers", "Hahk'Zor (Rare, Burning Steppes)" }, -- -0.5
        { 3, 252468, "Prowler's Leather Boots", "Leatherworking" }, -- -0.5
        { 3, 280078, "Apprentice's Protective Treads", "Gortek the Apprentice" }, -- -0.5
        { 3, 16711, "Shadowcraft Boots", "Rattlegore" }, -- -0.5
    },
    ring = {
        { 5, 272408, "Cutthroat's Signet", "Pix Xizzix (75 Tarnished Undermine Real)" },
        { 4, 12548, "Magni's Will", "The Princess's Surprise", "A" },
        { 4, 19510, "Legionnaire's Band", "Warsong Outriders - Honored", "H" },
        { 4, 13098, "Painweaver Band", "General Drakkisath" },
        { 4, 17713, "Blackstone Ring", "Princess Theradras" },
        { 4, 18500, "Tarnished Elven Ring", "Mizzle the Crafty" },
        { 3, 284102, "Signet of the Soulless Rider", "Death Knight Soulbearer (Rare, Eastern Plaguelands)" }, -- -0.5
        { 3, 284282, "Queen Guard's Royal Seal", "Varo'then's Ghost (Rare, Azshara)" }, -- -0.5
        { 3, 22255, "Magma Forged Band", "Trash (Blackrock Depths)" }, -- -0.5
        { 3, 22326, "Amalgam's Band", "Kormok" }, -- -0.5
    },
    ring2 = {
        { 5, 260219, "Engraved Band", "Blackmaw Reclamation" },
        { 4, 12548, "Magni's Will", "The Princess's Surprise", "A" },
        { 4, 19510, "Legionnaire's Band", "Warsong Outriders - Honored", "H" },
        { 4, 13098, "Painweaver Band", "General Drakkisath" },
        { 4, 284102, "Signet of the Soulless Rider", "Death Knight Soulbearer (Rare, Eastern Plaguelands)" },
        { 4, 17713, "Blackstone Ring", "Princess Theradras" },
        { 4, 18500, "Tarnished Elven Ring", "Mizzle the Crafty" },
        { 3, 284282, "Queen Guard's Royal Seal", "Varo'then's Ghost (Rare, Azshara)" }, -- -0.5
        { 3, 22255, "Magma Forged Band", "Trash (Blackrock Depths)" }, -- -0.5
        { 3, 22326, "Amalgam's Band", "Kormok" }, -- -0.5
    },
    trinket = {
        { 5, 22321, "Heart of Wyrmthalak", "Overlord Wyrmthalak" },
        { 3, 260205, "Highborne Research Tablet", "Your Final Reward", "A" }, -- -0.5
        { 3, 11815, "Hand of Justice", "Emperor Dagran Thaurissan" }, -- -0.5
        { 3, 280065, "Behemoth Bones", "Blackmaw Behemoth" }, -- -1
        { 2, 18537, "Counterattack Lodestone", "Mizzle the Crafty" }, -- -1.5
        { 2, 19120, "Rune of the Guard Captain", "Job Opening: Guard Captain of Revantusk Village", "H" }, -- -1.5
        { 2, 270275, "Cleansed Vilebranch Medallion", "Saving Sharpbeak", "A" }, -- -1.5
        { 2, 280060, "Lucky Shovelnose Tuft", "Bonesnout the Unbroken" }, -- -1.5
        { 2, 280032, "Bolt's Charged Eyeball", "Bolt / Vitrix" }, -- -1.5
        { 2, 18370, "Vigilance Charm", "Immol'thar" }, -- -1.5
        { 2, 249470, "Molten Heart of the Mountain", "Enchanting" }, -- -1.5
    },
    trinket2 = {
        { 5, 13965, "Blackhand's Breadth", "For The Horde! / General Drakkisath's Demise" },
        { 3, 260205, "Highborne Research Tablet", "Your Final Reward", "A" }, -- -0.5
        { 3, 11815, "Hand of Justice", "Emperor Dagran Thaurissan" }, -- -0.5
        { 3, 280065, "Behemoth Bones", "Blackmaw Behemoth" }, -- -1
        { 3, 18537, "Counterattack Lodestone", "Mizzle the Crafty" }, -- -1
        { 3, 19120, "Rune of the Guard Captain", "Job Opening: Guard Captain of Revantusk Village", "H" }, -- -1
        { 3, 270275, "Cleansed Vilebranch Medallion", "Saving Sharpbeak", "A" }, -- -1
        { 2, 280060, "Lucky Shovelnose Tuft", "Bonesnout the Unbroken" }, -- -1.5
        { 2, 280032, "Bolt's Charged Eyeball", "Bolt / Vitrix" }, -- -1.5
        { 2, 18370, "Vigilance Charm", "Immol'thar" }, -- -1.5
        { 2, 249470, "Molten Heart of the Mountain", "Enchanting" }, -- -1.5
    },
    mainhand = {
        { 5, 19104, "Stormstrike Hammer", "Stormpike Guard - Revered", "A" },
        { 3, 272091, "Darkspear Skirmisher's Bludgeon", "Darkspear Raiders - Revered", "H" }, -- -1
        { 3, 250618, "Bagh Nakh", "Blacksmithing" }, -- -1
        { 3, 271936, "Guerrilla's Jagged Mace", "Theramore Expeditionary Force - Revered", "A" }, -- -1
        { 3, 12940, "Dal'Rend's Sacred Charge", "Warchief Rend Blackhand" }, -- -1
        { 3, 19103, "Frostbite", "Frostwolf Clan - Revered", "H" }, -- -1
        { 2, 280068, "Bloody Claws of Attack", "Elder Shaman Bloodmane" }, -- -1.5
        { 2, 19550, "Legionnaire's Sword", "Warsong Outriders - Revered", "H" }, -- -2
        { 2, 276419, "Lightcrest Hammer", "Crimson Hammersmith" }, -- -2
        { 2, 17705, "Thrash Blade", "Corruption of Earth and Seed" }, -- -2
    },
    offhand = {
        { 5, 280012, "Talon of Tor'Rel", "Tor'Rel" },
        { 4, 15806, "Mirah's Song", "Kirtonos the Herald" },
        { 3, 13246, "Argent Avenger", "The Argent Hold" }, -- -0.5
        { 3, 18737, "Bone Slicing Hatchet", "Maleki the Pallid" }, -- -0.5
        { 3, 19103, "Frostbite", "Frostwolf Clan - Revered", "H" }, -- -0.5
        { 3, 13368, "Bonescraper", "Baron Rivendare" }, -- -0.5
        { 3, 286613, "King Mosh's Tooth", "King Mosh (Rare, Un'Goro Crater)" }, -- -0.5
        { 3, 279908, "Crystal-Infused Cleaver", "Mapping the Way Forward / The Dark Crystal" }, -- -0.5
        { 3, 22322, "The Jaw Breaker", "Mor Grayhoof" }, -- -0.5
        { 3, 12783, "Heartseeker", "Blacksmithing" }, -- -0.5
    },
    ranged = {
        { 5, 19107, "Bloodseeker", "The Legend of Korrak / Korrak the Bloodrager / Hero of the Stormpike / Hero of the Frostwolf" },
        { 4, 280020, "Deep Jungle Rifle", "Thunderhoof" },
        { 4, 18323, "Satyr's Bow", "Zevrim Thornhoof" },
        { 3, 12651, "Blackcrow", "Shadow Hunter Vosh'gajin" }, -- -0.5
        { 3, 280083, "Truesight Rifle", "Sabella No-Eyes" }, -- -0.5
        { 3, 12653, "Riphook", "Shadow Hunter Vosh'gajin" }, -- -0.5
        { 3, 18680, "Ancient Bone Bow", "Trash (Scholomance)" }, -- -0.5
        { 3, 270106, "Vicious Throwing Stars", "Dark Vessels", "H" }, -- -0.5
        { 3, 10624, "Stinging Bow", "Trash (The Temple of Atal'Hakkar)" }, -- -0.5
        { 3, 13173, "Flightblade Throwing Axe", "War Master Voone" }, -- -0.5
    },
}

-- wowtbc fuehrt Ring 1/2 und Schmuck 1/2 getrennt; CBAS hat je eine Liste fuer beide Plaetze:
-- zusammenfuehren, je Teil der hoechste Rang, Reihenfolge nach Rang.
local function Merge(t, a, b)
    local seen, out = {}, {}
    for _, list in ipairs({ t[a] or {}, t[b] or {} }) do
        for _, e in ipairs(list) do
            local s = seen[e[2]]
            if not s then seen[e[2]] = e; out[#out + 1] = e
            elseif e[1] > s[1] then s[1] = e[1] end
        end
    end
    table.sort(out, function(x, y) return x[1] > y[1] end)
    t[a], t[b] = out, nil
end
for _, t in ipairs({ TA, TR }) do Merge(t, "ring", "ring2"); Merge(t, "trinket", "trinket2") end

TK.FURY_LISTS = { wowhead = WH, wowtbc = TA, wowtbcR = TR }

-- Fundorte -> Gruppe fuer "Wohin?"
for k, v in pairs({
    ["Voodoo Feathers"] = "Quest: Voodoo Feathers", ["Scarlet Executioner (Rare, Western Plaguelands)"] = "Rare: Westliche Pestländer",
    ["The Unforgiven"] = "Stratholme", ["Balnazzar"] = "Stratholme", ["Saving the Best for Last"] = "T0,5-Questreihe",
    ["PvP (Ehrenhändler)"] = "PvP-Händler", ["The Treasure of the Shen'dralar"] = "Düsterbruch",
    ["In Dreams"] = "Quest: In Dreams (Pestländer)", ["1200 Tickets - Amulet of the Darkmoon"] = "Dunkelmond-Jahrmarkt",
    ["Falrin's Vendetta"] = "Düsterbruch West", ["Greater Friend of the Library"] = "Quest: Greater Friend of the Library",
    ["Lord Valthalak"] = "Oberer Schwarzfels", ["Katerina the Cleaner"] = "Alcaz Prison",
    ["Operation: Death to Angerforge"] = "Schwarzfelstiefen", ["Wanted: Vile Priestess Hexx and Her Minions"] = "Quest (Hinterland)",
    ["Theramore Expeditionary Force - Exalted"] = "Ruf: Theramore", ["Theramore Expeditionary Force - Revered"] = "Ruf: Theramore",
    ["The League of Arathor - Exalted"] = "Arathibecken (Ruf)", ["The League of Arathor - Honored"] = "Arathibecken (Ruf)",
    ["The League of Arathor - Revered"] = "Arathibecken (Ruf)", ["The Defilers - Exalted"] = "Arathibecken (Ruf)",
    ["Anthion's Parting Words"] = "T0,5-Questreihe", ["Just Compensation"] = "T0,5-Questreihe",
    ["Duggan Wildhammer (Rare, Eastern Plaguelands)"] = "Rare: Östliche Pestländer", ["Ancient Spirit"] = "Quest (Ancient Spirit)",
    ["Trash (Dire Maul)"] = "Düsterbruch", ["Gordok Mastiff"] = "Düsterbruch", ["Trash (Blackrock Depths)"] = "Schwarzfelstiefen",
    ["Breastplate of the Chromatic Flight"] = "Oberer Schwarzfels",
    ["Silverwing Sentinels / Warsong Outriders - Exalted"] = "Kriegshymnenschlucht (Ruf)",
    ["Warsong Outriders - Exalted"] = "Kriegshymnenschlucht (Ruf)", ["Warsong Outriders - Honored"] = "Kriegshymnenschlucht (Ruf)",
    ["Warsong Outriders - Revered"] = "Kriegshymnenschlucht (Ruf)",
    ["Lethtendris's Web"] = "Düsterbruch Ost", ["Bonesnout the Unbroken"] = "Blackmaw Hold", ["Titanosaur"] = "Shaper's Terrace",
    ["Magistrate Barthilas"] = "Stratholme", ["Trash (Scholomance)"] = "Scholomance",
    ["Warlord's Command / Maxwell's Mission"] = "Unterer Schwarzfels", ["Tendris Warpwood"] = "Düsterbruch West",
    ["Quartermaster Zigris"] = "Unterer Schwarzfels", ["The Beast"] = "Oberer Schwarzfels",
    ["Legplates of the Chromatic Defier"] = "Oberer Schwarzfels", ["Nanaya"] = "Shaper's Terrace",
    ["Trash (Stratholme)"] = "Stratholme", ["Trash (Azshara)"] = "Azshara (Trash)",
    ["Hahk'Zor (Rare, Burning Steppes)"] = "Rare: Brennende Steppe",
    ["Stormpike Guard / Frostwolf Clan - Exalted"] = "Alteractal (Ruf)", ["Stormpike Guard - Revered"] = "Alteractal (Ruf)",
    ["Frostwolf Clan - Revered"] = "Alteractal (Ruf)", ["Stormpike Guard - Honored"] = "Alteractal (Ruf)",
    ["Frostwolf Clan - Honored"] = "Alteractal (Ruf)",
    ["The Princess's Surprise"] = "Schwarzfelstiefen", ["Varo'then's Ghost (Rare, Azshara)"] = "Rare: Azshara",
    ["Princess Theradras"] = "Maraudon", ["Mizzle the Crafty"] = "Düsterbruch Nord", ["Blackmaw Reclamation"] = "Blackmaw Hold",
    ["Darkmoon Elementals Deck"] = "Dunkelmond-Jahrmarkt", ["Your Final Reward"] = "Quest: Your Final Reward",
    ["Blackmaw Behemoth"] = "Blackmaw Hold", ["Job Opening: Guard Captain of Revantusk Village"] = "Quest (Hinterland)",
    ["Saving Sharpbeak"] = "Quest (Hinterland)", ["Bolt / Vitrix"] = "Shaper's Terrace", ["Immol'thar"] = "Düsterbruch West",
    ["For The Horde! / General Drakkisath's Demise"] = "Oberer Schwarzfels",
    ["Darkspear Raiders - Revered"] = "Ruf: Dunkelspeer", ["Tor'Rel"] = "Shaper's Terrace",
    ["Shade of Eranikus"] = "Versunkener Tempel", ["The Argent Hold"] = "Quest (Argentumdämmerung)",
    ["Maleki the Pallid"] = "Stratholme",
    ["The Legend of Korrak / Korrak the Bloodrager / Hero of the Stormpike / Hero of the Frostwolf"] = "Alteractal (Ruf)",
    ["Sabella No-Eyes"] = "Blackmaw Hold", ["Thunderhoof"] = "Shaper's Terrace",
    ["Mad Marrius (Rare, Riverglades)"] = "Rare: Riverglades", ["Aurius' Reckoning"] = "Stratholme",
    ["Work Well Done"] = "Quest: Work Well Done", ["Grizzle"] = "Schwarzfelstiefen", ["Cannon Master Willey"] = "Stratholme",
    ["Arash-ethis (Rare, Feralas)"] = "Rare: Feralas", ["Primeval Elemental"] = "The Drowned City",
    ["Slave Master Blackheart (Rare, Searing Gorge)"] = "Rare: Sengende Schlucht", ["Solakar Flamewreath"] = "Oberer Schwarzfels",
    ["Unbound Spirit"] = "Blackmaw Hold", ["Halycon"] = "Unterer Schwarzfels", ["Zul'Alai"] = "The Drowned City",
    ["Unfinished Gordok Business"] = "Düsterbruch Nord", ["Illyanna Ravenoak"] = "Düsterbruch West",
    ["Vek'zol"] = "Quest: Vek'zol", ["Deadwood of the North"] = "Quest (Teufelswald)", ["Blazeroar"] = "Alcaz Prison",
    ["Gortek the Apprentice"] = "Blackmaw Hold", ["Rattlegore"] = "Scholomance",
    ["Death Knight Soulbearer (Rare, Eastern Plaguelands)"] = "Rare: Östliche Pestländer", ["Kormok"] = "Scholomance",
    ["Enchanting"] = "Beruf: Verzauberkunst", ["Elder Shaman Bloodmane"] = "Blackmaw Hold", ["Crimson Hammersmith"] = "Stratholme",
    ["Corruption of Earth and Seed"] = "Maraudon", ["King Mosh (Rare, Un'Goro Crater)"] = "Rare: Krater von Un'Goro",
    ["Mapping the Way Forward / The Dark Crystal"] = "Quest: The Dark Crystal", ["Mor Grayhoof"] = "Unterer Schwarzfels",
    ["Dark Vessels"] = "Quest: Dark Vessels", ["Trash (The Temple of Atal'Hakkar)"] = "Versunkener Tempel",
    ["War Master Voone"] = "Unterer Schwarzfels", ["The Unstoppable Force"] = "Alteractal (Ruf)",
    ["Gorosh the Dervish"] = "Schwarzfelstiefen", ["Stonespine"] = "Stratholme", ["Skullforge Reaver"] = "Stratholme",
    ["Quest: Voodoo Feathers"] = "Quest: Voodoo Feathers", ["Quest: In Dreams"] = "Quest: In Dreams (Pestländer)",
    ["Quest: 1200 Tickets - Amulet of the Darkmoon"] = "Dunkelmond-Jahrmarkt",
    ["Quest: Warlord's Command / Maxwell's Mission"] = "Unterer Schwarzfels", ["Quest: The Princess's Surprise"] = "Schwarzfelstiefen",
    ["Quest: Your Final Reward"] = "Quest: Your Final Reward", ["Quest: The Active Agent"] = "Scholomance",
    ["Quest: Kirtonos the Herald"] = "Scholomance", ["Alterac Valley Revered"] = "Alteractal (Ruf)",
    ["Blackmaw Hold"] = "Blackmaw Hold", ["Blackrock Depths"] = "Schwarzfelstiefen", ["King Gordok"] = "Düsterbruch Nord",
}) do TK.WHERE_X[k] = TK.WHERE_X[k] or v end

---------------------------------------------------------------------------
-- Welche Liste gilt gerade? Ausrichtung wowhead/wowtbc, bei wowtbc Schalter "Realistisch"
---------------------------------------------------------------------------
function TK.FuryListKey()
    local db = TK.db()
    if db.ffocus == "wowtbc" then return db.fReal and "wowtbcR" or "wowtbc" end
    return "wowhead"
end

local curKey
function TK.SyncFury()
    local key = TK.FuryListKey()
    if key == curKey then return end
    curKey = key
    TK.BIS_FURY = TK.FURY_LISTS[key]
    TK.BIS_ROLE.fury = TK.BIS_FURY
    TK.BIS_SOURCE_FURY = TK.FURY_SRC[key]
    if TK.ResetById then TK.ResetById("fury") end
end
