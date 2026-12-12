-- CBAS (Craphunts Blacklisted Addon Suite) - Hauptfenster
-- Aufbau: links Seitenleiste (Module + Unteransichten), oben Kopfzeile (Titel, Layer, Schliessen),
-- rechts der Inhaltsbereich des gewaehlten Moduls.
-- Jedes Modul meldet sich mit ns.Suite:RegisterModule({ id, name, icon, desc, parent, create, onShow }) an.
local ADDON, ns = ...

local Suite = { modules = {}, panels = {}, tabs = {} }
ns.Suite = Suite

local WIDTH, HEIGHT = 860, 545   -- Inhaltsbereich je Modul (Module bauen ab y = -30)
local SIDE = 176                 -- Breite der Seitenleiste
local HEAD = 52                  -- Hoehe der Kopfzeile
local PTOP = 32                  -- Oberkante der Inhaltsbereiche; ihr oberer Streifen (30 px) liegt unter der Kopfzeile
local unpack = unpack or table.unpack
Suite.SIDE, Suite.HEAD = SIDE, HEAD

-- Ziehen an einer beliebigen Flaeche bewegt das ganze Suite-Fenster
function Suite:MakeDraggable(region)
    region:EnableMouse(true)
    region:RegisterForDrag("LeftButton")
    region:SetScript("OnDragStart", function()
        if Suite.frame then Suite.frame:StartMoving() end
    end)
    region:SetScript("OnDragStop", function()
        if not Suite.frame then return end
        Suite.frame:StopMovingOrSizing()
        Suite:SavePosition()
    end)
end

function Suite:SavePosition()
    if not ns.db or not self.frame then return end
    local point, _, relPoint, x, y = self.frame:GetPoint(1)
    if point then ns.db.settings.framePos = { point, relPoint, x, y } end
end

function Suite:RestorePosition()
    local f = self.frame
    if not f then return end
    f:ClearAllPoints()
    local p = ns.db and ns.db.settings.framePos
    if p and p[1] then
        f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        f:SetPoint("CENTER")
    end
end

function Suite:ResetPosition()
    if ns.db then
        ns.db.settings.framePos = nil
        ns.db.settings.frameScale = nil
        ns.db.settings.frameSize = nil
    end
    if self.frame then self.frame:SetScale(1); self:SetFrameSize(self.MINW, self.MINH) end
    self:RestorePosition()
    ns.Print("Fensterposition und -größe zurückgesetzt.")
end

---------------------------------------------------------------------------
-- Fenstergroesse: das ganze Fenster wird skaliert (Schrift, Listen, Knoepfe wachsen mit)
---------------------------------------------------------------------------
local MIN_SCALE, MAX_SCALE = 0.6, 2.0

-- Neue Groesse setzen, linke obere Ecke bleibt dabei stehen
function Suite:SetFrameScale(scale)
    local f = self.frame
    if not f then return end
    scale = math.max(MIN_SCALE, math.min(MAX_SCALE, scale))
    local left, top = f:GetLeft(), f:GetTop()
    local oldEff = f:GetEffectiveScale()
    f:SetScale(scale)
    if left and top and oldEff then
        local newEff = f:GetEffectiveScale()
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * oldEff / newEff, top * oldEff / newEff)
    end
    if ns.db then ns.db.settings.frameScale = scale end
    self:SavePosition()
    if self.OnScaleChanged then self:OnScaleChanged(scale) end
end

---------------------------------------------------------------------------
-- Freie Fenstergroesse (seit 2.38.0): Ziehen am Griff = mehr Platz (Breite/Hoehe),
-- die Inhaltsbereiche wachsen mit, jedes Modul bekommt onResize(panel, w, h).
-- Der Zoom (SetFrameScale) bleibt fuer Schrift/Gesamtgroesse in den Einstellungen.
---------------------------------------------------------------------------
Suite.MINW, Suite.MINH = SIDE + WIDTH, PTOP + HEIGHT

