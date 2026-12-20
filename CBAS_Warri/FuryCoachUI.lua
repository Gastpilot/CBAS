-- CBAS - Warri: Fury-Coach (Oberflaeche)
-- 1. Overlay "Fury-Coach" (CBASFuryHUD): naechste Taste gross, Wut-Balken mit Marken (25 Wirbelwind, 30 Blutdurst,
--    HS-Grenze), Abklingzeiten Blutdurst/Wirbelwind, Warnungen. Nur Krieger in DD-Skillung.
-- 2. Ansicht Warri › Fury-Analyse: letzter Kampf (DPS, Platz, bester Krieger), "Wo dein Schaden fehlt"
--    (mit grob geschaetztem DPS-Verlust), Schadensverteilung du vs. bester Krieger, Spielweise, Verlauf.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local FC = TK.FC
local S = ns.S
local CH = {}
FC.HUD = CH

local function now() return GetTime and GetTime() or 0 end
local function FS(p, font, col)
    local f = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    f:SetJustifyH("LEFT")
    if col then f:SetTextColor(col[1], col[2], col[3]) end
    return f
end
local function Fmt(sec)
    if sec >= 60 then return string.format("%d:%02d", math.floor(sec / 60), math.floor(sec % 60)) end
    if sec >= 10 then return string.format("%d s", math.floor(sec)) end
    return (string.format("%.1f s", sec):gsub("%.", ","))
end

---------------------------------------------------------------------------
-- Overlay
---------------------------------------------------------------------------
local W = 250
function CH:Build()
    if self.f then return end
    local T = ns.T
    local C = T.C
    local f = CreateFrame("Frame", "CBASFuryHUD", UIParent)
    f:SetSize(W, 118)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    T.Box(f, { 0.05, 0.055, 0.07, 0.82 }, C.line)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) if not FC.db().locked or IsShiftKeyDown() then s:StartMoving() end end)
    f:SetScript("OnDragStop", function(s)
        s:StopMovingOrSizing()
        local p, _, rp, x, y = s:GetPoint()
        FC.db().pos = { p, rp, x, y }
    end)
    local pos = FC.db().pos
    if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER", UIParent, "CENTER", 0, -190) end
    local title = FS(f, "GameFontNormalSmall", C.accentHi)
    title:SetPoint("TOPLEFT", 8, -6)
    title:SetText(T.Upper("Fury-Coach"))
    self.hint = FS(f, "GameFontDisableSmall")
    self.hint:SetPoint("TOPRIGHT", -8, -6)
    -- naechste Taste
    self.ic = f:CreateTexture(nil, "ARTWORK")
    self.ic:SetSize(36, 36)
    self.ic:SetPoint("TOPLEFT", 8, -22)
    self.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    self.key = FS(f, "GameFontHighlightLarge")
    self.key:SetPoint("TOPLEFT", self.ic, "TOPRIGHT", 8, -1)
    self.key:SetWidth(W - 64)
    self.key:SetWordWrap(false)
    self.why = FS(f, "GameFontDisableSmall")
    self.why:SetPoint("TOPLEFT", self.key, "BOTTOMLEFT", 0, -3)
    self.why:SetWidth(W - 64)
    self.why:SetWordWrap(false)
    -- Wut-Balken
    local rb = CreateFrame("Frame", nil, f)
    rb:SetSize(W - 16, 12)
    rb:SetPoint("TOPLEFT", 8, -64)
    local bg = rb:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(T.WHITE); bg:SetAllPoints(); bg:SetVertexColor(1, 1, 1, 0.06)
    rb.fill = rb:CreateTexture(nil, "ARTWORK")
    rb.fill:SetTexture(T.WHITE)
    rb.fill:SetPoint("TOPLEFT"); rb.fill:SetPoint("BOTTOMLEFT")
    rb.marks = {}
    for i = 1, 3 do
        local m = rb:CreateTexture(nil, "OVERLAY")
        m:SetTexture(T.WHITE); m:SetWidth(1); m:SetPoint("TOP"); m:SetPoint("BOTTOM")
        m:SetVertexColor(1, 1, 1, 0.45)
        rb.marks[i] = m
    end
    rb.txt = FS(rb, "GameFontHighlightSmall")
    rb.txt:SetPoint("CENTER")
    self.rb = rb
    -- Blutdurst / Wirbelwind
    self.cds = {}
    for i, k in ipairs({ "bt", "ww" }) do
        local r = CreateFrame("Frame", nil, f)
        local w2 = math.floor((W - 20) / 2)
        r:SetSize(w2, 14)
        r:SetPoint("TOPLEFT", 8 + (i - 1) * (w2 + 4), -80)
        local b2 = r:CreateTexture(nil, "BACKGROUND")
        b2:SetTexture(T.WHITE); b2:SetAllPoints(); b2:SetVertexColor(1, 1, 1, 0.05)
        r.bar = r:CreateTexture(nil, "ARTWORK")
        r.bar:SetTexture(T.WHITE); r.bar:SetPoint("TOPLEFT"); r.bar:SetPoint("BOTTOMLEFT")
        r.txt = FS(r, "GameFontHighlightSmall")
        r.txt:SetPoint("LEFT", 4, 0)
        r.w, r.k = w2, k
        self.cds[i] = r
    end
    self.alert = FS(f, "GameFontNormalSmall")
    self.alert:SetPoint("TOPLEFT", 8, -98)
    self.alert:SetWidth(W - 16)
    self.alert:SetWordWrap(false)
    local acc = 0
    ns.TimeFrame(f, "Fury-Coach Anzeige")
    f:SetScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc >= 0.1 then acc = 0; CH:Update() end
    end)
    self.f = f
    f:Hide()
