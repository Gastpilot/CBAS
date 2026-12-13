-- CBAS - Leistung (seit 2.45.0): welche Addons das Spiel bremsen
-- Quelle: WoWs eigener Addon-Profiler (C_AddOnProfiler, immer aktiv, wird mit /reload zurueckgesetzt):
--   je Addon Ø Rechenzeit je Bild (zuletzt 60 Bilder / seit Login / im Bosskampf), letztes Bild, Spitze,
--   und wie oft ein Bild mehr als 1/5/10/50/100/500/1000 ms Addon-Zeit brauchte (= Ruckler).
-- Dazu Speicher je Addon (GetAddOnMemoryUsage, nur bei offener Ansicht und nicht im Kampf),
-- Bildrate, Latenz und ein Ruckler-Protokoll (alle 5 s: welches Addon hat neue Ruckler > 50 ms erzeugt).
-- Messen kostet fast nichts: 1x je Sekunde 3 Werte, alle 5 s je geladenem Addon 3 Werte.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local PF = {}
ns.Perf = PF

PF.HIST = 120          -- Sekunden Verlauf
PF.LOGMAX = 60         -- Eintraege im Ruckler-Protokoll
PF.hist = {}           -- { t, fps, app, add, home, world }
PF.log = {}            -- { t, name, n50, n100, n500, peak, ctx }
PF.last = {}           -- name -> { c50, c100, c500, peak }
PF.mark = nil          -- Messpunkt: name -> { c50, c100, c1000, sess } + t
PF.mem, PF.memT = {}, 0

local function S(v) return ns.S and ns.S(v) or v end
local function Num(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, ...)
    v = ok and S(v) or nil
    return type(v) == "number" and v or nil
end
-- bei jedem Aufruf frisch lesen (nichts beim Laden festhalten)
local function PM() return C_AddOnProfiler, (Enum and Enum.AddOnProfilerMetric) or {} end
function PF.Available()
    local P, M = PM()
    return (P and P.GetAddOnMetric and M.RecentAverageTime ~= nil) and true or false
end
function PF.Metric(name, key)
    local P, M = PM()
    return (P and M[key]) and Num(P.GetAddOnMetric, name, M[key]) or nil
end
function PF.Overall(key)
    local P, M = PM()
    return (P and M[key]) and Num(P.GetOverallMetric, M[key]) or nil
end
function PF.App(key)
    local P, M = PM()
    return (P and M[key]) and Num(P.GetApplicationMetric, M[key]) or nil
end

