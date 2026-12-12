-- CBAS - Jaeger: Oberflaeche
--   Leveln: bessere Teile fuer deine Stufe (Quelle/Quest/Gebiet) + Quests fuer dich
--   Jaeger (Uebersicht): Streifen (Skillung, Begleiter, Munition, Stufe bzw. Pre-BiS),
--     "Naechste Schritte" (Coach), unten Ablauf | Upgrades | Consumables, rechts Puppe + Bereit?
--   Erste Schritte: Faehigkeiten nach Stufe (gelernt / beim Lehrer holen / spaeter) + Tipps je Stufenabschnitt
--   Ausruestung: Tabelle wie Warri (Rolle "hunter")
-- Feste Kompositionen (860x545) -> werden beim Vergroessern automatisch gezoomt.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local HU = ns.Hunter
local D = {}
HU.Dash = D
local G = {}
HU.Guide = G

local LEFT_W, RX, RW = 540, 572, 272
local ICON = { bad = "ReadyCheck-NotReady", warn = "ReadyCheck-Waiting", ok = "ReadyCheck-Ready" }
local function Ic(state, size)
    local t = ICON[state]
    if not t then return "|TInterface\\Common\\Indicator-Gray:" .. (size or 12) .. "|t" end
    return "|TInterface\\RaidFrame\\" .. t .. ":" .. (size or 12) .. "|t"
end
HU.Icon = Ic

local function FS(p, font, c)
    local fs = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    if c then fs:SetTextColor(c[1], c[2], c[3]) end
    return fs
end
local function Cap(p, text)
    local fs = FS(p, "GameFontNormalSmall", ns.T.C.accentHi)
    fs:SetText(ns.T.Upper(text))
    return fs
end
local function Bar(p, w, h)
    local T = ns.T
    local f = CreateFrame("Frame", nil, p)
    f:SetSize(w, h)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(T.WHITE)
    bg:SetAllPoints()
    bg:SetVertexColor(1, 1, 1, 0.06)
    local fg = f:CreateTexture(nil, "ARTWORK")
    fg:SetTexture(T.WHITE)
    fg:SetPoint("TOPLEFT")
    fg:SetPoint("BOTTOMLEFT")
    function f:Set(frac, col)
        frac = math.max(0, math.min(1, frac or 0))
        if frac < 0.005 then fg:Hide() else fg:Show(); fg:SetWidth(w * frac) end
        fg:SetVertexColor(col[1], col[2], col[3], 0.9)
    end
    return f
end

-- Klick auf einen Coach-Punkt: passende Ansicht
HU.COACH_TARGET = { weaponnew = "jaegerlvl", weaponold = "jaegerlvl", lvlgear = "jaegerlvl", pet = "jaegerlvl", empty = "jaegerlvl",
    trainer = "jaegerguide", ench = "jaegergear", hit = "jaegergear" }
HU.COACH_NAME = { jaegerlvl = "Jäger › Leveln", jaegerguide = "Jäger › Erste Schritte", jaegergear = "Jäger › Ausrüstung" }
local QCOL = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 }, { 1, 0.5, 0 } }

---------------------------------------------------------------------------
-- Uebersicht
---------------------------------------------------------------------------
function D:Pan()
    local p = HU.db().dpanel
    if p == "flow" or p == "up" or p == "cons" then return p end
    local lvl = UnitLevel and UnitLevel("player") or 1
    return (ns.S(lvl) or 1) >= 60 and "up" or "flow"
end

