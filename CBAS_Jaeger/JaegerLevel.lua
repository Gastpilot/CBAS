-- CBAS - Jaeger: Leveln (Ausruestung je Stufe, besondere Quests)
-- Quellen:
--   * timesaver.gg "WoW Forever Beast Mastery Hunter BiS & Leveling Gear" (Stufen 5-55, je Platz, Allianz/Horde)
--   * Icy Veins "WoW Forever Hunter Class Quests" (Zaehm-Quest je Rasse, Okt. 2026; Stufe-50-Quest dort noch unbestaetigt)
--   * conquestcapped Pre-Raid (Quests ab 55)
-- Nur lesen: getragene Teile, Taschen (fuer "hast du schon"), Questlog-Titel. Ausblenden per Klick (settings.hunter.qHide).
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local HU = ns.Hunter
local S = ns.S

HU.LEVEL_SOURCE = "timesaver.gg (Forever Leveling-Gear Jäger)"

-- { Stufe, Platz, Fraktion (A/H/nil), Item-ID, Name, Art (Q Quest, D Dungeon, M benannter Gegner, C Handwerk, V Händler), Quelle, Gebiet }
local G = {
    -- Stufe 5
    { 5, "back", "A", 4662, "Journeyman's Cloak", "V", "Norvin Alderman", "City of Dalaran" },
    { 5, "chest", "A", 263421, "Bandit's Jerkin", "Q", "The Criminal Element", "Zephras Isle" },
    { 5, "wrist", "A", 6070, "Wolfskin Bracers", "Q", "Wolves Across the Border", "Elwynn Forest" },
    { 5, "hands", "A", 6171, "Wolf Handler Gloves", "Q", "Dwarven Outfitters", "Dun Morogh" },
    { 5, "waist", "A", 6058, "Blackened Leather Belt", "Q", "The Balance of Nature", "Teldrassil" },
    { 5, "legs", "A", 61, "Dwarven Leather Pants", "Q", "The Boar Hunter", "Dun Morogh" },
    { 5, "feet", nil, 2302, "Handstitched Leather Boots", "C", "Lederverarbeitung", nil },
    { 5, "main", "A", 248008, "Apprentice's Spellstaff", "Q", "Rare Books", "Elwynn Forest" },
    { 5, "ranged", "A", 276685, "Militia Bow", "Q", "Rare Books", "Elwynn Forest" },
    { 5, "back", "H", 4958, "Sun-beaten Cloak", "Q", "Rite of Vision", "Mulgore" },
    { 5, "wrist", "H", 3435, "Zombie Skin Bracers", "Q", "Proof of Demise", "Tirisfal Glades" },
    { 5, "hands", "H", 4914, "Battleworn Leather Gloves", "Q", "Cutting Teeth", "Durotar" },
    { 5, "waist", "H", 281266, "Furred Belt", "Q", "Chakuyak", "Mulgore" },
    { 5, "legs", "H", 4921, "Dust-covered Leggings", "Q", "Burning Blade Medallion", "Durotar" },
    { 5, "feet", "H", 4906, "Rainwalker Boots", "Q", "Rite of Vision", "Mulgore" },
    { 5, "main", "H", 5777, "Brave's Axe", "Q", "Rite of Strength", "Mulgore" },
    { 5, "ranged", "H", 273879, "Refined Shortbow", "Q", "Foul Matriarch", "Zephras Isle" },
    -- Stufe 10
    { 10, "back", "A", 281250, "Forest Oracle's Cloak", "Q", "Teldrassil", "Teldrassil" },
    { 10, "chest", "A", 263401, "Martyr's Armor", "Q", "Avenged Tenfold", "Zephras Isle" },
    { 10, "wrist", "A", 263338, "Defender's Bracers", "Q", "Tower Defense", "Zephras Isle" },
    { 10, "hands", "A", 3152, "Driving Gloves", "Q", "Operation Recombobulation", "Dun Morogh" },
    { 10, "waist", "A", 263405, "Belt of Blades", "Q", "Confront Lorthuna", "Zephras Isle" },
    { 10, "legs", "A", 263330, "Tracker's Pants", "Q", "Unfortunate News", "Zephras Isle" },
    { 10, "feet", "A", 273875, "Empyrean Treads", "Q", "Confront Lorthuna", "Zephras Isle" },
    { 10, "main", "A", 6215, "Balanced Fighting Stick", "Q", "WANTED: \"Hogger\"", "Elwynn Forest" },
    { 10, "back", "H", 257943, "Hunter's Simple Cloak", "Q", "WANTED: Vulgara the Insatiable", "Zephras Isle" },
    { 10, "chest", "H", 281284, "Howlhide Vest", "Q", "Hides for the Forsaken", "Tirisfal Glades" },
    { 10, "hands", "H", 4940, "Veiled Grips", "Q", "Zalazane", "Durotar" },
    { 10, "ring", "H", 281268, "Depleted Ritual Band", "Q", "Forgotten Loa Idols", "Durotar" },
    { 10, "main", "H", 4939, "Steady Bastard Sword", "Q", "Skull Rock", "Durotar" },
    { 10, "ranged", "H", 3079, "Skorn's Rifle", "Q", "The Demon Scarred Cloak", "Mulgore" },
    -- Stufe 15
    { 15, "neck", "A", 270227, "Ephemeral Choker", "D", "Faldrim Anvilmar", "The Hall of Thanes" },
    { 15, "back", "A", 271097, "Spiritwraith Drape", "D", "Faldrim Anvilmar", "The Hall of Thanes" },
    { 15, "hands", "A", 270231, "Flamefist Grips", "D", "Magmatus", "The Hall of Thanes" },
    { 15, "legs", "A", 270260, "Direhammer Leggings", "D", "Durgen Dirgehammer", "The Hall of Thanes" },
    { 15, "main", "A", 6094, "Piercing Axe", "Q", "Red Silk Bandanas", "The Deadmines" },
    { 15, "ranged", "A", 279894, "Calibrated Blunderbuss", "Q", "Old Ironforge Incursion", "The Hall of Thanes" },
    { 15, "back", "H", 286744, "Thrice-Stitched Flesh", "Q", "Rear Guard Patrol", "Tirisfal Glades" },
    { 15, "wrist", nil, 271202, "Witherbite Bracers", "D", "Witherfang", "Ruins of Lordaeron" },
    { 15, "hands", "H", 263306, "Nightclaw Gloves", "Q", "Mercy Falls on Deaf Ears", "Zephras Isle" },
    { 15, "legs", "H", 6480, "Slick Deviate Leggings", "Q", "Deviate Hides", "Wailing Caverns" },
    { 15, "feet", nil, 273007, "Chasm Walkers", "D", "Bazzalan", "Ragefire Chasm" },
    { 15, "main", nil, 271203, "Segmented Spider Leg", "D", "Witherfang", "Ruins of Lordaeron" },
    { 15, "ranged", nil, 272999, "Barbaric Crossbow", "D", "Oggleflint", "Ragefire Chasm" },
    -- Stufe 20
    { 20, "head", nil, 252504, "Brawler's Leather Hood", "C", "Lederverarbeitung", nil },
    { 20, "neck", nil, 277204, "Erudite's Amulet", "Q", "Friend of the Library", nil },
    { 20, "shoulder", nil, 5404, "Serpent's Shoulders", "D", "Lady Anacondra", "Wailing Caverns" },
    { 20, "back", nil, 6449, "Glowing Lizardscale Cloak", "D", "Skum", "Wailing Caverns" },
    { 20, "chest", "A", 2041, "Tunic of Westfall", "Q", "The Defias Brotherhood", "The Deadmines" },
    { 20, "wrist", "A", 270015, "Bravo's Armbands", "Q", "Underground Assault", "The Deadmines" },
    { 20, "hands", nil, 10413, "Gloves of the Fang", "D", "Druid of the Fang", "Wailing Caverns" },
    { 20, "waist", nil, 10412, "Belt of the Fang", "D", "Lady Anacondra", "Wailing Caverns" },
    { 20, "legs", nil, 10410, "Leggings of the Fang", "D", "Lord Cobrahn", "Wailing Caverns" },
    { 20, "feet", nil, 10411, "Footpads of the Fang", "D", "Lord Serpentis", "Wailing Caverns" },
    { 20, "ring", "A", 1156, "Lavishly Jeweled Ring", "D", "Gilnid", "The Deadmines" },
    { 20, "ring", "A", 284715, "First Mate Band", "D", "Mr. Smite", "The Deadmines" },
    { 20, "trinket", "A", 273298, "Lookie's Spyglass", "D", "Cookie", "The Deadmines" },
    { 20, "main", "A", 5200, "Impaling Harpoon", "D", "Captain Greenskin", "The Deadmines" },
    { 20, "ranged", nil, 6469, "Venomstrike", "D", "Lord Serpentis", "Wailing Caverns" },
    { 20, "chest", nil, 271212, "Bloodied Chestwraps", "D", "Viktor the Vile", "Ruins of Lordaeron" },
    { 20, "ring", "H", 5351, "Bounty Hunter's Ring", "Q", "Hezrul Bloodmark", "The Barrens" },
    { 20, "ring", "H", 3235, "Ring of Scorn", "Q", "A Husband's Revenge", "Silverpine Forest" },
    { 20, "main", "H", 6505, "Crescent Staff", "Q", "Leaders of the Fang", "Wailing Caverns" },
    -- Stufe 25
    { 25, "head", nil, 274155, "Geomancer Headdress", "D", "Roogug", "Razorfen Kraul" },
    { 25, "neck", "A", 281290, "Replica Crescent Necklace", "Q", "Gleaming Crescent Necklace", "Ashenvale" },
    { 25, "wrist", "A", 270033, "Demonhide Bracers", "Q", "Morganth", "Redridge Mountains" },
    { 25, "waist", "A", 3562, "Belt of Vindication", "Q", "The Fury Runs Deep", "The Stockade" },
    { 25, "legs", nil, 273647, "Worgpelt Leggings", "D", "Wolf Master Nandos", "Shadowfang Keep" },
    { 25, "trinket", nil, 274152, "Roogug's Severed Head", "D", "Roogug", "Razorfen Kraul" },
    { 25, "ranged", nil, 273843, "Fallenroot Longbow", "D", "Lorgus Jett", "Blackfathom Deeps" },
    { 25, "chest", "H", 17005, "Boorguard Tunic", "Q", "King of the Foulweald", "Ashenvale" },
    { 25, "waist", "H", 5355, "Beastmaster's Girdle", "Q", "Isha Awak", "The Barrens" },
    { 25, "feet", "H", 16977, "Warsong Boots", "Q", "Warsong Supplies", "Ashenvale" },
    { 25, "ring", "H", 17694, "Band of the Fist", "Q", "Allegiance to the Old Gods", "Blackfathom Deeps" },
    -- Stufe 30
    { 30, "head", nil, 4724, "Humbert's Helm", "M", "Dun Garok Rifleman", "Hillsbrad Foothills" },
    { 30, "shoulder", nil, 273047, "Unstable Crystalline Shoulderpads", "M", "Unstable Sentinel", "City of Dalaran" },
    { 30, "back", "A", 271716, "Explorer's League Dustcover", "Q", "Prehistoric Prism", "Excavation Site: Wetlands" },
    { 30, "chest", nil, 273026, "Garb of Florid Feathers", "D", "Shadetooth", "Excavation Site: Wetlands" },
    { 30, "hands", "A", 273824, "Defias Jailbreakers", "D", "Bazil Thredd", "The Stockade" },
    { 30, "waist", nil, 273041, "Slitherwrap Girdle", "M", "Mana Devourer", "City of Dalaran" },
    { 30, "ring", "A", 2933, "Seal of Wrynn", "Q", "An Audience with the King", "Stormwind City" },
    { 30, "ring", nil, 6748, "Monkey Ring", "Q", "Willix the Importer", "Razorfen Kraul" },
    { 30, "ranged", nil, 273029, "Golemsight Long Gun", "D", "Relic Guardian", "Excavation Site: Wetlands" },
    { 30, "wrist", "H", 15462, "Loamflake Bracers", "Q", "Protect Kanati Greycloud", "Thousand Needles" },
    { 30, "hands", "H", 6784, "Braced Handguards", "Q", "Centaur Bounty", "Desolace" },
    { 30, "main", nil, 6679, "Armor Piercer", "D", "Razorfen Spearhide", "Razorfen Kraul" },
    -- Stufe 35
    { 35, "wrist", nil, 274599, "Oathbound Bracers", "D", "Zul'Alai", "The Drowned City" },
    { 35, "hands", nil, 4107, "Tiger Hunter Gloves", "Q", "Tiger Mastery", "Stranglethorn Vale" },
    { 35, "legs", "A", 9624, "Triprunner Dungarees", "Q", "The Grand Betrayal", "Gnomeregan" },
    { 35, "ring", nil, 281634, "Field Researcher's Loop", "Q", "Greater Friend of the Library", nil },
    { 35, "ring", "A", 270053, "Ring of Ruin", "Q", "The Legend of Stalvan", "Duskwood" },
    { 35, "main", nil, 273037, "Felbough Arm", "M", "Fel Ancient", "City of Dalaran" },
    { 35, "ranged", nil, 274604, "Frosty Blunderbuss", "D", "Captain Dreadrise", "The Drowned City" },
    { 35, "head", "H", 6720, "Spirit Hunter Headdress", "Q", "Frostmaw", "Thunder Bluff" },
    { 35, "neck", nil, 273049, "Archmagister's Faceted Pendant", "M", "Shade of the Archmage", "City of Dalaran" },
    { 35, "back", "H", 6745, "Swiftrunner Cape", "Q", "Alliance Relations", "Orgrimmar" },
    -- Stufe 40
    { 40, "head", nil, 7719, "Raging Berserker's Helm", "D", "Herod", "Scarlet Monastery" },
    { 40, "neck", "A", 279850, "Curio-Adorned Necklace", "Q", "Curios of Curiosity", "Krol'dok Stronghold" },
    { 40, "shoulder", nil, 274996, "Resistance Breaker Spaulder", "D", "Slavecrusher Grox", "Krol'dok Stronghold" },
    { 40, "chest", "A", 279881, "Intrepid Explorer's Chainmail", "Q", "Findings for the Explorer's League", "Ironforge" },
    { 40, "wrist", "A", 10358, "Duracin Bracers", "Q", "Power Stones", "Uldaman" },
    { 40, "hands", nil, 10331, "Scarlet Gauntlets", "D", "Scarlet Centurion", "Scarlet Monastery" },
    { 40, "waist", "A", 279882, "Rusted Troll War Belt", "Q", "Shady Saltseers", "The Drowned City" },
    { 40, "legs", "A", 270077, "Undertow Legguards", "Q", "The Curse of the Tides", "Stranglethorn Vale" },
    { 40, "feet", nil, 273042, "Manascale Treads", "M", "Mana Devourer", "City of Dalaran" },
    { 40, "ring", nil, 275000, "Zarmok's Plated Signet", "D", "Twilight Commander Zarmok", "Krol'dok Stronghold" },
    { 40, "ranged", nil, 9400, "Baelog's Shortbow", "D", "Baelog", "Uldaman" },
    { 40, "neck", nil, 10769, "Glowing Eye of Mordresh", "D", "Mordresh Fire Eye", "Razorfen Downs" },
    { 40, "back", "H", 4114, "Darktide Cape", "Q", "Keep An Eye Out", "Stranglethorn Vale" },
    { 40, "chest", "H", 6773, "Kolkar Marauder Chain", "Q", "Khan Hratha", "Desolace" },
    { 40, "waist", "H", 15588, "Bracesteel Belt", "Q", "Clam Bait", "Desolace" },
    { 40, "legs", nil, 271209, "Bonerust Leggings", "D", "Bjork", "Ruins of Lordaeron" },
    -- Stufe 45
    { 45, "neck", "A", 277981, "Souvenir Ogre Tooth", "Q", "Noise Complaints", "Stranglethorn Vale" },
    { 45, "neck", "H", 277981, "Souvenir Ogre Tooth", "Q", "The Offense of Grom'gol", "Stranglethorn Vale" },
    { 45, "back", nil, 9512, "Blackmetal Cape", "D", "Sergeant Bly", "Zul'Farrak" },
    { 45, "chest", "A", 9663, "Dawnrider's Chestpiece", "Q", "Delivering the Relic", "Feralas" },
    { 45, "legs", nil, 17754, "Infernal Trickster Leggings", "D", "Lord Vyletongue", "Maraudon" },
    { 45, "ring", nil, 9533, "Masons Fraternity Ring", "Q", "Divino-matic Rod", "Zul'Farrak" },
    { 45, "trinket", "A", 744, "Thunderbrew's Boot Flask", "Q", "Sweet Amber", "Westfall" },
    { 45, "main", nil, 9480, "Eyegouger", "D", "Sergeant Bly", "Zul'Farrak" },
    { 45, "ranged", nil, 274646, "Arch of the Covenant", "D", "Sergeant Bly", "Zul'Farrak" },
    { 45, "waist", "H", 270087, "Thick Ogre's Belt", "Q", "Overlord Mok'Morokk's Concern", "Dustwallow Marsh" },
    -- Stufe 50
    { 50, "neck", nil, 276740, "Sentimental Locket", "D", "Katerina the Cleaner", "Alcaz Prison" },
    { 50, "back", nil, 11626, "Blackveil Cape", "D", "High Interrogator Gerstahn", "Blackrock Depths" },
    { 50, "chest", nil, 276739, "Cutthroat Chestguard", "D", "Katerina the Cleaner", "Alcaz Prison" },
    { 50, "wrist", nil, 270110, "First Mate's Armguards", "Q", "Facing Negolash", "Stranglethorn Vale" },
    { 50, "waist", nil, 19125, "Seared Mail Girdle", "Q", "Fiery Menace!", "Searing Gorge" },
    { 50, "feet", nil, 11627, "Fleetfoot Greaves", "D", "Houndmaster Grebmar", "Blackrock Depths" },
    { 50, "ring", nil, 17713, "Blackstone Ring", "D", "Princess Theradras", "Maraudon" },
    { 50, "trinket", "A", 270275, "Cleansed Vilebranch Medallion", "Q", "Saving Sharpbeak", "The Hinterlands" },
    { 50, "trinket", "H", 19120, "Rune of the Guard Captain", "Q", "Job Opening: Guard Captain of Revantusk Village", "The Hinterlands" },
    { 50, "trinket", nil, 19992, "Devilsaur Tooth", "Q", "The Green Drake", nil },
    { 50, "ranged", nil, 17717, "Megashot Rifle", "D", "Tinkerer Gizlock", "Maraudon" },
    -- Stufe 55
    { 55, "head", "A", 11124, "Helm of Exile", "Q", "Jammal'an the Prophet", "The Temple of Atal'Hakkar" },
    { 55, "shoulder", nil, 277117, "Savage Gladiator Shoulders", "D", "Grizzle", "Blackrock Depths" },
    { 55, "chest", nil, 11726, "Savage Gladiator Chain", "D", "Gorosh the Dervish", "Blackrock Depths" },
    { 55, "wrist", nil, 270125, "Satyrhide Armbands", "Q", "Lethtendris's Web", "Dire Maul" },
    { 55, "hands", nil, 16672, "Gauntlets of Elements", "D", "Pyroguard Emberseer", "Blackrock Spire" },
    { 55, "feet", nil, 22240, "Greaves of Withering Despair", "D", "High Interrogator Gerstahn", "Blackrock Depths" },
    { 55, "ring", nil, 18314, "Ring of Demonic Guile", "D", "Alzzin the Wildshaper", "Dire Maul" },
    { 55, "main", nil, 280056, "Flameslash Crescent", "D", "Impaan the Imprisoner", "Blackmaw Hold" },
    { 55, "ranged", nil, 12651, "Blackcrow", "D", "Shadow Hunter Vosh'gajin", "Blackrock Spire" },

    -- Fernkampf-Ergaenzungen (v. a. Horde), Stufe = ab wann tragbar. ID nil = unbekannt -> Vergleich geschaetzt.
    -- Quellen: zockify.com, 60.tools, mobalytics (Sanctum), Icy Veins, buyboost (Forever, Nov. 2026)
    { 5, "ranged", "H", nil, "Kolkar Bow", "Q", "Lost in the Shadows", "Durotar" },
    { 7, "ranged", "H", 4931, "Hickory Shortbow", "Q", "Securing the Lines", "Durotar" },
    { 10, "ranged", "H", 277255, "Misplaced Shooter", "Q", "Leonid's Letter", "Tirisfal Glades" },
    { 13, "ranged", "H", 5309, "Privateer Musket", "Q", "The Guns of Northwatch", "The Barrens" },
    { 14, "ranged", "H", 5346, "Orcish Battle Bow", "Q", "Centaur Bracers", "The Barrens" },
    { 18, "ranged", "H", 20437, "Outrider's Bow", "V", "Kelm Hargunth (Kriegshymnen-Ruf)", "The Barrens" },
    { 19, "ranged", "H", 3742, "Bow of Plunder", "Q", "Dangerous!", "Hillsbrad Foothills" },
    { 20, "ranged", "H", nil, "Cliffrunner's Aim", "Q", "The Sacred Flame", "Thousand Needles" },
    { 28, "ranged", "H", 19561, "Outrider's Bow", "V", "Kelm Hargunth (Kriegshymnen-Ruf)", "The Barrens" },
    { 28, "ranged", "H", nil, "Nail Spitter", "Q", "An Unholy Alliance", "Razorfen Downs" },
    { 29, "ranged", "H", 274084, "Quilboar Blaster", "Q", "A Vengeful Fate", "Razorfen Kraul" },
    { 29, "ranged", "A", 274084, "Quilboar Blaster", "Q", "The Crone of the Kraul", "Razorfen Kraul" },
    { 29, "ranged", nil, 6696, "Nightstalker Bow", "D", "Blind Hunter", "Razorfen Kraul" },
    { 34, "ranged", nil, 274293, "Spellsever Crossbow", "D", "Arcanist Doan", "Scarlet Monastery" },
    { 35, "ranged", nil, 4110, "Master Hunter's Bow", "Q", "Big Game Hunter", "Stranglethorn Vale" },
    { 35, "ranged", nil, 17687, "Master Hunter's Rifle", "Q", "Big Game Hunter", "Stranglethorn Vale" },
    { 38, "ranged", "H", 19560, "Outrider's Bow", "V", "Kelm Hargunth (Kriegshymnen-Ruf)", "The Barrens" },
    { 42, "ranged", nil, 9412, "Galgann's Fireblaster", "D", "Galgann Firehammer", "Uldaman" },
    { 45, "ranged", nil, 17753, "Verdant Keeper's Aim", "Q", "Corruption of Earth and Seed", "Maraudon" },
    { 48, "ranged", "H", 19559, "Outrider's Bow", "V", "Kelm Hargunth (Kriegshymnen-Ruf)", "The Barrens" },
    { 51, "ranged", "H", 19107, "Bloodseeker", "Q", "Hero of the Frostwolf", "Alterac Valley" },
    { 53, "ranged", nil, 18323, "Satyr's Bow", "D", "Zevrim Thornhoof", "Dire Maul" },
    { 58, "ranged", "H", 19558, "Outrider's Bow", "V", "Kelm Hargunth (Kriegshymnen-Ruf)", "The Barrens" },
    { 58, "ranged", nil, 22347, "Fahrad's Reloading Repeater", "Q", "The Perfect Poison", "Silithus" },
}
HU.LEVEL_GEAR = G

