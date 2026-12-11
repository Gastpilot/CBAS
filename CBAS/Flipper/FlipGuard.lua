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

-- Hoechstpreis eines Eintrags: fest (e.max) oder Prozent vom Marktwert (e.pct, z. B. aus dem Preset)
function G.MaxOf(e, id)
    if not e then return nil end
    if e.max and e.max > 0 then return e.max end
    if e.pct and e.pct > 0 then
        local p = F.Prices and F.Prices(e.link or id)
        if p and p.market and p.market > 0 then return math.floor(p.market * e.pct / 100) end
    end
    return nil
end

-- aktiver Eintrag oder nil (ohne Marktwert ist ein Prozent-Eintrag nicht aktiv)
function G.Get(id)
    id = tonumber(id)
    local e = id and G.db()[id]
    if e and e.on ~= false and (G.MaxOf(e, id) or 0) > 0 then return e end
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
    local pct = type(price) == "string" and tonumber((price:gsub("%s", ""):gsub(",", ".")):match("^([%d%.]+)%%$"))
    local max = (not pct) and (type(price) == "number" and price or G.ParseMoney(price)) or nil
    local note
    if pct then
        if pct <= 0 or pct > 200 then return false, "Prozent bitte zwischen 1 und 200." end
    elseif not max then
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
    if not pct and max <= 0 then return false, "Der Höchstpreis muss über 0 liegen." end
    qty = tonumber(qty)
    if qty and qty <= 0 then qty = nil end
    local d = G.db()
    local e = d[id]
    if e then
        e.max, e.pct, e.qty, e.on, e.link = max, pct, qty and math.floor(qty) or nil, true, link
        if e.qty and (e.bought or 0) >= e.qty then e.bought = 0 end   -- neue Menge = neu zaehlen
    else
        d[id] = { link = link, max = max, pct = pct, qty = qty and math.floor(qty) or nil, on = true, added = time(), hits = 0, bought = 0 }
    end
    if F.Auto and F.Auto.done then F.Auto.done[id] = nil end
    if F.Snipe then F.Snipe.list = nil end            -- Sniper nimmt die Aenderung in der naechsten Runde mit
    return true, string.format("%s: kaufen bis %s je Stück%s%s.", link, pct and (pct .. " % vom Marktwert") or F.Money(max, true),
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

function G.OnBought(id, qty, total)
    local e = id and G.db()[id]
    if not e then return end
    e.bought = (e.bought or 0) + (qty or 1)
    e.spent = (e.spent or 0) + (total or 0)
    G.lastBuy = { id = id, qty = (G.lastBuy and G.lastBuy.id == id and G.alertAt and G.lastBuy.t >= G.alertAt) and (G.lastBuy.qty + (qty or 1)) or (qty or 1),
        total = (G.lastBuy and G.lastBuy.id == id and G.alertAt and G.lastBuy.t >= G.alertAt) and (G.lastBuy.total + (total or 0)) or (total or 0), t = GetTime() }
    if e.qty and e.bought >= e.qty then
        e.on = false
        ns.Print(string.format("Preiswache: %s - gewünschte Menge (%d) gekauft, Eintrag pausiert.", LinkOf(id, e.link), e.qty))
        if F.Snipe then F.Snipe.list = nil end
    end
    if G.UI and G.UI.panel and G.UI.panel:IsVisible() then G.UI:Refresh() end
end

-- Wie kauft man? (Taste, falls belegt, sonst der Knopf im Treffer-Fenster)
function G.HowToBuy()
    local k = F.BuyKey and F.BuyKey()
    if k then return "Taste [" .. k .. "] drücken oder „Jetzt kaufen“ klicken." end
    return "Im Treffer-Fenster auf „Jetzt kaufen“ klicken."
end

-- Summen ueber alle Eintraege
function G.Totals()
    local t = { spent = 0, bought = 0, active = 0, maxSpend = 0, open = false }
    for id, e in pairs(G.db()) do
        t.spent = t.spent + (e.spent or 0)
        t.bought = t.bought + (e.bought or 0)
        if G.Get(id) then
            t.active = t.active + 1
            local left = G.Left(e)
            if left then t.maxSpend = t.maxSpend + left * (G.MaxOf(e, id) or 0) else t.open = true end
        end
    end
    return t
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
    local max = G.MaxOf(e, id)
    return { guard = e, maxQty = left, ahMax = max, ahNet = math.max(net, max + 1), p = p }
end

---------------------------------------------------------------------------
-- Treffer-Fenster: alles zum Kauf auf einen Blick + grosser Knopf (Klick = echter Tastendruck)
---------------------------------------------------------------------------
local AL = {}
G.Alert = AL

local function AH() return AuctionHouseFrame and AuctionHouseFrame:IsShown() end

local function AlertFrame()
    if AL.f then return AL.f end
    local T = ns.T
    local f = T and T.Window and T.Window("CBASGuardAlert") or CreateFrame("Frame", "CBASGuardAlert", UIParent)
    f:SetSize(380, 236)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        F.db().settings.guardAlertPos = { p, rp, x, y }
    end)
    local pos = F.db().settings.guardAlertPos
    f:ClearAllPoints()
    if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("TOP", UIParent, "TOP", 0, -140) end
    if f.title and f.title.SetText then f.title:SetText("Preiswache") end
    local head = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    head:SetPoint("TOPLEFT", 14, -30)
    f.head = head
    local ic = f:CreateTexture(nil, "ARTWORK")
    ic:SetSize(32, 32)
    ic:SetPoint("TOPLEFT", 14, -54)
    f.ic = ic
    local name = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    name:SetPoint("LEFT", ic, "RIGHT", 8, 0)
    name:SetWidth(310)
    name:SetJustifyH("LEFT")
    f.name = name
    local body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    body:SetPoint("TOPLEFT", 14, -94)
    body:SetWidth(352)
    body:SetJustifyH("LEFT")
    body:SetJustifyV("TOP")
    body:SetSpacing(3)
    f.body = body
    local b = T and T.Button(f, "Jetzt kaufen", 352, 32, "primary") or CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    if not T then b:SetSize(352, 32); b:SetText("Jetzt kaufen") end
    b:SetPoint("BOTTOM", 0, 34)
    b:SetScript("OnClick", function() AL.Click() end)
    f.buy = b
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", 14, 14)
    hint:SetWidth(270)
    hint:SetJustifyH("LEFT")
    f.hint = hint
    local close = T and T.Button(f, "Schließen", 70, 18, "quiet") or CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    if not T then close:SetSize(70, 18); close:SetText("Schließen") end
    close:SetPoint("BOTTOMRIGHT", -10, 10)
    close:SetScript("OnClick", function() AL.Hide() end)
    f.close = close
    local acc = 0
    f:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.2 then return end
        acc = 0
        pcall(AL.Refresh)
    end)
    f:Hide()
    AL.f = f
    return f