end

function CH:Update()
    if not self.f then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local L = (FC.cur and FC.live and now() - FC.live.t < 0.3) and FC.live or FC.Live()
    local k = FC.NextKey(L)
    if k then
        self.ic:SetTexture(k.key == "auto" and "Interface\\Icons\\Ability_MeleeDamage" or FC.Icon(k.key))
        self.ic:SetDesaturated(k.text == "Wut sparen" or k.key == "auto")
        self.key:SetText(k.text)
        self.why:SetText(k.why or "")
    else
        self.ic:SetTexture("Interface\\Icons\\Ability_Warrior_InnerRage")
        self.ic:SetDesaturated(true)
        self.key:SetText(Hx.dim .. "Kein Ziel|r")
        self.why:SetText(L.combat and "Ziel anwählen" or "Bereit für den Pull")
    end
    -- Wut
    local rb = self.rb
    local rw = W - 16
    local rage = L.rage
    local hsR = FC.db().hsRage or 65
    if rage then
        local frac = math.max(0, math.min(1, rage / 100))
        if frac < 0.01 then rb.fill:Hide() else rb.fill:Show(); rb.fill:SetWidth(rw * frac) end
        local col = rage >= 95 and C.bad or (rage >= hsR and C.warn or C.accent)
        rb.fill:SetVertexColor(col[1], col[2], col[3], 0.75)
        rb.txt:SetText(math.floor(rage) .. " Wut")
    else
        rb.fill:Hide()
        rb.txt:SetText(Hx.dim .. "Wut gesperrt|r")
    end
    for i, v in ipairs({ 25, 30, hsR }) do
        rb.marks[i]:ClearAllPoints()
        rb.marks[i]:SetPoint("TOPLEFT", rw * v / 100, 0)
        rb.marks[i]:SetPoint("BOTTOMLEFT", rw * v / 100, 0)
    end
    for _, r in ipairs(self.cds) do
        local sp = FC.SPELLS[r.k]
        local cd = L["c_" .. r.k]
        if not L["k_" .. r.k] then
            r.bar:Hide(); r.txt:SetText(Hx.dim .. sp.label .. " –|r")
        elseif cd == nil then
            r.bar:Hide(); r.txt:SetText(Hx.dim .. sp.label .. " ?|r")
        elseif cd <= 0.3 then
            r.bar:Show(); r.bar:SetWidth(r.w); r.bar:SetVertexColor(C.ok[1], C.ok[2], C.ok[3], 0.35)
            r.txt:SetText(Hx.ok .. sp.label .. " bereit|r")
        else
            local frac = 1 - math.min(1, cd / (sp.cd or 6))
            r.bar:Show(); r.bar:SetWidth(math.max(1, r.w * frac)); r.bar:SetVertexColor(1, 1, 1, 0.12)
            r.txt:SetText(sp.label .. " " .. Hx.dim .. Fmt(cd) .. "|r")
        end
    end
    local al = FC.Alerts(L)
    local a = al[1]
    if a then
        local col = a.lvl == 3 and Hx.bad or (a.lvl == 2 and Hx.warn or Hx.ok)
        self.alert:SetText(col .. a.text .. "|r" .. (al[2] and (Hx.dim .. "  ·  " .. al[2].text .. "|r") or ""))
    else
        self.alert:SetText(Hx.dim .. (FC.cur and ("Kampf " .. Fmt(now() - FC.cur.start)) or "Nach dem Kampf: Warri › Fury-Analyse") .. "|r")
    end
    self.hint:SetText(FC.db().locked and "" or "ziehen")
