-- CBAS - Warri › Fury: Detail-Ansicht (2x Einhand)
-- Oben das Urteil (Treffer-Cap fuer Faehigkeiten?) + Gegner-Stufe, links drei Angriffstafeln
-- (Faehigkeiten, Haupthand weiss, Nebenhand weiss) und die Grenzen, rechts Werte und "Bereit?".
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local FU = {}
TK.FuryUI = FU

local SEG = {
    { key = "miss",   name = "Verfehlt",    col = { 0.55, 0.58, 0.64 } },
    { key = "dodge",  name = "Ausgewichen", col = { 0.33, 0.86, 0.47 } },
    { key = "glance", name = "Gestreift",   col = { 0.70, 0.55, 0.95 } },
    { key = "crit",   name = "Kritisch",    col = { 1.00, 0.33, 0.33 } },
    { key = "hit",    name = "Treffer",     col = { 0.85, 0.85, 0.88 } },
}
local LEVELS = { { 3, "Boss" }, { 2, "+2" }, { 1, "+1" }, { 0, "gleich" } }
local BAR_W, LX, LW, RX, RW = 400, 16, 410, 446, 398

local function Small(p, font, c)
    local fs = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    if c then fs:SetTextColor(c[1], c[2], c[3]) end
    return fs
end

local function Bar(p, y, label)
    local T = ns.T
    local f = CreateFrame("Frame", nil, p)
    f:SetSize(BAR_W, 14)
    f:SetPoint("TOPLEFT", LX, y)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(T.WHITE)
    bg:SetAllPoints()
    bg:SetVertexColor(1, 1, 1, 0.05)
    f.segs = {}
    for i, s in ipairs(SEG) do
        local t = f:CreateTexture(nil, "ARTWORK")
        t:SetTexture(T.WHITE)
        t:SetHeight(14)
        t:SetVertexColor(s.col[1], s.col[2], s.col[3], 0.9)
        f.segs[i] = t
    end
    f.label = Small(p, "GameFontDisableSmall")
    f.label:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 3)
    f.label:SetText(label)
    f.tail = Small(p, "GameFontHighlightSmall")
    f.tail:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, 3)
    f.tail:SetJustifyH("RIGHT")
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(s)
        if not s.t then return end
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        GameTooltip:SetText(s.label:GetText(), 1, 1, 1)
        for _, sg in ipairs(SEG) do
            local v, raw = s.t[sg.key] or 0, s.t.raw[sg.key]
            local txt = TK.Pct(v, 2)
            if raw and raw > v + 0.005 then txt = txt .. " (verdrängt von " .. TK.Pct(raw, 2) .. ")" end
            GameTooltip:AddDoubleLine(sg.name, txt, sg.col[1], sg.col[2], sg.col[3], 1, 1, 1)
        end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", GameTooltip_Hide)
    return f
end

local function Fill(f, t)
    f.t = t
    local x = 0
    for i, s in ipairs(SEG) do
        local w = BAR_W * (t[s.key] or 0) / 100
        local seg = f.segs[i]
        seg:ClearAllPoints()
        if w >= 0.5 then seg:SetPoint("TOPLEFT", f, "TOPLEFT", x, 0); seg:SetWidth(w); seg:Show() else seg:Hide() end
        x = x + w
    end
end

local function Icon(state)
    if state == "ok" then return "|TInterface\\RaidFrame\\ReadyCheck-Ready:13|t" end
    if state == "bad" then return "|TInterface\\RaidFrame\\ReadyCheck-NotReady:13|t" end
    if state == "warn" then return "|TInterface\\RaidFrame\\ReadyCheck-Waiting:13|t" end
    return "|TInterface\\Common\\Indicator-Gray:13|t"
end

