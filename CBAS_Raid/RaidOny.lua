-- CBAS Raid › Onyxia: Deep Breath auf der Minimap (seit 2.71.0, Spielerwunsch: "Ony macht einen Deep Breath
-- und der geht immer anders durch den Raum – am besten auf der Minimap mit einem Strich, Ony als Position und
-- dann ein Strich auf die gegenueberliegende Seite").
--
-- So geht's: Onyxia hat acht Deep-Breath-Zauber, einen je Richtung (N->S, S->N, O->W, W->O und die vier
-- Diagonalen). Jeder startet an einem festen Punkt am Rand der Hoehle und fliegt zum gegenueberliegenden.
-- Aus der Zauber-ID (UNIT_SPELLCAST_START) kennen wir also Start und Ziel und zeichnen:
--   * auf der Minimap: Ony-Symbol am Startpunkt, rote Bahn (Breite ~ Feuerspur) bis zur anderen Seite
--   * oben in der Mitte: "DEEP BREATH: von Norden nach Sueden" + ob DU in der Bahn stehst und wohin raus
-- Die Minimap braucht die eigene Position (UnitPosition bzw. Karte). Liefert das Spiel in der Instanz keine
-- Position (Midnight-Sperre), erscheint stattdessen ein kleiner Raum-Radar neben der Minimap (Norden oben).
-- Ist die Zauber-ID gesperrt (secret) oder unbekannt, reicht das Emote "... holt tief Luft" fuer eine Warnung
-- ohne Richtung. Unbekannte lange Boss-Zauber werden gemerkt (/crap raid ony zeigt sie), damit wir sie
-- nachtragen koennen.
-- Koordinaten: Weltkoordinaten (Norden, Westen) wie UnitPosition sie liefert; Punkte aus boss_onyxia
-- (TrinityCore/AzerothCore, MoveData). Nur anzeigen, nichts in den Chat.
-- Befehle: /crap raid ony [test [richtung] | an | aus | ton | status]
local ADDON = ...
local ns = _G.CBAS
local S = ns.S
local R = ns.Raid
if not R then return end
local O = {}
R.Ony = O

local function pk(ok, ...) if ok then return ... end end
local function P(f, ...) if f then return pk(pcall(f, ...)) end end
local function N(v) v = S(v); return type(v) == "number" and v or nil end
local function now() return GetTime and GetTime() or 0 end

O.INSTANCE = 249                     -- Onyxia's Lair
O.CENTER = { -23.62, -215.36 }       -- Mitte der Hoehle
O.POINTS = {
    N  = { 22.88, -217.15 },  S  = { -65.84, -213.81 },
    W  = { -33.56, -182.68 }, E  = { -31.50, -250.12 },
    NW = { 6.90, -180.25 },   SE = { -63.52, -240.10 },
    NE = { 10.22, -247.91 },  SW = { -58.25, -189.02 },
}
-- Zauber-ID -> { von, nach }
O.SPELLS = {
    [17086] = { "N", "S" },   [18351] = { "S", "N" },
    [18576] = { "E", "W" },   [18609] = { "W", "E" },
    [18584] = { "NW", "SE" }, [18564] = { "SE", "NW" },
    [18617] = { "NE", "SW" }, [18596] = { "SW", "NE" },
}
O.NAMES = { N = "Norden", S = "Süden", E = "Osten", W = "Westen",
    NE = "Nordosten", NW = "Nordwesten", SE = "Südosten", SW = "Südwesten" }
O.ALIAS = { n = "N", s = "S", o = "E", e = "E", w = "W", no = "NE", ne = "NE", nw = "NW",
    so = "SE", se = "SE", sw = "SW" }
O.WIDTH = 20       -- Bahnbreite in Metern (Feuerspur ~10 m links und rechts der Flugbahn)
O.SAFE = 4         -- Sicherheitsaufschlag in Metern
O.SHOW = 12        -- so lange bleibt die Anzeige (8 s Zauber + Flug)
O.EMOTES = { "deep breath", "tief luft", "atmet tief", "tiefen atem", "tief ein" }

function O.Set(k) return R.db().set[k] end
R.DEFAULTS.onyBreath = true
R.DEFAULTS.onySound = true
local function Log()
    local d = R.db()
    d.ony = d.ony or { seen = {}, unknown = {} }
    return d.ony
end
-- Protokoll je Besuch (2.74.1): Was liefert das Spiel in Onys Hort wirklich? Nach dem ersten Raid mit
-- 2.71.0 stand gar nichts im Speicher - entweder lief die Funktion noch nicht oder alles war gesperrt.
-- Zaehlt nur Zahlen und hoechstens 5 kurze Emote-Texte; nichts waechst.
function O.Diag()
    local lg = Log()
    lg.diag = lg.diag or { visits = 0, casts = 0, castSecret = 0, castIds = 0, emotes = 0, emoteSecret = 0, texts = {} }
    return lg.diag
