-- CBAS - Einstellungen: eine Seite mit Bereichen (links waehlen, rechts einstellen)
-- Jede Option ist ein Schalter mit kurzer Erklaerung. Bereiche:
--   Allgemein · GScout · Geierwacht · Flipper · Chat & Flaggen · Layer · Daten
local ADDON, ns = ...
local Settings = {}
ns.Settings = Settings

local CW = 630          -- Breite der Inhaltsspalte
local CX = 196          -- linker Rand der Inhaltsspalte
local TOPY = -36        -- erste Zeile

local function S() return ns.db.settings end
local unpack = unpack or table.unpack

-- Bereiche und ihre Eintraege
--   { section = "..." }                     Abschnitt
--   { key = "...", label, desc }             Schalter fuer ns.db.settings[key]
--   { get = fn, set = fn(v), label, desc }   Schalter mit eigener Logik
--   { build = fn(page, y) -> y }             freier Block
local CATS = {
    {
        id = "general", name = "Allgemein",
        { section = "Fenster" },
        { build = function(page, y) return Settings.WindowBlock(page, y) end },
        { label = "Ansichten animiert aufbauen", desc = "Beim Öffnen einer Ansicht blenden die Bereiche von oben nach unten ein – wie in der Lage. Aus = sofort alles da.",
          get = function() return not S().noAnim end,
          set = function(v) S().noAnim = (not v) and true or nil end },
        { label = "Minimap-Knopf anzeigen", desc = "Das Einhorn am Kartenrand: Linksklick öffnet CBAS, Rechtsklick zeigt das Schnellmenü.",
          get = function() return not S().minimapHide end,
          set = function(v) if ns.Standards then ns.Standards.SetMinimap(v) end end },
        { label = "Goldene Ringe der Minimap-Knöpfe ausblenden", desc = "Gilt für die Knöpfe aller Addons am Kartenrand (Questie, DBM, Details …). Nur Optik – Klicks bleiben gleich.",
          get = function() return not S().mmRing end,
          set = function(v) if ns.Standards then ns.Standards.SetRings(not v) end end },
        { label = "Ruf im Mob-Tooltip", desc = "CBAS lernt bei jedem Kill, ob und wie viel Ruf der Mob bringt – und ab welchem Rang nicht mehr. Steht dann im Tooltip, z. B. „Ruf: +5 Holzschlundfeste“.",
          get = function() return S().mobRep ~= false end,
          set = function(v) if v then S().mobRep = nil else S().mobRep = false end end },
        { label = "Im Battleground ausschalten", desc = "Notschalter, Standard: aus – CBAS läuft auch in Battleground und Arena. An = dort komplett aus (keine Flaggen, Tooltips, Scans, Fenster zu). Lag suchen: /crap perf.",
          get = function() return S().bgOff and true or false end,
          set = function(v) S().bgOff = v and true or nil; pcall(ns.UpdateBG) end },
        { label = "In Dungeons ausschalten", desc = "Notschalter, Standard: an – in 5er-Dungeons ist CBAS komplett still (keine Ereignisse, Scans, Inspektion, Addon-Nachrichten, Fenster zu). Grund: Zauber kamen dort mit Addons verzögert an. Aus = CBAS läuft auch im Dungeon.",
          get = function() return S().dungeonOff ~= false end,
          set = function(v) if v then S().dungeonOff = nil else S().dungeonOff = false end; pcall(ns.UpdateBG) end },
        { section = "Version" },
        { build = function(page, y) return Settings.VersionBlock(page, y) end },
    },
    {
        id = "bgalarm", name = "BG-Alarm",
        { section = "Einladung melden" },
        { label = "BG-Alarm an", desc = "Sobald die Battleground- oder Arena-Einladung da ist: Ton, blinkendes WoW-Symbol in der Taskleiste und großer Text mit Restzeit – bis du beitrittst oder ablehnst. CBAS nimmt nie selbst an.",
          get = function() return ns.BGAlarm and ns.BGAlarm.db().on end,
          set = function(v) if ns.BGAlarm then ns.BGAlarm.db().on = v end end },
        { label = "Ton alle 3 Sekunden", desc = "Läuft über den Hauptkanal – hörbar, auch wenn Effekte leise sind.",
          get = function() return ns.BGAlarm and ns.BGAlarm.db().sound end,
          set = function(v) if ns.BGAlarm then ns.BGAlarm.db().sound = v end end },
        { label = "Taskleisten-Symbol blinken lassen", desc = "Hilft, wenn WoW hinter anderen Fenstern liegt.",
          get = function() return ns.BGAlarm and ns.BGAlarm.db().flash end,
          set = function(v) if ns.BGAlarm then ns.BGAlarm.db().flash = v end end },
        { label = "Screenshot für Handy-Nachricht", desc = "CBAS macht bei der Einladung einen Screenshot. Läuft auf dem PC das Skript Extras\\BG-Alarm-starten.bat, schickt es daraufhin eine Push-Nachricht über ntfy aufs Handy.",
          get = function() return ns.BGAlarm and ns.BGAlarm.db().shot end,
          set = function(v) if ns.BGAlarm then ns.BGAlarm.db().shot = v end end },
        { section = "Testen & Hintergrund" },
        { build = function(page, y) return Settings.BGAlarmBlock(page, y) end },
    },
    {
        id = "gscout", name = "GScout", need = "UI",
        { section = "Wir suchen eine Gilde als" },
        { build = function(page, y) return Settings.ClassBlock(page, y) end },
        { section = "Datensammlung" },
        { key = "chatScan", label = "Chat nach Gildenwerbung durchsuchen", desc = "Erkennt Rekrutierungs-Nachrichten und legt die Gilde samt Loot-System und Raidtagen an." },
        { key = "nameplates", label = "Namensplaketten mitlesen", desc = "Gilden von Spielern um dich herum werden nebenbei gespeichert." },
        { key = "inspect", label = "Gildenmitglieder beim Anvisieren inspizieren", desc = "Liefert echte Gildengröße und Itemlevel. Passiert nur, wenn du jemanden anvisierst." },
        { key = "zoneScanDungeons", label = "Instanz-Scan auch für Dungeons", desc = "Sonst prüft der Instanz-Scan nur Raids." },
        { key = "scanCapitals", label = "60er-Scan auch in Hauptstädten", desc = "Nach den Endgame-Gebieten kommen die sechs Hauptstädte dran." },
        { section = "Austausch" },
        { key = "sync", label = "Daten mit anderen CBAS-Nutzern teilen", desc = "In der Gruppe tauscht CBAS still Gilden-Infos aus. Nichts landet im Chat." },
        { section = "Anzeige & Meldungen" },
        { key = "tooltip", label = "Gildeninfo im Spieler-Tooltip", desc = "Leistung, Loot-System und Notizen beim Überfahren eines Spielers." },
        { key = "notifyRecruit", label = "Meldung bei neuer rekrutierender Gilde", desc = "Eine Zeile im Chatfenster, nur für dich sichtbar." },
        { key = "notifyNew", label = "Meldung bei jeder neuen Gilde", desc = "Kann in Hauptstädten viel werden." },
        { key = "notifySeeker", label = "Meldung, wenn jemand eine Gilde sucht", desc = "Erkennt „suche Gilde“ & Co. im Chat." },
    },
    {
        id = "geier", name = "Geierwacht", need = "Geier",
        { section = "Loot-Kontrolle" },
        { key = "lootWatch", label = "Bedarf-Würfe und Beute prüfen", desc = "Vergleicht jeden Bedarf-Wurf in Gruppe und Raid mit Klasse und Spec." },
        { key = "lootAlerts", label = "Warnung bei unpassendem Bedarf-Wurf", desc = "Eine Zeile im Chatfenster, nur für dich sichtbar." },
        { key = "lootSpecInspect", label = "Gruppenmitglieder inspizieren", desc = "Die aktive Spezialisierung gilt als Mainspec. Passiert still im Hintergrund." },
        { key = "lootMSOS", label = "Regel MS > OS", desc = "Mainspec-Bedarf auf Offspec-Beute gilt als fragwürdig." },
        { section = "Can I have it" },
        { label = "Popup beim Würfelfenster", desc = "Zeigt neben dem Würfelfenster, ob du Bedarf würfeln darfst – mit Begründung zum Einfügen.",
          get = function() local c = S().cihi return not c or c.popup ~= false end,
          set = function(v) S().cihi = S().cihi or {}; S().cihi.popup = v end },
    },
    {
        id = "flipper", name = "Flipper", need = "Flip",
        { section = "Auktionshaus" },
        { key = "flipTooltip", label = "Flip-Info im Gegenstands-Tooltip", desc = "AH- und Händler-Gewinn direkt beim Überfahren eines Gegenstands." },
        { key = "flipAHHelp", label = "Kaufhilfe neben dem Auktionshaus", desc = "Menge, Kosten und erwarteter Gewinn neben dem Kauf-Fenster." },
        { section = "Händler" },
        { key = "flipAutoVendor", label = "Markierte Händler-Flips automatisch verkaufen", desc = "Beim Händler werden nur Sachen verkauft, die du im Flipper markiert hast." },
    },
    {
        id = "mage", name = "Mage-Dienste", need = "Mage",
        { section = "Kunden" },
        { label = "Chat nach Kunden durchsuchen", desc = "Erkennt „wtb port“, „suche Portal nach IF“, „need water“ ... in Handel, Allgemein, Sagen, Schreien, Flüstern und Gilde. Nur auf Magiern.",
          get = function() return ns.Mage and ns.Mage.db().listen end,
          set = function(v) if ns.Mage then ns.Mage.db().listen = v end end },
        { label = "Portal erst nach Bezahlung", desc = "Der Autopilot öffnet erst den Handel und zaubert das Portal, sobald das Gold da ist. Aus: erst Portal, dann bezahlen.",
          get = function() return ns.Mage and ns.Mage.db().payFirst end,
          set = function(v) if ns.Mage then ns.Mage.db().payFirst = v end end },
        { section = "Hinweis" },
        { build = function(page, y)
            local T = ns.T
            local d = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            d:SetPoint("TOPLEFT", 0, y)
            d:SetWidth(CW)
            d:SetJustifyH("LEFT")
            d:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
            d:SetText("Preise, Stacks je Verkauf und die Sprache der Texte stellst du direkt im Tab Mage-Dienste ein.\nDie Autopilot-Taste belegst du unter Tastenbelegung > AddOns > CBAS > „Mage-Dienste: nächster Schritt“.")
            return y - 50
        end },
    },
    {
        id = "tank", name = "Warri", need = "Warri",
        { section = "Lage" },
        { label = "Warri-Zeile in der Lage", desc = "Je nach Skillung: Tank – Verteidigung bis krit-immun, Schmetterschläge; Fury – Treffer bis zum Cap, Waffenkunde, Krit. Dazu fehlende Verzauberungen und Reparatur.",
          get = function() return ns.Klassen and ns.Klassen.db().home end,
          set = function(v) if ns.Klassen then ns.Klassen.db().home = v; ns.Klassen.Dirty() end end },
        { section = "Tank-Overlay" },
        { label = "Tank-Overlay anzeigen", desc = "Kleines Fenster auf dem Bildschirm: Schildblock (läuft/bereit), Rache, Schildschlag, Rüstung zerreißen/Donnerknall/Demo-Ruf am Ziel, Notfall-Fähigkeiten. Nur in Schutz-Skillung.",
          get = function() return ns.Klassen and ns.Klassen.HUD and ns.Klassen.HUD.db().on end,
          set = function(v) if ns.Klassen and ns.Klassen.HUD then ns.Klassen.HUD.db().on = v; ns.Klassen.HUD.Refresh() end end },
        { label = "Nur im Kampf", desc = "Das Overlay erscheint erst, wenn du im Kampf bist.",
          get = function() return ns.Klassen and ns.Klassen.HUD and ns.Klassen.HUD.db().combatOnly end,
          set = function(v) if ns.Klassen and ns.Klassen.HUD then ns.Klassen.HUD.db().combatOnly = v; ns.Klassen.HUD.Refresh() end end },
        { label = "Position fixieren", desc = "Verschieben dann nur noch mit gedrückter Umschalttaste.",
          get = function() return ns.Klassen and ns.Klassen.HUD and ns.Klassen.HUD.db().locked end,
          set = function(v) if ns.Klassen and ns.Klassen.HUD then ns.Klassen.HUD.db().locked = v; ns.Klassen.HUD.Refresh() end end },
        { section = "Hinweis" },
        { build = function(page, y)
            local T = ns.T
            local d = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            d:SetPoint("TOPLEFT", 0, y)
            d:SetWidth(CW)
            d:SetJustifyH("LEFT")
            d:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
            d:SetText("Die Gegner-Stufe (Boss, +2, +1, gleich) wählst du oben in Warri › Tank. Grenzen nach den Classic-Formeln, wie Forever sie nutzt (Stand Nov. 2026).")
            return y - 50
        end },
    },
    {
        id = "hunter", name = "Jäger", need = "Hunter",
        { section = "Lage" },
        { label = "Jäger-Zeile in der Lage", desc = "Der wichtigste nächste Schritt aus Jäger › Übersicht: Munition, Begleiter, Talentpunkte, Lehrer, Aspekt, Reparatur, auf 60 der Treffer-Cap. Nur auf Jägern.",
          get = function() return ns.Hunter and ns.Hunter.db().home end,
          set = function(v) if ns.Hunter then ns.Hunter.db().home = v; ns.Hunter.Dirty() end end },
        -- Reichweitenring (seit 2.69.4 hier statt in Cockpit › Features: Cockpit bleibt klassenneutral)
        { section = "Reichweitenring" },
        { label = "Reichweitenring an den Füßen", desc = "Sobald du ein Ziel hast: Ringe für Nahkampf (gelb, 5 m), Totzone (rot, 8 m) und Schussreichweite (grün, 35 m); der weiße Ring zeigt den Abstand des Mobs.",
          get = function() return ns.HunterRing and ns.HunterRing.On() end,
          set = function(v) if ns.HunterRing then ns.HunterRing.SetEnabled(v) end end },
        { label = "Warnton beim Betreten der Totzone", desc = "Ein kurzer Ton, wenn du zu nah zum Schießen kommst.",
          get = function() return S().hunterRingSound and true or false end,
          set = function(v) if v then S().hunterRingSound = true else S().hunterRingSound = nil end end },
        { label = "Zoom-Ausgleich", desc = "Nach dem Eichen wachsen und schrumpfen die Ringe mit dem Kamera-Zoom, damit sie 1:1 bleiben.",
          get = function() return S().hunterRingZoom ~= false end,
          set = function(v) if v then S().hunterRingZoom = nil else S().hunterRingZoom = false end; if ns.HunterRing then ns.HunterRing.Place() end end },
        { build = function(page, y) return Settings.HunterRingBlock(page, y) end },
        { section = "Hinweis" },
        { build = function(page, y)
            local T = ns.T
            local d = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            d:SetPoint("TOPLEFT", 0, y)
            d:SetWidth(CW)
            d:SetJustifyH("LEFT")
            d:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
            d:SetText("CBAS liest nur: Munition, Köcher, Begleiter, Aspekt, Talentpunkte und Lehrer-Besuche. Nichts wird gezaubert, gekauft oder benutzt. Pre-BiS-Liste: conquestcapped (21.11.2026). Befehl: /crap jäger [start|gear].")
            return y - 50
        end },
    },
    {
        id = "chat", name = "Chat & Flaggen", need = "ChatFlags",
        { section = "Chat" },
        { build = function(page, y) return ns.ChatFlags and ns.ChatFlags.BuildSettings(page, y, CW) or y end },
    },
    {
        id = "layer", name = "Layer",
        { section = "Meldungen" },
        { key = "layerChat", label = "Layerwechsel im Chat melden", desc = "Standard: aus. Der aktuelle Layer steht ohnehin oben in der Kopfzeile." },
        { section = "Layer-Partner" },
        { build = function(page, y) return Settings.PartnerBlock(page, y) end },
    },
    {
        id = "data", name = "Daten",
        { section = "Datenbank" },
        { build = function(page, y) return Settings.DataBlock(page, y) end },
    },
}
Settings.CATS = CATS

