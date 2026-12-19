-- CBAS Cockpit - Uebersicht: alles auf einen Blick, fuer jeden Charakter gleich (keine Klassen-Themen).
-- Oben steht, wo du gerade bist (Jetzt-Streifen mit Uhr). Darunter bis zu drei Hinweise, die JETZT zaehlen -
-- nach Wichtigkeit sortiert (Gruppe, Auktionshaus, Gilden, PvP, Erholtbonus, Layer, Update ...). Ein Klick
-- oeffnet das passende Fenster. Darunter der Tracker: "Heute" und "Diese Woche" (Tracker.lua).
-- Module melden ihre Hinweise mit ns.CockpitRow(fn) im Kern an; ist ein Modul aus, fehlt nur sein Hinweis.
-- Leichtgewichtig: rechnet nur, wenn die Seite offen ist (alle 5 s).
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local H = {}
ns.Cockpit = H

local HINTS, ROW_H = 3, 26        -- Hinweise oben
local TOP_TRACKER = -110 - HINTS * ROW_H - 12
local W = 828                      -- nutzbare Breite (Panel 860 - Raender)
local unpack = unpack or table.unpack

local function T() return ns.T end
local function Hx(k) return ns.T.HEX[k] end

local function Ago(t)
    if not t then return "?" end
    return ns.Ago and ns.Ago(t) or (math.floor((time() - t) / 60) .. " Min.")
end

local function AHOpen()
    return (AuctionHouseFrame and AuctionHouseFrame:IsShown()) or (AuctionFrame and AuctionFrame:IsShown()) or false
end

local function InGroup() return IsInGroup and IsInGroup() end