function D:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C

    -- Streifen
    local hero = T.Card(p)
    hero:SetPoint("TOPLEFT", 16, -36)
    hero:SetSize(828, 64)
    local icon = hero:CreateTexture(nil, "ARTWORK")
    icon:SetSize(40, 40)
    icon:SetPoint("LEFT", 14, 0)
    icon:SetTexture("Interface\\Icons\\INV_Weapon_Bow_07")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    self.who = FS(hero, "GameFontNormalLarge", C.text)
    self.who:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -2)
    self.spec = FS(hero, "GameFontHighlightSmall", C.dim)
    self.spec:SetPoint("TOPLEFT", self.who, "BOTTOMLEFT", 0, -4)
    self.spec:SetWidth(250)
    self.spec:SetWordWrap(false)
    local pc = FS(hero, "GameFontDisableSmall")
    pc:SetPoint("TOPLEFT", 300, -9)
    pc:SetText("Begleiter & Munition")
    self.petLine = FS(hero, "GameFontHighlightSmall")
    self.petLine:SetPoint("TOPLEFT", 300, -25)
    self.petLine:SetWidth(300)
    self.petLine:SetWordWrap(false)
    self.ammoLine = FS(hero, "GameFontHighlightSmall")
    self.ammoLine:SetPoint("TOPLEFT", 300, -41)
    self.ammoLine:SetWidth(300)
    self.ammoLine:SetWordWrap(false)
    -- rechts: Stufe (unter 60) bzw. Pre-BiS (60)
    self.rCap = FS(hero, "GameFontDisableSmall")
    self.rCap:SetPoint("TOPRIGHT", -18, -12)
    self.rCap:SetJustifyH("RIGHT")
    self.xp = Bar(hero, 187, 8)
    self.xp:SetPoint("TOPRIGHT", -18, -36)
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
    segHit:SetScript("OnMouseUp", function() ns.Suite:Toggle("jaegergear") end)
    T.Tip(segHit, "Fortschritt", "Unter Stufe 60: Erfahrung bis zur nächsten Stufe. Auf 60: jedes Feld ist ein Platz – gold = BiS, grün = sehr gut, blau = gut, grau = Option, gelb = nicht in der Liste, dunkel = leer. Klick: Ausrüstung.")

    -- Naechste Schritte
    local cc = T.Card(p)
    cc:SetPoint("TOPLEFT", 16, -110)
    cc:SetSize(LEFT_W, 150)
    local ccap = Cap(cc, "Nächste Schritte")
    ccap:SetPoint("TOPLEFT", 14, -10)
    self.coachN = FS(cc, "GameFontDisableSmall")
    self.coachN:SetPoint("TOPRIGHT", -14, -10)
    self.coachN:SetJustifyH("RIGHT")
    self.coach = {}
    for i = 1, 5 do
        local r = CreateFrame("Frame", nil, cc)
        r:SetSize(LEFT_W - 28, 23)
        r:SetPoint("TOPLEFT", 14, -26 - (i - 1) * 24)
        r.ic = FS(r, "GameFontHighlightSmall")
        r.ic:SetPoint("TOPLEFT", 0, -1)
        r.t = FS(r, "GameFontHighlightSmall")
        r.t:SetPoint("TOPLEFT", 20, 0)
        r.t:SetWidth(LEFT_W - 50)
        r.t:SetWordWrap(false)
        r.w = FS(r, "GameFontDisableSmall")
        r.w:SetPoint("TOPLEFT", 20, -12)
        r.w:SetWidth(LEFT_W - 50)
        r.w:SetWordWrap(false)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            if not s.e then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            GameTooltip:SetText(s.e.title, 1, 1, 1, 1, true)
            GameTooltip:AddLine(s.e.why, C.dim[1], C.dim[2], C.dim[3], true)
            if HU.COACH_TARGET[s.e.key] then GameTooltip:AddLine("Klick: " .. HU.COACH_NAME[HU.COACH_TARGET[s.e.key]], C.accentHi[1], C.accentHi[2], C.accentHi[3]) end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        r:SetScript("OnMouseUp", function(s)
            local t = s.e and HU.COACH_TARGET[s.e.key]
            if t then ns.Suite:Toggle(t) end
        end)
        self.coach[i] = r
    end

    -- unten links: Ablauf | Upgrades | Consumables, rechts Puppe (Warri-Bausteine, Rolle "hunter")
    local V = { gearTarget = "jaegergear" }
    V.getPan = function() return D:Pan() end
    V.setPan = function(k) HU.db().dpanel = k end
    V.onPan = function() D:Refresh() end
    self.V = V
    TK.Dash:BuildCommon(p, "hunter", V)
    -- Reihenfolge der Knoepfe: Ablauf zuerst
    local fb = T.Button(p, "Ablauf", 70, 20, "normal")
    fb.key = "flow"
    fb:SetScript("OnClick", function() V.setPan("flow"); V.onPan() end)
    T.Tip(fb, "Ablauf im Kampf", "Was du im Kampf nacheinander drückst – aus den Fähigkeiten, die du schon kannst.")
    fb:SetPoint("TOPLEFT", 16, -266)
    V.tabs[1]:ClearAllPoints(); V.tabs[1]:SetPoint("TOPLEFT", 90, -266)
    V.tabs[2]:ClearAllPoints(); V.tabs[2]:SetPoint("TOPLEFT", 178, -266)
    V.tabs[#V.tabs + 1] = fb

    local fv = CreateFrame("Frame", nil, p)
    fv:SetAllPoints(p)
    self.flowView = fv
    local fc = T.Card(fv)
    fc:SetPoint("TOPLEFT", 16, -292)
    fc:SetSize(LEFT_W, 248)
    local fcap = Cap(fc, "Dein Ablauf im Kampf")
    fcap:SetPoint("TOPLEFT", 14, -10)
    local fsrc = FS(fc, "GameFontDisableSmall")
    fsrc:SetPoint("TOPRIGHT", -14, -10)
    fsrc:SetJustifyH("RIGHT")
    fsrc:SetText("aus deinen gelernten Fähigkeiten")
    self.flow = {}
    for i = 1, 9 do
        local r = CreateFrame("Frame", nil, fc)
        r:SetSize(LEFT_W - 28, 23)
        r:SetPoint("TOPLEFT", 14, -28 - (i - 1) * 24)
        r.n = FS(r, "GameFontNormal", C.accentHi)
        r.n:SetPoint("TOPLEFT", 0, -2)
        r.t = FS(r, "GameFontHighlightSmall")
        r.t:SetPoint("TOPLEFT", 20, 0)
        r.t:SetWidth(LEFT_W - 50)
        r.t:SetWordWrap(false)
        r.w = FS(r, "GameFontDisableSmall")
        r.w:SetPoint("TOPLEFT", 20, -12)
        r.w:SetWidth(LEFT_W - 50)
        r.w:SetWordWrap(false)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            if not s.e then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            GameTooltip:SetText(s.e.text, 1, 1, 1, 1, true)
            GameTooltip:AddLine(s.e.why, C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        self.flow[i] = r
    end

    local acc = 0
    p:HookScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc >= 2 then acc = 0; D:Refresh() end
    end)
end

function D:Refresh()
    if not self.panel then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local list, s = HU.Coach()
    local L = s.level

    -- Streifen
    local fn, sn
    if UnitFullName then local ok, a, b = pcall(UnitFullName, "player"); if ok then fn, sn = ns.S(a), ns.S(b) end end
    if not fn and UnitName then fn, sn = UnitName("player") end
    local full = fn and (ns.FullName and ns.FullName(fn, sn) or fn) or "?"
    self.who:SetText(full .. Hx.dim .. "  ·  Stufe " .. L .. "|r")
    local sp = L >= 10 and TK.Spec() or nil
    local SPEC = { "Tierherrschaft", "Treffsicherheit", "Überleben" }
    if sp then
        self.spec:SetText("Skillung: " .. (sp.main or SPEC[sp.idx] or "?") .. Hx.dim .. (sp.points and ("  " .. sp.points) or "") .. "|r")
    else
        self.spec:SetText(Hx.dim .. (L < 10 and "Talente ab Stufe 10" or "noch keine Talente verteilt") .. "|r")
    end
    if not HU.IsHunter() then self.spec:SetText(Hx.warn .. "Kein Jäger – Werte nur zur Ansicht|r") end
    local pet = HU.Pet()
    if pet.has then
        local h = HU.HAPPY_DE[pet.happy]
        local hc = pet.happy == 1 and Hx.bad or (pet.happy == 2 and Hx.warn or Hx.ok)
        self.petLine:SetText((pet.name or "Begleiter") .. Hx.dim .. (pet.family and (" · " .. pet.family) or "") .. (type(pet.level) == "number" and (" · Stufe " .. pet.level) or "") .. "|r"
            .. (pet.dead and ("  " .. Hx.bad .. "tot|r") or (h and ("  " .. hc .. h .. "|r") or "")))
    else
        self.petLine:SetText(Hx.dim .. (L >= 10 and "kein Begleiter dabei" or "Begleiter ab Stufe 10") .. "|r")
    end
    local w, a, q = HU.Weapon(), HU.Ammo(), HU.Quiver()
    local at
    if not w then at = Hx.bad .. "keine Fernkampfwaffe|r"
    else
        at = (HU.KIND_DE[w.kind] or "Waffe") .. (s.rdps and (Hx.dim .. " · " .. string.format("%.1f", s.rdps):gsub("%.", ",") .. " DPS|r") or "")
        if w.ammo and a.slot then
            local n = a.count or 0
            at = at .. Hx.dim .. "  ·  Munition |r" .. ((n == 0 and Hx.bad) or (n < 200 and Hx.warn) or Hx.text) .. n .. "|r"
        end
        at = at .. Hx.dim .. "  ·  " .. (q and ((q.kind == "bullet" and "Beutel" or "Köcher") .. " ja") or "kein Köcher") .. "|r"
    end
    self.ammoLine:SetText(at)
    local plan = TK.UpgradePlan(nil, "hunter")
    local order = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
    if L >= 60 then
        self.xp:Hide()
        self.rCap:SetText("Pre-BiS Jäger  " .. Hx.text .. plan.bis .. "/" .. plan.all .. "|r" .. Hx.dim .. "  ·  gut+ " .. plan.good .. "|r")
        for i, sid in ipairs(order) do
            local r = plan.res[sid]
            local c = (r and not r.skip) and TK.RankColor(r.rank) or { 0.15, 0.16, 0.18 }
            self.segs[i]:SetVertexColor(c[1], c[2], c[3], 0.9)
            self.segs[i]:Show()
        end
    else
        for _, sg in ipairs(self.segs) do sg:Hide() end
        local cur = ns.S(UnitXP and UnitXP("player")) or 0
        local max = ns.S(UnitXPMax and UnitXPMax("player")) or 1
        local frac = (type(cur) == "number" and type(max) == "number" and max > 0) and cur / max or 0
        self.rCap:SetText("Stufe " .. L .. Hx.dim .. " › " .. (L + 1) .. "  ·  |r" .. math.floor(frac * 100) .. " %")
        self.xp:Show()
        self.xp:Set(frac, C.accent)
    end

    -- Naechste Schritte
    local open = 0
    for _, e in ipairs(list) do if e.state == "bad" or e.state == "warn" then open = open + 1 end end
    self.coachN:SetText(open > 0 and (open .. (open == 1 and " wichtiger Punkt" or " wichtige Punkte")) or (Hx.ok .. "alles im grünen Bereich|r"))
    for i, r in ipairs(self.coach) do
        local e = list[i]
        r.e = e
        if e then
            r.ic:SetText(Ic(e.state, 14))
            local col = (e.state == "bad" and Hx.bad) or (e.state == "warn" and Hx.warn) or (e.state == "ok" and Hx.ok) or Hx.text
            r.t:SetText(col .. e.title .. "|r")
            r.w:SetText(e.why)
            r:Show()
        else
            r:Hide()
        end
    end

    -- unten links + Puppe
    local V = self.V
    TK.Dash:RefreshCommon(V, "hunter", TK.Stats(), plan)
    local pan = self:Pan()
    self.flowView:SetShown(pan == "flow")
    if pan == "flow" then
        local steps = HU.Flow()
        for i, r in ipairs(self.flow) do
            local e = steps[i]
            r.e = e
            if e then r.n:SetText(i); r.t:SetText(e.text); r.w:SetText(e.why); r:Show() else r:Hide() end
        end
    end
    -- unter 60: Puppe nach Qualitaet statt Rang, Mitte = durchschnittliche Gegenstandsstufe
    if L < 60 then
        local rows = TK.Gear("hunter")
        local sum, n, byId = 0, 0, {}
        for _, r in ipairs(rows) do byId[r.slot.id] = r; if r.ilvl then sum = sum + r.ilvl; n = n + 1 end end
        for sid, b in pairs(V.doll) do
            local r = byId[sid]
            local c = r and r.link and (QCOL[r.quality or 1] or QCOL[1]) or { 0.25, 0.26, 0.30 }
            T.Box(b, { 0, 0, 0, 0.4 }, { c[1], c[2], c[3], 1 })
        end
        V.mid:SetText(n > 0 and tostring(math.floor(sum / n + 0.5)) or "–")
        if V.midSub then V.midSub:SetText("Ø Gegenstandsstufe") end
        V.leg:SetText(Hx.dim .. "Rahmen = Qualität\nBiS-Ränge ab Stufe 60|r")
        if V.src then V.src:SetText("Fernkampfwaffe zuerst verbessern!") end
    else
        if V.midSub then V.midSub:SetText("Plätze BiS") end
        if V.src then V.src:SetText(TK.ROLES.hunter.src) end
    end
end

---------------------------------------------------------------------------
-- Erste Schritte: Faehigkeiten nach Stufe + Tipps
---------------------------------------------------------------------------
local ROW_H, HEAD_H, COL_W, LIST_TOP, LIST_H = 20, 18, 252, -32, 438
function G:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C
    local intro = FS(p, "GameFontHighlightSmall", C.dim)
    intro:SetPoint("TOPLEFT", 16, -38)
    intro:SetWidth(828)
    intro:SetText(Ic("ok") .. " gelernt   " .. Ic("warn") .. " jetzt beim Jägerlehrer holen   " .. Ic("dim") .. " später.  Stufen wie in Classic – ob du eine Fähigkeit kannst, liest CBAS direkt aus dem Spiel. Maus drauf = wofür.")
    local lc = T.Card(p)
    lc:SetPoint("TOPLEFT", 16, -60)
    lc:SetSize(LEFT_W, 480)
    self.lc = lc
    local lcap = Cap(lc, "Fähigkeiten")
    lcap:SetPoint("TOPLEFT", 14, -10)
    self.sum = FS(lc, "GameFontDisableSmall")
    self.sum:SetPoint("TOPRIGHT", -14, -10)
    self.sum:SetJustifyH("RIGHT")
    self.rows, self.heads = {}, {}
    for i = 1, 44 do
        local r = CreateFrame("Frame", nil, lc)
        r:SetSize(COL_W, ROW_H)
        r.ic = r:CreateTexture(nil, "ARTWORK")
        r.ic:SetSize(16, 16)
        r.ic:SetPoint("LEFT", 0, 0)
        r.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.st = FS(r, "GameFontHighlightSmall")
        r.st:SetPoint("RIGHT", 0, 0)
        r.st:SetJustifyH("RIGHT")
        r.st:SetWidth(84)
        r.name = FS(r, "GameFontHighlightSmall")
        r.name:SetPoint("LEFT", 22, 0)
        r.name:SetPoint("RIGHT", r.st, "LEFT", -4, 0)
        r.name:SetWordWrap(false)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            local e = s.e
            if not e then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            local ok = GameTooltip.SetSpellByID and pcall(GameTooltip.SetSpellByID, GameTooltip, e.id)
            if not ok then GameTooltip:SetText(HU.SpellName(e), 1, 1, 1) end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("CBAS: " .. e.why, C.accentHi[1], C.accentHi[2], C.accentHi[3], true)
            if e.lvl then GameTooltip:AddLine("Lernstufe (Classic): " .. e.lvl, C.dim[1], C.dim[2], C.dim[3]) else GameTooltip:AddLine("Talent", C.dim[1], C.dim[2], C.dim[3]) end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        r:Hide()
        self.rows[i] = r
    end
    for i = 1, 6 do
        local h = FS(lc, "GameFontNormalSmall", C.accentHi)
        h:Hide()
        self.heads[i] = h
    end

    local tc = T.Card(p)
    tc:SetPoint("TOPLEFT", RX, -60)
    tc:SetSize(RW, 480)
    self.tCap = Cap(tc, "Jetzt wichtig")
    self.tCap:SetPoint("TOPLEFT", 14, -10)
    self.tips = FS(tc, "GameFontHighlightSmall")
    self.tips:SetPoint("TOPLEFT", 14, -30)
    self.tips:SetWidth(RW - 28)
    self.tips:SetSpacing(4)
    self.next = FS(tc, "GameFontDisableSmall")
    self.next:SetPoint("TOPLEFT", self.tips, "BOTTOMLEFT", 0, -14)
    self.next:SetWidth(RW - 28)
    self.next:SetSpacing(3)
    local spec = Cap(tc, "Welche Skillung?")
    spec:SetPoint("BOTTOMLEFT", 14, 96)
    local st = FS(tc, "GameFontHighlightSmall")
    st:SetPoint("TOPLEFT", spec, "BOTTOMLEFT", 0, -6)
    st:SetWidth(RW - 28)
    st:SetSpacing(3)
    st:SetText("Leveln: Tierherrschaft – der Begleiter tankt und hält viel aus.\nAuf 60: Treffsicherheit (stärkste Schüsse) oder Tierherrschaft. Talente lassen sich beim Lehrer zurücksetzen.")
end

function G:Refresh()
    if not self.panel then return end
    local T = ns.T
    local Hx = T.HEX
    local L = ns.S(UnitLevel and UnitLevel("player")) or 1
    local rows, heads = self.rows, self.heads
    local maxL = math.floor(LIST_H / ROW_H)
    local col, y, ri, hi = 0, 0, 0, 0
    local nKnown, nNow = 0, 0
    local function pos(f, h)
        if y + h > LIST_H then col, y = col + 1, 0 end
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", self.lc, "TOPLEFT", 14 + col * (COL_W + 4), LIST_TOP - y)
        y = y + h
    end
    for _, cat in ipairs(HU.CATS) do
        local items = {}
        for _, e in ipairs(HU.SPELLS) do if e.cat == cat.key then items[#items + 1] = e end end
        for _, e in ipairs(HU.TALENT_SPELLS) do if e.cat == cat.key and HU.Known(e.id) then items[#items + 1] = e end end
        table.sort(items, function(a, b) return (a.lvl or 99) < (b.lvl or 99) end)
        if #items > 0 then
            if y > 0 and y + HEAD_H + ROW_H > LIST_H then col, y = col + 1, 0 end
            hi = hi + 1
            local h = heads[hi]
            if h then pos(h, HEAD_H); h:SetText(T.Upper(cat.name)); h:Show() end
            for _, e in ipairs(items) do
                ri = ri + 1
                local r = rows[ri]
                if not r then break end
                r.e = e
                pos(r, ROW_H)
                local tex = (C_Spell and C_Spell.GetSpellTexture and ns.S(C_Spell.GetSpellTexture(e.id))) or (GetSpellTexture and ns.S(GetSpellTexture(e.id)))
                r.ic:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
                local k = HU.Known(e.id)
                local name = HU.SpellName(e)
                if k == true then
                    nKnown = nKnown + 1
                    r.ic:SetDesaturated(false)
                    r.name:SetText(name)
                    r.st:SetText(Ic("ok") .. Hx.ok .. " gelernt|r")
                elseif e.lvl and L >= e.lvl and k == false then
                    nNow = nNow + 1
                    r.ic:SetDesaturated(false)
                    r.name:SetText(Hx.warn .. name .. "|r")
                    r.st:SetText(Ic("warn") .. Hx.warn .. (e.id == 1515 and " Quest" or " Lehrer") .. "|r")
                else
                    r.ic:SetDesaturated(true)
                    r.name:SetText(Hx.dim .. name .. "|r")
                    r.st:SetText(Hx.dim .. (e.lvl and ("ab Stufe " .. e.lvl) or "Talent") .. "|r")
                end
                r:Show()
            end
        end
    end
    for i = ri + 1, #rows do rows[i]:Hide(); rows[i].e = nil end
    for i = hi + 1, #heads do heads[i]:Hide() end
    self.sum:SetText(nKnown .. " gelernt" .. (nNow > 0 and ("  ·  " .. Hx.warn .. nNow .. " beim Lehrer abholen|r") or ""))
    local t = HU.TipsFor(L)
    self.tCap:SetText(T.Upper("Jetzt wichtig · " .. t.title))
    local lines = {}
    for _, x in ipairs(t.list) do lines[#lines + 1] = Hx.accent .. "›|r " .. x end
    self.tips:SetText(table.concat(lines, "\n"))
    local nxt
    for _, x in ipairs(HU.TIPS) do if x.from > L then nxt = x; break end end
    self.next:SetText(nxt and ("Als Nächstes (" .. nxt.title .. "): " .. nxt.list[1]) or "")
end

---------------------------------------------------------------------------
-- Leveln: Ausruestung fuer deine Stufe + Quests fuer dich
---------------------------------------------------------------------------
local LV = {}
HU.Lvl = LV
local LV_ROW, Q_ROW, Q_MAX = 33, 44, 10

function LV:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C
    local lc = T.Card(p)
    lc:SetPoint("TOPLEFT", 16, -36)
    lc:SetSize(LEFT_W, 504)
    self.cap = Cap(lc, "Ausrüstung für deine Stufe")
    self.cap:SetPoint("TOPLEFT", 14, -10)
    self.sum = FS(lc, "GameFontDisableSmall")
    self.sum:SetPoint("TOPRIGHT", -14, -10)
    self.sum:SetJustifyH("RIGHT")
    self.rows = {}
    for i = 1, #HU.LVL_SLOTS do
        local r = CreateFrame("Frame", nil, lc)
        r:SetSize(LEFT_W - 28, LV_ROW - 2)
        r:SetPoint("TOPLEFT", 14, -28 - (i - 1) * LV_ROW)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(T.WHITE)
        bg:SetAllPoints()
        bg:SetVertexColor(1, 1, 1, i % 2 == 0 and 0.025 or 0)
        r.slot = FS(r, "GameFontDisableSmall")
        r.slot:SetPoint("TOPLEFT", 4, -3)
        r.slot:SetWidth(76)
        r.worn = FS(r, "GameFontHighlightSmall")
        r.worn:SetPoint("TOPLEFT", 82, -2)
        r.worn:SetWidth(LEFT_W - 28 - 86)
        r.worn:SetWordWrap(false)
        r.sug = FS(r, "GameFontHighlightSmall")
        r.sug:SetPoint("TOPLEFT", 82, -16)
        r.sug:SetWidth(LEFT_W - 28 - 86)
        r.sug:SetWordWrap(false)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            local pl = s.p
            if not pl then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            local c1 = pl.sugg[1]
            local ok = c1 and GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, c1.e[4])
            if not ok then GameTooltip:SetText(pl.slot.name, 1, 1, 1) end
            GameTooltip:AddLine(" ")
            if #pl.sugg == 0 then
                GameTooltip:AddLine("Für deine Stufe kennt CBAS nichts Besseres auf diesem Platz.", C.dim[1], C.dim[2], C.dim[3], true)
            end
            for _, c in ipairs(pl.sugg) do
                GameTooltip:AddLine(HU.ItemName(c.e), C.accentHi[1], C.accentHi[2], C.accentHi[3])
                GameTooltip:AddLine("  " .. HU.GearSource(c.e) .. (c.now and "" or ("  ·  ab Stufe " .. c.need)), C.dim[1], C.dim[2], C.dim[3], true)
                if c.est then GameTooltip:AddLine("  Vergleich geschätzt – das Spiel lädt die Werte noch.", C.dim[1], C.dim[2], C.dim[3], true) end
                if c.have then GameTooltip:AddLine("  Liegt in deinen Taschen – anlegen!", C.ok[1], C.ok[2], C.ok[3]) end
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Quelle: " .. HU.LEVEL_SOURCE .. ". Verglichen wird die Gegenstandsstufe.", C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        self.rows[i] = r
    end

    local qc = T.Card(p)
    qc:SetPoint("TOPLEFT", RX, -36)
    qc:SetSize(RW, 504)
    local qcap = Cap(qc, "Quests für dich")
    qcap:SetPoint("TOPLEFT", 14, -10)
    self.qn = FS(qc, "GameFontDisableSmall")
    self.qn:SetPoint("TOPRIGHT", -14, -10)
    self.qn:SetJustifyH("RIGHT")
    self.qrows = {}
    for i = 1, Q_MAX do
        local r = CreateFrame("Frame", nil, qc)
        r:SetSize(RW - 28, Q_ROW - 2)
        r:SetPoint("TOPLEFT", 14, -28 - (i - 1) * Q_ROW)
        r.stripe = r:CreateTexture(nil, "ARTWORK")
        r.stripe:SetTexture(T.WHITE)
        r.stripe:SetWidth(2)
        r.stripe:SetPoint("TOPLEFT")
        r.stripe:SetPoint("BOTTOMLEFT")
        r.t = FS(r, "GameFontHighlightSmall")
        r.t:SetPoint("TOPLEFT", 8, -1)
        r.t:SetWidth(RW - 28 - 30)
        r.t:SetWordWrap(false)
        r.rw = FS(r, "GameFontHighlightSmall", C.accentHi)
        r.rw:SetPoint("TOPLEFT", 8, -14)
        r.rw:SetWidth(RW - 28 - 12)
        r.rw:SetWordWrap(false)
        r.z = FS(r, "GameFontDisableSmall")
        r.z:SetPoint("TOPLEFT", 8, -27)
        r.z:SetWidth(RW - 28 - 12)
        r.z:SetWordWrap(false)
        local x = T.Button(r, "x", 18, 16, "quiet")
        x:SetPoint("TOPRIGHT", 0, 0)
        x:SetScript("OnClick", function() if r.e then HU.HideQuest(r.e.key, true); LV:Refresh() end end)
        T.Tip(x, "Ausblenden", "Erledigt oder uninteressant? Klick blendet den Eintrag aus. Zurückholen: unten „Ausgeblendete zeigen“.")
        r.x = x
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            local e = s.e
            if not e then return end
            GameTooltip:SetOwner(s, "ANCHOR_LEFT")
            GameTooltip:SetText(e.title, 1, 1, 1, 1, true)
            if e.reward then GameTooltip:AddLine("Belohnung: " .. e.reward, C.accentHi[1], C.accentHi[2], C.accentHi[3], true) end
            if e.why then GameTooltip:AddLine(e.why, C.dim[1], C.dim[2], C.dim[3], true) end
            GameTooltip:AddLine(e.inLog and "Steht in deinem Questlog." or "Questnamen auf Englisch – im deutschen Client heißen sie evtl. anders.", C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        self.qrows[i] = r
    end
    local reset = T.Button(qc, "Ausgeblendete zeigen", 150, 20, "quiet")
    reset:SetPoint("BOTTOMLEFT", 8, 8)
    reset:SetScript("OnClick", function() HU.ResetHidden(); LV:Refresh() end)
    self.reset = reset
    self.none = FS(qc, "GameFontDisable")
    self.none:SetPoint("TOPLEFT", 14, -34)
    self.none:SetWidth(RW - 28)
    self.none:SetText("Gerade keine besondere Quest für deine Stufe.")

    local acc = 0
    p:HookScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc >= 3 then acc = 0; LV:Refresh() end
    end)
end

local function QHex(q)
    local c = QCOL[q or 1] or QCOL[1]
    return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255))
end

function LV:Refresh()
    if not self.panel then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local L = ns.S(UnitLevel and UnitLevel("player")) or 1
    local plan, nNow = HU.LevelPlan(L)
    self.cap:SetText(T.Upper("Ausrüstung für Stufe " .. L))
    self.sum:SetText(L >= 60 and (Hx.dim .. "auf 60: Jäger › Ausrüstung|r") or (nNow > 0 and (Hx.accent .. nNow .. (nNow == 1 and " Upgrade" or " Upgrades") .. " jetzt|r") or (Hx.ok .. "nichts Besseres bekannt|r")))
    for i, r in ipairs(self.rows) do
        local pl = plan[i]
        r.p = pl
        r.slot:SetText(pl.slot.name)
        local wt = {}
        for k = 1, #pl.slot.ids do
            local w = pl.worn[k]
            if w then wt[#wt + 1] = QHex(w.quality) .. w.name .. "|r" .. (w.ilvl and (Hx.dim .. " " .. w.ilvl .. "|r") or "")
            else wt[#wt + 1] = Hx.dim .. "leer|r" end
        end
        r.worn:SetText(table.concat(wt, Hx.dim .. "  ·  |r"))
        if #pl.sugg == 0 then
            r.sug:SetText(Ic("ok", 11) .. Hx.dim .. " passt für deine Stufe|r")
        else
            local st = {}
            for _, c in ipairs(pl.sugg) do
                local src = HU.GearSource(c.e)
                st[#st + 1] = (c.now and Hx.accent or Hx.warn) .. "› " .. HU.ItemName(c.e) .. "|r" .. Hx.dim .. " · " .. src .. "|r"
                    .. (c.now and "" or (Hx.warn .. " (ab " .. c.need .. ")|r")) .. (c.have and (Hx.ok .. " in Taschen|r") or "")
            end
            r.sug:SetText(table.concat(st, "   "))
        end
    end
    local list = HU.QuestList(L)
    local shown = 0
    for i, r in ipairs(self.qrows) do
        local e = list[i]
        r.e = e
        if e then
            shown = shown + 1
            local col = e.special and C.accent or C.accentHi
            r.stripe:SetVertexColor(col[1], col[2], col[3], e.soon and 0.35 or 0.9)
            r.t:SetText((e.soon and Hx.dim or "") .. e.title .. (e.soon and "|r" or ""))
            r.rw:SetText(e.reward or "")
            local z = HU.Zone(e.zone) or e.where
            local st = e.inLog and (Hx.ok .. "im Questlog|r") or (e.soon and (Hx.warn .. "ab Stufe " .. (e.from or "?") .. "|r") or (e.info and (Hx.dim .. "noch unbestätigt|r") or ""))
            r.z:SetText((z and (Hx.dim .. z .. "|r") or "") .. ((z and st ~= "") and Hx.dim .. "  ·  |r" or "") .. st)
            r:Show()
        else
            r:Hide()
        end
    end
    self.qn:SetText(#list > Q_MAX and (Q_MAX .. " von " .. #list) or (#list > 0 and tostring(#list) or ""))
    self.none:SetShown(shown == 0)
    local anyHidden = HU.db().qHide and next(HU.db().qHide) ~= nil
    self.reset:SetShown(anyHidden and true or false)
end

---------------------------------------------------------------------------
-- Ausruestung (Tabelle aus Warri, Rolle "hunter")
---------------------------------------------------------------------------
HU.Gear = TK.UI.NewGear("hunter")
table.insert(TK.UI.GEARS, HU.Gear)

function HU.Changed()
    if D.panel and D.panel:IsVisible() then D:Refresh() end
    if G.panel and G.panel:IsVisible() then G:Refresh() end
    if LV.panel and LV.panel:IsVisible() then LV:Refresh() end
end
TK.OnChanged(HU.Changed)

ns.Suite:RegisterModule({
    id = "jaeger",
    name = "Jäger",
    subName = "Übersicht",
    icon = "Interface\\Icons\\INV_Weapon_Bow_07",
    desc = "Dein Jäger: was jetzt wichtig ist, Begleiter, Munition, Ablauf im Kampf, Upgrades",
    create = function(p) D:Create(p) end,
    onShow = function() TK.Dirty() HU.Dirty() D:Refresh() end,
})

ns.Suite:RegisterModule({
    id = "jaegerlvl",
    name = "Leveln",
    parent = "jaeger",
    desc = "Bessere Teile für deine Stufe (mit Quest, Dungeon und Gebiet) und besondere Quests für Jäger",
    create = function(p) LV:Create(p) end,
    onShow = function() HU.Dirty() LV:Refresh() end,
})

ns.Suite:RegisterModule({
    id = "jaegerguide",
    name = "Erste Schritte",
    parent = "jaeger",
    desc = "Fähigkeiten nach Stufe (gelernt, beim Lehrer holen, später) und Tipps für deinen Stufenabschnitt",
    create = function(p) G:Create(p) end,
    onShow = function() G:Refresh() end,
})

ns.Suite:RegisterModule({
    id = "jaegergear",
    name = "Ausrüstung",
    parent = "jaeger",
    desc = "Jeder Platz: Jäger-Werte, Pre-BiS, nächstes Upgrade, Verzauberung, Haltbarkeit",
    create = function(p) HU.Gear:Create(p) end,
    onShow = function() HU.Gear:Refresh() end,
})

-- Lage: naechster Schritt aus dem Coach
ns.LageRow(function() return ns.Hunter.HomeRow() end)
