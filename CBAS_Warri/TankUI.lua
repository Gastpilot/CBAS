-- CBAS - Tank-Helfer: Oberflaeche
-- Uebersicht: oben das Urteil (Krit-immun? Unschmetterbar?) + Gegner-Stufe,
-- links die Kampftafel (normal / mit Schildblock) und die Grenzen,
-- rechts alle Werte und die Checkliste "Bereit?".
-- Ausruestung: jeder Platz mit Tank-Werten, Verzauberung und Haltbarkeit.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Tank
local UI = {}
TK.UI = UI
local unpack = unpack or table.unpack

local SEG = {
    { key = "miss",  name = "Verfehlt",   col = { 0.55, 0.58, 0.64 } },
    { key = "dodge", name = "Ausgewichen", col = { 0.33, 0.86, 0.47 } },
    { key = "parry", name = "Pariert",    col = { 0.25, 0.75, 0.85 } },
    { key = "block", name = "Geblockt",   col = { 0.35, 0.55, 1.00 } },
    { key = "crit",  name = "Kritisch",   col = { 1.00, 0.33, 0.33 } },
    { key = "crush", name = "Schmetterschlag", col = { 1.00, 0.60, 0.15 } },
    { key = "hit",   name = "Normaler Treffer", col = { 0.85, 0.85, 0.88 } },
}
local LEVELS = { { 3, "Boss" }, { 2, "+2" }, { 1, "+1" }, { 0, "gleich" } }
local BAR_W = 400
local LX, LW = 16, 410
local RX, RW = 446, 398

local function Small(p, font, r, g, b)
    local fs = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    if r then fs:SetTextColor(r, g, b) end
    return fs
end

local function Bar(p, y, label)
    local T = ns.T
    local f = CreateFrame("Frame", nil, p)
    f:SetSize(BAR_W, 16)
    f:SetPoint("TOPLEFT", LX, y)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(T.WHITE)
    bg:SetAllPoints()
    bg:SetVertexColor(1, 1, 1, 0.05)
    f.segs = {}
    for i, s in ipairs(SEG) do
        local t = f:CreateTexture(nil, "ARTWORK")
        t:SetTexture(T.WHITE)
        t:SetHeight(16)
        t:SetVertexColor(s.col[1], s.col[2], s.col[3], 0.9)
        f.segs[i] = t
    end
    local lb = Small(p, "GameFontDisableSmall")
    lb:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 3)
    lb:SetText(label)
    f.label = lb
    local tail = Small(p, "GameFontHighlightSmall")
    tail:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, 3)
    tail:SetJustifyH("RIGHT")
    f.tail = tail
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(s)
        if not s.t then return end
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        GameTooltip:SetText(s.label:GetText(), 1, 1, 1)
        for _, sg in ipairs(SEG) do
            local v = s.t[sg.key] or 0
            local raw = s.t.raw[sg.key]
            local txt = TK.Pct(v, 2)
            if raw and raw > v + 0.005 then txt = txt .. " (verdrängt von " .. TK.Pct(raw, 2) .. ")" end
            GameTooltip:AddDoubleLine(sg.name, txt, sg.col[1], sg.col[2], sg.col[3], 1, 1, 1)
        end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", GameTooltip_Hide)
    return f
end

local function FillBar(f, t)
    f.t = t
    local x = 0
    for i, s in ipairs(SEG) do
        local w = BAR_W * (t[s.key] or 0) / 100
        local seg = f.segs[i]
        seg:ClearAllPoints()
        if w >= 0.5 then
            seg:SetPoint("TOPLEFT", f, "TOPLEFT", x, 0)
            seg:SetWidth(w)
            seg:Show()
        else
            seg:Hide()
        end
        x = x + w
    end
end

local function StateColor(state)
    local C = ns.T.C
    return (state == "ok" and C.ok) or (state == "warn" and C.warn) or (state == "bad" and C.bad) or C.dim
end

local function Icon(state)
    if state == "ok" then return "|TInterface\\RaidFrame\\ReadyCheck-Ready:13|t" end
    if state == "bad" then return "|TInterface\\RaidFrame\\ReadyCheck-NotReady:13|t" end
    if state == "warn" then return "|TInterface\\RaidFrame\\ReadyCheck-Waiting:13|t" end
    return "|TInterface\\Common\\Indicator-Gray:13|t"
end

