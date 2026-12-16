-- CBAS Titel - Ansicht (Hauptreiter "Titel", /crap titel)
-- Kopf: wie viele Titel dieser Char hat, aktiver Titel. Darunter Filter-Chips je Herkunft und
-- die Liste, gruppiert nach Kategorie (auch leere Kategorien wie Schlachtzuege/Vermaechtnis mit
-- Erklaerung). Klick auf einen Titel, den du hast = tragen. Mausrad scrollt.
local ns = _G.CBAS
local TI = ns.Titel
local UI = {}
TI.UI = UI

local ROW_H, HEAD_H = 30, 40
local TOP = 132              -- Beginn der Liste unter Kopf + Chips

local function FS(p, font, col)
    local f = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if col then f:SetTextColor(col[1], col[2], col[3]) end
    return f
end

UI.filter = nil              -- nil = alle
UI.both = false              -- PvP beider Fraktionen
UI.offset = 0

function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C
    local hero = T.Card(p)
    hero:SetPoint("TOPLEFT", 16, -38)
    hero:SetSize(828, 52)
    local cap = FS(hero, "GameFontNormalSmall", C.accentHi)
    cap:SetPoint("TOPLEFT", 14, -9)
    cap:SetText(T.Upper("Titel in Forever"))
    self.sum = FS(hero, "GameFontHighlightLarge")
    self.sum:SetPoint("TOPLEFT", 14, -25)
    self.cur = FS(hero, "GameFontHighlightSmall")
    self.cur:SetPoint("TOPRIGHT", -130, -12)
    self.cur:SetJustifyH("RIGHT")
    self.cur:SetWidth(360)
    self.curSub = FS(hero, "GameFontDisableSmall")
    self.curSub:SetPoint("TOPRIGHT", -130, -29)
    self.curSub:SetJustifyH("RIGHT")
    self.curSub:SetWidth(360)
    self.curSub:SetText("Klick auf einen Titel, den du hast = tragen")
    local off = T.Button(hero, "Ablegen", 100, 22, "quiet")
    off:SetPoint("RIGHT", -14, 0)
    off:SetScript("OnClick", function() TI.Wear(nil); ns.After("TitelUI", 0.3, function() UI:Refresh() end) end)
    T.Tip(off, "Titel ablegen", "Kein Titel am Namen.")
    self.offBtn = off
    self.hero = hero

    -- Filter-Chips: Alle + je Kategorie; rechts "Beide Fraktionen"
    self.chips = {}
    local function chip(id, label)
        local c = T.Chip(p, label)
        c:SetScript("OnClick", function()
            UI.filter = (id ~= "all" and UI.filter ~= id) and id or nil
            UI.offset = 0
            UI:Refresh()
        end)
        c.id = id
        self.chips[#self.chips + 1] = c
        return c
    end
    chip("all", "Alle")
    for _, c in ipairs(TI.CATS) do chip(c.id, c.name) end
    local both = T.Chip(p, "Beide Fraktionen")
    both:SetScript("OnClick", function() UI.both = not UI.both; UI.offset = 0; UI:Refresh() end)
    T.Tip(both, "Beide Fraktionen", "Zeigt bei PvP auch die Rangtitel der anderen Fraktion.")
    self.bothChip = both

    self.rows = {}
    self.empty = FS(p, "GameFontDisable")
    self.empty:SetPoint("TOP", 0, -TOP - 30)
    self.more = FS(p, "GameFontDisableSmall")
    self.more:SetPoint("BOTTOMRIGHT", -18, 10)
    self.more:SetJustifyH("RIGHT")
    self.src = FS(p, "GameFontDisableSmall")
    self.src:SetPoint("BOTTOMLEFT", 18, 10)
    self.src:SetText("Quelle: Spieldaten (40 Titel) · Stand 16.12.2026 · neue Titel aus dem Spiel erscheinen unter „Sonstige“")
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, d) UI:Scroll(d) end)
end

function UI:Scroll(d)
    local n = self.lines and #self.lines or 0
    local maxOff = math.max(0, n - (self.nRows or 10))
    self.offset = math.max(0, math.min(maxOff, (self.offset or 0) - (d or 0) * 3))
    self:Paint()
end