function Suite:MaxSize()
    local sw = (UIParent and UIParent:GetWidth()) or 1920
    local sh = (UIParent and UIParent:GetHeight()) or 1080
    local sc = (self.frame and self.frame:GetScale()) or 1
    if sc <= 0 then sc = 1 end
    return math.max(self.MINW, math.floor(sw / sc - 20)), math.max(self.MINH, math.floor(sh / sc - 20))
end

-- nutzbare Groesse eines Inhaltsbereichs (ohne Seitenleiste, ab Oberkante des Bereichs)
function Suite:ContentSize()
    local f = self.frame
    if not f then return WIDTH, HEIGHT end
    local fw = rawget(f, "_cbasW") or f:GetWidth() or self.MINW
    local fh = rawget(f, "_cbasH") or f:GetHeight() or self.MINH
    return math.max(WIDTH, fw - SIDE), math.max(HEIGHT, fh - PTOP)
end

function Suite:SetFrameSize(w, h, quiet)
    local f = self.frame
    if not f then return end
    local mw, mh = self:MaxSize()
    w = math.floor(math.max(self.MINW, math.min(mw, w or self.MINW)) + 0.5)
    h = math.floor(math.max(self.MINH, math.min(mh, h or self.MINH)) + 0.5)
    rawset(f, "_cbasW", w)
    rawset(f, "_cbasH", h)
    f:SetSize(w, h)
    if ns.db then
        if w == self.MINW and h == self.MINH then ns.db.settings.frameSize = nil else ns.db.settings.frameSize = { w, h } end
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

-- aktuelle Ansicht an die Groesse anpassen (nur wenn sich etwas geaendert hat)
function Suite:Layout(force)
    if not self.frame then return end
    local w, h = self:ContentSize()
    self:LayoutNav()
    local id = self.current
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
            self:FitPanel(p, w, h)
        end
    end
    if self.OnSizeChanged then pcall(self.OnSizeChanged, self, w, h) end
end

Suite.FIT_MAX = 1.6
function Suite:FitPanel(p, w, h)
    local f = self.frame
    local k = math.min(w / WIDTH, h / HEIGHT, self.FIT_MAX)
    if k < 1 then k = 1 end
    local x = SIDE + math.floor((w - WIDTH * k) / 2)
    p:ClearAllPoints()
    p:SetScale(k)
    p:SetSize(WIDTH, HEIGHT)
    p:SetPoint("TOPLEFT", f, "TOPLEFT", x / k, -PTOP / k)
    rawset(p, "_fit", k)
end

function Suite:CreateResizeGrip(f)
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
        GameTooltip:AddLine("Umschalt+Ziehen: alles zoomen (Schrift, Knöpfe)", 0.7, 0.7, 0.7, true)
        GameTooltip:AddLine("Rechtsklick: Standardgröße", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", GameTooltip_Hide)
    grip:RegisterForClicks("RightButtonUp")
    grip:SetScript("OnClick", function() Suite:SetFrameSize(Suite.MINW, Suite.MINH) end)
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
                -- altes Verhalten: Mittelwert aus Breite und Hoehe = Zoomfaktor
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
                    Suite:SetFrameSize(nw, nh)
                end
            end
        end)
    end)
    grip:SetScript("OnMouseUp", function(b)
        b.drag = nil
        b:SetScript("OnUpdate", nil)
        Suite:SavePosition()
        Suite:Layout()
    end)
    self.grip = grip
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

-- Klick auf einen Hauptpunkt (Aufklappmenue):
--   zu  -> aufklappen und die zuletzt benutzte Ansicht des Bereichs oeffnen
--   offen (man ist gerade in diesem Bereich) -> nur zuklappen, Ansicht bleibt
function Suite:NavClick(id, hasSubs)
    local mod = self.byId and self.byId[self.current]
    local curGroup = (mod and mod.parent) or self.current
    if hasSubs and self.navOpen == id and curGroup == id then
        self.navOpen = false
        self:LayoutNav(true)
        return
    end
    self.navOpen = id
    self:Select(self.lastSub and self.lastSub[id] or id)
end

