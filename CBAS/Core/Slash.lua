-- CBAS - Slash-Befehle (/crap ...) im Kern
-- Seit 2.61.0 sind die Teile von CBAS eigene Addons (CBAS_Flipper, CBAS_GScout ...). Ist ein Modul
-- ausgeschaltet, sagt ein Befehl dafuer, welches Addon fehlt, statt einen Fehler zu werfen.
local ADDON, ns = ...

-- Befehl -> benoetigtes Modul (Feld in ns)
local NEED = {}
local function needs(field, list) for _, c in ipairs(list) do NEED[c] = field end end
needs("Flip", { "flip", "flipper", "gewinn", "profit", "wache", "preiswache", "snipe", "kisten", "kiste", "crates" })
needs("UI", { "gscout", "gilden", "gildenlos", "suchende", "spieler", "liste", "listscan", "mini", "export", "sheet", "sheets", "tabelle", "log" })
needs("GuildChart", { "kurve" })
needs("Geier", { "geier", "geierwacht", "loot", "check" })
needs("CanIHave", { "cihi", "canihaveit", "fragen" })
needs("ChatFlags", { "land", "flagge", "country" })
needs("Mage", { "mage", "magier" })
needs("Warri", { "warri", "krieger", "tank", "tanken", "fury", "furor", "hud", "overlay", "coach" })
needs("Hunter", { "jäger", "jaeger", "hunter", "jager" })
needs("PvP", { "pvp", "rang", "ehre", "hkf" })
needs("Mara", { "mara", "maraudon", "farm" })
needs("Raid", { "raid", "softres" })
needs("Cockpit", { "cockpit", "lage", "home", "start", "uebersicht", "übersicht" })
needs("Tracker", { "tracker", "todo" })   -- Tracker steckt seit 2.65.0 in der Cockpit-Übersicht
needs("Inis", { "inis", "ini", "reals" })
needs("Chars", { "chars", "restedxp", "rested", "erholt", "erholtbonus" })
needs("Features", { "features", "feature", "extras" })
needs("GuildPlus", { "gildenfenster", "gildenliste", "beruf", "berufe" })
needs("GuildGroups", { "gildies", "gruppen" })
needs("Signs", { "schild", "schilder" })
needs("ChatCopy", { "kopieren", "copy", "chatcopy" })
needs("HunterRing", { "ring", "reichweite" })
needs("Perf", { "leistung", "fps" })
needs("Titel", { "titel", "titles", "title" })

local MODNAME = { Flip = "CBAS_Flipper", UI = "CBAS_GScout", GuildChart = "CBAS_GScout", Geier = "CBAS_Geierwacht",
    CanIHave = "CBAS_Geierwacht", ChatFlags = "CBAS_Chat", Mage = "CBAS_Mage", Warri = "CBAS_Warri", Klassen = "CBAS_Klassen", Hunter = "CBAS_Jaeger", PvP = "CBAS_PvP",
    Cockpit = "CBAS_Cockpit", Tracker = "CBAS_Cockpit", Inis = "CBAS_Cockpit", Chars = "CBAS_Cockpit", Features = "CBAS_Cockpit", GuildPlus = "CBAS_Cockpit", GuildGroups = "CBAS_Cockpit", Signs = "CBAS_Cockpit", ChatCopy = "CBAS_Chat", HunterRing = "CBAS_Jaeger", Perf = "CBAS_Leistung",
    Mara = "CBAS_Mara", Raid = "CBAS_Raid", Titel = "CBAS_Titel" }
ns.MODNAME = MODNAME