-- Plaetze der Leveln-Ansicht (Ringe/Schmuck je zwei)
HU.LVL_SLOTS = {
    { key = "ranged", name = "Fernkampf", ids = { 18 } },
    { key = "main", name = "Nahkampf", ids = { 16 } },
    { key = "head", name = "Kopf", ids = { 1 } },
    { key = "neck", name = "Hals", ids = { 2 } },
    { key = "shoulder", name = "Schultern", ids = { 3 } },
    { key = "back", name = "Rücken", ids = { 15 } },
    { key = "chest", name = "Brust", ids = { 5 } },
    { key = "wrist", name = "Handgelenke", ids = { 9 } },
    { key = "hands", name = "Hände", ids = { 10 } },
    { key = "waist", name = "Taille", ids = { 6 } },
    { key = "legs", name = "Beine", ids = { 7 } },
    { key = "feet", name = "Füße", ids = { 8 } },
    { key = "ring", name = "Ringe", ids = { 11, 12 } },
    { key = "trinket", name = "Schmuck", ids = { 13, 14 } },
}

local ZONE_DE = {
    ["Elwynn Forest"] = "Wald von Elwynn", ["Dun Morogh"] = "Dun Morogh", ["Teldrassil"] = "Teldrassil", ["Mulgore"] = "Mulgore",
    ["Durotar"] = "Durotar", ["Tirisfal Glades"] = "Tirisfal", ["The Deadmines"] = "Todesminen", ["Wailing Caverns"] = "Höhlen des Wehklagens",
    ["Ragefire Chasm"] = "Flammenschlund", ["The Barrens"] = "Brachland", ["Silverpine Forest"] = "Silberwald", ["Ashenvale"] = "Eschental",
    ["Redridge Mountains"] = "Rotkammgebirge", ["The Stockade"] = "Das Verlies", ["Shadowfang Keep"] = "Burg Schattenfang",
    ["Razorfen Kraul"] = "Kral der Klingenhauer", ["Blackfathom Deeps"] = "Tiefschwarze Grotte", ["Hillsbrad Foothills"] = "Vorgebirge des Hügellands",
    ["Stormwind City"] = "Sturmwind", ["Thousand Needles"] = "Tausend Nadeln", ["Desolace"] = "Desolace", ["Stranglethorn Vale"] = "Schlingendorntal",
    ["Gnomeregan"] = "Gnomeregan", ["Duskwood"] = "Dämmerwald", ["Thunder Bluff"] = "Donnerfels", ["Orgrimmar"] = "Orgrimmar",
    ["Scarlet Monastery"] = "Scharlachrotes Kloster", ["Ironforge"] = "Eisenschmiede", ["Uldaman"] = "Uldaman", ["Razorfen Downs"] = "Hügel der Klingenhauer",
    ["Zul'Farrak"] = "Zul'Farrak", ["Feralas"] = "Feralas", ["Maraudon"] = "Maraudon", ["Westfall"] = "Westfall",
    ["Dustwallow Marsh"] = "Düstermarschen", ["Blackrock Depths"] = "Schwarzfelstiefen", ["Searing Gorge"] = "Sengende Schlucht",
    ["The Hinterlands"] = "Hinterland", ["The Temple of Atal'Hakkar"] = "Versunkener Tempel", ["Dire Maul"] = "Düsterbruch",
    ["Blackrock Spire"] = "Schwarzfelsspitze", ["Western Plaguelands"] = "Westliche Pestländer", ["Felwood"] = "Teufelswald",
    ["Molten Core"] = "Geschmolzener Kern", ["Alterac Valley"] = "Alteractal", ["Silithus"] = "Silithus",
}
function HU.Zone(z) return z and (ZONE_DE[z] or z) or nil end

