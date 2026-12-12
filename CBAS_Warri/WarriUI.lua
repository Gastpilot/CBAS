-- CBAS - Warri: Dashboard (Hauptreiter) - Krieger-Teil. Bausteine: CBAS_Klassen/KlassenUI.lua
-- Oben: Charakter-Streifen (Spec, Rolle jetzt, Pre-BiS-Fortschritt als 17 Felder).
-- Links: Tank-Karte, drei Upgrade-Kacheln, "Wohin?". Rechts: Ausruestungs-Puppe und die Fury-Karte.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local S = ns.S
local D = TK.Dash
local unpack = unpack or table.unpack
local W = TK.W
local FS, Cap, Clickable, Bar, Hex, GOLD = W.FS, W.Cap, W.Clickable, W.Bar, W.Hex, W.GOLD
local LEFT_W, RX, RW, DOLL_L, DOLL_R, DOLL_B = W.LEFT_W, W.RX, W.RW, W.DOLL_L, W.DOLL_R, W.DOLL_B

function D:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C

    -- Charakter-Streifen
    local hero = T.Card(p)
    hero:SetPoint("TOPLEFT", 16, -36)
    hero:SetSize(828, 64)
    local icon = hero:CreateTexture(nil, "ARTWORK")
    icon:SetSize(40, 40)
    icon:SetPoint("LEFT", 14, 0)
    icon:SetTexture("Interface\\Icons\\INV_Sword_27")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    self.icon = icon
    local who = FS(hero, "GameFontNormalLarge", C.text)
    who:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -2)
    self.who = who
    local spec = FS(hero, "GameFontHighlightSmall", C.dim)
    spec:SetPoint("TOPLEFT", who, "BOTTOMLEFT", 0, -4)
    self.spec = spec
    local roleCap = FS(hero, "GameFontDisableSmall")
    roleCap:SetPoint("TOPLEFT", 330, -9)
    roleCap:SetText("Dashboard")
    self.role = roleCap
    local roleSub = FS(hero, "GameFontDisableSmall")
    roleSub:SetPoint("TOPLEFT", 330, -48)
    roleSub:SetWidth(280)
    roleSub:SetWordWrap(false)
    self.roleSub = roleSub
    local bisCap = FS(hero, "GameFontDisableSmall")
    bisCap:SetPoint("TOPRIGHT", -18, -12)
    bisCap:SetJustifyH("RIGHT")
    self.bisCap = bisCap
    self.segs = {}
    for i = 1, 17 do
        local s = hero:CreateTexture(nil, "ARTWORK")
        s:SetTexture(T.WHITE)
        s:SetSize(9, 16)
        s:SetPoint("TOPRIGHT", -18 - (17 - i) * 11, -32)
        self.segs[i] = s
    end
    local segHit = CreateFrame("Frame", nil, hero)
    segHit:SetPoint("TOPRIGHT", -18, -30)
    segHit:SetSize(17 * 11, 20)
    segHit:EnableMouse(true)
    segHit:SetScript("OnMouseUp", function() ns.Suite:Toggle("tankgear") end)
    T.Tip(segHit, "Pre-BiS-Fortschritt (Tank)", "Jedes Feld ist ein Platz: gold = BiS, grün = sehr gut, blau = gut, grau = Option, gelb = nicht in der Liste, dunkel = leer. Klick: Tank-Ausrüstung.")

    -- Rollen-Schalter (Tank | Fury); Standard = was du gerade spielst
    self.roleBtns = {}
    for i, rl in ipairs({ { "tank", "Tank" }, { "fury", "Fury" } }) do
        local btn = T.Button(hero, rl[2], 70, 20, "normal")
        btn:SetPoint("TOPLEFT", 330 + (i - 1) * 74, -24)
        btn:SetScript("OnClick", function() D:SetMode(rl[1]) end)
        T.Tip(btn, rl[2] .. "-Dashboard", "CBAS zeigt automatisch die Rolle deiner aktiven Skillung (meiste Punkte in Schutz = Tank, sonst Fury). Hier kannst du kurz in die andere Rolle schauen – beim nächsten Skillungswechsel gilt wieder die Skillung.")
        btn.mode = rl[1]
        self.roleBtns[i] = btn
    end

    local v = CreateFrame("Frame", nil, p)
    v:SetAllPoints(p)
    self.tankView = v
    local fv = CreateFrame("Frame", nil, p)
    fv:SetAllPoints(p)
    self.furyView = fv
    self:CreateFury(fv)
    p = v

    -- Tank-Karte
    local tc = T.Card(p)
    tc:SetPoint("TOPLEFT", 16, -110)
    tc:SetSize(LEFT_W, 150)
    Clickable(tc, "tank")
    local tcap = Cap(tc, "Tank")
    tcap:SetPoint("TOPLEFT", 14, -10)
    local pill = FS(tc, "GameFontHighlightSmall")
    pill:SetPoint("LEFT", tcap, "RIGHT", 10, 0)
    self.pill = pill
    local open = FS(tc, "GameFontDisableSmall")
    open:SetPoint("TOPRIGHT", -14, -10)
    open:SetText("Details ›")
    local big = FS(tc, "GameFontNormalHuge", C.text)
    big:SetPoint("TOPLEFT", 14, -28)
    self.big = big
    local bigSub = FS(tc, "GameFontDisableSmall")
    bigSub:SetPoint("BOTTOMLEFT", big, "BOTTOMRIGHT", 8, 3)
    self.bigSub = bigSub
    self.defBar = Bar(tc, LEFT_W - 28, 6)
    self.defBar:SetPoint("TOPLEFT", 14, -60)
    local mark = tc:CreateTexture(nil, "OVERLAY")
    mark:SetTexture(T.WHITE)
    mark:SetSize(2, 12)
    mark:SetPoint("TOPRIGHT", self.defBar, "TOPRIGHT", 0, 3)
    mark:SetVertexColor(1, 1, 1, 0.6)
    -- Kampftafel klein
    self.tbl = CreateFrame("Frame", nil, tc)
    self.tbl:SetSize(LEFT_W - 28, 10)
    self.tbl:SetPoint("TOPLEFT", 14, -76)
    self.tblSegs = {}
    local SEGC = { { 0.55, 0.58, 0.64 }, { 0.33, 0.86, 0.47 }, { 0.25, 0.75, 0.85 }, { 0.35, 0.55, 1.00 }, { 1.00, 0.33, 0.33 }, { 1.00, 0.60, 0.15 }, { 0.85, 0.85, 0.88 } }
    for i, c in ipairs(SEGC) do
        local t = self.tbl:CreateTexture(nil, "ARTWORK")
        t:SetTexture(T.WHITE)
        t:SetHeight(10)
        t:SetVertexColor(c[1], c[2], c[3], 0.85)
        self.tblSegs[i] = t
    end
    local tblLb = FS(tc, "GameFontDisableSmall")
    tblLb:SetPoint("TOPLEFT", self.tbl, "BOTTOMLEFT", 0, -3)
    self.tblLb = tblLb
    self.kpi = {}
    for i = 1, 3 do
        local k = CreateFrame("Frame", nil, tc)
        k:SetSize((LEFT_W - 28 - 16) / 3, 36)
        k:SetPoint("TOPLEFT", 14 + (i - 1) * ((LEFT_W - 28 - 16) / 3 + 8), -104)
        T.Box(k, { 1, 1, 1, 0.03 }, C.line)
        k.v = FS(k, "GameFontHighlight")
        k.v:SetPoint("TOPLEFT", 8, -4)
        k.l = FS(k, "GameFontDisableSmall")
        k.l:SetPoint("TOPLEFT", 8, -20)
        self.kpi[i] = k
    end

    self.tv = { gearTarget = "tankgear" }
    self:BuildCommon(p, "tank", self.tv)

    local acc = 0
    p:HookScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc >= 2 then acc = 0; D:Refresh() end
    end)