---------------------------------------------------------------------------
-- freie Bloecke
---------------------------------------------------------------------------
function Settings.WindowBlock(page, y)
    local T, Suite = ns.T, ns.Suite
    local p = Settings.panel
    local lbl = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    lbl:SetPoint("TOPLEFT", 0, y - 4)
    lbl:SetText("Zoom")
    local minus = T.Button(page, "–", 26, 22)
    minus:SetPoint("TOPLEFT", 120, y)
    minus:SetScript("OnClick", function() Suite:SetFrameScale((ns.db.settings.frameScale or 1) - 0.1) end)
    local size = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    size:SetPoint("LEFT", minus, "RIGHT", 8, 0)
    size:SetWidth(46)
    p.sizeLbl = size
    local plus = T.Button(page, "+", 26, 22)
    plus:SetPoint("LEFT", size, "RIGHT", 8, 0)
    plus:SetScript("OnClick", function() Suite:SetFrameScale((ns.db.settings.frameScale or 1) + 0.1) end)
    local reset = T.Button(page, "Position & Größe zurücksetzen", 210, 22, "quiet")
    reset:SetPoint("LEFT", plus, "RIGHT", 16, 0)
    reset:SetScript("OnClick", function() Suite:ResetPosition() end)
    -- Flaeche des Fensters (seit 2.38.0 frei ziehbar)
    local lbl2 = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    lbl2:SetPoint("TOPLEFT", 0, y - 34)
    lbl2:SetText("Fenstergröße")
    local wh = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    wh:SetPoint("TOPLEFT", 120, y - 34)
    wh:SetWidth(120)
    wh:SetJustifyH("LEFT")
    p.whLbl = wh
    local std = T.Button(page, "Standardgröße", 120, 22, "quiet")
    std:SetPoint("TOPLEFT", 250, y - 30)
    std:SetScript("OnClick", function() Suite:SetFrameSize(Suite.MINW, Suite.MINH) end)
    local d = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    d:SetPoint("TOPLEFT", 0, y - 60)
    d:SetWidth(CW)
    d:SetJustifyH("LEFT")
    d:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    d:SetText("Griff unten rechts ziehen = mehr Platz: Listen zeigen mehr Zeilen, Spalten und Bereiche wachsen mit.\nUmschalt+Ziehen = Zoom  ·  Rechtsklick auf den Griff = Standardgröße  ·  Verschieben: an jeder freien Stelle ziehen")
    Settings.widths = Settings.widths or {}
    table.insert(Settings.widths, d)
    return y - 92
