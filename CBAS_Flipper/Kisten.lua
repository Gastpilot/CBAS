-- CBAS - Flipper > Kisten: Was steckt in den "Beschaedigten Vorratskisten aus Undermine"?
-- Pix Xizzix (Beutebucht) verkauft sie fuer 5 Lorenhall-Reals. CBAS merkt sich bei jedem Oeffnen
-- Gold und Gegenstaende und rechnet den Wert mit den Flipper-Preisen (Haendler, Auctionator/TSM).
-- Erkennung einer geoeffneten Kiste (eins reicht):
--   a) Benutzen der Kiste aus der Tasche (hooksecurefunc auf C_Container.UseContainerItem)
--   b) Beute-Quelle ist ein Gegenstand (GUID "Item-...") und die Zahl der Kisten in den Taschen sinkt
-- Gold = Geldzuwachs seit dem letzten Taschen-Stand bis kurz nach dem Schliessen des Beutefensters.
-- Seit 2.56.0 extra: der Weekly-Beutel "Undermine Satchel" (10-100 Gold, Belohnung der Pix-Weekly).
--   Erkannt am Namen (Satchel/Ranzen/Beutel/Tasche/Rucksack/Sack) oder gelernt, wenn Pix Xizzix ihn
--   als Belohnung zeigt. Eigene Zaehlung in db.kisten.sat.
-- Nur lesen: CBAS oeffnet, kauft oder verkauft nichts.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local S = ns.S
local K = {}
ns.Kisten = K

K.COST = 5            -- Reals je Kiste bei Pix Xizzix
K.LOG = 40            -- so viele letzte Kisten bleiben einzeln gespeichert

local function Low(s) return type(s) == "string" and s:lower() or nil end
local NameOf

-- Kistenname (de/en): "Beschaedigte Vorratskiste aus Undermine" / "Damaged Undermine Supply Crate"
function K.IsCrateName(name)
    local l = Low(name)
    if not l then return false end
    return l:find("undermine", 1, true) and (l:find("kiste", 1, true) or l:find("crate", 1, true)) and true or false
end

-- Weekly-Beutel: "Undermine Satchel" (de-Name unbekannt, daher mehrere Woerter)
local SAT_WORDS = { "satchel", "ranzen", "beutel", "tasche", "rucksack", "sack" }
function K.IsSatchelName(name)
    local l = Low(name)
    if not l or not l:find("undermine", 1, true) then return false end
    for _, w in ipairs(SAT_WORDS) do if l:find(w, 1, true) then return true end end
    return false
end

-- Art eines Namens: "crate", "sat" oder nil
function K.KindOfName(name)
    if K.IsSatchelName(name) then return "sat" end
    if K.IsCrateName(name) then return "crate" end
    return nil
end

local function Block(t)
    t.items = t.items or {}      -- [itemID] = { n = Stueck gesamt, d = in wie vielen Kisten, link }
    t.opens = t.opens or 0
    t.money = t.money or 0       -- Kupfer gesamt
    t.log = t.log or {}          -- { t, money, items = { {id, n} } }
    return t
end

-- kind = "sat" -> Weekly-Beutel, sonst Vorratskisten
function K.db(kind)
    local db = ns.db
    db.kisten = db.kisten or {}
    local t = db.kisten
    t.ids = t.ids or {}          -- gelernte Item-IDs: true = Kiste, "sat" = Weekly-Beutel
    Block(t)
    t.sat = Block(t.sat or {})
    if kind == "sat" then return t.sat end
    return t
end

-- Art einer Item-ID (lernt am Namen)
function K.KindOf(id, link)
    if not id then return nil end
    local ids = K.db().ids
    local v = ids[id]
    if v == nil then
        local k = K.KindOfName(NameOf(id, link))
        if k then ids[id] = (k == "sat") and "sat" or true; v = ids[id] end
    end
    if v == "sat" then return "sat" end
    if v then return "crate" end
    return nil
end

local function ItemIDOf(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("item:(%d+)"))
end

function NameOf(id, link)
    local n = C_Item and C_Item.GetItemNameByID and id and C_Item.GetItemNameByID(id)
    if not n and type(link) == "string" then n = link:match("%[(.-)%]") end
    return n