-- Welche Module sind geladen?
ns.MODULES = {
    { "CBAS_Cockpit", "Cockpit", "Cockpit", "Übersicht, Erholtbonus, Lorenhall Reals, Features, Gildenfenster" },
    { "CBAS_GScout", "UI", "GScout", "Gilden-Datenbank, Spieler" },
    { "CBAS_Geierwacht", "Geier", "Geierwacht", "Geierwacht + Can I have it" },
    { "CBAS_Chat", "ChatFlags", "Chat", "Chat-Flaggen + Gruppensuche" },
    { "CBAS_Flipper", "Flip", "Flipper", "Flipper, Preiswache, Gewinn, Kisten" },
    { "CBAS_Mage", "Mage", "Mage", "Mage-Dienste" },
    { "CBAS_Klassen", "Klassen", "Klassen-Basis", "Werte, Ausrüstung, Upgrades für alle Klassen" },
    { "CBAS_Warri", "Warri", "Warri", "Krieger: Tank + Fury" },
    { "CBAS_Jaeger", "Hunter", "Jäger", "Jäger: Coach, Leveln, BiS" },
    { "CBAS_PvP", "PvP", "PvP", "Rang, Ehre, BG" },
    { "CBAS_Titel", "Titel", "Titel", "Alle Titel in Forever" },
    { "CBAS_Raid", "Raid", "Raid", "Softres, Würfe, Beute, Consumables" },
    { "CBAS_Mara", "Mara", "Mara-Farm", "Maraudon-Goldfarm (Krieger)" },
    { "CBAS_Leistung", "Perf", "Leistung", "Welche Addons bremsen" },
}
function ns.ModuleReport()
    ns.Print("Module (an-/abschalten: Charakterauswahl > AddOns):")
    for _, m in ipairs(ns.MODULES) do
        print(string.format("  %s %s - %s", ns[m[2]] and "|cff40ff40an |r" or "|cffff4040aus|r", m[1], m[4]))
    end
end

---------------------------------------------------------------------------
-- Slash-Befehle
---------------------------------------------------------------------------
local function onoff(v) return v and "|cff40ff40an|r" or "|cffff4040aus|r" end

local SETTING_NAMES = {
    chat = { "chatScan", "Chat-Erkennung" },
    newmsg = { "notifyNew", "Meldung bei jeder neuen Gilde" },
    recruitmsg = { "notifyRecruit", "Meldung bei rekrutierender Gilde" },
    tooltip = { "tooltip", "Tooltip-Info" },
    plates = { "nameplates", "Namensplaketten scannen" },
    sync = { "sync", "Datenaustausch in der Gruppe" },
    dungeons = { "zoneScanDungeons", "Instanz-Scan auch für Dungeons" },
    staedte = { "scanCapitals", "60er-Scan auch in Hauptstädten" },
    inspect = { "inspect", "Inspektion (echte Gildengröße, Itemlevel)" },
}

