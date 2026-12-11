-- CBAS - Flipper > Preiswache
-- Eigene Liste: Gegenstand + Hoechstpreis je Stueck (+ optional Menge). Der Sniper prueft diese
-- Gegenstaende im AH immer wieder, im Takt der AH-Drosselung. Liegt ein Angebot bei oder unter dem
-- Hoechstpreis: Alarm (Ton, Bildschirm-Meldung, Taskleiste) und die Flip-Taste steht auf "Kaufen".
-- Kaufen bleibt ein Tastendruck: das Spiel laesst Addons nur nach einem echten Tastendruck kaufen.
local ADDON, ns = ...
local F = ns.Flip
local G = {}
F.Guard = G

---------------------------------------------------------------------------
-- Daten
---------------------------------------------------------------------------
-- F.db().guard[itemID] = { link, max = Kupfer je Stueck, qty = hoechstens so viele Stueck (nil = alle),
--                          on, added, hits, bought, last = Zeit des letzten Treffers }
function G.db()
    local d = F.db()
    d.guard = d.guard or {}
    if d.settings.guardOnly == nil then d.settings.guardOnly = true end   -- Sniper prueft nur die Preiswache
    return d.guard
end

-- aktiver Eintrag oder nil
function G.Get(id)
    id = tonumber(id)
    local e = id and G.db()[id]
    if e and e.on ~= false and e.max and e.max > 0 then return e end
    return nil
end

-- restliche Menge (nil = unbegrenzt)
function G.Left(e)
    if not e or not e.qty then return nil end
    return math.max(0, e.qty - (e.bought or 0))
end

