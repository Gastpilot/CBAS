-- CBAS (Craphunts Blacklisted Addon Suite) - Oberflaeche
local ADDON, ns = ...
local UI = {}
ns.UI = UI

local ROW_H = 20
local COLS = {
    { key = "name",    label = "Gilde",    w = 112, align = "LEFT" },
    { key = "faction", label = "Fr.",      w = 18, drop = 2 },
    { key = "lang",    label = "Spr.",     w = 30 },
    { key = "members", label = "Größe",    w = 44 },
    { key = "max",     label = "60er",     w = 30 },
    { key = "rivals",  label = "Konk.",    w = 34, dyn = true,
      tip = "Konkurrenz: wie viele 60er eurer Klassen die Gilde schon hat (nur Mitglieder, die CBAS kennt).\nGrün = keine, weiß = 1–2, orange = 3–4, rot = 5+.\nKlassen wählen: Rechtsklick auf die Kachel „Suchen …“ oder Einstellungen › GScout." },
    { key = "score",   label = "Leistung", w = 44 },
    { key = "recruit", label = "Rekrut.",  w = 46 },
    { key = "wanted",  label = "Sucht",    w = 62, align = "LEFT" },
    { key = "loot",    label = "Loot",     w = 56, align = "LEFT" },
    { key = "rating",  label = "Wert.",    w = 30, drop = 1 },
}
-- Zusatzspalten: erscheinen erst, wenn das Fenster breit genug ist (Gilde behaelt mind. minName px)
local COLS_X = {
    { key = "days",    label = "Raidtage", w = 96, align = "LEFT", minName = 150, tip = "Raidtage und -zeiten aus der Werbung" },
    { key = "seen",    label = "Gesehen",  w = 58, minName = 150, tip = "Wann zuletzt ein Mitglied gesehen wurde" },
    { key = "ilvl",    label = "Ø iLvl",   w = 44, minName = 160, tip = "Durchschnittliches Itemlevel der inspizierten Mitglieder" },
}
UI.COLS, UI.COLS_X = COLS, COLS_X
UI.ALLCOLS = {}
for _, c in ipairs(COLS) do table.insert(UI.ALLCOLS, c) end
for _, c in ipairs(COLS_X) do table.insert(UI.ALLCOLS, c) end
-- Zellen-Nummer je Spalte (Zeilen fuellen per Schluessel, nicht per fester Nummer)
local CI = {}
for i, c in ipairs(UI.ALLCOLS) do CI[c.key] = i end
UI.CI = CI

UI.sortKey = "recruit"
UI.sortDesc = true
UI.offset = 0
UI.list = {}

local function ClassColor(file)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
    if c and c.colorStr then return "|c" .. c.colorStr end
    return "|cffffffff"
end

-- gesuchte Klassen als kleine Symbole (eigene Klasse zuerst); alte Angaben (> 30 Tage) grau
local CLASS_TEX = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"
local ROLE_TEX = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
local CLASS_COORDS = {
    WARRIOR = { 0, 0.25, 0, 0.25 }, MAGE = { 0.25, 0.49609375, 0, 0.25 }, ROGUE = { 0.49609375, 0.7421875, 0, 0.25 },
    DRUID = { 0.7421875, 0.98828125, 0, 0.25 }, HUNTER = { 0, 0.25, 0.25, 0.5 }, SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 },
    PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 }, WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 }, PALADIN = { 0, 0.25, 0.5, 0.75 },
}
local ROLE_COORDS = { TANK = { 0, 19, 22, 41 }, HEAL = { 20, 39, 1, 20 }, DPS = { 20, 39, 22, 41 } }
local CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID", "TANK", "HEAL", "DPS" }

local function Icon(w, stale)
    local col = stale and ":110:110:110" or ""
    local c = (CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[w]) or CLASS_COORDS[w]
    if c then
        return string.format("|T%s:13:13:0:0:256:256:%d:%d:%d:%d%s|t", CLASS_TEX,
            math.floor(c[1] * 256), math.floor(c[2] * 256), math.floor(c[3] * 256), math.floor(c[4] * 256), col)
    end
    local r = ROLE_COORDS[w]
    if r then return string.format("|T%s:13:13:0:0:64:64:%d:%d:%d:%d%s|t", ROLE_TEX, r[1], r[2], r[3], r[4], col) end
    return ""
end