end

function Settings.VersionBlock(page, y)
    if not ns.Version then return y end
    ns.Version.BuildSettings(page)
    local box = page.versionBox
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", 0, y)
    box:SetSize(CW, 104)
    return y - 116
end

-- Klassen fuer die GScout-Kachel "Suchen ..." (seit 2.38.3)
-- BG-Alarm: Test, Ton im Hintergrund, Anleitung Handy (seit 2.46.0)
function Settings.BGAlarmBlock(page, y)
    local T = ns.T
    local p = Settings.panel
    local test = T.Button(page, "Alarm testen", 130, 22, "primary")
    test:SetPoint("TOPLEFT", 0, y)
    test:SetScript("OnClick", function() if ns.BGAlarm then ns.BGAlarm.Test() end end)
    local bg = T.Button(page, "Ton im Hintergrund erlauben", 210, 22)
    bg:SetPoint("LEFT", test, "RIGHT", 10, 0)
    local st = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    st:SetPoint("LEFT", bg, "RIGHT", 10, 0)
    p.bgSoundLbl = st
    bg:SetScript("OnClick", function()
        if ns.BGAlarm then ns.BGAlarm.BackgroundSound(not ns.BGAlarm.BackgroundSoundOn()) end
        Settings.Show(p)
    end)
    local d = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    d:SetPoint("TOPLEFT", 0, y - 32)
    d:SetWidth(CW)
    d:SetJustifyH("LEFT")
    d:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    d:SetText("Ohne „Ton im Hintergrund“ ist WoW stumm, sobald ein anderes Fenster vorne ist (WoW-Einstellung).\n"
        .. "Aufs Handy: 1) App „ntfy“ installieren.  2) Im Ordner Interface\\AddOns\\CBAS\\Extras doppelt auf BG-Alarm-starten.bat klicken – das Fenster nennt deinen Kanal.  "
        .. "3) Den Kanal in der App abonnieren.  4) Oben „Screenshot für Handy-Nachricht“ an und „Alarm testen“ drücken.")
    Settings.widths = Settings.widths or {}
    table.insert(Settings.widths, d)
    return y - 96