local KIND_DE = { Q = "Quest", D = "Dungeon", M = "Gegner", C = "Handwerk", V = "Händler" }
function HU.GearSource(e)
    local z = HU.Zone(e[8])
    if e[6] == "Q" then return "Quest „" .. e[7] .. "“" .. (z and (" · " .. z) or "") end
    if e[6] == "D" then return (z or "Dungeon") .. " · " .. e[7] end
    if e[6] == "M" then return e[7] .. (z and (" · " .. z) or "") end
    if e[6] == "V" then return "Händler " .. e[7] .. (z and (" · " .. z) or "") end
    return KIND_DE[e[6]] .. ": " .. e[7]
end

---------------------------------------------------------------------------
-- Hilfen: Itemdaten, Taschen, Questlog
---------------------------------------------------------------------------
local function call(f, ...)
    if type(f) ~= "function" then return nil end
    local r = { pcall(f, ...) }
    if not r[1] then return nil end
    table.remove(r, 1)
    for i = 1, #r do r[i] = S(r[i]) end
    return r
end

local qlog, qlogT = nil, -99
local asked = {}
local function Info(id)
    if not id then return nil end
    local r = call(GetItemInfo, id)
    if r and type(r[1]) == "string" then return { name = r[1], quality = r[3], ilvl = r[4], minLevel = r[5] } end
    if not asked[id] then
        asked[id] = true
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    return nil
end
HU.ItemInfo = Info