-- Seitenleiste nach verfuegbarer Hoehe setzen: bei wenig Platz kompakter, bei viel Platz luftiger
function Suite:LayoutNav(force)
    if not self.navSeq or not self.frame then return end
    local h = rawget(self.frame, "_cbasH") or (PTOP + HEIGHT)
    local open = self.navOpen
    if not force and self.navH == h and self.navLaidOpen == open then return end
    self.navH, self.navLaidOpen = h, open
    -- Aufklappmenue (seit 2.38.2): Hauptpunkte stehen fest, Unterpunkte nur beim offenen Bereich
    local nMain, nSub, nGap = 0, 0, 0
    for _, e in ipairs(self.navSeq) do
        local vis = e.kind == "main" or e.group == open
        if e.kind == "main" then nMain = nMain + 1 elseif not vis then -- zugeklappt
        elseif e.kind == "sub" then nSub = nSub + 1 else nGap = nGap + 1 end
    end
    local avail = h - 64 - 70
    local MAINH, SUBH, GAP = 31, 24, 6
    if nMain * MAINH + nSub * SUBH + nGap * GAP > avail then MAINH, SUBH, GAP = 28, 20, 3 end
    self.navCompact = MAINH < 31
    local y = -64
    for _, e in ipairs(self.navSeq) do
        local vis = e.kind == "main" or e.group == open
        if e.b then e.b:SetShown(vis) end
        if e.kind == "main" and e.b.chev then
            e.b.chev:SetText(e.b.hasSubs and (e.group == open and "–" or "+") or "")
        end
        if not vis then
            -- zugeklappt: nichts
        elseif e.kind == "gap" then
            y = y - GAP
        else
            local hh = e.kind == "main" and MAINH or SUBH
            e.b:ClearAllPoints()
            e.b:SetPoint("TOPLEFT", 8, y)
            e.b:SetHeight(e.kind == "main" and math.min(30, MAINH - 1) or SUBH)
            y = y - hh
        end
    end
end

function Suite:BuildSidebar(f)
    local T = ns.T
    local side = CreateFrame("Frame", nil, f)
    side:SetPoint("TOPLEFT", 0, 0)
    side:SetPoint("BOTTOMLEFT", 0, 0)
    side:SetWidth(SIDE)
    self:MakeDraggable(side)
    self.side = side
    local bg = side:CreateTexture(nil, "BACKGROUND", nil, -5)
    bg:SetTexture(T.WHITE)
    bg:SetAllPoints()
    bg:SetVertexColor(unpack(T.C.side))
    local sep = side:CreateTexture(nil, "BORDER")
    sep:SetTexture(T.WHITE)
    sep:SetVertexColor(unpack(T.C.line))
    sep:SetWidth(1)
    sep:SetPoint("TOPRIGHT")
    sep:SetPoint("BOTTOMRIGHT")

    -- Marke: Einhorn + CBAS + Version
    local logo = side:CreateTexture(nil, "ARTWORK")
    logo:SetSize(30, 30)
    logo:SetPoint("TOPLEFT", 14, -11)
    logo:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\Unicorn")
    local name = side:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    name:SetPoint("TOPLEFT", logo, "TOPRIGHT", 9, -1)
    name:SetText("CBAS")
    name:SetTextColor(1, 1, 1)
    local ver = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ver:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
    ver:SetText("Version " .. (ns.VERSION or ""))
    ver:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    local brand = CreateFrame("Frame", nil, side)
    brand:SetPoint("TOPLEFT", 6, -6)
    brand:SetSize(SIDE - 12, 40)
    self:MakeDraggable(brand)
    brand:HookScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Craphunts Blacklisted Addon Suite", 1, 1, 1)
        GameTooltip:AddLine("Ziehen: Fenster verschieben  ·  Esc: schließen", T.C.dim[1], T.C.dim[2], T.C.dim[3])
        GameTooltip:Show()
    end)
    brand:HookScript("OnLeave", GameTooltip_Hide)

    -- Module mit eingerueckten Unteransichten
    local subsOf = {}
    for _, mod in ipairs(self.modules) do
        if mod.parent and self.byId[mod.parent] then
            subsOf[mod.parent] = subsOf[mod.parent] or {}
            table.insert(subsOf[mod.parent], mod)
        end
    end
    self.subBtns = {}
    self.navSeq = {}
    for _, mod in ipairs(self.modules) do
        if not mod.parent and mod.id ~= "settings" then
            local b = NavItem(side, mod.name, mod.icon or ICONS[mod.id])
            b:SetScript("OnClick", function() Suite:NavClick(mod.id, b.hasSubs) end)
            b.id = mod.id
            self.tabs[mod.id] = b
            table.insert(self.navSeq, { b = b, kind = "main", group = mod.id })
            local subs = subsOf[mod.id]
            if subs then
                -- Zeichen rechts: + = aufklappbar, – = offen
                local chev = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                chev:SetPoint("RIGHT", -10, 0)
                b.chev, b.hasSubs = chev, true
                b.label:SetPoint("RIGHT", -24, 0)
                local list = {}
                self.subBtns[mod.id] = list
                local b0 = NavItem(side, mod.subName or mod.name, nil, true)
                b0:SetScript("OnClick", function() Suite:Select(mod.id) end)
                b0.id = mod.id
                list[1] = b0
                table.insert(self.navSeq, { b = b0, kind = "sub", group = mod.id })
                for _, sm in ipairs(subs) do
                    local sb = NavItem(side, sm.name, nil, true)
                    sb:SetScript("OnClick", function() Suite:Select(sm.id) end)
                    sb.id = sm.id
                    list[#list + 1] = sb
                    table.insert(self.navSeq, { b = sb, kind = "sub", group = mod.id })
                end
                table.insert(self.navSeq, { kind = "gap", group = mod.id })
            end
        end
    end
    self.navH = nil
    self:LayoutNav()

    -- unten: Einstellungen (+ gruener Punkt bei neuer Version)
    local gear = NavItem(side, "Einstellungen", ICONS.settings)
    gear:SetPoint("BOTTOMLEFT", 8, 12)
    gear:SetScript("OnClick", function()
        if Suite.current == "settings" then Suite:Select(Suite.beforeSettings) else Suite:Select("settings") end
    end)
    gear.id = "settings"
    self.gear = gear
    local hint = side:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", gear, "TOPLEFT", 12, 8)
    hint:SetPoint("RIGHT", side, "RIGHT", -10, 0)
    hint:SetJustifyH("LEFT")
    hint:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3], 0.7)
    hint:SetText("/crap help · alle Befehle")