function FU:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C
    local card = T.Card(p)
    card:SetPoint("TOPLEFT", 16, -36)
    card:SetSize(828, 70)
    self.cap = Small(card, "GameFontNormalSmall", C.accentHi)
    self.cap:SetPoint("TOPLEFT", 18, -12)
    self.head = card:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    self.head:SetPoint("TOPLEFT", 18, -28)
    self.head:SetPoint("RIGHT", -300, 0)
    self.head:SetJustifyH("LEFT")
    self.head:SetWordWrap(false)
    self.sub = Small(card, "GameFontHighlightSmall", C.dim)
    self.sub:SetPoint("TOPLEFT", self.head, "BOTTOMLEFT", 0, -4)
    self.sub:SetPoint("RIGHT", -300, 0)
    self.sub:SetWordWrap(false)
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
        b:SetScript("OnClick", function() TK.db().diff = lv[1]; TK.Dirty(); FU:Refresh() end)
        b.diff = lv[1]
        self.lvlBtns[#self.lvlBtns + 1] = b
        prev = b
    end

    local h1 = T.Section(p, "Angriffstafel – von hinten", LW)
    h1:SetPoint("TOPLEFT", LX, -122)
    self.barY = Bar(p, -152, "Fähigkeiten (Blutdurst, Wirbelwind ...)")
    self.barM = Bar(p, -184, "Haupthand – weiße Schläge")
    self.barO = Bar(p, -216, "Nebenhand – weiße Schläge")
    self.legend = {}
    for i, sg in ipairs(SEG) do
        local fs = Small(p, "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", LX + ((i - 1) % 3) * 138, -238 - math.floor((i - 1) / 3) * 15)
        fs:SetWidth(136)
        self.legend[i] = fs
    end

    local h2 = T.Section(p, "Grenzen", LW)
    h2:SetPoint("TOPLEFT", LX, -282)
    self.bp = {}
    for i = 1, 6 do
        local r = CreateFrame("Frame", nil, p)
        r:SetSize(LW, 30)
        r:SetPoint("TOPLEFT", LX, -298 - (i - 1) * 31)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(T.WHITE)
        bg:SetAllPoints()
        bg:SetVertexColor(1, 1, 1, 0.025)
        r.bar = r:CreateTexture(nil, "ARTWORK")
        r.bar:SetTexture(T.WHITE)
        r.bar:SetWidth(3)
        r.bar:SetPoint("TOPLEFT")
        r.bar:SetPoint("BOTTOMLEFT")
        r.name = Small(r, "GameFontHighlight")
        r.name:SetPoint("TOPLEFT", 10, -3)
        r.name:SetWidth(230)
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

    local wc = T.Card(p)
    wc:SetPoint("TOPLEFT", RX, -122)
    wc:SetSize(RW, 202)
    local wh = Small(wc, "GameFontNormalSmall", C.accentHi)
    wh:SetPoint("TOPLEFT", 14, -10)
    wh:SetText(T.Upper("Deine Werte"))
    self.vals = {}
    for i = 1, 22 do
        local col, row = math.floor((i - 1) / 11), (i - 1) % 11
        local fs = Small(wc, col == 0 and "GameFontDisableSmall" or "GameFontHighlightSmall")
        if col == 0 then fs:SetPoint("TOPLEFT", 14, -28 - row * 15); fs:SetWidth(170)
        else fs:SetPoint("TOPRIGHT", -14, -28 - row * 15); fs:SetJustifyH("RIGHT"); fs:SetWidth(210) end
        self.vals[i] = fs
    end

    local rc = T.Card(p)
    rc:SetPoint("TOPLEFT", RX, -334)
    rc:SetSize(RW, 190)
    local rh = Small(rc, "GameFontNormalSmall", C.accentHi)
    rh:SetPoint("TOPLEFT", 14, -10)
    rh:SetText(T.Upper("Bereit für Schaden?"))
    self.ready = {}
    for i = 1, 11 do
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

    local acc = 0
    p:HookScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc >= 1 then acc = 0; FU:Refresh() end
    end)
end

