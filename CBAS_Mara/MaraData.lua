-- CBAS - Mara-Farm: Daten (Route, Bosse, Gegner, Gegenstaende, Zauber)
-- Quelle: Spieler-Guides WoW Forever, Dezember 2026 (ATD "The BEST Warrior Gold Farm",
-- Domdps "50g+ Per Hour Gold Farm", Kootwigs "What I Learned Farming Maraudon",
-- GNOAT "Protection Warrior Gold Farm") + NPC-IDs von Wowhead Classic.
-- Alle Guides laufen dieselbe Route: Zepter-Portal > Gizlock > Landslide > Princess > Rotgrip > Reset.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local M = {}
ns.Mara = M

M.MAP_ID = 349                 -- Instanz Maraudon (GetInstanceInfo, 8. Wert)
M.LOCK_MAX, M.LOCK_SEC = 5, 3600   -- hoechstens 5 neue Instanzen pro Stunde (Blizzard)

-- Bosse in Farm-Reihenfolge
M.ORDER = { 13601, 12203, 12201, 13596 }
M.BOSS = {
    [13601] = { key = "giz", name = "Tinkerer Gizlock", de = "Tüftler Gizlock", short = "Gizlock",
        match = { "gizlock" } },
    [12203] = { key = "land", name = "Landslide", de = "Landslide (Erdrutsch)", short = "Landslide",
        match = { "landslide", "erdrutsch" } },
    [12201] = { key = "prin", name = "Princess Theradras", de = "Prinzessin Theradras", short = "Princess",
        match = { "theradras" } },
    [13596] = { key = "rot", name = "Rotgrip", de = "Rotgrip", short = "Rotgrip",
        match = { "rotgrip", "faulschnapper", "faulgriff" } },
}

-- Ausruestung je Boss (Empfehlung aus den Guides; eigene Sets merkt sich CBAS per Knopf)
M.GEAR_HINT = {
    [13601] = "Zwei Einhänder (Dual Wield): sein Flammenwerfer ist nicht blockbar, mit Schild fehlt dir Wut. Schmuck: Blackhand's Breadth (Schaden).",
    [12203] = "Schnelle Einhand + Schild. Schmuck: Force of Will (Schaden -51 für 10 s, gut gegen die Adds).",
    [12201] = "Schnelle Einhand + Schild. Schmuck: Diamond Flask (Extra-Heilung, wenn du raus musst).",
    [13596] = "Schnelle Einhand + Schild. Schmuck: Luffa (Pflicht!) + Fingerbreaker-Stempel (+38 Stärke solange du blutest).",
}
M.SLOTS = { 13, 14, 16, 17 }   -- Schmuck 1, Schmuck 2, Waffenhand, Schildhand
M.SLOT_NAME = { [13] = "Schmuck 1", [14] = "Schmuck 2", [16] = "Waffenhand", [17] = "Nebenhand" }