function UI.WantedIcons(g, max)
    if not g.wanted or not next(g.wanted) then return nil end
    local stale = (g.wantedTime or 0) < time() - 30 * 86400
    local mine = UI.MyClasses()
    local list = {}
    for _, w in ipairs(CLASS_ORDER) do if g.wanted[w] and mine[w] then list[#list + 1] = w end end
    for _, w in ipairs(CLASS_ORDER) do if g.wanted[w] and not mine[w] then list[#list + 1] = w end end
    max = max or 4
    local out = {}
    for i = 1, math.min(#list, max) do out[i] = Icon(list[i], stale) end
    local txt = table.concat(out, "")
    if #list > max then txt = txt .. "|cff888888+" .. (#list - max) .. "|r" end
    return txt, list, stale
end

local function ClassName(file)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[file]) or file
end

local ROLE_NAMES = { TANK = "Tank", HEAL = "Heiler", DPS = "DD" }

local function FactionTag(f)
    if f == "Alliance" then return "|cff4a9effA|r" end
    if f == "Horde" then return "|cffff4040H|r" end
    return "|cff888888?|r"
end

local function Date(t)
    return t and date("%d.%m.%y %H:%M", t) or "-"
end

---------------------------------------------------------------------------
-- Daten fuer die Liste
---------------------------------------------------------------------------
local function SortValue(e, key)
    local g = e.g
    if key == "name" then return g.name:lower() end
    if key == "faction" then return g.faction or "" end
    if key == "members" then return math.max(g.memberCount, (g.inspect and g.inspect.members) or 0) end
    if key == "lang" then return ns.LangTag(g) end
    if key == "max" then return e.atMax end
    if key == "rivals" then
        -- wenig Konkurrenz zuerst; Gilden ohne bekannte 60er ganz ans Ende
        if (e.atMax or 0) == 0 then return UI.sortDesc and -1 or 1e9 end
        return UI.Rivals(e.c60)
    end
    if key == "score" then return e.score or 0 end
    if key == "recruit" then return g.recruit.last or 0 end
    if key == "loot" then return ns.LootString(g):lower() end
    if key == "wanted" then
        -- sucht meine Klasse (frisch) zuerst, dann nach Aktualitaet
        if not g.wanted or not next(g.wanted) then return 0 end
        local fresh = (g.wantedTime or 0) >= time() - 30 * 86400
        return ((fresh and UI.WantsMe(g)) and 1e10 or 0) + (g.wantedTime or 0)
    end
    if key == "inst" then
        local f = UI.instFilter
        local ie = f and g.instances and g.instances[f]
        if not ie then return 0 end
        return ((ie.groups or 0) * 100 + (ie.max or 0)) * 1e10 + math.max(ie.seen or 0, ie.mention or 0)
    end
    if key == "rating" then
        return (g.blacklist and -10 or 0) + (g.favorite and 10 or 0) + (g.rating or 0)
    end
    if key == "days" then return ((g.days or "") .. " " .. (g.times or "")):lower() end
    if key == "seen" then return g.lastSeen or 0 end
    if key == "ilvl" then return (UI.Ilvl and UI.Ilvl(g)) or 0 end
    return 0
end

function UI:Sel()
    local k = self.selected
    if not k then return nil end
    return ns.db.guilds[k] or (self.pseudo and self.pseudo[k])
end

-- Rekrutierer ohne erkannten Gildennamen als Platzhalter-Eintrag
local function MakePseudo(full, plist)
    local short, realm = ns.SplitName(full)
    local g = {
        name = "? über " .. short, realm = realm, pseudo = full,
        members = {}, memberCount = 0, maxRankIndex = 0, ranks = {},
        loot = {}, tags = {}, wanted = {}, notes = "", rating = 0,
        firstSeen = plist[#plist].t, lastSeen = plist[1].t,
        recruit = {
            msgs = plist, count = #plist, posts = #plist, last = plist[1].t, lastFrom = full,
            recruiters = { [full] = { t = plist[1].t, class = plist[1].class, race = plist[1].race } },
        },
    }
    g.faction = ns.FactionOfRace(plist[1].race)
    for i = #plist, 1, -1 do ns.ParseDetails(g, plist[i].text) end
    return g
end

-- Zeilenwerte je Gilde zwischenspeichern (Max-Level-Zahl, Leistung) - spart beim
-- Neuaufbau der Liste fast die ganze Rechenzeit. Schwache Schluessel = kein Speicherleck.
local rowCache = setmetatable({}, { __mode = "k" })
local function RowValues(g)
    local c = rowCache[g]
    local now = GetTime()
    if c and now - c.t < 15 then return c end
    c = c or {}
    c.t = now
    local atMax, _, _, _, c60 = ns.Stats(g)
    c.atMax = atMax or 0
    c.c60 = c60 or {}
    local seen = 0
    for _ in pairs(g.members or {}) do seen = seen + 1 end
    c.seen = seen
    if ns.ScoreText and not g.pseudo then c.scoreText, c.score = ns.ScoreText(g) else c.scoreText, c.score = nil, 0 end
    rowCache[g] = c
    return c
end

-- Mini-Gilde = weniger als settings.gsMiniSize (Standard 10) bekannte Mitglieder.
-- Groesste bekannte Zahl aus Mitgliederzahl, Inspektion, /who-Hoechststand, Gruppensuche, eigener Angabe
-- und den von CBAS gesehenen Mitgliedern. Eigene Markierungen (Favorit, Blacklist, Wertung, Notiz) bleiben immer sichtbar.
function UI.MiniSize()
    local n = ns.db and ns.db.settings and tonumber(ns.db.settings.gsMiniSize)
    return (n and n >= 2) and math.floor(n) or 10
end
function UI.KnownSize(g, seen)
    return math.max(g.memberCount or 0, (g.inspect and g.inspect.members) or 0, g.whoMaxOnline or 0,
        (g.finder and tonumber(g.finder.members)) or 0, g.statedSize or 0, seen or 0)
end
function UI.IsMini(g, atMax, seen)
    if g.pseudo or g.favorite or g.blacklist or (g.rating or 0) > 0 or (g.notes or "") ~= "" then return false end
    return UI.KnownSize(g, seen) < UI.MiniSize()
end

function UI:BuildList()
    local list = {}
    local all = {}
    for key, g in pairs(ns.db.guilds) do all[key] = g end
    self.pseudo = {}
    for full, plist in pairs(ns.db.pending) do
        if plist[1] then
            local key = "pending:" .. full
            local pg = MakePseudo(full, plist)
            self.pseudo[key] = pg
            all[key] = pg
        end
    end
    local search = self.search and self.search:GetText():lower() or ""
    local onlyRecruit = self.cbRecruit and self.cbRecruit:GetChecked()
    local onlyFaction = self.cbFaction and self.cbFaction:GetChecked()
    local hideBL = self.cbBlacklist and self.cbBlacklist:GetChecked()
    local hideMini = self.cbMini and self.cbMini:GetChecked()
    local myFaction = UnitFactionGroup("player")
    local nRecruit, nMini = 0, 0
    local quick = self.quick or "all"
    local myClass = UI.MyClass()
    local now = time()
    local qc = { all = 0, hot = 0, me = 0, new = 0, fav = 0 }
    for key, g in pairs(all) do
        local recruiting = ns.IsRecruiting(g)
        if recruiting then nRecruit = nRecruit + 1 end
        -- Zaehler der Kennzahlen-Leiste (unabhaengig von den Filtern, ohne Platzhalter)
        if not g.pseudo then
            qc.all = qc.all + 1
            for _, k in ipairs({ "hot", "me", "new", "fav" }) do
                if UI.QuickMatch(k, g, myClass, now) then qc[k] = qc[k] + 1 end
            end
        end
        local ok = true
        if quick ~= "all" and not UI.QuickMatch(quick, g, myClass, now) then ok = false end
        if onlyRecruit and not recruiting then ok = false end
        if ok and onlyFaction and g.faction and g.faction ~= myFaction then ok = false end
        if ok and self.instFilter and not ns.HasInstance(g, self.instFilter) then ok = false end
        if ok and hideBL and g.blacklist then ok = false end
        if ok and search ~= "" then
            local hay = (g.name .. " " .. (g.notes or "") .. " " .. ns.LootString(g) .. " " .. (g.days or "")):lower()
            for t in pairs(g.tags) do hay = hay .. " " .. t:lower() end
            for k in pairs(g.instances or {}) do hay = hay .. " " .. k:lower() .. " " .. ns.InstanceName(k):lower() end
            hay = hay .. " " .. ns.LangTag(g):lower() .. " " .. (ns.LANG_NAMES[g.lang or ""] or ""):lower()
            if not hay:find(search, 1, true) then ok = false end
        end
        local rv = ok and RowValues(g)
        if ok and hideMini and UI.IsMini(g, rv.atMax, rv.seen) then ok = false; nMini = nMini + 1 end
        if ok and self.cbTop and self.cbTop:GetChecked() and (rv.score or 0) < 50 then ok = false end
        if ok then
            list[#list + 1] = { key = key, g = g, atMax = rv.atMax, c60 = rv.c60, score = rv.score or 0, scoreText = rv.scoreText }
        end
    end
    local sk, desc = self.sortKey, self.sortDesc
    -- Sortierwert einmal je Eintrag berechnen (nicht bei jedem Vergleich)
    for _, e in ipairs(list) do e.sv = SortValue(e, sk); e.ln = e.g.name:lower() end
    table.sort(list, function(a, b)
        local va, vb = a.sv, b.sv
        if va == vb then return a.ln < b.ln end
        if desc then return va > vb end
        return va < vb
    end)
    self.list = list
    self.quickCount = qc
    self.totalRecruit = nRecruit
    self.hiddenMini = nMini
end

---------------------------------------------------------------------------
-- Widgets
---------------------------------------------------------------------------
local function Tip(widget, text)
    widget:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(text, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    widget:HookScript("OnLeave", GameTooltip_Hide)
end

local function Chip(parent, label, tip)
    local cb = ns.T.Chip(parent, label)
    if tip then Tip(cb, tip) end
    return cb
end

---------------------------------------------------------------------------
-- Aufbau (seit 2.38.0 neu gestaltet und dynamisch):
--   oben   Kennzahlen-Leiste = Schnellfilter (Alle / Rekrutieren jetzt / Suchen <Klasse> / Neu / Favoriten)
--   darunter Suche, Filter-Chips, Instanz
--   links  Gildenliste: Zeilen und Zusatzspalten richten sich nach der Fenstergroesse
--   rechts Karteikarte der Gilde: Kopf mit Leistung, Reiter Profil / Mitglieder / Nachrichten / Notiz
--   unten  Weiter scannen · Gezielt · Liste scannen · Werkzeuge (Kurve, Chat-Log, Export)
---------------------------------------------------------------------------
local TOP_KPI, KPI_H = -32, 50
local TOP_FILTER = -92
local TOP_HEAD = -124
local TOP_ROWS = -144
local BOTTOM_LIST = 74       -- Platz unter der Liste: Statuszeilen + Fussleiste
local function DetailWidth(w) return math.max(300, math.min(480, math.floor(w * 0.36))) end

UI.QUICK = {
    { key = "all", label = "Alle Gilden", tip = "Alle gespeicherten Gilden (Filter darunter gelten weiter)." },
    { key = "hot", label = "Rekrutieren jetzt", tip = "Gilden mit Rekrutierungsnachricht in den letzten 7 Tagen." },
    { key = "me", label = "Suchen dich", tip = "Gilden, die in den letzten 30 Tagen eine eurer Klassen gesucht haben." },
    { key = "new", label = "Neu seit gestern", tip = "Gilden, die CBAS in den letzten 24 Std. zum ersten Mal gesehen hat." },
    { key = "fav", label = "Favoriten", tip = "Favoriten und Gilden, die du bewertet hast." },
}

function UI.MyClass()
    if not UnitClass then return nil end
    local _, c = UnitClass("player")
    return c
end

-- Als welche Klassen sucht ihr eine Gilde? (seit 2.38.3: frei waehlbar, z. B. Krieger + Magier im Duo)
-- settings.gsClasses = { MAGE = true, WARRIOR = true }; leer = Klasse des eingeloggten Chars
UI.CLASS_FILES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
function UI.MyClasses()
    local st = ns.db and ns.db.settings
    local set = st and st.gsClasses
    if set and next(set) then return set, false end
    local c = UI.MyClass()
    return c and { [c] = true } or {}, true
end
function UI.MyClassList()
    local set = UI.MyClasses()
    local l = {}
    for _, c in ipairs(UI.CLASS_FILES) do if set[c] then l[#l + 1] = c end end
    return l
end
function UI.ToggleMyClass(c)
    local st = ns.db.settings
    local set, auto = UI.MyClasses()
    if auto then
        st.gsClasses = {}
        for k in pairs(set) do st.gsClasses[k] = true end
    end
    if st.gsClasses[c] then st.gsClasses[c] = nil else st.gsClasses[c] = true end
    if not next(st.gsClasses) then st.gsClasses = nil end
    UI.offset = 0
    if UI.frame then UI:Refresh() end
end
-- Konkurrenz (seit 2.40.0): 60er eurer Klassen in der Gilde
function UI.Rivals(c60, cls)
    c60 = c60 or {}
    if cls then return c60[cls] or 0 end
    local n = 0
    for c in pairs(UI.MyClasses()) do n = n + (c60[c] or 0) end
    return n
end
local function RivalColor(n)
    if n == 0 then return "|cff40ff40" elseif n <= 2 then return "|cffffffff" elseif n <= 4 then return "|cffff9933" end
    return "|cffff4040"
end
function UI.RivalsText(c60, atMax, max)
    if (atMax or 0) == 0 then return "|cff555555-|r" end
    local list = UI.MyClassList()
    max = max or 3
    local out = {}
    for i = 1, math.min(#list, max) do
        local n = UI.Rivals(c60, list[i])
        out[#out + 1] = Icon(list[i]) .. RivalColor(n) .. n .. "|r"
    end
    if #list > max then
        local rest = 0
        for i = max + 1, #list do rest = rest + UI.Rivals(c60, list[i]) end
        out[#out + 1] = "|cff888888+" .. rest .. "|r"
    end
    return table.concat(out, " ")
end
function UI.RivalsWidth()
    local n = math.min(#UI.MyClassList(), 3)
    return math.max(34, 8 + n * 27)
end

-- sucht diese Gilde eine eurer Klassen?
function UI.WantsMe(g)
    if not g.wanted then return false end
    for c in pairs(UI.MyClasses()) do if g.wanted[c] then return true end end
    return false
end

function UI:ShowClassMenu(owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        ns.Suite:Toggle("settings")
        if ns.Settings and ns.Settings.SelectCat then ns.Settings.SelectCat("gscout") end
        return
    end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle("Wir suchen eine Gilde als ...")
        for _, c in ipairs(UI.CLASS_FILES) do
            root:CreateCheckbox(ClassColor(c) .. ClassName(c) .. "|r", function() return UI.MyClasses()[c] and true or false end,
                function() UI.ToggleMyClass(c) end)
        end
        root:CreateDivider()
        root:CreateButton("Nur eingeloggter Char", function() ns.db.settings.gsClasses = nil; UI:Refresh() end)
    end)
end

function UI.QuickMatch(key, g, my, now)
    if key == "hot" then return ns.IsRecruiting(g, 7) and true or false end
    if key == "me" then
        return ((g.wantedTime or 0) >= now - 30 * 86400 and UI.WantsMe(g)) and true or false
    end
    if key == "new" then return (g.firstSeen or 0) > now - 86400 end
    if key == "fav" then return (g.favorite or (g.rating or 0) > 0) and true or false end
    return true
end

function UI:SetQuick(key)
    if self.quick == key or not key then key = "all" end
    self.quick = key
    self.offset = 0
    self:Refresh()
end

function UI:CreateKPIs(f)
    local T = ns.T
    local C = T.C
    self.kpis = {}
    for i, q in ipairs(UI.QUICK) do
        local b = CreateFrame("Button", nil, f)
        b:SetHeight(KPI_H)
        T.Box(b, C.card, C.line)
        local num = b:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        num:SetPoint("TOPLEFT", 12, -8)
        num:SetTextColor(1, 1, 1)
        b.num = num
        local lbl = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        lbl:SetPoint("BOTTOMLEFT", 12, 8)
        lbl:SetPoint("RIGHT", -8, 0)
        lbl:SetJustifyH("LEFT")
        lbl:SetWordWrap(false)
        lbl:SetText(T.Upper(q.label))
        lbl:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        b.lbl = lbl
        local bar = b:CreateTexture(nil, "ARTWORK")
        bar:SetTexture(T.WHITE)
        bar:SetHeight(2)
        bar:SetPoint("BOTTOMLEFT", 1, 1)
        bar:SetPoint("BOTTOMRIGHT", -1, 1)
        bar:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
        bar:Hide()
        b.bar = bar
        if q.key == "me" then
            -- Signatur: leuchtet weich, wenn gerade Gilden deine Klasse suchen
            local glow = b:CreateTexture(nil, "BACKGROUND", nil, -4)
            glow:SetTexture(T.WHITE)
            glow:SetAllPoints()
            glow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0)
            b.glow = glow
            local ic = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            ic:SetPoint("TOPRIGHT", -10, -10)
            b.icon = ic
        end
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetScript("OnClick", function(s, button)
            if button == "RightButton" and q.key == "me" then UI:ShowClassMenu(s) return end
            UI:SetQuick(q.key)
        end)
        b:SetScript("OnEnter", function(s)
            if not s.active then T.Box(s, { 1, 1, 1, 0.06 }, C.lineHi) end
            GameTooltip:SetOwner(s, "ANCHOR_BOTTOM")
            GameTooltip:SetText(q.key == "me" and ("Suchen " .. (UI.myClassName or "dich")) or q.label, 1, 1, 1)
            GameTooltip:AddLine(q.tip, C.dim[1], C.dim[2], C.dim[3], true)
            if q.key == "me" then
                GameTooltip:AddLine("Rechtsklick: Klassen wählen (z. B. Krieger + Magier, wenn ihr zu zweit sucht)", C.accentHi[1], C.accentHi[2], C.accentHi[3], true)
            end
            GameTooltip:AddLine(s.active and "Klick: Filter aufheben" or "Klick: nur diese zeigen", C.accentHi[1], C.accentHi[2], C.accentHi[3])
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(s) UI:PaintKPI(s); GameTooltip_Hide() end)
        b.key = q.key
        self.kpis[i] = b
    end
    -- Puls nur solange sichtbar und nur, wenn es etwas zu sehen gibt
    local acc = 0
    local me = self.kpis[3]
    ns.TimeFrame(me, "GScout Kachel-Puls")
    me:SetScript("OnUpdate", function(s, el)
        acc = acc + el
        if acc < 0.05 then return end
        acc = 0
        if (s.count or 0) > 0 and not s.active then
            s.glow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.06 + 0.07 * (0.5 + 0.5 * math.sin(GetTime() * 2.4)))
        else
            s.glow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], s.active and 0.10 or 0)
        end
    end)
end

function UI:PaintKPI(b)
    local T = ns.T
    local C = T.C
    if b.active then
        T.Box(b, { C.accent[1], C.accent[2], C.accent[3], 0.10 }, { C.accent[1], C.accent[2], C.accent[3], 0.7 })
        b.bar:Show()
        b.lbl:SetTextColor(1, 1, 1)
    else
        T.Box(b, C.card, C.line)
        b.bar:Hide()
        b.lbl:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    end
end

function UI:UpdateKPIs()
    if not self.kpis then return end
    local c = self.quickCount or {}
    local myList = UI.MyClassList()
    local my = myList[1]
    local names = {}
    for _, c in ipairs(myList) do names[#names + 1] = ClassName(c) end
    self.myClassName = #names > 0 and table.concat(names, " + ") or nil
    for _, b in ipairs(self.kpis) do
        b.count = c[b.key] or 0
        b.num:SetText(tostring(b.count))
        b.active = (self.quick or "all") == b.key
        if b.key == "me" then
            -- eine Klasse: "SUCHEN MAGIER"; mehrere: "SUCHEN EUCH" + alle Symbole
            b.lbl:SetText(ns.T.Upper(#myList > 1 and "Suchen euch" or ("Suchen " .. (self.myClassName or "dich"))))
            local ic = {}
            for _, c in ipairs(myList) do ic[#ic + 1] = Icon(c) end
            b.icon:SetText(table.concat(ic, ""))
            local cc = #myList == 1 and RAID_CLASS_COLORS and RAID_CLASS_COLORS[my]
            if b.count > 0 and cc and cc.r then b.num:SetTextColor(cc.r, cc.g, cc.b)
            elseif b.count > 0 and #myList > 1 then b.num:SetTextColor(ns.T.C.accentHi[1], ns.T.C.accentHi[2], ns.T.C.accentHi[3])
            else b.num:SetTextColor(1, 1, 1) end
        elseif b.key == "hot" then
            if b.count > 0 then b.num:SetTextColor(ns.T.C.ok[1], ns.T.C.ok[2], ns.T.C.ok[3]) else b.num:SetTextColor(1, 1, 1) end
        end
        self:PaintKPI(b)
    end
end

-- Baut den GScout-Reiter in den Inhaltsbereich der Suite (parent)
function UI:Create(parent)
    if self.frame then return end
    if not parent then
        ns.Suite:Create()   -- erzeugt die Suite und ruft uns mit dem Reiter-Bereich auf
        return
    end
    local T = ns.T
    local C = T.C
    local f = parent
    self.frame = f
    self.quick = "all"
    f:SetScript("OnShow", function() UI:Refresh() end)
    -- Countdown der /who-Sperre live in den Knoepfen anzeigen
    local acc = 0
    ns.TimeFrame(f, "GScout Fenster")
    f:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.1 then return end
        acc = 0
        if UI.cdActive or ns.WhoCooldown() > 0 then UI:UpdateCooldowns() end
    end)

    self:CreateKPIs(f)

    -- Suche & Filter-Chips
    local search = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    search:SetSize(136, 20)
    search:SetPoint("TOPLEFT", 22, TOP_FILTER)
    search:SetAutoFocus(false)
    local ph = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 2, 0)
    ph:SetText("Suchen …")
    ph:SetTextColor(C.dim[1], C.dim[2], C.dim[3], 0.8)
    search.ph = ph
    local function PH() ph:SetShown((search:GetText() or "") == "" and not search:HasFocus()) end
    search:SetScript("OnTextChanged", function() PH(); UI.offset = 0; UI:Refresh() end)
    search:SetScript("OnEditFocusGained", function() ph:Hide() end)
    search:SetScript("OnEditFocusLost", PH)
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnEnterPressed", search.ClearFocus)
    Tip(search, "Durchsucht Name, Notizen, Loot, Fokus, Raidtage, Instanzen und Sprache.\nz.B. \"dkp\", \"raid\", \"mi\", \"bwl\", \"deutsch\"")
    self.search = search

    self.cbRecruit = Chip(f, "Rekrutiert", "Nur Gilden mit Rekrutierungsnachricht in den letzten 30 Tagen")
    self.cbFaction = Chip(f, "Meine Fraktion")
    self.cbBlacklist = Chip(f, "Ohne Blacklist", "Gilden auf deiner Blacklist ausblenden")
    self.cbBlacklist:SetChecked(true)
    self.cbTop = Chip(f, "High Performer", "Nur Gilden mit Leistungswert ab 50 (stark/Top).\nBeim Anklicken wird nach Leistung sortiert.")
    self.cbMini = Chip(f, "Ohne Mini", "Blendet kleine Gilden aus: weniger als " .. UI.MiniSize() .. " bekannte Mitglieder (größte Zahl aus Mitgliederzahl, /who, Gruppensuche und den von CBAS gesehenen Spielern).\nImmer sichtbar bleiben Gilden mit Notiz, Wertung, Favorit oder Blacklist.\nGrenze ändern: /crap mini <Zahl>. Gilt auch für \"Liste scannen\".")
    self.cbMini:SetChecked(not (ns.db and ns.db.settings.gsShowMini))
    self.chips = { self.cbRecruit, self.cbFaction, self.cbBlacklist, self.cbTop, self.cbMini }
    local prev = search
    for _, cb in ipairs(self.chips) do
        cb:SetPoint("LEFT", prev, "RIGHT", prev == search and 12 or 6, 0)
        prev = cb
        cb:SetScript("OnClick", function(c)
            ns.T.PaintChip(c)
            if c == UI.cbTop and c:GetChecked() then UI.sortKey, UI.sortDesc = "score", true end
            if c == UI.cbMini then ns.db.settings.gsShowMini = not c:GetChecked() or nil end
            UI.offset = 0
            UI:Refresh()
        end)
    end
    local instBtn = T.Button(f, "Instanz: alle", 122, 22)
    instBtn:SetPoint("TOPRIGHT", -16, TOP_FILTER + 1)
    instBtn:SetScript("OnClick", function() UI:ToggleInstMenu() end)
    Tip(instBtn, "Nur Gilden zeigen, die in diesem Raid/Dungeon gesehen oder in ihrer Werbung genannt wurden.\nSortiert nach Aktivität (wie oft als Gruppe drin).")
    self.instBtn = instBtn

    -- zuletzt gewaehlte Sortierung wiederherstellen
    local gs = ns.db and ns.db.settings.gsSort
    if gs and gs[1] then
        local known = false
        for _, c in ipairs(UI.ALLCOLS) do if c.key == gs[1] then known = true end end
        if known or gs[1] == "inst" then self.sortKey, self.sortDesc = gs[1], gs[2] and true or false end
    end

    -- Spaltenkoepfe (Position/Breite setzt LayoutColumns)
    self.headers = {}
    for _, col in ipairs(UI.ALLCOLS) do
        local h = CreateFrame("Button", nil, f)
        h:SetHeight(18)
        local fs = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetAllPoints()
        fs:SetJustifyH(col.align or "CENTER")
        fs:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        h.fs = fs
        h.col = col
        h:SetHighlightTexture(T.WHITE)
        local hl = h:GetHighlightTexture()
        if hl and hl.SetVertexColor then hl:SetVertexColor(1, 1, 1, 0.05) end
        h:SetScript("OnClick", function()
            if UI.sortKey == col.key then
                UI.sortDesc = not UI.sortDesc
            else
                UI.sortKey = col.key
                UI.sortDesc = col.key ~= "name" and col.key ~= "faction" and col.key ~= "days" and col.key ~= "rivals"
            end
            UI:Refresh()
        end)
        if col.tip then Tip(h, col.tip) end
        self.headers[#self.headers + 1] = h
    end
    local hline = f:CreateTexture(nil, "BORDER")
    hline:SetTexture(T.WHITE)
    hline:SetVertexColor(C.lineHi[1], C.lineHi[2], C.lineHi[3], C.lineHi[4])
    hline:SetHeight(1)
    self.hline = hline

    -- Liste
    local listArea = CreateFrame("Frame", nil, f)
    listArea:EnableMouseWheel(true)
    listArea:SetScript("OnMouseWheel", function(_, delta)
        UI:SetOffset(UI.offset - delta * 3)
    end)
    self.listArea = listArea
    self.rows = {}
    local empty = listArea:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    empty:SetPoint("TOP", 0, -40)
    empty:SetWidth(380)
    empty:SetJustifyH("CENTER")
    empty:Hide()
    self.empty = empty

    -- Scrollbalken
    local slider = CreateFrame("Slider", nil, f, "BackdropTemplate")
    slider:SetOrientation("VERTICAL")
    slider:SetWidth(8)
    if slider.SetBackdrop then
        slider:SetBackdrop({ bgFile = T.WHITE })
        slider:SetBackdropColor(1, 1, 1, 0.04)
    end
    slider:SetThumbTexture(T.WHITE)
    local th = slider.GetThumbTexture and slider:GetThumbTexture()
    if th and th.SetVertexColor then th:SetVertexColor(1, 1, 1, 0.22); th:SetSize(8, 30) end
    rawset(slider, "_cbasSkinned", true)
    slider:SetMinMaxValues(0, 0)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    slider:SetScript("OnValueChanged", function(_, v)
        local o = math.floor(v + 0.5)
        if o ~= UI.offset then
            UI.offset = o
            UI:UpdateRows()
        end
    end)
    self.slider = slider

    self:CreateDetail(f)

    -- Untere Leiste (seit 2.27.0): EIN pinker Knopf "Weiter scannen" - CBAS waehlt die naechste
    -- sinnvolle /who-Abfrage. Daneben ein kleines Menue fuer gezielte Scans; rechts leise die Werkzeuge.
    local function Btn(text, w, kind, parent) return T.Button(parent or f, text, w, 24, kind) end
    local nextBtn = Btn("Weiter scannen", 132, "primary")
    nextBtn:SetPoint("BOTTOMLEFT", 16, 14)
    nextBtn:SetScript("OnClick", function() UI:HideScanMenu() ns.SmartScanStep() end)
    Tip(nextBtn, "Jeder Klick schickt die nächste sinnvolle /who-Abfrage und speichert alle Gilden der Treffer.\nCBAS wechselt selbst ab: Rekrutierer zuordnen, Instanzen, 60er-Gebiete, Level/Klasse, Hauptstädte.\nVolle Gebiete werden automatisch nach Klassen aufgeteilt. Wartezeit 5 s.")
    self.nextBtn = nextBtn
    local menuBtn = Btn("Gezielt ...", 84, "quiet")
    menuBtn:SetPoint("LEFT", nextBtn, "RIGHT", 2, 0)
    menuBtn:SetScript("OnClick", function() UI:ToggleScanMenu() end)
    Tip(menuBtn, "Gezielt scannen: eine bestimmte Scan-Art auswählen.")
    self.menuBtn = menuBtn
    -- zweiter Scan: die angezeigte Liste von oben nach unten per "/who Gilde" abarbeiten
    local listBtn = Btn("Liste scannen", 112, "normal")
    listBtn:SetPoint("LEFT", menuBtn, "RIGHT", 6, 0)
    listBtn:SetScript("OnClick", function() UI:HideScanMenu() UI:ListScanStep() end)
    listBtn:HookScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip:SetText("Liste scannen", 1, 1, 1)
        GameTooltip:AddLine("Reihenfolge: " .. UI:ListScanOrderText(), 0.4, 1, 0.4)
        GameTooltip:AddLine("Jeder Klick: /who auf die nächste Gilde - von oben nach unten, so wie DU die Liste sortiert und gefiltert hast. Zum Umstellen einfach auf eine Spaltenüberschrift klicken; dann beginnt der Scan wieder oben.", 1, 1, 1, true)
        GameTooltip:AddLine("Gilden, die in den letzten 6 Std. schon dran waren, werden übersprungen. Am Ende geht es wieder oben los. Wartezeit 5 s.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    listBtn:HookScript("OnLeave", GameTooltip_Hide)
    self.listBtn = listBtn
    local nextLbl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nextLbl:SetPoint("LEFT", listBtn, "RIGHT", 10, 0)
    nextLbl:SetWidth(210)
    nextLbl:SetJustifyH("LEFT")
    nextLbl:SetWordWrap(false)
    nextLbl:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    self.nextLbl = nextLbl

    -- Menue: die einzelnen Scan-Arten (frueher fuenf Knoepfe in der Leiste)
    local menu = T.Card(f)
    menu:SetSize(236, 168)
    menu:SetPoint("BOTTOMLEFT", nextBtn, "TOPLEFT", 0, 6)
    menu:SetFrameLevel((f:GetFrameLevel() or 1) + 40)
    T.Box(menu, { 0.07, 0.075, 0.09, 0.98 }, C.lineHi)
    menu:EnableMouse(true)
    menu:Hide()
    self.scanMenu = menu
    local mh = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    mh:SetPoint("TOPLEFT", 10, -8)
    mh:SetText(T.Upper("Gezielt scannen"))
    mh:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
    local function Item(m, text, y, fn, tip)
        local b = Btn(text, 216, "quiet", m)
        b:SetPoint("TOPLEFT", 10, y)
        b:SetScript("OnClick", function() UI:HideScanMenu() fn() end)
        if tip then Tip(b, tip) end
        return b
    end
    self.pendBtn = Item(menu, "Unzugeordnet: 0", -26, function() ns.ResolveNextPending() end,
        "Rekrutierungsnachrichten, bei denen kein Gildenname erkennbar war.\nKlick = /who auf den Absender, um seine Gilde zu ermitteln.")
    self.zoneBtn = Item(menu, "Instanz-Scan", -52, function() ns.WhoZoneStep() end,
        "/who auf einen Raid oder Dungeon (MC, BWL, ZG ... Strat, Scholo, BRD ... bis Todesminen).\nSind 3+ Mitglieder einer Gilde gleichzeitig drin, zählt das als Gildengruppe.\nNur Raids: /crap dungeons")
    self.z60Btn = Item(menu, "60er-Scan", -78, function() ns.WhoZone60Step() end,
        "/who auf alle Level-60-Spieler in einem Endgame-Gebiet (Silithus, Winterquell, Pestländer ...).\nIst ein Gebiet voll (50 Treffer), werden die Klassen einzeln abgefragt.")
    self.scanBtn = Item(menu, "Who-Scan", -104, function() ns.WhoScanStep() end,
        "/who nach Levelbereich bzw. Klasse.")
    self.capBtn = Item(menu, "Städte", -130, function() ns.WhoCapitalStep() end,
        "/who auf alle Level-60-Spieler in einer Hauptstadt (Orgrimmar, Unterstadt, Donnerfels, Sturmwind, Eisenschmiede, Darnassus).\nAn/aus im Weiter-Scannen-Rundlauf: /crap staedte")

    -- Werkzeuge rechts: Export als kleines Menue (Google Sheets / CSV)
    local expBtn = Btn("Export ...", 76, "quiet")
    expBtn:SetPoint("BOTTOMRIGHT", -14, 14)
    expBtn:SetScript("OnClick", function() UI:ToggleExportMenu() end)
    Tip(expBtn, "Gildenliste exportieren: direkt für Google Sheets (kopieren & einfügen) oder als CSV.")
    self.expBtn = expBtn
    local em = T.Card(f)
    em:SetSize(250, 116)
    em:SetPoint("BOTTOMRIGHT", expBtn, "TOPRIGHT", 0, 6)
    em:SetFrameLevel((f:GetFrameLevel() or 1) + 40)
    T.Box(em, { 0.07, 0.075, 0.09, 0.98 }, C.lineHi)
    em:EnableMouse(true)
    em:Hide()
    self.expMenu = em
    local eh = em:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    eh:SetPoint("TOPLEFT", 10, -8)
    eh:SetText(T.Upper("Exportieren"))
    eh:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
    local function EItem(text, y, fn, tip)
        local b = Item(em, text, y, fn, tip)
        b:SetWidth(230)
        b:SetScript("OnClick", function() em:Hide() fn() end)
        return b
    end
    self.sheetBtn = EItem("Google Sheets: Gilden", -26, function() UI:ShowSheetExport("guilds") end,
        "Tabelle zum Kopieren: Strg+C, dann in Google Sheets Zelle A1 anklicken und Strg+V – die Spalten verteilen sich von selbst.")
    EItem("Google Sheets: Spieler", -52, function() UI:ShowSheetExport("players") end,
        "Alle gesehenen Spieler der angezeigten Gilden als Tabelle.")
    EItem("CSV (Excel, Semikolon)", -78, function() UI:ShowExport() end,
        "Der bisherige Export: Gilden und Spieler, mit Semikolon getrennt.")
    f:HookScript("OnHide", function() menu:Hide(); em:Hide() end)

    local logBtn = Btn("Chat-Log", 76, "quiet")
    logBtn:SetPoint("RIGHT", expBtn, "LEFT", -2, 0)
    logBtn:SetScript("OnClick", function() UI:ShowChatLog() end)
    Tip(logBtn, "Alle Rekrutierungsnachrichten, die das Addon im Chat erkannt hat - mit zugeordneter Gilde.")
    self.logBtn = logBtn

    local curveBtn = Btn("Kurve", 64, "quiet")
    curveBtn:SetPoint("RIGHT", logBtn, "LEFT", -2, 0)
    curveBtn:SetScript("OnClick", function() ns.GuildChart.Toggle() end)
    Tip(curveBtn, "Leistungskurve: alle Gilden der Liste nach Leistungswert sortiert (mit den aktuellen Filtern).\nUmschaltbar auf den Verlauf der besten 10 Gilden über die Tage.")
    self.curveBtn = curveBtn

    local status = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    status:SetPoint("BOTTOMLEFT", 18, 44)
    status:SetJustifyH("LEFT")
    status:SetWordWrap(false)
    status:SetSpacing(2)
    self.status = status

    self:Layout(ns.Suite:ContentSize())
    f:Hide()
end

---------------------------------------------------------------------------
-- Dynamisches Layout: alles richtet sich nach Breite w und Hoehe h des Bereichs
---------------------------------------------------------------------------
function UI:Layout(w, h)
    if not self.frame then return end
    w, h = w or 860, h or 545
    self.W, self.H = w, h
    -- Kennzahlen gleichmaessig ueber die volle Breite
    local n = #self.kpis
    local gap = 8
    local kw = math.floor((w - 32 - gap * (n - 1)) / n)
    for i, b in ipairs(self.kpis) do
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 16 + (i - 1) * (kw + gap), TOP_KPI)
        b:SetWidth(kw)
    end
    -- Liste links, Karteikarte rechts
    local dw = DetailWidth(w)
    self.detailW = dw
    local listX = 16
    local listW = w - 16 - dw - 14 - 12 - listX
    self.listW = listW
    self.detail:ClearAllPoints()
    self.detail:SetPoint("TOPLEFT", w - 16 - dw, TOP_HEAD + 2)
    self.detail:SetPoint("BOTTOMRIGHT", -16, 44)
    self:LayoutDetail(dw)
    local listH = h + TOP_ROWS - BOTTOM_LIST
    local rows = math.max(5, math.floor(listH / ROW_H))
    self.visRows = rows
    self.listArea:ClearAllPoints()
    self.listArea:SetPoint("TOPLEFT", listX, TOP_ROWS)
    self.listArea:SetSize(listW, rows * ROW_H)
    self.slider:ClearAllPoints()
    self.slider:SetPoint("TOPLEFT", self.listArea, "TOPRIGHT", 4, 0)
    self.slider:SetHeight(rows * ROW_H)
    self.hline:ClearAllPoints()
    self.hline:SetPoint("TOPLEFT", listX, TOP_HEAD - 18)
    self.hline:SetWidth(listW + 12)
    self:EnsureRows(rows)
    self:LayoutColumns(listW)
    self.empty:SetWidth(math.max(200, listW - 40))
    self.status:SetWidth(listW + 12)
    -- Fusszeile: Hinweis "als Naechstes" bekommt den Platz zwischen den Knoepfen
    local leftEnd = 16 + 132 + 2 + 84 + 6 + 112 + 10
    local rightStart = w - 14 - 76 - 2 - 76 - 2 - 64 - 10
    self.nextLbl:SetWidth(math.max(60, rightStart - leftEnd))
    if self.list then self:UpdateRows() end
end

-- Spalten: Gilde ist flexibel; bei genug Breite kommen Zusatzspalten dazu
function UI:LayoutColumns(listW)
    for _, c in ipairs(COLS) do if c.key == "rivals" then c.w = UI.RivalsWidth() end end
    local fixed, gap = 0, 2
    for _, c in ipairs(COLS) do if c.key ~= "name" then fixed = fixed + c.w + gap end end
    -- zu eng? Erst Wertung, dann Fraktion weglassen (stehen auch in der Karteikarte bzw. als Filter)
    local dropped = {}
    for d = 1, 2 do
        if listW - fixed - gap >= 100 then break end
        for _, c in ipairs(COLS) do
            if c.drop == d then dropped[c.key] = true; fixed = fixed - c.w - gap end
        end
    end
    local active = {}
    for _, c in ipairs(COLS) do if not dropped[c.key] then active[#active + 1] = c end end
    local nameW = listW - fixed - gap
    for _, c in ipairs(COLS_X) do
        if nameW - (c.w + gap) >= (c.minName or 150) then
            active[#active + 1] = c
            nameW = nameW - c.w - gap
        end
    end
    nameW = math.max(90, nameW)
    self.activeCols = {}
    local x = 0
    local pos = {}
    for _, c in ipairs(active) do
        local cw = c.key == "name" and nameW or c.w
        pos[c.key] = { x = x, w = cw }
        self.activeCols[c.key] = true
        x = x + cw + gap
    end
    for i, hd in ipairs(self.headers) do
        local p = pos[hd.col.key]
        hd:ClearAllPoints()
        if p then
            hd:SetPoint("TOPLEFT", 16 + p.x, TOP_HEAD)
            hd:SetWidth(p.w)
            hd:Show()
        else
            hd:Hide()
        end
    end
    for _, r in ipairs(self.rows) do
        r:SetWidth(listW)
        for ci, col in ipairs(UI.ALLCOLS) do
            local fs = r.cells[ci]
            local p = pos[col.key]
            fs:ClearAllPoints()
            if p then
                fs:SetPoint("LEFT", p.x + 4, 0)
                fs:SetSize(p.w - 6, ROW_H)
                fs:Show()
            else
                fs:Hide()
            end
            if col.key == "score" and p then
                r.scoreBg:ClearAllPoints()
                r.scoreBg:SetPoint("LEFT", p.x + 6, -7)
                r.scoreBg:SetSize(p.w - 12, 2)
                r.scoreW = p.w - 12
            end
        end
    end
    self.colPos = pos
end

function UI:EnsureRows(n)
    local T = ns.T
    for i = #self.rows + 1, n do
        local r = CreateFrame("Button", nil, self.listArea)
        r:SetHeight(ROW_H)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        r:SetHighlightTexture(T.WHITE)
        local hl = r:GetHighlightTexture()
        if hl and hl.SetVertexColor then hl:SetVertexColor(1, 1, 1, 0.05) end
        local sel = r:CreateTexture(nil, "BACKGROUND")
        sel:SetTexture(T.WHITE)
        sel:SetAllPoints()
        sel:SetVertexColor(T.C.accent[1], T.C.accent[2], T.C.accent[3], 0.14)
        sel:Hide()
        r.sel = sel
        if i % 2 == 0 then
            local bg = r:CreateTexture(nil, "BACKGROUND", nil, -1)
            bg:SetTexture(T.WHITE)
            bg:SetAllPoints()
            bg:SetVertexColor(1, 1, 1, 0.025)
        end
        -- Streifen links: Zustand der Gilde auf einen Blick
        local stripe = r:CreateTexture(nil, "ARTWORK")
        stripe:SetTexture(T.WHITE)
        stripe:SetWidth(2)
        stripe:SetPoint("TOPLEFT", 0, -3)
        stripe:SetPoint("BOTTOMLEFT", 0, 3)
        r.stripe = stripe
        -- Leistungsbalken unter der Zahl
        local sbg = r:CreateTexture(nil, "ARTWORK")
        sbg:SetTexture(T.WHITE)
        sbg:SetVertexColor(1, 1, 1, 0.08)
        r.scoreBg = sbg
        local sfill = r:CreateTexture(nil, "ARTWORK", nil, 1)
        sfill:SetTexture(T.WHITE)
        sfill:SetPoint("LEFT", sbg, "LEFT")
        sfill:SetHeight(2)
        r.scoreFill = sfill
        r.cells = {}
        for ci, col in ipairs(UI.ALLCOLS) do
            local fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetJustifyH(col.align or "CENTER")
            fs:SetWordWrap(false)
            r.cells[ci] = fs
        end
        r:SetScript("OnClick", function(self)
            if self.key then
                UI.selected = self.key
                UI:UpdateRows()
                UI:UpdateDetail()
            end
        end)
        r:Hide()
        self.rows[i] = r
    end
    if self.colPos then self:LayoutColumns(self.listW) end
end

function UI:SetInstFilter(key)
    self.instFilter = key
    self.instBtn:SetText("Instanz: " .. (key or "alle"))   -- Kuerzel (MC, BWL ...) passt in den Knopf
    if key then
        self.sortKey, self.sortDesc = "inst", true
    elseif self.sortKey == "inst" then
        self.sortKey, self.sortDesc = "recruit", true
    end
    if self.instMenu then self.instMenu:Hide() end
    self.offset = 0
    self:Refresh()
end

function UI:ToggleInstMenu()
    if self.instMenu then
        self.instMenu:SetShown(not self.instMenu:IsShown())
        return
    end
    local T = ns.T
    local m = CreateFrame("Frame", nil, self.frame)
    m:SetFrameStrata("DIALOG")
    m:SetPoint("TOPRIGHT", self.instBtn, "BOTTOMRIGHT", 0, -2)
    m:SetWidth(200)
    T.Box(m, { 0.07, 0.075, 0.09, 0.98 }, T.C.lineHi)
    m:EnableMouse(true)
    local y = -6
    local function addLine(text, key, header)
        if header then
            local fs = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            fs:SetPoint("TOPLEFT", 10, y - 2)
            fs:SetText(T.Upper(text))
            fs:SetTextColor(T.C.accentHi[1], T.C.accentHi[2], T.C.accentHi[3])
            y = y - 18
            return
        end
        local b = CreateFrame("Button", nil, m)
        b:SetSize(186, 16)
        b:SetPoint("TOPLEFT", 7, y)
        b:SetHighlightTexture(T.WHITE)
        local hl = b:GetHighlightTexture()
        if hl and hl.SetVertexColor then hl:SetVertexColor(1, 1, 1, 0.07) end
        local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", 6, 0)
        fs:SetText(text)
        b:SetScript("OnClick", function() UI:SetInstFilter(key) end)
        y = y - 16
    end
    addLine("Alle Gilden", nil)
    addLine("Raids", nil, true)
    for _, inst in ipairs(ns.INSTANCES) do
        if inst.kind == "raid" then addLine(ns.InstanceName(inst.key), inst.key) end
    end
    addLine("Dungeons", nil, true)
    for _, inst in ipairs(ns.INSTANCES) do
        if inst.kind == "dungeon" then addLine(ns.InstanceName(inst.key), inst.key) end
    end
    m:SetHeight(-y + 6)
    self.instMenu = m
end

---------------------------------------------------------------------------
-- Karteikarte (Detailbereich)
---------------------------------------------------------------------------
function UI:CreateDetail(f)
    local T = ns.T
    local C = T.C
    local d = CreateFrame("Frame", nil, f)
    T.Box(d, { 1, 1, 1, 0.025 }, C.line)
    self.detail = d

    -- Kopf: Name, Unterzeile, grosse Leistungszahl + Balken
    local title = d:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetPoint("RIGHT", -70, 0)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    title:SetTextColor(1, 1, 1)
    self.dTitle = title
    local sub = d:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetPoint("RIGHT", -70, 0)
    sub:SetJustifyH("LEFT")
    sub:SetWordWrap(false)
    sub:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    self.dSub = sub
    local score = d:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    score:SetPoint("TOPRIGHT", -14, -9)
    score:SetJustifyH("RIGHT")
    self.dScore = score
    local sl = d:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sl:SetPoint("TOPRIGHT", score, "BOTTOMRIGHT", 0, -2)
    sl:SetText(T.Upper("Leistung"))
    sl:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    self.dScoreLbl = sl
    local bbg = d:CreateTexture(nil, "ARTWORK")
    bbg:SetTexture(T.WHITE)
    bbg:SetVertexColor(1, 1, 1, 0.07)
    bbg:SetPoint("TOPLEFT", 14, -56)
    bbg:SetPoint("TOPRIGHT", -14, -56)
    bbg:SetHeight(3)
    self.dBarBg = bbg
    local bfill = d:CreateTexture(nil, "ARTWORK", nil, 1)
    bfill:SetTexture(T.WHITE)
    bfill:SetPoint("TOPLEFT", bbg, "TOPLEFT")
    bfill:SetHeight(3)
    self.dBar = bfill

    -- Reiter: Profil / Mitglieder / Nachrichten / Notiz
    self.tab = self.tab or "profile"
    self.tabBtns = {}
    local tabs = { { "profile", "Profil" }, { "members", "Mitglieder" }, { "chat", "Nachrichten" }, { "notes", "Notiz" } }
    for i, t in ipairs(tabs) do
        local b = T.Button(d, t[2], 70, 20, "quiet")
        b:SetScript("OnClick", function()
            UI.tab = t[1]
            UI.dScroll:SetVerticalScroll(0)
            UI:UpdateDetail()
        end)
        b.tabKey = t[1]
        self.tabBtns[i] = b
    end

    local sf = CreateFrame("ScrollFrame", nil, d, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -92)
    sf:SetPoint("BOTTOMRIGHT", -28, 40)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(270, 10)
    sf:SetScrollChild(child)
    local info = child:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    info:SetPoint("TOPLEFT")
    info:SetWidth(270)
    info:SetJustifyH("LEFT")
    info:SetJustifyV("TOP")
    info:SetSpacing(2)
    self.dInfo, self.dChild, self.dScroll = info, child, sf

    -- Reiter "Notiz": Wertung, Loot manuell, Notizen (frueher immer sichtbar, jetzt mit Platz)
    local np = CreateFrame("Frame", nil, d)
    np:SetPoint("TOPLEFT", 12, -92)
    np:SetPoint("BOTTOMRIGHT", -12, 40)
    np:Hide()
    self.dNotePage = np
    local rl = np:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    rl:SetPoint("TOPLEFT", 2, -4)
    rl:SetText(T.Upper("Wertung"))
    rl:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
    self.rateBtns = {}
    for i = 0, 5 do
        local b = T.Button(np, i == 0 and "–" or tostring(i), 28, 22)
        b:SetPoint("TOPLEFT", (i) * 32, -20)
        b:SetScript("OnClick", function()
            local g = UI:Sel()
            if g then g.rating = i; UI:Refresh() end
        end)
        self.rateBtns[i] = b
    end
    local ll = np:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ll:SetPoint("TOPLEFT", 2, -56)
    ll:SetText(T.Upper("Loot-System (eigene Angabe)"))
    ll:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
    local le = CreateFrame("EditBox", nil, np, "InputBoxTemplate")
    le:SetHeight(20)
    le:SetPoint("TOPLEFT", 6, -72)
    le:SetPoint("RIGHT", -2, 0)
    le:SetAutoFocus(false)
    le:SetScript("OnEscapePressed", le.ClearFocus)
    le:SetScript("OnEnterPressed", le.ClearFocus)
    le:SetScript("OnTextChanged", function(self, user)
        local g = user and UI:Sel()
        if g then g.lootManual = self:GetText(); UI:QueueListUpdate() end
    end)
    self.dLoot = le
    local nl = np:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    nl:SetPoint("TOPLEFT", 2, -104)
    nl:SetText(T.Upper("Notizen"))
    nl:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
    local nbox = CreateFrame("Frame", nil, np)
    nbox:SetPoint("TOPLEFT", 0, -120)
    nbox:SetPoint("BOTTOMRIGHT", 0, 0)
    T.Box(nbox, { 0, 0, 0, 0.35 }, C.line)
    local nsf = CreateFrame("ScrollFrame", nil, nbox, "UIPanelScrollFrameTemplate")
    nsf:SetPoint("TOPLEFT", 6, -6)
    nsf:SetPoint("BOTTOMRIGHT", -26, 6)
    local ne = CreateFrame("EditBox", nil, nsf)
    ne:SetMultiLine(true)
    ne:SetAutoFocus(false)
    ne:SetFontObject("ChatFontNormal")
    ne:SetWidth(250)
    ne:SetMaxLetters(1000)
    ne:SetScript("OnEscapePressed", ne.ClearFocus)
    ne:SetScript("OnTextChanged", function(self, user)
        local g = user and UI:Sel()
        if g then g.notes = self:GetText() end
    end)
    nsf:SetScrollChild(ne)
    nbox:EnableMouse(true)
    nbox:SetScript("OnMouseDown", function() ne:SetFocus() end)
    self.dNotes = ne

    -- Aktionen (Breite teilt LayoutDetail auf)
    local function A(text, kind, fn, tip)
        local b = T.Button(d, text, 60, 24, kind)
        b:SetScript("OnClick", fn)
        if tip then Tip(b, tip) end
        return b
    end
    self.dWho = A("/who Gilde", "normal", function()
        local g = UI:Sel()
        if not g then return end
        if g.pseudo then ns.ResolveNextPending(g.pseudo) else ns.WhoGuild(UI.selected) end
    end, "Zeigt, wie viele Mitglieder gerade online sind, und erfasst sie (max. 50).")
    self.dTell = A("Flüstern", "normal", function()
        local g = UI:Sel()
        if not g then return end
        local target = g.recruit.lastFrom or g.leader
        if not target then ns.Print("Kein Ansprechpartner bekannt.") return end
        if ChatFrameUtil and ChatFrameUtil.SendTell then
            ChatFrameUtil.SendTell(target)
        elseif ChatFrame_SendTell then
            ChatFrame_SendTell(target)
        end
    end, "Öffnet ein Flüsterfenster zum letzten Rekrutierer (sonst Gildenmeister).")
    self.dFav = A("Favorit", "quiet", function()
        local g = UI:Sel()
        if g then g.favorite = not g.favorite or nil; UI:Refresh() end
    end)
    self.dBL = A("Blacklist", "quiet", function()
        local g = UI:Sel()
        if g then g.blacklist = not g.blacklist or nil; UI:Refresh() end
    end)
    local del = A("Löschen", "quiet", function()
        local g = UI:Sel()
        if g and g.pseudo then
            ns.db.pending[g.pseudo] = nil
            UI.selected = nil
            UI:Refresh()
        elseif g then
            StaticPopup_Show("CBAS_DELETE", g.name, nil, UI.selected)
        end
    end)
    self.dDel = del
    self.actions = { self.dWho, self.dTell, self.dFav, self.dBL, del }
    self.detailWidgets = { self.dFav, self.dBL, self.dWho, self.dTell, del, le, ne }
end

-- Karteikarte an ihre Breite anpassen
function UI:LayoutDetail(dw)
    local inner = dw - 24
    local tw = math.floor((inner - 3 * 4) / 4)
    for i, b in ipairs(self.tabBtns) do
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 12 + (i - 1) * (tw + 4), -64)
        b:SetWidth(tw)
    end
    local textW = dw - 24 - 26
    self.dInfo:SetWidth(textW)
    self.dChild:SetWidth(textW)
    self.dNotes:SetWidth(inner - 34)
    local n = #self.actions
    local aw = math.floor((inner - (n - 1) * 3) / n)
    for i, b in ipairs(self.actions) do
        b:ClearAllPoints()
        b:SetPoint("BOTTOMLEFT", 12 + (i - 1) * (aw + 3), 10)
        b:SetWidth(aw)
    end
end

StaticPopupDialogs["CBAS_DELETE"] = {
    text = "Gilde <%s> aus der CBAS-Datenbank löschen?",
    button1 = YES or "Ja",
    button2 = NO or "Nein",
    OnAccept = function(self, data)
        data = data or (self and self.data)
        if data and ns.db.guilds[data] then
            ns.db.guilds[data] = nil
            UI.selected = nil
            UI:Refresh()
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

function UI:DetailText(g)
    local L = {}
    local function add(s) L[#L + 1] = s end
    local atMax, avg, active, classes = ns.Stats(g)
    local maxLvl = ns.MaxLevel()

    if ns.PerformanceScore and not g.pseudo then
        local sc, label, parts, unsure = ns.PerformanceScore(g)
        local st = ns.ScoreText(g)
        add(string.format("|cffffd100Leistung:|r %s/100 %s%s", st, label ~= "-" and ("(" .. label .. ")") or "",
            unsure and " |cff888888- noch wenig Daten|r" or ""))
        for _, p in ipairs(parts) do
            if p.v > 0 or p.max >= 15 then
                add(string.format("  |cff888888%s %d/%d:|r %s", p.name, math.floor(p.v + 0.5), p.max, p.txt))
            end
        end
        if g.progress and next(g.progress) then
            local pr = {}
            for k, p in pairs(g.progress) do pr[#pr + 1] = { txt = ns.InstanceName(k) .. " " .. p.txt, tier = ns.RAID_TIER[k] or 0 } end
            table.sort(pr, function(a, b) return a.tier > b.tier end)
            local t = {}
            for _, x in ipairs(pr) do t[#t + 1] = x.txt end
            add("  |cff888888Fortschritt (Werbung):|r " .. table.concat(t, ", "))
        end
        local tops = ns.TopPlayers(g, 5)
        if #tops > 0 then
            local t = {}
            for _, x in ipairs(tops) do
                t[#t + 1] = UI:MemberName(x.full, x.m) .. (x.m.ilvl and (" " .. x.m.ilvl) or "") .. (x.m.pvp and (" |cffcccccc" .. x.m.pvp .. "|r") or "")
            end
            add("  |cff888888Top-Spieler:|r " .. table.concat(t, ", "))
        end
        add(" ")
    end
    -- Forever: alle Gilden stehen auf deinem Server; g.realm ist nur ein interner Schluessel
    -- (frueher oft ein Nachname wie "Qt") und wird nicht angezeigt
    add("|cffaaaaaaServer:|r " .. ns.ServerName() .. "   |cffaaaaaaFraktion:|r " ..
        (g.faction == "Alliance" and "Allianz" or g.faction == "Horde" and "Horde" or "?"))
    if g.unverified then add("|cffff9900Name nur aus Chat erkannt (noch kein Mitglied gesehen)|r") end
    if g.pseudo then
        add("|cffff9900Rekrutierung erkannt, aber kein Gildenname in der Nachricht.|r")
        add("|cffff9900Klick auf \"/who Gilde\" ermittelt die Gilde von " .. g.pseudo .. " (muss online sein).|r")
        add("|cffff9900Oder fahre einmal mit der Maus über den Spieler.|r")
    end
    if g.shared and g.shared > 0 then
        add("|cff66ccffDaten auch von " .. g.shared .. " anderen Spielern erhalten (Sync).|r")
    end
    if g.inspect and g.inspect.members then
        add(string.format("|cffaaaaaaGildengröße:|r |cff40ff40%d Mitglieder|r |cff888888(echt, per Inspektion vor %s)|r",
            g.inspect.members, ns.Ago(g.inspect.t)))
        if g.inspect.points and g.inspect.points > 0 then
            add("|cffaaaaaaGilden-Erfolgspunkte:|r " .. g.inspect.points)
        end
    else
        add("|cffaaaaaaGildengröße:|r |cff888888unbekannt - ein Mitglied anvisieren (in der Nähe), dann wird sie ermittelt|r")
    end
    add(string.format("|cffaaaaaaMitglieder gesehen:|r %d  (letzte 7 Tage: %d)", g.memberCount, active))
    add(string.format("|cffaaaaaaAuf Level %d:|r %d   |cffaaaaaaØ Level:|r %.0f", maxLvl, atMax, avg))
    local xs = ns.ExtStats(g)
    local b = xs.brackets
    if b[1] + b[2] + b[3] + b[4] > 0 then
        add(string.format("|cffaaaaaaLevel:|r %d: %d · %d-%d: %d · %d-%d: %d · darunter: %d",
            maxLvl, b[1], maxLvl - 10, maxLvl - 1, b[2], maxLvl - 20, maxLvl - 11, b[3], b[4]))
    end
    if xs.ilvlN > 0 then
        add(string.format("|cffaaaaaaØ Itemlevel:|r %.0f |cff888888(%d inspiziert)|r", xs.ilvlSum / xs.ilvlN, xs.ilvlN))
    end
    local function top(tbl, n, map)
        local l = {}
        for k, v in pairs(tbl) do l[#l + 1] = { k = k, v = v } end
        table.sort(l, function(x, y) return x.v > y.v end)
        local out = {}
        for i = 1, math.min(n, #l) do out[#out + 1] = (map and map(l[i].k) or l[i].k) .. " " .. l[i].v end
        return table.concat(out, ", ")
    end
    if next(xs.roles) then
        add("|cffaaaaaaRollen (inspiziert):|r " .. top(xs.roles, 3, function(r)
            return r == "TANK" and "Tank" or r == "HEALER" and "Heiler" or r == "DAMAGER" and "DD" or r end))
    end
    if next(xs.specs) then add("|cffaaaaaaSpezialisierungen:|r " .. top(xs.specs, 6)) end
    if next(xs.races) then add("|cffaaaaaaVölker:|r " .. top(xs.races, 5)) end
    if next(xs.pvp) then add("|cffaaaaaaPvP-Titel:|r " .. top(xs.pvp, 5)) end
    local act = ns.ActivitySummary(g)
    if act then add("|cffaaaaaaOnline:|r " .. act) end
    if g.whoTime then
        add(string.format("|cffaaaaaa/who online:|r %d%s (vor %s, max. %d)", g.whoOnline or 0,
            g.whoCapped and "+" or "", ns.Ago(g.whoTime), g.whoMaxOnline or 0))
    end
    if g.finder and g.finder.members then
        add("|cffaaaaaaGildenfinder:|r " .. g.finder.members .. " aktive Mitglieder")
    end
    if g.statedSize then add("|cffaaaaaaEigene Angabe:|r " .. g.statedSize .. " Mitglieder") end
    -- Raids & Dungeons
    local il = ns.InstanceLines(g)
    if #il > 0 then
        add(" ")
        add("|cffffd100Raids & Dungeons|r")
        for _, l in ipairs(il) do add(l) end
    end

    local mz = ns.MemberZones(g)
    if #mz > 0 then
        local parts = {}
        for i = 1, math.min(5, #mz) do parts[#parts + 1] = mz[i].z .. " " .. mz[i].n end
        add("|cffaaaaaaUnterwegs in:|r " .. table.concat(parts, ", "))
    end

    -- Fuehrung & Ansprechpartner
    add(" ")
    add("|cffffd100Führung|r")
    local gm = g.leader or (g.finder and g.finder.leader)
    if gm then
        local m = g.members[gm]
        add("|cffaaaaaaGildenmeister:|r " .. UI:MemberName(gm, m) .. (m and m.seen and (" |cff888888(gesehen vor " .. ns.Ago(m.seen) .. ")|r") or ""))
    else
        add("|cffaaaaaaGildenmeister:|r |cff888888noch nicht gesehen|r")
    end
    local officers = {}
    for full, m in pairs(g.members) do
        if m.rankIndex == 1 then officers[#officers + 1] = UI:MemberName(full, m) end
    end
    table.sort(officers)
    if #officers > 0 then
        add("|cffaaaaaa" .. (g.ranks[1] or "Offiziere") .. ":|r " .. table.concat(officers, ", "))
    end
    local contacts = {}
    for full, info in pairs(g.recruit.recruiters or {}) do
        local t = type(info) == "table" and info.t or info
        local cls = type(info) == "table" and info.class or (g.members[full] and g.members[full].class)
        contacts[#contacts + 1] = { full = full, t = t or 0, class = cls }
    end
    table.sort(contacts, function(a, b) return a.t > b.t end)
    if #contacts > 0 then
        local parts = {}
        for i = 1, math.min(6, #contacts) do
            local c = contacts[i]
            parts[#parts + 1] = (c.class and ClassColor(c.class) or "|cffffffff") .. ns.SplitName(c.full) .. "|r"
        end
        add("|cffaaaaaaRekrutierer:|r " .. table.concat(parts, ", "))
    end
    local ranks = {}
    for i = 0, g.maxRankIndex do
        if g.ranks[i] then ranks[#ranks + 1] = g.ranks[i] end
    end
    if #ranks > 0 then
        add("|cffaaaaaaRänge (" .. (g.maxRankIndex + 1) .. "+):|r " .. table.concat(ranks, ", "))
    end
    local cl = {}
    for file, n in pairs(classes) do cl[#cl + 1] = { file = file, n = n } end
    table.sort(cl, function(a, b) return a.n > b.n end)
    if #cl > 0 then
        local parts = {}
        for _, c in ipairs(cl) do parts[#parts + 1] = ClassColor(c.file) .. ClassName(c.file) .. "|r " .. c.n end
        add("|cffaaaaaaKlassen:|r " .. table.concat(parts, ", "))
    end
    if atMax > 0 then
        local _, _, _, _, c60 = ns.Stats(g)
        local parts = {}
        for _, c in ipairs(UI.MyClassList()) do
            parts[#parts + 1] = ClassColor(c) .. ClassName(c) .. "|r " .. RivalColor(UI.Rivals(c60, c)) .. UI.Rivals(c60, c) .. "|r"
        end
        if #parts > 0 then add("|cffaaaaaaKonkurrenz auf " .. maxLvl .. ":|r " .. table.concat(parts, ", ") .. " |cff888888(von " .. atMax .. " bekannten " .. maxLvl .. "ern)|r") end
    end

    add(" ")
    local r = g.recruit
    if r.last then
        local active30 = ns.IsRecruiting(g)
        add(string.format("|cffaaaaaaRekrutierung:|r %s, zuletzt vor %s (%d versch. Texte, %d Posts)",
            active30 and "|cff40ff40aktiv|r" or "|cffff9900älter|r", ns.Ago(r.last), r.count or 0, r.posts or 0))
    else
        add("|cffaaaaaaRekrutierung:|r keine gesehen")
    end
    -- Lootsystem mit Hinweisen und Sicherheit
    local ll = ns.LootLines and ns.LootLines(g) or {}
    if #ll > 0 then
        add("|cffffd100Lootsystem|r")
        for _, l in ipairs(ll) do add("  " .. l) end
    else
        add("|cffffd100Lootsystem:|r |cff888888unbekannt - Hinweise kommen aus Werbung, Chat der Mitglieder und gemeinsamen Runs|r")
    end
    if g.days or g.times then
        add("|cffaaaaaaRaidzeiten:|r " .. (g.days or "") .. ((g.days and g.times) and " · " or "") .. (g.times or ""))
    end
    local tags = {}
    for t in pairs(g.tags) do tags[#tags + 1] = t end
    table.sort(tags)
    if #tags > 0 then add("|cffaaaaaaFokus:|r " .. table.concat(tags, ", ")) end
    local wanted = {}
    for w in pairs(g.wanted) do
        wanted[#wanted + 1] = ROLE_NAMES[w] or (ClassColor(w) .. ClassName(w) .. "|r")
    end
    table.sort(wanted)
    if #wanted > 0 then add("|cffaaaaaaSucht:|r " .. table.concat(wanted, ", ")) end
    if g.lang then
        add("|cffaaaaaaSprache:|r " .. (ns.LANG_NAMES[g.lang] or g.lang) ..
            (g.langTag and " |cff888888(in der Werbung angegeben)|r" or " |cff888888(aus den Texten erkannt)|r"))
    end
    if g.countries and next(g.countries) then add("|cffaaaaaaLänder:|r " .. ns.CountryList(g)) end
    if g.region then add("|cffaaaaaaRegion:|r " .. g.region) end
    if g.finder and g.finder.comment and g.finder.comment ~= "" then
        add("|cffaaaaaaGildenfinder-Text:|r " .. g.finder.comment)
    end
    if g.layerSeen and next(g.layerSeen) and ns.Layer then
        local t = {}
        for lk, ts in pairs(g.layerSeen) do
            local zone, key = lk:match("^(.-)|(.+)$")
            local n = zone and ns.Layer.Number(zone, key)
            t[#t + 1] = { txt = (n and ("#" .. n) or "?") .. " " .. (zone or ""), ts = ts }
        end
        table.sort(t, function(a, b) return a.ts > b.ts end)
        local parts = {}
        for i = 1, math.min(4, #t) do parts[#parts + 1] = t[i].txt .. " (vor " .. ns.Ago(t[i].ts) .. ")" end
        add("|cffaaaaaaPer /who gesehen auf Layer:|r " .. table.concat(parts, ", "))
    end
    add("|cffaaaaaaErstmals:|r " .. Date(g.firstSeen) .. "   |cffaaaaaaZuletzt:|r " .. Date(g.lastSeen))
    return table.concat(L, "\n")
end

function UI:MemberName(full, m)
    local name, realm = ns.SplitName(full)
    if realm and realm ~= ns.MyRealm() then name = name .. "|cff888888-" .. realm .. "|r" end
    if m and m.class then return ClassColor(m.class) .. name .. "|r" end
    return name
end

-- Mitgliederliste, gruppiert nach Rang
function UI:MembersText(g)
    local list = {}
    for full, m in pairs(g.members) do list[#list + 1] = { full = full, m = m } end
    if #list == 0 then
        return "|cff888888Noch keine Mitglieder gesehen.\n\nTipp: \"/who Gilde\" klicken oder Spieler mit der Maus berühren.|r"
    end
    table.sort(list, function(a, b)
        local ra, rb = a.m.rankIndex or 99, b.m.rankIndex or 99
        if ra ~= rb then return ra < rb end
        local la, lb = a.m.level or 0, b.m.level or 0
        if la ~= lb then return la > lb end
        return a.full < b.full
    end)
    local L = { string.format("|cffffd100%d Mitglieder gesehen|r |cff888888(Name · Level · Klasse · zuletzt gesehen · Ort)|r", #list) }
    local lastRank = -1
    local shown = 0
    for _, e in ipairs(list) do
        local m = e.m
        local ri = m.rankIndex or 99
        if ri ~= lastRank then
            lastRank = ri
            local rn
            if ri == 99 then rn = "Rang unbekannt (über /who erfasst)"
            elseif ri == 0 then rn = (g.ranks[0] or "Gildenmeister")
            else rn = g.ranks[ri] or ("Rang " .. ri) end
            L[#L + 1] = " "
            L[#L + 1] = "|cffffd100— " .. rn .. " —|r"
        end
        shown = shown + 1
        if shown > 250 then
            L[#L + 1] = "|cff888888... und " .. (#list - 250) .. " weitere (siehe Export)|r"
            break
        end
        local extra = {}
        if m.spec then extra[#extra + 1] = m.spec end
        if m.ilvl then extra[#extra + 1] = "iLvl " .. m.ilvl end
        if m.pvp then extra[#extra + 1] = m.pvp end
        L[#L + 1] = string.format("%s  %s %s%s  |cff888888vor %s%s|r",
            UI:MemberName(e.full, m),
            m.level and tostring(m.level) or "?",
            m.class and ClassName(m.class) or "",
            #extra > 0 and (" |cffcccccc(" .. table.concat(extra, ", ") .. ")|r") or "",
            ns.Ago(m.seen),
            m.zone and (" · " .. m.zone) or "")
    end
    return table.concat(L, "\n")
end

function UI:ChatText(g)
    local r = g.recruit
    if #r.msgs == 0 then return "|cff888888Noch keine Rekrutierungsnachricht dieser Gilde gesehen.|r" end
    local L = { "|cffffd100Letzte Rekrutierungsnachrichten|r" }
    for _, m in ipairs(r.msgs) do
        L[#L + 1] = " "
        L[#L + 1] = string.format("|cff888888[%s] %s%s:|r", date("%d.%m. %H:%M", m.t),
            (m.class and ClassColor(m.class) or "|cffffffff") .. ns.SplitName(m.from) .. "|r",
            m.ch and (" |cff888888(" .. m.ch .. ")|r") or "")
        L[#L + 1] = m.text
    end
    return table.concat(L, "\n")
end

function UI:UpdateDetail()
    if not self.frame then return end
    self:UpdateDetailInner()
    self:UpdateCooldowns()
end

function UI:UpdateDetailInner()
    local g = self:Sel()
    local enabled = g ~= nil
    for _, w in ipairs(self.detailWidgets) do
        if w.SetEnabled then w:SetEnabled(enabled) end
    end
    for i = 0, 5 do
        local b = self.rateBtns[i]
        b:SetEnabled(enabled)
        if g and (g.rating or 0) == i then b:LockHighlight() else b:UnlockHighlight() end
    end
    if g and g.pseudo then
        -- Platzhalter: nur /who (Gilde ermitteln), Anfluestern und Loeschen
        for _, w in ipairs({ self.dFav, self.dBL, self.dLoot, self.dNotes }) do w:SetEnabled(false) end
        for i = 0, 5 do self.rateBtns[i]:SetEnabled(false) end
    end
    local isNotes = self.tab == "notes"
    self.dScroll:SetShown(not isNotes)
    self.dNotePage:SetShown(isNotes)
    for _, b in ipairs(self.tabBtns) do
        if b.tabKey == self.tab then b:LockHighlight() else b:UnlockHighlight() end
    end
    self:PaintDetailHead(g)
    if not g then
        self.dTitle:SetText("|cff888888Gilde auswählen|r")
        self.dInfo:SetText("Wähle links eine Gilde aus.\n\nDaten werden automatisch gesammelt, wenn du\n- Spieler mit der Maus berührst oder anvisierst\n- in einer Gruppe/einem Raid bist\n- Namensplaketten siehst\n- /who benutzt (oder Who-Scan klickst)\n- Rekrutierungen im Chat (Handel, Allgemein, Suche nach Gruppe, Rufen) auftauchen")
        self.dChild:SetHeight(self.dInfo:GetStringHeight() + 10)
        if not self.dNotes:HasFocus() then self.dNotes:SetText("") end
        if not self.dLoot:HasFocus() then self.dLoot:SetText("") end
        return
    end
    local prefix = g.favorite and "|cffffd100* |r" or ""
    if g.blacklist then prefix = "|cffff4040[BL] |r" end
    if g.pseudo then
        self.dTitle:SetText("|cffaaaaaaGilde unbekannt|r")
    else
        self.dTitle:SetText(prefix .. "<" .. g.name .. ">")
    end
    local text
    if self.tab == "members" then text = self:MembersText(g)
    elseif self.tab == "chat" then text = self:ChatText(g)
    elseif self.tab == "notes" then text = ""
    else text = self:DetailText(g) end
    self.dInfo:SetText(text)
    self.tabBtns[2]:SetText("Mitglieder " .. g.memberCount)
    self.tabBtns[3]:SetText("Chat " .. #g.recruit.msgs)
    local hasNote = (g.notes or "") ~= "" or (g.lootManual or "") ~= "" or (g.rating or 0) > 0
    self.tabBtns[4]:SetText(hasNote and "Notiz |cffff40a0•|r" or "Notiz")
    self.dChild:SetHeight(self.dInfo:GetStringHeight() + 10)
    if self.lastDetailKey ~= self.selected then
        self.dScroll:SetVerticalScroll(0)
        self.dNotes:SetText(g.notes or "")
        self.dLoot:SetText(g.lootManual or "")
        self.lastDetailKey = self.selected
    else
        if not self.dNotes:HasFocus() then self.dNotes:SetText(g.notes or "") end
        if not self.dLoot:HasFocus() then self.dLoot:SetText(g.lootManual or "") end
    end
    self.dFav:SetText(g.favorite and "Kein Fav." or "Favorit")
    self.dBL:SetText(g.blacklist and "Freigeben" or "Blacklist")
end

-- Kopf der Karteikarte: Unterzeile und grosse Leistungszahl mit Balken
function UI:PaintDetailHead(g)
    local C = ns.T.C
    if not g or g.pseudo then
        self.dSub:SetText(g and ("Rekrutierer " .. ns.SplitName(g.pseudo)) or "Links eine Gilde anklicken")
        self.dScore:SetText("")
        self.dScoreLbl:Hide()
        self.dBar:Hide()
        if g then self.tabBtns[4]:SetText("Notiz") end
        return
    end
    local bits = {}
    bits[#bits + 1] = g.faction == "Alliance" and "|cff4a9effAllianz|r" or (g.faction == "Horde" and "|cffff4040Horde|r" or "Fraktion ?")
    if g.lang then bits[#bits + 1] = ns.LANG_NAMES[g.lang] or g.lang end
    local loot = ns.LootString(g)
    if loot ~= "" then bits[#bits + 1] = loot end
    if ns.IsRecruiting(g, 7) then bits[#bits + 1] = "|cff55dc78rekrutiert|r" end
    self.dSub:SetText(table.concat(bits, "  ·  "))
    local sc = (ns.PerformanceScore and ns.PerformanceScore(g)) or 0
    sc = tonumber(sc) or 0
    local col = sc >= 70 and C.ok or (sc >= 50 and C.accent or (sc >= 30 and C.warn or C.dim))
    self.dScore:SetText(sc > 0 and tostring(math.floor(sc + 0.5)) or "–")
    self.dScore:SetTextColor(col[1], col[2], col[3])
    self.dScoreLbl:Show()
    local bw = math.max(1, ((self.detailW or 300) - 28) * math.min(1, sc / 100))
    self.dBar:SetWidth(bw)
    self.dBar:SetVertexColor(col[1], col[2], col[3], 0.9)
    self.dBar:SetShown(sc > 0)
end

---------------------------------------------------------------------------
-- Liste zeichnen
---------------------------------------------------------------------------
function UI:SetOffset(o)
    local maxO = math.max(0, #self.list - (self.visRows or 16))
    o = math.max(0, math.min(maxO, o))
    self.offset = o
    self.slider:SetValue(o)
    self:UpdateRows()
end

local function Ilvl(g)
    local c = rowCache[g]
    if c and c.ilvl ~= nil and GetTime() - (c.ilvlT or 0) < 60 then return c.ilvl end
    local v = false
    if ns.ExtStats and not g.pseudo then
        local ok, xs = pcall(ns.ExtStats, g)
        if ok and xs and (xs.ilvlN or 0) > 0 then v = math.floor(xs.ilvlSum / xs.ilvlN + 0.5) end
    end
    if c then c.ilvl, c.ilvlT = v, GetTime() end
    return v
end
UI.Ilvl = Ilvl

local STRIPE = {
    bl = { 1, 0.33, 0.33, 0.9 }, fav = { 1, 0.82, 0, 0.9 }, hot = { 0.33, 0.86, 0.47, 0.9 },
    warm = { 1, 0.78, 0.22, 0.6 }, pseudo = { 0.6, 0.6, 0.6, 0.5 },
}

function UI:UpdateRows()
    local maxLvl = ns.MaxLevel()
    local vis = self.visRows or #self.rows
    local C = ns.T.C
    for i = 1, #self.rows do
        local row = self.rows[i]
        local e = i <= vis and self.list[self.offset + i]
        if e then
            local g = e.g
            row.key = e.key
            local name = g.name
            if g.blacklist then
                name = "|cff777777" .. name .. "|r"
            elseif g.favorite then
                name = "|cffffd100" .. name .. "|r"
            end
            if g.unverified then name = name .. " |cffff9900?|r" end
            if g.pseudo then name = "|cffaaaaaa" .. g.name .. "|r" end
            row.cells[CI.name]:SetText(name)
            row.cells[CI.faction]:SetText(FactionTag(g.faction))
            local lt = ns.LangTag(g)
            row.cells[CI.lang]:SetText(lt ~= "" and ("|cff99ccff" .. lt .. "|r") or "|cff555555-|r")
            if g.inspect and g.inspect.members then
                -- echte Groesse (aus Inspektion) gruen, gesehene grau
                row.cells[CI.members]:SetText("|cff40ff40" .. g.inspect.members .. "|r|cff888888/" .. g.memberCount .. "|r")
            else
                local whoTxt = g.whoMaxOnline and g.whoMaxOnline > g.memberCount and ("|cff888888/" .. g.whoMaxOnline .. "|r") or ""
                row.cells[CI.members]:SetText(g.memberCount .. whoTxt)
            end
            row.cells[CI.max]:SetText(e.atMax > 0 and ("|cffffffff" .. e.atMax .. "|r") or "|cff555555-|r")
            row.cells[CI.rivals]:SetText(UI.RivalsText(e.c60, e.atMax))
            row.cells[CI.score]:SetText(e.scoreText or "|cff555555-|r")
            if ns.IsRecruiting(g, 7) then
                row.cells[CI.recruit]:SetText("|cff40ff40" .. ns.Ago(g.recruit.last) .. "|r")
            elseif ns.IsRecruiting(g, 30) then
                row.cells[CI.recruit]:SetText("|cffffff00" .. ns.Ago(g.recruit.last) .. "|r")
            elseif g.recruit.last then
                row.cells[CI.recruit]:SetText("|cff888888" .. ns.Ago(g.recruit.last) .. "|r")
            else
                row.cells[CI.recruit]:SetText("|cff555555-|r")
            end
            row.cells[CI.wanted]:SetText((UI.WantedIcons(g)) or "|cff555555-|r")
            local loot = ns.LootString(g)
            row.cells[CI.loot]:SetText(loot ~= "" and loot or "|cff555555-|r")
            row.cells[CI.rating]:SetText((g.rating or 0) > 0 and ("|cffffd100" .. g.rating .. "/5|r") or "|cff555555-|r")
            -- Zusatzspalten nur fuellen, wenn sichtbar
            local ac = self.activeCols or {}
            if ac.days then
                local t = (g.days or "") .. ((g.days and g.times) and " " or "") .. (g.times or "")
                row.cells[CI.days]:SetText(t ~= "" and t or "|cff555555-|r")
            end
            if ac.seen then row.cells[CI.seen]:SetText(g.lastSeen and ("|cff8f949f" .. ns.Ago(g.lastSeen) .. "|r") or "|cff555555-|r") end
            if ac.ilvl then local il = Ilvl(g) row.cells[CI.ilvl]:SetText(il and tostring(il) or "|cff555555-|r") end
            -- Streifen: Blacklist rot, Favorit gold, frisch rekrutierend gruen, < 30 Tage gelb
            local st = (g.pseudo and STRIPE.pseudo) or (g.blacklist and STRIPE.bl) or (g.favorite and STRIPE.fav)
                or (ns.IsRecruiting(g, 7) and STRIPE.hot) or (ns.IsRecruiting(g, 30) and STRIPE.warm)
            if st then row.stripe:SetVertexColor(st[1], st[2], st[3], st[4]); row.stripe:Show() else row.stripe:Hide() end
            -- Leistungsbalken
            local sc = e.score or 0
            if sc > 0 and row.scoreW then
                local col = sc >= 70 and C.ok or (sc >= 50 and C.accent or (sc >= 30 and C.warn or C.dim))
                row.scoreFill:SetWidth(math.max(1, row.scoreW * math.min(1, sc / 100)))
                row.scoreFill:SetVertexColor(col[1], col[2], col[3], 0.8)
                row.scoreFill:Show(); row.scoreBg:Show()
            else
                row.scoreFill:Hide(); row.scoreBg:SetShown(row.scoreW ~= nil and not g.pseudo)
            end
            if self.selected == e.key then row.sel:Show() else row.sel:Hide() end
            row:Show()
        else
            row.key = nil
            row:Hide()
        end
    end
end

-- Normale Beschriftung der Scan-Knoepfe
---------------------------------------------------------------------------
-- "Liste scannen": angezeigte Liste von oben nach unten per /who abarbeiten (seit 2.29.0)
---------------------------------------------------------------------------
UI.LIST_FRESH = 6 * 3600   -- Gilden, die so frisch gescannt sind, werden uebersprungen

function UI:ListScanState()
    ns.db.settings.listScan = ns.db.settings.listScan or {}
    return ns.db.settings.listScan
end

local SORT_NAMES = { name = "Name", faction = "Fraktion", lang = "Sprache", members = "Größe", max = "60er", rivals = "Konkurrenz", score = "Leistung",
    recruit = "Rekrutierung", wanted = "gesuchte Klassen", loot = "Loot", rating = "Wertung", inst = "Instanz",
    days = "Raidtage", seen = "zuletzt gesehen", ilvl = "Itemlevel" }

-- Kennung der aktuellen Sortierung + Filter: aendert sie sich, beginnt der Listen-Scan wieder oben
function UI:ListScanSig()
    local function on(cb) return cb and cb:GetChecked() and "1" or "0" end
    return table.concat({ self.sortKey or "", self.sortDesc and "d" or "a", (self.search and self.search:GetText() or ""):lower(),
        on(self.cbRecruit), on(self.cbFaction), on(self.cbBlacklist), on(self.cbTop), on(self.cbMini), self.instFilter or "", self.quick or "all" }, "|")
end

function UI:ListScanOrderText()
    return "nach " .. (SORT_NAMES[self.sortKey] or self.sortKey or "?") .. (self.sortDesc and " (absteigend)" or " (aufsteigend)")
end

-- Reihenfolge einmal festhalten, damit neue Scan-Ergebnisse die Liste waehrend des Durchlaufs nicht umwerfen
function UI:ListScanOrder()
    local st = self:ListScanState()
    local sig = self:ListScanSig()
    local o = self.scanOrder
    if not o or o.sig ~= sig then
        if not self.list or #self.list == 0 then self:BuildList() end
        o = { sig = sig, keys = {} }
        for i, e in ipairs(self.list or {}) do o.keys[i] = e.key end
        self.scanOrder = o
        if st.sig ~= sig then st.sig, st.key, st.pos = sig, nil, 0 end
    end
    return o.keys
end

-- Position der zuletzt gescannten Gilde (0 = noch keine)
function UI:ListScanPos()
    local st = self:ListScanState()
    local keys = self:ListScanOrder()
    if st.key then
        for i, k in ipairs(keys) do if k == st.key then return i end end
    end
    return math.min(st.pos or 0, #keys)
end

function UI:ListScanLabel()
    local keys = self:ListScanOrder()
    if #keys == 0 then return "Liste scannen" end
    return string.format("Liste %d/%d", self:ListScanPos(), #keys)
end

function UI:ListScanStep()
    local keys = self:ListScanOrder()
    if #keys == 0 then ns.Print("Die Liste ist leer - Filter prüfen.") return end
    local st = self:ListScanState()
    local start = self:ListScanPos() + 1
    local now = time()
    for step = 0, #keys - 1 do
        local i = ((start - 1 + step) % #keys) + 1
        local key = keys[i]
        local g = ns.db.guilds[key]
        if g and not g.pseudo and now - (g.whoScanT or 0) >= UI.LIST_FRESH then
            local before = ns.lastWho
            ns.WhoGuild(key)
            if ns.lastWho ~= before then
                g.whoScanT = now
                st.key, st.pos = key, i
                -- Zeile markieren und sichtbar machen (Position in der aktuell angezeigten Liste)
                self.selected = key
                self:BuildList()
                for j, e in ipairs(self.list) do
                    if e.key == key then
                        if j <= self.offset or j > self.offset + (self.visRows or 16) then self.offset = math.max(0, j - 3) end
                        break
                    end
                end
                self:Refresh()
            end
            return
        end
    end
    ns.Print("Liste komplett: alle angezeigten Gilden wurden in den letzten 6 Std. schon gescannt.")
end

function UI:ToggleExportMenu()
    if not self.expMenu then return end
    self.expMenu:SetShown(not self.expMenu:IsShown())
    if self.scanMenu then self.scanMenu:Hide() end
end

function UI:ToggleScanMenu()
    if not self.scanMenu then return end
    self.scanMenu:SetShown(not self.scanMenu:IsShown())
    if self.scanMenu:IsShown() then self:UpdateScanLabels() end
end
function UI:HideScanMenu() if self.scanMenu then self.scanMenu:Hide() end end

function UI:UpdateScanLabels()
    if self.nextLbl and ns.SmartScanLabel then
        local ok, txt = pcall(ns.SmartScanLabel)
        self.nextLbl:SetText(ok and ("als Nächstes: " .. txt) or "")
    end
    if self.nextBtn and not self.cdActive then self.nextBtn:SetText("Weiter scannen") end
    if self.listBtn and not self.cdActive then self.listBtn:SetText(self:ListScanLabel()) end
    self.pendBtn:SetText("Rekrutierer zuordnen (" .. ns.PendingCount() .. ")")
    if ns.scanSteps then
        self.scanBtn:SetText(string.format("Level/Klasse %d/%d", ns.scanIndex or 1, #ns.scanSteps))
    end
    if ns.ZoneScanList then
        local zl = ns.ZoneScanList()
        local zi = math.min(ns.zoneIndex or 1, #zl)
        self.zoneBtn:SetText("Instanz: " .. (zl[zi] and zl[zi].key or "?") .. " (" .. zi .. "/" .. #zl .. ")")
    end
    if ns.CurrentCapital and self.capBtn then
        local z, split = ns.CurrentCapital()
        self.capBtn:SetText("Hauptstadt: " .. (z or "?") .. (split and " (Klassen)" or ""))
    end
    if ns.CurrentZone60 then
        local z, split = ns.CurrentZone60()
        self.z60Btn:SetText("60er-Gebiet: " .. (z or "?") .. (split and " (Klassen)" or ""))
    end
end

-- Knoepfe mit /who-Sperre: ausgrauen und herunterzaehlen
function UI:UpdateCooldowns()
    if not self.scanBtn then return end
    local rem = ns.WhoCooldown()
    local btns = {
        { self.nextBtn, "Weiter scannen" }, { self.listBtn, "Liste" }, { self.scanBtn, "Who" }, { self.zoneBtn, "Inst" }, { self.z60Btn, "60er" },
        { self.capBtn, "Stadt" }, { self.pendBtn, "Zuordnen" }, { self.dWho, "/who" },
    }
    if rem > 0 then
        local s = math.ceil(rem)
        for _, b in ipairs(btns) do
            b[1]:SetEnabled(false)
            b[1]:SetText(string.format("%s |cffffd100%ds|r", b[2], s))
        end
        self.cdActive = true
    elseif self.cdActive then
        self.cdActive = false
        for i = 1, #btns - 1 do btns[i][1]:SetEnabled(true) end
        self.dWho:SetText("/who Gilde")
        self.dWho:SetEnabled(self:Sel() ~= nil)
        self:UpdateScanLabels()
    end
end

function UI:Refresh()
    if not self.frame or not self.frame:IsVisible() then return end
    if ns.db and ns.db.settings then ns.db.settings.gsSort = { self.sortKey, self.sortDesc and true or false } end
    -- Klassenwahl geaendert -> Konkurrenz-Spalte braucht andere Breite
    if self.colPos and self.listW and self.colPos.rivals and self.colPos.rivals.w ~= UI.RivalsWidth() then
        self:LayoutColumns(self.listW)
    end
    self:BuildList()
    self:UpdateKPIs()
    local maxO = math.max(0, #self.list - (self.visRows or 16))
    if self.offset > maxO then self.offset = maxO end
    self.slider:SetMinMaxValues(0, maxO)
    self.slider:SetValue(self.offset)
    local C = ns.T.C
    for _, h in ipairs(self.headers) do
        local arrow = ""
        if h.col.key == self.sortKey then
            arrow = self.sortDesc and " v" or " ^"
            h.fs:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
        else
            h.fs:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        end
        h.fs:SetText(h.col.label .. arrow)
    end
    -- leere Liste: sagen, woran es liegt
    if #self.list == 0 then
        local total0 = 0
        for _ in pairs(ns.db.guilds) do total0 = total0 + 1 end
        self.empty:SetText(total0 == 0 and "Noch keine Gilden gespeichert.\n\nKlick unten auf „Weiter scannen“ – CBAS sammelt dann per /who.\nRekrutierungen im Chat landen automatisch hier."
            or "Keine Gilde passt zu Suche und Filtern.\n\nKennzahl „Alle Gilden“ anklicken oder Filter-Chips lösen.")
        self.empty:Show()
    else
        self.empty:Hide()
    end
    self:UpdateRows()
    self:UpdateDetail()
    local total = 0
    for _ in pairs(ns.db.guilds) do total = total + 1 end
    local layer = ns.Layer and (ns.Layer.cur and ("Auslesen auf Layer " .. (ns.Layer.Label(ns.Layer.cur)) .. " (" .. ns.Layer.cur.zone .. ")")
        or "Layer unbekannt - NPC anvisieren") or ""
    self.status:SetText(string.format("%d Gilden · %d rekrut. · %d angez.%s · %s\n|cff6f747fChat: %d gelesen, %d erkannt · %s|r",
        total, self.totalRecruit or 0, #self.list,
        (self.hiddenMini or 0) > 0 and (" · |cff888888" .. self.hiddenMini .. " Mini ausgebl.|r") or "", layer, ns.chatSeen or 0, ns.chatHits or 0,
        ns.Sync and ns.Sync:StatusText() or ""))
    self:UpdateScanLabels()
    self:UpdateCooldowns()
end

function UI:QueueListUpdate()
    if self.queued then return end
    self.queued = true
    ns.After("GScoutUI", 0.5, function()
        UI.queued = false
        if UI.frame and UI.frame:IsVisible() then
            UI:BuildList()
            UI:UpdateRows()
        end
    end)
end

-- Von Core/Parser aufgerufen (gedrosselt)
function ns.RefreshUI()
    if not UI.frame or not UI.frame:IsVisible() or UI.refreshQueued then return end
    UI.refreshQueued = true
    ns.After("GScoutUI", 3, function()
        UI.refreshQueued = false
        UI:Refresh()
    end)
end

function UI:Toggle()
    ns.Suite:Toggle()
end

---------------------------------------------------------------------------
-- Export
---------------------------------------------------------------------------
local function csv(v)
    v = tostring(v or "")
    v = v:gsub("[\r\n]+", " "):gsub(";", ",")
    return v
end

function UI:ShowChatLog()
    local log = ns.db.chatlog
    local lines = {
        "==== DIAGNOSE (diese Sitzung) ====",
        string.format("Chat-Ereignisse empfangen: %d | lesbar: %d | gesperrt (Secret): %d | in Instanz ignoriert: %d",
            ns.chatEvents or 0, ns.chatSeen or 0, ns.chatSecret or 0, ns.chatInInstance or 0),
        string.format("Als Rekrutierung erkannt: %d | Fehler: %d%s", ns.chatHits or 0, ns.chatErrors or 0,
            ns.lastChatError and (" (letzter: " .. ns.lastChatError .. ")") or ""),
        "Server: " .. ns.ServerName() .. " | Chat-Erkennung: " .. (ns.db.settings.chatScan and "an" or "AUS (/crap chat)"),
        "",
        "==== ERKANNTE REKRUTIERUNGEN (neueste oben) ====",
    }
    if #log == 0 then
        lines[1] = "Noch keine Rekrutierungsnachricht erkannt."
        lines[2] = ""
        lines[3] = "Das Addon liest Handel, Allgemein, Suche nach Gruppe, Sagen, Schreien und Flüstern mit"
        lines[4] = "(nicht in Instanzen). Gelesene Nachrichten in dieser Sitzung: " .. (ns.chatSeen or 0)
    end
    for _, l in ipairs(log) do
        lines[#lines + 1] = string.format("[%s] [%s] %s -> %s", date("%d.%m. %H:%M", l.t), l.ch or "?",
            ns.SplitName(l.from), l.guild and ("<" .. l.guild .. ">") or "(Gilde unbekannt)")
        lines[#lines + 1] = "    " .. l.text
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "==== NICHT als Rekrutierung erkannt (enthalten aber Gilde/guild/<...>) ===="
    lines[#lines + 1] = "Steht hier eine echte Gildenwerbung? Dann den Text an den Entwickler schicken,"
    lines[#lines + 1] = "oder mit /crap test <Text> pruefen, warum sie nicht erkannt wurde."
    for _, l in ipairs(ns.db.nearmiss or {}) do
        lines[#lines + 1] = string.format("[%s] %s: %s", date("%d.%m. %H:%M", l.t), ns.SplitName(l.from), l.text)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "==== ROH: die letzten 40 Chat-Nachrichten, die beim Addon ankamen ===="
    for _, l in ipairs(ns.rawlog or {}) do
        lines[#lines + 1] = string.format("[%s] [%s] %s: %s", date("%H:%M:%S", l.t),
            (l.ch and l.ch ~= "" and l.ch) or l.ev:gsub("CHAT_MSG_", ""), ns.SplitName(l.from), l.text)
    end
    self:ShowExport("Chat-Log - erkannte Rekrutierungen (neueste oben)", table.concat(lines, "\n"))
end

function UI:ShowExport(titleText, bodyText)
    if not self.exportFrame then
        local f = ns.T.Window("CBASExport")
        f:SetSize(700, 420)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        tinsert(UISpecialFrames, "CBASExport")
        local t = type(f.TitleText) == "table" and f.TitleText or nil
        if not t then
            t = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            t:SetPoint("TOP", 0, -5)
        end
        f.title = t
        local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 14, -32)
        sf:SetPoint("BOTTOMRIGHT", -32, 14)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject("ChatFontNormal")
        eb:SetWidth(640)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        sf:SetScrollChild(eb)
        f.eb = eb
        ns.T.MakeResizable(f, "export", 500, 260, function(_, w) eb:SetWidth(w - 60) end)
        self.exportFrame = f
    end
    local f = self.exportFrame
    if bodyText then
        f.title:SetText(titleText or "")
        f.eb:SetText(bodyText)
        f:Show()
        return
    end
    f.title:SetText("Export - Strg+A, Strg+C, dann z.B. in Excel einfügen")
    local lines = { "Gilde;Leistung;Lootsystem;LootSicherheit;Server;Fraktion;Sprache;Laender;EchteGroesse;Gesehen;AufMaxLevel;Gildenmeister;WhoOnlineMax;GildenfinderMitglieder;RekrutiertZuletzt;Posts;Loot;Raidtage;Zeiten;Fokus;Sucht;Wertung;Favorit;Blacklist;Notiz" }
    self:BuildList()
    for _, e in ipairs(self.list) do
        local g = e.g
        local tags, wanted = {}, {}
        for t in pairs(g.tags) do tags[#tags + 1] = t end
        for w in pairs(g.wanted) do wanted[#wanted + 1] = ROLE_NAMES[w] or ClassName(w) end
        table.sort(tags); table.sort(wanted)
        lines[#lines + 1] = table.concat({
            csv(g.name), (ns.PerformanceScore and ns.PerformanceScore(g)) or "",
            csv((ns.LootShort and ns.LootShort(g)) or ""), csv(select(2, ns.LootShort(g)) or ""),
            csv(ns.ServerName()), csv(g.faction), csv(g.lang), csv(ns.CountryList(g)),
            g.inspect and g.inspect.members or "", g.memberCount, e.atMax,
            csv(g.leader and ns.SplitName(g.leader) or ""), g.whoMaxOnline or "",
            g.finder and g.finder.members or "", g.recruit.last and date("%Y-%m-%d", g.recruit.last) or "",
            g.recruit.posts or 0, csv(ns.LootString(g)), csv(g.days), csv(g.times),
            csv(table.concat(tags, ",")), csv(table.concat(wanted, ",")), g.rating or 0,
            g.favorite and "x" or "", g.blacklist and "x" or "", csv(g.notes),
        }, ";")
    end
    -- Zweiter Block: alle gesehenen Spieler
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Gilde;Spieler;Level;Klasse;Rang;Spezialisierung;Itemlevel;PvPTitel;ZuletztGesehen;Ort"
    for _, e in ipairs(self.list) do
        local g = e.g
        for full, m in pairs(g.members) do
            lines[#lines + 1] = table.concat({
                csv(g.name), csv(full), m.level or "", csv(m.class and ClassName(m.class) or ""),
                csv(m.rank or ""), csv(m.spec or ""), m.ilvl or "", csv(m.pvp or ""),
                m.seen and date("%Y-%m-%d", m.seen) or "", csv(m.zone or ""),
            }, ";")
        end
    end
    f.eb:SetText(table.concat(lines, "\n"))
    f:Show()
    f.eb:SetFocus()
    f.eb:HighlightText()
end

---------------------------------------------------------------------------
-- Google-Sheets-Export (seit 2.38.0)
-- Ein Addon darf nicht ins Internet. Deshalb: Tabelle als Text mit Tabulatoren zwischen den
-- Spalten. Strg+C im Fenster, in Google Sheets Zelle A1 anklicken, Strg+V - fertig.
-- Notfall-Variante: Semikolon (dann in Sheets "Text in Spalten aufteilen").
---------------------------------------------------------------------------
-- Zelle saeubern: Farbcodes/Texturen raus, keine Trenner/Zeilenumbrueche, "|" ist in WoW-Feldern ein Steuerzeichen
local function Cell(v, sep)
    v = tostring(v == nil and "" or v)
    v = v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h(.-)|h", "%1")
    v = v:gsub("[\r\n\t]+", " "):gsub("|", "/")
    if sep == ";" then v = v:gsub(";", ",") end
    v = v:gsub("^%s+", ""):gsub("%s+$", "")
    -- fuehrendes = + - @ wuerde Sheets als Formel lesen
    if v:match("^[=+@]") or (v:match("^%-") and not v:match("^%-?%d")) then v = "'" .. v end
    return v
end
UI.SheetCell = Cell

local function Day(t) return t and date("%Y-%m-%d", t) or "" end
local function DayTime(t) return t and date("%Y-%m-%d %H:%M", t) or "" end

UI.SHEET_GUILD_COLS = {
    "Gilde", "Fraktion", "Sprache", "Leistung", "Leistung (Stufe)", "Rekrutiert", "Rekrutiert zuletzt", "Posts",
    "Sucht", "Loot", "Raidtage", "Raidzeiten", "Fokus", "Größe (echt)", "Gesehen", "Auf 60", "Eure Klassen auf 60", "Ø Itemlevel",
    "/who max online", "Gildenmeister", "Letzter Rekrutierer", "Instanzen", "Länder", "Wertung", "Favorit",
    "Blacklist", "Notiz", "Erstmals gesehen", "Zuletzt gesehen",
}

function UI.RivalsSheet(c60)
    local parts = {}
    for _, c in ipairs(UI.MyClassList()) do parts[#parts + 1] = ClassName(c) .. " " .. UI.Rivals(c60, c) end
    return table.concat(parts, ", ")
end

function UI:SheetGuildRows(sep, all)
    local rows = { UI.SHEET_GUILD_COLS }
    local list
    if all then
        list = {}
        for key, g in pairs(ns.db.guilds) do
            local rv = RowValues(g)
            list[#list + 1] = { key = key, g = g, atMax = rv.atMax, c60 = rv.c60, score = rv.score or 0 }
        end
        table.sort(list, function(a, b) return a.g.name:lower() < b.g.name:lower() end)
    else
        self:BuildList()
        list = self.list
    end
    for _, e in ipairs(list) do
        local g = e.g
        if not g.pseudo then
            local tags, wanted, inst = {}, {}, {}
            for t in pairs(g.tags or {}) do tags[#tags + 1] = t end
            for w in pairs(g.wanted or {}) do wanted[#wanted + 1] = ROLE_NAMES[w] or ClassName(w) end
            for k in pairs(g.instances or {}) do inst[#inst + 1] = ns.InstanceName(k) end
            table.sort(tags); table.sort(wanted); table.sort(inst)
            local sc, label = 0, ""
            if ns.PerformanceScore then sc, label = ns.PerformanceScore(g) end
            local il = Ilvl(g)
            rows[#rows + 1] = {
                g.name, g.faction == "Alliance" and "Allianz" or (g.faction or ""), ns.LANG_NAMES[g.lang or ""] or g.lang or "",
                tonumber(sc) and math.floor(sc + 0.5) or "", label ~= "-" and label or "",
                ns.IsRecruiting(g, 30) and "ja" or "nein", Day(g.recruit.last), g.recruit.posts or 0,
                table.concat(wanted, ", "), ns.LootString(g), g.days or "", g.times or "", table.concat(tags, ", "),
                g.inspect and g.inspect.members or "", g.memberCount or 0, e.atMax or 0, UI.RivalsSheet(e.c60), il or "",
                g.whoMaxOnline or "", g.leader and ns.SplitName(g.leader) or "",
                g.recruit.lastFrom and ns.SplitName(g.recruit.lastFrom) or "", table.concat(inst, ", "),
                ns.CountryList and ns.CountryList(g) or "", (g.rating or 0) > 0 and g.rating or "",
                g.favorite and "ja" or "", g.blacklist and "ja" or "", g.notes or "",
                Day(g.firstSeen), DayTime(g.lastSeen),
            }
        end
    end
    return rows
end

UI.SHEET_PLAYER_COLS = { "Gilde", "Spieler", "Level", "Klasse", "Rang", "Spezialisierung", "Itemlevel", "PvP-Titel", "Zuletzt gesehen", "Ort" }

function UI:SheetPlayerRows(sep, all)
    local rows = { UI.SHEET_PLAYER_COLS }
    local guilds = {}
    if all then
        for _, g in pairs(ns.db.guilds) do guilds[#guilds + 1] = g end
        table.sort(guilds, function(a, b) return a.name:lower() < b.name:lower() end)
    else
        self:BuildList()
        for _, e in ipairs(self.list) do if not e.g.pseudo then guilds[#guilds + 1] = e.g end end
    end
    for _, g in ipairs(guilds) do
        local mem = {}
        for full, m in pairs(g.members or {}) do mem[#mem + 1] = { full = full, m = m } end
        table.sort(mem, function(a, b) return (a.m.rankIndex or 99) < (b.m.rankIndex or 99) or
            ((a.m.rankIndex or 99) == (b.m.rankIndex or 99) and a.full < b.full) end)
        for _, x in ipairs(mem) do
            local m = x.m
            local rank = m.rank or (m.rankIndex and g.ranks and g.ranks[m.rankIndex]) or ""
            rows[#rows + 1] = { g.name, x.full, m.level or "", m.class and ClassName(m.class) or "", rank,
                m.spec or "", m.ilvl or "", m.pvp or "", DayTime(m.seen), m.zone or "" }
        end
    end
    return rows
end

function UI:SheetText(kind, sep, all)
    local rows = kind == "players" and self:SheetPlayerRows(sep, all) or self:SheetGuildRows(sep, all)
    local out = {}
    for i, r in ipairs(rows) do
        local cells = {}
        for j = 1, #r do cells[j] = Cell(r[j], sep) end
        out[i] = table.concat(cells, sep)
    end
    return table.concat(out, "\n"), #rows - 1
end

function UI:ShowSheetExport(kind)
    local T = ns.T
    local C = T.C
    local st = ns.db.settings
    st.sheet = st.sheet or {}
    local o = st.sheet
    if kind then o.kind = kind end
    o.kind = o.kind or "guilds"
    if o.sep ~= ";" then o.sep = "\t" end
    local f = self.sheetFrame
    if not f then
        f = T.Window("CBASSheetExport")
        f:SetSize(760, 460)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        tinsert(UISpecialFrames, "CBASSheetExport")
        f.title:SetText("Export für Google Sheets")
        -- Schritt-Anleitung als Leiste (das Wichtigste zuerst)
        local steps = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        steps:SetPoint("TOPLEFT", 16, -40)
        steps:SetPoint("RIGHT", -16, 0)
        steps:SetJustifyH("LEFT")
        steps:SetText("|cffff40a01|r  Strg+C (Text ist schon markiert)    |cffff40a02|r  Google Sheets: Zelle A1 anklicken    |cffff40a03|r  Strg+V")
        f.steps = steps
        -- Umschalter
        local function Seg(text, x, y, w, fn, tip)
            local b = T.Button(f, text, w, 22, "quiet")
            b:SetPoint("TOPLEFT", x, y)
            b:SetScript("OnClick", fn)
            if tip then Tip(b, tip) end
            return b
        end
        f.bGuild = Seg("Gilden", 16, -66, 70, function() o.kind = "guilds"; UI:ShowSheetExport() end)
        f.bPlayer = Seg("Spieler", 88, -66, 70, function() o.kind = "players"; UI:ShowSheetExport() end)
        f.bList = Seg("Angezeigte Liste", 176, -66, 130, function() o.all = nil; UI:ShowSheetExport() end,
            "Genau die Gilden, die GScout gerade zeigt – mit Suche, Filtern und Sortierung.")
        f.bAll = Seg("Alle", 308, -66, 56, function() o.all = true; UI:ShowSheetExport() end, "Alle gespeicherten Gilden, alphabetisch.")
        f.bTab = Seg("Tabulator", 382, -66, 86, function() o.sep = "\t"; UI:ShowSheetExport() end,
            "Standard: Spalten verteilen sich beim Einfügen von selbst.")
        f.bSemi = Seg("Semikolon", 470, -66, 90, function() o.sep = ";"; UI:ShowSheetExport() end,
            "Falls die Spalten nicht aufgehen: Semikolon wählen, einfügen, dann in Sheets\nDaten > Text in Spalten aufteilen > Trennzeichen: Semikolon.")
        local info = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        info:SetPoint("TOPRIGHT", -16, -71)
        info:SetJustifyH("RIGHT")
        info:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        f.info = info
        local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 14, -96)
        sf:SetPoint("BOTTOMRIGHT", -32, 18)
        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject("ChatFontNormal")
        eb:SetWidth(700)
        eb:SetScript("OnEscapePressed", function() f:Hide() end)
        -- Text ist zum Kopieren da: Tippen setzt ihn zurueck
        eb:SetScript("OnTextChanged", function(s, user) if user and f.text then s:SetText(f.text); s:HighlightText() end end)
        sf:SetScrollChild(eb)
        f.eb = eb
        T.MakeResizable(f, "sheet", 620, 300, function(_, w) eb:SetWidth(w - 60) end)
        self.sheetFrame = f
    end
    local text, n = self:SheetText(o.kind, o.sep, o.all)
    f.text = text
    f.eb:SetText(text)
    for b, on in pairs({ [f.bGuild] = o.kind == "guilds", [f.bPlayer] = o.kind == "players", [f.bList] = not o.all,
        [f.bAll] = o.all and true or false, [f.bTab] = o.sep == "\t", [f.bSemi] = o.sep == ";" }) do
        T.SetActive(b, on)
    end
    f.info:SetText(string.format("%d %s · %d Spalten", n, o.kind == "players" and "Spieler" or "Gilden",
        o.kind == "players" and #UI.SHEET_PLAYER_COLS or #UI.SHEET_GUILD_COLS))
    f:Show()
    f.eb:SetFocus()
    f.eb:HighlightText()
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
    if cmd == "" or cmd == "show" then
        UI:Toggle()
    elseif cmd == "groesse" or cmd == "größe" or cmd == "size" then
        local pct = tonumber(rest)
        ns.Suite:Create()
        if pct then
            ns.Suite:SetFrameScale(pct / 100)
            ns.Print(string.format("Fenstergröße: %d%%", math.floor(ns.Suite.frame:GetScale() * 100 + 0.5)))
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
    elseif cmd == "lage" or cmd == "home" or cmd == "start" then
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
            ns.Flip.Snipe.Toggle((arg == "an" or arg == "on") and true or ((arg == "aus" or arg == "off") and false or nil))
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
        ns.Suite:Toggle("tracker")
    elseif cmd == "gewinn" or cmd == "profit" then
        ns.Suite:Toggle("gewinn")
    elseif cmd == "wache" or cmd == "preiswache" or cmd == "snipe" then
        ns.Suite:Toggle("preiswache")
    elseif cmd == "kisten" or cmd == "kiste" or cmd == "crates" then
        ns.Suite:Toggle("kisten")
    elseif cmd == "inis" or cmd == "ini" or cmd == "reals" then
        ns.Suite:Toggle("inis")
    elseif cmd == "chars" or cmd == "restedxp" or cmd == "rested" or cmd == "erholt" then
        ns.Suite:Toggle("chars")
    elseif cmd == "mage" or cmd == "magier" then
        ns.Suite:Toggle("mage")
    elseif (cmd == "warri" or cmd == "krieger") and rest == "check" then
        local function show()
            local d = ns.Tank.Snapshot("Befehl")
            UI:ShowExport("CBAS Daten-Check – Strg+A, Strg+C, dann bei Claude einfügen", ns.Tank.DiagText(d))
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
    elseif cmd == "hud" or cmd == "overlay" then
        local h = ns.Tank.HUD.db()
        h.on = not h.on
        ns.Tank.HUD.Refresh()
        ns.Print("Tank-Overlay " .. (h.on and "an" or "aus") .. (h.on and not ns.Tank.HUD.Visible() and " (erscheint in Schutz-Skillung)" or "") .. ".")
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
        ns.Print("Befehle:")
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
    UI:Toggle()
end

-- Als Modul in der Suite anmelden (GScout zuerst, dann Einstellungen)
ns.Suite:RegisterModule({
    id = "gscout",
    name = "GScout",
    subName = "Gilden",
    create = function(p) UI:Create(p) end,
    onShow = function() UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})