end


-- gemeinsame Bausteine (Upgrade-Kacheln, Wohin?, Ausruestungs-Puppe, Bereit?) fuer Tank und Fury
function D:CreateFury(v)
    local T = ns.T
    local C = T.C
    local p = v
    -- Fury-Karte
    local fc = T.Card(p)
    fc:SetPoint("TOPLEFT", 16, -110)
    fc:SetSize(LEFT_W, 150)
    Clickable(fc, "fury")
    local fcap = Cap(fc, "Fury · 2× Einhand")
    fcap:SetPoint("TOPLEFT", 14, -10)
    local pill = FS(fc, "GameFontHighlightSmall")
    pill:SetPoint("LEFT", fcap, "RIGHT", 10, 0)
    local open = FS(fc, "GameFontDisableSmall")
    open:SetPoint("TOPRIGHT", -14, -10)
    open:SetText("Details ›")
    local big = FS(fc, "GameFontNormalHuge", C.text)
    big:SetPoint("TOPLEFT", 14, -28)
    local bigSub = FS(fc, "GameFontDisableSmall")
    bigSub:SetPoint("BOTTOMLEFT", big, "BOTTOMRIGHT", 8, 3)
    -- Treffer-Balken 0..30 % mit Marken bei 8 % (Faehigkeiten) und 27 % (Auto-Angriffe)
    local hb = Bar(fc, LEFT_W - 28, 6)
    hb:SetPoint("TOPLEFT", 14, -60)
    local marks = {}
    for i = 1, 2 do
        local m = fc:CreateTexture(nil, "OVERLAY")
        m:SetTexture(T.WHITE)
        m:SetSize(2, 12)
        m:SetVertexColor(1, 1, 1, 0.7)
        marks[i] = m
    end
    local ml = {}
    for i = 1, 2 do ml[i] = FS(fc, "GameFontDisableSmall") end
    -- weisse Schlaege der Haupthand als Mini-Tafel
    local tbl = CreateFrame("Frame", nil, fc)
    tbl:SetSize(LEFT_W - 28, 10)
    tbl:SetPoint("TOPLEFT", 14, -82)
    local segs = {}
    local SEGC = { { 0.55, 0.58, 0.64 }, { 0.33, 0.86, 0.47 }, { 0.70, 0.55, 0.95 }, { 1.00, 0.33, 0.33 }, { 0.85, 0.85, 0.88 } }
    for i, c in ipairs(SEGC) do
        local t = tbl:CreateTexture(nil, "ARTWORK")
        t:SetTexture(T.WHITE)
        t:SetHeight(10)
        t:SetVertexColor(c[1], c[2], c[3], 0.85)
        segs[i] = t
    end
    local tblLb = FS(fc, "GameFontDisableSmall")
    tblLb:SetPoint("TOPLEFT", tbl, "BOTTOMLEFT", 0, -3)
    local kpi = {}
    for i = 1, 3 do
        local k = CreateFrame("Frame", nil, fc)
        k:SetSize((LEFT_W - 28 - 16) / 3, 30)
        k:SetPoint("TOPLEFT", 14 + (i - 1) * ((LEFT_W - 28 - 16) / 3 + 8), -112)
        T.Box(k, { 1, 1, 1, 0.03 }, C.line)
        k.v = FS(k, "GameFontHighlight")
        k.v:SetPoint("TOPLEFT", 8, -2)
        k.l = FS(k, "GameFontDisableSmall")
        k.l:SetPoint("TOPLEFT", 8, -17)
        kpi[i] = k
    end
    self.fc = { pill = pill, big = big, bigSub = bigSub, hb = hb, marks = marks, ml = ml, tbl = tbl, segs = segs, tblLb = tblLb, kpi = kpi }
    self.fv = { gearTarget = "furygear" }
    self:BuildCommon(p, "fury", self.fv)