end

---------------------------------------------------------------------------
-- Kopfzeile: Titel + Beschreibung, Layer-Anzeige, Schliessen
---------------------------------------------------------------------------
function Suite:BuildHeader(f)
    local T = ns.T
    local head = CreateFrame("Frame", nil, f)
    head:SetPoint("TOPLEFT", SIDE, 0)
    head:SetPoint("TOPRIGHT", 0, 0)
    head:SetHeight(HEAD)
    self:MakeDraggable(head)
    self.head = head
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

    local title = head:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 20, -10)
    title:SetTextColor(1, 1, 1)
    self.titleText = title
    local desc = head:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    desc:SetTextColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    self.descText = desc

    local close = CreateFrame("Button", nil, head)
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", -12, -13)
    local ct = close:CreateTexture(nil, "ARTWORK")
    ct:SetTexture("Interface\\Buttons\\UI-StopButton")
    ct:SetAllPoints()
    ct:SetVertexColor(T.C.dim[1], T.C.dim[2], T.C.dim[3])
    close:SetScript("OnEnter", function() ct:SetVertexColor(1, 1, 1) end)
    close:SetScript("OnLeave", function() ct:SetVertexColor(T.C.dim[1], T.C.dim[2], T.C.dim[3]) end)
    close:SetScript("OnClick", function() f:Hide() end)
    self.closeBtn = close

    -- Layer-Anzeige (in allen Ansichten sichtbar)
    local lh = CreateFrame("Frame", nil, head)
    lh:SetPoint("RIGHT", close, "LEFT", -14, 0)
    lh:SetSize(360, 22)
    lh:EnableMouse(true)
    local lt = lh:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lt:SetAllPoints()
    lt:SetJustifyH("RIGHT")
    self.layerText = lt
    lh:SetScript("OnEnter", function(b)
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
        if #lines > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Layer-Partner", 1, 0.82, 0)
            for _, x in ipairs(lines) do GameTooltip:AddLine(x, 1, 1, 1, true) end
        else
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Layer-Partner eintragen: Einstellungen > Layer oder /crap partner add <Name>", 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    end)
    lh:SetScript("OnLeave", GameTooltip_Hide)
end

function Suite:Create()
    if self.frame then return end
    local T = ns.T
    local f = CreateFrame("Frame", "CBASFrame", UIParent)
    self.frame = f
    f:SetSize(SIDE + WIDTH, PTOP + HEIGHT)
    if f.SetResizable then pcall(f.SetResizable, f, true) end
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    self:MakeDraggable(f)
    f:SetScale(math.max(MIN_SCALE, math.min(MAX_SCALE, (ns.db and ns.db.settings.frameScale) or 1)))
    local fs = ns.db and ns.db.settings.frameSize
    self:SetFrameSize(fs and fs[1] or self.MINW, fs and fs[2] or self.MINH, true)
    self:RestorePosition()
    tinsert(UISpecialFrames, "CBASFrame")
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

    -- Einstellungen immer zuletzt
    if not self.settingsAdded then
        self.settingsAdded = true
        self:RegisterSettings()
    end
    -- feste Reihenfolge der Hauptreiter (seit 2.61.0 melden sich Module aus eigenen Addons an)
    local RANK = { home = 1, gscout = 2, geier = 3, flipper = 4, mage = 5, warri = 6, jaeger = 7, pvp = 8, perf = 9, settings = 99 }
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

    -- Inhaltsbereiche: oberer Streifen ragt in die Kopfzeile und bleibt klickfrei
    for _, mod in ipairs(self.modules) do
        local p = CreateFrame("Frame", nil, f)
        -- Bereich fuellt den Platz rechts der Seitenleiste; waechst mit dem Fenster
        p:SetPoint("TOPLEFT", SIDE, -PTOP)
        p:SetPoint("BOTTOMRIGHT", 0, 0)
        self:MakeDraggable(p)
        if p.SetHitRectInsets then p:SetHitRectInsets(0, 0, 30, 0) end
        p:Hide()
        self.panels[mod.id] = p
        -- Laufendes (OnUpdate) und Ereignisse jeder Ansicht messen (seit 2.49.0)
        ns.TimeFrame(p, "Ansicht " .. (mod.name or mod.id))
        mod.create(p)
        if T.Skin then pcall(T.Skin, p) end
        -- spaeter erzeugte Elemente (Listenzeilen, Menues) beim Anzeigen nachziehen
        local old = p:GetScript("OnShow")
        p:SetScript("OnShow", function(s, ...)
            if old then old(s, ...) end
            pcall(T.Skin, s)
        end)
    end

    self:BuildSidebar(f)
    self:BuildHeader(f)
    self:CreateResizeGrip(f)
    if ns.Version then ns.Version.UpdateBadge() end

    -- Seitenleiste und Kopf ueber die Inhaltsbereiche legen
    local top = self:HighestLevel(f) + 5
    self.side:SetFrameLevel(top)
    self.head:SetFrameLevel(top)
    local function raise(fr, lv)
        for _, c in ipairs({ fr:GetChildren() }) do c:SetFrameLevel(lv); raise(c, lv + 1) end
    end
    raise(self.side, top + 1)
    raise(self.head, top + 1)
    if self.grip then self.grip:SetFrameLevel(top + 4) end

    self:UpdateHeader()
    if C_Timer.NewTicker then ns.NewTicker("Suite", 3, function() if ns.off then return end pcall(Suite.UpdateHeader, Suite) end) end
    f:HookScript("OnSizeChanged", function() Suite:QueueLayout() end)
    -- beim Oeffnen die Seitenleiste immer frisch setzen (nichts vom alten Zustand stehen lassen)
    f:HookScript("OnShow", function() pcall(Suite.LayoutNav, Suite, true) end)
    f:HookScript("OnHide", function() Suite.revealedOpen = nil; pcall(Suite.RevealStop, Suite) end)

    local last = ns.db and ns.db.settings.lastTab
    self:Select((last and self.panels[last]) and last or "home")
    f:Hide()
end

function Suite:UpdateHeader()
    if not self.layerText or not ns.Layer then return end
    if self.frame and not self.frame:IsShown() then return end
    self.layerText:SetText(ns.Layer:HeaderText() .. "  |cff8f949f· " .. ns.Layer.World() .. "|r")
end

local function FirstModule(self)
    for _, m in ipairs(self.modules) do if m.id ~= "settings" then return m.id end end
end

function Suite:Select(id)
    if not self.panels[id] then id = (self.panels.home and "home") or FirstModule(self) end
    if not id then return end
    if id ~= "settings" then self.beforeSettings = id end
    self.current = id
    if ns.db then ns.db.settings.lastTab = id end
    local mod = self.byId and self.byId[id]
    local tabId = (mod and mod.parent) or id
    self.lastSub = self.lastSub or {}
    if self.subBtns and self.subBtns[tabId] then self.lastSub[tabId] = id end
    for mid, p in pairs(self.panels) do p:SetShown(mid == id) end
    -- Seitenleiste: Gruppe markiert, wenn sie keine Unteransichten hat; sonst die Unteransicht
    for mid, b in pairs(self.tabs) do
        local hasSubs = self.subBtns and self.subBtns[mid]
        if mid == tabId and not hasSubs then b:LockHighlight() else b:UnlockHighlight() end
        if b.label and mid == tabId and hasSubs then b.label:SetTextColor(1, 1, 1) end
    end
    for pid, list in pairs(self.subBtns or {}) do
        for _, b in ipairs(list) do
            if b.id == id then b:LockHighlight() else b:UnlockHighlight() end
        end
    end
    -- Aufklappmenue: Bereich der gewaehlten Ansicht oeffnen, alle anderen zu
    if id ~= "settings" then self.navOpen = tabId end
    self:LayoutNav()
    if self.gear then
        if id == "settings" then self.gear:LockHighlight() else self.gear:UnlockHighlight() end
    end
    -- Kopfzeile
    if self.titleText then
        local parent = mod and mod.parent and self.byId[mod.parent]
        local name = mod and mod.name or id
        if parent then
            self.titleText:SetText(parent.name .. "  |cff8f949f›|r  " .. name)
        elseif self.subBtns and self.subBtns[id] then
            self.titleText:SetText(name .. "  |cff8f949f›|r  " .. (mod.subName or name))
        else
            self.titleText:SetText(name)
        end
        self.descText:SetText((mod and mod.desc) or DESC[id] or "")
    end
    -- erst an die aktuelle Groesse anpassen, dann Inhalte zeichnen
    self:Layout()
    for _, m in ipairs(self.modules) do
        if m.id == id and m.onShow then
            local t0 = debugprofilestop and debugprofilestop()
            m.onShow(self.panels[id])
            if t0 and ns.PerfRecord then ns.PerfRecord("Ansicht " .. (m.name or m.id), "Öffnen", debugprofilestop() - t0) end
        end
    end
    -- neue Ansicht (oder Fenster frisch geoeffnet): gestaffelt einblenden
    local fresh = self.frame and self.frame:IsShown() and (self.revealedId ~= id or not self.revealedOpen)
    self:RevealStop()
    if fresh then
        self.revealedId, self.revealedOpen = id, true
        pcall(self.Reveal, self, self.panels[id])
    end
end

---------------------------------------------------------------------------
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
        drv = CreateFrame("Frame", nil, self.frame)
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

-- Fenster oeffnen/schliessen; mit id direkt eine Ansicht oeffnen
function Suite:Toggle(id)
    if ns.off then
        ns.Print("Im Battleground ist CBAS aus. Einschalten: Einstellungen > Allgemein > \"Auch im Battleground aktiv\".")
        if self.frame then self.frame:Hide() end
        return
    end
    self:Create()
    if id then
        self.frame:Show()
        self:Select(id)
        return
    end
    if self.frame:IsShown() then
        self.frame:Hide()
    else
        self.frame:Show()
        self:Select(self.current)
    end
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
