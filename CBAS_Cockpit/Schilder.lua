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
}
-- Startwerte fuer die Tuerme (Classic-Karten; werden beim ersten Sehen durch echte Werte ersetzt)
SG.SEED = {
    { m = 1411, n = "Durotar", x = 0.508, y = 0.136 },
    { m = 1420, n = "Tirisfal", x = 0.607, y = 0.588 },
    { m = 1434, n = "Schlingendorntal", x = 0.315, y = 0.291 },
}

local function DB()
    local d = ns.db.signs
    if type(d) ~= "table" then d = {}; ns.db.signs = d end
    d.own = d.own or {}      -- [npcID] = { text, name }
    d.pos = d.pos or {}      -- [name] = { m, x, y, t }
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
    local own = id and DB().own[id]
    if own then return { text = own.text, kind = "own" }, name, id end
    return SG.BUILTIN[name:lower()], name, id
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
    local zep = sign.kind == "zep"
    f.text:SetText(sign.text)
    if zep then f.text:SetTextColor(1, 0.82, 0) else f.text:SetTextColor(1, 0.45, 0.75) end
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
    for name, p in pairs(DB().pos) do
        if SG.BUILTIN[name:lower()] or SG.OwnName(name) then check(p.m, nil, p.x, p.y) end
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

-- Plaketten freundlicher NPCs in der Naehe an, beim Weggehen wieder zurueck
function SG.Tick()
    local d = DB()
    local inInst = IsInInstance and S(IsInInstance())
    local near = SG.On() and not inInst and SG.Nearest()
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
        ns.Print("Schilder: NPC anvisieren, dann /crap schild <Text> (z. B. /crap schild Reparieren)  ·  /crap schild weg  ·  /crap schild liste. Zeppelinmeister haben ihr Schild schon.")
        return
    end
    if low == "liste" then
        local n = 0
        for id, o in pairs(d.own) do n = n + 1; ns.Print(string.format("  %s (NPC %d): %s", o.name or "?", id, o.text)) end
        ns.Print(n == 0 and "Noch keine eigenen Schilder." or (n .. " eigene Schilder."))
        return
    end
    local okG, guid = pcall(UnitGUID, "target")
    local id = okG and NpcID(guid)
    local okN, name = pcall(UnitName, "target")
    name = okN and S(name)
    if not id then ns.Print("Erst einen NPC anvisieren (Spieler gehen nicht).") return end
    if low == "weg" or low == "aus" or low == "löschen" then
        d.own[id] = nil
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
    local own = 0
    for _ in pairs(DB().own) do own = own + 1 end
    return string.format("%sAn|r%s – 6 Zeppelinmeister · %d eigene Schilder|r", H.ok, H.dim, own)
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
        desc = "Über den Zeppelinmeistern steht, wohin ihr Zeppelin fliegt. Eigene Schilder: NPC anvisieren, /crap schild <Text>.",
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
    "UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ns.TimeFrame(ev, "Schilder")
ev:SetScript("OnEvent", function(_, event, unit)
    if ns.Off(event) then return end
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