end

function G.ShowAlert(id, r)
    if F.db().settings.guardAlert == false then return end
    local f = AlertFrame()
    AL.id, AL.r = id, r
    G.alertAt = GetTime()
    G.lastBuy = nil
    AL.doneAt = nil
    f:Show()
    AL.Refresh()
end

function AL.Hide()
    if AL.f then AL.f:Hide() end
    AL.id, AL.r = nil, nil
end

-- Zustand: "buy" (kaufen moeglich), "starting", "confirm", "buying", "done", "gone"
function AL.State()
    local A = F.Auto
    local id = AL.id
    if not id or not A then return "gone" end
    if A.stepId == id then
        if A.state == "starting" then return "starting" end
        if A.state == "confirm" and A.pending then return "confirm" end
        if A.state == "buying" then return "buying" end
    end
    local cur = F.cur
    if cur and cur.id == id and cur.r and cur.r.qty > 0 and not A.done[id] and A.stepId == id then
        if cur.commodity then return "buy" end
        for _, l in ipairs(cur.list or {}) do
            if not l.bought and l.auctionID and l.unit <= cur.r.maxUnit and (A.boughtQty or 0) + l.qty <= cur.r.qty then return "buy" end
        end
    end
    if G.lastBuy and G.lastBuy.id == id and G.alertAt and G.lastBuy.t >= G.alertAt then return "done" end
    return "gone"