function HU.ItemName(e)
    local i = Info(e[4])
    return i and i.name or e[5]
end

local function Fac() return TK.MyFaction and TK.MyFaction() or nil end

local function Worn(sid)
    local link = GetInventoryItemLink and call(GetInventoryItemLink, "player", sid)
    link = link and link[1]
    if type(link) ~= "string" then return nil end
    local w = { link = link, id = tonumber(link:match("item:(%d+)")) }
    local r = call(GetItemInfo, link)
    if r then w.name, w.quality, w.ilvl, w.minLevel = r[1], r[3], r[4], r[5] end
    w.name = type(w.name) == "string" and w.name or link:match("%[(.-)%]") or "?"
    return w
end
HU.Worn = Worn

local function InBags(id)
    if not id then return false end
    local b = TK.Cons and TK.Cons.Bags and TK.Cons.Bags()
    return b and b.id and b.id[id] and b.id[id] > 0 or false
end

-- Questlog-Titel (klein geschrieben), 5 s Cache
function HU.QuestLog()
    local now = GetTime and GetTime() or 0
    if qlog and now - qlogT < 5 then return qlog end
    qlog, qlogT = {}, now
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        local n = call(C_QuestLog.GetNumQuestLogEntries)
        for i = 1, (n and tonumber(n[1]) or 0) do
            local ok, info = pcall(C_QuestLog.GetInfo, i)
            local t = ok and type(info) == "table" and S(info.title)
            if type(t) == "string" and not info.isHeader then qlog[t:lower()] = true end
        end
    elseif GetNumQuestLogEntries and GetQuestLogTitle then
        local n = call(GetNumQuestLogEntries)
        for i = 1, (n and tonumber(n[1]) or 0) do
            local r = call(GetQuestLogTitle, i)
            if r and type(r[1]) == "string" and not r[4] then qlog[r[1]:lower()] = true end
        end
    end
    return qlog
