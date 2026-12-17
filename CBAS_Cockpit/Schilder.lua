-- CBAS Cockpit › Features › "Schilder über NPCs" (seit 2.68.0, Spielerwunsch: "bei den Zeppelinen beim
-- Abflugpunkt soll der Zielort über dem Goblin stehen").
--
-- Ein Schild = eigener Text-Frame auf UIParent, verankert ueber der Namensplakette des NPCs (nie an die
-- Plakette gehaengt, nichts an Blizzards Frames geschrieben). Plaketten sind fuer Addons nur ausserhalb von
-- Instanzen lesbar - Zeppelintuerme liegen alle draussen.
--
-- Freundliche NPCs haben meist keine Plakette (CVar nameplateShowFriendlyNPCs aus). CBAS schaltet sie
-- deshalb NUR in der Naehe eines bekannten Schild-NPCs kurz ein (ausserhalb des Kampfs) und stellt den
-- alten Wert beim Weggehen wieder her. Hat der Spieler sie selbst an, fasst CBAS nichts an.
-- Wo die NPCs stehen, lernt CBAS selbst: sobald so ein NPC einmal zu sehen ist (Plakette, Maus, Ziel),
-- merkt es sich Karte + Position. Fuer die Zeppelintuerme sind Startwerte eingetragen.
--
-- Eigene Schilder: NPC anvisieren, /crap schild <Text>  ·  /crap schild weg  ·  /crap schild liste
-- Leichtgewichtig: Naehe-Pruefung alle 3 s, nur wenn der Schalter an ist und man nicht in einer Instanz ist.
local ADDON = ...
local ns = _G.CBAS
local SG = {}
ns.Signs = SG

local S = ns.S
local NEAR, FAR = 0.035, 0.05          -- Karten-Anteil: ab hier an / ab hier wieder aus
local CVAR = "nameplateShowFriendlyNPCs"

-- Fest eingebaut: Zeppelinmeister (Name klein geschrieben). Quelle: warcraft.wiki.gg, Kategorie Zeppelin masters.
SG.BUILTIN = {
    ["frezza"]            = { text = "nach Unterstadt", sub = "Tirisfal", kind = "zep" },
    ["snurk bucksquick"]  = { text = "nach Grom'gol", sub = "Schlingendorntal", kind = "zep" },
    ["zapetta"]           = { text = "nach Orgrimmar", sub = "Durotar", kind = "zep" },
    ["hin denburg"]       = { text = "nach Grom'gol", sub = "Schlingendorntal", kind = "zep" },
    ["nez'raz"]           = { text = "nach Orgrimmar", sub = "Durotar", kind = "zep" },
    ["squibby overspeck"] = { text = "nach Unterstadt", sub = "Tirisfal", kind = "zep" },
    -- Schiff Beutebucht <-> Ratschet (Hafenmeister, Namen sind in allen Sprachen gleich)
    ["grimble"]           = { text = "nach Beutebucht", sub = "Schlingendorntal", kind = "ship" },
    ["grizzlowe"]         = { text = "nach Ratschet", sub = "Brachland", kind = "ship" },
}
-- Alle anderen Dock-NPCs (neue Forever-Routen: Zephras/Valanaar, Himmelswacht, Dalaran, Pulverzuender-Hafen,
-- Dampfdruckhafen, die Allianz-Schiffe ...) lernt CBAS aus ihrem Ankunftsruf (2.78.0, Spieler: "ins neue Gebiet
-- geflogen, da stand nichts ueber dem Kopf"). Beispiel: "The skycutter bound for Dalaran City has just arrived.
-- All aboard for Dalaran City!" -> Schild "nach Dalaran City". Gemerkt je NPC-Nummer, gilt in jeder Sprache.
-- Startwerte fuer die Tuerme (Classic-Karten; werden beim ersten Sehen durch echte Werte ersetzt)
SG.SEED = {
    { m = 1411, n = "Durotar", x = 0.508, y = 0.136 },
    { m = 1420, n = "Tirisfal", x = 0.607, y = 0.588 },
    { m = 1434, n = "Schlingendorntal", x = 0.315, y = 0.291 },
    -- 2.82.7: Schiff Beutebucht <-> Ratschet (Spieler: "in Beutebucht am Steg kein Schild, erst nach Anklicken")
    { m = 1434, n = "Schlingendorntal", x = 0.258, y = 0.731 },   -- Grizzlowe, Steg Beutebucht
    { m = 1413, n = "Brachland", x = 0.637, y = 0.386 },          -- Grimble, Steg Ratschet
}
-- Orte, in denen die Plaketten immer an sind (Ortsname reicht, keine Koordinaten noetig - Forever-Karten
-- koennen andere Nummern haben). Kleine Hafenstaedte mit festem Schild-NPC.
SG.TOWNS = { "beutebucht", "booty bay", "ratschet", "ratchet" }

local function DB()
    local d = ns.db.signs
    if type(d) ~= "table" then d = {}; ns.db.signs = d end
    d.own = d.own or {}      -- [npcID] = { text, name }
    d.pos = d.pos or {}      -- [name] = { m, x, y, t }
    d.learned = d.learned or {}   -- [npcID] = { text, name, kind, t }  (aus Ankunftsrufen)
    d.learnedN = d.learnedN or {} -- [name klein] = npcID  (falls die Plakette keine GUID liefert)
    return d
end
SG.DB = DB

function SG.On() return ns.db and ns.db.settings and ns.db.settings.npcSigns ~= false end

local function NpcID(guid)
    guid = S(guid)
    if type(guid) ~= "string" then return nil end
    local kind, id = guid:match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)")
    if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
    return tonumber(id)
end
SG.NpcID = NpcID

-- Schild fuer eine Einheit (oder nil)
function SG.For(unit)
    local okN, name = pcall(UnitName, unit)
    name = okN and S(name)
    if type(name) ~= "string" then return nil end
    local okG, guid = pcall(UnitGUID, unit)
    local id = okG and NpcID(guid)
    local d = DB()
    local own = id and d.own[id]
    if own then return { text = own.text, kind = "own" }, name, id end
    local lr = id and d.learned[id]
    if lr then return lr, name, id end
    local b = SG.BUILTIN[name:lower()]
    if b then return b, name, id end
    local lid = d.learnedN[name:lower()]
    if lid and d.learned[lid] then return d.learned[lid], name, id end
    return nil, name, id
end

---------------------------------------------------------------------------
-- Ziel aus dem Ankunftsruf lernen
---------------------------------------------------------------------------
SG.TRANSPORT = { "zeppelin", "schiff", "ship", "boat", "boot", "skycutter", "cutter", "kutter", "himmel", "sky",
    "fähre", "faehre", "ferry", "aboard", "an bord", "luftschiff", "airship" }
-- zuerst die genauen Formen (Stadt), dann "alle an Bord nach <Gebiet>"
SG.YELL = {
    "bound for ([^!%.]-) has ", "bound for ([^!%.]-) is ", "bound for ([^!%.]+)", " to ([^!%.]-) has just arrived", " to ([^!%.]-) is now boarding",
    "nach ([^!%.]-) ist", "[Zz]iel ([^!%.]-) ist", "[Rr]ichtung ([^!%.]-) ist", "nach ([^!%.]-) legt",
    "[Aa]ll aboard for ([^!%.]+)", "[Aa]lle an [Bb]ord[^!%.]-nach ([^!%.]+)", "[Aa]lle an [Bb]ord[^!%.]-[Rr]ichtung ([^!%.]+)",
}
function SG.ParseYell(text)
    text = S(text)
    if type(text) ~= "string" or #text > 200 then return nil end
    local low = text:lower()
    local hit
    for _, k in ipairs(SG.TRANSPORT) do if low:find(k, 1, true) then hit = true; break end end
    if not hit then return nil end
    for _, pat in ipairs(SG.YELL) do
        local dest = text:match(pat)
        if dest then
            dest = dest:gsub("^%s+", ""):gsub("%s+$", ""):gsub("^the ", ""):gsub("^The ", "")
            dest = dest:gsub(" has .*$", ""):gsub(" is .*$", ""):gsub(" ist .*$", ""):gsub(" legt .*$", "")
            if #dest >= 3 and #dest <= 30 then
                return dest, (low:find("zeppelin", 1, true) and "zep" or "ship")
            end
        end
    end
end

function SG.OnYell(text, sender, guid)
    local dest, kind = SG.ParseYell(text)
    if not dest then return end
    local id = NpcID(guid)
    sender = S(sender)
    if type(sender) ~= "string" then sender = nil end
    if not (id or sender) then return end
    local d = DB()
    if sender and SG.BUILTIN[sender:lower()] then return end   -- feste Einträge nicht überschreiben
    local entry = { text = "nach " .. dest, name = sender, kind = kind, t = time() }
    local key = id or ("n:" .. sender:lower())
    local old = d.learned[key]
    if old and old.text == entry.text then old.t = entry.t; return end
    d.learned[key] = entry
    if sender then d.learnedN[sender:lower()] = key end
    -- grobe Position (Ruf hoert man nur in der Naehe) - wird praezise, sobald die Plakette zu sehen ist
    if sender and not d.pos[sender] then SG.Learn(sender) end
    if not old then ns.Print(string.format("Schild gelernt: %s – %s.", sender or "Dock-NPC", entry.text)) end
    pcall(SG.Tick)
    SG.RefreshAll()
end

---------------------------------------------------------------------------
-- Anzeige an der Namensplakette
---------------------------------------------------------------------------
local labels = {}        -- [unit] = frame
SG.labels = labels
local pool = {}

local function Label()
    local f = table.remove(pool)
    if f then return f end
    f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(220, 34)
    f:SetFrameStrata("LOW")
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("BOTTOM", 0, 12)
    if t.SetShadowOffset then t:SetShadowOffset(1, -1) end
    local fnt, size = t:GetFont()
    if fnt then t:SetFont(fnt, size or 15, "OUTLINE") end
    f.text = t
    local s = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    s:SetPoint("TOP", t, "BOTTOM", 0, -1)
    if s.SetShadowOffset then s:SetShadowOffset(1, -1) end
    f.sub = s
    return f
end

function SG.Show(unit)
    if not SG.On() then return end
    local sign, name, id = SG.For(unit)
    if not sign then return end
    SG.Learn(name)
    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then return end
    local f = labels[unit] or Label()
    labels[unit] = f
    f:ClearAllPoints()
    local ok = pcall(f.SetPoint, f, "BOTTOM", plate, "TOP", 0, -4)
    if not ok then f:Hide(); SG.retry = true; return end
    f.text:SetText(sign.text)
    if sign.kind == "own" then f.text:SetTextColor(1, 0.45, 0.75) else f.text:SetTextColor(1, 0.82, 0) end
    -- Gebiet (sign.sub) bewusst nicht anzeigen: die zweite Zeile verdeckte den Namen des NPCs (Spielerwunsch 2.68.1)
    f.sub:SetText("")
    f:Show()
end

function SG.Hide(unit)
    local f = labels[unit]
    if not f then return end
    f:Hide()
    f:ClearAllPoints()
    labels[unit] = nil
    pool[#pool + 1] = f
end

function SG.RefreshAll()
    for unit in pairs(labels) do SG.Hide(unit) end
    if not SG.On() or not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
    local ok, plates = pcall(C_NamePlate.GetNamePlates)
    if not ok or type(plates) ~= "table" then return end
    for _, p in ipairs(plates) do
        local u = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit)
        if u then pcall(SG.Show, u) end
    end
end

---------------------------------------------------------------------------
-- Wo stehen die Schild-NPCs? (lernen + Naehe)
---------------------------------------------------------------------------
local function MyPos()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
    local ok, m = pcall(C_Map.GetBestMapForUnit, "player")
    m = ok and S(m)
    if not m then return nil end
    local ok2, p = pcall(C_Map.GetPlayerMapPosition, m, "player")
    if not ok2 or not p then return m end
    local x, y = p.x, p.y
    if p.GetXY then x, y = p:GetXY() end
    return m, S(x), S(y)
end
SG.MyPos = MyPos

local function MapName(m)
    local ok, info = pcall(C_Map.GetMapInfo, m)
    return ok and type(info) == "table" and S(info.name) or nil
end

function SG.Learn(name)
    if not name then return end
    local m, x, y = MyPos()
    if not (m and x and y) then return end
    DB().pos[name] = { m = m, x = math.floor(x * 1000 + 0.5) / 1000, y = math.floor(y * 1000 + 0.5) / 1000, t = time() }
end

-- Abstand zum naechsten bekannten Schild-NPC auf dieser Karte (Kartenanteil) oder nil
function SG.Nearest()
    local m, x, y = MyPos()
    if not (m and x and y) then return nil end
    local mn = MapName(m)
    local best
    local function check(pm, pn, px, py)
        if pm == m or (pn and mn and pn == mn) then
            local d = math.sqrt((px - x) ^ 2 + (py - y) ^ 2)
            if not best or d < best then best = d end
        end
    end
    local d = DB()
    for name, p in pairs(d.pos) do
        if SG.BUILTIN[name:lower()] or d.learnedN[name:lower()] or SG.OwnName(name) then check(p.m, nil, p.x, p.y) end
    end
    for _, s in ipairs(SG.SEED) do check(s.m, s.n, s.x, s.y) end
    return best
end

function SG.OwnName(name)
    for _, o in pairs(DB().own) do if o.name == name then return true end end
    return false
end

local function GetCV(k)
    if C_CVar and C_CVar.GetCVar then local ok, v = pcall(C_CVar.GetCVar, k); if ok then return S(v) end end
    if GetCVar then local ok, v = pcall(GetCVar, k); if ok then return S(v) end end
end
local function SetCV(k, v)
    if InCombatLockdown and InCombatLockdown() then return false end
    if C_CVar and C_CVar.SetCVar then return pcall(C_CVar.SetCVar, k, v) end
    if SetCVar then return pcall(SetCVar, k, v) end
    return false
end
SG.GetCV, SG.SetCV = GetCV, SetCV

-- Bin ich in einem der Hafenorte? (Unterzone, Minikarten-Text oder Zone)
function SG.InTown()
    for _, f in ipairs({ GetSubZoneText, GetMinimapZoneText, GetZoneText }) do
        if f then
            local ok, z = pcall(f)
            z = ok and S(z)
            if type(z) == "string" and z ~= "" then
                local low = z:lower()
                for _, t in ipairs(SG.TOWNS) do if low:find(t, 1, true) then return true end end
            end
        end
    end
    return false
end

-- Plaketten freundlicher NPCs in der Naehe an, beim Weggehen wieder zurueck
function SG.Tick()
    local d = DB()
    local inInst = IsInInstance and S(IsInInstance())
    local near = SG.On() and not inInst and ((SG.InTown() and 0) or SG.Nearest())
    if d.cvarOn then
        -- wir haben eingeschaltet: zuruecknehmen, wenn weit weg, Schalter aus oder in Instanz
        if not near or near > FAR then
            if SetCV(CVAR, d.cvarOld or "0") then d.cvarOn, d.cvarOld = nil, nil end
        end
        return
    end
    if near and near <= NEAR and GetCV(CVAR) == "0" then
        local old = GetCV(CVAR)
        if SetCV(CVAR, "1") then d.cvarOn, d.cvarOld = true, old end
    end
end

---------------------------------------------------------------------------
-- /crap schild
---------------------------------------------------------------------------
function SG.Slash(rest)
    rest = rest or ""
    local low = rest:lower()
    local d = DB()
    if low == "" or low == "hilfe" then
        ns.Print("Schilder: NPC anvisieren, dann /crap schild <Text> (z. B. /crap schild Reparieren)  ·  /crap schild weg  ·  /crap schild liste. Zeppelinmeister haben ihr Schild schon, andere Dock-NPCs lernt CBAS aus ihrem Ankunftsruf.")
        return
    end
    if low == "ort" or low == "check" then
        -- 2.82.8: Diagnose - welchen Ort sieht CBAS, ist das ein Hafenort, wie weit ist der naechste Schild-NPC?
        local parts = {}
        for _, f in ipairs({ GetSubZoneText, GetMinimapZoneText, GetZoneText }) do
            local ok, z = pcall(f or function() end)
            parts[#parts + 1] = tostring(ok and S(z) or "?")
        end
        local near = SG.Nearest()
        ns.Print(string.format("Schilder: Ort „%s“ · Hafenort: %s · nächster Schild-NPC: %s · Plaketten: %s%s · Version %s",
            table.concat(parts, " / "), SG.InTown() and "ja" or "nein", near and string.format("%.3f", near) or "unbekannt",
            tostring(GetCV(CVAR)), d.cvarOn and " (von CBAS an)" or "", tostring(ns.VERSION)))
        return
    end
    if low == "liste" then
        local n = 0
        for id, o in pairs(d.own) do n = n + 1; ns.Print(string.format("  %s (NPC %d): %s", o.name or "?", id, o.text)) end
        ns.Print(n == 0 and "Noch keine eigenen Schilder." or (n .. " eigene Schilder."))
        local l = 0
        for key, o in pairs(d.learned) do l = l + 1; ns.Print(string.format("  gelernt: %s (%s): %s", o.name or "?", tostring(key), o.text)) end
        if l > 0 then ns.Print(l .. " Dock-NPCs aus Ankunftsrufen gelernt.") end
        return
    end
    local okG, guid = pcall(UnitGUID, "target")
    local id = okG and NpcID(guid)
    local okN, name = pcall(UnitName, "target")
    name = okN and S(name)
    if not id then ns.Print("Erst einen NPC anvisieren (Spieler gehen nicht).") return end
    if low == "weg" or low == "aus" or low == "löschen" then
        d.own[id] = nil
        if d.learned[id] then d.learned[id] = nil; if name then d.learnedN[name:lower()] = nil end end
        ns.Print((name or "NPC") .. ": eigenes Schild entfernt.")
    else
        d.own[id] = { text = rest:sub(1, 40), name = name }
        SG.Learn(name)
        ns.Print(string.format("%s bekommt das Schild „%s“.", name or "NPC", rest:sub(1, 40)))
    end
    SG.RefreshAll()
end

function SG.StatusText()
    local H = ns.T.HEX
    if not SG.On() then return H.dim .. "Aus|r" end
    local own, lr = 0, 0
    for _ in pairs(DB().own) do own = own + 1 end
    for _ in pairs(DB().learned) do lr = lr + 1 end
    return string.format("%sAn|r%s – 8 fest · %d gelernt · %d eigene|r", H.ok, H.dim, lr, own)
end

function SG.SetEnabled(v)
    if v then ns.db.settings.npcSigns = nil else ns.db.settings.npcSigns = false end
    SG.Tick()
    SG.RefreshAll()
end

if ns.Feature then
    ns.Feature({
        id = "npcSigns", group = "Welt", new = true,
        name = "Schilder über NPCs", icon = "Interface\\Icons\\INV_Misc_Map02",
        desc = "Über Zeppelinmeistern und Dock-NPCs (Schiffe, Himmelsschiffe) steht, wohin es geht. Neue Docks lernt CBAS aus dem Ankunftsruf. Eigene Schilder: NPC anvisieren, /crap schild <Text>.",
        get = function() return SG.On() end,
        set = function(v) SG.SetEnabled(v) end,
        more = { label = "Eigene Schilder ›", fn = function() SG.Slash("liste"); SG.Slash("hilfe") end },
        status = function() return SG.StatusText() end,
    })
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_REGEN_ENABLED",
    "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
    "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_SAY" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ns.TimeFrame(ev, "Schilder")
ev:SetScript("OnEvent", function(_, event, unit, ...)
    if ns.Off(event) then return end
    if event == "CHAT_MSG_MONSTER_YELL" or event == "CHAT_MSG_MONSTER_SAY" then
        if not SG.On() then return end
        local inInst = IsInInstance and S(IsInInstance())
        if inInst then return end
        local sender = ...
        local guid = select(10, ...)   -- 12. Argument: GUID des Rufers
        pcall(SG.OnYell, unit, sender, guid)
        return
    end
    if event == "PLAYER_LOGIN" then
        -- nach Absturz/Disconnect: von uns eingeschaltete Plaketten zuruecknehmen, sobald wir weit weg sind
        if C_Timer and C_Timer.NewTicker then
            SG.ticker = C_Timer.NewTicker(3, function() pcall(SG.Tick) end)
        end
        pcall(SG.Tick)
        return
    end
    if event == "NAME_PLATE_UNIT_ADDED" then
        pcall(SG.Show, unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        SG.Hide(unit)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if SG.retry then SG.retry = false; SG.RefreshAll() end
        pcall(SG.Tick)
    elseif event == "UPDATE_MOUSEOVER_UNIT" or event == "PLAYER_TARGET_CHANGED" then
        local u = event == "UPDATE_MOUSEOVER_UNIT" and "mouseover" or "target"
        if SG.On() then
            local sign, name = SG.For(u)
            if sign then SG.Learn(name); pcall(SG.Tick) end
        end
    else
        pcall(SG.Tick)
    end
end)