end
function O.Note(k) local d = O.Diag(); d[k] = (d[k] or 0) + 1 end
-- Zeichenfehler merken (2.75.3): im Speicher, damit sie nach /reload in den SavedVariables lesbar sind
function O.Err(where, err)
    local msg = tostring(where) .. ": " .. tostring(err)
    O.lastErr = msg
    local ok, d = pcall(O.Diag)
    if not ok or type(d) ~= "table" then return end
    d.errs = d.errs or {}
    for _, e in ipairs(d.errs) do if e.m == msg then e.n = (e.n or 1) + 1; return end end
    table.insert(d.errs, 1, { m = msg:sub(1, 300), v = ns.VERSION, t = time(), n = 1 })
    while #d.errs > 5 do table.remove(d.errs) end
end

---------------------------------------------------------------------------
-- Wo bin ich? (Weltkoordinaten Norden/Westen) – UnitPosition, sonst ueber die Karte
---------------------------------------------------------------------------
function O.PlayerPos()
    local a, b = P(UnitPosition, "player")
    a, b = N(a), N(b)
    if a and b and (a ~= 0 or b ~= 0) then return a, b, "UnitPosition" end
    if C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition and C_Map.GetWorldPosFromMapPos then
        local m = N(P(C_Map.GetBestMapForUnit, "player"))
        local p = m and P(C_Map.GetPlayerMapPosition, m, "player")
        if p then
            local _, w = P(C_Map.GetWorldPosFromMapPos, m, p)
            if w then
                local x, y = w.x, w.y
                if w.GetXY then x, y = P(w.GetXY, w) end
                x, y = N(x), N(y)
                if x and y then return x, y, "Karte" end
            end
        end
    end
    return nil
end
function O.Facing()
    local f = N(P(GetPlayerFacing))
    return f
end
function O.InLair()
    if O.forceLair then return true end
    local name, _, _, _, _, _, _, id = P(GetInstanceInfo)
    id, name = N(id), S(name)
    if id == O.INSTANCE then return true end
    return type(name) == "string" and name:lower():find("onyxia", 1, true) ~= nil
end

---------------------------------------------------------------------------
-- Rechnen (reine Mathematik, testbar)
---------------------------------------------------------------------------
-- Abstand Punkt (px,py) zur Strecke a-b und Seite (Vorzeichen) + naechster Punkt auf der Strecke
function O.SegDist(px, py, ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    local len2 = dx * dx + dy * dy
    local t = len2 > 0 and ((px - ax) * dx + (py - ay) * dy) / len2 or 0
    t = math.max(0, math.min(1, t))
    local cx, cy = ax + t * dx, ay + t * dy
    local side = dx * (py - ay) - dy * (px - ax)
    return math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2), side, cx, cy
end
-- Richtung (dNorden, dWesten) -> Kuerzel N/NE/E/...
function O.Compass(dn, dw)
    local a = math.atan2 and math.atan2(dw, dn) or math.atan(dw, dn)   -- 0 = Norden, + = gegen den Uhrzeigersinn (Westen)
    local k = math.floor((a / (math.pi / 4)) + 0.5) % 8
    return ({ [0] = "N", "NW", "W", "SW", "S", "SE", "E", "NE" })[k]
end
-- relativ zur Blickrichtung: links/rechts/vorne/hinten
function O.Relative(dn, dw, facing)
    if not facing then return nil end
    local a = math.atan2 and math.atan2(dw, dn) or math.atan(dw, dn)
    local r = (a - facing) % (2 * math.pi)
    if r > math.pi then r = r - 2 * math.pi end
    if math.abs(r) < math.pi / 4 then return "nach vorne"
    elseif math.abs(r) > 3 * math.pi / 4 then return "nach hinten"
    elseif r > 0 then return "nach links" else return "nach rechts" end