---------------------------------------------------------------------------
-- Route: 10 Schritte. kind = prep / path / boss / reset
-- todo = was du JETZT tust (kurz, fuer das Overlay), tips = Zusatzzeilen, video = wo im Video zu sehen
---------------------------------------------------------------------------
M.STEPS = {
    { id = "prep", kind = "prep", title = "Vorbereitung",
        todo = "Bereit-Check grün machen, dann mit dem Zepter rein",
        tips = {
            "Ruhestein auf Orgrimmar: nach 5 Runs (Sperre) kurz den Hauptstadt-Buff holen, dann wieder rein.",
            "Vor dem Portal: Erste-Hilfe-Kasten / Lagerfeuer für den Ausdauer-Buff stellen (mehr HP = mehr Heilung).",
            "Wetzstein auf die Waffe, Elixiere nur wenn dein Gear knapp ist (Gold sparen).",
            "Critter-Namensplaketten anschalten (Optionen > Namen > Kleintiere): Frösche/Schlangen sind Charge-Ziele.",
            "Gegner-Namensplaketten an lassen: CBAS erkennt daran gezogene Adds.",
        },
        video = "Domdps 0:15 (Vorbereitung), ATD 0:52 (Talente)" },
    { id = "go_giz", kind = "path", boss = 13601, title = "Weg zu Gizlock",
        todo = "Zepter-Portal benutzen, dann zum Goblin runter",
        tips = {
            "Nach dem Laden: Frosch anvisieren und chargen (nicht immer da), sonst direkt laufen.",
            "Nach rechts um die Ecke, dann über die Felskanten nach unten fallen lassen.",
            "Achtung Patrouille an der Tür unten: kommt oft genau dann, wenn du ankommst. Bremsen, vorbeilaufen lassen, DANN springen.",
            "Unterwegs nichts angreifen. Wenn doch: Demo-Ruf + Donnerknall und durchziehen.",
        },
        video = "ATD 1:34 · GNOAT 1:24 · Kootwigs 1:39" },
    { id = "giz", kind = "boss", boss = 13601, title = "Boss 1: Tinkerer Gizlock",
        todo = "In die Ecke stellen, Debuffs drauf, dann voller Schaden",
        tips = {
            "Kampf HINTEN in der Ecke: dort ziehst du die Patrouille nicht mit.",
            "Opener: Schlachtruf, Verwunden, 5x Rüstung zerreißen, Demo-Ruf, Donnerknall. Dann Schmuck + Todeswunsch.",
            "Rache immer drücken, sobald sie leuchtet. Blutdurst lieber aufheben, bis du viel Wut hast (heilt über Goredrinker).",
            "Flammenwerfer (Kanal nach vorne, nicht blockbar): genug HP = drinbleiben. Wenig HP = 10 m weg, Verband, zurück.",
        },
        video = "Kootwigs 1:54 · GNOAT 2:07 · Domdps 1:13" },
    { id = "go_land", kind = "path", boss = 12203, title = "Weg zu Landslide",
        todo = "Schild an, den Weg zurück hoch und rauf zum Steinriesen",
        tips = {
            "Vor dem Laufen: Schwert/Axt + Schild anlegen, Schmuck tauschen.",
            "Rechts halten: ein Pack läuft durch die Mitte, wenn du schnell bist.",
            "Bei den Würmern LINKS vorbei.",
            "Patrouillen biegen manchmal früher ab: immer im weiten Bogen drumherum. Ein Pull unterwegs = meistens tot.",
        },
        video = "GNOAT 3:28 · Kootwigs 3:55 · Domdps 1:29" },
    { id = "land", kind = "boss", boss = 12203, title = "Boss 2: Landslide",
        todo = "Rücken an die Wand / in die Ecke, Boss tunneln, Adds ignorieren",
        tips = {
            "Er schlägt dich zurück: mit dem Rücken in die Ecke stellen.",
            "Opener: Sturmangriff, Schlachtruf, Demo-Ruf, Donnerknall, 5x Rüstung zerreißen. KEIN Verwunden (Elementar).",
            "Phase 1 vor den Adds: maximal Schaden (alle Cooldowns, Blutrausch/Berserker als Ork/Troll).",
            "Er betäubt und ruft Adds (etwa ab 50 % und 30 %): Demo-Ruf direkt danach, Heldenhafter Stoß spammen, nur den Boss schlagen.",
            "Wird es eng bei der 2. Add-Welle: Letztes Gefecht + Schildwall zusammen.",
        },
        video = "Kootwigs 4:52 · GNOAT 3:55 · Domdps 1:50" },
    { id = "go_prin", kind = "path", boss = 12201, title = "Weg zu Princess",
        todo = "Mittig zwischen den Riesen durch, nichts anfassen",
        tips = {
            "Zwischen den großen Behemoths GENAU in der Mitte bleiben. Pullst du einen, bist du tot.",
            "Kommen dir Adds entgegen: kurz nach links ausweichen, dann zurück in die Mitte.",
            "Nach dem Kampf vorher: volle HP abwarten (essen/Verband), Diamond Flask anlegen.",
        },
        video = "GNOAT 6:20 · Kootwigs 7:35" },
    { id = "prin", kind = "boss", boss = 12201, title = "Boss 3: Princess Theradras",
        todo = "Ans Ende der Plattform ziehen, Schildblock + Rache auf Abklingzeit",
        tips = {
            "Zieh sie ans Ende der Plattform, weg von den Behemoths: ihre Furcht kann dich sonst in die Riesen jagen.",
            "KEIN Verwunden (Elementar). Donnerknall, Demo-Ruf, Rüstung zerreißen oben halten.",
            "Staubwolke: genug HP = stehen bleiben. Wenig HP = raus, Verband (oder Diamond Flask), zurück.",
            "Furcht: Todeswunsch für die erste Furcht aufheben (macht immun), danach Berserkerwut auf Abklingzeit.",
            "Beim Zurücklaufen: einmal schießen, Berserkerwut (gratis Goredrinker), Schildblock, weiter.",
            "NOTFALL: um den großen Felsen im Zickzack kiten, so lange bis Verband/Trank wieder bereit ist. Geht unendlich.",
        },
        video = "ATD 8:11 (Felsen-Kiten 9:33) · Kootwigs 7:48 · GNOAT 6:45" },
    { id = "go_rot", kind = "path", boss = 13596, title = "Weg zu Rotgrip",
        todo = "Runter ins Wasser zu Rotgrip, HP voll machen, Luffa anlegen",
        tips = {
            "Luffa + Fingerbreaker-Stempel anlegen, warten bis HP voll und Schildwall bereit ist.",
            "Rotgrip läuft um eine Säule: auf der anderen Seite abfangen.",
            "KEINE Adds (Schildkröten, Hydren) mitziehen. Extra-Gegner hier = fast sicher tot.",
        },
        video = "Kootwigs 11:01 · Domdps 2:47 · GNOAT 10:44" },
    { id = "rot", kind = "boss", boss = 13596, title = "Boss 4: Rotgrip",
        todo = "Debuffs drauf, Blutungs-Stapel beobachten, Luffa bei 7",
        tips = {
            "Opener: Schlachtruf, Demo-Ruf, Donnerknall, Verwunden, Rüstung zerreißen.",
            "Blutung stapelt (bis 20). Luffa bei 6 bis 8 Stapeln. NIE über 10 kommen lassen.",
            "Luffa nur IM Wasser und NICHT springen: im Sprung entfernt sie nur 1 Stapel.",
            "Ausweichen/Parieren verhindert neue Stapel: Verteidigung hilft hier am meisten.",
            "Nach Luffa: wenn es wieder hochgeht, Schildwall + Letztes Gefecht.",
            "Nicht ertrinken! Kopf über Wasser halten (Atemleiste beachten).",
            "Am Ende: Kampfhaltung + Hinrichten.",
        },
        video = "Kootwigs 12:13 · ATD 11:50 · GNOAT 10:47" },
    { id = "reset", kind = "reset", title = "Reset",
        todo = "Ausloggen, Twink setzt zurück, wieder einloggen",
        tips = {
            "Volle Taschen sind ok: was du nicht mehr aufheben kannst, kommt per Post (Steamwheedle Lost & Found).",
            "Ausloggen > Twink (Gruppenleiter) > Instanzen zurücksetzen > Main einloggen: du stehst wieder am Anfang.",
            "Zweiter Account: einfach Leitung geben. Gleicher Account: Gruppenleitung wandert nach ca. 1:45 Min. zum Twink.",
            "Höchstens 5 neue Instanzen pro Stunde: CBAS zählt mit und sagt, wann der nächste Run frei ist.",
        },
        video = "Domdps 3:12 · Kootwigs 13:44" },
}
---------------------------------------------------------------------------
-- Feinschritte: Pull fuer Pull. spell = haekelt sich selbst ab, wenn du den Zauber wirkst
-- (n = so oft), sonst mit der Taste "Mara: naechster Schritt". stance: 1 Kampf, 2 Verteidigung, 3 Berserker
---------------------------------------------------------------------------
M.SUBS = {
    prep = {
        { t = "Taschen: Verbände, Tränke, Luffa, Zepter dabei (Bereit-Check grün)" },
        { t = "Reparieren, Händlerkram verkaufen" },
        { t = "Wetzstein auf die Waffe(n)" },
        { t = "Am Zepter-Platz: Erste-Hilfe-Kasten / Lagerfeuer für Ausdauer" },
        { t = "Zepter benutzen, ins Portal" },
    },
    go_giz = {
        { t = "Frosch anvisieren > Sturmangriff (wenn keiner da: einfach laufen)", spell = "charge" },
        { t = "Nach RECHTS hoch, um die Ecke" },
        { t = "Über die Felskanten nach unten fallen lassen (erste Kante, dann weiter)" },
        { t = "Vor dem letzten Sprung STOPP: Patrouille durch die Tür abwarten" },
        { t = "Runter, Gizlock hinten in die Ecke ziehen (dort kommt die Pat nicht hin)" },
    },
    giz = {
        { t = "Schlachtruf", spell = "shout" },
        { t = "Verwunden", spell = "rend" },
        { t = "Donnerknall", spell = "clap" },
        { t = "Demo-Ruf", spell = "demo" },
        { t = "5x Rüstung zerreißen", spell = "sunder", n = 5 },
        { t = "Schmuck + Todeswunsch, dann Rache/Blutdurst/Heldenhafter Stoß", spell = "dw" },
    },
    go_land = {
        { t = "Schwert/Axt + Schild anlegen, Schmuck tauschen (Taste Anlegen)" },
        { t = "Den Weg zurück hoch: Schlangen chargen/abfangen spart Zeit", spell = "charge" },
        { t = "RECHTS halten: durch die Mitte läuft ein Pack" },
        { t = "Bei den Würmern LINKS vorbei" },
        { t = "Hoch zum Steinriesen: Patrouillen im WEITEN Bogen" },
        { t = "Mit dem Rücken in die Ecke stellen, HP voll? Dann pullen" },
    },
    land = {
        { t = "Sturmangriff", spell = "charge" },
        { t = "Schlachtruf", spell = "shout" },
        { t = "Demo-Ruf", spell = "demo" },
        { t = "Donnerknall", spell = "clap" },
        { t = "5x Rüstung zerreißen (KEIN Verwunden: Elementar)", spell = "sunder", n = 5 },
        { t = "Phase 1: alles zünden (Todeswunsch, Schmuck, Rassen-Fähigkeit)", spell = "dw" },
        { t = "Betäubung + Adds: Demo-Ruf direkt danach, nur Boss schlagen" },
        { t = "2. Add-Welle: unter 40 % Letztes Gefecht + Schildwall" },
    },
    go_prin = {
        { t = "HP voll, Diamond Flask anlegen (Taste Anlegen)" },
        { t = "Zwischen den Behemoths GENAU mittig durch" },
        { t = "Adds kommen entgegen: kurz LINKS ausweichen, zurück in die Mitte" },
        { t = "Princess ans Plattformende ziehen (weg von den Riesen)" },
    },
    prin = {
        { t = "Sturmangriff", spell = "charge" },
        { t = "Schlachtruf", spell = "shout" },
        { t = "Demo-Ruf", spell = "demo" },
        { t = "Donnerknall", spell = "clap" },
        { t = "5x Rüstung zerreißen", spell = "sunder", n = 5 },
        { t = "Todeswunsch AUFHEBEN für die erste Furcht" },
        { t = "Schildblock + Rache auf Abklingzeit, Staubwolke nach HP" },
    },
    go_rot = {
        { t = "Luffa + Fingerbreaker anlegen (Taste Anlegen)" },
        { t = "Warten: HP voll und Schildwall bereit" },
        { t = "Runter ins Wasser" },
        { t = "Warten, bis Rotgrip um die Säule kommt: auf der anderen Seite abfangen" },
        { t = "Keine Schildkröte/Hydra in der Nähe? Dann pullen" },
    },
    rot = {
        { t = "Schlachtruf", spell = "shout" },
        { t = "Demo-Ruf", spell = "demo" },
        { t = "Donnerknall", spell = "clap" },
        { t = "Verwunden", spell = "rend" },
        { t = "5x Rüstung zerreißen", spell = "sunder", n = 5 },
        { t = "Luffa bei deiner Grenze, danach Schildwall/Letztes Gefecht" },
        { t = "Unter 20 %: Kampfhaltung + Hinrichten" },
    },
    reset = {
        { t = "Plündern (volle Taschen sind ok: Lost & Found schickt den Rest per Post)" },
        { t = "Ausloggen" },
        { t = "Twink: Gruppenleitung abwarten (ca. 1:45), Instanzen zurücksetzen" },
        { t = "Main einloggen: neuer Run" },
    },
}
-- Bosse: keine Verwunden-Ziele (Elementare)
M.NO_REND = { [12203] = true, [12201] = true }
-- wann Hinrichten in Kampfhaltung lohnt (Boss-HP %) und nur wenn du selbst noch genug HP hast
M.EXEC_AT, M.EXEC_SAFE = 20, 50