function G.Active()
    local l = {}
    for id in pairs(G.db()) do
        if G.Get(id) then l[#l + 1] = id end
    end
    table.sort(l)
    return l
end

-- "12g 50s" / "12g" / "50s" / "75k" / "12,5" / "12.5" (reine Zahl = Gold) -> Kupfer
function G.ParseMoney(t)
    t = (t or ""):lower():gsub("%s", ""):gsub(",", ".")
    if t == "" then return nil end
    local g = tonumber(t:match("([%d%.]+)g")) or 0
    local s = tonumber(t:match("([%d%.]+)s")) or 0
    local k = tonumber(t:match("([%d%.]+)k")) or tonumber(t:match("([%d%.]+)c")) or 0
    if g == 0 and s == 0 and k == 0 then
        if t:find("[gsck]") then return t:match("^0") and 0 or nil end
        local n = tonumber(t)
        if not n then return nil end
        return math.floor(n * 10000 + 0.5)
    end
    return math.floor(g * 10000 + s * 100 + k + 0.5)
end

-- Item-ID aus Link, "item:123", Zahl oder (bekanntem) Namen
function G.Resolve(x)
    if type(x) == "number" then return x, nil end
    if type(x) ~= "string" then return nil end
    x = x:gsub("^%s+", ""):gsub("%s+$", "")
    if x == "" then return nil end
    local id = tonumber(x:match("item:(%d+)")) or tonumber(x)
    if id then return id, x:find("|H", 1, true) and x or nil end
    local name = x:gsub("^%[", ""):gsub("%]$", "")
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if getInfo then
        local ok, _, link = pcall(getInfo, name)
        if ok and type(link) == "string" then
            local lid = tonumber(link:match("item:(%d+)"))
            if lid then return lid, link end
        end
    end
    return nil
end

local function LinkOf(id, link)
    if link then return link end
    local info = F.ItemInfo and F.ItemInfo(id)
    return (info and info.link) or ("Gegenstand " .. id)
end
G.LinkOf = LinkOf

-- Eintrag anlegen oder aendern. Gibt ok, Meldung zurueck.
function G.Set(item, price, qty)
    local id, link = G.Resolve(item)
    if not id then
        return false, "Gegenstand nicht erkannt. Shift-Klick auf den Gegenstand (Tasche, Chat, AH) oder hierher ziehen."
    end
    if (not link) and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    link = LinkOf(id, link)
    local max = type(price) == "number" and price or G.ParseMoney(price)
    local note
    if not max then
        if price and price ~= "" then return false, "Preis nicht verstanden. Beispiele: 12g 50s · 12,5 · 80s" end
        -- kein Preis: halber Marktwert als Vorschlag
        local p = F.Prices and F.Prices(link)
        if p and p.market and p.market > 0 then
            max = math.floor(p.market * 0.5)
            note = "kein Preis angegeben - halber Marktwert genommen"
        else
            return false, "Bitte einen Höchstpreis je Stück eingeben (z. B. 12g 50s)."
        end
    end
    if max <= 0 then return false, "Der Höchstpreis muss über 0 liegen." end
    qty = tonumber(qty)
    if qty and qty <= 0 then qty = nil end
    local d = G.db()
    local e = d[id]
    if e then
        e.max, e.qty, e.on, e.link = max, qty and math.floor(qty) or nil, true, link
        if e.qty and (e.bought or 0) >= e.qty then e.bought = 0 end   -- neue Menge = neu zaehlen
    else
        d[id] = { link = link, max = max, qty = qty and math.floor(qty) or nil, on = true, added = time(), hits = 0, bought = 0 }
    end
    if F.Auto and F.Auto.done then F.Auto.done[id] = nil end
    if F.Snipe then F.Snipe.list = nil end            -- Sniper nimmt die Aenderung in der naechsten Runde mit
    return true, string.format("%s: kaufen bis %s je Stück%s%s.", link, F.Money(max, true),
        qty and (", höchstens " .. math.floor(qty) .. " Stück") or "", note and (" (" .. note .. ")") or "")
end

function G.Remove(id)
    G.db()[id] = nil
    if F.Snipe then F.Snipe.list = nil end
end

function G.Toggle(id)
    local e = G.db()[id]
    if not e then return end
    e.on = e.on == false
    if e.on and e.qty and (e.bought or 0) >= e.qty then e.bought = 0 end
    if F.Snipe then F.Snipe.list = nil end
end

function G.OnHit(id)
    local e = G.db()[id]
    if not e then return end
    e.hits = (e.hits or 0) + 1
    e.last = time()
end

function G.OnBought(id, qty)
    local e = id and G.db()[id]
    if not e then return end
    e.bought = (e.bought or 0) + (qty or 1)
    if e.qty and e.bought >= e.qty then
        e.on = false
        ns.Print(string.format("Preiswache: %s - gewünschte Menge (%d) gekauft, Eintrag pausiert.", LinkOf(id, e.link), e.qty))
        if F.Snipe then F.Snipe.list = nil end
    end
    if G.UI and G.UI.panel and G.UI.panel:IsVisible() then G.UI:Refresh() end
end

-- Kaufziel fuer die Kaufhilfe (F.Targets): nur der eigene Hoechstpreis zaehlt
function G.Targets(id, link)
    local e = G.Get(id)
    if not e then return nil end
    local left = G.Left(e)
    if left and left <= 0 then return nil end
    local p = F.Prices and F.Prices(link or e.link or id)
    local net = (p and p.market and p.market * (1 - F.AH_CUT)) or 0
    -- ahNet nur fuer die Gewinn-Anzeige; immer ueber dem Hoechstpreis, damit jedes Angebot bis max zaehlt
    return { guard = e, maxQty = left, ahMax = e.max, ahNet = math.max(net, e.max + 1), p = p }
end

---------------------------------------------------------------------------
-- Ansicht Flipper > Preiswache
---------------------------------------------------------------------------
local UI = {}
G.UI = UI
local ROW_H = 22
local COLS = {
    { label = "Gegenstand", w = 250, flex = true },
    { label = "Höchstpreis", w = 96, right = true, tip = "So viel zahlst du höchstens je Stück." },
    { label = "Markt", w = 90, right = true, tip = "Marktwert aus TSM oder dem Auctionator-Verlauf." },
    { label = "Menge", w = 70, right = true, tip = "Gekauft / gewünscht. Ist die Menge erreicht, pausiert der Eintrag." },
    { label = "Treffer", w = 60, right = true },
    { label = "Zuletzt", w = 92, right = true },
    { label = "", w = 96 },
}

local function FS(p, font)
    return p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
end

local function Edit(p, w)
    local e = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    e:SetSize(w, 20)
    e:SetAutoFocus(false)
    e:SetScript("OnEscapePressed", e.ClearFocus)
    return e
end

function UI:Save()
    local ok, msg = G.Set(self.item.linkText or self.item:GetText(), self.price:GetText(), self.qty:GetText())
    self.msg:SetText((ok and ns.T.HEX.ok or ns.T.HEX.bad) .. msg .. "|r")
    if ok then
        self.item.linkText = nil
        self.item:SetText("")
        self.price:SetText("")
        self.qty:SetText("")
        self.item:ClearFocus(); self.price:ClearFocus(); self.qty:ClearFocus()
    end
    self:Refresh()
end

function UI:Fill(id)
    local e = G.db()[id]
    if not e then return end
    self.item.linkText = e.link
    self.item:SetText(e.link or tostring(id))
    local m = e.max or 0
    local g, s, k = math.floor(m / 10000), math.floor(m / 100) % 100, m % 100
    self.price:SetText((g > 0 and (g .. "g ") or "") .. ((s > 0 or k > 0) and (s .. "s") or "") .. (k > 0 and (" " .. k .. "k") or ""))
    self.qty:SetText(e.qty and tostring(e.qty) or "")
    self.msg:SetText(ns.T.HEX.dim .. "Ändern und „Speichern“ drücken.|r")
end

-- Gegenstand ins Feld uebernehmen (Shift-Klick oder Ziehen)
function UI:TakeLink(link)
    if not (self.item and link) then return end
    self.item.linkText = link
    self.item:SetText(link)
    self.price:SetFocus()
end

function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C
    local intro = FS(p, "GameFontHighlightSmall")
    intro:SetPoint("TOPLEFT", 18, -38)
    intro:SetWidth(810)
    intro:SetJustifyH("LEFT")
    intro:SetText("CBAS prüft diese Gegenstände im Auktionshaus immer wieder. Taucht ein Angebot bei oder unter deinem Höchstpreis auf, "
        .. "gibt es Alarm, und ein Druck auf die Flip-Taste kauft es. " .. T.HEX.dim .. "Ganz ohne Tastendruck kaufen lässt das Spiel kein Addon.|r")
    self.intro = intro

    -- Eingabe
    local l1 = FS(p, "GameFontNormalSmall"); l1:SetPoint("TOPLEFT", 18, -76); l1:SetText("Gegenstand")
    local item = Edit(p, 270)
    item:SetPoint("TOPLEFT", 22, -90)
    item:SetScript("OnTextChanged", function(e, user) if user then e.linkText = nil end end)
    item:SetScript("OnEnterPressed", function() self.price:SetFocus() end)
    item:SetScript("OnReceiveDrag", function()
        local kind, _, link = GetCursorInfo()
        if kind == "item" and link then self:TakeLink(link); ClearCursor() end
    end)
    item:HookScript("OnMouseDown", function()
        local kind, _, link = GetCursorInfo and GetCursorInfo()
        if kind == "item" and link then self:TakeLink(link); ClearCursor() end
    end)
    T.Tip(item, "Gegenstand", "Ins Feld klicken, dann Shift-Klick auf den Gegenstand (Tasche, Chat, Auktionshaus). Ziehen geht auch. Name oder Item-ID gehen, wenn das Spiel den Gegenstand schon kennt.")
    self.item = item
    local l2 = FS(p, "GameFontNormalSmall"); l2:SetPoint("TOPLEFT", 318, -76); l2:SetText("Höchstpreis je Stück")
    local price = Edit(p, 110)
    price:SetPoint("TOPLEFT", 322, -90)
    price:SetScript("OnEnterPressed", function() self:Save() end)
    T.Tip(price, "Höchstpreis je Stück", "z. B. 12g 50s · 12,5 (= Gold) · 80s. Leer = halber Marktwert.")
    self.price = price
    local l3 = FS(p, "GameFontNormalSmall"); l3:SetPoint("TOPLEFT", 458, -76); l3:SetText("Menge")
    local qty = Edit(p, 56)
    qty:SetPoint("TOPLEFT", 462, -90)
    qty:SetNumeric(true)
    qty:SetScript("OnEnterPressed", function() self:Save() end)
    T.Tip(qty, "Menge", "Höchstens so viele Stück kaufen, dann pausiert der Eintrag. Leer = alles, was unter dem Preis liegt.")
    self.qty = qty
    local save = T.Button(p, "Speichern", 100, 22, "normal")
    save:SetPoint("TOPLEFT", 540, -89)
    save:SetScript("OnClick", function() self:Save() end)
    self.save = save
    self.msg = FS(p, "GameFontDisableSmall")
    self.msg:SetPoint("TOPLEFT", 22, -116)
    self.msg:SetWidth(800)
    self.msg:SetJustifyH("LEFT")
    self.msg:SetText(T.HEX.dim .. "Tipp: Shift-Klick auf einen Gegenstand übernimmt ihn ins Feld.|r")

    -- Tabelle
    self.heads = {}
    for i, c in ipairs(COLS) do
        local h = CreateFrame("Button", nil, p)
        h:SetHeight(18)
        h.t = FS(h, "GameFontNormalSmall")
        h.t:SetAllPoints()
        h.t:SetJustifyH(c.right and "RIGHT" or "LEFT")
        h.t:SetText(c.label)
        h.t:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        if c.tip then T.Tip(h, c.label, c.tip) end
        self.heads[i] = h
    end
    self.rows = {}
    self.scroll = 0
    if p.EnableMouseWheel then p:EnableMouseWheel(true) end
    p:SetScript("OnMouseWheel", function(_, d)
        self.scroll = math.max(0, math.min(self.maxScroll or 0, self.scroll - d * 3))
        self:Refresh()
    end)
    self.empty = FS(p, "GameFontDisable")
    self.empty:SetPoint("TOPLEFT", 24, -166)
    self.empty:SetWidth(780)
    self.empty:SetJustifyH("LEFT")
    self.empty:SetText("Noch nichts auf der Wache.\n\nBeispiel: Ein Gegenstand ist 40g wert und wird ab und zu versehentlich für 1s eingestellt. "
        .. "Trag ihn mit Höchstpreis 20g ein und starte die Wache im Auktionshaus – dann bist du schneller als die Leute, die solche Fehler abgreifen.")

    -- Fuss
    self.only = T.Toggle(p, "Sniper prüft nur die Preiswache", "Aus: zuerst die Preiswache, danach die übrigen Flip-Ziele.", function(cb)
        F.db().settings.guardOnly = cb:GetChecked() and true or false
        if F.Snipe then F.Snipe.list = nil end
    end, 420)
    self.status = FS(p, "GameFontHighlightSmall")
    self.status:SetJustifyH("RIGHT")
    self.start = T.Button(p, "Wache starten", 140, 24, "primary")
    self.start:SetScript("OnClick", function()
        if F.Snipe then F.Snipe.Toggle() end
        self:Refresh()
    end)
    T.Tip(self.start, "Wache starten", "Startet den Sniper (auch per Taste „Flipper: Sniper an/aus“). Er läuft, solange das Auktionshaus offen ist.")
    self.W, self.H = 828, 545
    self:Layout(860, 545)
    -- Shift-Klick auf Gegenstaende fuellt das Feld, solange es den Fokus hat
    local function hook(link)
        if UI.item and UI.item:HasFocus() and type(link) == "string" and link:find("item:", 1, true) then UI:TakeLink(link) end
    end
    if ChatEdit_InsertLink then pcall(hooksecurefunc, "ChatEdit_InsertLink", hook) end
    if ChatFrameUtil and ChatFrameUtil.InsertLink then pcall(hooksecurefunc, ChatFrameUtil, "InsertLink", hook) end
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
        if k < #COLS then
            local f = FS(r)
            f:SetJustifyH(c.right and "RIGHT" or "LEFT")
            f:SetWordWrap(false)
            r.cells[k] = f
        end
    end
    r.onoff = T.Button(r, "Pause", 50, 18, "quiet")
    r.onoff:SetScript("OnClick", function() if r.id then G.Toggle(r.id); UI:Refresh() end end)
    r.del = T.Button(r, "×", 22, 18, "quiet")
    r.del:SetScript("OnClick", function(b)
        if not r.id then return end
        if b.armed == r.id and GetTime() - (b.at or 0) < 4 then
            b.armed = nil; b:SetText("×"); G.Remove(r.id); UI:Refresh()
        else
            b.armed, b.at = r.id, GetTime(); b:SetText("?")
        end
    end)
    T.Tip(r.del, "Entfernen", "Zweimal klicken.")
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(s, btn)
        if not s.id then return end
        if IsModifiedClick and IsModifiedClick("CHATLINK") and s.e and s.e.link and ChatEdit_InsertLink then ChatEdit_InsertLink(s.e.link) return end
        if btn == "RightButton" then G.Toggle(s.id); UI:Refresh() else UI:Fill(s.id) end
    end)
    r:SetScript("OnEnter", function(s)
        s.bg:SetVertexColor(1, 1, 1, 0.06)
        local e = s.e
        if not e then return end
        local C = ns.T.C
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        local ok = e.link and e.link:find("|H", 1, true) and pcall(GameTooltip.SetHyperlink, GameTooltip, e.link)
        if not ok then GameTooltip:SetText(e.link or ("Gegenstand " .. s.id), 1, 1, 1) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Kaufen bis", F.Money(e.max), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        if s.p and s.p.market then
            GameTooltip:AddDoubleLine("Marktwert", F.Money(s.p.market) .. " (" .. (s.p.marketSrc or "") .. ")", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        end
        if s.p and s.p.ahMin then GameTooltip:AddDoubleLine("Zuletzt gesehen ab", F.Money(s.p.ahMin), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1) end
        GameTooltip:AddLine("Klick: bearbeiten · Rechtsklick: Pause an/aus", C.dim[1], C.dim[2], C.dim[3])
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
    for i, c in ipairs(COLS) do self.cw[i] = c.flex and math.max(180, self.W - 16 - fixed) or c.w end
    local x = 24
    for i, hd in ipairs(self.heads) do
        hd:ClearAllPoints()
        hd:SetPoint("TOPLEFT", x + (i == 1 and 22 or 0), -140)
        hd:SetWidth(self.cw[i] - 8 - (i == 1 and 22 or 0))
        x = x + self.cw[i]
    end
    self.nrows = math.max(4, math.floor((self.H - 160 - 64) / ROW_H))
    for i = 1, self.nrows do
        local r = self:Row(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 16, -160 - (i - 1) * ROW_H)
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
        r.onoff:ClearAllPoints()
        r.onoff:SetPoint("LEFT", cx + 10, 0)
        r.del:ClearAllPoints()
        r.del:SetPoint("LEFT", r.onoff, "RIGHT", 4, 0)
    end
    for i = self.nrows + 1, #self.rows do self.rows[i]:Hide() end
    self.only:ClearAllPoints()
    self.only:SetPoint("BOTTOMLEFT", 20, 30)
    self.start:ClearAllPoints()
    self.start:SetPoint("BOTTOMRIGHT", -16, 18)
    self.status:ClearAllPoints()
    self.status:SetPoint("RIGHT", self.start, "LEFT", -12, 0)
    self.status:SetWidth(380)
    self:Refresh()
end

local function Ago(t)
    if not t then return "-" end
    local d = time() - t
    if d < 3600 then return math.max(1, math.floor(d / 60)) .. " Min." end
    if d < 86400 then return math.floor(d / 3600) .. " Std." end
    return date("%d.%m.", t)
end

function UI:Refresh()
    if not self.panel then return end
    local T = ns.T
    local Hx = T.HEX
    local d = G.db()
    local ids = {}
    for id in pairs(d) do ids[#ids + 1] = id end
    -- aktive zuerst, dann nach Name
    table.sort(ids, function(a, b)
        local ea, eb = d[a], d[b]
        local oa, ob = ea.on ~= false, eb.on ~= false
        if oa ~= ob then return oa end
        local na = (ea.link or ""):match("%[(.-)%]") or tostring(a)
        local nb = (eb.link or ""):match("%[(.-)%]") or tostring(b)
        if na ~= nb then return na < nb end
        return a < b
    end)
    self.empty:SetShown(#ids == 0)
    for _, hd in ipairs(self.heads) do hd:SetShown(#ids > 0) end
    self.maxScroll = math.max(0, #ids - (self.nrows or 0))
    if self.scroll > self.maxScroll then self.scroll = self.maxScroll end
    for i = 1, (self.nrows or 0) do
        local r = self.rows[i]
        local id = ids[i + self.scroll]
        local e = id and d[id]
        r.id, r.e = id, e
        if e then
            if (not e.link or not e.link:find("|H", 1, true)) then
                local info = F.ItemInfo and F.ItemInfo(id)
                if info and info.link then e.link = info.link end
            end
            local info = F.ItemInfo and F.ItemInfo(id)
            local p = F.Prices and F.Prices(e.link or id)
            r.p = p
            local on = e.on ~= false
            r.ic:SetTexture(info and info.icon or 134400)
            r.ic:SetDesaturated(not on)
            r.cells[1]:SetText((on and "" or Hx.dim) .. (e.link or ("Gegenstand " .. id)) .. (on and "" or " (Pause)|r"))
            local over = p and p.market and e.max > p.market
            r.cells[2]:SetText((over and Hx.warn or "") .. F.Money(e.max, true) .. (over and " !|r" or ""))
            r.cells[3]:SetText(p and p.market and F.Money(p.market, true) or (Hx.dim .. "?|r"))
            r.cells[4]:SetText((e.bought or 0) .. " / " .. (e.qty and tostring(e.qty) or "alle"))
            r.cells[5]:SetText(tostring(e.hits or 0))
            r.cells[6]:SetText(Ago(e.last))
            r.onoff:SetText(on and "Pause" or "Weiter")
            if r.del.armed ~= id then r.del.armed = nil; r.del:SetText("×") end
            r:Show()
        else
            r:Hide()
        end
    end
    self.only:SetChecked(F.db().settings.guardOnly and true or false)
    local S = F.Snipe
    local active = #G.Active()
    self.start:SetText(S and S.on and "Wache stoppen" or "Wache starten")
    local st = S and S.Status and S.Status()
    if not st then
        local ah = AuctionHouseFrame and AuctionHouseFrame:IsShown()
        st = Hx.dim .. active .. " aktiv" .. (ah and "" or " · startet im Auktionshaus") .. "|r"
    end
    self.status:SetText(st)
end

-- Anzeige aktuell halten, solange die Ansicht offen ist (Sniper-Zaehler)
local tick = 0
local watcher = CreateFrame("Frame")
watcher:SetScript("OnUpdate", function(_, el)
    tick = tick + el
    if tick < 1 then return end
    tick = 0
    if UI.panel and UI.panel:IsVisible() then pcall(UI.Refresh, UI) end
end)

ns.Suite:RegisterModule({
    id = "preiswache",
    name = "Preiswache",
    parent = "flipper",
    desc = "Eigene Liste mit Höchstpreisen: CBAS sucht immer wieder und schlägt Alarm, wenn etwas billiger auftaucht.",
    create = function(p) UI:Create(p) end,
    onShow = function() UI.scroll = 0; UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})
