-- CBAS (Craphunts Blacklisted Addon Suite) - Fenster
-- Seit 2.64.0 hat jedes Modul sein eigenes Fenster (Lage, GScout, Geierwacht, Flipper, Mage, Warri, Jaeger,
-- PvP, Leistung, Einstellungen). Oben die Kopfzeile (Symbol, Titel, Layer, Einstellungen, Schliessen),
-- darunter die Unteransichten des Moduls als Reiter. Mehrere Fenster koennen gleichzeitig offen sein;
-- jedes merkt sich Position und Groesse. Linksklick auf den Minimap-Knopf zeigt die Modulliste.
-- Jedes Modul meldet sich mit ns.Suite:RegisterModule({ id, name, icon, desc, parent, create, onShow }) an.
local ADDON, ns = ...

local Suite = { modules = {}, panels = {}, tabs = {}, win = {}, windows = {} }
ns.Suite = Suite

local WIDTH, HEIGHT = 860, 545   -- Inhaltsbereich je Modul (Module bauen ab y = -30)
local SIDE = 176                 -- Breite der Kategorie-Leiste in den Einstellungen (NavItem)
local HEAD = 46                  -- Hoehe der Kopfzeile
local TABH = 28                  -- Hoehe der Reiterzeile (nur bei Modulen mit Unteransichten)
local unpack = unpack or table.unpack
Suite.SIDE, Suite.HEAD = SIDE, HEAD
local MIN_SCALE, MAX_SCALE = 0.6, 2.0

-- Oberkante des Inhaltsbereichs: sein oberer Streifen (30 px) liegt unter Kopf/Reitern
local function PTop(W) return (W.hasTabs and (HEAD + TABH) or HEAD) - 28 end
function Suite:MinSize(W)
    W = W or self.active
    return WIDTH, (W and PTop(W) or 18) + HEIGHT
end
Suite.MINW, Suite.MINH = WIDTH, 18 + HEIGHT

-- Fenster, zu dem eine Ansicht / ein Rahmen gehoert
local function RootOf(id)
    local m = Suite.byId and Suite.byId[id]
    local n = 0
    while m and m.parent and Suite.byId[m.parent] and n < 5 do m = Suite.byId[m.parent]; n = n + 1 end
    return m and m.id or id
end
Suite.RootOf = RootOf
local function WinOf(x)
    if type(x) == "table" and x.frame then return x end
    if type(x) == "string" then return Suite.win[RootOf(x)] end
    return Suite.active
end

local function Cfg() return ns.db and ns.db.settings end

---------------------------------------------------------------------------
-- Verschieben, Position, Groesse, Zoom (je Fenster; Zoom gilt fuer alle)
---------------------------------------------------------------------------
-- Ziehen an einer Flaeche bewegt ihr Fenster
function Suite:MakeDraggable(region, frame)
    region:EnableMouse(true)
    region:RegisterForDrag("LeftButton")
    region:SetScript("OnDragStart", function()
        local f = frame or rawget(region, "cbasWinFrame")
        if f then f:StartMoving() end
    end)
    region:SetScript("OnDragStop", function()
        local f = frame or rawget(region, "cbasWinFrame")
        if not f then return end
        f:StopMovingOrSizing()
        Suite:SavePosition(rawget(f, "cbasW"))
    end)
end

function Suite:SavePosition(W)
    W = WinOf(W)
    local c = Cfg()
    if not (c and W) then return end
    local point, _, relPoint, x, y = W.frame:GetPoint(1)
    c.winPos = c.winPos or {}
    if point then c.winPos[W.root] = { point, relPoint, x, y } end
end

function Suite:RestorePosition(W)
    W = WinOf(W)
    if not W then return end
    local f = W.frame
    f:ClearAllPoints()
    local c = Cfg()
    local p = c and c.winPos and c.winPos[W.root]
    if p and p[1] then
        f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        -- leicht versetzt, damit neue Fenster nicht genau uebereinander liegen
        local k = (W.index or 1) - 1
        f:SetPoint("CENTER", UIParent, "CENTER", (k % 5) * 28 - 56, -(k % 5) * 24 + 48)
    end
end

function Suite:ResetPosition()
    local c = Cfg()
    if c then c.winPos, c.winSize, c.frameScale, c.framePos, c.frameSize = nil, nil, nil, nil, nil end
    for _, W in ipairs(self.windows) do
        W.frame:SetScale(1)
        self:SetFrameSize(nil, nil, true, W)
        self:RestorePosition(W)
    end
    self:Layout(true)
    ns.Print("Position und Größe aller Fenster zurückgesetzt.")
end

-- Zoom (Schrift, Knoepfe): gilt fuer alle Fenster, linke obere Ecke bleibt jeweils stehen
function Suite:SetFrameScale(scale)
    scale = math.max(MIN_SCALE, math.min(MAX_SCALE, scale))
    for _, W in ipairs(self.windows) do
        local f = W.frame
        local left, top = f:GetLeft(), f:GetTop()
        local oldEff = f:GetEffectiveScale()
        f:SetScale(scale)
        if left and top and oldEff then
            local newEff = f:GetEffectiveScale()
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * oldEff / newEff, top * oldEff / newEff)
            self:SavePosition(W)
        end
    end
    local c = Cfg()
    if c then c.frameScale = scale end
    if self.OnScaleChanged then self:OnScaleChanged(scale) end
end