-- geladene Addons (ohne Blizzard): { name, title, idx }
local addonCache, addonT = nil, -99
function PF.Addons()
    local now = GetTime and GetTime() or 0
    if addonCache and now - addonT < 30 then return addonCache end
    local out = {}
    local CA = C_AddOns
    local n = (CA and CA.GetNumAddOns and Num(CA.GetNumAddOns)) or (GetNumAddOns and Num(GetNumAddOns)) or 0
    for i = 1, n do
        local ok, name, title = pcall(CA and CA.GetAddOnInfo or GetAddOnInfo, i)
        local isLoaded = (CA and CA.IsAddOnLoaded) or IsAddOnLoaded
        local okL, loaded = false, false
        if isLoaded then okL, loaded = pcall(isLoaded, i) end
        loaded = okL and S(loaded) and true or false
        if ok and type(name) == "string" and loaded and not name:find("^Blizzard_") then
            out[#out + 1] = { name = name, title = (type(title) == "string" and title ~= "") and title or name, idx = i }
        end
    end
    addonCache, addonT = out, now
    return out
end

local function Ctx()
    local c = {}
    if InCombatLockdown and InCombatLockdown() then c[#c + 1] = "Kampf" end
    local ok, inInst, typ = pcall(IsInInstance)
    if ok and inInst then
        c[#c + 1] = ({ raid = "Raid", party = "Dungeon", pvp = "BG", arena = "Arena", scenario = "Szenario" })[typ] or "Instanz"
    elseif IsInRaid and IsInRaid() then c[#c + 1] = "Raidgruppe"
    elseif IsInGroup and IsInGroup() then c[#c + 1] = "Gruppe" end
    local z = GetRealZoneText and S(GetRealZoneText())
    if type(z) == "string" and z ~= "" then c[#c + 1] = z end
    return table.concat(c, " · ")
end

---------------------------------------------------------------------------
-- Messen
---------------------------------------------------------------------------
local tick = 0
function PF.Sample()
    if ns.off then return end
    local fps = GetFramerate and Num(GetFramerate) or nil
    local _, _, home, world = 0, 0, 0, 0
    if GetNetStats then
        local ok, a, b, c, d = pcall(GetNetStats)
        if ok then home, world = S(c), S(d) end
    end
    local h = PF.hist
    h[#h + 1] = { t = GetTime(), fps = fps, app = PF.App("LastTime"), add = PF.Overall("LastTime"),
        addAvg = PF.Overall("RecentAverageTime"), home = home, world = world }
    while #h > PF.HIST do table.remove(h, 1) end
    tick = tick + 1
    if tick % 5 == 0 and PF.Available() then PF.ScanSpikes() end
end

-- alle 5 s: neue Ruckler je Addon ins Protokoll
function PF.ScanSpikes()
    local ctx
    for _, a in ipairs(PF.Addons()) do
        local c50, c100, c500 = PF.Metric(a.name, "CountTimeOver50Ms"), PF.Metric(a.name, "CountTimeOver100Ms"), PF.Metric(a.name, "CountTimeOver500Ms")
        local peak = PF.Metric(a.name, "PeakTime")
        local l = PF.last[a.name]
        if l and c50 and c50 > (l.c50 or 0) then
            ctx = ctx or Ctx()
            local e = { t = time(), name = a.name, title = a.title, n50 = c50 - (l.c50 or 0), n100 = (c100 or 0) - (l.c100 or 0),
                n500 = (c500 or 0) - (l.c500 or 0), peak = (peak and peak > (l.peak or 0)) and peak or nil, ctx = ctx }
            table.insert(PF.log, 1, e)
            while #PF.log > PF.LOGMAX do table.remove(PF.log) end
            PF.logNew = (PF.logNew or 0) + 1
        end
        PF.last[a.name] = { c50 = c50, c100 = c100, c500 = c500, peak = peak }
    end
end

-- Speicher (KB) je Addon: teuer, deshalb nur bei offener Ansicht, nicht im Kampf, hoechstens alle 10 s
function PF.UpdateMemory(force)
    local now = GetTime()
    if not force and now - PF.memT < 10 then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local upd = UpdateAddOnMemoryUsage
    if not upd then return end
    pcall(upd)
    PF.memT = now
    local get = GetAddOnMemoryUsage or (C_AddOns and C_AddOns.GetAddOnMemoryUsage)
    local total = 0
    for _, a in ipairs(PF.Addons()) do
        local kb = get and Num(get, a.name)
        PF.mem[a.name] = kb
        total = total + (kb or 0)
    end
    PF.memTotal = total
end

function PF.SetMark()
    local m = { t = GetTime() }
    for _, a in ipairs(PF.Addons()) do
        m[a.name] = { c50 = PF.Metric(a.name, "CountTimeOver50Ms") or 0, c100 = PF.Metric(a.name, "CountTimeOver100Ms") or 0,
            c10 = PF.Metric(a.name, "CountTimeOver10Ms") or 0 }
    end
    PF.mark = m
    PF.log = {}
    if ns.PerfReset then ns.PerfReset() end   -- CBAS-Teile ab jetzt neu zaehlen
end

-- Zeile je Addon
function PF.Rows()
    local rows = {}
    local overall = PF.Overall("RecentAverageTime") or 0
    for _, a in ipairs(PF.Addons()) do
        local r = { name = a.name, title = a.title }
        r.now = PF.Metric(a.name, "RecentAverageTime") or 0
        r.sess = PF.Metric(a.name, "SessionAverageTime") or 0
        r.boss = PF.Metric(a.name, "EncounterAverageTime") or 0
        r.peak = PF.Metric(a.name, "PeakTime") or 0
        r.c10 = PF.Metric(a.name, "CountTimeOver10Ms") or 0
        r.c50 = PF.Metric(a.name, "CountTimeOver50Ms") or 0
        r.c100 = PF.Metric(a.name, "CountTimeOver100Ms") or 0
        local mk = PF.mark and PF.mark[a.name]
        if mk then r.c10, r.c50, r.c100 = r.c10 - mk.c10, r.c50 - mk.c50, r.c100 - mk.c100 end
        r.mem = PF.mem[a.name]
        r.share = overall > 0 and (r.now / overall) or 0
        r.score = PF.Score(r)
        rows[#rows + 1] = r
    end
    return rows
end

-- Belastung 0-100: Dauerlast (Ø je Bild) + Ruckler + Spitze. Faustregeln:
-- bei 60 FPS hat ein Bild 16,7 ms; 1 ms Dauerlast eines Addons ist viel, 0,1 ms ist harmlos.
function PF.Score(r)
    local s = math.min(60, (r.sess or 0) * 60) + math.min(25, (r.c50 or 0) * 2.5) + math.min(15, (r.peak or 0) / 20)
    return math.floor(math.min(100, s) + 0.5)
end
function PF.Verdict(score)
    if score >= 50 then return "bad", "bremst" end
    if score >= 20 then return "warn", "spürbar" end
    if score >= 5 then return "ok", "leicht" end
    return "dim", "kaum"
end

---------------------------------------------------------------------------
-- Oberflaeche
---------------------------------------------------------------------------
local UI = {}
PF.UI = UI
local ROW_H, MIN_ROWS = 20, 10
local COLS = {
    { key = "title", label = "Addon",        w = 140, align = "LEFT" },
    { key = "score", label = "Last",         w = 64 },
    { key = "now",   label = "Jetzt ms",     w = 56 },
    { key = "sess",  label = "Ø ms",         w = 50 },
    { key = "boss",  label = "Boss ms",      w = 54 },
    { key = "peak",  label = "Spitze",       w = 54 },
    { key = "c50",   label = ">50 ms",       w = 48 },
    { key = "mem",   label = "Speicher",     w = 60 },
}
UI.sortKey, UI.sortDesc, UI.offset = "score", true, 0

local function F1(v) return v and string.format("%.2f", v):gsub("%.", ",") or "–" end
local function F0(v) return v and string.format("%.0f", v) or "–" end
local function MB(kb)
    if not kb then return "–" end
    if kb >= 1024 then return (string.format("%.1f", kb / 1024):gsub("%.", ",")) .. " MB" end
    return string.format("%.0f", kb) .. " KB"
end
PF.MB = MB

local function Tile(p, T, title)
    local c = T.Card(p)
    c:SetHeight(56)
    c.cap = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    c.cap:SetPoint("TOPLEFT", 10, -8)
    c.cap:SetText(T.Upper(title))
    c.val = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    c.val:SetPoint("TOPLEFT", 10, -22)
    c.sub = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    c.sub:SetPoint("BOTTOMLEFT", 10, 6)
    c.sub:SetPoint("RIGHT", -8, 0)
    c.sub:SetJustifyH("LEFT")
    c.sub:SetWordWrap(false)
    c:EnableMouse(true)
    return c
end

function UI:Create(p)
    self.panel = p
    local T = ns.T
    local C = T.C
    -- Kennzahlen
    self.tiles = {}
    local defs = {
        { "fps", "Bildrate", "Bilder pro Sekunde jetzt, darunter das Minimum der letzten 2 Minuten. Unter 30 fühlt es sich zäh an." },
        { "net", "Latenz", "Heim = Verbindung zum Server (Chat, Auktionshaus), Welt = Kampf und Bewegung. Hat mit Addons nichts zu tun." },
        { "add", "Addons je Bild", "So viel Rechenzeit brauchen ALLE Addons zusammen in einem Bild (Ø der letzten 60 Bilder) und ihr Anteil an der ganzen Bildzeit." },
        { "spk", "Ruckler", "Bilder, in denen Addons zusammen mehr als 50 ms gebraucht haben – das spürst du als Hänger. Seit dem Laden bzw. seit deinem Messpunkt." },
        { "mem", "Addon-Speicher", "Arbeitsspeicher aller Addons. Viel Speicher allein bremst kaum – ständiges Wachsen und Aufräumen schon." },
    }
    for i, d in ipairs(defs) do
        local t = Tile(p, T, d[2])
        T.Tip(t, d[2], d[3])
        self.tiles[d[1]] = t
        self.tiles[i] = t
    end
    -- Hinweis, falls die Messung fehlt
    self.noProf = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    self.noProf:SetPoint("TOPLEFT", 16, -110)
    self.noProf:SetWidth(600)
    self.noProf:SetJustifyH("LEFT")
    self.noProf:SetText(T.HEX.warn .. "Dieser Client liefert keine Addon-Messung (C_AddOnProfiler fehlt). Bildrate, Latenz und Speicher gehen trotzdem.|r")
    self.noProf:Hide()

    -- Tabelle
    self.headers = {}
    for _, c in ipairs(COLS) do
        local h = CreateFrame("Button", nil, p)
        h:SetSize(c.w, 18)
        local fs = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetAllPoints()
        fs:SetJustifyH(c.align or "CENTER")
        fs:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
        h.fs, h.col = fs, c
        h:SetScript("OnClick", function()
            if UI.sortKey == c.key then UI.sortDesc = not UI.sortDesc else UI.sortKey, UI.sortDesc = c.key, c.key ~= "title" end
            UI:Refresh()
        end)
        self.headers[#self.headers + 1] = h
    end
    T.Tip(self.headers[2], "Last", "CBAS-Wertung 0–100 aus Dauerlast (Ø seit dem Laden), Rucklern über 50 ms und der höchsten Spitze. Grün = kaum, gelb = spürbar, rot = bremst.")
    T.Tip(self.headers[3], "Jetzt ms", "Ø Rechenzeit je Bild in den letzten 60 Bildern.")
    T.Tip(self.headers[4], "Ø ms", "Ø Rechenzeit je Bild seit dem Einloggen bzw. /reload.")
    T.Tip(self.headers[5], "Boss ms", "Ø Rechenzeit je Bild während Bosskämpfen – Boss-Addons und Schadensmesser fallen hier auf.")
    T.Tip(self.headers[6], "Spitze", "Längste Zeit in einem einzigen Bild seit dem Laden (ms). Über 100 ms = sichtbarer Hänger.")
    T.Tip(self.headers[7], ">50 ms", "So oft hat dieses Addon allein ein Bild über 50 ms gebremst (seit dem Laden bzw. Messpunkt).")
    T.Tip(self.headers[8], "Speicher", "Arbeitsspeicher des Addons (alle 10 s, nicht im Kampf aktualisiert).")
    local area = CreateFrame("Frame", nil, p)
    area:EnableMouseWheel(true)
    area:SetScript("OnMouseWheel", function(_, d)
        UI.offset = math.max(0, math.min(math.max(0, #(UI.rows or {}) - (UI.nRows or MIN_ROWS)), UI.offset - d * 3))
        UI:UpdateRows()
    end)
    self.area = area
    self.lines = {}
    function self.makeLine(i)
        local r = CreateFrame("Button", nil, area)
        r:SetSize(400, ROW_H)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetTexture(T.WHITE); hl:SetAllPoints(); hl:SetVertexColor(1, 1, 1, 0.05)
        local sel = r:CreateTexture(nil, "BACKGROUND")
        sel:SetTexture(T.WHITE); sel:SetAllPoints(); sel:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.18); sel:Hide()
        r.sel = sel
        if i % 2 == 0 then
            local bg = r:CreateTexture(nil, "BACKGROUND", nil, -1)
            bg:SetTexture(T.WHITE); bg:SetAllPoints(); bg:SetVertexColor(1, 1, 1, 0.025)
        end
        -- Lastbalken hinter der Zahl
        r.bar = r:CreateTexture(nil, "ARTWORK")
        r.bar:SetTexture(T.WHITE)
        r.bar:SetHeight(4)
        r.cells = {}
        for ci, c in ipairs(COLS) do
            local fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetJustifyH(c.align or "CENTER")
            fs:SetWordWrap(false)
            r.cells[ci] = fs
        end
        r:SetScript("OnClick", function(b)
            if not b.name then return end
            UI.selected = (UI.selected ~= b.name) and b.name or nil
            UI:Refresh()
        end)
        UI.lines[i] = r
        return r
    end
    for i = 1, MIN_ROWS do self.makeLine(i) end
    self.nRows = MIN_ROWS

    -- rechts: Verlauf
    local gc = T.Card(p)
    self.graphCard = gc
    gc.cap = gc:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    gc.cap:SetPoint("TOPLEFT", 10, -8)
    gc.cap:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
    gc.cap:SetText(T.Upper("Verlauf 2 Minuten"))
    gc.leg = gc:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    gc.leg:SetPoint("TOPRIGHT", -10, -8)
    gc.leg:SetJustifyH("RIGHT")
    gc.leg:SetText("|cff55dc78FPS|r  ·  |cffff40a0Addons ms|r")
    gc.fps, gc.add = {}, {}
    for i = 1, PF.HIST do
        local a = gc:CreateTexture(nil, "ARTWORK")
        a:SetTexture(T.WHITE); a:SetVertexColor(C.ok[1], C.ok[2], C.ok[3], 0.35)
        gc.fps[i] = a
        local b = gc:CreateTexture(nil, "OVERLAY")
        b:SetTexture(T.WHITE); b:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.9)
        gc.add[i] = b
    end
    gc.scale = gc:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    gc.scale:SetPoint("BOTTOMLEFT", 10, 6)

    -- rechts: Details bzw. Ruckler-Protokoll
    local dc = T.Card(p)
    self.detCard = dc
    dc.cap = dc:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    dc.cap:SetPoint("TOPLEFT", 10, -8)
    dc.cap:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
    dc.body = dc:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dc.body:SetPoint("TOPLEFT", 10, -26)
    dc.body:SetJustifyH("LEFT")
    dc.body:SetJustifyV("TOP")
    dc.body:SetSpacing(3)
    dc.close = T.Button(dc, "x", 18, 16, "quiet")
    dc.close:SetPoint("TOPRIGHT", -4, -4)
    dc.close:SetScript("OnClick", function() UI.selected = nil; UI:Refresh() end)

    -- Fusszeile
    local rep = T.Button(p, "Bericht kopieren", 130, 22, "primary")
    rep:SetPoint("BOTTOMLEFT", 16, 12)
    rep:SetScript("OnClick", function() PF.ShowReport() end)
    T.Tip(rep, "Bericht kopieren", "Alle Messwerte als Text zum Kopieren (Strg+A, Strg+C) – z. B. für Claude oder ein Forum.")
    local mk = T.Button(p, "Messpunkt setzen", 120, 22, "normal")
    mk:SetPoint("LEFT", rep, "RIGHT", 6, 0)
    mk:SetScript("OnClick", function() PF.SetMark(); UI:Refresh() end)
    T.Tip(mk, "Messpunkt setzen", "Ruckler-Zähler und die CBAS-Aufschlüsselung ab jetzt neu zählen, Protokoll leeren – z. B. vor einem Dungeon oder BG. (WoWs Durchschnitte setzt nur /reload zurück.)")
    local cb = T.Button(p, "CBAS aufschlüsseln", 140, 22, "normal")
    cb:SetPoint("LEFT", mk, "RIGHT", 6, 0)
    cb:SetScript("OnClick", function() UI.selected = (UI.selected ~= ADDON) and ADDON or nil; UI:Refresh() end)
    T.Tip(cb, "CBAS aufschlüsseln", "Zeigt rechts, welcher Teil von CBAS wie viel rechnet: Ereignisse, Tooltips, Timer, offene Fenster – mit ms je Sekunde, Anteil und Spitze.")
    self.cbasBtn = cb
    local rl = T.Button(p, "/reload", 64, 22, "quiet")
    rl:SetPoint("LEFT", cb, "RIGHT", 6, 0)
    rl:SetScript("OnClick", function() if ReloadUI then ReloadUI() end end)
    T.Tip(rl, "/reload", "Lädt die Oberfläche neu – alle Messwerte beginnen bei null.")
    self.foot = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    self.foot:SetPoint("BOTTOMRIGHT", -18, 18)
    self.foot:SetJustifyH("RIGHT")

    local acc = 0
    p:HookScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc >= 1 then acc = 0; UI:Refresh() end
    end)
    self:Layout(860, 545)
end

function UI:Layout(w, h)
    if not self.area then return end
    local T = ns.T
    self.w, self.h = w, h
    -- Kacheln
    local tw = math.floor((w - 32 - 4 * 8) / 5)
    for i = 1, 5 do
        local t = self.tiles[i]
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", 16 + (i - 1) * (tw + 8), -32)
        t:SetWidth(tw)
    end
    local rightW = math.max(260, math.min(380, math.floor(w * 0.32)))
    local listW = w - 32 - rightW - 14
    local pos, total = T.FlexCols(COLS, listW, "title", 2)
    self.colPos = pos
    local top = -32 - 56 - 12
    local n = math.max(MIN_ROWS, math.floor((h + top - 20 - 46) / ROW_H))
    for i = #self.lines + 1, n do self.makeLine(i) end
    for i, r in ipairs(self.lines) do if i > n then r:Hide() end end
    self.nRows = n
    T.ApplyCols(self.headers, self.lines, pos, 16, top, ROW_H, 3, total)
    for _, r in ipairs(self.lines) do
        r.bar:ClearAllPoints()
        r.bar:SetPoint("BOTTOMLEFT", pos[2].x + 6, 2)
        r.barMax = pos[2].w - 12
    end
    self.area:ClearAllPoints()
    self.area:SetPoint("TOPLEFT", 16, top - 20)
    self.area:SetSize(total, n * ROW_H)
    -- rechts
    local gc, dc = self.graphCard, self.detCard
    gc:ClearAllPoints()
    gc:SetPoint("TOPLEFT", w - 16 - rightW, top)
    gc:SetSize(rightW, 130)
    local gw = rightW - 20
    local bw = gw / PF.HIST
    for i = 1, PF.HIST do
        gc.fps[i]:SetWidth(math.max(1, bw))
        gc.add[i]:SetWidth(math.max(1, bw))
    end
    gc.bw, gc.gh = bw, 130 - 26 - 22
    dc:ClearAllPoints()
    dc:SetPoint("TOPLEFT", gc, "BOTTOMLEFT", 0, -10)
    dc:SetPoint("BOTTOMRIGHT", self.panel, "BOTTOMRIGHT", -16, 44)
    dc.body:SetWidth(rightW - 20)
    self:Refresh()
end

local function SortVal(r, k)
    if k == "title" then return (r.title or r.name):lower() end
    if k == "mem" then return r.mem or -1 end
    return r[k] or 0
end

function UI:Refresh()
    if not self.panel or not self.panel:IsVisible() then return end
    local T = ns.T
    local Hx, C = T.HEX, T.C
    local avail = PF.Available()
    PF.UpdateMemory()
    -- Kacheln
    local h = PF.hist
    local cur = h[#h] or {}
    local minF
    for _, e in ipairs(h) do if e.fps and (not minF or e.fps < minF) then minF = e.fps end end
    local fps = cur.fps or (GetFramerate and GetFramerate())
    local tl = self.tiles
    tl.fps.val:SetText(((fps or 0) < 30 and Hx.warn or Hx.text) .. F0(fps) .. "|r")
    tl.fps.sub:SetText("min. " .. F0(minF) .. " in 2 Min.")
    tl.net.val:SetText(F0(cur.world) .. Hx.dim .. " ms|r")
    tl.net.sub:SetText("Welt " .. F0(cur.world) .. " · Heim " .. F0(cur.home))
    local addAvg, appAvg = PF.Overall("RecentAverageTime"), PF.App("RecentAverageTime")
    if avail and addAvg then
        local share = (appAvg and appAvg > 0) and (addAvg / appAvg * 100) or nil
        tl.add.val:SetText(((addAvg >= 5 and Hx.bad) or (addAvg >= 2 and Hx.warn) or Hx.ok) .. F1(addAvg) .. " ms|r")
        tl.add.sub:SetText(share and (string.format("%.0f", share) .. " % der Bildzeit (" .. F1(appAvg) .. " ms)") or "")
    else
        tl.add.val:SetText(Hx.dim .. "–|r"); tl.add.sub:SetText("keine Messung")
    end
    local c50, c100 = PF.Overall("CountTimeOver50Ms"), PF.Overall("CountTimeOver100Ms")
    if self.markBase and PF.mark and self.markBase.t == PF.mark.t then
        c50, c100 = (c50 or 0) - self.markBase.c50, (c100 or 0) - self.markBase.c100
    elseif PF.mark then
        self.markBase = { t = PF.mark.t, c50 = c50 or 0, c100 = c100 or 0 }
        c50, c100 = 0, 0
    end
    tl.spk.val:SetText((((c50 or 0) > 20 and Hx.bad) or ((c50 or 0) > 3 and Hx.warn) or Hx.ok) .. F0(c50) .. "|r")
    tl.spk.sub:SetText("davon > 100 ms: " .. F0(c100) .. (PF.mark and " · seit Messpunkt" or " · seit Laden"))
    tl.mem.val:SetText(MB(PF.memTotal))
    tl.mem.sub:SetText(PF.memT > 0 and ("aktualisiert vor " .. math.floor(GetTime() - PF.memT) .. " s") or "im Kampf pausiert")
    self.noProf:SetShown(not avail)

    -- Tabelle
    local rows = avail and PF.Rows() or {}
    local k, desc = self.sortKey, self.sortDesc
    for _, r in ipairs(rows) do r.sv = SortVal(r, k) end
    table.sort(rows, function(a, b)
        if a.sv == b.sv then return a.name < b.name end
        if desc then return a.sv > b.sv end
        return a.sv < b.sv
    end)
    self.rows = rows
    for _, hd in ipairs(self.headers) do
        hd.fs:SetText(hd.col.label .. ((hd.col.key == k) and (desc and " v" or " ^") or ""))
    end
    self:UpdateRows()
    self:UpdateGraph()
    self:UpdateDetail()
    local secs = math.floor(GetTime() - (PF.loginT or 0))
    self.foot:SetText(#rows .. " Addons geladen · Messung seit " .. (secs >= 3600 and (math.floor(secs / 3600) .. " Std. ") or "") .. math.floor((secs % 3600) / 60) .. " Min. (/reload setzt zurück)")
end

function UI:UpdateRows()
    local Hx, C = ns.T.HEX, ns.T.C
    for i, r in ipairs(self.lines) do
        local e = i <= (self.nRows or MIN_ROWS) and self.rows[self.offset + i] or nil
        if e then
            r.name = e.name
            local st, word = PF.Verdict(e.score)
            local col = C[st] or C.dim
            r.cells[1]:SetText((e.name == ADDON and Hx.accent or "") .. e.title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. (e.name == ADDON and "|r" or ""))
            r.cells[2]:SetText("")
            r.bar:SetWidth(math.max(2, (r.barMax or 50) * math.min(1, e.score / 100)))
            r.bar:SetVertexColor(col[1], col[2], col[3], 0.9)
            r.cells[2]:SetText(string.format("|cff%02x%02x%02x%s|r", math.floor(col[1] * 255), math.floor(col[2] * 255), math.floor(col[3] * 255), word))
            r.cells[3]:SetText(F1(e.now))
            r.cells[4]:SetText(F1(e.sess))
            r.cells[5]:SetText(e.boss > 0 and F1(e.boss) or Hx.dim .. "–|r")
            r.cells[6]:SetText(((e.peak >= 100 and Hx.bad) or (e.peak >= 30 and Hx.warn) or "") .. F0(e.peak) .. "|r")
            r.cells[7]:SetText(e.c50 > 0 and (((e.c50 >= 10 and Hx.bad) or Hx.warn) .. e.c50 .. "|r") or Hx.dim .. "0|r")
            r.cells[8]:SetText(MB(e.mem))
            r.sel:SetShown(self.selected == e.name)
            r:Show()
        else
            r.name = nil
            r:Hide()
        end
    end
end

function UI:UpdateGraph()
    local gc = self.graphCard
    if not gc.bw then return end
    local h = PF.hist
    local maxA = 2
    for _, e in ipairs(h) do if e.add and e.add > maxA then maxA = e.add end end
    local maxF = 60
    for _, e in ipairs(h) do if e.fps and e.fps > maxF then maxF = e.fps end end
    local off = PF.HIST - #h
    for i = 1, PF.HIST do
        local e = h[i - off]
        local fa, ad = gc.fps[i], gc.add[i]
        fa:ClearAllPoints(); ad:ClearAllPoints()
        if e then
            local x = 10 + (i - 1) * gc.bw
            local fh = math.max(1, gc.gh * math.min(1, (e.fps or 0) / maxF))
            fa:SetPoint("BOTTOMLEFT", gc, "BOTTOMLEFT", x, 22); fa:SetHeight(fh); fa:Show()
            local ah = math.max(1, gc.gh * math.min(1, (e.add or 0) / maxA))
            ad:SetPoint("BOTTOMLEFT", gc, "BOTTOMLEFT", x, 22); ad:SetHeight(ah); ad:SetShown((e.add or 0) > 0)
        else
            fa:Hide(); ad:Hide()
        end
    end
    gc.scale:SetText("Höhe: FPS bis " .. F0(maxF) .. " · Addons bis " .. F1(maxA) .. " ms")
end

---------------------------------------------------------------------------
-- CBAS aufgeschluesselt (seit 2.49.0): welcher Teil von CBAS rechnet wie viel
-- Quelle: ns.perf (Ereignisse, Timer, Ticker, Hooks, Tooltips, laufende Fenster)
---------------------------------------------------------------------------
PF.PART = {
    Core = "Kern: Gilden & Spieler erkennen", Core2 = "Kern: Gruppe & Instanzen", People = "Spieler-Datenbank",
    ChatFlags = "Länderflaggen (Chat & Tooltip)", LFGInfo = "Flaggen in der Gruppensuche", ["LFGInfo Wächter"] = "Gruppensuche: Zeilen-Wächter",
    MobRep = "Ruf im Mob-Tooltip", Mara = "Mara-Farm (Kampf-Coach)", ["Mara-Overlay"] = "Mara-Farm: Overlay", ["Mara-Ansicht"] = "Mara-Farm: Ansicht", Raid = "Raid (Würfe, Beute, Consumables)", ["Raid-Ansicht"] = "Raid: Ansicht", ["Raid-Würfelfenster"] = "Raid: Würfelfenster", Layer = "Layer-Erkennung", Sync = "Datenaustausch mit CBAS-Nutzern", Version = "Versions-Check",
    Inspect = "Ausrüstung anderer (Betrachten)", Geierwacht = "Geierwacht (Loot-Kontrolle)", CanIHave = "Darf ich Bedarf?",
    Flipper = "Flipper", FlipAuto = "Flipper: Autopilot", FlipSnipe = "Flipper: Schnäppchen", FlipStock = "Flipper: Lager",
    Tank = "Warri: Werte", Tank2 = "Warri: Kampf", TankHUD = "Tank-Overlay", ["TankHUD Anzeige"] = "Tank-Overlay (Anzeige)",
    TankBiS = "Warri: Ausrüstung", Consumables = "Verbrauchsgüter", Hunter = "Jäger", Mage = "Mage-Dienste",
    Home = "Lage", PvP = "PvP: Rang & BG-Protokoll", Chars = "RestedXP", Tracker = "Tracker", Standards = "Minimap-Knopf & Ringe", BGAlarm = "BG-Alarm",
    Perf = "Leistung (diese Messung)", Suite = "Fenster", Einblenden = "Einblende-Animation", GuildChart = "Gildenkurve",
    GScoutUI = "GScout", ["GScout Fenster"] = "GScout: /who-Countdown", ["GScout Kachel-Puls"] = "GScout: Kachel-Puls",
    Unguilded = "GScout › Spieler", WarriUI = "Warri", FlipperUI = "Flipper", GeierwachtUI = "Geierwacht", MageUI = "Mage-Dienste",
}
function PF.PartName(label)
    if PF.PART[label] then return PF.PART[label] end
    local v = label:match("^Ansicht (.+)$")
    if v then return "Fenster " .. v end
    return label
end
-- was hinter der Art steckt (fuer den Tipp)
function PF.KindText(kind)
    kind = kind or ""
    if kind:find("^laufend") then return "läuft in jedem Bild, solange das Fenster offen ist" end
    if kind == "Tooltip" then return "bei jedem Tooltip (Mauszeiger auf Spieler/Gegenstand)" end
    if kind == "Öffnen" then return "beim Öffnen/Aktualisieren der Ansicht" end
    if kind:find("^Ticker") then return "läuft regelmäßig (" .. kind:gsub("Ticker ", "alle ") .. ")" end
    if kind == "Timer" then return "verzögerte Aufgabe" end
    if kind:find("^Hook") then return "hängt an einer Blizzard-Funktion" end
    if kind:find("NAME_PLATE") then return "bei jeder Namensplakette" end
    if kind:find("MOUSEOVER") then return "bei jedem Mauszeiger auf eine Figur" end
    if kind:find("^CHAT_MSG") then return "bei jeder Chatzeile" end
    if kind:find("COMBAT_LOG") then return "bei jedem Kampflog-Eintrag" end
    if kind:find("^UNIT_") then return "bei Änderungen an Figuren (Leben, Auren …)" end
    if kind:find("WHO") then return "bei /who-Ergebnissen" end
    if kind:find("BAG") then return "bei Änderungen in den Taschen" end
    if kind:find("AUCTION") then return "im Auktionshaus" end
    return "Ereignis " .. kind
end
function PF.Parts()
    local perf = ns.perf or { all = {} }
    local secs = math.max(1, (GetTime and GetTime() or 0) - (perf.since or 0))
    local list, total = {}, 0
    for label, p in pairs(perf.all or {}) do
        local top, topMs = nil, -1
        for k, e in pairs(p.ev or {}) do if e.ms > topMs then top, topMs = k, e.ms end end
        list[#list + 1] = { label = label, name = PF.PartName(label), ms = p.ms, n = p.n, max = p.max, maxEv = p.maxEv,
            perSec = p.ms / secs, top = top, topMs = topMs, topN = top and p.ev[top].n or 0 }
        total = total + p.ms
    end
    for _, e in ipairs(list) do e.share = total > 0 and e.ms / total or 0 end
    table.sort(list, function(a, b) return a.ms > b.ms end)
    return list, total, secs
end

function UI:CBASDetail(r)
    local T = ns.T
    local Hx = T.HEX
    local L = {}
    local st, word = PF.Verdict(r.score)
    L[#L + 1] = "Last: " .. (Hx[st] or Hx.dim) .. word .. " (" .. r.score .. "/100)|r  ·  jetzt " .. F1(r.now) .. " ms je Bild  ·  Spitze " .. F0(r.peak) .. " ms"
    local list, total, secs = PF.Parts()
    L[#L + 1] = " "
    L[#L + 1] = "Was in CBAS rechnet " .. Hx.dim .. "(seit " .. (PF.mark and "Messpunkt" or "Laden") .. ", " .. math.floor(secs / 60) .. " Min. · ms je Sekunde)|r"
    if #list == 0 then L[#L + 1] = Hx.dim .. "  noch keine Messwerte|r" end
    for i = 1, math.min(10, #list) do
        local e = list[i]
        local col = (e.perSec >= 2 or e.max >= 50) and Hx.bad or ((e.perSec >= 0.5 or e.max >= 16) and Hx.warn or "")
        L[#L + 1] = string.format("%s%d. %s|r  %s ms/s · %s %%%s", col, i, e.name, F1(e.perSec), F0(e.share * 100),
            Hx.dim .. " · " .. e.n .. "× · max " .. F1(e.max) .. " ms|r")
        if e.top and i <= 5 then
            L[#L + 1] = Hx.dim .. "      meist " .. PF.KindText(e.top) .. (e.maxEv and e.maxEv ~= e.top and ("; Spitze bei " .. e.maxEv) or "") .. "|r"
        end
    end
    local top = list[1]
    L[#L + 1] = " "
    if top and top.perSec >= 0.5 then
        L[#L + 1] = Hx.dim .. "Größter Brocken: " .. top.name .. " – " .. PF.KindText(top.top) .. ". Sag Claude Bescheid oder kopier den Bericht, dann wird genau dieser Teil leichter.|r"
    elseif top then
        L[#L + 1] = Hx.dim .. "Alle CBAS-Teile zusammen " .. F1(total / secs) .. " ms je Sekunde – unauffällig. Hohe Werte oben in der Tabelle kommen dann eher von Spitzen beim Öffnen von Fenstern.|r"
    end
    L[#L + 1] = Hx.dim .. "Hinweis: Die Leistungs-Ansicht selbst kostet etwas, solange sie offen ist („Fenster Leistung“).|r"
    return L
end

function UI:UpdateDetail()
    local T = ns.T
    local Hx = T.HEX
    local dc = self.detCard
    local name = self.selected
    if not name then
        dc.close:Hide()
        dc.cap:SetText(T.Upper("Ruckler-Protokoll"))
        local L = {}
        if #PF.log == 0 then
            L[1] = Hx.dim .. "Noch keine Ruckler über 50 ms seit " .. (PF.mark and "dem Messpunkt" or "dem Laden") .. ". Alle 5 s prüft CBAS, welches Addon neue Hänger erzeugt hat – mit Ort und Lage (Kampf, Raid, Dungeon …).|r"
            L[2] = " "
            L[3] = Hx.dim .. "Klick auf ein Addon links zeigt alle Werte und Tipps.|r"
        end
        for i = 1, math.min(#PF.log, 18) do
            local e = PF.log[i]
            L[#L + 1] = Hx.dim .. date("%H:%M:%S", e.t) .. "|r  " .. (e.n100 > 0 and Hx.bad or Hx.warn) .. (e.title or e.name):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. "|r"
                .. "  " .. e.n50 .. "× >50" .. (e.n100 > 0 and (" · " .. e.n100 .. "× >100") or "") .. (e.peak and (" · Spitze " .. F0(e.peak) .. " ms") or "")
                .. (e.ctx ~= "" and (Hx.dim .. "  (" .. e.ctx .. ")|r") or "")
        end
        dc.body:SetText(table.concat(L, "\n"))
        return
    end
    dc.close:Show()
    local r
    for _, x in ipairs(self.rows or {}) do if x.name == name then r = x end end
    if not r then self.selected = nil; return self:UpdateDetail() end
    dc.cap:SetText(T.Upper(r.title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    if name == ADDON then
        dc.body:SetText(table.concat(self:CBASDetail(r), "\n"))
        return
    end
    local st, word = PF.Verdict(r.score)
    local L = {}
    L[#L + 1] = "Last: " .. (Hx[st] or Hx.dim) .. word .. " (" .. r.score .. "/100)|r"
    L[#L + 1] = " "
    L[#L + 1] = "Ø je Bild jetzt: " .. F1(r.now) .. " ms" .. Hx.dim .. "  (" .. string.format("%.0f", r.share * 100) .. " % aller Addons)|r"
    L[#L + 1] = "Ø seit Laden: " .. F1(r.sess) .. " ms" .. Hx.dim .. "  = " .. string.format("%.1f", r.sess / 16.7 * 100):gsub("%.", ",") .. " % eines Bildes bei 60 FPS|r"
    L[#L + 1] = "Ø im Bosskampf: " .. (r.boss > 0 and (F1(r.boss) .. " ms") or (Hx.dim .. "noch kein Boss|r"))
    L[#L + 1] = "Letztes Bild: " .. F1(PF.Metric(name, "LastTime")) .. " ms · Spitze: " .. F0(r.peak) .. " ms"
    L[#L + 1] = " "
    local cnt = {}
    for _, key in ipairs({ "1", "5", "10", "50", "100", "500", "1000" }) do
        local v = PF.Metric(name, "CountTimeOver" .. key .. "Ms")
        if v then cnt[#cnt + 1] = ">" .. key .. ": " .. (v > 0 and v or (Hx.dim .. "0|r")) end
    end
    L[#L + 1] = "Bilder über … ms (seit Laden):"
    L[#L + 1] = "  " .. table.concat(cnt, "  ")
    L[#L + 1] = "Speicher: " .. MB(r.mem)
    if name == ADDON and ns.perf then
        local list = {}
        for label, p in pairs(ns.perf.all) do list[#list + 1] = { label = label, p = p } end
        table.sort(list, function(a, b) return a.p.ms > b.p.ms end)
        if #list > 0 then
            L[#L + 1] = " "
            L[#L + 1] = "CBAS intern (Ereignisse, gesamt):"
            for i = 1, math.min(5, #list) do
                local p = list[i].p
                L[#L + 1] = "  " .. list[i].label .. " " .. F0(p.ms) .. " ms · " .. p.n .. "× · max " .. F1(p.max) .. (p.maxEv and (Hx.dim .. " (" .. p.maxEv .. ")|r") or "")
            end
        end
    end
    L[#L + 1] = " "
    L[#L + 1] = Hx.dim .. PF.Tip(r) .. "|r"
    dc.body:SetText(table.concat(L, "\n"))
end

-- kurzer Tipp je Lage
function PF.Tip(r)
    if r.boss > r.sess * 2 and r.boss > 0.5 then return "Im Bosskampf deutlich teurer – typisch für Boss-Warnungen und Schadensmesser. Optionen dort reduzieren (z. B. weniger Leisten, kein Aufzeichnen fremder Gruppen)." end
    if r.c50 >= 10 then return "Viele einzelne Hänger: das Addon rechnet ab und zu sehr viel auf einmal (z. B. beim Öffnen eines Fensters, Scannen, Laden von Daten). Prüf, wann es passiert – das Ruckler-Protokoll zeigt Uhrzeit und Ort." end
    if r.sess >= 1 then return "Hohe Dauerlast in jedem Bild. Wenn du es nicht ständig brauchst: abschalten oder Funktionen (Leisten, Namensplaketten, Animationen) reduzieren." end
    if (r.mem or 0) > 50 * 1024 then return "Viel Speicher. Allein kein Problem – wächst er aber ständig, räumt WoW öfter auf und das ruckelt." end
    if r.score < 5 then return "Unauffällig – an diesem Addon liegt es nicht." end
    return "Leicht spürbar. Erst kümmern, wenn mehrere Addons so aussehen oder die Bildrate unter 30 fällt."
end

-- Text-Bericht
function PF.ShowReport()
    local lines = {}
    local h = PF.hist[#PF.hist] or {}
    lines[#lines + 1] = "CBAS Leistungsbericht · " .. date("%d.%m.%Y %H:%M") .. " · CBAS " .. (ns.VERSION or "?")
    lines[#lines + 1] = string.format("FPS %s · Welt %s ms · Heim %s ms · Addons je Bild %s ms von %s ms · Ruckler >50ms %s (>100ms %s) · Addon-Speicher %s",
        F0(h.fps), F0(h.world), F0(h.home), F1(PF.Overall("RecentAverageTime")), F1(PF.App("RecentAverageTime")),
        F0(PF.Overall("CountTimeOver50Ms")), F0(PF.Overall("CountTimeOver100Ms")), MB(PF.memTotal))
    lines[#lines + 1] = "Ort: " .. Ctx() .. " · Messung seit " .. math.floor((GetTime() - (PF.loginT or GetTime())) / 60) .. " Min."
        .. (PF.mark and (" · Ruckler-Spalten seit Messpunkt vor " .. math.floor((GetTime() - PF.mark.t) / 60) .. " Min.") or "")
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Addon\tLast\tJetzt ms\tØ ms\tBoss ms\tSpitze ms\t>10ms\t>50ms\t>100ms\tSpeicher"
    local rows = PF.Rows()
    table.sort(rows, function(a, b) return a.score > b.score end)
    for _, r in ipairs(rows) do
        lines[#lines + 1] = table.concat({ r.name, r.score, F1(r.now), F1(r.sess), F1(r.boss), F0(r.peak), r.c10, r.c50, r.c100, MB(r.mem) }, "\t")
    end
    -- CBAS aufgeschluesselt (fuer Claude: genau hier sieht man, welcher Teil zu viel rechnet)
    local parts, _, secs = PF.Parts()
    if #parts > 0 then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "CBAS-Teile seit " .. math.floor(secs / 60) .. " Min.:"
        lines[#lines + 1] = "Teil\tKennung\tms/s\tAnteil %\tAufrufe\tgesamt ms\tmax ms\tbei max\tmeist"
        for i = 1, math.min(20, #parts) do
            local e = parts[i]
            lines[#lines + 1] = table.concat({ e.name, e.label, F1(e.perSec), F0(e.share * 100), e.n, F0(e.ms), F1(e.max), e.maxEv or "", e.top or "" }, "\t")
        end
    end
    if #PF.log > 0 then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "Ruckler-Protokoll:"
        for _, e in ipairs(PF.log) do
            lines[#lines + 1] = date("%H:%M:%S", e.t) .. "\t" .. e.name .. "\t>50ms " .. e.n50 .. "\t>100ms " .. e.n100 .. (e.peak and ("\tSpitze " .. F0(e.peak)) or "") .. "\t" .. (e.ctx or "")
        end
    end
    if ns.UI and ns.UI.ShowExport then
        ns.UI:ShowExport("CBAS Leistungsbericht – Strg+A, Strg+C", table.concat(lines, "\n"))
    end
    return lines
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
if ns.TimeFrame then ns.TimeFrame(ev, "Perf") end
ev:SetScript("OnEvent", function(_, e)
    if ns.Off and ns.Off(e) then return end
    PF.loginT = GetTime()
    if C_Timer and C_Timer.NewTicker then ns.NewTicker("Perf", 1, function() pcall(PF.Sample) end) end
end)

ns.Suite:RegisterModule({
    id = "perf",
    name = "Leistung",
    icon = "Interface\\Icons\\INV_Misc_PocketWatch_01",
    desc = "Welche Addons dein Spiel bremsen: Rechenzeit je Bild, Ruckler, Spitzen, Speicher, Bildrate, Latenz",
    create = function(p) UI:Create(p) end,
    onShow = function() PF.UpdateMemory(true); UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})