end

-- (Klassen)
function Settings.ClassBlock(page, y)
    local T = ns.T
    local p = Settings.panel
    p.classChips = {}
    local x = 0
    for _, c in ipairs(ns.UI.CLASS_FILES) do
        local name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c]) or c
        local chip = T.Chip(page, name)
        chip:SetPoint("TOPLEFT", x, y)
        chip.cls = c
        chip:SetScript("OnClick", function(cb) ns.UI.ToggleMyClass(cb.cls); Settings.Show(p) end)
        x = x + chip:GetWidth() + 6
        p.classChips[#p.classChips + 1] = chip
    end
    local d = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    d:SetPoint("TOPLEFT", 0, y - 28)
    d:SetWidth(CW)
    d:SetJustifyH("LEFT")
    d:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    d:SetText("Die GScout-Kachel „Suchen …“ und die Spalte „Sucht“ achten auf diese Klassen – z. B. Krieger + Magier, wenn ihr zu zweit sucht. Nichts gewählt = Klasse des eingeloggten Chars. Auch per Rechtsklick auf die Kachel.")
    Settings.widths = Settings.widths or {}
    table.insert(Settings.widths, d)
    return y - 62
end

function Settings.PartnerBlock(page, y)
    local T = ns.T
    local p = Settings.panel
    local d = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    d:SetPoint("TOPLEFT", 0, y)
    d:SetWidth(CW)
    d:SetJustifyH("LEFT")
    d:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    d:SetText("Freunde mit CBAS, mit denen ihr euch gegenseitig den Layer zeigt. Namen mit Komma trennen, dann Enter. Sie müssen in deiner Freundesliste stehen.")
    local pe = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    pe:SetSize(CW - 10, 22)
    pe:SetPoint("TOPLEFT", 6, y - 34)
    pe:SetAutoFocus(false)
    pe:SetScript("OnEscapePressed", pe.ClearFocus)
    pe:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local list = {}
        for part in (self:GetText() or ""):gmatch("[^,]+") do
            local n = part:gsub("^%s+", ""):gsub("%s+$", "")
            if n ~= "" then list[#list + 1] = n end
        end
        ns.db.settings.layerPartners = {}
        for _, n in ipairs(list) do ns.Layer.AddPartner(n) end
    end)
    p.partnerEdit = pe
    return y - 66
end

function Settings.DataBlock(page, y)
    local T = ns.T
    local p = Settings.panel
    local stats = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    stats:SetPoint("TOPLEFT", 0, y)
    stats:SetWidth(CW)
    stats:SetJustifyH("LEFT")
    stats:SetSpacing(3)
    p.stats = stats
    local purge = T.Button(page, "Alte Gilden aufräumen (60 Tage)", 230, 24)
    purge:SetPoint("TOPLEFT", 0, y - 54)
    purge:SetScript("OnClick", function() ns.Purge(60); Settings.Show(p) end)
    local exp = T.Button(page, "Export", 90, 24, "quiet")
    exp:SetPoint("LEFT", purge, "RIGHT", 10, 0)
    exp:SetScript("OnClick", function() if ns.UI and ns.UI.ShowExport then ns.UI:ShowExport() end end)
    local mem = T.Button(page, "Speicher prüfen", 130, 24, "quiet")
    mem:SetPoint("LEFT", exp, "RIGHT", 6, 0)
    mem:SetScript("OnClick", function() if SlashCmdList and SlashCmdList.CBAS then SlashCmdList.CBAS("mem") end end)
    local d = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    d:SetPoint("TOPLEFT", 0, y - 88)
    d:SetWidth(CW)
    d:SetJustifyH("LEFT")
    d:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    d:SetText("Aufräumen löscht Gilden und Gildenlose, die seit 60 Tagen weder gesehen noch beim Werben erwischt wurden. Favoriten, Blacklist, bewertete Gilden und alles mit Notiz bleibt.\n„Speicher prüfen“ schreibt den Speicherverbrauch der Module ins Chatfenster (nur für dich).")
    return y - 130
end

---------------------------------------------------------------------------
-- Aufbau
---------------------------------------------------------------------------
local function BuildPage(p, cat, x)
    local T = ns.T
    local page = CreateFrame("Frame", nil, p)
    page:SetPoint("TOPLEFT", x or CX, 0)
    page:SetPoint("BOTTOMRIGHT", -16, 0)
    page:Hide()
    local y = TOPY
    for _, it in ipairs(cat) do
        if it.section then
            if y < TOPY then y = y - 10 end
            local h = T.Section(page, it.section, CW)
            h:SetPoint("TOPLEFT", 0, y)
            y = y - 24
        elseif it.build then
            y = it.build(page, y)
        else
            local cb = T.Toggle(page, it.label, it.desc, function(c)
                local v = c:GetChecked() and true or false
                if it.key then ns.db.settings[it.key] = v elseif it.set then it.set(v) end
                ns.RefreshUI()
            end, CW)
            cb:SetPoint("TOPLEFT", 0, y)
            cb.key, cb.get = it.key, it.get
            p.toggles = p.toggles or {}
            table.insert(p.toggles, cb)
            table.insert(p.checks, cb)
            y = y - cb.rowHeight
        end
    end
    return page
end

-- Bereiche, die seit 2.46.0 im eigenen Reiter stehen (Unterpunkt "Einstellungen")
-- Jaeger › Einstellungen › Reichweitenring: Knoepfe Eichen / Verschieben / Eichung loeschen + Stand
function Settings.HunterRingBlock(page, y)
    local T = ns.T
    local RG = ns.HunterRing
    if not RG then return y end
    local st = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    st:SetPoint("TOPLEFT", 0, y)
    st:SetWidth(CW)
    st:SetJustifyH("LEFT")
    local function Stand()
        local ppy = RG.PxPerYard and RG.PxPerYard()
        st:SetText(ppy and string.format("Geeicht: %.1f Bildpunkte je Meter (1:1). Eichen geht in der Draufsicht – Anleitung erscheint im Chat.", ppy)
            or "Noch nicht geeicht: die Ringe zeigen die Zonen im richtigen Verhältnis, aber nicht 1:1. Eichen geht in der Draufsicht – Anleitung erscheint im Chat.")
    end
    Stand()
    y = y - 30
    local x = 0
    local function btn(text, kind, fn)
        local b = T.Button(page, text, 150, 22, kind)
        b:SetPoint("TOPLEFT", x, y)
        b:SetScript("OnClick", function() fn(); Stand() end)
        x = x + 158
        return b
    end
    btn("1:1 eichen", "primary", function() RG.Slash("eichen") end)
    btn("Verschieben", nil, function() RG.Slash("verschieben") end)
    btn("Eichung löschen", "quiet", function() RG.Slash("vergiss") end)
    return y - 34
end

Settings.TAB = { gscout = "gscout", geier = "geier", flipper = "flipper", mage = "mage", tank = "warri", hunter = "jaeger" }
Settings.TAB_ORDER = { "gscout", "geier", "flipper", "mage", "tank", "hunter" }
function Settings.Cat(id)
    for _, c in ipairs(CATS) do if c.id == id then return c end end
end
function Settings.TabId(catId) return Settings.TAB[catId] and ("set_" .. Settings.TAB[catId]) or nil end

-- Einstellungen eines Bereichs als eigene Ansicht im Reiter
function Settings.CreateTab(p, catId)
    local cat = Settings.Cat(catId)
    p.checks, p.cx, p.isTab = {}, 24, true
    if not cat then return end
    local oldP, oldW = Settings.panel, Settings.widths
    Settings.panel, Settings.widths = p, {}
    local ok, page = pcall(BuildPage, p, cat, p.cx)
    p.widths = Settings.widths
    Settings.panel, Settings.widths = oldP, oldW
    if ok and page then page:Show(); p.page = page end
end

function Settings.SelectCat(id)
    -- in einen Reiter umgezogen: dorthin springen
    local tab = Settings.TabId(id)
    if tab and ns.Suite.panels and ns.Suite.panels[tab] then ns.Suite:Select(tab); return end
    local p = Settings.panel
    if not p or not p.pages[id] then id = "general" end
    for cid, page in pairs(p.pages) do page:SetShown(cid == id) end
    for cid, b in pairs(p.catBtns) do if cid == id then b:LockHighlight() else b:UnlockHighlight() end end
    p.cat = id
    if ns.db then ns.db.settings.lastSettingsCat = id end
end

function Settings.Create(p)
    local T = ns.T
    Settings.panel = p
    p.checks, p.pages, p.catBtns = {}, {}, {}
    -- Bereichsliste links mit feiner Trennlinie
    local sep = p:CreateTexture(nil, "BORDER")
    sep:SetTexture(T.WHITE)
    sep:SetVertexColor(unpack(T.C.line))
    sep:SetWidth(1)
    sep:SetPoint("TOPLEFT", CX - 18, TOPY)
    sep:SetPoint("BOTTOMLEFT", CX - 18, 14)
    local y = TOPY
    local oldW = Settings.widths
    Settings.widths = {}
    for _, cat in ipairs(CATS) do
        if not Settings.TAB[cat.id] and not (cat.need and not ns[cat.need]) then
            local b = ns.Suite.NavItem(p, cat.name, nil, true)
            b:SetWidth(CX - 40)
            b:SetPoint("TOPLEFT", 14, y)
            b:SetScript("OnClick", function() Settings.SelectCat(cat.id) end)
            p.catBtns[cat.id] = b
            y = y - 26
            p.pages[cat.id] = BuildPage(p, cat)
        end
    end
    p.widths = Settings.widths
    Settings.widths = oldW
    -- Hinweis: Modul-Einstellungen stehen im Reiter
    local hint = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 22, y - 14)
    hint:SetWidth(CX - 50)
    hint:SetJustifyH("LEFT")
    hint:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    hint:SetText("Einstellungen von GScout, Geierwacht, Flipper, Mage, Warri und Jäger findest du im jeweiligen Reiter unter „Einstellungen“.")
    p.tabHint = hint
    local last = ns.db and ns.db.settings.lastSettingsCat
    Settings.SelectCat((last and p.pages[last]) and last or "general")
