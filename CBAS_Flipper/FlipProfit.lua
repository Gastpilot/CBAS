-- CBAS - Flipper > Gewinn
-- Womit machst du den meisten Gewinn? Fuer jedes Raid-Consumable (Preset) und jeden Preiswache-Eintrag:
--   * Herstellen: Materialkosten (Marktwert, Haendlerware geschaetzt) gegen Verkauf (Marktwert - 5 % AH-Gebuehr)
--   * Snipen: Gewinn je Stueck, wenn du zum Limit der Preiswache kaufst und zum Marktwert verkaufst
--   * Erzielt: was du laut Buchhaltung wirklich verdient hast (Verkaeufe - durchschnittlicher Einkauf)
-- Rezepte: Forever-Client 1.60.1 (unveraenderte Classic-Rezepte + neue Forever-Rezepte, Stand 11.12.2026).
-- Rezepte, die Forever geaendert hat und deren neue Zutaten unbekannt sind, fehlen bewusst.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local F = ns.Flip
local G = F.Guard
local PR = {}
F.Profit = PR

-- Haendlerware: Kaufpreis beim Haendler ~ 4x Verkaufspreis (Schaetzung, falls kein Marktwert)
PR.VENDOR = { [8925] = true, [18256] = true, [3713] = true, [2692] = true, [159] = true, [3371] = true, [3372] = true }