---------------------------------------------------------------------------
-- Zeilen der Tafel: jede liefert { prio, state, cat, title, detail, target, cat2 }
-- state: "bad" | "warn" | "ok" | "info" | "idle"
---------------------------------------------------------------------------
local function LayerRow()
    local L = ns.Layer
    if not L then return nil end
    local lines = L.PeerLines and L:PeerLines() or {}
    local r = { prio = 85, state = "info", cat = "Layer", target = "settings", cat2 = "layer" }
    if L.cur then
        r.title = "Layer " .. L.Label(L.cur) .. Hx("dim") .. "  ·  " .. (L.cur.zone or "") .. "|r"
    else
        r.title, r.state = "Layer noch unbekannt", "idle"
    end
    if #lines > 0 then
        r.detail = table.concat(lines, "  ·  ", 1, math.min(#lines, 3))
    else
        r.detail = L.cur and "Keine Layer-Partner eingetragen – Klick zum Eintragen."
            or "Wird erkannt, sobald du einen NPC anvisierst. /who sieht nur deinen Layer."
    end
    return r
end

local function UpdateRow()
    local V = ns.Version
    local newer = V and V.Latest()
    if newer then
        return { prio = 240, state = "warn", cat = "Update", title = "Neue Version " .. newer .. " verfügbar",
            detail = "Du hast " .. ns.VERSION .. ". Klick zeigt den Download-Link zum Kopieren.", target = "settings", cat2 = "general" }
    end
    return { prio = 5, state = "ok", cat = "Version", title = "CBAS " .. ns.VERSION .. " ist aktuell",
        detail = "Andere CBAS-Spieler in Gilde und Gruppe melden neue Versionen automatisch.", target = "settings", cat2 = "general" }
end

-- Verbundene Addons: was CBAS nutzt und ob etwas fehlt
local function Loaded(name)
    local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if not f then return false end
    local ok, v = pcall(f, name)
    return ok and v and true or false
end
H.Loaded = Loaded

local function AddonsRow()
    local F = ns.Flip
    local atr = F and F.HasAuctionator and F.HasAuctionator() or Loaded("Auctionator")
    local tsm = F and F.HasTSM and F.HasTSM() or Loaded("TradeSkillMaster")
    local lfg = Loaded("LFGForever")
    local parts, have = {}, 0
    local function add(ok, name, use)
        if ok then have = have + 1 end
        parts[#parts + 1] = (ok and "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t " .. Hx("ok") or "|TInterface\\RaidFrame\\ReadyCheck-NotReady:12|t " .. Hx("dim")) .. name .. "|r" .. Hx("dim") .. " " .. use .. "|r"
    end
    add(atr, "Auctionator", "(Preise, Tipps)")
    add(tsm, "TSM", "(Preise)")
    add(lfg, "LFGForever", "(Gruppensuche)")
    local r = { cat = "Addons", target = "flipper" }
    if not atr and not tsm then
        r.prio, r.state = 150, "warn"
        r.title = "Kein Preis-Addon aktiv"
        r.detail = "Der Flipper braucht Auctionator oder TSM für Preise.  " .. table.concat(parts, "  ")
    else
        r.prio, r.state = 20, "ok"
        r.title = have .. " von 3 verbunden"
        r.detail = table.concat(parts, "   ")
    end
    return r
end

-- Erholtbonus der anderen Chars (Erholtbonus.lua)
local function CharsRow()
    return ns.Chars and ns.Chars.HomeRow() or nil
end

-- eigene Hinweise; die Module melden ihre im Kern an: ns.CockpitRow(fn)
-- (Geierwacht: Gruppe, Can I have it · Flipper: Auktionshaus)
-- Tracker und Lorenhall Reals stehen direkt auf der Seite (Spalte "Heute"), deshalb keine eigene Zeile.
-- Seit 2.67.1 ohne Zeilen fuer Layer (steht oben im Jetzt-Streifen), GScout und PvP (Spielerwunsch).
-- Weekly-Reset bald und noch etwas offen (Tracker.lua)
local function WeeklyRow()
    return ns.Tracker and ns.Tracker.WeeklyRow and ns.Tracker.WeeklyRow() or nil
end
local SOURCES = { WeeklyRow, CharsRow, UpdateRow, AddonsRow }

function H.Collect()
    local list = {}
    local function add(fn)
        local ok, r = pcall(fn)
        if ok and r then list[#list + 1] = r end
    end
    for _, fn in ipairs(SOURCES) do add(fn) end
    for _, fn in ipairs(ns.COCKPIT_ROWS or {}) do add(fn) end
    table.sort(list, function(a, b) return a.prio > b.prio end)
    return list
end

-- Kopfzeile der Tafel: wo bist du gerade?
function H.Where()
    local zone = (GetRealZoneText and ns.S(GetRealZoneText())) or ""
    local what
    if AHOpen() then what = "Am Auktionshaus"
    elseif IsInRaid and IsInRaid() then what = "Im Raid"
    elseif InGroup() then what = "In der Gruppe"
    elseif IsInInstance and IsInInstance() then what = "In einer Instanz"
    else what = "Unterwegs" end
    local bits = {}
    if zone ~= "" then bits[#bits + 1] = zone end
    if ns.Layer and ns.Layer.cur then bits[#bits + 1] = "Layer " .. ns.Layer.Label(ns.Layer.cur) end
    if ns.Layer then bits[#bits + 1] = ns.Layer.World() end
    return what, table.concat(bits, "  ·  ")
end

---------------------------------------------------------------------------
-- Oberflaeche
---------------------------------------------------------------------------
local COLORS
local function StateColor(s)
    local C = ns.T.C
    COLORS = COLORS or { bad = C.bad, warn = C.warn, ok = C.ok, info = C.accent, idle = { 0.35, 0.36, 0.40 } }
    return COLORS[s] or COLORS.idle
end

local function OpenTarget(r)
    if r and type(r.fn) == "function" then pcall(r.fn) return end   -- Zeile mit eigener Aktion (z. B. Gildenfenster)
    if not r or not r.target then return end
    if r.cat2 then
        ns.db.settings.lastSettingsCat = r.cat2
        if ns.Settings and ns.Settings.panel then ns.Settings.SelectCat(r.cat2) end
    end
    ns.Suite:Select(r.target)
end

-- Hinweis-Zeile: Farbstreifen, Bereich, Titel und Einzelheit in einer Zeile
local function MakeRow(p, i)
    local C = T().C
    local b = CreateFrame("Button", nil, p)
    b:SetSize(H.W or W, ROW_H - 2)
    b:SetPoint("TOPLEFT", 16, -110 - (i - 1) * ROW_H)
    local hl = b:CreateTexture(nil, "BACKGROUND")
    hl:SetTexture(T().WHITE)
    hl:SetAllPoints()
    hl:SetVertexColor(1, 1, 1, 0.025)
    b.hl = hl
    local bar = b:CreateTexture(nil, "ARTWORK")
    bar:SetTexture(T().WHITE)
    bar:SetWidth(3)
    bar:SetPoint("TOPLEFT", 0, -3)
    bar:SetPoint("BOTTOMLEFT", 0, 3)
    b.bar = bar
    local cat = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    cat:SetPoint("LEFT", 14, 0)
    cat:SetWidth(110)
    cat:SetJustifyH("LEFT")
    cat:SetWordWrap(false)
    b.cat = cat
    local title = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("LEFT", 130, 0)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    b.title = title
    local det = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    det:SetPoint("LEFT", title, "RIGHT", 12, 0)
    det:SetPoint("RIGHT", -70, 0)
    det:SetJustifyH("LEFT")
    det:SetWordWrap(false)
    det:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    b.det = det
    local go = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    go:SetPoint("RIGHT", -12, 0)
    go:SetText("Öffnen  ›")
    go:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    b.go = go
    b:SetScript("OnEnter", function(s)
        s.hl:SetVertexColor(1, 1, 1, 0.06)
        s.go:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
        if s.r and s.r.detail then
            GameTooltip:SetOwner(s, "ANCHOR_BOTTOM")
            GameTooltip:SetText(s.r.title, 1, 1, 1, 1, true)
            GameTooltip:AddLine(s.r.detail, C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(s)
        s.hl:SetVertexColor(1, 1, 1, 0.025)
        s.go:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        GameTooltip_Hide()
    end)
    b:SetScript("OnClick", function(s) OpenTarget(s.r) end)
    b:Hide()
    return b
end

function H:Create(p)
    if self.panel then return end
    self.panel = p
    local C = T().C
    -- "Jetzt"-Streifen
    local now = T().Card(p)
    now:SetPoint("TOPLEFT", 16, -36)
    now:SetSize(W, 56)
    self.now = now
    local glow = now:CreateTexture(nil, "ARTWORK")
    glow:SetTexture(T().WHITE)
    glow:SetSize(16, 16)
    glow:SetPoint("LEFT", 20, 0)
    glow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.25)
    self.glow = glow
    local dot = now:CreateTexture(nil, "OVERLAY")
    dot:SetTexture(T().WHITE)
    dot:SetSize(8, 8)
    dot:SetPoint("CENTER", glow, "CENTER")
    dot:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
    self.dot = dot
    local what = now:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    what:SetPoint("TOPLEFT", 50, -10)
    what:SetTextColor(1, 1, 1)
    self.what = what
    local where = now:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    where:SetPoint("TOPLEFT", what, "BOTTOMLEFT", 0, -4)
    where:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    self.where = where
    local clock = now:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    clock:SetPoint("RIGHT", -20, 6)
    clock:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    self.clock = clock
    local sum = now:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sum:SetPoint("TOPRIGHT", clock, "BOTTOMRIGHT", 0, -2)
    self.sum = sum

    self.rows = {}
    for i = 1, HINTS do self.rows[i] = MakeRow(p, i) end
    self.quiet = p:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    self.quiet:SetPoint("TOPLEFT", 30, -116)
    self.quiet:SetText("Keine Hinweise – alles ruhig.")

    -- Tracker darunter: "Heute" und "Diese Woche"
    if ns.Tracker and ns.Tracker.UI then ns.Tracker.UI:Create(p, TOP_TRACKER) end

    -- Puls des Live-Punkts (nur solange sichtbar)
    local acc = 0
    p:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.05 then return end
        acc = 0
        local t = GetTime()
        local a = 0.18 + 0.22 * (0.5 + 0.5 * math.sin(t * 3))
        H.glow:SetAlpha(a / 0.25)
        local s = 14 + 6 * (0.5 + 0.5 * math.sin(t * 3))
        H.glow:SetSize(s, s)
    end)
    if C_Timer and C_Timer.NewTicker then
        ns.NewTicker("Home", 5, function() if ns.off then return end if H.panel and H.panel:IsVisible() then pcall(H.Refresh, H) end end)
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "ZONE_CHANGED_NEW_AREA" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ns.TimeFrame(ev, "Home")
    ev:SetScript("OnEvent", function(_, __cbasEv) if ns.Off(__cbasEv) then return end
        if H.panel and H.panel:IsVisible() and C_Timer and C_Timer.After then
            ns.After("Home", 0.2, function() pcall(H.Refresh, H) end)
        end
    end)
end

-- Groesse: alles wird breiter, der Tracker bekommt zusaetzliche Hoehe
function H:Layout(w, h)
    if not self.panel then return end
    self.W = math.max(W, (w or 860) - 32)
    self.now:SetWidth(self.W)
    for _, r in ipairs(self.rows) do r:SetWidth(self.W) end
    if ns.Tracker and ns.Tracker.UI then ns.Tracker.UI:Layout(w, h) end
    self:Refresh()
end

function H:Refresh()
    if not self.panel then return end
    local what, where = H.Where()
    self.what:SetText(what)
    self.where:SetText(where)
    self.clock:SetText(date("%H:%M"))
    -- Hinweise: wichtige zuerst, ruhige ("idle") nur, wenn Platz ist
    local all, list, warn = H.Collect(), {}, 0
    for _, r in ipairs(all) do
        if r.state == "bad" or r.state == "warn" then warn = warn + 1 end
        if r.state ~= "idle" and #list < HINTS then list[#list + 1] = r end
    end
    for i, row in ipairs(self.rows) do
        local r = list[i]
        row.r = r
        if r then
            local c = StateColor(r.state)
            row.bar:SetVertexColor(c[1], c[2], c[3], 1)
            row.cat:SetText(ns.T.Upper(r.cat))
            row.cat:SetTextColor(c[1], c[2], c[3], 1)
            row.title:SetText(r.title or "")
            row.det:SetText(r.detail or "")
            row:Show()
        else
            row:Hide()
        end
    end
    self.quiet:SetShown(#list == 0)
    if warn > 0 then
        self.sum:SetText(Hx("warn") .. warn .. (warn == 1 and " Hinweis" or " Hinweise") .. "|r")
    else
        self.sum:SetText(Hx("ok") .. "Alles ruhig|r")
    end
    if ns.Tracker and ns.Tracker.UI and ns.Tracker.UI.panel then pcall(ns.Tracker.UI.Refresh, ns.Tracker.UI) end
end

ns.Suite:RegisterModule({
    id = "home",
    name = "Cockpit",
    subName = "Übersicht",
    icon = "Interface\\Icons\\INV_Misc_Spyglass_02",
    desc = "Alles auf einen Blick: was gerade zählt, was heute und diese Woche noch offen ist",
    create = function(p) H:Create(p) end,
    onShow = function()
        if ns.Tracker and ns.Tracker.UI and ns.Tracker.UI.OnShow then pcall(ns.Tracker.UI.OnShow) end
        H:Refresh()
    end,
    onResize = function(p, w, h) H:Layout(w, h) end,
})