end

function CH.Visible()
    local d = FC.db()
    if not d.hud then return false end
    if not FC.IsFury() then return false end
    local inC = (UnitAffectingCombat and S(UnitAffectingCombat("player"))) or (InCombatLockdown and InCombatLockdown())
    if d.combatOnly and not inC then return false end
    if not inC and not d.combatOnly then
        -- ausserhalb des Kampfes nur mit angreifbarem Ziel (z. B. Trainingspuppe, vor dem Pull)
        local tgt = UnitExists and S(UnitExists("target")) and UnitCanAttack and S(UnitCanAttack("player", "target"))
        if not tgt then return false end
    end
    return true
end

function CH.Refresh()
    if not CH.Visible() then
        if CH.f then CH.f:Hide() end
        return
    end
    CH:Build()
    CH.f:Show()
    CH:Update()
end
local refreshQueued = false   -- seit 2.84.4: im Raid kamen sonst ~13 Neuzeichnungen je Sekunde zusammen
FC.OnState = function()
    if not (C_Timer and C_Timer.After) then return CH.Refresh() end
    if refreshQueued then return end
    refreshQueued = true
    ns.After("Fury-Coach", 0.1, function() refreshQueued = false; CH.Refresh() end)
end

function CH.Toggle()
    local d = FC.db()
    d.hud = not d.hud
    CH.Refresh()
    return d.hud
end

---------------------------------------------------------------------------
-- Ansicht Warri › Fury-Analyse
---------------------------------------------------------------------------
local A = {}
FC.UI = A

local function Card(p, title)
    local T = ns.T
    local c = T.Card(p)
    c.cap = FS(c, "GameFontNormalSmall", T.C.accentHi)
    c.cap:SetPoint("TOPLEFT", 12, -9)
    c.cap:SetText(T.Upper(title))
    return c
end

local COLS = { { key = "n", w = 120, name = "Fähigkeit" }, { key = "a", w = 56, name = "Du" }, { key = "b", w = 56, name = "Er" }, { key = "d", w = 56, name = "Abstand" } }