end

function D:RefreshFury(L, plan)
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local fs = TK.FuryStats()
    local o = TK.Offense(L, fs.level)
    local white = o.miss + (fs.dw and TK.DW_PENALTY or 0)
    local F = self.fc
    local capped = fs.hit >= o.miss - 0.001
    F.pill:SetText(capped and (Hx.ok .. "Treffer-Cap erreicht|r") or (Hx.warn .. "Treffer-Cap fehlt|r"))
    F.big:SetText(TK.Pct(fs.hit) .. Hx.dim .. " / " .. TK.Pct(o.miss) .. "|r")
    F.bigSub:SetText(capped and ("Treffer für Fähigkeiten – erreicht · Auto-Angriffe " .. TK.Pct(white)) or ("Treffer für Fähigkeiten – noch " .. TK.Pct(o.miss - fs.hit)))
    local scale = math.max(30, white + 2)
    F.hb:Set(fs.hit / scale, capped and C.ok or C.warn)
    for i, v in ipairs({ o.miss, white }) do
        local x = (LEFT_W - 28) * v / scale
        F.marks[i]:ClearAllPoints()
        F.marks[i]:SetPoint("TOPLEFT", F.hb, "TOPLEFT", x - 1, 3)
        F.ml[i]:ClearAllPoints()
        F.ml[i]:SetPoint("BOTTOM", F.marks[i], "TOP", 0, 1)
        F.ml[i]:SetText(TK.Pct(v, 0))
    end
    local t = TK.FuryTable(fs, L, "mh")
    local x, W = 0, LEFT_W - 28
    for i, k in ipairs({ "miss", "dodge", "glance", "crit", "hit" }) do
        local w = W * (t[k] or 0) / 100
        local seg = F.segs[i]
        seg:ClearAllPoints()
        if w >= 0.5 then seg:SetPoint("TOPLEFT", F.tbl, "TOPLEFT", x, 0); seg:SetWidth(w); seg:Show() else seg:Hide() end
        x = x + w
    end
    local critCap = 100 - t.raw.miss - t.raw.dodge - t.raw.glance
    F.tblLb:SetText(string.format("Weiße Schläge Haupthand: %s verfehlt · %s ausgewichen · %s gestreift · %s krit.",
        TK.Pct(t.miss), TK.Pct(t.dodge), TK.Pct(t.glance), TK.Pct(t.crit)))
    local k = F.kpi
    k[1].v:SetText((fs.crit < critCap and Hx.text or Hx.warn) .. TK.Pct(fs.crit) .. "|r" .. Hx.dim .. " / " .. TK.Pct(critCap) .. "|r")
    k[1].l:SetText("Krit / Krit-Cap (weiß)")
    k[2].v:SetText((fs.exp >= o.dodge - 0.001 and Hx.ok or Hx.warn) .. TK.Pct(fs.exp) .. "|r" .. Hx.dim .. " / " .. TK.Pct(o.dodge) .. "|r")
    k[2].l:SetText("Waffenkunde (von hinten)")
    k[3].v:SetText(fs.dw and (Hx.ok .. "2× Einhand|r") or (Hx.bad .. "fehlt|r"))
    local sp = function(v) return v and (string.format("%.2f", v):gsub("%.", ",")) or "?" end
    k[3].l:SetText(fs.dw and ("Tempo " .. sp(fs.mhSpeed) .. " / " .. sp(fs.ohSpeed)) or "Waffen")
    self:RefreshCommon(self.fv, "fury", fs, plan)