M.STEP_BY_ID = {}
for i, s in ipairs(M.STEPS) do s.n = i; s.subs = M.SUBS[s.id]; M.STEP_BY_ID[s.id] = s end

---------------------------------------------------------------------------
-- Gegner-Infos fuer den Tooltip (npcID). lvl: 3 = toedlich, 2 = gefaehrlich, 1 = egal, 0 = nuetzlich
---------------------------------------------------------------------------
M.MOBS = {
    [13601] = { lvl = 2, role = "BOSS 1 von 4", tip = "In der Ecke hinten tanken (Pat!). Flammenwerfer: bei wenig HP 10 m raus + Verband." },
    [12203] = { lvl = 2, role = "BOSS 2 von 4", tip = "Rücken an die Wand. Adds ignorieren, nur Boss. Kein Verwunden (Elementar)." },
    [12201] = { lvl = 2, role = "BOSS 3 von 4", tip = "Ans Plattformende ziehen. Staubwolke: raus + Verband. Notfall: um den Felsen kiten." },
    [13596] = { lvl = 2, role = "BOSS 4 von 4", tip = "Blutungs-Stapel: Luffa bei 7 (im Wasser, nicht springen). Keine Adds ziehen." },
    [12206] = { lvl = 3, role = "NICHT PULLEN", tip = "Behemoth: ein Pull = tot. Mittig zwischen ihnen durch, bei Princess weg von ihnen kämpfen." },
    [11784] = { lvl = 3, role = "NICHT PULLEN", tip = "Patrouille: weiten Bogen laufen, die biegen gern früher ab." },
    [11783] = { lvl = 1, role = "Landslide-Add / Trash", tip = "Bei Landslide: ignorieren, Boss tunneln. Sonst: nicht anfassen." },
    [13323] = { lvl = 2, role = "Patrouille", tip = "Vorbeilaufen lassen, nicht pullen (kostet Zeit und HP)." },
    [13599] = { lvl = 3, role = "NICHT PULLEN", tip = "Bei Rotgrip: zusammen mit dem Boss = fast sicher tot." },
    [12207] = { lvl = 3, role = "NICHT PULLEN", tip = "Hydra im Wasser bei Rotgrip: Abstand halten." },
    [11789] = { lvl = 2, role = "Würmer", tip = "Links an den Würmern vorbei laufen." },
    [12223] = { lvl = 2, role = "Trash", tip = "Nicht Teil der Farm: umgehen." },
    [12224] = { lvl = 2, role = "Trash", tip = "Nicht Teil der Farm: umgehen." },
    [12220] = { lvl = 1, role = "Trash", tip = "Nicht Teil der Farm." },
    [13321] = { lvl = 0, role = "Charge-Ziel", tip = "Frosch: anvisieren + Sturmangriff/Abfangen spart Laufzeit." },
    [2914] = { lvl = 0, role = "Charge-Ziel", tip = "Schlange: anvisieren + Sturmangriff/Abfangen spart Laufzeit." },
    [13282] = { lvl = 1, role = "nicht Teil der Farm", tip = "Außen-Mara (Orange). Nur für das Zepter nötig (Celebrian Rod)." },
    [12236] = { lvl = 1, role = "nicht Teil der Farm", tip = "Außen-Mara (Lila). Nur für das Zepter nötig (Celebrian Diamond)." },
    [12225] = { lvl = 1, role = "nicht Teil der Farm", tip = "Celebras: nach dem Kill gibt der Erlöste das Zepter-Quest." },
}
M.LVL_TEXT = { [0] = "nützlich", [1] = "egal", [2] = "vorsicht", [3] = "TÖDLICH" }
M.LVL_COL = { [0] = { 0.33, 0.86, 0.47 }, [1] = { 0.56, 0.58, 0.63 }, [2] = { 1.00, 0.78, 0.22 }, [3] = { 1.00, 0.33, 0.33 } }