end

local function UpdateSizeLabel(p)
    if p and rawget(p, "sizeLbl") and ns.Suite.frame then
        rawget(p, "sizeLbl"):SetText(string.format("%d %%", math.floor((ns.db.settings.frameScale or 1) * 100 + 0.5)))
    end
    if p and rawget(p, "whLbl") and ns.Suite.frame then
        local f = ns.Suite.frame
        rawget(p, "whLbl"):SetText(string.format("%d × %d", rawget(f, "_cbasW") or ns.Suite.MINW, rawget(f, "_cbasH") or ns.Suite.MINH))
    end
end
function ns.Suite:OnScaleChanged() UpdateSizeLabel(Settings.panel) end
function ns.Suite:OnSizeChanged() UpdateSizeLabel(Settings.panel) end

-- Breite der Inhaltsspalte folgt dem Fenster (Erklaerzeilen umbrechen spaeter)
function Settings.Resize(p, w, h)
    local cw = math.max(CW, w - (rawget(p, "cx") or CX) - 30)
    for _, cb in ipairs(rawget(p, "toggles") or {}) do
        if cb.desc then cb.desc:SetWidth(cw - 44) end
        if cb.SetHitRectInsets then cb:SetHitRectInsets(0, -(cw - 30), -4, -4) end
    end
    for _, fs in ipairs(rawget(p, "widths") or {}) do fs:SetWidth(cw) end
    if rawget(p, "partnerEdit") then rawget(p, "partnerEdit"):SetWidth(cw - 10) end
    if rawget(p, "stats") then rawget(p, "stats"):SetWidth(cw) end