function A:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C
    -- Kopf: letzter Kampf
    local top = Card(p, "Kampf")
    self.top = top
    top.big = FS(top, "GameFontHighlightLarge")
    top.big:SetPoint("TOPLEFT", 12, -26)
    top.sub = FS(top, "GameFontHighlightSmall")
    top.sub:SetPoint("TOPLEFT", 12, -50)
    top.sub:SetWordWrap(true)
    top.prev = T.Button(top, "‹", 24, 20, "normal")
    top.next = T.Button(top, "›", 24, 20, "normal")
    top.next:SetPoint("TOPRIGHT", -10, -8)
    top.prev:SetPoint("RIGHT", top.next, "LEFT", -4, 0)
    top.which = FS(top, "GameFontDisableSmall")
    top.which:SetPoint("RIGHT", top.prev, "LEFT", -8, 0)
    top.which:SetJustifyH("RIGHT")
    top.prev:SetScript("OnClick", function() A:Step(-1) end)
    top.next:SetScript("OnClick", function() A:Step(1) end)
    top.hud = T.Button(top, "Coach-Overlay", 120, 20, "primary")
    top.hud:SetPoint("BOTTOMRIGHT", -10, 10)
    top.hud:SetScript("OnClick", function() CH.Toggle(); A:Refresh() end)
    T.Tip(top.hud, "Fury-Coach-Overlay", "Zeigt im Kampf die nächste Taste, deine Wut mit Marken (25 Wirbelwind, 30 Blutdurst, Heldenhafter-Stoß-Grenze) und Blutdurst/Wirbelwind. Verschieben: ziehen. Auch: /crap hud")
    -- Wo dein Schaden fehlt
    local fx = Card(p, "Wo dein Schaden fehlt")
    self.fx = fx
    fx.rows = {}
    for i = 1, 8 do
        local r = CreateFrame("Frame", nil, fx)
        r:SetHeight(34)
        r.dot = r:CreateTexture(nil, "ARTWORK")
        r.dot:SetTexture(T.WHITE); r.dot:SetSize(3, 28); r.dot:SetPoint("TOPLEFT", 0, -2)
        r.t = FS(r, "GameFontHighlight")
        r.t:SetPoint("TOPLEFT", 10, -1)
        r.t:SetWordWrap(false)
        r.loss = FS(r, "GameFontHighlight")
        r.loss:SetPoint("TOPRIGHT", 0, -1)
        r.loss:SetJustifyH("RIGHT")
        r.d = FS(r, "GameFontDisableSmall")
        r.d:SetPoint("TOPLEFT", 10, -17)
        r.d:SetWordWrap(false)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            if not s.e then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            GameTooltip:SetText(s.e.title, 1, 1, 1, 1, true)
            GameTooltip:AddLine(s.e.text, C.dim[1], C.dim[2], C.dim[3], true)
            if s.e.loss then GameTooltip:AddLine("Grob geschätzt: " .. FC.int(s.e.loss) .. " DPS", C.warn[1], C.warn[2], C.warn[3]) end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        fx.rows[i] = r
    end
    fx.empty = FS(fx, "GameFontDisableSmall")
    fx.empty:SetPoint("TOPLEFT", 12, -30)
    fx.empty:SetWordWrap(true)
    -- Schadensverteilung
    local sp = Card(p, "Schadensverteilung")
    self.sp = sp
    sp.head, sp.rows = {}, {}
    for i, c in ipairs(COLS) do
        local h = FS(sp, "GameFontDisableSmall")
        h:SetText(T.Upper(c.name))
        if i > 1 then h:SetJustifyH("RIGHT") end
        sp.head[i] = h
    end
    for r = 1, 9 do
        local row = CreateFrame("Frame", nil, sp)
        row:SetHeight(18)
        row.cells = {}
        for i = 1, #COLS do
            local fs = FS(row, "GameFontHighlightSmall")
            fs:SetWordWrap(false)
            if i > 1 then fs:SetJustifyH("RIGHT") end
            row.cells[i] = fs
        end
        sp.rows[r] = row
    end
    sp.note = FS(sp, "GameFontDisableSmall")
    sp.note:SetWordWrap(true)
    -- Spielweise + Verlauf
    local pl = Card(p, "Spielweise")
    self.pl = pl
    pl.txt = FS(pl, "GameFontHighlightSmall")
    pl.txt:SetPoint("TOPLEFT", 12, -28)
    pl.txt:SetJustifyV("TOP")
    pl.txt:SetSpacing(3)
    local tr = Card(p, "Verlauf")
    self.tr = tr
    tr.txt = FS(tr, "GameFontHighlightSmall")
    tr.txt:SetPoint("TOPLEFT", 12, -28)
    tr.txt:SetJustifyV("TOP")
    tr.txt:SetSpacing(3)
    self:Layout(860, 545)
end