---------------------------------------------------------------------------
-- Gegenstaende (Bereit-Check). need = Pflicht, min = Mindestmenge
---------------------------------------------------------------------------
M.ITEMS = {
    scepter = { ids = { 17191 }, label = "Zepter von Celebras", need = true,
        tip = "Quest „Legends of Maraudon“ (Cavindra, orange Seite): Celebrian Rod von Noxxion + Celebrian Diamond von Lord Vyletongue, dann Celebras töten und mit dem Erlösten reden." },
    luffa = { ids = { 19141 }, names = { "Luffa" }, label = "Luffa (Schmuck)", need = true,
        tip = "Quest bei Hansel in Thorium Point (Sengende Schlucht). Ohne Luffa ist Rotgrip zu gefährlich." },
    bandage = { ids = { 14530, 14529, 8545, 8544 }, label = "Verbände", need = true, min = 5,
        tip = "Runenstoffverbände. 2 bis 4 pro Run, je nach Ausrüstung." },
    potion = { ids = { 13446, 3928, 1710 }, label = "Heiltränke", need = true, min = 3,
        tip = "Erhebliche (billig) + Große für Notfälle. Ein Trank kostet weniger als ein Tod." },
    stone = { ids = { 12404, 12643, 7964, 7965 }, label = "Wetzstein / Gewichtsstein", min = 1,
        tip = "Dichter Wetzstein (Klingen) oder Gewichtsstein (Streitkolben). Billig, viel mehr Schaden mit schnellen Waffen." },
    flask = { ids = { 20130 }, label = "Diamond Flask", tip = "Für Princess: Extra-Heilung, wenn du raus musst." },
    fow = { ids = { 11810 }, label = "Force of Will", tip = "Für Landslide (Schaden -51 für 10 s)." },
    finger = { ids = {}, names = { "Fingerbreaker" }, label = "Fingerbreaker-Stempel", tip = "Für Rotgrip: +38 Stärke solange du blutest." },
    elixir = { ids = { 9187, 8949, 3391, 13452, 3826, 20004, 21151, 3825, 13445 }, label = "Elixiere (optional)",
        tip = "Beweglichkeit, Oger-Stärke, Trollblut, Rumsey Rum. Nur wenn dein Gear knapp ist." },
}
M.ITEM_ORDER = { "scepter", "luffa", "bandage", "potion", "stone", "flask", "fow", "finger", "elixir" }

---------------------------------------------------------------------------
-- Zauber (Classic-IDs; Abfrage ueber den Namen -> alle Raenge)
---------------------------------------------------------------------------
M.SPELLS = {
    sunder = 7386, clap = 6343, demo = 1160, shout = 6673, rend = 772,
    block = 2565, revenge = 6572, bt = 23881, ls = 12975, sw = 871, dw = 12328, br = 18499,
    charge = 100, intercept = 20252, execute = 5308, slam = 23922, hs = 78, ww = 1680, howl = 12323,
}
M.DEBUFF_DUR = { clap = 30, demo = 30, sunder = 30, shout = 120 }
M.BANDAGE_DEBUFF = 11196        -- "Kuerzlich bandagiert"
M.SOUND = { crit = 8959, warn = 8960 }   -- RAID_WARNING, READY_CHECK

-- Schwellen (einstellbar)
M.DEFAULTS = {
    hud = true, hudAuto = true, sound = true, center = true, tooltip = true, locked = false, scale = 1,
    band = 55, pot = 35, wall = 25, luffa = 7, luffaMax = 10, minHP = 5000,
    learn = true, nextKey = true, nearby = true,
}