end
local function InLog(title)
    if not title then return false end
    local l = HU.QuestLog()
    for part in title:gmatch("[^/]+") do
        local t = part:gsub("^%s+", ""):gsub("%s+$", ""):lower()
        if l[t] then return true end
    end
    return false
end
HU.InLog = InLog

local function Hidden(key) return HU.db().qHide and HU.db().qHide[key] end
function HU.HideQuest(key, on)
    local d = HU.db()
    d.qHide = d.qHide or {}
    d.qHide[key] = on and true or nil
    if HU.Dirty then HU.Dirty() end
    if HU.Changed then HU.Changed() end
end
function HU.ResetHidden() HU.db().qHide = nil; if HU.Changed then HU.Changed() end end

---------------------------------------------------------------------------
-- Vorschlag je Platz fuer die aktuelle Stufe
-- Ergebnis je Platz: { slot, worn = { ... } (je getragenem Teil), sugg = { { e, now, soon, better, est } ... } }
---------------------------------------------------------------------------
-- Stufe, ab der ein Teil getragen werden kann: Mindeststufe aus dem Spiel, sonst Stufe der Tabelle
local function NeedLevel(e)
    local i = Info(e[4])
    return (i and type(i.minLevel) == "number" and i.minLevel > 0) and i.minLevel or e[1], i