function A:Layout(w, h)
    if not self.panel then return end
    if not w or w < 300 then w = 860 end
    if not h or h < 300 then h = 545 end
    local pad, y = 12, -30
    local inner = w - 2 * pad
    self.top:ClearAllPoints(); self.top:SetPoint("TOPLEFT", pad, y); self.top:SetSize(inner, 82)
    self.top.sub:SetWidth(inner - 160)
    y = y - 90
    local rest = h + y - 8
    local leftW = math.floor((inner - 8) * 0.55)
    local rightW = inner - leftW - 8
    local fxH = math.floor(rest * 0.62)
    self.fx:ClearAllPoints(); self.fx:SetPoint("TOPLEFT", pad, y); self.fx:SetSize(leftW, fxH)
    self.fxRows = math.max(2, math.min(#self.fx.rows, math.floor((fxH - 36) / 38)))
    for i, r in ipairs(self.fx.rows) do
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 12, -30 - (i - 1) * 38)
        r:SetWidth(leftW - 24)
        r.t:SetWidth(leftW - 110)
        r.d:SetWidth(leftW - 34)
    end
    self.fx.empty:SetWidth(leftW - 24)
    self.sp:ClearAllPoints(); self.sp:SetPoint("TOPLEFT", self.fx, "TOPRIGHT", 8, 0); self.sp:SetSize(rightW, fxH)
    local pos, total = ns.T.FlexCols(COLS, rightW - 24, "n")
    ns.T.ApplyCols(self.sp.head, self.sp.rows, pos, 12, -28, 18, 2, total)
    self.spRows = math.max(2, math.min(#self.sp.rows, math.floor((fxH - 80) / 18)))
    for i, r in ipairs(self.sp.rows) do r:ClearAllPoints(); r:SetPoint("TOPLEFT", 12, -44 - (i - 1) * 18) end
    self.sp.note:ClearAllPoints(); self.sp.note:SetPoint("BOTTOMLEFT", 12, 10); self.sp.note:SetWidth(rightW - 24)
    local bh = rest - fxH - 8
    self.pl:ClearAllPoints(); self.pl:SetPoint("TOPLEFT", self.fx, "BOTTOMLEFT", 0, -8); self.pl:SetSize(leftW, bh)
    self.pl.txt:SetWidth(leftW - 24)
    self.tr:ClearAllPoints(); self.tr:SetPoint("TOPLEFT", self.pl, "TOPRIGHT", 8, 0); self.tr:SetSize(rightW, bh)
    self.tr.txt:SetWidth(rightW - 24)
    self.trRows = math.max(2, math.floor((bh - 36) / 15))
    self:Refresh()
end

function A:Step(d)
    local l = FC.Fights()
    if #l == 0 then return end
    FC.sel = math.max(1, math.min(#l, (FC.sel or #l) + d))
    self:Refresh()
end

local function ShortName(n)
    if type(n) ~= "string" then return "?" end
    return n:match("^(%S+)") or n
end

function A:Refresh()
    if not self.panel or not self.panel:IsVisible() then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local l = FC.Fights()
    if not FC.sel or FC.sel > #l then FC.sel = #l end
    local f = l[FC.sel]
    local top = self.top
    top.hud:SetText(FC.db().hud and "Overlay aus" or "Overlay an")
    T.SetKind(top.hud, FC.db().hud and "normal" or "primary")
    top.prev:SetEnabled((FC.sel or 0) > 1)
    top.next:SetEnabled((FC.sel or 0) < #l)
    if not f then
        top.big:SetText("Noch kein Kampf aufgezeichnet")
        top.sub:SetText(Hx.dim .. "Kämpfe in Fury-Skillung (ab " .. FC.MIN_DUR .. " s) werden automatisch ausgewertet. Danach siehst du hier deine DPS, deinen Platz und den besten anderen Krieger. Zum Üben: Trainingspuppe in der Hauptstadt.|r")
        top.which:SetText("")
    else
        top.which:SetText(FC.sel .. "/" .. #l)
        local v = FC.Verdict(f)
        top.big:SetText(v or ((f.dm and f.dm.err) and "Kein Schadensmesser" or "Wird ausgewertet …"))
        local dm = f.dm
        local line = date("%d.%m. %H:%M", f.w) .. "  ·  " .. (f.target or "?") .. (f.boss and (Hx.accent .. " Boss|r") or "") .. "  ·  " .. Fmt(f.dur)
        if dm and dm.best then
            local b = dm.best
            local diff = dm.me.dps > 0 and ((b.dps / dm.me.dps - 1) * 100) or 0
            if b.other then
                line = line .. "\n" .. Hx.dim .. "Kein anderer Krieger dabei. Bester Nahkämpfer: |r" .. ShortName(b.name) .. " " .. FC.int(b.dps) .. " DPS"
            elseif b.slower then
                line = line .. "\n" .. Hx.ok .. "Du bist der stärkste Krieger.|r" .. Hx.dim .. " Nächster: " .. ShortName(b.name) .. " " .. FC.int(b.dps) .. " DPS|r"
            else
                line = line .. "\nBester Krieger: " .. ShortName(b.name) .. " " .. FC.int(b.dps) .. " DPS  " .. Hx.warn .. "(+" .. FC.int(diff) .. " % zu dir)|r"
            end
        elseif dm and dm.err then
            line = line .. "\n" .. Hx.warn .. dm.err .. "|r"
        end
        top.sub:SetText(line)
    end
    -- Befunde
    local fx = self.fx
    local list = FC.Diagnose(f)
    local n = self.fxRows or 6
    for i, r in ipairs(fx.rows) do
        local e = list[i]
        r.e = e
        if e and i <= n then
            local col = e.lvl == 3 and C.bad or (e.lvl == 2 and C.warn or C.dim)
            r.dot:SetVertexColor(col[1], col[2], col[3], 0.9)
            r.t:SetText(e.title)
            r.loss:SetText(e.loss and (Hx.warn .. "≈ −" .. FC.int(e.loss) .. " DPS|r") or "")
            r.d:SetText(e.text)
            r:Show()
        else
            r:Hide()
        end
    end
    if not f then
        fx.empty:SetText("")
    elseif #list == 0 then
        fx.empty:SetText(Hx.ok .. "Nichts Großes gefunden.|r " .. Hx.dim .. "Treffer-Cap, Blutdurst/Wirbelwind auf Abklingzeit, kaum Wut verschenkt. Der Rest ist Ausrüstung: Warri › Fury-Ausrüstung.|r")
    else
        fx.empty:SetText("")
    end
    -- Schadensverteilung
    local sp = self.sp
    local dm = f and f.dm
    local mine = dm and dm.spells
    local his = dm and dm.best and dm.best.spells
    sp.head[3]:SetText(T.Upper(his and ShortName(dm.best.name) or "Er"))
    local rows = {}
    if mine then
        local gm, gb = FC.Groups(mine), his and FC.Groups(his) or {}
        local tm, tb = mine.total, his and his.total or 0
        local keys = {}
        for _, g in ipairs(FC.GROUPS) do keys[#keys + 1] = { key = g.key, label = g.label } end
        keys[#keys + 1] = { key = "other", label = "Sonstiges" }
        for _, k in ipairs(keys) do
            local a, b = (gm[k.key] or 0), (gb[k.key] or 0)
            if a > 0 or b > 0 then
                local pa = tm > 0 and a / tm * 100 or 0
                local pb = tb > 0 and b / tb * 100 or nil
                rows[#rows + 1] = { k.label, TK.Pct(pa, 0), pb and TK.Pct(pb, 0) or "–", pb and (((pa - pb) >= 0 and "+" or "") .. TK.Pct(pa - pb, 0)) or "", pa = pa }
            end
        end
        table.sort(rows, function(x, y) return x.pa > y.pa end)
    end
    for i, r in ipairs(sp.rows) do
        local v = rows[i]
        if v and i <= (self.spRows or 9) then
            for c = 1, 4 do r.cells[c]:SetText(v[c]) end
            r:Show()
        else
            r:Hide()
        end
    end
    if not f then sp.note:SetText("")
    elseif not mine then sp.note:SetText(Hx.dim .. ((dm and dm.err) or "Schadensmesser wird gelesen …") .. "|r")
    elseif not his then sp.note:SetText(Hx.dim .. "Anteil am eigenen Schaden. Mit einem anderen Krieger im Raid erscheint sein Vergleich daneben.|r")
    else sp.note:SetText(Hx.dim .. "Anteil am eigenen Schaden. Große Unterschiede bei Auto-Angriff und Heldenhaftem Stoß zeigen, wer seine Wut besser nutzt.|r") end
    -- Spielweise
    local pl = {}
    if f then
        local c = f.casts or {}
        local min = f.dur / 60
        local function rate(k) return (c[k] or 0) > 0 and (string.format("%.1f", (c[k] or 0) / min):gsub("%.", ",")) or "0" end
        local btMax = f.dur / 6
        pl[#pl + 1] = "Blutdurst " .. (c.bt or 0) .. "× " .. Hx.dim .. "(" .. rate("bt") .. "/min, möglich ~" .. FC.int(btMax) .. ")|r   Wirbelwind " .. (c.ww or 0) .. "× " .. Hx.dim .. "(" .. rate("ww") .. "/min)|r"
        pl[#pl + 1] = "Heldenh. Stoß " .. ((c.hs or 0) + (c.cleave or 0)) .. "×   Hinrichten " .. (c.ex or 0) .. "×   Todeswunsch " .. (c.dw or 0) .. "×"
        if f.rage then
            pl[#pl + 1] = "Wut Ø " .. FC.int(f.rage) .. "   am Anschlag " .. Fmt(f.capT or 0) .. "   über " .. (FC.db().hsRage or 65) .. " ohne HS " .. Fmt(f.highT or 0)
        else
            pl[#pl + 1] = Hx.dim .. "Wut war im Kampf nicht lesbar.|r"
        end
        local bits = {}
        if f.bers then bits[#bits + 1] = "Berserkerhaltung " .. TK.Pct(f.bers * 100, 0) end
        if f.up then
            if f.up.flurry then bits[#bits + 1] = "Schlaghagel " .. TK.Pct(f.up.flurry * 100, 0) end
            if f.up.bs then bits[#bits + 1] = "Schlachtruf " .. TK.Pct(f.up.bs * 100, 0) end
            if f.up.enrage then bits[#bits + 1] = "Wutanfall " .. TK.Pct(f.up.enrage * 100, 0) end
        end
        if #bits > 0 then pl[#pl + 1] = table.concat(bits, "   ") end
        local g = f.gear or {}
        if g.hit then
            pl[#pl + 1] = Hx.dim .. "Beim Pull: Treffer " .. TK.Pct(g.hit) .. "/" .. TK.Pct(g.missCap or 8) .. ", Waffenkunde " .. TK.Pct(g.exp or 0) .. ", Krit " .. TK.Pct(g.crit or 0) .. (g.ap and (", AK " .. FC.int(g.ap)) or "") .. "|r"
        end
    else
        pl[1] = Hx.dim .. "Hier stehen nach dem ersten Kampf: wie oft Blutdurst/Wirbelwind kamen, wie viel Wut verfallen ist, Haltung, Schlachtruf und Schlaghagel.|r"
    end
    self.pl.txt:SetText(table.concat(pl, "\n"))
    -- Verlauf
    local tl = {}
    for _, e in ipairs(FC.Trend(self.trRows or 8)) do
        local mark = (e.i == FC.sel) and (Hx.accent .. "› |r") or "   "
        tl[#tl + 1] = mark .. date("%d.%m. %H:%M", e.f.w) .. "  " .. (e.dps and (FC.int(e.dps) .. " DPS") or (Hx.dim .. "–|r"))
            .. (e.gap and (Hx.dim .. "  ·  " .. FC.int(e.gap) .. " % vom besten Krieger|r") or "") .. Hx.dim .. "  " .. ShortName(e.f.target) .. "|r"
    end
    self.tr.txt:SetText(#tl > 0 and table.concat(tl, "\n") or (Hx.dim .. "Noch leer.|r"))
end

FC.OnFightDone = function(f)
    if A.panel and A.panel:IsVisible() then A:Refresh() end
end

ns.Suite:RegisterModule({
    id = "furycoach",
    name = "Fury-Analyse",
    parent = "warri",
    desc = "Nach jedem Kampf: deine DPS, Platz, bester Krieger und wo dein Schaden fehlt. Dazu das Coach-Overlay.",
    create = function(p) A:Create(p) end,
    onShow = function() A:Refresh() end,
    onResize = function(p, w, h) A:Layout(w, h) end,
})

function FC.Slash(rest)
    rest = (rest or ""):lower()
    if rest == "hud" or rest == "overlay" then
        local on = CH.Toggle()
        ns.Print("Fury-Coach-Overlay " .. (on and "an" or "aus") .. (on and not CH.Visible() and " (erscheint in Fury-Skillung mit Ziel oder im Kampf)" or "") .. ".")
    elseif rest:match("^hs%s*%d+") then
        local v = tonumber(rest:match("%d+"))
        if v and v >= 30 and v <= 100 then FC.db().hsRage = v; ns.Print("Heldenhafter Stoß ab " .. v .. " Wut.") end
    elseif rest == "dm" then
        local f = FC.Fights()[FC.sel or #FC.Fights()]
        local fl = f and f.dm and f.dm.spells and f.dm.spells.fields
        ns.Print("Schadensmesser-Felder: " .. (fl and table.concat(fl, ", ") or "noch keine"))
    else
        ns.Suite:Toggle("furycoach")
    end
end