---------------------------------------------------------------------------
-- Uebersicht
---------------------------------------------------------------------------
function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C

    -- Urteil
    local card = T.Card(p)
    card:SetPoint("TOPLEFT", 16, -36)
    card:SetSize(828, 70)
    local cap = Small(card, "GameFontNormalSmall", C.accentHi[1], C.accentHi[2], C.accentHi[3])
    cap:SetPoint("TOPLEFT", 18, -12)
    self.cap = cap
    local head = card:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    head:SetPoint("TOPLEFT", 18, -28)
    head:SetPoint("RIGHT", -300, 0)
    head:SetJustifyH("LEFT")
    head:SetWordWrap(false)
    self.head = head
    local sub = Small(card, "GameFontHighlightSmall", C.dim[1], C.dim[2], C.dim[3])
    sub:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -4)
    sub:SetPoint("RIGHT", -300, 0)
    sub:SetWordWrap(false)
    self.sub = sub
    local gl = Small(card, "GameFontDisableSmall")
    gl:SetPoint("TOPRIGHT", -18, -12)
    gl:SetJustifyH("RIGHT")
    gl:SetText("Gegner")
    self.lvlBtns = {}
    local prev
    for i = #LEVELS, 1, -1 do
        local lv = LEVELS[i]
        local b = T.Button(card, lv[2], lv[1] == 3 and 70 or 56, 24, "normal")
        if prev then b:SetPoint("RIGHT", prev, "LEFT", -4, 0) else b:SetPoint("TOPRIGHT", -18, -30) end
        b:SetScript("OnClick", function() TK.db().diff = lv[1]; TK.Dirty(); UI:Refresh() end)
        T.Tip(b, lv[1] == 3 and "Boss / Raid (Stufe +3)" or ("Gegner " .. (lv[1] == 0 and "gleicher Stufe" or ("Stufe +" .. lv[1]))),
            lv[1] == 3 and "Raid-Bosse zählen als Stufe 63. Dafür gelten die bekannten Grenzen (440 Verteidigung)." or "Trash und Dungeons: die Grenzen sind niedriger.")
        b.diff = lv[1]
        self.lvlBtns[#self.lvlBtns + 1] = b
        prev = b
    end

    -- Kampftafel
    local h1 = T.Section(p, "Kampftafel – was dich von vorn trifft", LW)
    h1:SetPoint("TOPLEFT", LX, -122)
    self.bar0 = Bar(p, -158, "Normal")
    self.bar1 = Bar(p, -196, "Mit Schildblock (+" .. TK.SHIELD_BLOCK .. " % Blocken)")
    self.legend = {}
    for i, s in ipairs(SEG) do
        local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
        local fs = Small(p, "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", LX + col * 205, -220 - row * 15)
        fs:SetWidth(200)
        self.legend[i] = fs
    end

    -- Grenzen
    local h2 = T.Section(p, "Grenzen", LW)
    h2:SetPoint("TOPLEFT", LX, -290)
    self.bp = {}
    for i = 1, 7 do
        local r = CreateFrame("Frame", nil, p)
        r:SetSize(LW, 30)
        r:SetPoint("TOPLEFT", LX, -306 - (i - 1) * 31)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(T.WHITE)
        bg:SetAllPoints()
        bg:SetVertexColor(1, 1, 1, 0.025)
        local bar = r:CreateTexture(nil, "ARTWORK")
        bar:SetTexture(T.WHITE)
        bar:SetWidth(3)
        bar:SetPoint("TOPLEFT")
        bar:SetPoint("BOTTOMLEFT")
        r.bar = bar
        r.name = Small(r, "GameFontHighlight")
        r.name:SetPoint("TOPLEFT", 10, -3)
        r.name:SetWidth(200)
        r.val = Small(r, "GameFontHighlight")
        r.val:SetPoint("TOPRIGHT", -8, -3)
        r.val:SetJustifyH("RIGHT")
        r.note = Small(r, "GameFontDisableSmall")
        r.note:SetPoint("TOPLEFT", 10, -17)
        r.note:SetPoint("RIGHT", -8, 0)
        r.note:SetWordWrap(false)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            if not s.e then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            GameTooltip:SetText(s.e.name, 1, 1, 1)
            GameTooltip:AddDoubleLine("Jetzt", s.e.now, C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
            GameTooltip:AddDoubleLine("Grenze", s.e.goal, C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(s.e.why, C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        self.bp[i] = r
    end

    -- Werte
    local wc = T.Card(p)
    wc:SetPoint("TOPLEFT", RX, -122)
    wc:SetSize(RW, 232)
    local wh = Small(wc, "GameFontNormalSmall", C.accentHi[1], C.accentHi[2], C.accentHi[3])
    wh:SetPoint("TOPLEFT", 14, -10)
    wh:SetText(T.Upper("Deine Werte"))
    self.vals = {}
    for i = 1, 26 do
        local col, row = math.floor((i - 1) / 13), (i - 1) % 13
        local fs = Small(wc, col == 0 and "GameFontDisableSmall" or "GameFontHighlightSmall")
        if col == 0 then fs:SetPoint("TOPLEFT", 14, -28 - row * 15) fs:SetWidth(170)
        else fs:SetPoint("TOPRIGHT", -14, -28 - row * 15) fs:SetJustifyH("RIGHT") fs:SetWidth(200) end
        self.vals[i] = fs
    end

    -- Bereit?
    local rc = T.Card(p)
    rc:SetPoint("TOPLEFT", RX, -364)
    rc:SetSize(RW, 160)
    local rh = Small(rc, "GameFontNormalSmall", C.accentHi[1], C.accentHi[2], C.accentHi[3])
    rh:SetPoint("TOPLEFT", 14, -10)
    rh:SetText(T.Upper("Bereit zum Tanken?"))
    self.ready = {}
    for i = 1, 9 do
        local r = CreateFrame("Frame", nil, rc)
        r:SetSize(RW - 28, 14)
        r:SetPoint("TOPLEFT", 14, -28 - (i - 1) * 14)
        r.fs = Small(r, "GameFontHighlightSmall")
        r.fs:SetAllPoints()
        r.fs:SetWordWrap(false)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            if not (s.e and s.e.tip) then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            GameTooltip:SetText(s.e.text, 1, 1, 1)
            GameTooltip:AddLine(s.e.tip, C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        self.ready[i] = r
    end

    -- nur bei offener Ansicht jede Sekunde neu
    local acc = 0
    p:HookScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc >= 1 then acc = 0; UI:Refresh() end
    end)
end

function UI:Refresh()
    if not self.panel then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local s = TK.Stats()
    local L = TK.TargetLevel(s)
    local diff = TK.db().diff
    local bps, t0, t1 = TK.Breakpoints(s, L)
    self.s, self.L = s, L

    for _, b in ipairs(self.lvlBtns) do T.SetActive(b, b.diff == diff) end
    self.cap:SetText(T.Upper("Gegner Stufe " .. L .. (diff == 3 and " (Boss)" or "")))
    local defGoal = 5 * L + 125
    if not s.shield then
        self.head:SetText(Hx.bad .. "Kein Schild angelegt|r")
    elseif s.def < defGoal then
        self.head:SetText(Hx.warn .. "Noch " .. TK.Num(defGoal - s.def) .. " Verteidigung|r bis krit-immun")
    elseif t0.avoid >= 100 then
        self.head:SetText(Hx.ok .. "Krit-immun und unschmetterbar|r")
    elseif t1.avoid >= 100 or L - s.level < 3 then
        self.head:SetText(Hx.ok .. "Krit-immun|r" .. (L - s.level >= 3 and (Hx.dim .. " · unschmetterbar mit Schildblock|r") or ""))
    else
        self.head:SetText(Hx.ok .. "Krit-immun|r" .. Hx.warn .. " · Schmetterschläge möglich|r")
    end
    local dr = TK.ArmorDR(s.armor, L)
    local eh = s.hp / math.max(0.25, 1 - dr / 100)
    self.sub:SetText(string.format("Leben %s · effektiv %s · getroffen %s (krit. %s, Schmetterschlag %s)",
        TK.Num(s.hp), TK.Num(eh), TK.Pct(t0.hit + t0.crit + t0.crush), TK.Pct(t0.crit), TK.Pct(t0.crush)))

    FillBar(self.bar0, t0)
    FillBar(self.bar1, t1)
    self.bar0.tail:SetText("vermieden/geblockt " .. TK.Pct(math.min(100, t0.avoid)))
    self.bar1.tail:SetText("vermieden/geblockt " .. TK.Pct(math.min(100, t1.avoid)))
    for i, sg in ipairs(SEG) do
        self.legend[i]:SetText(string.format("|T%s:10:10:0:0:8:8:0:8:0:8:%d:%d:%d|t ", T.WHITE, math.floor(sg.col[1] * 255), math.floor(sg.col[2] * 255), math.floor(sg.col[3] * 255)) .. sg.name .. "  " .. Hx.dim .. TK.Pct(t0[sg.key] or 0) .. "|r")
    end

    for i, r in ipairs(self.bp) do
        local e = bps[i]
        r.e = e
        if e then
            local col = e.info and C.dim or (e.ok and C.ok) or (e.partial and C.warn) or C.bad
            r.bar:SetVertexColor(col[1], col[2], col[3], 1)
            r.name:SetText(e.name)
            r.val:SetText(e.now .. Hx.dim .. "  /  " .. e.goal .. "|r")
            local nc = e.info and Hx.dim or (e.ok and Hx.ok or (e.partial and Hx.warn or Hx.bad))
            r.note:SetText(nc .. e.miss .. "|r")
            r:Show()
        else
            r:Hide()
        end
    end

    local P = s.level
    local o = TK.Offense(L, P)
    local lines = {
        { "Leben", TK.Num(s.hp) },
        { "Effektives Leben (Schläge)", TK.Num(eh) },
        { "Ausdauer", TK.Num(s.sta) },
        { "Rüstung", TK.Num(s.armor) .. Hx.dim .. "  (" .. TK.Pct(dr) .. " weniger)|r" },
        { "Verteidigung", TK.Num(s.def) .. Hx.dim .. "  (" .. TK.Num(s.defBase) .. " + " .. TK.Num(s.defMod) .. ")|r" },
        { "Ausweichen", TK.Pct(s.dodge, 2) .. Hx.dim .. "  (Boss " .. TK.Pct(t0.raw.dodge, 2) .. ")|r" },
        { "Parieren", TK.Pct(s.parry, 2) .. Hx.dim .. "  (Boss " .. TK.Pct(t0.raw.parry, 2) .. ")|r" },
        { "Blocken", s.shield and (TK.Pct(s.block, 2) .. Hx.dim .. "  (Boss " .. TK.Pct(t0.raw.block, 2) .. ")|r") or (Hx.bad .. "kein Schild|r") },
        { "Blockwert", s.blockValue and TK.Num(s.blockValue) or "–" },
        { "Gegner verfehlt dich", TK.Pct(t0.raw.miss, 2) },
        { "Trefferchance", TK.Pct(s.hit) .. Hx.dim .. "  / " .. TK.Pct(o.miss) .. "|r" },
        { "Waffenkunde", TK.Pct(s.exp) .. Hx.dim .. "  / " .. TK.Pct(o.dodge) .. " · " .. TK.Pct(o.parry) .. "|r" },
        { "Krit · Angriffskraft", TK.Pct(s.crit, 2) .. Hx.dim .. " · |r" .. TK.Num(s.ap) },
    }
    for i = 1, 13 do
        local l = lines[i]
        self.vals[i]:SetText(l and l[1] or "")
        self.vals[13 + i]:SetText(l and l[2] or "")
    end

    local ready = TK.Ready(s)
    for i, r in ipairs(self.ready) do
        local e = ready[i]
        r.e = e
        if e then
            local col = StateColor(e.state)
            r.fs:SetText(Icon(e.state) .. " " .. e.text)
            r.fs:SetTextColor(col == C.dim and C.dim[1] or 0.93, col == C.dim and C.dim[2] or 0.93, col == C.dim and C.dim[3] or 0.95)
            r:Show()
        else
            r:Hide()
        end
    end
end

---------------------------------------------------------------------------
-- Ausruestung
---------------------------------------------------------------------------
local G = {}
G.__index = G
local function NewGear(role)
    return setmetatable({ role = role }, G)
end
UI.G = NewGear("tank")
UI.FG = NewGear("fury")
UI.NewGear = NewGear
UI.GEARS = { UI.G, UI.FG }
local QCOL = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000", "e6cc80", "00ccff" }

-- Spalten (Breiten zusammen = 820, per Ziehen an den Kanten verstellbar)
G.COLS = {
    { key = "slot",  title = "Platz",      w = 62,  font = "GameFontDisableSmall" },
    { key = "item",  title = "Getragen",   w = 166 },
    { key = "rank",  title = "Rang",       w = 54 },
    { key = "ilvl",  title = "St.",        w = 26 },
    { key = "ench",  title = "Verzauberung", w = 216 },
    { key = "bis",   title = "Ziel",       w = 194 },
    { key = "gain",  title = "Gewinn",     w = 58 },
    { key = "dur",   title = "Halt.",      w = 44 },
}
local COL_MIN, COL_X0 = 22, 8

function G:ColKey()
    local R = TK.ROLES[self.role]
    if R then return R.colKey or (self.role .. "cols") end
    return self.role == "fury" and "fcols" or "cols"
end
function G:Widths()
    local saved = TK.db()[self:ColKey()]
    local w = {}
    local sum, n = 0, #G.COLS
    for i, c in ipairs(G.COLS) do
        w[i] = (type(saved) == "table" and tonumber(saved[c.key])) or c.w
        sum = sum + w[i]
    end
    if math.abs(sum - 820) > 1 then for i, c in ipairs(G.COLS) do w[i] = c.w end end
    return w
end

-- alle Spalten neu setzen (Kopf, Kanten, Zeilen)
function G:Layout()
    local w = self:Widths()
    local x = COL_X0
    for i, c in ipairs(G.COLS) do
        local h = self.heads[i]
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", self.panel, "TOPLEFT", 16 + x, -58)
        h:SetWidth(w[i] - 4)
        for _, r in ipairs(self.rows) do
            local fs = r[c.key]
            fs:ClearAllPoints()
            fs:SetPoint("LEFT", r, "LEFT", x, 0)
            fs:SetWidth(w[i] - 4)
        end
        if c.key == "ench" then
            -- Mausfläche über der Verzauberung: was drauf ist, was empfohlen ist, Materialien
            for _, r in ipairs(self.rows) do
                if r.hitEnch then
                    r.hitEnch:ClearAllPoints()
                    r.hitEnch:SetPoint("TOPLEFT", r, "TOPLEFT", x, 0)
                    r.hitEnch:SetSize(w[i], 22)
                end
            end
        end
        if c.key == "bis" then
            -- Mausfläche über Ziel + Gewinn: zeigt das Ziel-Teil statt des getragenen
            local gw = w[i]
            for j = i + 1, #G.COLS do if G.COLS[j].key == "gain" then gw = gw + w[j] end end
            for _, r in ipairs(self.rows) do
                if r.hitBis then
                    r.hitBis:ClearAllPoints()
                    r.hitBis:SetPoint("TOPLEFT", r, "TOPLEFT", x, 0)
                    r.hitBis:SetSize(gw, 22)
                end
            end
        end
        x = x + w[i]
        local g = self.grips[i]
        if g then
            g:ClearAllPoints()
            g:SetPoint("TOPLEFT", self.panel, "TOPLEFT", 16 + x - 4, -54)
        end
    end
end

function G:Create(p)
    if self.panel then return end
    local me = self
    local role = self.role
    self.panel = p
    local T = ns.T
    local C = T.C
    local top = Small(p, "GameFontHighlightSmall", C.dim[1], C.dim[2], C.dim[3])
    top:SetPoint("TOPLEFT", 16, -38)
    top:SetPoint("RIGHT", -(#TK.FocusOrder(role) * 82 + 16), 0)
    local nf = #TK.FocusOrder(role)
    self.focusBtns = TK.FocusButtons(p, 828 + 16 - nf * 82 + 4, -34, 78, role)
    local R = TK.ROLES[role]
    self.top = top
    top:SetText("Rang = wo dein Teil in der Pre-BiS-Liste steht (– = nicht drin). Ziel = bestes Teil der Liste, das dir noch fehlt. Gewinn = Punkte der Ausrichtung mehr als jetzt. Quelle: " .. ((R and R.source) or (role == "fury" and TK.BIS_SOURCE_FURY or TK.BIS_SOURCE)) .. ".")
    top:SetWordWrap(true)
    self.heads, self.grips = {}, {}
    for i, c in ipairs(G.COLS) do
        local fs = Small(p, "GameFontNormalSmall", C.accentHi[1], C.accentHi[2], C.accentHi[3])
        fs:SetText(T.Upper((c.key == "stats" and R and R.statsTitle) or c.title))
        fs:SetWordWrap(false)
        self.heads[i] = fs
        if i < #G.COLS then
            -- Kante zwischen Spalte i und i+1: ziehen = links breiter, rechts schmaler
            local g = CreateFrame("Frame", nil, p)
            g:SetSize(8, 16 + #TK.SlotsFor(role) * 23)
            local lv = p.GetFrameLevel and p:GetFrameLevel()
            g:SetFrameLevel((type(lv) == "number" and lv or 1) + 20)
            local ln = g:CreateTexture(nil, "OVERLAY")
            ln:SetTexture(T.WHITE)
            ln:SetWidth(1)
            ln:SetPoint("TOP", 0, 0)
            ln:SetPoint("BOTTOM", 0, 0)
            ln:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0)
            g.ln = ln
            g:EnableMouse(true)
            g:SetScript("OnEnter", function(s)
                s.ln:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.8)
                GameTooltip:SetOwner(s, "ANCHOR_TOP")
                GameTooltip:SetText("Spaltenbreite", 1, 1, 1)
                GameTooltip:AddLine("Ziehen: „" .. c.title .. "“ breiter/schmaler. Doppelklick: alle Breiten zurücksetzen.", C.dim[1], C.dim[2], C.dim[3], true)
                GameTooltip:Show()
            end)
            local drag, lastDown
            g:SetScript("OnLeave", function(s)
                if not drag then s.ln:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0) end
                GameTooltip_Hide()
            end)
            g:SetScript("OnMouseDown", function(s, btn)
                if btn ~= "LeftButton" then return end
                local now = GetTime and GetTime() or 0
                if lastDown and now - lastDown < 0.35 then
                    TK.db()[me:ColKey()] = nil
                    lastDown = nil
                    me:Layout()
                    return
                end
                lastDown = now
                local w = me:Widths()
                local cx = GetCursorPosition and GetCursorPosition() or 0
                drag = { x = cx, a = w[i], b = w[i + 1], w = w }
                GameTooltip_Hide()
            end)
            g:SetScript("OnMouseUp", function(s)
                if not drag then return end
                local t = {}
                for k, col in ipairs(G.COLS) do t[col.key] = drag.w[k] end
                TK.db()[me:ColKey()] = t
                drag = nil
                if not (s.IsMouseOver and s:IsMouseOver()) then s.ln:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0) end
            end)
            g:SetScript("OnUpdate", function(s)
                local d = drag
                if not d then return end
                local cx = GetCursorPosition and GetCursorPosition() or d.x
                local sc = (s.GetEffectiveScale and tonumber(s:GetEffectiveScale())) or 1
                local dx = (cx - d.x) / sc
                dx = math.max(COL_MIN - d.a, math.min(d.b - COL_MIN, dx))
                d.w[i] = math.floor(d.a + dx + 0.5)
                d.w[i + 1] = d.a + d.b - d.w[i]
                local t = {}
                for k, col in ipairs(G.COLS) do t[col.key] = d.w[k] end
                TK.db()[me:ColKey()] = t
                me:Layout()
            end)
            self.grips[i] = g
        end
    end
    self.rows = {}
    for i = 1, #TK.SlotsFor(role) do
        local r = CreateFrame("Button", nil, p)
        r:SetSize(828, 22)
        r:SetPoint("TOPLEFT", 16, -74 - (i - 1) * 23)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(T.WHITE)
        bg:SetAllPoints()
        bg:SetVertexColor(1, 1, 1, i % 2 == 0 and 0.025 or 0)
        local rk = r:CreateTexture(nil, "ARTWORK")
        rk:SetTexture(T.WHITE)
        rk:SetWidth(3)
        rk:SetPoint("TOPLEFT")
        rk:SetPoint("BOTTOMLEFT")
        r.rk = rk
        for _, c in ipairs(G.COLS) do
            local fs = Small(r, c.font or "GameFontHighlightSmall")
            fs:SetWordWrap(false)
            r[c.key] = fs
        end
        local hb = CreateFrame("Frame", nil, r)
        hb:EnableMouse(true)
        hb:SetScript("OnEnter", function(s) me:TargetTip(s, r) end)
        hb:SetScript("OnLeave", GameTooltip_Hide)
        r.hitBis = hb
        local he = CreateFrame("Frame", nil, r)
        he:EnableMouse(true)
        he:SetScript("OnEnter", function(s) me:EnchTip(s, r) end)
        he:SetScript("OnLeave", GameTooltip_Hide)
        r.hitEnch = he
        r:SetScript("OnEnter", function(s)
            if not s.r then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            if s.r.link and GameTooltip.SetInventoryItem then
                GameTooltip:SetInventoryItem("player", s.r.slot.id)
            else
                GameTooltip:SetText(s.r.slot.name .. ": leer", 1, 1, 1)
            end
            local eb = TK.EnchRec(me.role, s.r.slot.id)
            if eb and not eb.none then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Verzauberung: " .. eb.short .. " (" .. eb.name .. ") – Maus auf die Spalte zeigt die Materialien", C.dim[1], C.dim[2], C.dim[3], true)
            elseif s.r.slot.tip then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Verzauberung (klassische Wahl): " .. s.r.slot.tip, C.dim[1], C.dim[2], C.dim[3], true)
            end
            local u = s.u
            local list = u and TK.ListFor(u.key, u.role)
            if list then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Pre-BiS-Liste " .. s.r.slot.name .. " (› = getragen):", C.accentHi[1], C.accentHi[2], C.accentHi[3])
                if u.rank == 0 then GameTooltip:AddLine("Dein Teil steht nicht in der Liste.", C.dim[1], C.dim[2], C.dim[3]) end
                for _, e in ipairs(list) do
                    local col = TK.RankColor(e[1])
                    local mark = (e[2] == u.id) and "› " or "   "
                    GameTooltip:AddDoubleLine(mark .. TK.RankText(e[1]) .. ": " .. TK.NameOf(e), TK.Src(e[4]), col[1], col[2], col[3], C.dim[1], C.dim[2], C.dim[3])
                end
                if u.cand then
                    GameTooltip:AddLine(" ")
                    if u.exact then
                        GameTooltip:AddLine(string.format("Ziel (%s): %s – %+d Punkte.", TK.FocusTable(u.role)[u.focus].name, TK.NameOf(u.cand), math.floor(u.gain + 0.5)), C.accentHi[1], C.accentHi[2], C.accentHi[3], true)
                        if u.focus ~= "wowhead" and u.focus ~= "wowtbc" then GameTooltip:AddLine((TK.ROLES[u.role] and TK.ROLES[u.role].capsText) or u.role == "fury" and "Bewertet bis zu deinen Caps (Treffer 8 %, Auto-Angriffe 27 %, Waffenkunde 6,5 %)." or "Bewertet bis zu deinen Caps (Verteidigung krit-immun, Treffer-Cap).", C.dim[1], C.dim[2], C.dim[3], true) end
                    elseif u.pending then
                        GameTooltip:AddLine("Ziel vorerst nach Wowhead-Reihenfolge – das Spiel lädt noch Werte der Listen-Teile.", C.dim[1], C.dim[2], C.dim[3], true)
                    elseif u.odd then
                        GameTooltip:AddLine("Ziel: " .. TK.NameOf(u.cand) .. ". Wowhead stuft es höher ein, aber aus den gelesenen Werten ergibt sich kein Plus – vermutlich fehlen Werte (z. B. „Anlegen:“-Effekte wie Verteidigung). Die Reihenfolge der Liste gilt.", C.warn[1], C.warn[2], C.warn[3], true)
                    else
                        GameTooltip:AddLine("Ziel: " .. TK.NameOf(u.cand) .. ". Den Gewinn zeigt CBAS, sobald das Spiel die Werte des Teils geladen hat.", C.dim[1], C.dim[2], C.dim[3], true)
                    end
                end
            end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        self.rows[i] = r
    end
    self:Layout()
    local sum = Small(p, "GameFontHighlight")
    sum:SetPoint("TOPLEFT", 16, -74 - #TK.SlotsFor(role) * 23 - 8)
    sum:SetPoint("RIGHT", -16, 0)
    self.sum = sum
end

-- Tooltip über der Ziel-Spalte: das Ziel-Teil selbst (Werte aus dem Spiel), dazu Rang, Quelle, Gewinn
function G:TargetTip(owner, r)
    local u = r.u
    if not (u and u.cand and (u.rank or 0) < 5) then
        local f = r.GetScript and r:GetScript("OnEnter")
        if f then f(r) end
        return
    end
    local C = ns.T.C
    local e = u.cand
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local ok = e[2] and GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, e[2])
    if not ok then GameTooltip:SetText(TK.NameOf(e), 1, 1, 1) end
    GameTooltip:AddLine(" ")
    local slot = r.r and r.r.slot and r.r.slot.name or ""
    GameTooltip:AddLine("CBAS-Ziel " .. slot .. ": " .. TK.RankText(e[1]), C.accentHi[1], C.accentHi[2], C.accentHi[3])
    GameTooltip:AddDoubleLine("Quelle", TK.Src(e[4]), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
    GameTooltip:AddDoubleLine("Jetzt getragen", (r.r and r.r.link and r.r.name) or "leer", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
    if u.exact then
        GameTooltip:AddDoubleLine("Gewinn", string.format("%+d Punkte", math.floor((u.gain or 0) + 0.5)), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
    end
    GameTooltip:Show()
end

-- Tooltip über der Verzauberungs-Spalte
function G:EnchTip(owner, w)
    local r = w.r
    if not r then return end
    local C = ns.T.C
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(r.slot.name .. ": Verzauberung", 1, 1, 1)
    local es = TK.EnchState(r, self.role)
    if not r.link then
        GameTooltip:AddLine("Nichts angelegt.", C.dim[1], C.dim[2], C.dim[3])
    elseif r.enchant then
        local col = es.state == "best" and C.ok or (es.state == "alt" and C.text or C.warn)
        GameTooltip:AddDoubleLine("Drauf", es.text or ("vorhanden (Nr. " .. r.enchant .. ")"), C.dim[1], C.dim[2], C.dim[3], col[1], col[2], col[3])
        if es.state == "best" then GameTooltip:AddLine("Das ist die empfohlene Verzauberung.", C.ok[1], C.ok[2], C.ok[3])
        elseif es.state == "alt" then GameTooltip:AddLine("Das ist die günstigere Alternative.", C.dim[1], C.dim[2], C.dim[3]) end
    else
        GameTooltip:AddDoubleLine("Drauf", "nichts", C.dim[1], C.dim[2], C.dim[3], C.warn[1], C.warn[2], C.warn[3])
    end
    if es.best then
        GameTooltip:AddLine(" ")
        TK.EnchTipBlock(es.best, "Empfohlen")
        if es.alt then
            GameTooltip:AddLine(" ")
            TK.EnchTipBlock(es.alt, "Alternative")
        end
    elseif r.slot.tip then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Klassische Wahl: " .. r.slot.tip, C.dim[1], C.dim[2], C.dim[3], true)
    end
    if not r.slot.ench and not es.best then
        GameTooltip:AddLine("Für diesen Platz ist keine Verzauberung verfügbar.", C.dim[1], C.dim[2], C.dim[3])
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Quelle: " .. TK.ENCH_SRC, C.dim[1], C.dim[2], C.dim[3], true)
    GameTooltip:Show()
end

-- Zellentext Verzauberung: was drauf ist (grün = empfohlen) bzw. was fehlt
function G:EnchCell(r)
    local Hx = ns.T.HEX
    local es = TK.EnchState(r, self.role)
    local best = es.best
    if best and best.none then
        return r.enchant and (Hx.ok .. (es.text or "vorhanden") .. "|r") or (Hx.dim .. "keine VZ verfügbar|r")
    end
    if r.enchant then
        local t = es.text or "vorhanden"
        if es.state == "best" then return "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t " .. Hx.ok .. t .. "|r" end
        if es.state == "alt" then return Hx.text .. t .. "|r" .. (best and (Hx.dim .. " · besser " .. best.short .. "|r") or "") end
        if es.state == "unknown" then return Hx.ok .. t .. "|r" .. (best and (Hx.dim .. " · Ziel " .. best.short .. "|r") or "") end
        return Hx.warn .. t .. "|r" .. (best and (Hx.dim .. " · besser " .. best.short .. "|r") or "")
    end
    if not r.slot.ench and not best then return Hx.dim .. "keine VZ verfügbar|r" end
    local need = r.needEnchant or (best and r.slot.ench ~= "opt")
    local lead = need and (Hx.warn .. "fehlt|r") or (Hx.dim .. "optional|r")
    return lead .. (best and (Hx.dim .. " → |r" .. best.short) or "")
end

local function StatText(st, role)
    local t = {}
    local R = TK.ROLES[role]
    for _, k in ipairs((R and R.statOrder) or (role == "fury" and TK.STAT_ORDER_FURY or TK.STAT_ORDER)) do
        local v = st[k]
        if v and v ~= 0 then t[#t + 1] = TK.Num(v) .. " " .. TK.STAT_SHORT[k] end
    end
    return table.concat(t, " · ")
end

function G:Refresh()
    if not self.panel then return end
    local Hx = ns.T.HEX
    local role = self.role
    if role == "fury" and self.top and not TK.ROLES[role] then
        TK.SyncFury()
        self.top:SetText("Rang = wo dein Teil in der Liste steht (– = nicht drin). Ziel = nächstbesseres Teil der Liste, das dir noch fehlt. Quelle: " .. TK.BIS_SOURCE_FURY .. ".")
    end
    local rows, sum, missE, missO, repair = TK.Gear(role)
    local plan = TK.UpgradePlan(nil, role)
    for i, w in ipairs(self.rows) do
        local r = rows[i]
        w.r = r
        local u = plan.res[r.slot.id]
        w.u = u
        local rc = TK.RankColor(u and u.rank)
        w.rk:SetVertexColor(rc[1], rc[2], rc[3], 1)
        if u then
            -- Rang des getragenen Teils
            if u.rank > 0 then w.rank:SetText(TK.Hex(rc) .. TK.RankText(u.rank) .. "|r")
            elseif u.rank == 0 then w.rank:SetText(Hx.dim .. "–|r")
            else w.rank:SetText("") end
            -- Ziel + Gewinn
            if u.rank >= 5 then
                w.bis:SetText("|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t " .. Hx.ok .. "BiS erreicht|r")
                w.gain:SetText("")
            elseif u.cand then
                local cc = TK.RankColor(u.cand[1])
                w.bis:SetText(TK.Hex(cc) .. TK.NameOf(u.cand) .. "|r" .. Hx.dim .. " · " .. TK.Where(u.cand[4]) .. "|r")
                if u.exact then
                    w.gain:SetText(((u.gain or 0) >= 25 and Hx.accent or Hx.text) .. "+" .. math.floor(u.gain + 0.5) .. "|r")
                elseif u.odd then
                    w.gain:SetText(Hx.warn .. "?|r")
                else
                    w.gain:SetText(Hx.dim .. "lädt|r")
                end
            else
                w.bis:SetText(Hx.dim .. "–|r")
                w.gain:SetText("")
            end
        else
            w.rank:SetText("")
            w.bis:SetText("")
            w.gain:SetText("")
        end
        w.slot:SetText(r.slot.name)
        if r.link then
            local q = QCOL[r.quality or 1] or "ffffff"
            w.item:SetText("|cff" .. q .. r.name .. "|r")
            w.ilvl:SetText(r.ilvl and tostring(r.ilvl) or "")
            w.ench:SetText(self:EnchCell(r))
            if r.dur then
                local pc = math.floor(r.dur * 100 + 0.5)
                w.dur:SetText((pc < 10 and Hx.bad or (pc < 30 and Hx.warn or Hx.dim)) .. pc .. " %|r")
            else
                w.dur:SetText("")
            end
        else
            w.item:SetText(Hx.dim .. "leer|r")
            w.ilvl:SetText("")
            w.ench:SetText("")
            w.dur:SetText("")
        end
    end
    local top = plan.ups[1]
    local nxt = top and ("  ·  Größtes Upgrade: " .. Hx.accent .. TK.NameOf(top.cand) .. "|r" .. Hx.dim .. " (" .. TK.Where(top.cand[4]) .. ")|r") or ""
    local place = plan.places[1]
    local plc = place and ("  ·  Bester Fundort: " .. Hx.accent .. place.name .. "|r" .. Hx.dim .. " (" .. place.n .. (place.n == 1 and " Teil" or " Teile") .. ")|r") or ""
    TK.FocusRefresh()
    self.sum:SetText("Pre-BiS " .. plan.bis .. "/" .. plan.all .. "  ·  Ausrichtung: " .. TK.FocusTable(role)[plan.focus].name .. nxt .. plc .. "\n"
        .. TK.ProjText(plan.proj) .. "\n"
        .. "Summe aus Ausrüstung: " .. (StatText(sum, role) ~= "" and StatText(sum, role) or "–")
        .. "  ·  " .. (missE > 0 and (Hx.warn .. missE .. " Pflicht-Verzauberung(en) fehlen|r") or (Hx.ok .. "Alle Pflicht-Verzauberungen drauf|r"))
        .. (missO > 0 and (Hx.dim .. "  ·  " .. missO .. " optionale offen (Kopf/Schultern/Beine)|r") or "")
        .. (repair and repair < 0.3 and (Hx.bad .. "  ·  reparieren!|r") or ""))
end

function UI.Changed()
    if UI.panel and UI.panel:IsVisible() then UI:Refresh() end
    for _, gi in ipairs(UI.GEARS) do if gi.panel and gi.panel:IsVisible() then gi:Refresh() end end
    if ns.Hunter and ns.Hunter.Changed then ns.Hunter.Changed() end
    if TK.FuryUI and TK.FuryUI.panel and TK.FuryUI.panel:IsVisible() then TK.FuryUI:Refresh() end
    if TK.Dash and TK.Dash.panel and TK.Dash.panel:IsVisible() then TK.Dash:Refresh() end
end

ns.Suite:RegisterModule({
    id = "tank",
    name = "Tank",
    parent = "warri",
    desc = "Tank: krit-immun? unschmetterbar? Alle Werte und Grenzen gegen Bosse",
    create = function(p) UI:Create(p) end,
    onShow = function() TK.Dirty() UI:Refresh() end,
})

ns.Suite:RegisterModule({
    id = "tankgear",
    name = "Tank-Ausrüstung",
    parent = "warri",
    desc = "Jeder Platz: Tank-Werte, Pre-BiS, nächstes Upgrade, Verzauberung, Haltbarkeit",
    create = function(p) UI.G:Create(p) end,
    onShow = function() UI.G:Refresh() end,
})