end

function AL.Click()
    local st = AL.State()
    if st == "buy" or st == "confirm" then
        if not AH() then ns.Print("Preiswache: das Auktionshaus ist zu.") return end
        F.Step()
        AL.Refresh()
    elseif st == "done" or st == "gone" then
        AL.Hide()
    end
end

-- naechste Auktion, die ein Klick kaufen wuerde
function AL.NextAuction()
    local cur, A = F.cur, F.Auto
    if not (cur and cur.r and not cur.commodity) then return nil end
    for _, l in ipairs(cur.list or {}) do
        if not l.bought and l.auctionID and l.unit <= cur.r.maxUnit and (A.boughtQty or 0) + l.qty <= cur.r.qty then return l end
    end
end

function AL.ItemButtonText()
    local l = AL.NextAuction()
    if not l then return "Jetzt kaufen" end
    local M = F.Money
    if l.qty > 1 then
        return string.format("Jetzt kaufen: %d Stück für %s (%s je Stück)", l.qty, M(l.total or l.buyout, true), M(l.unit, true))
    end
    return "Jetzt kaufen für " .. M(l.total or l.buyout, true)
end

function AL.Refresh()
    local f = AL.f
    if not (f and f:IsShown() and AL.id) then return end
    local T = ns.T
    local Hx = (T and T.HEX) or { ok = "|cff55dc78", dim = "|cff8f949f", warn = "|cffffc738", bad = "|cffff5555" }
    local M = F.Money
    local id = AL.id
    local cur = F.cur
    local r = (cur and cur.id == id and cur.r) or AL.r
    local info = F.ItemInfo and F.ItemInfo(id)
    local e = G.db()[id]
    f.ic:SetTexture(info and info.icon or 134400)
    f.name:SetText((info and info.link) or (e and e.link) or ("Gegenstand " .. id))
    local st = AL.State()
    local L = {}
    if r and r.qty and r.qty > 0 then
        local per = r.cost / r.qty
        L[#L + 1] = string.format("Angebot: |cffffffff%d Stück|r zu je %s%s", r.qty, M(per, true),
            (r.maxUnit and r.maxUnit > per + 0.5) and (" (teuerstes " .. M(r.maxUnit, true) .. ")") or "")
        L[#L + 1] = string.format("Du zahlst: |cffffd700%s|r", M(r.cost))
        if e then L[#L + 1] = Hx.dim .. "Dein Limit: " .. M(G.MaxOf(e, id) or 0, true) .. " je Stück" .. (e.pct and (" (" .. e.pct .. " % vom Markt)") or "") .. "|r" end
        local p = r.T and r.T.p
        if p and p.market and p.market > 0 then
            local under = p.market * r.qty - r.cost
            L[#L + 1] = string.format("Marktwert %s je Stück (%s) %s %s%s|r unter Markt", M(p.market, true), p.marketSrc or "?", "·",
                under > 0 and Hx.ok or Hx.warn, M(math.max(0, under), true))
        else
            L[#L + 1] = Hx.dim .. "Marktwert unbekannt (kein TSM-/Auctionator-Verlauf).|r"
        end
    end
    if e then
        L[#L + 1] = string.format("%sBisher: %d%s Stück gekauft · %s ausgegeben|r", Hx.dim, e.bought or 0,
            e.qty and (" / " .. e.qty) or "", M(e.spent or 0, true))
    end
    if r and r.budgetHit then L[#L + 1] = Hx.warn .. "Budget-Grenze erreicht (Einstellungen › Flipper).|r" end
    f.body:SetText(table.concat(L, "\n"))
    local k = F.BuyKey and F.BuyKey()
    local b = f.buy
    if st == "buy" then
        f.head:SetText(Hx.ok .. "TREFFER|r")
        b:SetText(cur and cur.commodity and string.format("Jetzt kaufen: %d Stück für %s", r.qty, M(r.cost, true))
            or AL.ItemButtonText())
        b:Enable()
        f.hint:SetText(cur and cur.commodity and "Ware: 1. Klick fragt den Preis an, 2. Klick bestätigt."
            or ("Ein Klick kauft eine Auktion (ganzer Stapel)." .. (k and (" Taste: [" .. k .. "]") or "")))
    elseif st == "starting" then
        f.head:SetText(Hx.warn .. "PREIS WIRD GEPRÜFT ...|r")
        b:SetText("Preis wird geprüft ...")
        b:Disable()
        f.hint:SetText("Steigt der Preis um mehr als 2 %, bricht CBAS ab.")
    elseif st == "confirm" then
        local p = F.Auto.pending
        f.head:SetText(Hx.ok .. "BESTÄTIGEN|r")
        b:SetText(string.format("Kauf bestätigen: %d Stück für %s", p.qty, M(p.total or p.expected or 0, true)))
        b:Enable()
        f.hint:SetText(k and ("oder Taste [" .. k .. "]") or "Endpreis vom Auktionshaus.")
    elseif st == "buying" then
        f.head:SetText(Hx.warn .. "KAUFE ...|r")
        b:SetText("Kaufe ...")
        b:Disable()
        f.hint:SetText("")
    elseif st == "done" then
        local lb = G.lastBuy
        f.head:SetText(Hx.ok .. "GEKAUFT|r")
        b:SetText(string.format("Gekauft: %d Stück für %s - schließen", lb.qty, M(lb.total, true)))
        b:Enable()
        f.hint:SetText("Die Wache läuft weiter.")
        AL.doneAt = AL.doneAt or GetTime()
        if GetTime() - AL.doneAt > 10 then AL.Hide() end
    else
        f.head:SetText(Hx.dim .. "VORBEI|r")
        b:SetText("Angebot weg - schließen")
        b:Enable()
        f.hint:SetText("Jemand war schneller oder die Zeit ist abgelaufen.")
        AL.doneAt = AL.doneAt or GetTime()
        if GetTime() - AL.doneAt > 6 then AL.Hide() end
    end
    if not AH() then AL.Hide() end
end

---------------------------------------------------------------------------
-- Ansicht Flipper > Preiswache
---------------------------------------------------------------------------
local UI = {}
G.UI = UI
local ROW_H = 22
local COLS = {
    { label = "Gegenstand", w = 250, flex = true },
    { label = "Höchstpreis", w = 86, right = true, tip = "So viel zahlst du höchstens je Stück." },
    { label = "Markt", w = 80, right = true, tip = "Marktwert aus TSM oder dem Auctionator-Verlauf." },
    { label = "Menge", w = 60, right = true, tip = "Gekauft / gewünscht. Ist die Menge erreicht, pausiert der Eintrag." },
    { label = "Ausgegeben", w = 80, right = true, tip = "So viel Gold hast du für diesen Eintrag schon bezahlt." },
    { label = "Max. Einsatz", w = 84, right = true, tip = "Restmenge × Höchstpreis: so viel kann dieser Eintrag noch höchstens kosten. „offen“ = ohne Mengengrenze." },
    { label = "Treffer", w = 50, right = true },
    { label = "Zuletzt", w = 64, right = true },
    { label = "", w = 86 },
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
    if e.pct and not e.max then
        self.price:SetText(e.pct .. "%")
    else
        local m = e.max or 0
        local g, s, k = math.floor(m / 10000), math.floor(m / 100) % 100, m % 100
        self.price:SetText((g > 0 and (g .. "g ") or "") .. ((s > 0 or k > 0) and (s .. "s") or "") .. (k > 0 and (" " .. k .. "k") or ""))
    end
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
        .. "gibt es Alarm und ein Treffer-Fenster mit Menge, Preis und Gesamtkosten – ein Klick auf „Jetzt kaufen“ kauft. " .. T.HEX.dim .. "Ganz ohne Tastendruck kaufen lässt das Spiel kein Addon.|r")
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
    T.Tip(price, "Höchstpreis je Stück", "z. B. 12g 50s · 12,5 (= Gold) · 80s · 60% (= 60 % vom Marktwert, wandert mit). Leer = halber Marktwert.")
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
    local pre = T.Button(p, "Preset: Raid-Mats ...", 150, 22, "quiet")
    pre:SetPoint("LEFT", save, "RIGHT", 10, 0)
    pre:SetScript("OnClick", function() if G.Preset then G.Preset.Open() end end)
    T.Tip(pre, "Preset: Raid-Mats", "Alle Materialien für raidrelevante Consumables auf einmal in die Wache legen – Höchstpreis als Prozent vom Marktwert.")
    self.preBtn = pre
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
    self.sum = FS(p, "GameFontDisableSmall")
    self.sum:SetJustifyH("LEFT")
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
        local mx = G.MaxOf(e, s.id)
        GameTooltip:AddDoubleLine("Kaufen bis", (mx and (F.Money(mx) .. " je Stück") or "kein Marktwert") .. (e.pct and not e.max and (" (" .. e.pct .. " %)") or ""), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        if e.uses then GameTooltip:AddLine("Für: " .. e.uses, C.dim[1], C.dim[2], C.dim[3], true) end
        GameTooltip:AddDoubleLine("Gekauft", (e.bought or 0) .. (e.qty and (" / " .. e.qty) or "") .. " Stück für " .. F.Money(e.spent or 0), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        if (e.bought or 0) > 0 and (e.spent or 0) > 0 then
            GameTooltip:AddDoubleLine("Ø bezahlt", F.Money(e.spent / e.bought) .. " je Stück", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        end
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
    self.nrows = math.max(4, math.floor((self.H - 160 - 72) / ROW_H))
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
    self.sum:ClearAllPoints()
    self.sum:SetPoint("BOTTOMLEFT", 20, 8)
    self.sum:SetWidth(self.W - 20)
    self.start:ClearAllPoints()
    self.start:SetPoint("BOTTOMRIGHT", -16, 26)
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
        local ra = G.Get(a) and 0 or (ea.on ~= false and 1 or 2)
        local rb = G.Get(b) and 0 or (eb.on ~= false and 1 or 2)
        if ra ~= rb then return ra < rb end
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
            local mx = G.MaxOf(e, id)
            local over = p and p.market and mx and mx > p.market
            if e.pct and not e.max then
                r.cells[2]:SetText(mx and (F.Money(mx, true) .. Hx.dim .. " (" .. e.pct .. "%)|r") or (Hx.dim .. e.pct .. "% · kein Markt|r"))
            else
                r.cells[2]:SetText((over and Hx.warn or "") .. F.Money(mx, true) .. (over and " !|r" or ""))
            end
            r.cells[3]:SetText(p and p.market and F.Money(p.market, true) or (Hx.dim .. "?|r"))
            r.cells[4]:SetText((e.bought or 0) .. " / " .. (e.qty and tostring(e.qty) or "alle"))
            r.cells[5]:SetText((e.spent or 0) > 0 and F.Money(e.spent, true) or (Hx.dim .. "-|r"))
            local left = G.Left(e)
            r.cells[6]:SetText(not on and (Hx.dim .. "-|r") or (left and F.Money(left * (mx or 0), true) or (Hx.dim .. "offen|r")))
            r.cells[7]:SetText(tostring(e.hits or 0))
            r.cells[8]:SetText(Ago(e.last))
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
    local tt = G.Totals()
    local k = F.BuyKey and F.BuyKey()
    local cap = tt.open and ((tt.maxSpend > 0 and (F.Money(tt.maxSpend, true) .. " + ") or "") .. "unbegrenzt (Einträge ohne Menge)")
        or F.Money(tt.maxSpend, true)
    self.sum:SetText(string.format("Gekauft %d Stück für %s  ·  noch höchstens: %s  ·  Kaufen: %s",
        tt.bought, F.Money(tt.spent, true), cap,
        k and ("Taste [" .. k .. "] oder Knopf im Treffer-Fenster") or "Knopf im Treffer-Fenster (Taste belegbar: Tastenbelegung › AddOns › „Flipper: nächster Schritt“)"))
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