local CV, IV, SOOTH, HOT, WATER = 8925, 18256, 3713, 2692, 159
-- [Produkt] = { y = Ausbeute, m = { {id, n}, ... } }
PR.RECIPES = {
    -- Fläschchen
    [13510] = { y = 1, m = { { 8846, 30 }, { 13423, 10 }, { 13468, 1 }, { CV, 1 } } },
    [13511] = { y = 1, m = { { 13463, 30 }, { 13467, 10 }, { 13468, 1 }, { CV, 1 } } },
    [13512] = { y = 1, m = { { 13463, 30 }, { 13465, 10 }, { 13468, 1 }, { CV, 1 } } },
    [13513] = { y = 1, m = { { 13467, 30 }, { 13465, 10 }, { 13468, 1 }, { CV, 1 } } },
    [13506] = { y = 1, m = { { 13423, 30 }, { 13465, 10 }, { 13468, 1 }, { CV, 1 } } },
    [274273] = { y = 1, m = { { 248821, 12 }, { 13464, 9 }, { 248822, 1 }, { IV, 1 } } },
    [274274] = { y = 1, m = { { 248821, 18 }, { 13465, 6 }, { 248822, 1 }, { IV, 1 } } },
    [274275] = { y = 1, m = { { 248823, 12 }, { 13463, 9 }, { 248822, 1 }, { IV, 1 } } },
    [274276] = { y = 1, m = { { 248823, 18 }, { 13467, 6 }, { 248822, 1 }, { IV, 1 } } },
    -- Elixiere
    [13452] = { y = 1, m = { { 13465, 2 }, { 13466, 2 }, { CV, 1 } } },
    [13453] = { y = 1, m = { { 8846, 2 }, { 13466, 2 }, { CV, 1 } } },
    [9206] = { y = 1, m = { { 8838, 1 }, { 8846, 1 }, { CV, 1 } } },
    [13454] = { y = 1, m = { { 13463, 3 }, { 13465, 1 }, { CV, 1 } } },
    [9264] = { y = 1, m = { { 8845, 3 }, { CV, 1 } } },
    [9088] = { y = 1, m = { { 8836, 1 }, { 8839, 1 }, { CV, 1 } } },
    -- Tränke
    [13444] = { y = 1, m = { { 13463, 3 }, { 13467, 2 }, { CV, 1 } } },
    [13446] = { y = 1, m = { { 13464, 1 }, { SOOTH, 3 }, { CV, 1 } } },     -- Forever: Erste Hilfe
    [13455] = { y = 1, m = { { 13423, 3 }, { 10620, 1 }, { CV, 1 } } },
    [13442] = { y = 1, m = { { 8846, 3 }, { CV, 1 } } },
    [3387] = { y = 1, m = { { 8839, 2 }, { 8845, 1 }, { CV, 1 } } },
    [5634] = { y = 1, m = { { 6370, 2 }, { 3820, 1 }, { 3372, 1 } } },
    [20008] = { y = 1, m = { { 13467, 2 }, { 13465, 2 }, { 10286, 2 }, { CV, 1 } } },
    [18253] = { y = 1, m = { { 10286, 1 }, { 13464, 4 }, { 13463, 4 }, { CV, 1 } } },
    [13461] = { y = 1, m = { { 11176, 1 }, { 13463, 1 }, { CV, 1 } } },
    [13457] = { y = 1, m = { { 7068, 1 }, { 13463, 1 }, { CV, 1 } } },
    [13456] = { y = 1, m = { { 7070, 1 }, { 13463, 1 }, { CV, 1 } } },
    [13460] = { y = 1, m = { { 7069, 1 }, { 13463, 1 }, { CV, 1 } } },
    [13458] = { y = 1, m = { { 7067, 1 }, { 13463, 1 }, { CV, 1 } } },
    [13459] = { y = 1, m = { { 3824, 1 }, { 13463, 1 }, { CV, 1 } } },
    -- Öle, Steine, Sprengstoff, Verband
    [20749] = { y = 1, m = { { 14344, 2 }, { 4625, 3 }, { IV, 1 } } },
    [20748] = { y = 1, m = { { 14344, 2 }, { 8831, 3 }, { IV, 1 } } },
    [18262] = { y = 1, m = { { 7067, 2 }, { 12365, 3 } } },
    [12404] = { y = 1, m = { { 12365, 1 } } },
    [12643] = { y = 1, m = { { 12365, 1 }, { 14047, 1 } } },
    [15993] = { y = 3, m = { { 12359, 3 }, { 15992, 3 }, { 14047, 3 }, { 15994, 1 } } },
    [18641] = { y = 2, m = { { 15992, 2 }, { 14047, 3 } } },
    [10646] = { y = 1, m = { { 4338, 1 }, { 10507, 3 }, { 10560, 1 } } },
    [14530] = { y = 1, m = { { 14047, 2 } } },
    -- Essen (Ausbeute 1 angenommen)
    [13931] = { y = 1, m = { { 13759, 1 }, { WATER, 1 } } },
    [13928] = { y = 1, m = { { 13755, 1 }, { SOOTH, 1 } } },
    [13934] = { y = 1, m = { { 13893, 1 }, { HOT, 1 }, { SOOTH, 1 } } },
    [13932] = { y = 1, m = { { 13760, 1 } } },
    [13935] = { y = 1, m = { { 13889, 1 }, { SOOTH, 1 } } },
    [250068] = { y = 1, m = { { 3712, 3 }, { SOOTH, 3 } } },
    [250065] = { y = 1, m = { { 5471, 2 }, { HOT, 3 } } },
    [250070] = { y = 1, m = { { 3730, 3 }, { SOOTH, 3 } } },
    [250071] = { y = 1, m = { { 5471, 3 }, { SOOTH, 4 } } },
    [250072] = { y = 1, m = { { 12202, 3 }, { SOOTH, 2 } } },
    [250069] = { y = 1, m = { { 12203, 3 }, { SOOTH, 3 } } },
    [250076] = { y = 1, m = { { 12184, 2 }, { HOT, 4 } } },
    [250067] = { y = 1, m = { { 12223, 3 }, { SOOTH, 2 } } },
    [250075] = { y = 1, m = { { 12184, 3 }, { SOOTH, 4 } } },
    [250066] = { y = 1, m = { { 3404, 3 }, { SOOTH, 3 } } },
    [286152] = { y = 1, m = { { 13890, 1 }, { SOOTH, 1 } } },
}

-- Preis eines Materials: Marktwert, sonst Haendler-Schaetzung. Rueckgabe: Preis, Quelle ("markt"/"haendler"/nil)
function PR.MatPrice(id)
    local p = F.Prices and F.Prices(id)
    if p and p.market and p.market > 0 then return p.market, "markt" end
    if PR.VENDOR[id] then
        local info = F.ItemInfo(id)
        if info and info.sell and info.sell > 0 then return info.sell * 4, "haendler" end
    end
    return nil
