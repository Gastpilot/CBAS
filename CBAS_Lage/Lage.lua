-- CBAS - Startseite "Lage": eine Tafel wie am Bahnhof.
-- Oben steht, wo du gerade bist. Darunter die Zeilen, die JETZT zaehlen - nach Wichtigkeit sortiert:
-- in der Gruppe die Mitspieler, am Auktionshaus die Tipps und der naechste Autopilot-Schritt,
-- sonst Gilden, Layer und Update. Ein Klick auf eine Zeile oeffnet das passende Modul.
-- Eigenes Modul (CBAS_Lage) seit 2.63.0, zusammen mit Tracker, Twinks und Inis. Andere Module melden ihre
-- Zeilen mit ns.LageRow(fn) an; ist ein Modul aus, fehlt nur seine Zeile.
-- Leichtgewichtig: rechnet nur, wenn die Seite offen ist (alle 5 s), Zaehlungen 30 s zwischengespeichert.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local H = {}
ns.Home = H

local ROWS, ROW_H = 7, 52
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

-- Tracker: heute/diese Woche erledigt? (UI/Tracker.lua)
local function TrackerRow()
    return ns.Tracker and ns.Tracker.HomeRow() or nil
end

-- Chars: Erholungsbonus der anderen Chars (UI/Chars.lua)
local function CharsRow()
    return ns.Chars and ns.Chars.HomeRow() or nil
end

-- Inis: Bosse fuer Lorenhall-Reals heute (UI/Inis.lua)
local function InisRow()
    return ns.Inis and ns.Inis.HomeRow() or nil
end

-- eigene Zeilen der Lage; die Module melden ihre Zeilen im Kern an: ns.LageRow(fn)
-- (Geierwacht: Gruppe, Can I have it · Flipper: Auktionshaus · GScout: Gilden · Mage · Warri · Jaeger · PvP)
local SOURCES = { TrackerRow, InisRow, CharsRow, LayerRow, UpdateRow, AddonsRow }

