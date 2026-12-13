-- CBAS - Ansicht PvP: Weg zu Rang 14 (Hochkriegsfuerst / Grossmarschall)
-- Kopf: Rang + Balken ueber alle 14 Raenge mit Wochengrenze. Darunter: Diese Woche, Prognose,
-- Ehre & Belohnung, Fahrplan (10 Saisonwochen), Wochenplan (Reihenfolge) und eigene BG-Werte.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local PV = ns.PvP
local UI = {}
PV.UI = UI

local function FS(p, font, col)
    local f = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if col then f:SetTextColor(col[1], col[2], col[3]) end
    f:SetJustifyH("LEFT")
    return f
end
local function Tex(p, layer, sub)
    local t = p:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
    t:SetTexture(ns.T.WHITE)
    return t
end
-- Tooltip mit wechselndem Text: einmal einhaengen, Text liegt am Element
local function DynTip(w)
    w:EnableMouse(true)
    w:HookScript("OnEnter", function(self)
        local t = rawget(self, "_tipT")
        if not t then return end
        local C = ns.T.C
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(t, 1, 1, 1, 1, true)
        local b = rawget(self, "_tipB")
        if b then GameTooltip:AddLine(b, C.dim[1], C.dim[2], C.dim[3], true) end
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
end
local function SetTip(w, t, b) rawset(w, "_tipT", t); rawset(w, "_tipB", b) end

local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t"
local OPEN = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14|t"
local WAIT = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:14|t"

local function Card(p, title)
    local T = ns.T
    local c = T.Card(p)
    c.cap = FS(c, "GameFontNormalSmall", T.C.accentHi)
    c.cap:SetPoint("TOPLEFT", 12, -9)
    c.cap:SetText(T.Upper(title))
    DynTip(c)
    return c
end

function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C

    -- Kopf: Rang, Ziel, Balken
    local hero = T.Card(p)
    self.hero = hero
    hero.icon = hero:CreateTexture(nil, "ARTWORK")
    hero.icon:SetSize(40, 40)
    hero.icon:SetPoint("TOPLEFT", 12, -10)
    hero.rank = FS(hero, "GameFontHighlightLarge")
    hero.rank:SetPoint("TOPLEFT", 62, -12)
    hero.sub = FS(hero, "GameFontDisableSmall")
    hero.sub:SetPoint("TOPLEFT", 62, -34)
    hero.goal = FS(hero, "GameFontNormal", C.accentHi)
    hero.goal:SetPoint("TOPRIGHT", -14, -12)
    hero.goal:SetJustifyH("RIGHT")
    hero.left = FS(hero, "GameFontDisableSmall")
    hero.left:SetPoint("TOPRIGHT", -14, -32)
    hero.left:SetJustifyH("RIGHT")
    hero.barBg = Tex(hero, "BACKGROUND", 1)
    hero.barBg:SetVertexColor(1, 1, 1, 0.07)
    hero.barBg:SetHeight(12)
    hero.fill = Tex(hero, "ARTWORK", 1)
    hero.fill:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.9)
    hero.fill:SetHeight(12)
    hero.capZone = Tex(hero, "ARTWORK", 0)
    hero.capZone:SetVertexColor(1, 1, 1, 0.10)
    hero.capZone:SetHeight(12)
    hero.capMark = Tex(hero, "OVERLAY", 2)
    hero.capMark:SetVertexColor(C.warn[1], C.warn[2], C.warn[3], 1)
    hero.capMark:SetSize(2, 20)
    hero.capTxt = FS(hero, "GameFontNormalSmall", C.warn)
    hero.ticks, hero.nums = {}, {}
    for r = 1, PV.MAXRANK do
        local t = Tex(hero, "OVERLAY", 1)
        t:SetVertexColor(0, 0, 0, 0.55)
        t:SetSize(1, 12)
        hero.ticks[r] = t
        local n = FS(hero, "GameFontDisableSmall")
        n:SetJustifyH("CENTER")
        n:SetWidth(24)
        n:SetText(r)
        hero.nums[r] = n
    end
    DynTip(hero)

    -- Zeile 2
    self.week = Card(p, "Diese Woche")
    self.fc = Card(p, "Prognose Rang 14")
    self.hon = Card(p, "Ehre & Belohnung")
    for _, c in ipairs({ self.week, self.fc, self.hon }) do
        c.big = FS(c, "GameFontHighlightLarge")
        c.big:SetPoint("TOPLEFT", 12, -26)
        c.l1 = FS(c, "GameFontHighlightSmall")
        c.l1:SetPoint("TOPLEFT", 12, -50)
        c.l2 = FS(c, "GameFontDisableSmall")
        c.l2:SetPoint("TOPLEFT", 12, -66)
        c.l3 = FS(c, "GameFontDisableSmall")
        c.l3:SetPoint("TOPLEFT", 12, -82)
        for _, f in ipairs({ c.big, c.l1, c.l2, c.l3 }) do f:SetWordWrap(false) end
        c.bar = Tex(c, "ARTWORK", 1)
        c.barBg = Tex(c, "BACKGROUND", 1)
        c.barBg:SetVertexColor(1, 1, 1, 0.07)
        c.barBg:SetPoint("BOTTOMLEFT", 12, 10)
        c.barBg:SetHeight(5)
        c.bar:SetPoint("BOTTOMLEFT", 12, 10)
        c.bar:SetHeight(5)
    end

    -- Fahrplan: 10 Saisonwochen
    self.plan = Card(p, "Fahrplan")
    self.plan.cells = {}
    for w = 1, PV.WEEKS do
        local c = CreateFrame("Frame", nil, self.plan)
        T.Box(c, C.card, C.line)
        c.wk = FS(c, "GameFontDisableSmall")
        c.wk:SetPoint("TOPLEFT", 6, -5)
        c.dt = FS(c, "GameFontDisableSmall")
        c.dt:SetPoint("TOPRIGHT", -6, -5)
        c.dt:SetJustifyH("RIGHT")
        c.rk = FS(c, "GameFontHighlight")
        c.rk:SetPoint("BOTTOMLEFT", 6, 6)
        c.mk = FS(c, "GameFontHighlightSmall")
        c.mk:SetPoint("BOTTOMRIGHT", -5, 6)
        c.mk:SetJustifyH("RIGHT")
        DynTip(c)
        self.plan.cells[w] = c
    end

    -- Zeile 4: Wochenplan + BGs
    self.todo = Card(p, "Wochenplan – in dieser Reihenfolge")
    self.todo.lines = {}
    for i = 1, 7 do
        local l = CreateFrame("Frame", nil, self.todo)
        l:SetHeight(18)
        l.t = FS(l, "GameFontHighlightSmall")
        l.t:SetPoint("LEFT", 0, 0)
        l.t:SetWordWrap(false)
        DynTip(l)
        self.todo.lines[i] = l
    end
    self.todo.legacy = FS(self.todo, "GameFontDisableSmall")
    self.todo.legacy:SetPoint("BOTTOMLEFT", 12, 9)
    self.todo.legacy:SetWordWrap(false)

    self.bgs = Card(p, "Deine BGs – Rangpunkte pro Stunde")
    self.bgs.head = {}
    self.bgs.rows = {}
    self.bgs.note = FS(self.bgs, "GameFontDisableSmall")
    self.bgs.note:SetPoint("BOTTOMLEFT", 12, 9)
    self.bgs.note:SetWordWrap(false)
    self.bgs.empty = FS(self.bgs, "GameFontDisable")
    self.bgs.empty:SetPoint("TOPLEFT", 12, -34)
    self.bgs.empty:SetJustifyV("TOP")
    self.bgs.empty:SetText("Noch keine BGs gemessen.\nCBAS zählt ab jetzt jedes BG mit: Rangpunkte, Ehre,\nDauer inkl. Wartezeit und Sieg. Nach 2–3 Spielen je Karte\nsiehst du hier, wo du am schnellsten aufsteigst.")
    for i, h in ipairs({ "Karte", "Spiele", "Siege", "Ø RP", "Ø Dauer", "RP/Std." }) do
        local f = FS(self.bgs, "GameFontDisableSmall")
        f:SetText(h)
        self.bgs.head[i] = f
    end

    self.foot = FS(p, "GameFontDisableSmall")
    self.foot:SetPoint("BOTTOMLEFT", 18, 6)
    self.foot:SetWordWrap(false)

    self.tick = 0
    p:HookScript("OnUpdate", function(_, el)
        self.tick = self.tick + el
        if self.tick > 15 then self.tick = 0; self:Refresh() end
    end)
    PV.Changed = function() if self.panel and self.panel:IsVisible() then self:Refresh() end end
    self:Layout(860, 545)