end

local function SpecKey()
    local sp = TK.Spec()
    return sp and ((sp.group or 1) .. ":" .. sp.idx) or "?"
end
function D:SetMode(m)
    local d = TK.db()
    d.dash, d.dashSpec = m, SpecKey()
    D:Refresh()
end
function D:Mode(s)
    local d = TK.db()
    if d.dash and d.dashSpec == SpecKey() then return d.dash end
    d.dash, d.dashSpec = nil, nil
    return (TK.SpecRole(s))
end

function D:Refresh()
    if not self.panel then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local s = TK.Stats()
    local mode = self:Mode(s)
    for _, b in ipairs(self.roleBtns) do T.SetActive(b, b.mode == mode) end
    self.tankView:SetShown(mode == "tank")
    self.furyView:SetShown(mode == "fury")
    local L = TK.TargetLevel(s)
    local plan = TK.UpgradePlan(nil, mode)

    -- Streifen
    local fn, sn = nil, nil
    if UnitFullName then local ok, a, b = pcall(UnitFullName, "player"); if ok then fn, sn = ns.S(a), ns.S(b) end end
    if not fn and UnitName then fn, sn = UnitName("player") end
    local full = fn and (ns.FullName and ns.FullName(fn, sn) or fn) or "?"
    self.who:SetText(full .. Hx.dim .. "  ·  Stufe " .. s.level .. "|r")
    local sp = TK.Spec()
    self.spec:SetText(sp and ("Skillung: " .. sp.main .. "  " .. Hx.dim .. (sp.points and (sp.points .. "  ") or "") .. "›  " .. (sp.role == "tank" and "Tank" or "DD") .. "|r")
        or (Hx.warn .. "Skillung nicht lesbar – Rolle nach Ausrüstung|r"))
    local role, why = TK.Role(s)
    local specRole = TK.SpecRole(s)
    for _, b in ipairs(self.roleBtns) do
        b:SetText((b.mode == "tank" and "Tank" or "Fury") .. (b.mode == specRole and "  |TInterface\\COMMON\\Indicator-Green:10|t" or ""))
    end
    if mode ~= specRole then why = Hx.warn .. "Nur angeschaut – deine Skillung ist " .. (specRole == "tank" and "Tank" or "Fury") .. "|r" end
    self.roleSub:SetText(why)
    self.bisCap:SetText("Pre-BiS " .. (mode == "fury" and "Fury" or "Tank") .. "  " .. Hx.text .. plan.bis .. "/" .. plan.all .. "|r" .. Hx.dim .. "  ·  gut+ " .. plan.good .. "|r")
    local order = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
    for i, sid in ipairs(order) do
        local c = TK.RankColor(plan.res[sid].rank)
        self.segs[i]:SetVertexColor(c[1], c[2], c[3], 0.9)
    end

    if mode == "fury" then
        self:RefreshFury(L, plan)
        return
    end
    local _, t0, t1 = TK.Breakpoints(s, L)

    -- Tank-Karte
    local defGoal = 5 * L + 125
    local immune = s.def >= defGoal
    self.pill:SetText(immune and (Hx.ok .. "krit-immun|r") or (Hx.warn .. "noch nicht krit-immun|r"))
    self.big:SetText(TK.Num(s.def) .. Hx.dim .. " / " .. defGoal .. "|r")
    self.bigSub:SetText(immune and "Verteidigung – erreicht" or ("Verteidigung – noch " .. TK.Num(defGoal - s.def)))
    self.defBar:Set((s.def - 5 * s.level) / math.max(1, defGoal - 5 * s.level), immune and C.ok or C.warn)
    local keys = { "miss", "dodge", "parry", "block", "crit", "crush", "hit" }
    local x, W = 0, LEFT_W - 28
    for i, k in ipairs(keys) do
        local w = W * (t0[k] or 0) / 100
        local seg = self.tblSegs[i]
        seg:ClearAllPoints()
        if w >= 0.5 then seg:SetPoint("TOPLEFT", self.tbl, "TOPLEFT", x, 0); seg:SetWidth(w); seg:Show() else seg:Hide() end
        x = x + w
    end
    self.tblLb:SetText(string.format("Boss-Schläge: %s vermieden/geblockt · %s krit. · %s Schmetterschlag · mit Schildblock %s",
        TK.Pct(math.min(100, t0.avoid)), TK.Pct(t0.crit), TK.Pct(t0.crush), TK.Pct(math.min(100, t1.avoid))))
    local dr = TK.ArmorDR(s.armor, L)
    local eh = s.hp / math.max(0.25, 1 - dr / 100)
    local o = TK.Offense(L, s.level)
    local k = self.kpi
    k[1].v:SetText(TK.Num(eh)); k[1].l:SetText("effektives Leben (" .. TK.Num(s.hp) .. " HP)")
    k[2].v:SetText((t0.avoid >= 100 and Hx.ok or (t1.avoid >= 100 and Hx.warn or Hx.bad)) .. (t0.avoid >= 100 and "ja" or (t1.avoid >= 100 and "mit Schildblock" or "nein")) .. "|r")
    k[2].l:SetText("unschmetterbar")
    k[3].v:SetText((s.hit >= o.miss - 0.001 and Hx.ok or Hx.warn) .. TK.Pct(s.hit) .. "|r" .. Hx.dim .. " / " .. TK.Pct(o.miss) .. "|r")
    k[3].l:SetText("Trefferchance (Bedrohung)")

    self:RefreshCommon(self.tv, "tank", s, plan)
end



ns.Suite:RegisterModule({
    id = "warri",
    name = "Warri",
    subName = "Übersicht",
    icon = "Interface\\Icons\\INV_Sword_27",
    desc = "Dein Krieger in seiner aktiven Skillung: Stand, BiS-Fortschritt, nächste Upgrades",
    create = function(p) D:Create(p) end,
    onShow = function() TK.Dirty() D:Refresh() end,
})