end

-- Kisten in den Taschen zaehlen (lernt die ID am Namen). Rueckgabe: Kisten, Weekly-Beutel
function K.CountBags()
    local CC = C_Container
    local numSlots = (CC and CC.GetContainerNumSlots) or GetContainerNumSlots
    local info = CC and CC.GetContainerItemInfo
    if not numSlots then return 0, 0 end
    local total, sat = 0, 0
    for bag = 0, 4 do
        local ok, n = pcall(numSlots, bag)
        for slot = 1, (ok and n or 0) do
            local id, cnt, link
            if info then
                local ok2, i = pcall(info, bag, slot)
                if ok2 and type(i) == "table" then id, cnt, link = i.itemID, i.stackCount, i.hyperlink end
            end
            if id then
                local k = K.KindOf(id, link)
                if k == "crate" then total = total + (cnt or 1)
                elseif k == "sat" then sat = sat + (cnt or 1) end
            end
        end
    end
    return total, sat
end

---------------------------------------------------------------------------
-- Erkennung
---------------------------------------------------------------------------
local st = { snap = nil, money0 = nil, cand = nil, used = nil }
K.state = st

local function Money() return (GetMoney and S(GetMoney())) or 0 end

function K.Snapshot()
    st.snap, st.snapSat = K.CountBags()
    st.money0 = Money()
end

-- Kiste aus der Tasche benutzt (Hook)
function K.OnUse(bag, slot)
    if not (C_Container and C_Container.GetContainerItemInfo) then return end
    local ok, i = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if not ok or type(i) ~= "table" or not i.itemID then return end
    local k = K.KindOf(i.itemID, i.hyperlink)
    if k then st.used, st.usedKind = GetTime(), k end
end

-- Quelle der Beute: Gegenstand? (Kreaturen, Truhen, Spieler -> nein)
local function SourceKind()
    if not GetLootSourceInfo then return "unknown" end
    local ok, guid = pcall(GetLootSourceInfo, 1)
    guid = ok and S(guid) or nil
    if type(guid) ~= "string" or guid == "" then return "unknown" end
    local kind = guid:match("^(%a+)")
    if kind == "Item" then
        -- welcher Gegenstand? (moderne API)
        local id = C_Item and C_Item.GetItemIDByGUID and select(2, pcall(C_Item.GetItemIDByGUID, guid))
        return "item", tonumber(S(id))
    end
    return "other"
end