end

-- Groesse (onResize): alles waechst mit der Breite, Zeile 4 mit der Hoehe
function UI:Layout(w, h)
    if not self.panel then return end
    local W = math.max(828, (w or 860) - 32)
    local Hh = math.max(545, h or 545)
    self.W, self.H = W, Hh
    local x0, y = 16, -38
    local hero = self.hero
    hero:ClearAllPoints()
    hero:SetPoint("TOPLEFT", x0, y)
    hero:SetSize(W, 92)
    self.barX, self.barW = 14, W - 28
    hero.barBg:ClearAllPoints()
    hero.barBg:SetPoint("TOPLEFT", self.barX, -58)
    hero.barBg:SetWidth(self.barW)
    y = y - 100
    local gap = 8
    local cw = math.floor((W - 2 * gap) / 3)
    for i, c in ipairs({ self.week, self.fc, self.hon }) do
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", x0 + (i - 1) * (cw + gap), y)
        c:SetSize(cw, 112)
        for _, f in ipairs({ c.big, c.l1, c.l2, c.l3 }) do f:SetWidth(cw - 24) end
        c.barBg:SetWidth(cw - 24)
        c.barW = cw - 24
    end
    y = y - 120
    self.plan:ClearAllPoints()
    self.plan:SetPoint("TOPLEFT", x0, y)
    self.plan:SetSize(W, 74)
    local cellW = math.floor((W - 24 - 9 * 6) / PV.WEEKS)
    for i, c in ipairs(self.plan.cells) do
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", 12 + (i - 1) * (cellW + 6), -26)
        c:SetSize(cellW, 40)
    end
    y = y - 82
    local restH = Hh - (-y) - 24
    local lw = math.floor(W * 0.52)
    self.todo:ClearAllPoints()
    self.todo:SetPoint("TOPLEFT", x0, y)
    self.todo:SetSize(lw, restH)
    for i, l in ipairs(self.todo.lines) do
        l:ClearAllPoints()
        l:SetPoint("TOPLEFT", 12, -28 - (i - 1) * 19)
        l:SetWidth(lw - 24)
        l.t:SetWidth(lw - 24)
    end
    self.todo.legacy:SetWidth(lw - 24)
    self.todoMax = math.max(3, math.floor((restH - 28 - 26) / 19))
    local bw = W - lw - gap
    self.bgs:ClearAllPoints()
    self.bgs:SetPoint("TOPLEFT", x0 + lw + gap, y)
    self.bgs:SetSize(bw, restH)
    self.bgs.note:SetWidth(bw - 24)
    -- Spalten: Karte flexibel, Rest fest (rechtsbuendig)
    local fixed = { 44, 44, 50, 56, 60 }
    local sum = 0
    for _, v in ipairs(fixed) do sum = sum + v end
    local mapW = bw - 24 - sum
    self.cols = { { 12, mapW } }
    local x = 12 + mapW
    for _, v in ipairs(fixed) do self.cols[#self.cols + 1] = { x, v }; x = x + v end
    for i, f in ipairs(self.bgs.head) do
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", self.cols[i][1], -28)
        f:SetWidth(self.cols[i][2] - 4)
        f:SetJustifyH(i == 1 and "LEFT" or "RIGHT")
    end
    self.bgMax = math.max(2, math.floor((restH - 44 - 26) / 18))
    self.foot:SetWidth(W)
    self:Refresh()
end

function UI:BGRow(i)
    local r = self.bgs.rows[i]
    if r then return r end
    r = CreateFrame("Frame", nil, self.bgs)
    r:SetHeight(18)
    r.bg = Tex(r, "BACKGROUND", 0)
    r.bg:SetAllPoints()
    r.c = {}
    for k = 1, 6 do r.c[k] = FS(r, k == 1 and "GameFontHighlightSmall" or "GameFontHighlightSmall") ; r.c[k]:SetWordWrap(false) end
    DynTip(r)
    self.bgs.rows[i] = r
    return r
end

local function SetIcon(tex, rank, faction)
    local ok
    if rank and rank > 0 then
        ok = pcall(tex.SetAtlas, tex, "UI-Character-Info-Honor-Icon-" .. rank, false)
        if ok and tex.GetAtlas and not tex:GetAtlas() then ok = false end
        if not ok then tex:SetTexture(string.format("Interface\\PvPRankBadges\\PvPRank%02d", rank)) end
    else
        tex:SetTexture(faction == "Alliance" and "Interface\\TargetingFrame\\UI-PVP-Alliance" or "Interface\\TargetingFrame\\UI-PVP-Horde")
    end
end

function UI:Refresh()
    if not self.panel or not self.W then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local st = PV.Read()
    if st.live then PV.Save(st) end
    local fac = st.faction
    local goalName = PV.Title(PV.MAXRANK, fac)

    -- Kopf
    local hero = self.hero
    SetIcon(hero.icon, st.rank, fac)
    hero.rank:SetText(st.rank > 0 and ("Rang " .. st.rank .. "  ·  " .. PV.Title(st.rank, fac)) or PV.Title(0, fac))
    local nextTxt = st.rank < PV.MAXRANK and ("noch " .. PV.Num(math.max(0, st.need - st.inRank)) .. " RP bis Rang " .. (st.rank + 1) .. " (" .. PV.Title(st.rank + 1, fac) .. ")") or "Höchster Rang"
    hero.sub:SetText(PV.Num(st.total) .. " Rangpunkte" .. Hx.dim .. "  ·  " .. nextTxt .. "  ·  Saisonwoche " .. st.week .. (st.week <= PV.WEEKS and (" von " .. PV.WEEKS) or "") .. "|r"
        .. (st.live and "" or (Hx.warn .. "  ·  " .. (st.stale and "letzter Stand" or "Spiel liefert keine Rangdaten") .. "|r")))
    hero.goal:SetText(st.done and (Hx.ok .. goalName .. " – geschafft!|r") or ("Ziel: " .. goalName .. " (Rang 14)"))
    hero.left:SetText(st.done and "" or ("noch " .. PV.Num(st.left) .. " von " .. PV.Num(st.goal) .. " RP" .. Hx.warn .. "  ·  Grenze diese Woche: Rang " .. st.capRank .. "|r"))
    local BW, BX = self.barW, self.barX
    local function X(pts) return BX + math.max(0, math.min(1, pts / st.goal)) * BW end
    hero.fill:ClearAllPoints()
    hero.fill:SetPoint("TOPLEFT", BX, -58)
    hero.fill:SetWidth(math.max(0.01, X(st.total) - BX))
    hero.fill:SetVertexColor(st.done and C.ok[1] or C.accent[1], st.done and C.ok[2] or C.accent[2], st.done and C.ok[3] or C.accent[3], 0.9)
    hero.capZone:ClearAllPoints()
    hero.capZone:SetPoint("TOPLEFT", X(st.total), -58)
    hero.capZone:SetWidth(math.max(0.01, X(math.max(st.total, st.capPts)) - X(st.total)))
    hero.capZone:SetShown(st.capPts > st.total)
    hero.capMark:ClearAllPoints()
    hero.capMark:SetPoint("TOP", hero, "TOPLEFT", X(st.capPts), -54)
    hero.capMark:SetShown(not st.done and st.capPts < st.goal)
    hero.capTxt:ClearAllPoints()
    hero.capTxt:SetPoint("BOTTOM", hero, "TOPLEFT", math.min(X(st.capPts), BX + BW - 60), -53)
    hero.capTxt:SetText("")
    for r = 1, PV.MAXRANK do
        local px = X(PV.TotalFor(r))
        hero.ticks[r]:ClearAllPoints()
        hero.ticks[r]:SetPoint("TOPLEFT", px - 1, -58)
        hero.ticks[r]:SetShown(r < PV.MAXRANK)
        local n = hero.nums[r]
        n:ClearAllPoints()
        n:SetPoint("TOP", hero, "TOPLEFT", px - 6, -73)
        local col = r <= st.rank and Hx.ok or (r <= st.capRank and Hx.text or Hx.dim)
        n:SetText(col .. r .. (PV.LEGACY_RANK[r] and "*" or "") .. "|r")
    end
    SetTip(hero, "Rang 14 = " .. goalName,
        "Rangpunkte bekommst du aus BGs und PvP-Quests (Field of Honor in Gadgetzan); das Feiertags-BG gibt mehr. Sie verfallen nicht, starten aber jede Saison neu.\n\n"
        .. "Gelb = höchster Stand, den das Spiel diese Woche erlaubt. Punkte darüber gehen verloren – spiel dann für Ehre, BG-Ruf oder pausier.\n"
        .. "* = Rang gibt einen Legacy-Punkt.\n\nQuelle: " .. (st.live and "Spiel (Charakterfenster › PvP)" or "gespeicherter Stand / Tabelle"))

    -- Diese Woche
    local wk = self.week
    local capTxt = "Grenze: Rang " .. st.capRank .. " · " .. PV.Num(st.capPts) .. " RP" .. (st.byLevel and (Hx.warn .. " (Stufe " .. (st.level or "?") .. ")|r") or "")
    if st.done then
        wk.big:SetText(Hx.ok .. "Fertig – Rang 14|r")
        wk.l1:SetText("Rangpunkte zählen nicht mehr.")
        wk.l2:SetText("Jetzt: Ehre für Waffen, BG-Ruf für Legacy.")
        wk.l3:SetText("")
    elseif st.capped then
        wk.big:SetText(Hx.ok .. "Wochengrenze erreicht|r")
        wk.l1:SetText(capTxt)
        if st.byLevel then
            wk.l2:SetText("Weiter erst mit Stufe " .. (st.lvlCap < 5 and 40 or (st.lvlCap < 7 and 50 or 60)) .. ".")
        else
            local nw = st.week + 1
            wk.l2:SetText("Ab " .. PV.Date(nw) .. ": bis Rang " .. PV.CapRank(nw) .. " (+" .. PV.Num(PV.TotalFor(PV.CapRank(nw)) - st.capPts) .. " RP)")
        end
        wk.l3:SetText("Mehr RP verfallen – lieber Ehre/BG-Ruf.")
    else
        wk.big:SetText("noch " .. PV.Num(st.toCap) .. " RP")
        wk.l1:SetText(capTxt)
        local games, sec, b = PV.ToCapPlan(st)
        wk.l2:SetText(games and ("≈ " .. games .. " Spiele " .. b.map .. (sec and (" · ~" .. PV.Dur(sec)) or "")) or "Spielzahl folgt, sobald CBAS BGs gemessen hat")
        wk.l3:SetText(st.weekGain and ("diese Woche verdient: +" .. PV.Num(st.weekGain) .. " RP" .. (st.weekGainPart and " (seit CBAS mitzählt)" or "")) or "")
    end
    local prevCap = st.week > 1 and PV.TotalFor(PV.CapRank(st.week - 1)) or 0
    local span = math.max(1, st.capPts - prevCap)
    local pct = st.done and 1 or math.max(0, math.min(1, (st.total - prevCap) / span))
    wk.bar:SetWidth(math.max(0.01, wk.barW * pct))
    wk.bar:SetVertexColor((st.capped or st.done) and C.ok[1] or C.warn[1], (st.capped or st.done) and C.ok[2] or C.warn[2], (st.capped or st.done) and C.ok[3] or C.warn[3], 0.9)
    SetTip(wk, "Wochengrenze",
        "Jede Saisonwoche (Reset Mittwoch) hebt das Spiel die Grenze an. Wer zurückliegt, holt bis zur Grenze auf – verpasste Wochen sind nicht verloren.\n\n"
        .. "Unter Stufe 60 gilt zusätzlich eine Grenze nach Stufe: Rang 3 ab 10, Rang 5 ab 40, Rang 7 ab 50, alles ab 60.\n\n"
        .. "Die Spielzahl rechnet mit deinem besten gemessenen BG (Ø Rangpunkte je Spiel, Zeit inkl. Warteschlange).")

    -- Prognose
    local fc = self.fc
    local pace, paceN = PV.Pace()
    local f = PV.Forecast(st, pace)
    if f.done then
        fc.big:SetText(Hx.ok .. goalName .. "|r")
        fc.l1:SetText("Rang 14 erreicht.")
        fc.l2:SetText(""); fc.l3:SetText("")
    else
        local ew = f.earliest
        fc.big:SetText("Woche " .. ew .. Hx.dim .. " · ab " .. PV.Date(ew) .. "|r")
        fc.l1:SetText("frühestens – wenn du jede Woche die Grenze holst")
        if pace and f.paceWeek then
            local late = f.paceWeek > ew
            fc.l2:SetText("Dein Tempo Ø " .. PV.Num(pace) .. " RP/Woche → " .. (late and Hx.warn or Hx.ok) .. "Woche " .. f.paceWeek .. " (" .. PV.Date(f.paceWeek) .. ")|r")
        else
            local wl = math.max(1, PV.WEEKS - st.week + 1)
            fc.l2:SetText("Dafür nötig: Ø " .. PV.Num(st.left / wl) .. " RP je Woche (" .. wl .. (wl == 1 and " Woche" or " Wochen") .. ")")
        end
        if f.needLevel then fc.l3:SetText(Hx.warn .. "Erst mit Stufe 60 sind alle Ränge offen.|r")
        elseif st.seasonEnd then fc.l3:SetText("Saison endet in " .. PV.Dur(st.seasonEnd))
        else fc.l3:SetText("Rangpunkte verfallen nicht innerhalb der Saison") end
    end
    local planPct = math.max(0, math.min(1, st.total / math.max(1, st.capPts)))
    fc.bar:SetWidth(math.max(0.01, fc.barW * math.min(1, st.total / st.goal)))
    fc.bar:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.8)
    SetTip(fc, "Prognose", "Rang 14 ist frühestens in Saisonwoche 10 erreichbar (Saisonstart " .. date("%d.%m.%Y", PV.START) .. ").\n\n"
        .. "„Dein Tempo“ nimmt den Schnitt deiner bisherigen Wochen (" .. (paceN or 0) .. " gemessen) und rechnet die Wochengrenzen mit ein.\n"
        .. "Im Plan bist du, wenn du jede Woche die Grenze erreichst (" .. math.floor(planPct * 100 + 0.5) .. " % der aktuellen Grenze).")

    -- Ehre & Belohnung
    local ho = self.hon
    local hv, hmax = st.honor, st.honorMax or PV.HONOR_CAP
    if hv then
        local full = hv >= hmax * 0.9
        ho.big:SetText((full and Hx.warn or "") .. "Ehre " .. PV.Num(hv) .. Hx.dim .. " / " .. PV.Num(hmax) .. "|r")
        ho.bar:SetWidth(math.max(0.01, ho.barW * math.min(1, hv / hmax)))
        ho.bar:SetVertexColor(full and C.warn[1] or 0.85, full and C.warn[2] or 0.70, full and C.warn[3] or 0.25, 0.9)
    else
        ho.big:SetText("Ehre ?")
        ho.bar:SetWidth(0.01)
    end
    local nr, ntxt = PV.NextReward(st.rank)
    if nr then
        ho.l1:SetText("Nächste Belohnung: Rang " .. nr .. (nr > st.capRank and (Hx.dim .. " (ab W" .. self:WeekForRank(nr) .. ")|r") or ""))
        ho.l2:SetText(ntxt)
    else
        ho.l1:SetText("Alle Rang-Belohnungen freigeschaltet")
        ho.l2:SetText("")
    end
    ho.l3:SetText((hv and hv >= hmax * 0.9) and (Hx.warn .. "Ehre fast voll – ausgeben, zählt nicht für den Rang|r")
        or "Ehre kauft Ausrüstung, der Rang schaltet sie frei")
    SetTip(ho, "Ehre & Belohnungen", "Ehre ist nur Währung (max. " .. PV.Num(hmax) .. ") – damit kaufst du PvP-Ausrüstung. Sie macht dich keinen Rang höher.\n\n"
        .. "Der Rang schaltet frei, WAS du kaufen darfst. Tipp aus Guides: Ehre und BG-Marken kurz vor Rang 14 horten, damit du die Waffen sofort kaufen kannst – aber nicht über die Obergrenze.")

    -- Fahrplan
    local c0 = PV.db().chars[PV.Key()]
    for w, c in ipairs(self.plan.cells) do
        local cr = PV.CapRank(w, w == st.week and st.apiWeekMax or nil)
        local pts = PV.TotalFor(cr)
        c.wk:SetText("W" .. w)
        c.dt:SetText(PV.Date(w))
        c.rk:SetText("Rang " .. cr)
        local seen = c0 and c0.w and c0.w[w]
        local mark, bg, border = "", C.card, C.line
        if w < st.week then
            if seen and seen >= pts then mark, border = CHECK, { C.ok[1], C.ok[2], C.ok[3], 0.5 }
            elseif st.total >= PV.TotalFor(PV.CapRank(st.week, st.apiWeekMax)) or st.total >= pts then mark = Hx.dim .. "aufgeholt|r"
            elseif seen then mark = Hx.warn .. PV.Num(pts - seen) .. "|r"
            else mark = Hx.dim .. "–|r" end
            c.rk:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        elseif w == st.week then
            bg, border = { C.accent[1], C.accent[2], C.accent[3], 0.10 }, { C.accent[1], C.accent[2], C.accent[3], 0.9 }
            mark = st.capped and CHECK or (Hx.accent .. "jetzt|r")
            c.rk:SetTextColor(C.text[1], C.text[2], C.text[3])
        else
            c.rk:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
            if w == PV.WEEKS then mark = Hx.accent .. "Ziel|r" end
        end
        T.Box(c, bg, border)
        c.mk:SetText(mark)
        SetTip(c, "Saisonwoche " .. w .. " (ab " .. PV.Date(w) .. ")",
            "Grenze: Rang " .. cr .. " " .. PV.Title(cr, fac) .. " · " .. PV.Num(pts) .. " RP" .. (PV.UNLOCK[cr] and ("\nBelohnung Rang " .. cr .. ": " .. PV.UNLOCK[cr]) or "")
            .. (seen and ("\nDein Stand in dieser Woche: " .. PV.Num(seen) .. " RP") or "")
            .. ((w == 4 or w == 7 or w == 10) and "\nField of Honor gibt diese Woche einen Legacy-Punkt." or ""))
    end

    -- Wochenplan
    local items = self:Todo(st)
    local Tm = self.todo
    for i, l in ipairs(Tm.lines) do
        local it = items[i]
        if it and i <= (self.todoMax or 7) then
            l.t:SetText(it.icon .. " " .. it.text .. (it.detail and (Hx.dim .. "  –  " .. it.detail .. "|r") or ""))
            SetTip(l, it.tipT or it.text, it.tip)
            l:Show()
        else
            l:Hide()
        end
    end
    local have, total, parts = PV.Legacy(st)
    local bits = {}
    for _, pt in ipairs(parts) do bits[#bits + 1] = pt[1] .. " " .. pt[2] .. "/" .. pt[3] end
    Tm.legacy:SetText("Legacy-Punkte aus PvP: " .. Hx.text .. have .. "/" .. total .. "|r" .. Hx.dim .. "  (" .. table.concat(bits, " · ") .. ")|r")

    -- BGs
    local list = PV.MapStats()
    local B = self.bgs
    B.empty:SetShown(#list == 0)
    for _, f in ipairs(B.head) do f:SetShown(#list > 0) end
    local best = PV.Best()
    for i = 1, math.max(#B.rows, math.min(#list, self.bgMax or 6)) do
        local s = i <= (self.bgMax or 6) and list[i] or nil
        local r = s and self:BGRow(i) or B.rows[i]
        if r then
            if not s then r:Hide() else
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", 0, -44 - (i - 1) * 18)
                r:SetWidth(B:GetWidth())
                local isBest = best and s.map == best.map
                r.bg:SetVertexColor(C.ok[1], C.ok[2], C.ok[3], isBest and 0.08 or 0)
                local vals = {
                    (isBest and (Hx.ok .. "★ |r") or "") .. s.map, s.n,
                    s.known > 0 and (math.floor(s.win / s.known * 100 + 0.5) .. " %") or "?",
                    s.avg and PV.Num(s.avg) or "–", s.mins and (math.floor(s.mins + 0.5) .. " Min.") or "–",
                    s.rph and ((isBest and Hx.ok or "") .. PV.Num(s.rph) .. "|r") or "–" }
                for k, fs in ipairs(r.c) do
                    fs:ClearAllPoints()
                    fs:SetPoint("LEFT", self.cols[k][1], 0)
                    fs:SetWidth(self.cols[k][2] - 4)
                    fs:SetJustifyH(k == 1 and "LEFT" or "RIGHT")
                    fs:SetText(tostring(vals[k]))
                end
                SetTip(r, s.map, s.n .. " Spiele gemessen, davon " .. s.rpN .. " unter der Wochengrenze.\n"
                    .. "Ehre gesamt: " .. PV.Num(s.h) .. "\n"
                    .. "RP pro Stunde rechnet Spielzeit + Warteschlange – so siehst du, welches BG dich wirklich am schnellsten hochbringt.")
                r:Show()
            end
        end
    end
    local cur = PV.CurGame()
    B.note:SetText(cur and (Hx.accent .. "Läuft: " .. PV.Short(cur.m) .. " seit " .. PV.Dur(time() - cur.t) .. "|r")
        or "inkl. Wartezeit · Spiele an der Grenze zählen nicht · letzte " .. PV.GAMES_DAYS .. " Tage")

    self.foot:SetText(Hx.dim .. "Daten: " .. (st.live and "Spiel (Rangpunkte live)" or "Tabelle/gespeichert") .. " · Grenzen je Woche laut Datamining · /crap pvp|r")
end

-- erste Saisonwoche, deren Grenze einen Rang erlaubt
function UI:WeekForRank(r)
    for w = 1, PV.WEEKS do if PV.CAP[w] >= r then return w end end
    return PV.WEEKS
end

-- Wochenplan: Reihenfolge laut Guides (Field of Honor, Feiertags-BG, schnellstes BG bis zur Grenze)
function UI:Todo(st)
    local Hx = ns.T.HEX
    local out = {}
    local function add(done, text, detail, tipT, tip, icon)
        out[#out + 1] = { icon = icon or (done and CHECK or OPEN), text = done and (Hx.dim .. text .. "|r") or text, detail = detail, tipT = tipT, tip = tip }
    end
    if st.done then
        add(true, "Rang 14 erreicht", nil, nil, "Glückwunsch!")
    end
    -- 1. Field of Honor
    local TR = ns.Tracker
    local first = TR and TR.FOH_FIRST or 96912
    local open = {}
    if (st.level or 0) >= 60 then
        for k = 1, math.min(st.week, PV.WEEKS) do
            local ok, done = pcall(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or function() return false end, first + k - 1)
            if not (ok and ns.S(done)) then open[#open + 1] = k end
        end
        local goals = TR and TR.FOH_GOALS or {}
        add(#open == 0, "Field of Honor (Gadgetzan)",
            #open == 0 and "alle Stufen erledigt" or ((#open == 1 and ("Woche " .. open[1]) or (#open .. " Stufen offen")) .. (goals[open[1]] and (": " .. goals[open[1]]) or "")),
            "Field of Honor – Wizzik Dustfizz", "Gadgetzan (51.8, 27.2). Je Saisonwoche eine Stufe mit Ehre und Rangpunkten, verpasste Stufen kannst du nachholen. Woche 4, 7 und 10 geben je einen Legacy-Punkt.\nZuerst machen: die Rangpunkte sind sicher und sparen BG-Zeit.")
    else
        add(false, "Field of Honor", "ab Stufe 60 (Gadgetzan)", nil, "Die Field-of-Honor-Kette gibt es erst auf Stufe 60.", WAIT)
    end
    -- 2. Feiertags-BG
    local hol = PV.HolidayBG()
    add(st.capped, "Feiertags-BG spielen", hol and (hol .. " gibt diese Woche mehr") or "welches? PvP-Fenster (H) zeigt es",
        "Feiertags-BG", "Ein BG pro Woche gibt mehr Ehre und mehr Rangpunkte. Solange die Grenze nicht erreicht ist, zuerst dort anmelden.", (not st.capped) and (hol and OPEN or WAIT) or CHECK)
    -- 3. bis zur Grenze im schnellsten BG
    local b = PV.Best()
    local games, sec = PV.ToCapPlan(st)
    add(st.capped or st.done, "Bis zur Wochengrenze spielen",
        st.capped and "erreicht" or (b and ("am schnellsten: " .. b.map .. (games and (" · ≈ " .. games .. " Spiele" .. (sec and (", ~" .. PV.Dur(sec)) or "")) or "")) or ("noch " .. PV.Num(st.toCap) .. " RP · bestes BG noch unbekannt")),
        "Schnellstes BG", "Wähle dein Haupt-BG nach Rangpunkten pro Stunde (mit Warteschlange), nicht nach Ehre pro Spiel. CBAS misst das rechts für dich.")
    -- 4. danach
    if st.capped and not st.done then
        add(false, "Grenze voll: BG-Ruf oder Ehre sammeln", "Darkspear-Inseln bringt Ruf + Ehre zusammen",
            "Nach der Grenze", "Weitere Rangpunkte verfallen. Jetzt lohnt BG-Ruf (Ehrfürchtig = Legacy-Punkt) oder Ehre für Ausrüstung.", WAIT)
    end
    -- 5. Stufe
    if (st.level or 60) < 60 then
        add(false, "Stufe 60 erreichen", "unter 60 endet der Rang bei " .. st.lvlCap, nil, "Rang 3 ab Stufe 10, Rang 5 ab 40, Rang 7 ab 50, alles Weitere ab 60 (Spielerberichte).", WAIT)
    end
    -- 6. Ehre im Blick
    if st.honor and st.honor >= (st.honorMax or PV.HONOR_CAP) * 0.9 then
        add(false, "Ehre ausgeben", PV.Num(st.honor) .. " von " .. PV.Num(st.honorMax or PV.HONOR_CAP), nil, "Über der Obergrenze verfällt jede weitere Ehre.")
    end
    -- 7. BG-Ruf
    local reps, low = PV.BGRep(), {}
    for _, e in ipairs(reps) do if not (e.reaction and e.reaction >= 8) then low[#low + 1] = e.map end end
    if #low > 0 and (st.level or 0) >= 60 then
        add(false, "BG-Ruf auf Ehrfürchtig", #low .. " offen: " .. table.concat(low, ", "), "BG-Ruf",
            "Jede BG-Fraktion auf Ehrfürchtig gibt einen Legacy-Punkt (4 insgesamt). Marken bei den Quartiermeistern abgeben.", WAIT)
    end
    return out
end

ns.Suite:RegisterModule({
    id = "pvp",
    name = "PvP",
    icon = "Interface\\Icons\\INV_BannerPVP_01",
    desc = "Dein Weg zu Rang 14: Rangpunkte, Wochengrenze, Prognose, schnellstes BG",
    create = function(p) UI:Create(p) end,
    onShow = function() UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})

-- Cockpit: Rangpunkte bis zur Wochengrenze
-- keine Cockpit-Zeile mehr (seit 2.67.1, Spielerwunsch); PV.HomeRow bleibt fuer Tests/spaeter