end

-- Herstellkosten je Stueck; missing = Liste der Materialien ohne Preis
function PR.CraftCost(id)
    local r = PR.RECIPES[id]
    if not r then return nil end
    local sum, missing, vendor = 0, {}, false
    for _, m in ipairs(r.m) do
        local price, src = PR.MatPrice(m[1])
        if price then
            sum = sum + price * m[2]
            if src == "haendler" then vendor = true end
        else
            missing[#missing + 1] = m[1]
        end
    end
    return sum / (r.y or 1), missing, vendor
end

-- Echt erzielt laut Buchhaltung: Verkaufserloes - durchschnittlicher Einkauf der verkauften Menge
function PR.Realized()
    local d = F.db()
    local buy, sell = {}, {}
    local byName = {}
    for _, l in ipairs(d.ledger or {}) do
        if l.kind == "buy" and l.id then
            local b = buy[l.id] or { qty = 0, total = 0 }
            b.qty, b.total = b.qty + (l.qty or 0), b.total + (l.total or 0)
            buy[l.id] = b
        elseif l.kind == "sell" and l.name then
            local s = sell[l.name] or { qty = 0, total = 0 }
            s.qty, s.total = s.qty + (l.qty or 0), s.total + (l.total or 0)
            sell[l.name] = s
        end
    end
    local out = {}
    for id, b in pairs(buy) do
        local info = F.ItemInfo(id, true)
        local s = info and sell[info.name]
        if s and s.qty > 0 and b.qty > 0 then
            local avg = b.total / b.qty
            out[id] = { sold = s.qty, revenue = s.total, profit = s.total - avg * s.qty, bought = b.qty }
        else
            out[id] = { sold = 0, revenue = 0, profit = 0, bought = b.qty }
        end
    end
    return out
end

-- Alle Zeilen: Preset-Eintraege (Material + Endprodukt) und Preiswache
function PR.Rows()
    local seen, rows = {}, {}
    local real = PR.Realized()
    local function add(id, kind, uses)
        if seen[id] then return end
        seen[id] = true
        local p = F.Prices and F.Prices(id)
        local market = p and p.market
        local net = market and market * (1 - F.AH_CUT)
        local cost, missing, vendor = PR.CraftCost(id)
        local craft = (cost and net and #missing == 0) and (net - cost) or nil
        local e = G.db()[id]
        local lim = e and G.MaxOf(e, id)
        local flip = (lim and net) and (net - lim) or nil
        local rr = real[id]
        rows[#rows + 1] = { id = id, kind = kind, uses = uses or (e and e.uses), market = market, net = net, src = p and p.marketSrc,
            cost = cost, missing = missing, vendor = vendor, craft = craft,
            margin = (craft and cost and cost > 0) and (craft / cost * 100) or nil,
            lim = lim, flip = flip, real = rr and rr.profit ~= 0 and rr.profit or nil, realSold = rr and rr.sold or 0 }
    end
    local P = G.Preset
    for _, g in ipairs(P and P.GROUPS or {}) do
        for _, it in ipairs(g.items) do add(it[1], g.product and "Endprodukt" or "Material", it[2]) end
    end
    for id in pairs(G.db()) do add(id, PR.RECIPES[id] and "Endprodukt" or "Eigener", nil) end
    return rows
end

---------------------------------------------------------------------------
-- Ansicht Flipper > Gewinn
---------------------------------------------------------------------------
local UI = {}
PR.UI = UI
local ROW_H = 22
local COLS = {
    { key = "name", label = "Gegenstand", w = 200, flex = true },
    { key = "kind", label = "Art", w = 70 },
    { key = "cost", label = "Herstellen", w = 84, right = true, tip = "Materialkosten je Stück (Marktwert; Händlerware geschätzt). Bei Granaten/Dynamit durch die Ausbeute geteilt." },
    { key = "net", label = "Verkauf", w = 84, right = true, tip = "Marktwert minus 5 % AH-Gebühr." },
    { key = "craft", label = "Gewinn/Stk", w = 84, right = true, tip = "Herstellen: Verkauf minus Materialkosten, je Stück." },
    { key = "margin", label = "Marge", w = 56, right = true, tip = "Gewinn im Verhältnis zu den Materialkosten." },
    { key = "flip", label = "Snipe-Gewinn", w = 90, right = true, tip = "Wenn du zum Limit der Preiswache kaufst und zum Marktwert verkaufst: Gewinn je Stück." },
    { key = "real", label = "Erzielt", w = 84, right = true, tip = "Laut Buchhaltung wirklich verdient: Verkäufe minus Einkauf der verkauften Menge." },
}

local function FS(p, font)
    return p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
end

local function NameOf(id)
    local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if type(n) == "string" then return n end
    local info = F.ItemInfo(id)
    return info and info.name or ("Gegenstand " .. id)
end

function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    self.sortKey = F.db().settings.profitSort or "craft"
    self.filter = F.db().settings.profitFilter or "all"
    self.top = FS(p, "GameFontHighlight")
    self.top:SetPoint("TOPLEFT", 18, -36)
    self.top:SetWidth(820)
    self.top:SetJustifyH("LEFT")
    self.top:SetSpacing(4)
    -- Filter
    self.fbtn = {}
    local x = 18
    for _, d in ipairs({ { "all", "Alle" }, { "craft", "Nur Herstellbares" }, { "guard", "Nur Preiswache" }, { "real", "Schon verkauft" } }) do
        local b = T.Button(p, d[2], d[2]:len() * 6 + 24, 20, "quiet")
        b:SetPoint("TOPLEFT", x, -92)
        b:SetScript("OnClick", function() self.filter = d[1]; F.db().settings.profitFilter = d[1]; self.scroll = 0; self:Refresh() end)
        b.key = d[1]
        self.fbtn[#self.fbtn + 1] = b
        x = x + b:GetWidth() + 6
    end
    self.heads = {}
    for i, c in ipairs(COLS) do
        local h = CreateFrame("Button", nil, p)
        h:SetHeight(18)
        h.t = FS(h, "GameFontNormalSmall")
        h.t:SetAllPoints()
        h.t:SetJustifyH(c.right and "RIGHT" or "LEFT")
        h:SetScript("OnClick", function()
            self.sortKey = c.key; F.db().settings.profitSort = c.key; self.scroll = 0; self:Refresh()
        end)
        if c.tip then T.Tip(h, c.label, c.tip .. "\nKlick: danach sortieren.") end
        self.heads[i] = h
    end
    self.rows = {}
    self.scroll = 0
    if p.EnableMouseWheel then p:EnableMouseWheel(true) end
    p:SetScript("OnMouseWheel", function(_, d)
        self.scroll = math.max(0, math.min(self.maxScroll or 0, self.scroll - d * 3))
        self:Refresh()
    end)
    self.foot = FS(p, "GameFontDisableSmall")
    self.foot:SetJustifyH("LEFT")
    self:Layout(860, 545)
end

function UI:Row(i)
    local r = self.rows[i]
    if r then return r end
    local T = ns.T
    r = CreateFrame("Button", nil, self.panel)
    r:SetHeight(ROW_H)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetTexture(T.WHITE)
    r.bg:SetAllPoints()
    r.bg:SetVertexColor(1, 1, 1, i % 2 == 0 and 0.025 or 0)
    r.ic = r:CreateTexture(nil, "ARTWORK")
    r.ic:SetSize(16, 16)
    r.cells = {}
    for k, c in ipairs(COLS) do
        local f = FS(r)
        f:SetJustifyH(c.right and "RIGHT" or "LEFT")
        f:SetWordWrap(false)
        r.cells[k] = f
    end
    r:SetScript("OnEnter", function(s)
        s.bg:SetVertexColor(1, 1, 1, 0.06)
        local d = s.d
        if not d then return end
        local C = ns.T.C
        local M = F.Money
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        local info = F.ItemInfo(d.id)
        if not (info and info.link and pcall(GameTooltip.SetHyperlink, GameTooltip, info.link)) then GameTooltip:SetText(NameOf(d.id), 1, 1, 1) end
        GameTooltip:AddLine(" ")
        if d.uses then GameTooltip:AddLine(d.uses, C.dim[1], C.dim[2], C.dim[3], true) end
        if d.market then GameTooltip:AddDoubleLine("Marktwert", M(d.market) .. " (" .. (d.src or "?") .. ")", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1) end
        local rec = PR.RECIPES[d.id]
        if rec then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Materialien" .. (rec.y > 1 and (" (ergibt " .. rec.y .. " Stück)") or ""), 1, 0.82, 0)
            for _, m in ipairs(rec.m) do
                local price, src = PR.MatPrice(m[1])
                GameTooltip:AddDoubleLine(m[2] .. "x " .. NameOf(m[1]), price and (M(price * m[2]) .. (src == "haendler" and " (Händler, geschätzt)" or "")) or "|cffff5555kein Preis|r",
                    1, 1, 1, 1, 1, 1)
            end
        end
        if d.lim then GameTooltip:AddDoubleLine("Limit Preiswache", M(d.lim), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1) end
        if d.realSold and d.realSold > 0 then GameTooltip:AddDoubleLine("Verkauft (Buchhaltung)", d.realSold .. " Stück", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1) end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function(s) s.bg:SetVertexColor(1, 1, 1, (s.i or 0) % 2 == 0 and 0.025 or 0); GameTooltip_Hide() end)
    r.i = i
    self.rows[i] = r
    return r
end

function UI:Layout(w, h)
    if not self.panel then return end
    self.W = math.max(828, (w or 860) - 32)
    self.H = h or 545
    local fixed = 0
    for _, c in ipairs(COLS) do if not c.flex then fixed = fixed + c.w end end
    self.cw = {}
    for i, c in ipairs(COLS) do self.cw[i] = c.flex and math.max(160, self.W - 16 - fixed) or c.w end
    local x = 24
    for i, hd in ipairs(self.heads) do
        hd:ClearAllPoints()
        hd:SetPoint("TOPLEFT", x + (i == 1 and 22 or 0), -120)
        hd:SetWidth(self.cw[i] - 8 - (i == 1 and 22 or 0))
        x = x + self.cw[i]
    end
    self.nrows = math.max(5, math.floor((self.H - 140 - 30) / ROW_H))
    for i = 1, self.nrows do
        local r = self:Row(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 16, -140 - (i - 1) * ROW_H)
        r:SetWidth(self.W)
        r.ic:ClearAllPoints()
        r.ic:SetPoint("LEFT", 8, 0)
        local cx = 8
        for k, f in ipairs(r.cells) do
            f:ClearAllPoints()
            f:SetPoint("LEFT", cx + (k == 1 and 22 or 0), 0)
            f:SetWidth(self.cw[k] - 8 - (k == 1 and 22 or 0))
            cx = cx + self.cw[k]
        end
    end
    for i = self.nrows + 1, #self.rows do self.rows[i]:Hide() end
    self.foot:ClearAllPoints()
    self.foot:SetPoint("BOTTOMLEFT", 20, 10)
    self.foot:SetWidth(self.W - 20)
    self:Refresh()
end

local function Best(rows, key)
    local b
    for _, d in ipairs(rows) do if d[key] and (not b or d[key] > b[key]) then b = d end end
    return b
end

function UI:Refresh()
    if not self.panel then return end
    local T = ns.T
    local Hx = T.HEX
    local M = F.Money
    local all = PR.Rows()
    -- Spitzenreiter
    local bc, bf, br = Best(all, "craft"), Best(all, "flip"), Best(all, "real")
    local lines = {}
    lines[#lines + 1] = bc and string.format("Herstellen: am meisten Gewinn mit |cffffffff%s|r – %s je Stück (%d %% Marge)", NameOf(bc.id), M(bc.craft, true), math.floor(bc.margin or 0))
        or (Hx.dim .. "Herstellen: noch keine vollständigen Preise – einmal das AH mit Auctionator scannen.|r")
    lines[#lines + 1] = bf and string.format("Snipen: am meisten Luft bei |cffffffff%s|r – %s je Stück zwischen deinem Limit und dem Marktwert", NameOf(bf.id), M(bf.flip, true))
        or (Hx.dim .. "Snipen: keine Preiswache-Einträge mit Marktwert.|r")
    lines[#lines + 1] = (br and br.real > 0) and string.format("Wirklich verdient: am meisten mit |cffffffff%s|r – %s", NameOf(br.id), M(br.real, true))
        or (Hx.dim .. "Wirklich verdient: noch nichts gekauft und wieder verkauft.|r")
    self.top:SetText(table.concat(lines, "\n"))
    -- Filter
    local rows = {}
    for _, d in ipairs(all) do
        local ok = self.filter == "all" or (self.filter == "craft" and PR.RECIPES[d.id]) or (self.filter == "guard" and G.db()[d.id])
            or (self.filter == "real" and d.realSold and d.realSold > 0)
        if ok then rows[#rows + 1] = d end
    end
    local key = self.sortKey
    table.sort(rows, function(a, b)
        if key == "name" then return NameOf(a.id) < NameOf(b.id) end
        if key == "kind" then if a.kind ~= b.kind then return a.kind < b.kind end return NameOf(a.id) < NameOf(b.id) end
        local va, vb = a[key], b[key]
        if va == nil and vb == nil then return NameOf(a.id) < NameOf(b.id) end
        if va == nil then return false end
        if vb == nil then return true end
        if va ~= vb then return va > vb end
        return a.id < b.id
    end)
    for _, b in ipairs(self.fbtn) do T.SetKind(b, b.key == self.filter and "normal" or "quiet") end
    for i, c in ipairs(COLS) do
        self.heads[i].t:SetText(c.label)
        local col = c.key == key and T.C.accent or T.C.dim
        self.heads[i].t:SetTextColor(col[1], col[2], col[3])
    end
    self.maxScroll = math.max(0, #rows - (self.nrows or 0))
    if self.scroll > self.maxScroll then self.scroll = self.maxScroll end
    local function Signed(v)
        if not v then return Hx.dim .. "-|r" end
        if v >= 0 then return Hx.ok .. "+|r" .. M(v, true) end
        return Hx.bad .. "-|r" .. M(-v, true)
    end
    for i = 1, (self.nrows or 0) do
        local r = self.rows[i]
        local d = rows[i + self.scroll]
        r.d = d
        if d then
            local info = F.ItemInfo(d.id)
            r.ic:SetTexture(info and info.icon or 134400)
            r.cells[1]:SetText(info and info.link or NameOf(d.id))
            r.cells[2]:SetText(Hx.dim .. d.kind .. "|r")
            if d.cost then
                r.cells[3]:SetText(#d.missing > 0 and (Hx.warn .. "Preis fehlt|r") or (M(d.cost, true) .. (d.vendor and (Hx.dim .. "~|r") or "")))
            else
                r.cells[3]:SetText(Hx.dim .. "-|r")
            end
            r.cells[4]:SetText(d.net and M(d.net, true) or (Hx.dim .. "?|r"))
            r.cells[5]:SetText(Signed(d.craft))
            r.cells[6]:SetText(d.margin and ((d.margin >= 0 and Hx.ok or Hx.bad) .. math.floor(d.margin + 0.5) .. " %|r") or (Hx.dim .. "-|r"))
            r.cells[7]:SetText(Signed(d.flip))
            r.cells[8]:SetText(d.real and Signed(d.real) or (Hx.dim .. "-|r"))
            r:Show()
        else
            r:Hide()
        end
    end
    self.foot:SetText(#rows .. " Einträge · Preise: TSM oder Median deiner Auctionator-Scans · Händlerware (Phiolen, Gewürze) geschätzt (~) · "
        .. "Herstellen nur bei Rezepten mit bekannten Zutaten · Maus über eine Zeile zeigt die Materialien.")
end

ns.Suite:RegisterModule({
    id = "gewinn",
    name = "Gewinn",
    parent = "flipper",
    desc = "Womit verdienst du am meisten? Herstellen, Snipen und tatsächlich erzielter Gewinn je Raid-Consumable.",
    create = function(p) UI:Create(p) end,
    onShow = function() UI.scroll = 0; UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})