end

function Settings.Show(p)
    p = p or Settings.panel
    if not p then return end
    if rawget(p, "isTab") and rawget(p, "page") then rawget(p, "page"):Show() end
    UpdateSizeLabel(p)
    if ns.Version then ns.Version.UpdateSettings() end
    if ns.ChatFlags then ns.ChatFlags.UpdateSettings() end
    if rawget(p, "partnerEdit") and not rawget(p, "partnerEdit"):HasFocus() then
        local names = {}
        for _, f in ipairs((ns.Layer and ns.Layer.Partners()) or {}) do names[#names + 1] = ns.SplitName(f) end
        rawget(p, "partnerEdit"):SetText(table.concat(names, ", "))
    end
    if rawget(p, "bgSoundLbl") and ns.BGAlarm then
        rawget(p, "bgSoundLbl"):SetText(ns.BGAlarm.BackgroundSoundOn() and "|cff7fd88fist erlaubt|r" or "|cffff8f8fist aus|r")
    end
    for _, cb in ipairs(p.checks) do
        if cb.key then cb:SetChecked(ns.db.settings[cb.key] and true or false)
        elseif cb.get then cb:SetChecked(cb.get() and true or false) end
    end
    if rawget(p, "classChips") and ns.UI and ns.UI.MyClasses then
        local set = ns.UI.MyClasses()
        for _, chip in ipairs(rawget(p, "classChips")) do chip:SetChecked(set[chip.cls] and true or false) end
    end
    if rawget(p, "stats") then
        local g, m = 0, 0
        for _, gg in pairs(ns.db.guilds) do
            g = g + 1
            m = m + (gg.memberCount or 0)
        end
        rawget(p, "stats"):SetText(string.format("%d Gilden  ·  %d Spieler\n|cff8f949fRegion %s  ·  Server %s|r",
            g, m, ns.region or "?", ns.ServerName()))
    end
end