end

-- ist cand besser als das getragene Teil w?
local function Better(e, w)
    if not w then return true, false end
    if e[4] and w.id == e[4] then return false, false end
    if not e[4] and w.name == e[5] then return false, false end
    local i = Info(e[4])
    if i and type(i.ilvl) == "number" and type(w.ilvl) == "number" then return i.ilvl > w.ilvl + 1, false end
    -- Werte fehlen noch: grob ueber die Stufen schaetzen
    local wl = type(w.minLevel) == "number" and w.minLevel or 0
    return wl < e[1] - 5, true
end

local planCache, planT, planL = nil, -99, nil
function HU.LevelPlanDirty() planCache = nil; qlog = nil end
function HU.LevelPlan(level)
    local L = level or (S(UnitLevel and UnitLevel("player")) or 1)
    local now = GetTime and GetTime() or 0
    if planCache and planL == L and now - planT < 3 then return planCache[1], planCache[2] end
    local fac = Fac()
    local out, nNow = {}, 0
    for _, sl in ipairs(HU.LVL_SLOTS) do
        local worn = {}
        for i, sid in ipairs(sl.ids) do worn[i] = Worn(sid) end
        local wornIds = {}
        for _, w in pairs(worn) do if w and w.id then wornIds[w.id] = true end end
        -- schwaechstes getragenes Teil (fuer Ringe/Schmuck)
        local weakest, empty = nil, false
        for i = 1, #sl.ids do
            local w = worn[i]
            if not w then empty = true
            elseif not weakest or (w.ilvl or 0) < (weakest.ilvl or 0) then weakest = w end
        end
        local ref = nil
        if not empty then ref = weakest end       -- leerer Platz: mit nichts vergleichen
        local cands = {}
        for _, e in ipairs(G) do
            if e[2] == sl.key and (not e[3] or not fac or e[3] == fac) and not (e[4] and wornIds[e[4]]) then
                local need = NeedLevel(e)
                if need <= L + 5 then cands[#cands + 1] = { e = e, need = need, now = need <= L } end
            end
        end
        -- passende zuerst die hoechste Stufe, die man schon tragen kann; dazu das naechste "bald"
        table.sort(cands, function(a, b)
            if a.now ~= b.now then return a.now end
            if a.now then return a.e[1] > b.e[1] end
            return a.e[1] < b.e[1]
        end)
        local sugg, seen = {}, {}
        local maxN = #sl.ids
        for _, c in ipairs(cands) do
            local sk = c.e[4] or c.e[5]
            if not seen[sk] then
                local better, est = Better(c.e, ref)
                if better and (c.now or #sugg == 0) then
                    c.better, c.est = true, est
                    c.have = InBags(c.e[4])
                    sugg[#sugg + 1] = c
                    seen[sk] = true
                    if c.now then nNow = nNow + 1 end
                    if #sugg >= maxN then break end
                end
            end
        end
        out[#out + 1] = { slot = sl, worn = worn, sugg = sugg, empty = empty }
    end
    planCache, planT, planL = { out, nNow }, now, L
    return out, nNow
end

---------------------------------------------------------------------------
-- Besondere Quests
---------------------------------------------------------------------------
-- Zaehm-Quest "Taming the Beast" je Rasse (Icy Veins, Forever)
HU.TAME = {
    human = { where = "Jägerlehrer in Sturmwind oder Goldhain", beasts = "Rockhide Boar, Gray Forest Wolf, Young Forest Bear" },
    dwarf = { where = "Jägerlehrer in Eisenschmiede oder Kharanos", beasts = "Large Crag Boar, Snow Leopard, Ice Claw Bear" },
    nightelf = { where = "Jägerlehrer in Dolanaar oder Darnassus", beasts = "Webwood Lurker, Nightsaber, Forest Owl" },
    orc = { where = "Jägerlehrer in Orgrimmar oder Klingenhügel", beasts = "Dire Mottled Boar, Surf Crawler, Armored Scorpid" },
    troll = { where = "Jägerlehrer in Orgrimmar oder Klingenhügel", beasts = "Dire Mottled Boar, Surf Crawler, Armored Scorpid" },
    tauren = { where = "Jägerlehrer in Donnerfels oder Blutsbeutedorf", beasts = "Adult Plainstrider, Prairie Stalker, Swoop" },
    skyborne = { where = "Jägerlehrer in Valanaar", beasts = "Windsong Crawler, Ornery Galestrider, Vuldren Alpha" },
}
function HU.RaceKey()
    local r = call(UnitRace, "player")
    local file = r and (r[2] or r[1])
    if type(file) ~= "string" then return nil end
    local l = file:lower():gsub("[%s_%-]", "")
    if l:find("night") or l:find("nachtelf") then return "nightelf" end
    if l:find("dwarf") or l:find("zwerg") then return "dwarf" end
    if l:find("human") or l:find("mensch") then return "human" end
    if l:find("orc") or l:find("ork") then return "orc" end
    if l:find("troll") then return "troll" end
    if l:find("tauren") then return "tauren" end
    if l:find("sky") or l:find("himmel") then return "skyborne" end
    return nil
end
function HU.TameInfo()
    local k = HU.RaceKey()
    return k and HU.TAME[k] or nil
end

-- feste Quests: from/to = Stufenfenster, fac, title (englisch, "/" trennt Varianten), reward, why
HU.QUESTS = {
    { key = "tame", from = 10, to = 60, title = "Taming the Beast", reward = "Begleiter + Wildtier zähmen",
      why = "Die wichtigste Jäger-Quest: drei Tiere nacheinander zähmen, jedes Mal zurück zum Lehrer. Tipp: Erschütternder Schuss aus voller Entfernung, dann sofort den Zähm-Gegenstand benutzen (10 s), keine anderen Gegner in der Nähe. Wildtiere aufspüren zeigt sie auf der Minikarte.",
      test = function() return HU.Known(1515) ~= true end },
    { key = "lvl50", from = 50, to = 60, title = "Jäger-Klassenquest (Stufe 50)", reward = "Ausrüstung",
      why = "Laut Icy Veins gibt es ab Stufe 50 eine weitere Jäger-Quest mit Ausrüstung als Belohnung. Name und Start waren beim Stand Okt. 2026 noch nicht bestätigt – frag beim Jägerlehrer.", info = true },
    { key = "t05", from = 55, to = 60, title = "Tier 0.5 Questline", reward = "Beastmaster-Set (Kopf, Schultern, Brust, Hände, Beine, Füße …)",
      why = "Lange Questreihe für das Tier-0,5-Set. Für Tierherrschaft ist es BiS (Boni für den Begleiter), für die anderen sehr gut." },
    { key = "dreams", from = 56, to = 60, title = "In Dreams", reward = "Mark of Fordring (Hals, BiS)", zone = "Western Plaguelands",
      why = "Ende der Questreihe in den Westlichen Pestländern (Scholomance/Tyrs Hand). Das Amulett ist Pre-Raid-BiS für Jäger." },
    { key = "voone", from = 56, to = 60, title = "Warlord's Command / Maxwell's Mission", reward = "Voone's Vice Grips (Hände, 1,5 % Treffer)", zone = "Blackrock Spire",
      why = "Questreihe im Unteren Schwarzfels (Horde: Warlord's Command, Allianz: Maxwell's Mission). Viel Treffer für den 8-%-Cap." },
    { key = "drakk", from = 58, to = 60, title = "General Drakkisath's Demise / For The Horde!", reward = "Blackhand's Breadth (Schmuck, +2 % Krit)", zone = "Blackrock Spire",
      why = "Questreihe im Oberen Schwarzfels. Standard-Schmuck vor dem Raid." },
    { key = "trident", from = 58, to = 60, title = "Mapping the Way Forward / The Dark Crystal", reward = "Beastslayer's Trident (Zweihand, 1,6 % Treffer)",
      why = "Quest in der Terrasse des Formers (Allianz: Mapping the Way Forward, Horde: The Dark Crystal). Bester einfacher Nahkampf-Wert-Stock mit Treffer." },
    { key = "pix", from = 60, to = 60, title = "Pix Xizzix", reward = "Undermine-Reals › Howler's Furs, Cutthroat's Signet, Ranger's Belt",
      why = "Wöchentliche „In Demand“-Quests von Pix Xizzix (Beutebucht) bringen Tarnished Undermine Reals. Damit kaufst du drei Jäger-BiS-Teile. Stand der Woche: Lage › Tracker." },
    { key = "rhok", from = 60, to = 60, title = "Stave of the Ancients", reward = "Rhok'delar (Bogen), Lok'delar, Ancient Sinew Wrapped Lamina (Köcher)", zone = "Felwood",
      why = "Startet mit dem Ancient Petrified Leaf aus dem Geschmolzenen Kern (Raid). Danach vier Dämonen solo – ohne Begleiter. Jäger-Bogen und bester Köcher." },
}

-- Liste fuer die Ansicht und den Coach: feste Quests + Quest-Belohnungen aus der Leveling-Tabelle
function HU.QuestList(level)
    local L = level or (S(UnitLevel and UnitLevel("player")) or 1)
    local fac = Fac()
    local out = {}
    for _, q in ipairs(HU.QUESTS) do
        if L >= q.from - 2 and L <= q.to and (not q.test or q.test()) and not Hidden(q.key) then
            local e = { key = q.key, title = q.title, reward = q.reward, why = q.why, zone = q.zone, special = true, info = q.info,
                soon = L < q.from, from = q.from, inLog = InLog(q.title) }
            if q.key == "tame" then
                local t = HU.TameInfo()
                if t then e.where = t.where; e.why = e.why .. "\nStart: " .. t.where .. ".\nTiere: " .. t.beasts .. "." end
            end
            e.prio = (q.key == "tame" and L >= 10) and 100 or (e.soon and 20 or 60)
            out[#out + 1] = e
        end
    end
    -- Quest-Belohnungen, die fuer dich gerade ein Upgrade sind (auf 60 gilt die Pre-Raid-Liste)
    local plan = L < 60 and HU.LevelPlan(L) or {}
    for _, p in ipairs(plan) do
        for _, c in ipairs(p.sugg) do
            local g = c.e
            local key = "g" .. (g[4] or g[5]) .. (g[3] or "")
            if g[6] == "Q" and not c.have and not Hidden(key) and (not g[3] or not fac or g[3] == fac) then
                out[#out + 1] = { key = key, title = g[7], zone = g[8], reward = HU.ItemName(g) .. " (" .. p.slot.name .. ")",
                    why = "Belohnung ist ein Upgrade für " .. p.slot.name .. (c.est and " (geschätzt – das Spiel lädt die Werte noch)" or "") .. ".",
                    soon = not c.now, from = c.need, item = g[4], inLog = InLog(g[7]),
                    prio = (p.slot.key == "ranged" and 80 or 50) + (c.now and 0 or -30) }
            end
        end
    end
    for _, e in ipairs(out) do if e.inLog then e.prio = e.prio + 5 end end
    table.sort(out, function(a, b)
        if a.prio ~= b.prio then return a.prio > b.prio end
        return (a.from or 0) < (b.from or 0)
    end)
    return out
end