function Suite:MaxSize(W)
    W = WinOf(W)
    local sw = (UIParent and UIParent:GetWidth()) or 1920
    local sh = (UIParent and UIParent:GetHeight()) or 1080
    local sc = (W and W.frame:GetScale()) or 1
    if sc <= 0 then sc = 1 end
    local mw, mh = self:MinSize(W)
    return math.max(mw, math.floor(sw / sc - 20)), math.max(mh, math.floor(sh / sc - 20))
end

-- nutzbare Groesse des Inhaltsbereichs eines Fensters (ab Oberkante des Bereichs)
function Suite:ContentSize(W)
    W = WinOf(W)
    if not W then return WIDTH, HEIGHT end
    local f = W.frame
    local mw, mh = self:MinSize(W)
    local fw = rawget(f, "_cbasW") or mw
    local fh = rawget(f, "_cbasH") or mh
    return math.max(WIDTH, fw), math.max(HEIGHT, fh - PTop(W))
end

function Suite:SetFrameSize(w, h, quiet, W)
    W = WinOf(W)
    if not W then return end
    local f = W.frame
    local minw, minh = self:MinSize(W)
    local mw, mh = self:MaxSize(W)
    w = math.floor(math.max(minw, math.min(mw, w or minw)) + 0.5)
    h = math.floor(math.max(minh, math.min(mh, h or minh)) + 0.5)
    rawset(f, "_cbasW", w)
    rawset(f, "_cbasH", h)
    f:SetSize(w, h)
    local c = Cfg()
    if c then
        c.winSize = c.winSize or {}
        if w == minw and h == minh then c.winSize[W.root] = nil else c.winSize[W.root] = { w, h } end
    end
    if not quiet then self:QueueLayout() end
end

-- alle 50 ms hoechstens einmal neu anordnen (auch waehrend des Ziehens)
function Suite:QueueLayout()
    if self.layoutQueued then return end
    self.layoutQueued = true
    local function go() Suite.layoutQueued = false; pcall(Suite.Layout, Suite) end
    if C_Timer and C_Timer.After then ns.After("Suite", 0.05, go) else go() end
end

-- Ansicht eines Fensters an seine Groesse anpassen (ohne W: alle offenen Fenster)
function Suite:Layout(force, W)
    if not W then
        for _, w in ipairs(self.windows) do if w.frame:IsShown() then self:Layout(force, w) end end
        return
    end
    local w, h = self:ContentSize(W)
    local id = W.current
    local p = id and self.panels[id]
    local mod = self.byId and self.byId[id]
    if p and mod and (force or rawget(p, "_lw") ~= w or rawget(p, "_lh") ~= h) then
        rawset(p, "_lw", w)
        rawset(p, "_lh", h)
        if mod.onResize then
            local ok, err = pcall(mod.onResize, p, w, h)
            if not ok and ns.debug then ns.Print("Layout " .. tostring(id) .. ": " .. tostring(err)) end
        else
            -- feste Kompositionen (Dashboards, eine Zeile je Ausruestungsplatz): auf den Platz zoomen, mittig
            self:FitPanel(p, w, h, W)
        end
    end
    if W == self.active and self.OnSizeChanged then pcall(self.OnSizeChanged, self, w, h) end
end

Suite.FIT_MAX = 1.6
function Suite:FitPanel(p, w, h, W)
    W = W or WinOf(rawget(p, "cbasRoot"))
    if not W then return end
    local k = math.min(w / WIDTH, h / HEIGHT, self.FIT_MAX)
    if k < 1 then k = 1 end
    local x = math.floor((w - WIDTH * k) / 2)
    p:ClearAllPoints()
    p:SetScale(k)
    p:SetSize(WIDTH, HEIGHT)
    p:SetPoint("TOPLEFT", W.frame, "TOPLEFT", x / k, -PTop(W) / k)
    rawset(p, "_fit", k)
end