function K.ReadLoot()
    local items = {}
    local n = GetNumLootItems and S(GetNumLootItems()) or 0
    for i = 1, (type(n) == "number" and n or 0) do
        local link = GetLootSlotLink and S(GetLootSlotLink(i))
        if type(link) == "string" and link:find("item:", 1, true) then
            local _, _, qty = GetLootSlotInfo(i)
            items[#items + 1] = { id = ItemIDOf(link), n = S(qty) or 1, link = link }
        end
    end
    return items
end

function K.OnLootOpen()
    if st.cand and not st.cand.closed then return end   -- LOOT_READY + LOOT_OPENED: nur einmal
    local kind, srcId = SourceKind()
    if kind == "other" then st.cand = nil; return end
    local now = GetTime()
    local srcKind = srcId and K.KindOf(srcId)
    local kind = srcKind
    local sure = srcKind and true or false
    if st.used and now - st.used < 3 then sure, kind = true, kind or st.usedKind end
    if st.drop and now - st.drop < 3 then sure, kind = true, kind or st.dropKind end
    if srcId and not srcKind and not sure then st.cand = nil; return end
    st.cand = { t = now, items = K.ReadLoot(), sure = sure, kind = kind,
        money0 = st.money0 or Money(), snap = st.snap, snapSat = st.snapSat }
    st.used, st.drop, st.usedKind, st.dropKind = nil, nil, nil, nil
end

function K.OnLootClosed()
    local c = st.cand
    if not c or c.closed then return end
    c.closed = GetTime()
    ns.After("Kisten", 0.8, function() K.Finish() end)
end

-- Taschen geaendert: Kiste weg? -> sicher eine Kiste
local function Dropped(c, n, ns_)
    if c.snap and n < c.snap then c.sure = true; c.kind = c.kind or "crate" end
    if c.snapSat and ns_ < c.snapSat then c.sure = true; c.kind = c.kind or "sat" end
end

function K.OnBags()
    local c = st.cand
    local n, nsat = K.CountBags()
    if c and not c.done then
        Dropped(c, n, nsat)
        if c.closed then K.Finish() end
        return
    end
    -- Kiste/Beutel verschwunden, bevor das Beutefenster kam? merken (3 s)
    if st.snap and n < st.snap then st.drop, st.dropKind = GetTime(), "crate"
    elseif st.snapSat and nsat < st.snapSat then st.drop, st.dropKind = GetTime(), "sat" end
    st.snap, st.snapSat = n, nsat
    if not (st.drop and GetTime() - st.drop < 3) then st.money0 = Money() end
end

function K.Finish()
    local c = st.cand
    if not c or c.done then return end
    if not c.sure or not c.kind then
        -- letzte Chance: Zahl der Kisten/Beutel nachzaehlen
        local n, nsat = K.CountBags()
        Dropped(c, n, nsat)
    end
    c.done = true
    st.cand = nil
    if c.sure then K.Record(c.items, math.max(0, Money() - (c.money0 or Money())), c.kind) end
    st.snap, st.snapSat = K.CountBags()
    st.money0 = Money()
end

function K.Record(items, money, kind)
    local t = K.db(kind)
    t.opens = t.opens + 1
    t.money = t.money + (money or 0)
    local seen, logItems = {}, {}
    for _, e in ipairs(items or {}) do
        if e.id then
            local it = t.items[e.id] or { n = 0, d = 0 }
            it.n = it.n + (e.n or 1)
            if not seen[e.id] then it.d = it.d + 1; seen[e.id] = true end
            it.link = it.link or e.link
            t.items[e.id] = it
            logItems[#logItems + 1] = { e.id, e.n or 1 }
        end
    end
    table.insert(t.log, 1, { t = time(), money = money or 0, items = logItems })
    if money and money > 0 then
        t.minMoney = math.min(t.minMoney or money, money)
        t.maxMoney = math.max(t.maxMoney or 0, money)
    end
    while #t.log > K.LOG do table.remove(t.log) end
    if K.UI and K.UI.panel and K.UI.panel:IsVisible() then K.UI:Refresh() end
end

-- kind = "sat": nur den Weekly-Beutel zuruecksetzen, sonst nur die Kisten
function K.Reset(kind)
    local db = ns.db
    local t = db.kisten or {}
    if kind == "sat" then
        t.sat = {}
    else
        db.kisten = { ids = t.ids, sat = t.sat }
    end
    if K.UI and K.UI.panel then K.UI:Refresh() end
end

-- Pix Xizzix zeigt die Belohnung: Item-ID als Weekly-Beutel lernen
function K.LearnReward()
    local tr = ns.Tracker
    local qid = GetQuestID and GetQuestID()
    local npc = UnitName and UnitName("npc")
    if not ((tr and tr.PIX and qid and tr.PIX[qid]) or (npc and tr and npc == tr.PIX_NPC)) then return end
    if not GetQuestItemLink then return end
    for _, kind in ipairs({ "reward", "choice" }) do
        for i = 1, 3 do
            local ok, link = pcall(GetQuestItemLink, kind, i)
            local id = ok and ItemIDOf(link)
            if id and K.db().ids[id] == nil then K.db().ids[id] = "sat" end
        end
    end
end

---------------------------------------------------------------------------
-- Werte
---------------------------------------------------------------------------
-- Stueckwert: Haendler sicher; AH nur fuer handelbare Sachen (Marktwert, sonst AH-Min, minus 5 % Gebuehr)
function K.ItemValue(id, link)
    local F = ns.Flip
    local p = F and F.Prices and link and F.Prices(link) or {}
    local info = p.info
    local vendor = p.vendor or (info and info.sell) or 0
    local ah = p.market or p.ahMin
    local bound = info and info.bind == 1
    local ahNet = (ah and not bound) and ah * (1 - ((F and F.AH_CUT) or 0.05)) or nil
    local best = math.max(vendor or 0, ahNet or 0)
    return { vendor = vendor, ah = (not bound) and ah or nil, ahNet = ahNet, best = best,
        src = (ahNet and ahNet > (vendor or 0)) and "AH" or "Händler", bound = bound, info = info }
end

function K.Summary(kind)
    local t = K.db(kind)
    local s = { opens = t.opens, money = t.money, vendor = 0, best = 0, rows = {}, minMoney = t.minMoney, maxMoney = t.maxMoney }
    for id, it in pairs(t.items) do
        local v = K.ItemValue(id, it.link)
        local r = { id = id, n = it.n, d = it.d, link = it.link, v = v,
            totVendor = (v.vendor or 0) * it.n, totBest = (v.best or 0) * it.n }
        s.vendor = s.vendor + r.totVendor
        s.best = s.best + r.totBest
        s.rows[#s.rows + 1] = r
    end
    table.sort(s.rows, function(a, b)
        if a.totBest ~= b.totBest then return a.totBest > b.totBest end
        return a.n > b.n
    end)
    local c, sat = K.CountBags()
    s.inBags = (kind == "sat") and sat or c
    return s
end

---------------------------------------------------------------------------
-- Ansicht
---------------------------------------------------------------------------
local UI = {}
K.UI = UI
local ROW_H = 20

local COLS = {
    { key = "name", label = "Gegenstand", w = 250, flex = true },
    { key = "n", label = "Stück", w = 60, right = true },
    { key = "pct", label = "Chance", w = 70, right = true, tip = "In wie vielen Kisten bzw. Beuteln das Teil drin war." },
    { key = "per", label = "Ø je Kiste", w = 80, right = true },
    { key = "vend", label = "Händler", w = 90, right = true, tip = "Was der Händler pro Stück zahlt." },
    { key = "ah", label = "AH", w = 90, right = true, tip = "Marktwert (TSM/Auctionator-Verlauf), sonst AH-Mindestpreis. Gebunden = kein AH." },
    { key = "tot", label = "Wert gesamt", w = 110, right = true, tip = "Stück × bester Preis (AH nach 5 % Gebühr oder Händler)." },
}

local function FS(p, font)
    return p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
end

local function Stat(p, label)
    local T = ns.T
    local c = T.Card(p)
    c:SetSize(160, 54)
    local l = FS(c, "GameFontDisableSmall")
    l:SetPoint("TOPLEFT", 12, -9)
    l:SetText(T.Upper(label))
    c.l = l
    c.v = FS(c, "GameFontHighlightLarge")
    c.v:SetPoint("TOPLEFT", 12, -25)
    c.s = FS(c, "GameFontDisableSmall")
    c.s:SetPoint("TOPRIGHT", -10, -10)
    c.s:SetJustifyH("RIGHT")
    return c
end

function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C
    self.kind = self.kind or "crate"
    -- Umschalter: Vorratskisten | Weekly-Beutel
    self.tabs = {}
    for i, d in ipairs({ { "crate", "Vorratskisten (5 Reals)" }, { "sat", "Weekly-Beutel (Pix)" } }) do
        local b = T.Button(p, d[2], 170, 20, "quiet")
        b:SetPoint("TOPLEFT", 16 + (i - 1) * 176, -34)
        b:SetScript("OnClick", function() self.kind = d[1]; self.scroll = 0; self:Refresh() end)
        b.kind = d[1]
        self.tabs[i] = b
    end
    T.Tip(self.tabs[2], "Weekly-Beutel", "Undermine Satchel aus der Pix-Xizzix-Weekly (10–100 Gold). CBAS zählt Gold und Gegenstände beim Öffnen mit.")
    self.stats = {}
    for i, lab in ipairs({ "Kisten geöffnet", "Gold direkt", "Händlerwert", "Wert mit AH", "Pro Real" }) do
        local c = Stat(p, lab)
        c:SetPoint("TOPLEFT", 16 + (i - 1) * 168, -60)
        self.stats[i] = c
    end
    -- Kopfzeile Tabelle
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
    self.empty:SetPoint("TOPLEFT", 24, -154)
    self.empty:SetWidth(780)
    self.empty:SetJustifyH("LEFT")
    self.emptyCrate = ("Noch keine Kiste gezählt.\n\nKauf bei Pix Xizzix in der Beutebucht „Beschädigte Vorratskisten aus Undermine“ (5 Reals) und öffne sie – CBAS zählt Gold und Gegenstände automatisch mit.")
    self.empty:SetText(self.emptyCrate)
    -- Fuss
    self.foot = FS(p, "GameFontDisableSmall")
    self.foot:SetPoint("BOTTOMLEFT", 18, 14)
    self.reset = T.Button(p, "Zurücksetzen", 120, 22, "quiet")
    self.reset:SetPoint("BOTTOMRIGHT", -16, 10)
    self.reset:SetScript("OnClick", function(b)
        if b.armed and GetTime() - b.armed < 4 then b.armed = nil; b:SetText("Zurücksetzen"); K.Reset(self.kind)
        else b.armed = GetTime(); b:SetText("Sicher? Nochmal") end
    end)
    T.Tip(self.reset, "Zurücksetzen", "Löscht die Zählung der gerade gezeigten Ansicht (Kisten oder Weekly-Beutel). Zweimal klicken.")
    self.W, self.H = 828, 545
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
        local e = s.e
        if not e then return end
        local C = ns.T.C
        local F = ns.Flip
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        local ok = e.link and pcall(GameTooltip.SetHyperlink, GameTooltip, e.link)
        if not ok then GameTooltip:SetText(NameOf(e.id, e.link) or ("Item " .. e.id), 1, 1, 1) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Aus Kisten", e.n .. " Stück in " .. e.d .. " Kisten", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        GameTooltip:AddDoubleLine("Händler", F.Money(e.v.vendor), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        GameTooltip:AddDoubleLine("AH", e.v.bound and "gebunden" or F.Money(e.v.ah), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        GameTooltip:AddDoubleLine("Gerechnet mit", e.v.src, C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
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
    -- Kennzahlen teilen die Breite
    local sw = math.floor((self.W - 4 * 8) / 5)
    for i, c in ipairs(self.stats) do
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", 16 + (i - 1) * (sw + 8), -60)
        c:SetWidth(sw)
    end
    -- Spalten: Gegenstand bekommt den Rest
    local fixed = 0
    for _, c in ipairs(COLS) do if not c.flex then fixed = fixed + c.w end end
    self.cw = {}
    for i, c in ipairs(COLS) do self.cw[i] = c.flex and math.max(180, self.W - 16 - fixed) or c.w end
    local x = 24
    for i, hd in ipairs(self.heads) do
        hd:ClearAllPoints()
        hd:SetPoint("TOPLEFT", x + (i == 1 and 22 or 0), -124)
        hd:SetWidth(self.cw[i] - 8 - (i == 1 and 22 or 0))
        x = x + self.cw[i]
    end
    self.nrows = math.max(5, math.floor((self.H - 144 - 40) / ROW_H))
    for i = 1, self.nrows do
        local r = self:Row(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 16, -144 - (i - 1) * ROW_H)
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
    self:Refresh()
end

function UI:Refresh()
    if not self.panel then return end
    local T = ns.T
    local Hx = T.HEX
    local F = ns.Flip
    local sat = self.kind == "sat"
    local s = K.Summary(self.kind)
    local n = s.opens
    local word = sat and "Beutel" or "Kiste"
    for _, b in ipairs(self.tabs or {}) do T.SetKind(b, b.kind == self.kind and "normal" or "quiet") end
    self.stats[1].l:SetText(T.Upper(sat and "Beutel geöffnet" or "Kisten geöffnet"))
    self.stats[5].l:SetText(T.Upper(sat and "Gold-Spanne" or "Pro Real"))
    local function Per(v) return n > 0 and F.Money(v / n, true) or "-" end
    self.stats[1].v:SetText(tostring(n))
    self.stats[1].s:SetText(s.inBags > 0 and (s.inBags .. " in Taschen") or "")
    self.stats[2].v:SetText(Per(s.money))
    self.stats[2].s:SetText("Ø je " .. word)
    self.stats[3].v:SetText(Per(s.money + s.vendor))
    self.stats[3].s:SetText("Gold + Händler")
    self.stats[4].v:SetText(Per(s.money + s.best))
    self.stats[4].s:SetText("Gold + bester Preis")
    if sat then
        self.stats[5].v:SetText(s.maxMoney and string.format("|cffffd700%dg – %dg|r", math.floor(s.minMoney / 10000), math.floor(s.maxMoney / 10000)) or "-")
        self.stats[5].s:SetText("min – max")
        self.empty:SetText("Noch kein Weekly-Beutel gezählt.\n\nDie Weekly bei Pix Xizzix (Beutebucht) gibt einen „Undermine Satchel“ mit 10–100 Gold. "
            .. "Öffne ihn einfach – CBAS zählt Gold und Gegenstände mit, getrennt von den Vorratskisten.")
    else
        self.stats[5].v:SetText(n > 0 and F.Money((s.money + s.best) / n / K.COST, true) or "-")
        self.stats[5].s:SetText(K.COST .. " Reals/Kiste")
        self.empty:SetText(self.emptyCrate)
    end
    self.heads[4].t:SetText("Ø je " .. word)
    self.empty:SetShown(n == 0)
    for _, hd in ipairs(self.heads) do hd:SetShown(n > 0) end
    local rows = s.rows
    self.maxScroll = math.max(0, #rows - (self.nrows or 0))
    if self.scroll > self.maxScroll then self.scroll = self.maxScroll end
    for i = 1, (self.nrows or 0) do
        local r = self.rows[i]
        local e = rows[i + self.scroll]
        r.e = e
        if e then
            local info = e.v.info
            r.ic:SetTexture(info and info.icon or 134400)
            r.cells[1]:SetText(e.link or NameOf(e.id) or ("Item " .. e.id))
            r.cells[2]:SetText(tostring(e.n))
            r.cells[3]:SetText(n > 0 and (math.floor(e.d / n * 100 + 0.5) .. " %") or "-")
            r.cells[4]:SetText(n > 0 and string.format("%.1f", e.n / n) or "-")
            r.cells[5]:SetText(F.Money(e.v.vendor, true))
            r.cells[6]:SetText(e.v.bound and (Hx.dim .. "gebunden|r") or F.Money(e.v.ah, true))
            r.cells[7]:SetText(F.Money(e.totBest, true))
            r:Show()
        else
            r:Hide()
        end
    end
    local last = K.db(self.kind).log[1]
    self.foot:SetText(n > 0 and ("Gold gesamt " .. F.Money(s.money, true) .. "  ·  Gegenstände " .. F.Money(s.best, true)
        .. (last and ("  ·  letzte" .. (sat and "r Beutel " or " Kiste ") .. date("%d.%m. %H:%M", last.t) .. (sat and (" (" .. F.Money(last.money, true) .. ")") or "")) or "")
        .. (self.maxScroll > 0 and "  ·  Mausrad: mehr" or "")) or "")
end

ns.Suite:RegisterModule({
    id = "kisten",
    name = "Kisten",
    parent = "flipper",
    desc = "Was kommt aus den Vorratskisten (5 Reals) und dem Weekly-Beutel von Pix raus – in Gold gerechnet.",
    create = function(p) UI:Create(p) end,
    onShow = function() UI.scroll = 0; UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "BAG_UPDATE_DELAYED", "QUEST_DETAIL", "QUEST_COMPLETE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ns.TimeFrame(ev, "Kisten")
ev:SetScript("OnEvent", function(_, event) if ns.Off(event) then return end
    if event == "LOOT_READY" or event == "LOOT_OPENED" then K.OnLootOpen()
    elseif event == "LOOT_CLOSED" then K.OnLootClosed()
    elseif event == "BAG_UPDATE_DELAYED" then K.OnBags()
    elseif event == "QUEST_DETAIL" or event == "QUEST_COMPLETE" then pcall(K.LearnReward)
    elseif event == "PLAYER_LOGIN" then
        K.Snapshot()
        if C_Container and C_Container.UseContainerItem and hooksecurefunc then
            pcall(hooksecurefunc, C_Container, "UseContainerItem", function(bag, slot) if not ns.off then K.OnUse(bag, slot) end end)
        end
    end
end)