function H.Collect()
    local list = {}
    local function add(fn)
        local ok, r = pcall(fn)
        if ok and r then list[#list + 1] = r end
    end
    for _, fn in ipairs(SOURCES) do add(fn) end
    for _, fn in ipairs(ns.LAGE_ROWS or {}) do add(fn) end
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
    if not r or not r.target then return end
    if r.cat2 then
        ns.db.settings.lastSettingsCat = r.cat2
        if ns.Settings and ns.Settings.panel then ns.Settings.SelectCat(r.cat2) end
    end
    ns.Suite:Select(r.target)
end

local function MakeRow(p, i)
    local C = T().C
    local b = CreateFrame("Button", nil, p)
    b:SetSize(H.W or W, ROW_H - 2)
    b:SetPoint("TOPLEFT", 16, -132 - (i - 1) * ROW_H)
    local hl = b:CreateTexture(nil, "BACKGROUND")
    hl:SetTexture(T().WHITE)
    hl:SetAllPoints()
    hl:SetVertexColor(1, 1, 1, 0)
    b.hl = hl
    local bar = b:CreateTexture(nil, "ARTWORK")
    bar:SetTexture(T().WHITE)
    bar:SetWidth(3)
    bar:SetPoint("TOPLEFT", 0, -6)
    bar:SetPoint("BOTTOMLEFT", 0, 6)
    b.bar = bar
    local cat = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    cat:SetPoint("TOPLEFT", 18, -14)
    cat:SetWidth(120)
    cat:SetJustifyH("LEFT")
    b.cat = cat
    local title = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    title:SetPoint("TOPLEFT", 150, -11)
    title:SetPoint("RIGHT", -110, 0)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    b.title = title
    local det = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    det:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
    det:SetPoint("RIGHT", -110, 0)
    det:SetJustifyH("LEFT")
    det:SetWordWrap(false)
    det:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    b.det = det
    local go = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    go:SetPoint("RIGHT", -16, 0)
    go:SetText("Öffnen  ›")
    go:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    b.go = go
    local line = b:CreateTexture(nil, "BORDER")
    line:SetTexture(T().WHITE)
    line:SetVertexColor(unpack(C.line))
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, -1)
    line:SetPoint("BOTTOMRIGHT", 0, -1)
    b:SetScript("OnEnter", function(s)
        s.hl:SetVertexColor(1, 1, 1, 0.04)
        s.go:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
        if s.r and s.r.detail and s.det:IsTruncated() then
            GameTooltip:SetOwner(s, "ANCHOR_BOTTOM")
            GameTooltip:SetText(s.r.title, 1, 1, 1, 1, true)
            GameTooltip:AddLine(s.r.detail, C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(s)
        s.hl:SetVertexColor(1, 1, 1, 0)
        s.go:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        GameTooltip_Hide()
    end)
    b:SetScript("OnClick", function(s) OpenTarget(s.r) end)
    b:Hide()
    return b
end

function H:Create(p)
    p.cbasOwnReveal = true   -- eigenes Einblenden der Zeilen
    if self.panel then return end
    self.panel = p
    local C = T().C
    -- "Jetzt"-Streifen
    local now = T().Card(p)
    now:SetPoint("TOPLEFT", 16, -36)
    now:SetSize(W, 64)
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
    local what = now:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    what:SetPoint("TOPLEFT", 50, -12)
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
    sum:SetPoint("TOPRIGHT", clock, "BOTTOMRIGHT", 0, -4)
    self.sum = sum

    -- Spaltenkoepfe wie auf der Abfahrtstafel
    local function colHead(text, x)
        local fs = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        fs:SetPoint("TOPLEFT", 16 + x, -114)
        fs:SetText(ns.T.Upper(text))
        fs:SetTextColor(C.dim[1], C.dim[2], C.dim[3], 0.8)
        return fs
    end
    colHead("Bereich", 18)
    colHead("Was gerade zählt", 150)
    local hl = p:CreateTexture(nil, "BORDER")
    hl:SetTexture(T().WHITE)
    hl:SetVertexColor(unpack(C.lineHi))
    hl:SetHeight(1)
    hl:SetPoint("TOPLEFT", 16, -128)
    hl:SetPoint("TOPRIGHT", -16, -128)

    self.rows = {}
    for i = 1, ROWS do self.rows[i] = MakeRow(p, i) end

    local foot = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    foot:SetPoint("BOTTOMLEFT", 18, 16)
    foot:SetTextColor(C.dim[1], C.dim[2], C.dim[3], 0.8)
    foot:SetText("Die Tafel sortiert sich selbst: Was gerade zählt, steht oben.  ·  Klick auf eine Zeile öffnet das Modul.")

    -- Puls des Live-Punkts und das gestaffelte Einblenden der Zeilen (nur solange sichtbar)
    local acc = 0
    p:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.033 then return end
        local dt = acc
        acc = 0
        local t = GetTime()
        local a = 0.18 + 0.22 * (0.5 + 0.5 * math.sin(t * 3))
        H.glow:SetAlpha(a / 0.25)
        local s = 14 + 6 * (0.5 + 0.5 * math.sin(t * 3))
        H.glow:SetSize(s, s)
        if H.anim then
            local done = true
            for i, r in ipairs(H.rows) do
                if r:IsShown() then
                    local k = math.min(1, math.max(0, (t - H.anim - (i - 1) * 0.05) / 0.22))
                    local e = 1 - (1 - k) * (1 - k)
                    r:SetAlpha(e)
                    r:ClearAllPoints()
                    r:SetPoint("TOPLEFT", 16 + 14 * (1 - e), -132 - (i - 1) * ROW_H)
                    if k < 1 then done = false end
                end
            end
            if done then H.anim = nil end
        end
    end)
    p:SetScript("OnShow", function()
        H.anim = GetTime()
        H:Refresh()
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

-- Groesse (seit 2.38.0): Tafel wird breiter, bei mehr Hoehe kommen weitere Zeilen dazu
function H:Layout(w, h)
    if not self.panel then return end
    self.W = math.max(W, (w or 860) - 32)
    self.now:SetWidth(self.W)
    local n = math.max(ROWS, math.floor(((h or 545) - 132 - 40) / ROW_H))
    for i = #self.rows + 1, n do self.rows[i] = MakeRow(self.panel, i) end
    for i, r in ipairs(self.rows) do
        r:SetWidth(self.W)
        r.limit = i > n
        if i > n then r:Hide() end
    end
    self.nRows = n
    self:Refresh()
end

function H:Refresh()
    if not self.panel then return end
    local what, where = H.Where()
    self.what:SetText(what)
    self.where:SetText(where)
    self.clock:SetText(date("%H:%M"))
    local list = H.Collect()
    local warn = 0
    for i, row in ipairs(self.rows) do
        local r = (i <= (self.nRows or ROWS)) and list[i] or nil
        row.r = r
        if r then
            local c = StateColor(r.state)
            row.bar:SetVertexColor(c[1], c[2], c[3], r.state == "idle" and 0.6 or 1)
            row.cat:SetText(ns.T.Upper(r.cat))
            row.cat:SetTextColor(c[1], c[2], c[3], r.state == "idle" and 0.8 or 1)
            row.title:SetText(r.title or "")
            row.title:SetTextColor(r.state == "idle" and 0.7 or 1, r.state == "idle" and 0.7 or 1, r.state == "idle" and 0.74 or 1)
            row.det:SetText(r.detail or "")
            if r.state == "bad" or r.state == "warn" then warn = warn + 1 end
            if not row:IsShown() then row:SetAlpha(H.anim and 0 or 1) end
            row:Show()
        else
            row:Hide()
        end
    end
    if warn > 0 then
        self.sum:SetText(Hx("warn") .. warn .. (warn == 1 and " Hinweis" or " Hinweise") .. "|r")
    else
        self.sum:SetText(Hx("ok") .. "Alles ruhig|r")
    end
end

ns.Suite:RegisterModule({
    id = "home",
    name = "Lage",
    subName = "Übersicht",
    icon = "Interface\\Icons\\INV_Misc_Spyglass_02",
    desc = "Was gerade zählt – je nachdem, wo du bist",
    create = function(p) H:Create(p) end,
    onShow = function() H:Refresh() end,
    onResize = function(p, w, h) H:Layout(w, h) end,
})