-- Zeile: Kopf (Kategorie) oder Titel; Hoehe wird beim Malen gesetzt
function UI:MakeRow(i)
    local T = ns.T
    local r = CreateFrame("Button", nil, self.panel)
    T.Box(r, { 1, 1, 1, 0.035 }, { 1, 1, 1, 0.06 })
    r.stripe = r:CreateTexture(nil, "ARTWORK")
    r.stripe:SetTexture(T.WHITE)
    r.stripe:SetPoint("TOPLEFT", 0, 0)
    r.stripe:SetPoint("BOTTOMLEFT", 0, 0)
    r.stripe:SetWidth(3)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("LEFT", 10, 0)
    if r.icon.SetTexCoord then r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    r.name = FS(r, "GameFontHighlight")
    r.name:SetPoint("LEFT", 38, 0)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.how = FS(r, "GameFontDisableSmall")
    r.how:SetJustifyH("LEFT")
    r.how:SetWordWrap(false)
    r.status = FS(r, "GameFontHighlightSmall")
    r.status:SetPoint("RIGHT", -12, 0)
    r.status:SetJustifyH("RIGHT")
    r.status:SetWidth(190)
    r.status:SetWordWrap(false)
    r:SetScript("OnClick", function(s)
        local it = s.item
        if it and it.s and it.s.known and it.s.id then
            TI.Wear(it.s.id)
            ns.After("TitelUI", 0.3, function() UI:Refresh() end)
        end
    end)
    r:SetScript("OnEnter", function(s)
        if not (GameTooltip and s.item) then return end
        local it = s.item
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        if it.head then
            GameTooltip:AddLine(it.cat.name, 1, 1, 1)
            GameTooltip:AddLine(it.cat.desc or it.cat.empty or "", 0.8, 0.8, 0.8, true)
        else
            local e, st = it.e, it.s
            GameTooltip:AddLine(TI.Display(e, st), 1, 0.82, 0)
            if e.en and e.de then GameTooltip:AddLine("Englisch: " .. e.en, 0.6, 0.6, 0.6) end
            GameTooltip:AddLine(e.how or "", 0.9, 0.9, 0.9, true)
            if e.rival then GameTooltip:AddLine("Ruf bei den einen senkt den Ruf bei den anderen – beide Titel auf einem Char sind kaum machbar.", 1, 0.78, 0.22, true) end
            if st.known then GameTooltip:AddLine("Klicken = Titel tragen", 0.33, 0.86, 0.47) end
        end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    r:EnableMouseWheel(true)
    r:SetScript("OnMouseWheel", function(_, d) UI:Scroll(d) end)
    r:Hide()
    self.rows[i] = r
    return r
end

function UI:Layout(w, h)
    if not self.panel then return end
    self.W = math.max(828, (w or 860) - 32)
    self.H = h or 545
    self.hero:SetWidth(self.W)
    -- Chips umbrechen
    local x, y = 16, -98
    local all = {}
    for _, c in ipairs(self.chips) do all[#all + 1] = c end
    all[#all + 1] = self.bothChip
    for _, c in ipairs(all) do
        local cw = c:GetWidth() or 80
        if x + cw > self.W + 16 then x, y = 16, y - 26 end
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", x, y)
        x = x + cw + 6
    end
    self.top = -y + 28
    local avail = self.H - self.top - 30
    self.nRows = math.max(6, math.floor(avail / (ROW_H + 2)))
    self:Refresh()
end

-- Liste in Zeilen umsetzen
function UI:Refresh()
    if not self.panel then return end
    local T = ns.T
    local Hx = T.HEX
    local groups, have, total = TI.Build(UI.filter, UI.both)
    local lines = {}
    for _, g in ipairs(groups) do
        lines[#lines + 1] = { head = true, cat = g.cat, have = g.have, n = g.n }
        if #g.items == 0 then
            lines[#lines + 1] = { note = true, cat = g.cat }
        end
        for _, it in ipairs(g.items) do lines[#lines + 1] = it end
    end
    self.lines = lines
    -- Kopf
    local _, allHave, allTotal = TI.Build(nil, false)
    self.sum:SetText(Hx.ok .. allHave .. "|r von " .. allTotal .. " Titeln" .. Hx.dim .. "  ·  deine Fraktion, dieser Char|r")
    local cid = TI.Current()
    if cid then
        self.cur:SetText("Aktiv: " .. Hx.accent .. (TI.GameName(cid) or ("Titel " .. cid)) .. "|r")
    else
        self.cur:SetText(Hx.dim .. "Kein Titel aktiv|r")
    end
    self.offBtn:SetShown(cid ~= nil)
    for _, c in ipairs(self.chips) do c:SetChecked((c.id == "all" and UI.filter == nil) or c.id == UI.filter) end
    self.bothChip:SetChecked(UI.both)
    local maxOff = math.max(0, #lines - (self.nRows or 10))
    if (self.offset or 0) > maxOff then self.offset = maxOff end
    self:Paint()
end

local STATE_COL = {
    have = { 0.33, 0.86, 0.47 }, alt = { 1.00, 0.78, 0.22 }, ready = { 0.40, 0.75, 1.00 },
    open = { 0.35, 0.36, 0.40 }, other = { 0.25, 0.25, 0.28 },
}

function UI:Paint()
    if not self.panel or not self.lines then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local W = self.W or 828
    local nRows = self.nRows or 10
    local y = -(self.top or TOP)
    for i = 1, nRows do
        local r = self.rows[i] or self:MakeRow(i)
        local it = self.lines[i + (self.offset or 0)]
        r.item = it
        if not it then
            r:Hide()
        else
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 16, y)
            r:SetSize(W, ROW_H)
            r.how:ClearAllPoints()
            if it.head then
                T.Box(r, { 1, 1, 1, 0.0 }, { 1, 1, 1, 0.0 })
                r.stripe:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.9)
                r.icon:SetTexture(it.cat.icon); r.icon:Show()
                r.name:SetText(T.Upper(it.cat.name))
                r.name:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
                r.name:SetWidth(220)
                r.how:SetPoint("LEFT", 260, 0)
                r.how:SetWidth(W - 260 - 120)
                r.how:SetText(it.cat.desc or "")
                r.status:SetText(it.n > 0 and ((it.have > 0 and Hx.ok or Hx.dim) .. it.have .. " / " .. it.n .. "|r") or (Hx.dim .. "–|r"))
            elseif it.note then
                T.Box(r, { 1, 1, 1, 0.02 }, { 1, 1, 1, 0.04 })
                r.stripe:SetVertexColor(1, 1, 1, 0.1)
                r.icon:Hide()
                r.name:SetText("")
                r.name:SetWidth(1)
                r.how:SetPoint("LEFT", 38, 0)
                r.how:SetWidth(W - 60)
                r.how:SetText(it.cat.empty or "Keine Titel.")
                r.status:SetText("")
            else
                local e, st = it.e, it.s
                T.Box(r, { 1, 1, 1, 0.035 }, { 1, 1, 1, 0.06 })
                local col = STATE_COL[st.state] or STATE_COL.open
                r.stripe:SetVertexColor(col[1], col[2], col[3], 0.95)
                r.icon:Hide()
                local nameW = math.max(220, math.floor((W - 260) * 0.42))
                r.name:SetWidth(nameW)
                local txt = TI.Display(e, st)
                if st.state == "other" then txt = Hx.dim .. txt .. "|r" end
                r.name:SetText(txt)
                if st.known then r.name:SetTextColor(1, 0.82, 0) else r.name:SetTextColor(C.text[1], C.text[2], C.text[3]) end
                r.how:SetPoint("LEFT", 38 + nameW + 12, 0)
                r.how:SetWidth(W - (38 + nameW + 12) - 210)
                r.how:SetText(e.how or "")
                local sc = st.state == "have" and Hx.ok or st.state == "alt" and Hx.warn or st.state == "ready" and "|cff66bfff" or Hx.dim
                r.status:SetText(sc .. (st.text or "") .. "|r")
            end
            r:Show()
            y = y - ROW_H - 2
        end
    end
    for i = nRows + 1, #self.rows do self.rows[i]:Hide() end
    local n = #self.lines
    self.empty:SetText(n == 0 and "Keine Titel in dieser Auswahl." or "")
    local below = n - (self.offset or 0) - nRows
    self.more:SetText(below > 0 and ("+ " .. below .. " weitere – Mausrad oder Fenster höher ziehen") or "")
end

ns.Suite:RegisterModule({
    id = "titel",
    name = "Titel",
    icon = "Interface\\Icons\\INV_Scroll_11",
    desc = "Alle Titel, die es in Forever gibt – nach Herkunft, mit deinem Stand",
    create = function(p) UI:Create(p) end,
    onShow = function() pcall(TI.Save); UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})