end
-- Wohin raus? senkrecht weg von der Bahn, auf der Seite, auf der ich stehe (genau drauf: zur Raummitte hin
-- liegt die kuerzere Seite nicht fest -> die Seite, die naeher an der Mitte ist, ist sicherer vor dem Rand)
function O.Escape(px, py, ax, ay, bx, by)
    local dist, side = O.SegDist(px, py, ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    local l = math.sqrt(dx * dx + dy * dy); if l == 0 then return nil end
    local nx, ny = -dy / l, dx / l               -- Normale zur Seite mit side > 0
    local sd = side / l                          -- Abstand mit Vorzeichen
    if math.abs(sd) < 0.5 then
        -- fast genau auf der Linie: Seite Richtung Raummitte (dort ist mehr Platz)
        local _, cs = O.SegDist(O.CENTER[1], O.CENTER[2], ax, ay, bx, by)
        sd = (cs ~= 0) and cs or 1
    end
    if sd < 0 then nx, ny = -nx, -ny end
    return nx, ny, dist
end
-- Auf die Minimap: Welt-Abstand -> Bildpunkte (Norden oben; bei drehender Minimap mitgedreht)
function O.ToMap(dn, dw, ppy, facing)
    local x, y = -dw, dn                         -- Osten rechts, Norden oben
    if facing then
        local c, s = math.cos(facing), math.sin(facing)
        x, y = x * c + y * s, -x * s + y * c
    end
    return x * ppy, y * ppy
end
-- Strecke auf Kreis (Radius r um 0/0) zuschneiden; nil wenn ganz draussen
function O.Clip(x1, y1, x2, y2, r)
    local function inside(x, y) return x * x + y * y <= r * r end
    if inside(x1, y1) and inside(x2, y2) then return x1, y1, x2, y2 end
    local dx, dy = x2 - x1, y2 - y1
    local a = dx * dx + dy * dy
    if a == 0 then return nil end
    local b = 2 * (x1 * dx + y1 * dy)
    local c = x1 * x1 + y1 * y1 - r * r
    local disc = b * b - 4 * a * c
    if disc <= 0 then return nil end
    local sq = math.sqrt(disc)
    local t1, t2 = (-b - sq) / (2 * a), (-b + sq) / (2 * a)
    t1, t2 = math.max(0, t1), math.min(1, t2)
    if t1 >= t2 then return nil end
    return x1 + t1 * dx, y1 + t1 * dy, x1 + t2 * dx, y1 + t2 * dy
end

---------------------------------------------------------------------------
-- Minimap-Massstab
---------------------------------------------------------------------------
O.INDOOR = { [0] = 300, 240, 180, 120, 80, 50 }
O.OUTDOOR = { [0] = 466.667, 400, 333.333, 266.667, 200, 133.333 }
function O.MapRadiusYards()
    if C_Minimap and C_Minimap.GetViewRadius then
        local r = N(P(C_Minimap.GetViewRadius))
        if r and r > 0 then return r end
    end
    local mm = _G.Minimap
    local z = mm and N(P(mm.GetZoom, mm)) or 0
    local indoor = S(P(IsIndoors))
    local d = (indoor and O.INDOOR or O.OUTDOOR)[z] or 300
    return d / 2
end
local function Rotating()
    local v = GetCVar and S(P(GetCVar, "rotateMinimap"))
    return v == "1"
end

---------------------------------------------------------------------------
-- Anzeige
---------------------------------------------------------------------------
local function NewLine(f, r, g, b, a, layer)
    if not f.CreateLine then return nil end
    local l = f:CreateLine(nil, layer or "OVERLAY")
    if not l then return nil end
    l:SetColorTexture(r, g, b, a)
    return l
end
-- CBAS-Farben (2.75.2, Spieler: "Pfeil, Overlay und Ony-Symbol passend zum Addon-Design")
local function C(k, fb) local T = ns.T; local c = T and T.C and T.C[k]; return c or fb end
local ACC, ACCHI = C("accent", { 1, 0.25, 0.63 }), C("accentHi", { 1, 0.45, 0.74 })
local RING = "Interface\\AddOns\\CBAS\\Media\\Ring"
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local function Mask(f, tex, target)
    if not (target.AddMaskTexture and f.CreateMaskTexture) then return end
    local ok, err = pcall(function()
        local m = f:CreateMaskTexture()
        m:SetAllPoints(target)
        m:SetTexture(tex, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        target:AddMaskTexture(m)
    end)
    if not ok and O.Err then O.Err("Maske", err) end
end
-- Ony: rundes Drachen-Symbol auf dunkler Scheibe mit pinkem Ring (wie der Einhorn-Knopf)
local function OnyMarker(f, size)
    local m = CreateFrame("Frame", nil, f)
    m:SetSize(size, size)
    m:SetFrameLevel((f:GetFrameLevel() or 1) + 3)
    local disc = m:CreateTexture(nil, "BACKGROUND")
    disc:SetAllPoints()
    disc:SetColorTexture(0.047, 0.051, 0.063, 1)
    Mask(m, ROUND, disc)
    local ic = m:CreateTexture(nil, "ARTWORK")
    ic:SetPoint("TOPLEFT", 3, -3); ic:SetPoint("BOTTOMRIGHT", -3, 3)
    ic:SetTexture("Interface\\Icons\\INV_Misc_Head_Dragon_Black")
    if ic.SetTexCoord then ic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    Mask(m, ROUND, ic)
    local ring = m:CreateTexture(nil, "OVERLAY")
    ring:SetAllPoints()
    ring:SetTexture(RING)
    ring:SetVertexColor(ACC[1], ACC[2], ACC[3], 1)
    return m
end
-- Ziel: schlichter Ring mit Punkt in Akzentfarbe
local function GoalMarker(f, size)
    local m = CreateFrame("Frame", nil, f)
    m:SetSize(size, size)
    m:SetFrameLevel((f:GetFrameLevel() or 1) + 2)
    local ring = m:CreateTexture(nil, "OVERLAY")
    ring:SetAllPoints()
    ring:SetTexture(RING)
    ring:SetVertexColor(ACCHI[1], ACCHI[2], ACCHI[3], 1)
    local dot = m:CreateTexture(nil, "OVERLAY", nil, 1)
    dot:SetSize(math.max(3, math.floor(size / 3)), math.max(3, math.floor(size / 3)))
    dot:SetPoint("CENTER")
    dot:SetColorTexture(1, 1, 1, 1)
    Mask(m, ROUND, dot)
    return m
end
-- Bahn: breiter Schleier in Akzentfarbe, weisse Mittellinie, Pfeil in Hell-Pink
-- Marker sicher anlegen: klappt das runde Symbol nicht, das einfache von frueher
local function OldDot(f, size, tex)
    local t = f:CreateTexture(nil, "OVERLAY", nil, 7)
    t:SetSize(size, size)
    t:SetTexture(tex)
    return t
end
local function SafeMarkers(f, onySize, goalSize)
    local ok, m = pcall(OnyMarker, f, onySize)
    if ok and m then f.ony = m else O.Err("Ony-Symbol", m); f.ony = OldDot(f, onySize - 4, "Interface\\Icons\\INV_Misc_Head_Dragon_Black") end
    ok, m = pcall(GoalMarker, f, goalSize)
    if ok and m then f.goal = m else O.Err("Ziel-Symbol", m); f.goal = OldDot(f, goalSize, "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7") end
end
local function Lines(f)
    f.band = NewLine(f, ACC[1], ACC[2], ACC[3], 0.28, "ARTWORK")
    f.core = NewLine(f, 1, 1, 1, 0.95, "OVERLAY")
    f.ah1 = NewLine(f, ACCHI[1], ACCHI[2], ACCHI[3], 1, "OVERLAY")
    f.ah2 = NewLine(f, ACCHI[1], ACCHI[2], ACCHI[3], 1, "OVERLAY")
end

-- auf der Minimap
function O.MapFrame()
    if O.mf then return O.mf end
    local mm = _G.Minimap
    if not mm then return nil end
    local f = CreateFrame("Frame", "CBASOnyBreathMap", mm)
    f:SetAllPoints(mm)
    -- eigene, hohe Ebene (2.75.4): als normales Kind der Minimap lag der Strich je nach Ort unter Blizzards
    -- Kartenebenen (Spieler: "liegt er zu tief?") - kein Zeichenfehler gespeichert, also verdeckt
    f:SetFrameStrata("HIGH")
    f:SetFrameLevel(math.max(50, (P(mm.GetFrameLevel, mm) or 1) + 20))
    if f.SetIgnoreParentAlpha then f:SetIgnoreParentAlpha(true) end
    Lines(f)
    O.mf = f
    SafeMarkers(f, 22, 12)
    f:Hide()
    return f
end

-- Raum-Radar (falls keine eigene Position): neben der Minimap, Norden oben - dunkle Scheibe, pinker Rand
O.RADAR = 150
function O.RadarFrame()
    if O.rf then return O.rf end
    local f = CreateFrame("Frame", "CBASOnyBreathRadar", UIParent)
    f:SetSize(O.RADAR, O.RADAR)
    local mm = _G.Minimap
    if mm then f:SetPoint("TOPRIGHT", mm, "TOPLEFT", -12, 0) else f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -220, -20) end
    f:SetFrameStrata("HIGH")
    local bg = C("bg", { 0.071, 0.075, 0.090, 0.97 })
    local fill = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    fill:SetAllPoints()
    fill:SetColorTexture(bg[1], bg[2], bg[3], 0.9)
    Mask(f, ROUND, fill)
    local ring = f:CreateTexture(nil, "BORDER")
    ring:SetAllPoints()
    ring:SetTexture(RING)
    ring:SetVertexColor(ACC[1], ACC[2], ACC[3], 0.9)
    -- Fadenkreuz Nord-Sued / Ost-West, ganz dezent
    local ln = C("line", { 1, 1, 1, 0.08 })
    pcall(function()
        for _, v in ipairs({ { 0, 1 }, { 1, 0 } }) do
            local l = NewLine(f, ln[1], ln[2], ln[3], (ln[4] or 0.08) * 1.5, "BORDER")
            if l then
                l:SetStartPoint("CENTER", f, -v[1] * (O.RADAR / 2 - 10), -v[2] * (O.RADAR / 2 - 10))
                l:SetEndPoint("CENTER", f, v[1] * (O.RADAR / 2 - 10), v[2] * (O.RADAR / 2 - 10))
                l:SetThickness(1)
            end
        end
    end)
    local nl = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    nl:SetPoint("TOP", 0, 14); nl:SetText("N")
    nl:SetTextColor(ACCHI[1], ACCHI[2], ACCHI[3])
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    t:SetPoint("TOP", f, "BOTTOM", 0, -4); t:SetText("ONYXIAS HORT · NORDEN OBEN")
    Lines(f)
    O.rf = f
    SafeMarkers(f, 26, 14)
    f:Hide()
    return f
end

-- Warnung oben in der Mitte: dunkle CBAS-Karte, pinke Kante links
function O.WarnFrame()
    if O.wf then return O.wf end
    local T = ns.T
    local f = CreateFrame("Frame", "CBASOnyBreathWarn", UIParent)
    f:SetSize(560, 64)
    f:SetPoint("TOP", UIParent, "TOP", 0, -150)
    f:SetFrameStrata("HIGH")
    if T and T.Box then T.Box(f, C("bg", { 0.071, 0.075, 0.090, 0.97 }), C("line", { 1, 1, 1, 0.08 })) end
    local bar = f:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT"); bar:SetPoint("BOTTOMLEFT"); bar:SetWidth(3)
    bar:SetColorTexture(ACC[1], ACC[2], ACC[3], 1)
    f.t1 = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.t1:SetPoint("TOPLEFT", 16, -11)
    f.t1:SetPoint("RIGHT", -16, 0)
    f.t1:SetJustifyH("LEFT")
    f.t1:SetTextColor(ACCHI[1], ACCHI[2], ACCHI[3])
    f.t2 = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.t2:SetPoint("TOPLEFT", f.t1, "BOTTOMLEFT", 0, -7)
    f.t2:SetPoint("RIGHT", -16, 0)
    f.t2:SetJustifyH("LEFT")
    f:Hide()
    O.wf = f
    return f
end

local function PlaceLine(l, x1, y1, x2, y2, rel, w)
    if not l then return end
    l:ClearAllPoints()
    l:SetStartPoint("CENTER", rel, x1, y1)
    l:SetEndPoint("CENTER", rel, x2, y2)
    l:SetThickness(math.max(1, w))
    l:Show()
end

-- Pfeilspitzen der Flugrichtung (2.74.1, Spielerwunsch: "ihre Flugrichtung mit einer Linie darstellen"):
-- zwei kurze Striche am Ende der Bahn, die von der Ziel-Seite zurueck zeigen. Rueckgabe: beide Strecken.
function O.ArrowHead(x1, y1, x2, y2, len)
    local dx, dy = x2 - x1, y2 - y1
    local l = math.sqrt(dx * dx + dy * dy)
    if l < 1 then return nil end
    dx, dy = dx / l, dy / l
    len = math.min(len, l * 0.4)
    local c, s = math.cos(math.rad(150)), math.sin(math.rad(150))
    local ax, ay = (dx * c - dy * s) * len, (dx * s + dy * c) * len
    local bx, by = (dx * c + dy * s) * len, (-dx * s + dy * c) * len
    return x2, y2, x2 + ax, y2 + ay, x2 + bx, y2 + by
end
local function PlaceArrow(f, x1, y1, x2, y2, len)
    if not (f.ah1 and f.ah2) then return end
    local tx, ty, ax, ay, bx, by = O.ArrowHead(x1, y1, x2, y2, len)
    if not tx then f.ah1:Hide(); f.ah2:Hide(); return end
    PlaceLine(f.ah1, tx, ty, ax, ay, f, 3)
    PlaceLine(f.ah2, tx, ty, bx, by, f, 3)
end

-- Bahn in Weltkoordinaten (mit Test-Verschiebung)
function O.Path()
    local a = O.active
    if not a or not a.from then return nil end
    local p, q = O.POINTS[a.from], O.POINTS[a.to]
    local sx, sy = a.shift and a.shift[1] or 0, a.shift and a.shift[2] or 0
    return p[1] + sx, p[2] + sy, q[1] + sx, q[2] + sy
end

function O.Draw()
    local a = O.active
    if not a then return end
    local okW, wf = pcall(O.WarnFrame)
    if not okW then O.Err("Warnkarte", wf); wf = nil end
    local ax, ay, bx, by = O.Path()
    local px, py = O.PlayerPos()
    local mapOk = false
    if ax and px then
        local mf = O.MapFrame()
        if mf then
            local mm = _G.Minimap
            local r = (N(P(mm.GetWidth, mm)) or 140) / 2
            local ppy = r / O.MapRadiusYards()
            local fac = Rotating() and O.Facing() or nil
            local x1, y1 = O.ToMap(ax - px, ay - py, ppy, fac)
            local x2, y2 = O.ToMap(bx - px, by - py, ppy, fac)
            local c1, d1, c2, d2 = O.Clip(x1, y1, x2, y2, r)
            if c1 then
                PlaceLine(mf.band, c1, d1, c2, d2, mf, O.WIDTH * ppy)
                PlaceLine(mf.core, c1, d1, c2, d2, mf, 2)
                PlaceArrow(mf, c1, d1, c2, d2, 13)
            else
                for _, k in ipairs({ "band", "core", "ah1", "ah2" }) do if mf[k] then mf[k]:Hide() end end
            end
            mf:Show()
            local okM, eM = pcall(function()
                mf.ony:ClearAllPoints(); mf.ony:SetPoint("CENTER", mf, "CENTER", x1, y1)
                mf.ony:SetShown(x1 * x1 + y1 * y1 <= r * r)
                mf.goal:ClearAllPoints(); mf.goal:SetPoint("CENTER", mf, "CENTER", x2, y2)
                mf.goal:SetShown(x2 * x2 + y2 * y2 <= r * r)
            end)
            if not okM then O.Err("Minimap-Symbole", eM) end
            mapOk = true
        end
    end
    if O.rf then O.rf:Hide() end
    if ax and not mapOk then
        -- Raum-Radar: Raum (~90 m) auf den Kreis, Norden oben, Mitte = Hoehlenmitte
        local rf = O.RadarFrame()
        local sx, sy = a.shift and a.shift[1] or 0, a.shift and a.shift[2] or 0
        local cx, cy = O.CENTER[1] + sx, O.CENTER[2] + sy
        local ppy = (O.RADAR / 2 - 14) / 50
        local x1, y1 = O.ToMap(ax - cx, ay - cy, ppy)
        local x2, y2 = O.ToMap(bx - cx, by - cy, ppy)
        PlaceLine(rf.band, x1, y1, x2, y2, rf, O.WIDTH * ppy)
        PlaceLine(rf.core, x1, y1, x2, y2, rf, 2)
        PlaceArrow(rf, x1, y1, x2, y2, 14)
        rf:Show()
        pcall(function()
            rf.ony:ClearAllPoints(); rf.ony:SetPoint("CENTER", rf, "CENTER", x1, y1)
            rf.goal:ClearAllPoints(); rf.goal:SetPoint("CENTER", rf, "CENTER", x2, y2)
        end)
    end
    -- Text
    if not wf then return end
    local left = math.max(0, math.ceil((a.until_ or 0) - now()))
    if a.from then
        wf.t1:SetText(string.format("DEEP BREATH: %s → %s  (%d)", O.NAMES[a.from], O.NAMES[a.to], left))
    else
        wf.t1:SetText(string.format("DEEP BREATH!  (%d)", left))
    end
    local msg
    if ax and px then
        local nx, ny, dist = O.Escape(px, py, ax, ay, bx, by)
        if dist and dist < O.WIDTH / 2 + O.SAFE then
            local need = math.ceil(O.WIDTH / 2 + O.SAFE - dist)
            local rel = O.Relative(nx, ny, O.Facing())
            msg = string.format("|cffff5555DU STEHST IN DER BAHN!|r  Lauf %s%s (~%d m)",
                rel and (rel .. " / ") or "", O.NAMES[O.Compass(nx, ny)], need)
        elseif dist then
            msg = string.format("|cff55dc78Sicher|r – %d m neben der Bahn. Nicht reinlaufen!", math.floor(dist - O.WIDTH / 2))
        end
    elseif a.from then
        msg = "Ony fliegt von " .. O.NAMES[a.from] .. " nach " .. O.NAMES[a.to] .. " – raus aus der Linie, zur Seite!"
    else
        msg = "Richtung unbekannt: schau, wohin Ony zeigt, und lauf zur Seite!"
    end
    wf.t2:SetText(msg or "")
    wf:Show()
end

function O.Hide()
    O.active = nil
    if O.mf then O.mf:Hide() end
    if O.rf then O.rf:Hide() end
    if O.wf then O.wf:Hide() end
    if O.ticker then O.ticker:SetScript("OnUpdate", nil) end
end

-- Deep Breath beginnt. from = Kuerzel oder nil (unbekannt), src = woher wir es wissen
function O.Start(from, src, test)
    if not O.Set("onyBreath") and not test then return end
    local a = O.active
    -- schon mit Richtung aktiv? Emote danach aendert nichts
    if a and a.from and not from and now() < (a.until_ or 0) then return end
    local to
    if from then
        for _, v in pairs(O.SPELLS) do if v[1] == from then to = v[2] end end
    end
    O.active = { from = from, to = to, src = src, t = now(), until_ = now() + O.SHOW }
    if test then
        -- Test ausserhalb der Hoehle: Raum um mich herum legen
        local px, py = O.PlayerPos()
        if px and not O.InLair() then O.active.shift = { px - O.CENTER[1], py - O.CENTER[2] } end
    end
    if not (a and now() < (a.until_ or 0)) and O.Set("onySound") and PlaySound and SOUNDKIT then
        pcall(PlaySound, SOUNDKIT.RAID_WARNING or 8959, "Master")
    end
    if not O.ticker then
        O.ticker = CreateFrame("Frame")
        ns.TimeFrame(O.ticker, "Raid-Ony")
    end
    local acc = 1
    O.ticker:SetScript("OnUpdate", function(_, dt)
        acc = acc + (dt or 0)
        if acc < 0.05 then return end
        acc = 0
        if not O.active or now() > (O.active.until_ or 0) then O.Hide(); return end
        local ok, err = pcall(O.Draw)
        if not ok then O.Err("Zeichnen", err) end
    end)
    local ok, err = pcall(O.Draw)
    if not ok then O.Err("Zeichnen", err) end
    -- Beim Test sagen, was gezeichnet wurde (2.75.1: Spieler sah beim Test keinen Strich auf der Minimap)
    if test then
        local px, py, how = O.PlayerPos()
        if O.lastErr then ns.Print("|cffff5555Ony-Test: Fehler –|r " .. O.lastErr) end
        if not ok then
            ns.Print("|cffff5555Ony-Test: Fehler beim Zeichnen:|r " .. tostring(err))
        elseif px and O.mf and O.mf:IsShown() then
            local core = O.mf.core
            ns.Print(string.format("Ony-Test: Strich auf der Minimap (Position %.0f / %.0f über %s, Minimap %.0f m Radius%s).",
                px, py, how, O.MapRadiusYards(), core and "" or ", |cffff5555Linien nicht verfügbar|r"))
        elseif px then
            ns.Print("|cffff5555Ony-Test: Position da, aber kein Minimap-Strich|r – Minimap nicht gefunden?")
        else
            ns.Print("Ony-Test: |cffffd100deine Position ist gesperrt|r – darum Raum-Radar links neben der Minimap statt Strich darauf.")
        end
    end
end

---------------------------------------------------------------------------
-- Erkennen
---------------------------------------------------------------------------
local function BreathName(n)
    n = type(n) == "string" and n:lower() or ""
    if n:find("flam", 1, true) then return false end   -- Flammenatem (normaler Frontal-Atem) ist kein Deep Breath
    return n:find("breath", 1, true) or n:find("atem", 1, true) or n:find("odem", 1, true)
end
function O.OnCast(unit, spellID)
    unit = S(unit)
    if type(unit) ~= "string" then return end
    if not (unit:find("^boss") or unit == "target" or unit == "focus" or unit:find("target$") or unit:find("^nameplate")) then return end
    if UnitIsPlayer and S(P(UnitIsPlayer, unit)) == true then return end
    O.Note("casts")
    local id = N(spellID)
    if spellID ~= nil and not id then O.Note("castSecret") elseif id then O.Note("castIds") end
    local dir = id and O.SPELLS[id]
    if dir then
        local lg = Log()
        lg.seen[id] = (lg.seen[id] or 0) + 1
        return O.Start(dir[1], "Zauber " .. id)
    end
    -- unbekannt oder gesperrt: lange Zauber des Bosses merken, Atem-Namen trotzdem warnen
    local name, _, _, st, en, _, _, _, sid = P(UnitCastingInfo, unit)
    name, st, en, sid = S(name), N(st), N(en), N(sid) or id
    local dur = (st and en) and (en - st) / 1000 or nil
    if name and dur and dur >= 3 and unit:find("^boss") then
        local u = Log().unknown
        local key = tostring(sid or "?") .. " " .. name
        local found
        for _, e in ipairs(u) do if e.k == key then e.n = e.n + 1; found = true end end
        if not found then
            table.insert(u, 1, { k = key, id = sid, name = name, dur = dur, n = 1, t = time() })
            while #u > 20 do table.remove(u) end
        end
    end
    if name and BreathName(name) and (not dur or dur >= 3) and O.InLair() then
        O.Start(nil, "Zaubername")
    end
end
-- Forever sperrt im Kampf den Emote-Text (DBM-Raids-Vanilla macht es auf Forever genauso: "can't check message
-- itself, but it's the only event on the fight that triggers this emote"). Ein gesperrtes Boss-Emote WAEHREND des
-- Onyxia-Kampfs = Deep Breath, Richtung unbekannt. Ausserhalb des Kampfs nicht (Onyxia-Welpe als Haustier emotet auch).
function O.InFight()
    if O.fight then return true end
    return InCombatLockdown and S(InCombatLockdown()) == true or false
end
function O.SecretEmote()
    O.Note("emoteSecret")
    if O.InLair() and O.InFight() then
        O.Note("emoteBreath")
        return O.Start(nil, "Emote (Text gesperrt)")
    end
end
function O.OnEmote(msg)
    O.Note("emotes")
    local raw = msg
    msg = S(msg)
    if type(msg) ~= "string" then if raw ~= nil then O.SecretEmote() end return end
    local d = O.Diag()
    local short = msg:sub(1, 80)
    local dup
    for _, x in ipairs(d.texts) do if x == short then dup = true end end
    if not dup then table.insert(d.texts, 1, short); while #d.texts > 5 do table.remove(d.texts) end end
    local m = msg:lower()
    for _, p in ipairs(O.EMOTES) do
        if m:find(p, 1, true) then return O.Start(nil, "Emote") end
    end
end

---------------------------------------------------------------------------
-- Befehle
---------------------------------------------------------------------------
function O.Status()
    local px, py, how = O.PlayerPos()
    local lines = {}
    lines[#lines + 1] = "Ony-Atem: " .. (O.Set("onyBreath") and "|cff40ff40an|r" or "|cffff4040aus|r")
        .. ", Ton " .. (O.Set("onySound") and "an" or "aus") .. ", in Onyxias Hort: " .. (O.InLair() and "ja" or "nein")
    lines[#lines + 1] = px and string.format("Eigene Position: %.1f / %.1f (%s) – Strich auf der Minimap möglich.", px, py, how)
        or "Eigene Position: |cffffd100gesperrt|r – dann zeigt ein Raum-Radar neben der Minimap die Bahn (Norden oben)."
    lines[#lines + 1] = string.format("Minimap: %.0f m Radius, %s", O.MapRadiusYards(), Rotating() and "drehend" or "Norden oben")
    if O.lastErr then lines[#lines + 1] = "|cffff5555Letzter Zeichenfehler:|r " .. O.lastErr end
    local dg = Log().diag
    for i, e in ipairs(dg and dg.errs or {}) do
        if i > 3 then break end
        lines[#lines + 1] = string.format("  Fehler (%s, %s, ×%d): %s", tostring(e.v), date("%d.%m. %H:%M", e.t or 0), e.n or 1, e.m)
    end
    local lg = Log()
    local d = lg.diag
    if d and d.visits > 0 then
        lines[#lines + 1] = string.format("Protokoll: %d× in Onys Hort (zuletzt %s, CBAS %s), Position %s", d.visits,
            date("%d.%m. %H:%M", d.last or 0), tostring(d.ver or "?"), d.pos or "?")
        lines[#lines + 1] = string.format("  Boss-Zauber gesehen: %d (mit ID %d, ID gesperrt %d) · Emotes: %d (gesperrt %d)",
            d.casts or 0, d.castIds or 0, d.castSecret or 0, d.emotes or 0, d.emoteSecret or 0)
        lines[#lines + 1] = string.format("  Onyxia-Kämpfe: %d · Atem-Warnungen über gesperrtes Emote: %d", d.fights or 0, d.emoteBreath or 0)
        for _, t in ipairs(d.texts or {}) do lines[#lines + 1] = "  Emote: " .. t end
    else
        lines[#lines + 1] = "Protokoll: noch kein Besuch in Onys Hort mit dieser Version."
    end
    local seen = {}
    for id, n in pairs(lg.seen) do seen[#seen + 1] = id .. "×" .. n end
    if #seen > 0 then lines[#lines + 1] = "Erkannte Atem-Zauber: " .. table.concat(seen, ", ") end
    for i, e in ipairs(lg.unknown) do
        if i > 5 then break end
        lines[#lines + 1] = string.format("  unbekannter Boss-Zauber: %s (ID %s, %.1f s) ×%d", e.name, tostring(e.id or "?"), e.dur or 0, e.n)
    end
    return lines
end
function O.Slash(arg)
    local cmd, rest = (arg or ""):lower():match("^(%S*)%s*(.-)$")
    local set = R.db().set
    if cmd == "test" then
        local dir = O.ALIAS[rest] or (O.POINTS[rest:upper()] and rest:upper())
        if not dir then
            local keys = { "N", "S", "E", "W", "NE", "NW", "SE", "SW" }
            dir = keys[math.random(#keys)]
        end
        O.Start(dir, "Test", true)
        ns.Print("Ony-Test: Deep Breath von " .. O.NAMES[dir] .. ". Andere Richtung: /crap raid ony test no|sw|n …")
    elseif cmd == "an" or cmd == "aus" then
        set.onyBreath = (cmd == "an")
        ns.Print("Ony-Atem-Anzeige " .. cmd .. ".")
    elseif cmd == "ton" then
        set.onySound = not set.onySound
        ns.Print("Ony-Atem: Ton " .. (set.onySound and "an" or "aus") .. ".")
    elseif cmd == "weg" or cmd == "stop" then
        O.Hide()
    else
        for _, l in ipairs(O.Status()) do ns.Print(l) end
        ns.Print("/crap raid ony test [n|s|o|w|no|nw|so|sw] · an · aus · ton")
    end
end

---------------------------------------------------------------------------
-- Ereignisse: nur in Onyxias Hort lauschen
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ns.TimeFrame(ev, "Raid-Ony")
O.ev = ev
local LIVE = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "CHAT_MSG_RAID_BOSS_EMOTE", "CHAT_MSG_MONSTER_EMOTE",
    "ENCOUNTER_START", "ENCOUNTER_END" }
O.ENCOUNTER = 1084   -- Onyxia (Encounter-ID wie in DBM-Raids-Vanilla)
function O.Zone()
    local on = O.InLair()
    if on == O.listening then return end
    O.listening = on
    if on then
        local d = O.Diag()
        d.visits = d.visits + 1
        d.last = time()
        d.ver = ns.VERSION
        ns.After("Raid-Ony", 3, function()
            local px = O.PlayerPos()
            O.Diag().pos = px and "ja" or "gesperrt"
        end)
    end
    for _, e in ipairs(LIVE) do
        if on then pcall(ev.RegisterEvent, ev, e) else pcall(ev.UnregisterEvent, ev, e) end
    end
    if not on then O.Hide() end
end
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:SetScript("OnEvent", function(_, event, a1, a2, a3)
    if ns.Off(event) then return end
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then return O.Zone() end
    if event == "ENCOUNTER_START" or event == "ENCOUNTER_END" then
        local id, name = N(a1), S(a2)
        local ony = id == O.ENCOUNTER or (type(name) == "string" and name:lower():find("onyxia", 1, true) ~= nil)
        if ony or event == "ENCOUNTER_END" then O.fight = (event == "ENCOUNTER_START") and ony or nil end
        if ony and event == "ENCOUNTER_START" then O.Note("fights") end
        return
    end
    if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
        O.OnCast(a1, a3)
    else
        O.OnEmote(a1)
    end
end)

-- im Raid-Modul › Encounter (2.75.0; vorher Cockpit-Karte unter "Alarm")
if R.AddEncounter then
    R.AddEncounter({ raid = "Onyxias Hort", boss = "Onyxia", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_Black",
        desc = "Phase 2: Onyxia fliegt und atmet quer durch die Höhle (Deep Breath).",
        items = {
            { key = "onyBreath", name = "Deep Breath auf der Minimap",
              desc = "Ony-Symbol am Startpunkt, Feuerbahn mit Pfeil in Flugrichtung, oben die Warnung, ob du drinstehst und wohin raus." },
            { key = "onySound", name = "Ton beim Deep Breath", desc = "Raidwarnungs-Ton, sobald sie Luft holt." },
        },
        actions = {
            { label = "Test", tip = "Zeigt einen Deep Breath in zufälliger Richtung – auch außerhalb der Höhle.", fn = function() O.Slash("test") end },
        },
        status = function() return O.Status() end,
    })
end