function Suite:CreateResizeGrip(W)
    local f = W.frame
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(18, 18)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel((f:GetFrameLevel() or 1) + 30)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_TOPLEFT")
        GameTooltip:SetText("Ziehen: Fenster breiter/höher – Listen und Bereiche wachsen mit", 1, 1, 1, 1, true)
        GameTooltip:AddLine("Umschalt+Ziehen: alles zoomen (Schrift, Knöpfe, alle Fenster)", 0.7, 0.7, 0.7, true)
        GameTooltip:AddLine("Rechtsklick: Standardgröße", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", GameTooltip_Hide)
    grip:RegisterForClicks("RightButtonUp")
    grip:SetScript("OnClick", function() Suite:SetFrameSize(nil, nil, false, W) end)
    grip:SetScript("OnMouseDown", function(b, button)
        if button ~= "LeftButton" then return end
        local cx, cy = GetCursorPosition()
        local zoom = IsShiftKeyDown and IsShiftKeyDown()
        b.drag = {
            cx = cx, cy = cy, scale = f:GetScale(), zoom = zoom, eff = f:GetEffectiveScale(),
            w = f:GetWidth(), h = f:GetHeight(),
        }
        b:SetScript("OnUpdate", function(self)
            local d = self.drag
            if not d then return end
            local x, y = GetCursorPosition()
            if d.zoom then
                local fw = (d.w * d.eff + (x - d.cx)) / (d.w * d.eff)
                local fh = (d.h * d.eff + (d.cy - y)) / (d.h * d.eff)
                local ns2 = d.scale * (fw + fh) / 2
                if math.abs(ns2 - f:GetScale()) > 0.005 then Suite:SetFrameScale(ns2) end
            else
                -- linke obere Ecke bleibt stehen, rechts/unten waechst das Fenster
                local nw = d.w + (x - d.cx) / d.eff
                local nh = d.h + (d.cy - y) / d.eff
                if math.abs(nw - f:GetWidth()) >= 1 or math.abs(nh - f:GetHeight()) >= 1 then
                    if not d.anchored then
                        d.anchored = true
                        local left, top = f:GetLeft(), f:GetTop()
                        if left and top then
                            f:ClearAllPoints()
                            f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
                        end
                    end
                    Suite:SetFrameSize(nw, nh, false, W)
                end
            end
        end)
    end)
    grip:SetScript("OnMouseUp", function(b)
        b.drag = nil
        b:SetScript("OnUpdate", nil)
        Suite:SavePosition(W)
        Suite:Layout(false, W)
    end)
    W.grip = grip
    self.grip = self.grip or grip
end

-- hoechste Frame-Ebene unterhalb von f (damit Reiter sicher oben liegen)
function Suite:HighestLevel(f)
    local max = f:GetFrameLevel() or 1
    local function walk(fr, depth)
        if depth > 6 or not fr.GetChildren then return end
        for _, c in ipairs({ fr:GetChildren() }) do
            local lv = c.GetFrameLevel and c:GetFrameLevel()
            if type(lv) == "number" and lv > max then max = lv end
            walk(c, depth + 1)
        end
    end
    walk(f, 0)
    return max
end

function Suite:RegisterModule(mod)
    self.modules[#self.modules + 1] = mod
end

-- Titelzeilen der Ansichten (Module koennen eigene mitbringen: mod.desc)
local DESC = {
    home = "Was gerade zählt – je nachdem, wo du bist",
    gscout = "Gilden-Datenbank: finden, vergleichen, notieren",
    gildenlos = "Alle Spieler: Gilde, Gilden-Historie, Land, Wertung, Blacklist",
    geier = "Loot-Kontrolle: passt der Bedarf-Wurf zur Spec?",
    cihi = "Darf ich Bedarf würfeln? Ehrliche Antwort mit Begründung",
    flipper = "Auktionshaus: kaufen, lagern, verkaufen",
    settings = "Allgemeines, BG-Alarm, Chat, Layer und Daten",
}
local ICONS = {
    home = "Interface\\Icons\\INV_Misc_Spyglass_02",
    gscout = "Interface\\Icons\\INV_Misc_Book_09",
    geier = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
    flipper = "Interface\\Icons\\INV_Misc_Coin_01",
    settings = "Interface\\Icons\\INV_Misc_Gear_01",
}

---------------------------------------------------------------------------
-- Seitenleiste

---------------------------------------------------------------------------
-- Listen-Eintraege (Einstellungen-Kategorien, Modulliste)
---------------------------------------------------------------------------
local function NavPaint(b)
    local T = ns.T
    local on = b.active
    local hover = b.hover
    b.bar:SetShown(on and true or false)
    b.bg:SetVertexColor(1, 1, 1, on and 0.06 or (hover and 0.035 or 0))
    local c = (on or hover) and T.C.text or T.C.dim
    b.label:SetTextColor(c[1], c[2], c[3])
    if b.icon then b.icon:SetDesaturated(not on and not hover); b.icon:SetAlpha(on and 1 or 0.75) end
end

local function NavItem(parent, text, icon, sub)
    local T = ns.T
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(SIDE - 16, sub and 24 or 30)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(T.WHITE)
    bg:SetAllPoints()
    b.bg = bg
    local bar = b:CreateTexture(nil, "ARTWORK")
    bar:SetTexture(T.WHITE)
    bar:SetVertexColor(T.C.accent[1], T.C.accent[2], T.C.accent[3], 1)
    bar:SetWidth(3)
    bar:SetPoint("TOPLEFT", 0, sub and -4 or 0)
    bar:SetPoint("BOTTOMLEFT", 0, sub and 4 or 0)
    b.bar = bar
    local x = 12
    if icon then
        local ic = b:CreateTexture(nil, "ARTWORK")
        ic:SetSize(18, 18)
        ic:SetPoint("LEFT", 12, 0)
        ic:SetTexture(icon)
        ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.icon = ic
        x = 40
    elseif sub then
        local dot = b:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(T.WHITE)
        dot:SetSize(4, 4)
        dot:SetPoint("LEFT", 22, 0)
        dot:SetVertexColor(1, 1, 1, 0.25)
        b.dot = dot
        x = 40
    end
    local fs = b:CreateFontString(nil, "OVERLAY", sub and "GameFontHighlightSmall" or "GameFontHighlight")
    fs:SetPoint("LEFT", x, 0)
    fs:SetPoint("RIGHT", -8, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    fs:SetText(text)
    b.label = fs
    b.SetText = function(s, t) s.label:SetText(t) end
    b.GetText = function(s) return s.label:GetText() end
    b:SetScript("OnEnter", function(s) s.hover = true; NavPaint(s) end)
    b:SetScript("OnLeave", function(s) s.hover = false; NavPaint(s) end)
    b.LockHighlight = function(s) s.active = true; NavPaint(s) end
    b.UnlockHighlight = function(s) s.active = false; NavPaint(s) end
    NavPaint(b)
    return b
end

Suite.NavItem = NavItem

---------------------------------------------------------------------------
-- Reiter (Unteransichten) oben im Fenster
---------------------------------------------------------------------------
local function TabPaint(b)
    local T = ns.T
    local on, hover = b.active, b.hover
    b.line:SetShown(on and true or false)
    b.bg:SetVertexColor(1, 1, 1, on and 0.07 or (hover and 0.04 or 0))
    local c = (on or hover) and T.C.text or T.C.dim
    b.label:SetTextColor(c[1], c[2], c[3])
end
local function TabButton(parent, text)
    local T = ns.T
    local b = CreateFrame("Button", nil, parent)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(T.WHITE)
    bg:SetAllPoints()
    b.bg = bg
    local line = b:CreateTexture(nil, "ARTWORK")
    line:SetTexture(T.WHITE)
    line:SetVertexColor(T.C.accent[1], T.C.accent[2], T.C.accent[3], 1)
    line:SetHeight(2)
    line:SetPoint("BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", 0, 0)
    b.line = line
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", 0, 1)
    fs:SetText(text)
    b.label = fs
    local tw = fs.GetStringWidth and fs:GetStringWidth() or 0
    if type(tw) ~= "number" or tw <= 0 then tw = #text * 6 end
    b:SetSize(math.max(64, math.floor(tw + 24)), TABH - 2)
    b.SetText = function(s, t) s.label:SetText(t) end
    b.GetText = function(s) return s.label:GetText() end
    b:SetScript("OnEnter", function(s) s.hover = true; TabPaint(s) end)
    b:SetScript("OnLeave", function(s) s.hover = false; TabPaint(s) end)
    b.LockHighlight = function(s) s.active = true; TabPaint(s) end
    b.UnlockHighlight = function(s) s.active = false; TabPaint(s) end
    TabPaint(b)
    return b
end

---------------------------------------------------------------------------
-- Kopfzeile eines Fensters: Symbol, Titel + Beschreibung, Layer, Einstellungen, Schliessen
---------------------------------------------------------------------------
local function LayerTip(b)
    GameTooltip:SetOwner(b, "ANCHOR_BOTTOMLEFT")
    GameTooltip:AddLine("Layer & Welt", 1, 0.82, 0)
    local L = ns.Layer
    GameTooltip:AddLine("Welt: " .. L.World(), 1, 1, 1)
    if L.cur then
        GameTooltip:AddLine(string.format("Layer %s in %s (ID %s)", (L.Label(L.cur)), L.cur.zone, L.cur.key), 1, 1, 1)
    else
        GameTooltip:AddLine("Layer erscheint, sobald du einen NPC anvisierst oder mit der Maus berührst.", 0.8, 0.8, 0.8, true)
    end
    GameTooltip:AddLine("/who und Scans sehen nur Spieler auf deinem Layer.", 0.6, 0.6, 0.6, true)
    local lines = L:PeerLines()
    GameTooltip:AddLine(" ")
    if #lines > 0 then
        GameTooltip:AddLine("Layer-Partner", 1, 0.82, 0)
        for _, x in ipairs(lines) do GameTooltip:AddLine(x, 1, 1, 1, true) end
    else
        GameTooltip:AddLine("Layer-Partner eintragen: Einstellungen > Layer oder /crap partner add <Name>", 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end

local function IconButton(parent, tex, tip, onClick)
    local T = ns.T
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(22, 22)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetTexture(tex)
    t:SetAllPoints()
    t:SetVertexColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    b.tex = t
    b:SetScript("OnEnter", function(s)
        t:SetVertexColor(1, 1, 1)
        if tip then GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:SetText(tip, 1, 1, 1); GameTooltip:Show() end
    end)
    b:SetScript("OnLeave", function() t:SetVertexColor(T.C.dim[1], T.C.dim[2], T.C.dim[3]); GameTooltip_Hide() end)
    b:SetScript("OnClick", onClick)
    return b
end

function Suite:BuildHeader(W)
    local T = ns.T
    local f = W.frame
    local mod = W.mod
    local head = CreateFrame("Frame", nil, f)
    head:SetPoint("TOPLEFT", 0, 0)
    head:SetPoint("TOPRIGHT", 0, 0)
    head:SetHeight(HEAD + (W.hasTabs and TABH or 0))
    self:MakeDraggable(head, f)
    W.head = head
    local bg = head:CreateTexture(nil, "BACKGROUND", nil, -5)
    bg:SetTexture(T.WHITE)
    bg:SetAllPoints()
    bg:SetVertexColor(unpack(T.C.head))
    local line = head:CreateTexture(nil, "BORDER")
    line:SetTexture(T.WHITE)
    line:SetVertexColor(unpack(T.C.line))
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")

    local icon = head:CreateTexture(nil, "ARTWORK")
    icon:SetSize(26, 26)
    icon:SetPoint("TOPLEFT", 12, -10)
    icon:SetTexture(mod.icon or ICONS[mod.id] or ("Interface\\AddOns\\" .. ADDON .. "\\Media\\Unicorn"))
    if mod.icon or ICONS[mod.id] then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    local title = head:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, 1)
    title:SetTextColor(1, 1, 1)
    W.title = title
    local desc = head:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    desc:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    W.desc = desc

    local close = IconButton(head, "Interface\\Buttons\\UI-StopButton", nil, function() f:Hide() end)
    close:SetPoint("TOPRIGHT", -12, -12)
    W.closeBtn = close
    local gear
    if mod.id ~= "settings" then
        gear = IconButton(head, "Interface\\Icons\\INV_Misc_Gear_01", "Einstellungen", function()
            local sw = Suite.win.settings
            if sw and sw.frame:IsShown() then sw.frame:Hide() else Suite:Select("settings") end
        end)
        gear.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        gear:SetPoint("RIGHT", close, "LEFT", -8, 0)
        W.gear = gear
    end

    -- Layer-Anzeige
    local lh = CreateFrame("Frame", nil, head)
    lh:SetPoint("RIGHT", gear or close, "LEFT", -12, 0)
    lh:SetSize(340, 22)
    lh:EnableMouse(true)
    local lt = lh:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lt:SetAllPoints()
    lt:SetJustifyH("RIGHT")
    W.layerText = lt
    lh:SetScript("OnEnter", LayerTip)
    lh:SetScript("OnLeave", GameTooltip_Hide)

    -- Reiter der Unteransichten
    W.tabBtns = {}
    if W.hasTabs then
        local x = 12
        for _, m in ipairs(W.views) do
            local b = TabButton(head, (m == mod) and (m.subName or m.name) or m.name)
            b:SetPoint("BOTTOMLEFT", x, 1)
            b:SetScript("OnClick", function() Suite:Select(m.id) end)
            b.id = m.id
            x = x + b:GetWidth() + 2
            W.tabBtns[#W.tabBtns + 1] = b
        end
    end
end

---------------------------------------------------------------------------
-- Fenster anlegen
---------------------------------------------------------------------------
function Suite:BuildWindow(mod, views, index)
    local T = ns.T
    local W = { root = mod.id, mod = mod, views = views, index = index, hasTabs = #views > 1 }
    local name = "CBASWin_" .. mod.id
    local f = CreateFrame("Frame", name, UIParent)
    W.frame = f
    f.cbasW = W
    if f.SetResizable then pcall(f.SetResizable, f, true) end
    f:SetFrameStrata("HIGH")
    if f.SetToplevel then f:SetToplevel(true) end
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    self:MakeDraggable(f, f)
    local c = Cfg()
    f:SetScale(math.max(MIN_SCALE, math.min(MAX_SCALE, (c and c.frameScale) or 1)))
    local ws = c and c.winSize and c.winSize[mod.id]
    self:SetFrameSize(ws and ws[1], ws and ws[2], true, W)
    self:RestorePosition(W)
    tinsert(UISpecialFrames, name)
    -- Flaeche, feiner Rand, weicher Schatten
    T.Box(f, T.C.bg, { 1, 1, 1, 0.10 })
    local sh = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    sh:SetTexture(T.WHITE)
    sh:SetVertexColor(0, 0, 0, 0.45)
    sh:SetPoint("TOPLEFT", -4, 4)
    sh:SetPoint("BOTTOMRIGHT", 4, -4)
    local sh2 = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    sh2:SetTexture(T.WHITE)
    sh2:SetVertexColor(0, 0, 0, 0.25)
    sh2:SetPoint("TOPLEFT", -9, 9)
    sh2:SetPoint("BOTTOMRIGHT", 9, -9)

    -- Inhaltsbereiche: oberer Streifen ragt unter die Kopfzeile und bleibt klickfrei
    for _, m in ipairs(views) do
        local p = CreateFrame("Frame", nil, f)
        p:SetPoint("TOPLEFT", 0, -PTop(W))
        p:SetPoint("BOTTOMRIGHT", 0, 0)
        p.cbasRoot = mod.id
        self:MakeDraggable(p, f)
        if p.SetHitRectInsets then p:SetHitRectInsets(0, 0, 30, 0) end
        p:Hide()
        self.panels[m.id] = p
        -- Laufendes (OnUpdate) und Ereignisse jeder Ansicht messen (seit 2.49.0)
        ns.TimeFrame(p, "Ansicht " .. (m.name or m.id))
        m.create(p)
        if T.Skin then pcall(T.Skin, p) end
        local old = p:GetScript("OnShow")
        p:SetScript("OnShow", function(s, ...)
            if old then old(s, ...) end
            pcall(T.Skin, s)
        end)
    end

    self:BuildHeader(W)
    self:CreateResizeGrip(W)
    -- Kopf ueber die Inhaltsbereiche legen
    local top = self:HighestLevel(f) + 5
    W.head:SetFrameLevel(top)
    local function raise(fr, lv)
        for _, ch in ipairs({ fr:GetChildren() }) do ch:SetFrameLevel(lv); raise(ch, lv + 1) end
    end
    raise(W.head, top + 1)
    W.grip:SetFrameLevel(top + 4)

    f:HookScript("OnSizeChanged", function() Suite:QueueLayout() end)
    f:HookScript("OnShow", function() Suite.active = W; Suite.frame = f; pcall(Suite.UpdateHeader, Suite) end)
    f:HookScript("OnHide", function()
        W.revealed = nil
        if Suite.reveal and Suite.reveal.W == W then pcall(Suite.RevealStop, Suite) end
        if Suite.ListRefresh then pcall(Suite.ListRefresh, Suite) end
    end)
    if f.HookScript then f:HookScript("OnMouseDown", function() Suite.active = W; Suite.frame = f end) end
    f:Hide()
    self.win[mod.id] = W
    self.windows[#self.windows + 1] = W
    return W
end

function Suite:Create()
    if self.created then return end
    self.created = true
    -- Einstellungen immer zuletzt
    if not self.settingsAdded then
        self.settingsAdded = true
        self:RegisterSettings()
    end
    -- feste Reihenfolge der Fenster (Module melden sich aus eigenen Addons an)
    local RANK = { home = 1, gscout = 2, geier = 3, raid = 3.5, flipper = 4, mage = 5, warri = 6, mara = 6.5, jaeger = 7, pvp = 8, titel = 8.5, perf = 9, settings = 99 }
    local idx, byId0 = {}, {}
    for i, m in ipairs(self.modules) do idx[m] = i; byId0[m.id] = m end
    local function root(m) local r = m; local n = 0 while r.parent and byId0[r.parent] and n < 5 do r = byId0[r.parent]; n = n + 1 end return r end
    table.sort(self.modules, function(a, b)
        local ra, rb = RANK[root(a).id] or 50, RANK[root(b).id] or 50
        if ra ~= rb then return ra < rb end
        return idx[a] < idx[b]
    end)
    self.byId = {}
    for _, mod in ipairs(self.modules) do self.byId[mod.id] = mod end
    -- ein Fenster je Hauptmodul, die Unteransichten (auch tiefere) als Reiter
    local views = {}
    for _, mod in ipairs(self.modules) do
        local r = root(mod)
        views[r.id] = views[r.id] or {}
        if mod ~= r then table.insert(views[r.id], mod) end
    end
    local n = 0
    for _, mod in ipairs(self.modules) do
        if root(mod) == mod then
            n = n + 1
            local list = { mod }
            for _, v in ipairs(views[mod.id] or {}) do list[#list + 1] = v end
            self:BuildWindow(mod, list, n)
            local Wn = self.win[mod.id]
            -- Hauptpunkt (Modulliste) und Unteransichten (Reiter) wie frueher abrufbar
            self.tabs[mod.id] = Wn.listBtn or { id = mod.id, GetScript = function() return function() Suite:ToggleWindow(mod.id) end end }
            if #Wn.tabBtns > 0 then self.subBtns = self.subBtns or {}; self.subBtns[mod.id] = Wn.tabBtns end
        end
    end
    if ns.Version then ns.Version.UpdateBadge() end
    self:UpdateHeader()
    if C_Timer.NewTicker then ns.NewTicker("Suite", 3, function() if ns.off then return end pcall(Suite.UpdateHeader, Suite) end) end
end

function Suite:UpdateHeader()
    if not ns.Layer then return end
    local txt
    for _, W in ipairs(self.windows) do
        if W.layerText and W.frame:IsShown() then
            txt = txt or (ns.Layer:HeaderText() .. "  |cff8f949f· " .. ns.Layer.World() .. "|r")
            W.layerText:SetText(txt)
        end
    end
end

local function FirstModule(self)
    for _, m in ipairs(self.modules) do if m.id ~= "settings" then return m.id end end
end

-- Ansicht waehlen: oeffnet ihr Fenster und zeigt die Ansicht darin
function Suite:Select(id)
    self:Create()
    if not self.panels[id] then id = (self.panels.home and "home") or FirstModule(self) end
    if not id then return end
    local W = WinOf(id)
    if not W then return end
    if id ~= "settings" then self.beforeSettings = id end
    local wasShown = W.frame:IsShown()
    W.frame:Show()
    if W.frame.Raise then W.frame:Raise() end
    self.active, self.frame = W, W.frame
    self.current = id
    W.current = id
    local c = Cfg()
    if c then c.lastTab = id; c.lastSub = c.lastSub or {}; c.lastSub[W.root] = id end
    local mod = self.byId[id]
    for _, m in ipairs(W.views) do self.panels[m.id]:SetShown(m.id == id) end
    for _, b in ipairs(W.tabBtns) do if b.id == id then b:LockHighlight() else b:UnlockHighlight() end end
    -- Kopfzeile
    local name = mod and mod.name or id
    -- Kurzwege auf das aktive Fenster (Einstellungen, Version, Tests)
    self.titleText, self.descText, self.layerText, self.gear, self.grip = W.title, W.desc, W.layerText, W.gear or self.gear, W.grip
    if mod and mod.parent then
        W.title:SetText(W.mod.name .. "  |cff8f949f›|r  " .. name)
    else
        W.title:SetText(name)
    end
    W.desc:SetText((mod and mod.desc) or DESC[id] or "")
    self:UpdateHeader()
    -- erst an die aktuelle Groesse anpassen, dann Inhalte zeichnen
    self:Layout(false, W)
    if mod and mod.onShow then
        local t0 = debugprofilestop and debugprofilestop()
        mod.onShow(self.panels[id])
        if t0 and ns.PerfRecord then ns.PerfRecord("Ansicht " .. (mod.name or mod.id), "Öffnen", debugprofilestop() - t0) end
    end
    -- neue Ansicht (oder Fenster frisch geoeffnet): gestaffelt einblenden
    local fresh = (W.revealed ~= id) or not wasShown
    self:RevealStop()
    if fresh then
        W.revealed = id
        pcall(self.Reveal, self, self.panels[id])
        if self.reveal then self.reveal.W = W end
    end
    if self.ListRefresh then pcall(self.ListRefresh, self) end
end

-- Gestaffeltes Einblenden (seit 2.46.0) wie in der Lage: beim Oeffnen einer Ansicht
-- erscheinen die Bloecke von oben nach unten, jeder blendet auf und gleitet ein Stueck
-- von rechts herein. Nur Optik: Anker werden nie angefasst (Verschieben per Animation).
---------------------------------------------------------------------------
-- Takt wie die Lage: jeder Eintrag einzeln, 0,3 s Einblenden, Abstand 0,07 s je Eintrag;
-- bei sehr vielen Eintraegen wird der Abstand kleiner (gesamt hoechstens ~1,4 s).
local RV = { DUR = 0.30, STEP = 0.07, MINSTEP = 0.025, MAXT = 1.4, SLIDE = 16, ROWTOL = 4, BOX = 60, DEPTH = 3 }
Suite.RV = RV

local function Visible(o)
    if not (o and o.IsShown and o:IsShown() and o.GetTop and o:GetTop()) then return false end
    local a = o.GetAlpha and o:GetAlpha()
    return not (type(a) == "number" and a <= 0)   -- absichtlich unsichtbar: nicht anfassen
end

local function KidsOf(o)
    local kids = {}
    if o.GetChildren then
        for _, c in ipairs({ o:GetChildren() }) do
            if Visible(c) and not rawget(c, "cbasNoReveal") then kids[#kids + 1] = c end
        end
    end
    if o.GetRegions then
        for _, r in ipairs({ o:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" and Visible(r) then kids[#kids + 1] = r end
        end
    end
    return kids
end

-- Eintraege einsammeln: grosse Behaelter (Karten, Listen) werden in ihre Zeilen aufgeloest,
-- damit wie in der Lage Eintrag fuer Eintrag erscheint. Kleine Teile (Knoepfe, Zeilen) bleiben ganz.
local function Collect(o, depth, out)
    out[#out + 1] = o
    o.cbasBox = nil
    o.cbasDepth = depth
    if depth >= RV.DEPTH or not o.GetChildren then return end
    local h = o.GetHeight and o:GetHeight() or 0
    if type(h) ~= "number" or h < RV.BOX then return end
    local kids = KidsOf(o)
    if #kids < 2 then return end
    o.cbasBox = true
    for _, k in ipairs(kids) do Collect(k, depth + 1, out) end
end

local function Items(p)
    local out = {}
    for _, k in ipairs(KidsOf(p)) do Collect(k, 1, out) end
    return out
end

local function Slide(o)
    if not o.CreateAnimationGroup or rawget(o, "cbasRV") == false then return end
    if not rawget(o, "cbasRV") then
        local ok, ag = pcall(o.CreateAnimationGroup, o)
        if not ok or not ag then o.cbasRV = false return end
        local tr = ag:CreateAnimation("Translation")
        tr:SetOffset(RV.SLIDE, 0)
        tr:SetDuration(RV.DUR)
        if tr.SetSmoothing then tr:SetSmoothing("IN") end
        o.cbasRV = ag
    end
    -- rueckwaerts abspielen: startet versetzt, endet an der echten Stelle
    pcall(rawget(o, "cbasRV").Play, rawget(o, "cbasRV"), true)
end

function Suite:Reveal(p)
    if not p or not GetTime then return end
    if ns.db and ns.db.settings.noAnim then return end
    if rawget(p, "cbasOwnReveal") then return end   -- Lage hat ihr eigenes Einblenden
    local items = Items(p)
    if #items == 0 then return end
    -- Lesereihenfolge: oben zuerst, in einer Zeile links nach rechts, Behaelter vor Inhalt
    for _, o in ipairs(items) do
        o.cbasTop = o:GetTop() or 0
        o.cbasLeft = (o.GetLeft and o:GetLeft()) or 0
    end
    table.sort(items, function(a, b)
        local ta, tb = rawget(a, "cbasTop"), rawget(b, "cbasTop")
        if math.abs(ta - tb) > RV.ROWTOL then return ta > tb end
        local la, lb = rawget(a, "cbasLeft"), rawget(b, "cbasLeft")
        if math.abs(la - lb) > 1 then return la < lb end
        return (rawget(a, "cbasDepth") or 0) < (rawget(b, "cbasDepth") or 0)
    end)
    -- Behaelter blenden nur kurz mit auf (ihr Inhalt kommt einzeln), Eintraege zaehlen im Takt
    local n = 0
    for _, o in ipairs(items) do if not rawget(o, "cbasBox") then n = n + 1 end end
    local step = math.max(RV.MINSTEP, math.min(RV.STEP, RV.MAXT / math.max(1, n)))
    local i = 0
    for _, o in ipairs(items) do
        local a0 = o.GetAlpha and o:GetAlpha()
        o.cbasA = type(a0) == "number" and a0 or 1
        o.cbasStarted = nil
        o.cbasDelay = i * step
        if not rawget(o, "cbasBox") then i = i + 1 end
        o:SetAlpha(0)
    end
    self.reveal = { t0 = GetTime(), items = items, step = step }
    local drv = self.revealDrv
    if not drv then
        drv = CreateFrame("Frame", nil, UIParent)
        ns.TimeFrame(drv, "Einblenden")
        self.revealDrv = drv
        drv:SetScript("OnUpdate", function() Suite:RevealTick() end)
    end
    drv:Show()
    self:RevealTick()
end

function Suite:RevealTick()
    local run = self.reveal
    if not run then if self.revealDrv then self.revealDrv:Hide() end return end
    local t = GetTime() - run.t0
    local done = true
    for _, o in ipairs(run.items) do
        local box = rawget(o, "cbasBox")
        local k = (t - (rawget(o, "cbasDelay") or 0)) / (box and RV.DUR * 0.6 or RV.DUR)
        if k >= 0 and not rawget(o, "cbasStarted") then
            o.cbasStarted = true
            if not box then pcall(Slide, o) end
        end
        k = math.min(1, math.max(0, k))
        local e = 1 - (1 - k) * (1 - k)
        o:SetAlpha((rawget(o, "cbasA") or 1) * e)
        if k < 1 then done = false end
    end
    if done then self:RevealStop() end
end

-- sofort fertig (z. B. beim Wechsel mitten im Einblenden)
function Suite:RevealStop()
    local run = self.reveal
    self.reveal = nil
    if run then for _, o in ipairs(run.items) do o:SetAlpha(rawget(o, "cbasA") or 1) end end
    if self.revealDrv then self.revealDrv:Hide() end
end


---------------------------------------------------------------------------
-- Oeffnen/Schliessen
---------------------------------------------------------------------------
function Suite:IsOpen(id)
    local W = self.created and WinOf(id)
    return W and W.frame:IsShown() or false
end

function Suite:HideAll()
    for _, W in ipairs(self.windows) do pcall(W.frame.Hide, W.frame) end
    if self.list then self.list:Hide() end
end

-- mit id: diese Ansicht oeffnen. Ohne id: Modulliste (am Minimap-Knopf bzw. Bildschirmmitte)
function Suite:Toggle(id, owner)
    if ns.off then
        ns.Print("Im Battleground ist CBAS aus. Einschalten: Einstellungen > Allgemein > \"Auch im Battleground aktiv\".")
        self:HideAll()
        return
    end
    self:Create()
    if id then
        self:Select(id)
        return
    end
    self:ToggleList(owner)
end

-- ein Modulfenster auf/zu (Klick in der Modulliste)
function Suite:ToggleWindow(root)
    self:Create()
    local W = self.win[root]
    if not W then return end
    if W.frame:IsShown() then W.frame:Hide()
    else
        local c = Cfg()
        local last = c and c.lastSub and c.lastSub[root]
        self:Select((last and self.panels[last] and RootOf(last) == root) and last or root)
    end
    if self.ListRefresh then pcall(self.ListRefresh, self) end
end

---------------------------------------------------------------------------
-- Modulliste (Linksklick auf den Minimap-Knopf): ein Klick oeffnet/schliesst das Fenster
---------------------------------------------------------------------------
function Suite:BuildList()
    if self.list then return self.list end
    local T = ns.T
    local l = CreateFrame("Frame", "CBASModuleList", UIParent)
    l:SetFrameStrata("DIALOG")
    l:SetClampedToScreen(true)
    l:EnableMouse(true)
    T.Box(l, T.C.bg, { 1, 1, 1, 0.12 })
    tinsert(UISpecialFrames, "CBASModuleList")
    local cap = l:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    cap:SetPoint("TOPLEFT", 12, -10)
    cap:SetText("CBAS " .. (ns.VERSION or ""))
    cap:SetTextColor(T.C.accentHi[1], T.C.accentHi[2], T.C.accentHi[3])
    l.items = {}
    local y = -28
    for _, W in ipairs(self.windows) do
        local m = W.mod
        local b = NavItem(l, m.name, m.icon or ICONS[m.id] or "Interface\\Icons\\INV_Misc_QuestionMark")
        b:SetWidth(196)
        b:SetPoint("TOPLEFT", 6, y)
        b.root = m.id
        b:SetScript("OnClick", function() Suite:ToggleWindow(m.id) end)
        local st = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        st:SetPoint("RIGHT", -8, 0)
        b.state = st
        b.label:SetPoint("RIGHT", -44, 0)
        l.items[#l.items + 1] = b
        y = y - 30
        if m.id == "perf" then y = y - 4 end
    end
    local hint = l:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 14, y - 6)
    hint:SetText("Klick: Fenster öffnen / schließen")
    hint:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    l:SetSize(208, -y + 26)
    -- schliesst sich, wenn die Maus 1,5 s weg ist
    l:SetScript("OnUpdate", function(s, el)
        if s.IsMouseOver and s:IsMouseOver() then s.away = 0 return end
        s.away = (s.away or 0) + (el or 0)
        if s.away > 1.5 then s:Hide() end
    end)
    l:Hide()
    self.list = l
    return l
end

function Suite:ListRefresh()
    local l = self.list
    if not (l and l:IsShown()) then return end
    for _, b in ipairs(l.items) do
        local open = self.win[b.root] and self.win[b.root].frame:IsShown()
        if open then b:LockHighlight() else b:UnlockHighlight() end
        b.state:SetText(open and "|cff40ff40offen|r" or "")
    end
end

function Suite:ToggleList(owner)
    local l = self:BuildList()
    if l:IsShown() then l:Hide() return end
    l:ClearAllPoints()
    if owner and owner.GetCenter and owner ~= UIParent then
        local x, y = owner:GetCenter()
        local sw, sh = UIParent:GetWidth() or 1920, UIParent:GetHeight() or 1080
        local h = (x or 0) > sw / 2 and "RIGHT" or "LEFT"
        local v = (y or 0) > sh / 2 and "TOP" or "BOTTOM"
        local o = v == "TOP" and "BOTTOM" or "TOP"
        l:SetPoint(v .. h, owner, o .. h, 0, v == "TOP" and -4 or 4)
    else
        l:SetPoint("CENTER")
    end
    l.away = 0
    l:Show()
    self:ListRefresh()
end

-- Einstellungen kommen aus UI/Settings.lua
function Suite:RegisterSettings()
    -- seit 2.46.0: Modul-Einstellungen als letzter Unterpunkt im jeweiligen Reiter
    local S = ns.Settings
    local have = {}
    for _, m in ipairs(self.modules) do have[m.id] = m end
    for _, catId in ipairs(S.TAB_ORDER or {}) do
        local tab = S.TAB[catId]
        local main = have[tab]
        if main and not main.parent and not have["set_" .. tab] then
            self:RegisterModule({ id = "set_" .. tab, parent = tab, name = "Einstellungen",
                desc = "Einstellungen für " .. (main.name or tab),
                create = function(p) S.CreateTab(p, catId) end,
                onShow = function(p) S.Show(p) end,
                onResize = function(p, w, h) S.Resize(p, w, h) end })
        end
    end
    self:RegisterModule({ id = "settings", name = "Einstellungen", hidden = true,
        create = function(p) ns.Settings.Create(p) end, onShow = function(p) ns.Settings.Show(p) end,
        onResize = function(p, w, h) ns.Settings.Resize(p, w, h) end })
end