function FU:Refresh()
    if not self.panel then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local s = TK.FuryStats()
    local L = TK.TargetLevel(s)
    local diff = TK.db().diff
    local o = TK.Offense(L, s.level)
    for _, b in ipairs(self.lvlBtns) do T.SetActive(b, b.diff == diff) end
    self.cap:SetText(T.Upper("Gegner Stufe " .. L .. (diff == 3 and " (Boss)" or "") .. " · von hinten"))
    local white = o.miss + (s.dw and TK.DW_PENALTY or 0)
    if not s.dw then
        self.head:SetText(Hx.bad .. (s.shield and "Schild statt Nebenhand" or "Keine zwei Einhänder") .. "|r")
    elseif s.hit < o.miss - 0.001 then
        self.head:SetText(Hx.warn .. "Noch " .. TK.Pct(o.miss - s.hit) .. " Treffer|r bis zum Fähigkeiten-Cap")
    elseif s.exp < o.dodge - 0.001 then
        self.head:SetText(Hx.ok .. "Treffer-Cap erreicht|r" .. Hx.warn .. " · noch " .. TK.Pct(o.dodge - s.exp) .. " Waffenkunde|r")
    else
        self.head:SetText(Hx.ok .. "Treffer-Cap und Waffenkunde erreicht|r")
    end
    local ty, tm, to = TK.FuryTable(s, L, "yellow"), TK.FuryTable(s, L, "mh"), TK.FuryTable(s, L, "oh")
    self.sub:SetText(string.format("Fähigkeiten treffen zu %s · weiße Schläge verfehlen zu %s (Nebenhand %s) · Cap weiß %s",
        TK.Pct(100 - ty.miss - ty.dodge), TK.Pct(tm.miss), TK.Pct(to.miss), TK.Pct(white)))
    Fill(self.barY, ty); Fill(self.barM, tm); Fill(self.barO, to)
    self.barY.tail:SetText("verfehlt/ausgewichen " .. TK.Pct(ty.miss + ty.dodge))
    self.barM.tail:SetText("verfehlt " .. TK.Pct(tm.miss) .. " · gestreift " .. TK.Pct(tm.glance))
    self.barO.tail:SetText("verfehlt " .. TK.Pct(to.miss) .. (s.fp > 0 and (Hx.dim .. " (FP +" .. TK.Pct(s.fp, 0) .. ")|r") or ""))
    for i, sg in ipairs(SEG) do
        self.legend[i]:SetText(string.format("|T%s:10:10:0:0:8:8:0:8:0:8:%d:%d:%d|t ", T.WHITE, math.floor(sg.col[1] * 255), math.floor(sg.col[2] * 255), math.floor(sg.col[3] * 255))
            .. sg.name .. "  " .. Hx.dim .. TK.Pct(tm[sg.key] or 0) .. "|r")
    end
    local bps = TK.FuryBreakpoints(s, L)
    for i, r in ipairs(self.bp) do
        local e = bps[i]
        r.e = e
        if e then
            local col = e.info and C.dim or (e.ok and C.ok) or C.bad
            if e.info and e.ok then col = C.ok end
            r.bar:SetVertexColor(col[1], col[2], col[3], 1)
            r.name:SetText(e.name)
            r.val:SetText(e.now .. Hx.dim .. "  /  " .. e.goal .. "|r")
            r.note:SetText(((e.info and not e.ok) and Hx.dim or (e.ok and Hx.ok or Hx.bad)) .. e.miss .. "|r")
            r:Show()
        else
            r:Hide()
        end
    end
    local sp = function(v) return v and (string.format("%.2f", v):gsub("%.", ",")) or "?" end
    local lines = {
        { "Angriffskraft", TK.Num(s.ap) },
        { "Stärke · Beweglichkeit", TK.Num(s.str) .. Hx.dim .. " · |r" .. TK.Num(s.agi) },
        { "Krit", TK.Pct(s.crit, 2) },
        { "Trefferchance", TK.Pct(s.hit) .. Hx.dim .. "  / " .. TK.Pct(o.miss) .. " · " .. TK.Pct(white) .. "|r" },
        { "Nebenhand-Treffer (FP)", TK.Pct(s.hit + (s.fp or 0)) .. Hx.dim .. (s.fpRank and ("  Talent " .. s.fpRank .. "/3") or "") .. "|r" },
        { "Waffenkunde", TK.Pct(s.exp) .. Hx.dim .. "  / " .. TK.Pct(o.dodge) .. "|r" },
        { "Haupthand", (s.mhLink and (s.mhLink:match("%[(.-)%]") or "?") or "–") },
        { "Nebenhand", (s.ohLink and (s.ohLink:match("%[(.-)%]") or "?") or "–") },
        { "Tempo Haupt / Neben", sp(s.mhSpeed) .. " / " .. sp(s.ohSpeed) },
        { "Wut je Schlag (ca.)", (s.mhSpeed and (string.format("%.1f", s.mhSpeed * 3.46):gsub("%.", ",")) or "?") .. " / " .. (s.ohSpeed and (string.format("%.1f", s.ohSpeed * 1.73):gsub("%.", ",")) or "?") },
        { "Leben", TK.Num(s.hp) },
    }
    for i = 1, 11 do
        local l = lines[i]
        self.vals[i]:SetText(l and l[1] or "")
        self.vals[11 + i]:SetText(l and l[2] or "")
    end
    local rd = TK.FuryReady(s)
    for i, r in ipairs(self.ready) do
        local e = rd[i]
        r.e = e
        if e then
            r.fs:SetText(Icon(e.state) .. " " .. (e.state == "dim" and Hx.dim or "") .. e.text .. (e.state == "dim" and "|r" or ""))
            r:Show()
        else
            r:Hide()
        end
    end
end

ns.Suite:RegisterModule({
    id = "fury",
    name = "Fury",
    parent = "warri",
    desc = "Fury (2× Einhand): Treffer-Caps, Waffenkunde, Krit-Cap, Waffen – von hinten gegen Bosse",
    create = function(p) FU:Create(p) end,
    onShow = function() TK.Dirty() FU:Refresh() end,
})

ns.Suite:RegisterModule({
    id = "furygear",
    name = "Fury-Ausrüstung",
    parent = "warri",
    desc = "Jeder Platz: Fury-Werte, Pre-BiS, nächstes Upgrade, Verzauberung, Haltbarkeit",
    create = function(p) TK.UI.FG:Create(p) end,
    onShow = function() TK.UI.FG:Refresh() end,
})