SLASH_CBAS1 = "/crap"
SLASH_CBAS2 = "/cbas"
SLASH_CBAS3 = "/craphunt"
SLASH_CBAS4 = "/gscout"
SlashCmdList["CBAS"] = function(msg)
    msg = msg or ""
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    -- Befehl gehoert zu einem ausgeschalteten Modul?
    local need = NEED[cmd]
    if need and not ns[need] then
        ns.Print(string.format("Das Modul |cffffd100%s|r ist ausgeschaltet. Einschalten: Charakterauswahl > AddOns > %s.", MODNAME[need], MODNAME[need]))
        return
    end
    local UI = ns.UI
    if cmd == "" or cmd == "show" then
        ns.Suite:Toggle()
    elseif cmd == "groesse" or cmd == "größe" or cmd == "size" then
        local pct = tonumber(rest)
        ns.Suite:Create()
        if pct then
            ns.Suite:SetFrameScale(pct / 100)
            ns.Print(string.format("Fenstergröße: %d%%", math.floor((ns.db.settings.frameScale or 1) * 100 + 0.5)))
        else
            ns.Print("Benutzung: /crap groesse 120  (60 bis 200 Prozent)")
        end
    elseif cmd == "layer" then
        local L = ns.Layer
        ns.Print("Welt: " .. L.World() .. " · " .. (L.cur and ("Layer " .. (L.Label(L.cur)) .. " in " .. L.cur.zone .. " (ID " .. L.cur.key .. ")")
            or "Layer unbekannt - einen NPC anvisieren"))
        for _, x in ipairs(L:PeerLines()) do print("  " .. x) end
    elseif cmd == "partner" then
        local sub, name = rest:match("^(%S*)%s*(.-)$")
        sub = (sub or ""):lower()
        if sub == "add" and name ~= "" then ns.Layer.AddPartner(name)
        elseif (sub == "del" or sub == "remove") and name ~= "" then ns.Layer.RemovePartner(name)
        else
            ns.Print("Layer-Partner: /crap partner add <Name>  ·  /crap partner del <Name>")
            for _, x in ipairs(ns.Layer:PeerLines()) do print("  " .. x) end
        end
    elseif cmd == "reset" then
        ns.Suite:Create()
        ns.Suite:ResetPosition()
    elseif cmd == "cockpit" or cmd == "lage" or cmd == "home" or cmd == "start" or cmd == "uebersicht" or cmd == "übersicht" then
        ns.Suite:Toggle("home")
    elseif cmd == "settings" or cmd == "einstellungen" or cmd == "optionen" then
        ns.Suite:Toggle("settings")
    elseif cmd == "gscout" or cmd == "gilden" then
        ns.Suite:Toggle("gscout")
    elseif cmd == "flip" or cmd == "flipper" then
        local sub, arg = rest:match("^(%S*)%s*(.-)$")
        if (sub or ""):lower() == "add" and arg:find("|Hitem:", 1, true) then
            for link in arg:gmatch("|c%x+|Hitem:.-|h.-|h|r") do ns.Flip.Add(link) end
        elseif (sub or ""):lower() == "next" or (sub or ""):lower() == "step" then
            ns.Flip.Step()
        elseif (sub or ""):lower() == "post" then
            ns.Flip.Mail.Start(arg == "alle")
        elseif (sub or ""):lower() == "budget" then
            local g = tonumber(arg)
            if g then
                ns.Flip.db().settings.maxSpend = math.floor(g * 10000)
                ns.Print(g > 0 and ("Flipper: Budget pro Gegenstand " .. g .. "g.") or "Flipper: kein Budget.")
                if ns.Flip.Refresh then ns.Flip.Refresh() end
            else
                ns.Print("Benutzung: /crap flip budget 500   (Gold pro Gegenstand, 0 = kein Limit)")
            end
        elseif (sub or ""):lower() == "event" or (sub or ""):lower() == "ereignis" then
            local F = ns.Flip
            local evs = F.Events()
            local dd, mm, yy, name = arg:match("^(%d+)%.(%d+)%.?(%d*)%s*(.*)$")
            local del = arg:match("^del%s+(%d+)") or arg:match("^weg%s+(%d+)")
            if dd then
                yy = tonumber(yy) or tonumber(date("%Y"))
                if yy < 100 then yy = yy + 2000 end
                local day = F.DayOfDate(tonumber(dd), tonumber(mm), yy)
                if name == "" then name = "Raidstart" end
                evs[#evs + 1] = { day = day, name = name }
                table.sort(evs, function(a, b) return a.day < b.day end)
                ns.Print(string.format("Flipper: Ereignis \"%s\" am %02d.%02d.%d gespeichert. Erscheint im Verlauf als lila Linie.", name, dd, mm, yy))
            elseif del and evs[tonumber(del)] then
                ns.Print("Flipper: Ereignis \"" .. table.remove(evs, tonumber(del)).name .. "\" entfernt.")
            else
                ns.Print("Ereignisse (Raidstart, neue Phase ...): /crap flip event 10.12.2026 BWL-Start · /crap flip event del <Nr>")
                for i, ev in ipairs(evs) do ns.Print(string.format("  %d. %s - %s", i, date("%d.%m.%Y", F.DayDate(ev.day)), ev.name)) end
            end
        elseif (sub or ""):lower() == "ignore" and arg == "reset" then
            ns.Flip.db().ignore = {}
            ns.Print("Flipper: alle ausgeblendeten Gegenstände sind wieder sichtbar.")
        elseif (sub or ""):lower() == "pilot" or (sub or ""):lower() == "auto" then
            ns.Flip.Pilot()
        elseif (sub or ""):lower() == "snipe" or (sub or ""):lower() == "sniper" then
            local want
            if arg == "an" or arg == "on" then want = true elseif arg == "aus" or arg == "off" then want = false end
            ns.Flip.Snipe.Toggle(want)
        elseif (sub or ""):lower() == "reset" then
            local map = { so = 1, mo = 2, di = 3, mi = 4, ["do"] = 5, fr = 6, sa = 7 }
            local k = map[(arg or ""):lower():sub(1, 2)]
            if k then
                ns.Flip.db().settings.resetDay = k
                ns.Print("Flipper: Raid-Reset ist jetzt " .. ns.Flip.WDNAMES[k] .. ".")
            else
                ns.Print("Benutzung: /crap flip reset mi   (Wochentag des Raid-Resets, Standard Mittwoch)")
            end
        elseif (sub or ""):lower() == "find" then
            ns.Suite:Toggle("flipper")
            local U = ns.Flip.UI
            if U and U.frame and U.SetView then U:SetView("kaufen", true) end
            ns.Flip.FindVendorFlips()
            if U and U.Build then U:Build() end
        else
            ns.Suite:Toggle("flipper")
        end
    elseif cmd == "module" or cmd == "modules" then
        ns.ModuleReport()
    elseif cmd == "minimap" or cmd == "mm" then
        ns.Standards.SetMinimap(ns.db.settings.minimapHide and true or false)
        ns.Print("Minimap-Knopf: " .. (ns.db.settings.minimapHide and "aus" or "an"))
    elseif cmd == "cihi" or cmd == "canihaveit" or cmd == "fragen" then
        ns.Suite:Toggle("cihi")
    elseif cmd == "land" or cmd == "flagge" or cmd == "country" then
        ns.ChatFlags.Slash(rest)
    elseif cmd == "version" or cmd == "update" then
        ns.Version.Slash()
    elseif cmd == "mem" or cmd == "speicher" then
        ns.MemoryReport()
    elseif cmd == "perf" or cmd == "lag" then
        if rest == "reset" then ns.PerfReset(); ns.Print("Lag-Messung neu gestartet.")
        else ns.PerfReport(rest == "bg") end
    elseif cmd == "kurve" then
        ns.Suite:Toggle("gscout")
        ns.GuildChart.Toggle()
    elseif cmd == "gildenlos" or cmd == "suchende" or cmd == "spieler" then
        ns.Suite:Toggle("gildenlos")
    elseif cmd == "geier" or cmd == "geierwacht" or cmd == "loot" then
        ns.Suite:Toggle("geier")
    elseif cmd == "check" and rest ~= "" then
        -- /crap check <Klasse> <Gegenstand>
        local clsName, link = rest:match("^(%S+)%s+(.+)$")
        local file
        if clsName then
            local up = clsName:upper()
            for f, loc in pairs(LOCALIZED_CLASS_NAMES_MALE or {}) do
                if loc:lower() == clsName:lower() or f == up then file = f end
            end
            for f, loc in pairs(LOCALIZED_CLASS_NAMES_FEMALE or {}) do
                if loc:lower() == clsName:lower() then file = f end
            end
        end
        if not file or not link then
            ns.Print("Benutzung: /crap check <Klasse> <Gegenstand verlinken>  (z.B. /crap check Krieger [Robe])")
        else
            local v, reason = ns.Geier.Evaluate(link, file, ns.MaxLevel())
            if v == "pending" then
                ns.Print("Gegenstandsdaten werden geladen - bitte gleich nochmal versuchen.")
            else
                ns.Print(string.format("%s für %s: %s - %s", link, ns.Geier.ClassName(file),
                    ns.Geier.VERDICT_TEXT[v] or v, reason or ""))
            end
        end
    elseif cmd == "liste" or cmd == "listscan" then
        ns.Suite:Toggle("gscout")
        UI:ListScanStep()
    elseif cmd == "tracker" or cmd == "todo" then
        ns.Suite:Toggle("home")
    elseif cmd == "gewinn" or cmd == "profit" then
        ns.Suite:Toggle("gewinn")
    elseif cmd == "wache" or cmd == "preiswache" or cmd == "snipe" then
        ns.Suite:Toggle("preiswache")
    elseif cmd == "kisten" or cmd == "kiste" or cmd == "crates" then
        ns.Suite:Toggle("kisten")
    elseif cmd == "inis" or cmd == "ini" or cmd == "reals" then
        ns.Suite:Toggle("inis")
    elseif cmd == "chars" or cmd == "restedxp" or cmd == "rested" or cmd == "erholt" or cmd == "erholtbonus" then
        ns.Suite:Toggle("chars")
    elseif cmd == "features" or cmd == "feature" or cmd == "extras" then
        ns.Suite:Toggle("features")
    elseif cmd == "gildenfenster" or cmd == "gildenliste" then
        ns.GuildPlus.Open()
    elseif cmd == "beruf" or cmd == "berufe" then
        ns.GuildPlus.Slash(rest)
    elseif cmd == "gildies" or cmd == "gruppen" then
        ns.GuildGroups.Slash()
    elseif cmd == "schild" or cmd == "schilder" then
        ns.Signs.Slash(rest)
    elseif cmd == "kopieren" or cmd == "copy" or cmd == "chatcopy" then
        ns.ChatCopy.Open()
    elseif cmd == "ring" or cmd == "reichweite" then
        ns.HunterRing.Slash(rest)
    elseif cmd == "mage" or cmd == "magier" then
        ns.Suite:Toggle("mage")
    elseif (cmd == "warri" or cmd == "krieger") and rest == "check" then
        local function show()
            local d = ns.Klassen.Snapshot("Befehl")
            if UI and UI.ShowExport then
                UI:Create()
                UI:ShowExport("CBAS Daten-Check – Strg+A, Strg+C, dann bei Claude einfügen", ns.Klassen.DiagText(d))
            else
                print(ns.Klassen.DiagText(d))
            end
        end
        -- Charakterfenster kurz oeffnen, damit seine Werte mitgelesen werden
        local cf = _G.CharacterFrame
        if cf and not cf:IsShown() and ToggleCharacter and not (InCombatLockdown and InCombatLockdown()) and C_Timer and C_Timer.After then
            pcall(ToggleCharacter, "PaperDollFrame")
            ns.After("GScoutUI", 1, show)
        else
            show()
        end
    elseif cmd == "warri" or cmd == "krieger" then
        ns.Suite:Toggle("warri")
    elseif cmd == "pvp" or cmd == "rang" or cmd == "ehre" or cmd == "hkf" then
        ns.Suite:Toggle("pvp")
    elseif cmd == "titel" or cmd == "titles" or cmd == "title" then
        ns.Suite:Toggle("titel")
    elseif cmd == "leistung" or cmd == "fps" then
        ns.Suite:Toggle("perf")
    elseif cmd == "bg" or cmd == "bgalarm" then
        if rest == "test" and ns.BGAlarm then ns.BGAlarm.Test()
        else ns.Suite:Select("settings"); if ns.Settings then ns.Settings.SelectCat("bgalarm") end end
    elseif cmd == "mini" then
        local n = tonumber(rest)
        if n and n >= 2 and n <= 500 then
            ns.db.settings.gsMiniSize = math.floor(n)
            print("|cffff40a0CBAS|r: Mini-Gilden = weniger als " .. math.floor(n) .. " Mitglieder.")
            if UI.Refresh then UI:Refresh() end
        else
            print("|cffff40a0CBAS|r: Mini-Grenze ist " .. UI.MiniSize() .. " Mitglieder. Ändern: /crap mini <Zahl> (2–500).")
        end
    elseif cmd == "jäger" or cmd == "jaeger" or cmd == "hunter" or cmd == "jager" then
        ns.Suite:Toggle((rest == "gear" or rest == "ausrüstung") and "jaegergear" or ((rest == "start" or rest == "tipps" or rest == "guide") and "jaegerguide")
            or ((rest == "leveln" or rest == "level" or rest == "quests" or rest == "quest") and "jaegerlvl") or "jaeger")
    elseif (cmd == "hud" or cmd == "overlay") and ns.Klassen.FC and ns.Klassen.SpecRole and ns.Klassen.SpecRole() == "fury" then
        ns.Klassen.FC.Slash("hud")
    elseif cmd == "coach" then
        ns.Klassen.FC.Slash(rest)
    elseif (cmd == "fury" or cmd == "furor") and ns.Klassen.FC and (rest == "coach" or rest == "analyse" or rest:match("^hs") or rest == "hud" or rest == "dm") then
        ns.Klassen.FC.Slash(rest == "analyse" and "" or rest)
    elseif cmd == "hud" or cmd == "overlay" then
        local h = ns.Klassen.HUD.db()
        h.on = not h.on
        ns.Klassen.HUD.Refresh()
        ns.Print("Tank-Overlay " .. (h.on and "an" or "aus") .. (h.on and not ns.Klassen.HUD.Visible() and " (erscheint in Schutz-Skillung)" or "") .. ".")
    elseif cmd == "fury" or cmd == "furor" then
        ns.Suite:Toggle((rest == "gear" or rest == "ausrüstung") and "furygear" or "fury")
    elseif cmd == "tank" or cmd == "tanken" then
        ns.Suite:Toggle((rest == "gear" or rest == "ausrüstung") and "tankgear" or "tank")
    elseif cmd == "scan" then
        ns.SmartScanStep()
    elseif cmd == "raidscan" then
        ns.WhoZoneStep()
    elseif cmd == "zonescan" or cmd == "60" then
        ns.WhoZone60Step()
    elseif cmd == "stadt" or cmd == "städte" or cmd == "cities" then
        ns.WhoCapitalStep()
    elseif cmd == "who" and rest ~= "" then
        local g, key = ns.GetGuild(rest, nil, true, "manual")
        ns.WhoGuild(key)
    elseif cmd == "resolve" then
        ns.ResolveNextPending()
    elseif cmd == "export" then
        UI:Create()
        UI:ShowExport()
    elseif cmd == "sheet" or cmd == "sheets" or cmd == "tabelle" then
        UI:Create()
        UI:ShowSheetExport((rest == "spieler" or rest == "players") and "players" or "guilds")
    elseif cmd == "test" and rest ~= "" then
        local clean = ns.CleanText(rest)
        local ok, why = ns.IsRecruit(clean:lower())
        ns.Print((ok and "|cff40ff40ERKANNT|r" or "|cffff4040NICHT erkannt|r") .. " - " .. (why or ""))
        if ok then
            local n = ns.ExtractGuildName(clean)
            ns.Print("Gildenname: " .. (n and ("<" .. n .. ">") or "keiner erkannt (wird über den Absender zugeordnet)"))
        end
    elseif cmd == "finder" then
        if C_ClubFinder and C_ClubFinder.RequestClubsList then
            local ok = pcall(C_ClubFinder.RequestClubsList, true, rest or "", {})
            ns.Print(ok and "Gildenfinder-Suche gestartet - Ergebnisse werden automatisch übernommen."
                or "Gildenfinder-Suche wurde vom Spiel abgelehnt. Öffne den Gildenfinder einmal selbst (Gilden-Fenster).")
        else
            ns.Print("Diese Spielversion hat keinen Gildenfinder.")
        end
    elseif cmd == "log" then
        UI:Create()
        UI:ShowChatLog()
    elseif cmd == "purge" then
        local days = tonumber(rest) or 60
        ns.Purge(days)
    elseif cmd == "debug" then
        ns.debug = not ns.debug
        ns.Print("Debug " .. onoff(ns.debug))
    elseif SETTING_NAMES[cmd] then
        local s = SETTING_NAMES[cmd]
        ns.db.settings[s[1]] = not ns.db.settings[s[1]]
        ns.Print(s[2] .. ": " .. onoff(ns.db.settings[s[1]]))
    else
        ns.Print("Befehle:  (/crap module - welche CBAS-Module sind an?)")
        print("  /crap - Fenster öffnen/schließen")
        print("  /crap gscout - Reiter GScout öffnen")
        print("  /crap spieler - GScout › Spieler (alle Spieler, mit und ohne Gilde)")
        print("  /crap geier - Reiter Geierwacht (Loot-Kontrolle) öffnen")
        print("  /crap cihi - Can I have it (Offspec fair bekommen) · /crap minimap - Minimap-Knopf an/aus")
        print("  /crap land DE - dein Land für die Chat-Flaggen (an/aus: /crap land an|aus)")
        print("  /crap version - Version + Download-Link · /crap mem - Speicherverbrauch · /crap kurve - Leistungskurve")
        print("  /crap flip - Reiter Flipper · /crap flip add [Gegenstand] · /crap flip find (analysieren) · budget <Gold> · next (nächster Schritt, für Makros) · post · event TT.MM.JJJJ Name · reset mi · snipe")
        print("  /crap check <Klasse> <Gegenstand> - prüfen, ob ein Gegenstand zur Klasse passt")
        print("  /crap settings - Einstellungen öffnen")
        print("  /crap layer - zeigt deinen Layer, die Welt und deine Layer-Partner")
        print("  /crap partner add|del <Name> - Layer-Partner verwalten (müssen in der Freundesliste sein)")
        print("  /crap reset - Fenster zurück in die Mitte und auf Originalgröße")
        print("  /crap groesse <60-200> - Fenstergröße in Prozent")
        print("  /crap scan - nächster Who-Scan-Schritt")
        print("  /crap raidscan - nächster Instanz-Scan (wer ist gerade in MC, BWL, Strat, Todesminen ...)")
        print("  /crap 60 - nächster 60er-Gebiets-Scan (Silithus, Winterquell ...)")
        print("  /crap stadt - nächster Hauptstadt-Scan (60er in Orgrimmar, Sturmwind ...)")
        print("  /crap who <Gildenname> - Gilde per /who prüfen")
        print("  /crap resolve - Rekrutierer ohne Gildennamen auflösen")
        print("  /crap export - CSV-Export (Gilden + alle Spieler)")
        print("  /crap sheet [spieler] - Tabelle für Google Sheets (kopieren, in A1 einfügen)")
        print("  /crap perf [bg|reset] - Lag-Suche: welche CBAS-Teile wie viel Rechenzeit brauchen")
        print("  /crap log - erkannte Rekrutierungen im Chat anzeigen")
        print("  /crap debug - jede erkannte Chat-Nachricht im Chat melden")
        print("  /crap test <Text> - prüfen, ob ein Text als Rekrutierung erkannt wird")
        print("  /crap finder [Text] - Gildenfinder durchsuchen (falls vorhanden)")
        print("  /crap purge [Tage] - alte, unmarkierte Gilden löschen (Standard 60)")
        for k, s in pairs(SETTING_NAMES) do
            print(string.format("  /crap %s - %s (%s)", k, s[2], onoff(ns.db.settings[s[1]])))
        end
    end
end

function CBAS_OnCompartmentClick(_, buttonName, menuFrame)
    if buttonName == "RightButton" and ns.Standards and ns.Standards.ShowMenu then
        ns.Standards.ShowMenu(menuFrame or UIParent)
        return
    end
    ns.Suite:Toggle()
end

