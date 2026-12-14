-- CBAS - GScout › Spieler (seit 2.43.0, frueher "Gildenlose")
-- Alle Spieler aus der Spieler-Datenbank (Core/People.lua): mit und ohne Gilde.
-- Links Liste (Schnellfilter, Suche, Sortierung), rechts Karteikarte (Gilde + Historie, Land, Gildensuche,
-- Wertung, Blacklist = Geierwacht-Markierung, Notiz). Unten pink "Spieler scannen" (/who nach Stufen, ein Klick = eine Abfrage).
-- Modul-ID bleibt "gildenlos" (Befehle, gespeicherte Ansicht), ns.Gildenlos bleibt der Name der Tabelle.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local S = ns.S
local GL = {}
ns.Gildenlos = GL

local ROW_H, MIN_ROWS = 20, 12
local CARD_MIN, CARD_MAX = 280, 380
local COLS = {
    { key = "name",  label = "Spieler",   w = 116, align = "LEFT" },
    { key = "level", label = "Lvl",       w = 28 },
    { key = "class", label = "Klasse",    w = 74, align = "LEFT" },
    { key = "land",  label = "Land",      w = 30 },
    { key = "guild", label = "Gilde",     w = 116, align = "LEFT" },
    { key = "seen",  label = "Zuletzt",   w = 50 },
    { key = "mark",  label = "",          w = 34 },
}
local QUICK = {
    { key = "all",     label = "Alle" },
    { key = "noguild", label = "Ohne Gilde" },
    { key = "seek",    label = "Suchen Gilde" },
    { key = "marked",  label = "Markiert" },
}
local SRC = { who = "/who", unit = "gesehen", chat = "Chat", guild = "Gilde" }

GL.sortKey, GL.sortDesc = "seen", true
GL.quick = "all"
GL.offset = 0

local function ClassName(f) return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[f or ""]) or f or "?" end
local function ClassColor(f)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[f or ""]
    return c and c.colorStr and ("|c" .. c.colorStr) or "|cffededf2"
end
local function FacTag(f)
    if f == "Alliance" then return "|cff4a9effA|r" end
    if f == "Horde" then return "|cffff4040H|r" end
    return ""
end
local function Flag(full)
    local code = ns.People.Country(full)
    if code and ns.ChatFlags and ns.ChatFlags.Icon then return ns.ChatFlags.Icon(code, 11), code end
    return "", nil
end
local function Stars(n)
    n = n or 0
    if n <= 0 then return "" end
    return "|cffffd100" .. string.rep("*", n) .. "|r"
end
local function Seeking(full)
    local u = ns.db.unguilded and ns.db.unguilded[full]
    return u and u.seeking and u or nil
end

---------------------------------------------------------------------------
-- Aufbau
---------------------------------------------------------------------------
function GL:Create(p)
    self.frame = p
    local T = ns.T
    local C = T.C

    -- Schnellfilter (eine Auswahl) + Schalter
    self.qchips = {}
    local x = 16
    for _, q in ipairs(QUICK) do
        local c = T.Chip(p, q.label)
        c:SetPoint("TOPLEFT", x, -32)
        c.key = q.key
        c:SetScript("OnClick", function(b)
            GL.quick = (GL.quick == b.key and b.key ~= "all") and "all" or b.key
            GL.offset = 0
            GL:Refresh()
        end)
        self.qchips[#self.qchips + 1] = c
        x = x + c:GetWidth() + 6
    end
    self.cb60 = T.Chip(p, "Max-Level")
    self.cb60:SetPoint("TOPLEFT", x + 10, -32)
    self.cbFac = T.Chip(p, "Meine Fraktion")
    self.cbFac:SetPoint("LEFT", self.cb60, "RIGHT", 6, 0)
    -- seit 2.48.0: standardmaessig nur Max-Level (Spielerwunsch), Wahl wird gemerkt
    self.cb60:SetChecked(ns.db.settings.gl60 ~= false)
    T.Tip(self.cb60, "Max-Level", "Nur Chars auf Max-Level. Aus: auch Spieler, deren Stufe CBAS noch nicht kennt (z. B. nur aus dem Chat).")
    for _, cb in ipairs({ self.cb60, self.cbFac }) do
        cb:SetScript("OnClick", function()
            if GL.cb60:GetChecked() then ns.db.settings.gl60 = nil else ns.db.settings.gl60 = false end
            GL.offset = 0; GL:Refresh()
        end)
    end
    T.Tip(self.cbFac, "Meine Fraktion", "Nur Spieler deiner Fraktion (bzw. mit unbekannter Fraktion).")

    local search = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    search:SetSize(130, 20)
    search:SetAutoFocus(false)
    search:SetScript("OnTextChanged", function() GL.offset = 0; GL:Refresh() end)
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnEnterPressed", search.ClearFocus)
    self.search = search
    local sl = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    sl:SetPoint("RIGHT", search, "LEFT", -8, 0)
    sl:SetText("Suche")
    T.Tip(search, "Suche", "Name, Gilde (auch frühere), Klasse, Ort, Notiz, Gildensuche-Text.")

    -- Spaltenkoepfe
    self.headers = {}
    for _, c in ipairs(COLS) do
        local h = CreateFrame("Button", nil, p)
        h:SetSize(c.w, 18)
        local fs = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetAllPoints()
        fs:SetJustifyH(c.align or "CENTER")
        fs:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
        h.fs, h.col = fs, c
        h:SetScript("OnClick", function()
            if GL.sortKey == c.key then GL.sortDesc = not GL.sortDesc
            else GL.sortKey, GL.sortDesc = c.key, (c.key == "level" or c.key == "seen" or c.key == "mark") end
            GL:Refresh()
        end)
        self.headers[#self.headers + 1] = h
    end

    local area = CreateFrame("Frame", nil, p)
    area:EnableMouseWheel(true)
    area:SetScript("OnMouseWheel", function(_, d)
        GL.offset = math.max(0, math.min(math.max(0, #(GL.list or {}) - (GL.nRows or MIN_ROWS)), GL.offset - d * 3))
        GL:UpdateRows()
    end)
    self.area = area
    self.rows = {}
    function self.makeRow(i)
        local r = CreateFrame("Button", nil, area)
        r:SetSize(400, ROW_H)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetTexture(T.WHITE)
        hl:SetAllPoints()
        hl:SetVertexColor(1, 1, 1, 0.05)
        local sel = r:CreateTexture(nil, "BACKGROUND")
        sel:SetTexture(T.WHITE)
        sel:SetAllPoints()
        sel:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.18)
        sel:Hide()
        r.sel = sel
        local stripe = r:CreateTexture(nil, "ARTWORK")
        stripe:SetTexture(T.WHITE)
        stripe:SetWidth(2)
        stripe:SetPoint("TOPLEFT")
        stripe:SetPoint("BOTTOMLEFT")
        stripe:Hide()
        r.stripe = stripe
        if i % 2 == 0 then
            local bg = r:CreateTexture(nil, "BACKGROUND", nil, -1)
            bg:SetTexture(T.WHITE)
            bg:SetAllPoints()
            bg:SetVertexColor(1, 1, 1, 0.025)
        end
        r.cells = {}
        for ci, c in ipairs(COLS) do
            local fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetJustifyH(c.align or "CENTER")
            fs:SetWordWrap(false)
            r.cells[ci] = fs
        end
        r:SetScript("OnClick", function(b) if b.full then GL.selected = b.full; GL:Refresh(true) end end)
        GL.rows[i] = r
        return r
    end
    for i = 1, MIN_ROWS do self.makeRow(i) end
    self.nRows = MIN_ROWS

    -- Karteikarte
    local card = T.Card(p)
    self.card = card
    self.cName = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    self.cName:SetPoint("TOPLEFT", 14, -12)
    self.cName:SetPoint("RIGHT", -14, 0)
    self.cName:SetJustifyH("LEFT")
    self.cName:SetWordWrap(false)
    self.cSub = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    self.cSub:SetPoint("TOPLEFT", self.cName, "BOTTOMLEFT", 0, -4)
    self.cSub:SetPoint("RIGHT", -14, 0)
    self.cSub:SetJustifyH("LEFT")
    self.cBody = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    self.cBody:SetPoint("TOPLEFT", self.cSub, "BOTTOMLEFT", 0, -10)
    self.cBody:SetPoint("RIGHT", -14, 0)
    self.cBody:SetJustifyH("LEFT")
    self.cBody:SetJustifyV("TOP")
    self.cBody:SetSpacing(3)

    -- Wertung (1-5), Blacklist, Notiz
    local rl = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    rl:SetText("Wertung")
    self.rateLabel = rl
    self.rateBtns = {}
    for i = 1, 5 do
        local b = T.Button(card, tostring(i), 24, 20, "normal")
        b:SetScript("OnClick", function()
            local pp = GL.selected and ns.People.DB()[GL.selected]
            if not pp then return end
            if pp.rate == i then pp.rate = nil else pp.rate = i end   -- gleicher Stern nochmal = Wertung weg
            GL:Refresh()
        end)
        self.rateBtns[i] = b
    end
    local bl = T.Button(card, "Blacklist", 80, 20, "normal")
    bl:SetScript("OnClick", function()
        local full = GL.selected
        if not full then return end
        local pp = ns.People.DB()[full]
        ns.People.SetBlack(full, not ns.People.IsBlack(full), pp and pp.note)
        GL:Refresh()
    end)
    T.Tip(bl, "Blacklist", "Dieselbe Markierung wie in der Geierwacht: Warnsymbol in der Gruppensuche, Hinweis wenn der Spieler in deine Gruppe kommt.")
    self.blBtn = bl
    local note = CreateFrame("EditBox", nil, card, "InputBoxTemplate")
    note:SetHeight(20)
    note:SetAutoFocus(false)
    note:SetScript("OnEscapePressed", note.ClearFocus)
    note:SetScript("OnEnterPressed", note.ClearFocus)
    note:SetScript("OnTextChanged", function(b, user)
        local pp = user and GL.selected and ns.People.DB()[GL.selected]
        if pp then
            local t = b:GetText()
            pp.note = (t ~= "" and t) or nil
        end
    end)
    self.note = note
    local nl = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    nl:SetText("Notiz")
    self.noteLabel = nl

    -- Aktionen
    local tell = T.Button(card, "Flüstern", 74, 20, "normal")
    tell:SetScript("OnClick", function()
        if not GL.selected then return end
        if ChatFrameUtil and ChatFrameUtil.SendTell then ChatFrameUtil.SendTell(GL.selected)
        elseif ChatFrame_SendTell then ChatFrame_SendTell(GL.selected) end
    end)
    self.tellBtn = tell
    local who = T.Button(card, "/who", 64, 20, "normal")
    who:SetScript("OnClick", function()
        if not GL.selected then return end
        local n = ns.SplitName(GL.selected)
        ns.SendWho('n-"' .. n .. '"', {})
        GL:UpdateWhoButton()
    end)
    T.Tip(who, "/who Spieler", "Prüft, ob der Spieler online ist, wo er ist und ob er die Gilde gewechselt hat.")
    self.whoBtn = who
    local gb = T.Button(card, "Gilde", 64, 20, "normal")
    gb:SetScript("OnClick", function()
        local pp = GL.selected and ns.People.DB()[GL.selected]
        if not (pp and pp.g and ns.UI) then return end
        ns.Suite:Select("gscout")
        ns.UI.selected = pp.g
        -- ueber die Suche finden (auch wenn Filter wie "Ohne Mini" sie sonst ausblenden wuerden)
        if ns.UI.search and pp.gn then ns.UI.search:SetText(pp.gn) end
        ns.UI:Refresh()
        if ns.UI.UpdateDetail then ns.UI:UpdateDetail() end
    end)
    T.Tip(gb, "Gilde öffnen", "Zeigt die Gilde des Spielers in GScout › Gilden.")
    self.guildBtn = gb
    local del = T.Button(card, "Entfernen", 74, 20, "quiet")
    del:SetScript("OnClick", function()
        if not GL.selected then return end
        ns.People.Remove(GL.selected)
        if ns.db.unguilded then ns.db.unguilded[GL.selected] = nil end
        GL.selected = nil
        GL:Refresh()
    end)
    self.delBtn = del

    -- Fusszeile
    local scan = T.Button(p, "Spieler scannen", 140, 22, "primary")
    scan:SetPoint("BOTTOMLEFT", 16, 12)
    scan:SetScript("OnClick", function() ns.WhoScanStep(); GL:UpdateWhoButton() end)
    T.Tip(scan, "Spieler scannen", "Ein Klick = eine /who-Abfrage nach Stufen (1–10, 11–20 …, auf Max-Level je Klasse). Alle Treffer landen in der Datenbank – mit und ohne Gilde. Das Spiel erlaubt /who nur per Klick und etwa alle 5 Sekunden.")
    self.scanBtn = scan
    local nx = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    nx:SetPoint("LEFT", scan, "RIGHT", 10, 0)
    self.nextText = nx
    local count = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    count:SetPoint("BOTTOMRIGHT", -18, 18)
    count:SetJustifyH("RIGHT")
    self.count = count

    p:SetScript("OnShow", function() GL:Refresh() end)
    local acc = 0
    p:SetScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc < 0.25 then return end
        acc = 0
        GL:UpdateWhoButton()
    end)
    self:Layout(860, 545)
end

-- Groesse: Liste links (Spieler = Flex), Karteikarte rechts
function GL:Layout(w, h)
    if not self.area then return end
    local T = ns.T
    self.w, self.h = w, h
    local cardW = math.max(CARD_MIN, math.min(CARD_MAX, math.floor(w * 0.34)))
    local listW = w - 32 - cardW - 14
    local pos, total = T.FlexCols(COLS, listW, "name", 2)
    local n = math.max(MIN_ROWS, math.floor((h - 82 - 46) / ROW_H))
    for i = #self.rows + 1, n do self.makeRow(i) end
    for i, r in ipairs(self.rows) do if i > n then r:Hide() end end
    self.nRows = n
    T.ApplyCols(self.headers, self.rows, pos, 16, -62, ROW_H, 3, total)
    self.area:ClearAllPoints()
    self.area:SetPoint("TOPLEFT", 16, -82)
    self.area:SetSize(total, n * ROW_H)
    self.search:ClearAllPoints()
    self.search:SetPoint("TOPRIGHT", -(cardW + 34), -33)
    local card = self.card
    card:ClearAllPoints()
    card:SetPoint("TOPLEFT", w - 16 - cardW, -32)
    card:SetSize(cardW, h - 32 - 44)
    local cw = cardW - 28
    -- Bedienelemente unten in der Karte
    self.tellBtn:ClearAllPoints(); self.tellBtn:SetPoint("BOTTOMLEFT", 14, 12)
    self.whoBtn:ClearAllPoints(); self.whoBtn:SetPoint("LEFT", self.tellBtn, "RIGHT", 4, 0)
    self.guildBtn:ClearAllPoints(); self.guildBtn:SetPoint("LEFT", self.whoBtn, "RIGHT", 4, 0)
    self.delBtn:ClearAllPoints(); self.delBtn:SetPoint("BOTTOMRIGHT", -10, 12)
    self.noteLabel:ClearAllPoints(); self.noteLabel:SetPoint("BOTTOMLEFT", 14, 44)
    self.note:ClearAllPoints(); self.note:SetPoint("BOTTOMLEFT", 52, 40); self.note:SetWidth(cw - 40)
    self.rateLabel:ClearAllPoints(); self.rateLabel:SetPoint("BOTTOMLEFT", 14, 74)
    for i, b in ipairs(self.rateBtns) do b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", 52 + (i - 1) * 26, 70) end
    self.blBtn:ClearAllPoints(); self.blBtn:SetPoint("BOTTOMRIGHT", -14, 70)
    self.cBody:SetWidth(cw)
    self:Refresh()
end

---------------------------------------------------------------------------
-- Liste
---------------------------------------------------------------------------
local function SortVal(e, key)
    local p = e.p
    if key == "name" then return e.full:lower() end
    if key == "level" then return p.l or 0 end
    if key == "class" then return ClassName(p.c) end
    if key == "land" then return e.land or "~" end
    if key == "guild" then return (p.g and (p.gn or ""):lower()) or "~" end
    if key == "seen" then return p.s or 0 end
    if key == "mark" then return (e.black and 100 or 0) + (p.rate or 0) * 10 + ((p.note and 1) or 0) + (e.seek and 5 or 0) end
    return 0
end

-- 100000 -> "100.000"
local function Dots(n)
    local s = tostring(math.floor(n or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
    if out:sub(1, 1) == "." then out = out:sub(2) end
    return out
end
GL.Dots = Dots

function GL:BuildList()
    local P = ns.People
    local db = P.DB() or {}
    local list = {}
    local only60, onlyFac = self.cb60:GetChecked(), self.cbFac:GetChecked()
    local myFac = UnitFactionGroup and S(UnitFactionGroup("player"))
    local q = (self.search:GetText() or ""):lower()
    local maxLvl = ns.MaxLevel()
    local quick = self.quick
    local marked = P.Blacklist()
    local ug = ns.db.unguilded or {}
    local qc = { all = 0, noguild = 0, seek = 0, marked = 0 }
    local needLand = self.sortKey == "land"
    for full, p in pairs(db) do
        local black = marked[full] and true or false
        local u = ug[full]
        local seek = u and u.seeking and true or false
        local isMarked = black or (p.rate or 0) > 0 or (p.note and p.note ~= "")
        qc.all = qc.all + 1
        if p.g == false then qc.noguild = qc.noguild + 1 end
        if seek then qc.seek = qc.seek + 1 end
        if isMarked then qc.marked = qc.marked + 1 end
        local ok = true
        if quick == "noguild" and p.g ~= false then ok = false
        elseif quick == "seek" and not seek then ok = false
        elseif quick == "marked" and not isMarked then ok = false end
        if ok and only60 and (p.l or 0) < maxLvl then ok = false end
        if ok and onlyFac and p.f and myFac and p.f ~= myFac then ok = false end
        if ok and q ~= "" then
            local hay = full .. " " .. (p.gn or "") .. " " .. ClassName(p.c) .. " " .. (p.z or "") .. " " .. (p.note or "")
                .. " " .. (seek and u.seeking.text or "")
            for _, hh in ipairs(p.h or {}) do hay = hay .. " " .. (hh.n or "") end
            if not hay:lower():find(q, 1, true) then ok = false end
        end
        if ok then
            local e = { full = full, p = p, black = black, seek = seek }
            if needLand then local _, code = Flag(full); e.land = code end
            list[#list + 1] = e
        end
    end
    -- Sortierwert einmal je Eintrag (bei 20.000 Spielern spuerbar schneller)
    local k, desc = self.sortKey, self.sortDesc
    for _, e in ipairs(list) do e.sv = SortVal(e, k) end
    table.sort(list, function(a, b)
        local va, vb = a.sv, b.sv
        if va == vb then return a.full < b.full end
        if desc then return va > vb end
        return va < vb
    end)
    self.list, self.qc = list, qc
end

function GL:UpdateRows()
    local C = ns.T.C
    for i, r in ipairs(self.rows) do
        local e = i <= (self.nRows or MIN_ROWS) and self.list[self.offset + i] or nil
        if e then
            local p = e.p
            r.full = e.full
            r.cells[1]:SetText(ClassColor(p.c) .. e.full .. "|r")
            r.cells[2]:SetText(p.l and tostring(p.l) or "|cff555555?|r")
            r.cells[3]:SetText(p.c and ClassName(p.c) or "|cff555555?|r")
            r.cells[4]:SetText((Flag(e.full)))
            local gt
            if p.g then gt = "<" .. (p.gn or "?") .. ">"
            elseif p.g == false then gt = e.seek and "|cff66ccffsucht Gilde|r" or "|cff8f949fohne Gilde|r"
            else gt = "|cff555555?|r" end
            r.cells[5]:SetText(gt)
            r.cells[6]:SetText(ns.Ago(p.s))
            r.cells[7]:SetText((e.black and "|cffff4040BL|r " or "") .. Stars(p.rate) .. ((p.note and p.note ~= "") and " |cffaaaaaaN|r" or ""))
            if e.black then r.stripe:SetVertexColor(1, 0.25, 0.25, 0.9); r.stripe:Show()
            elseif (p.rate or 0) > 0 then r.stripe:SetVertexColor(1, 0.82, 0, 0.9); r.stripe:Show()
            elseif e.seek then r.stripe:SetVertexColor(0.4, 0.8, 1, 0.9); r.stripe:Show()
            else r.stripe:Hide() end
            r.sel:SetShown(self.selected == e.full)
            r:Show()
        else
            r.full = nil
            r:Hide()
        end
    end
end

---------------------------------------------------------------------------
-- Karteikarte
---------------------------------------------------------------------------
function GL:UpdateCard()
    local T = ns.T
    local Hx = T.HEX
    local full = self.selected
    local p = full and ns.People.DB()[full]
    local has = p ~= nil
    for _, b in ipairs({ self.tellBtn, self.delBtn, self.blBtn }) do b:SetEnabled(has) end
    for _, b in ipairs(self.rateBtns) do b:SetEnabled(has) end
    self.note:SetEnabled(has)
    self.guildBtn:SetEnabled(has and p.g and true or false)
    if not has then
        self.cName:SetText(Hx.dim .. "Kein Spieler gewählt|r")
        self.cSub:SetText("")
        self.cBody:SetText(Hx.dim .. "Links einen Spieler anklicken.\n\nCBAS sammelt jeden Spieler, den es sieht: /who (auch über „Spieler scannen“), Mauszeiger, Namensplaketten, Gruppe, Gildenliste und Chat. Gespeichert werden bis zu " .. Dots(ns.People.MAX) .. " Spieler auf Max-Level; wer " .. ns.People.DAYS .. " Tage nicht gesehen wurde, fliegt raus – außer du hast ihn markiert (Wertung, Notiz, Blacklist).|r")
        if not self.note:HasFocus() then self.note:SetText("") end
        for _, b in ipairs(self.rateBtns) do T.SetActive(b, false) end
        T.SetActive(self.blBtn, false)
        return
    end
    local flag, code = Flag(full)
    self.cName:SetText(ClassColor(p.c) .. full .. "|r " .. flag)
    self.cSub:SetText((p.l and ("Stufe " .. p.l .. " ") or "") .. (p.c and ClassName(p.c) or "") .. (p.r and (" · " .. p.r) or "") .. "  " .. FacTag(p.f))
    local L = {}
    if p.g then L[#L + 1] = "Gilde: |cffffd100<" .. (p.gn or "?") .. ">|r"
    elseif p.g == false then L[#L + 1] = "Gilde: " .. Hx.dim .. "keine|r"
    else L[#L + 1] = "Gilde: " .. Hx.dim .. "unbekannt|r" end
    L[#L + 1] = Hx.dim .. "Zuletzt:|r vor " .. ns.Ago(p.s) .. (p.z and (" in " .. p.z) or "") .. Hx.dim .. "  ·  |r" .. (SRC[p.src or ""] or "")
    L[#L + 1] = Hx.dim .. "Erstmals:|r " .. date("%d.%m.%y", p.fs or p.s or time())
    if code then
        local _, src = ns.People.Country(full)
        L[#L + 1] = Hx.dim .. "Land:|r " .. flag .. " " .. code .. (src and (Hx.dim .. " (" .. src .. ")|r") or "")
    end
    local u = Seeking(full)
    if u then
        L[#L + 1] = "|cff66ccffSucht Gilde|r " .. Hx.dim .. "(vor " .. ns.Ago(u.seeking.t) .. "):|r " .. (u.seeking.text or "")
    end
    if p.h and #p.h > 0 then
        L[#L + 1] = " "
        L[#L + 1] = T.Upper("Gilden-Historie")
        for i = #p.h, 1, -1 do
            local hh = p.h[i]
            local from = hh.a and ((hh.x and "seit spätestens " or "seit ") .. date("%d.%m.%y", hh.a)) or ""
            local to = hh.b and (" bis " .. date("%d.%m.%y", hh.b)) or (p.g and hh.n == p.gn and " " .. Hx.ok .. "aktuell|r" or "")
            L[#L + 1] = "<" .. (hh.n or "?") .. "> " .. Hx.dim .. from .. "|r" .. to
        end
    end
    self.cBody:SetText(table.concat(L, "\n"))
    if not self.note:HasFocus() then self.note:SetText(p.note or "") end
    for i, b in ipairs(self.rateBtns) do T.SetActive(b, (p.rate or 0) >= i) end
    local black = ns.People.IsBlack(full)
    self.blBtn:SetText(black and "auf Blacklist" or "Blacklist")
    T.SetActive(self.blBtn, black)
end

function GL:UpdateWhoButton()
    local rem = ns.WhoCooldown and ns.WhoCooldown() or 0
    local b, s = self.whoBtn, self.scanBtn
    if not b then return end
    if rem > 0 then
        b:SetEnabled(false); b:SetText(math.ceil(rem) .. " s")
        s:SetEnabled(false); s:SetText("Spieler scannen (" .. math.ceil(rem) .. ")")
    else
        b:SetEnabled(self.selected ~= nil); b:SetText("/who")
        s:SetEnabled(true); s:SetText("Spieler scannen")
    end
    if not ns.scanSteps and ns.BuildScanSteps then ns.BuildScanSteps() end
    local q = ns.scanSteps and ns.scanSteps[ns.scanIndex or 1]
    if self.nextText then self.nextText:SetText(q and ("als Nächstes: /who " .. q) or "") end
end

-- keepList = true: nur Auswahl/Karte neu (Zeilenklick), Liste nicht neu bauen (bei 100.000 Spielern spuerbar)
function GL:Refresh(keepList)
    if not self.frame or not self.frame:IsVisible() then return end
    local T = ns.T
    if not (keepList and self.list) then self:BuildList() end
    self.offset = math.max(0, math.min(self.offset, #self.list - (self.nRows or MIN_ROWS)))
    for _, h in ipairs(self.headers) do
        local arrow = (h.col.key == self.sortKey) and (self.sortDesc and " v" or " ^") or ""
        h.fs:SetText(h.col.label .. arrow)
    end
    local qc = self.qc
    for _, c in ipairs(self.qchips) do
        local lbl
        for _, q in ipairs(QUICK) do if q.key == c.key then lbl = q.label end end
        c.label:SetText(lbl .. " " .. (qc[c.key] or 0))
        c:SetWidth(math.floor((c.label:GetStringWidth() or 50) + 29))
        c:SetChecked(self.quick == c.key)
    end
    self:UpdateRows()
    self:UpdateCard()
    self:UpdateWhoButton()
    self.count:SetText(#self.list .. " angezeigt · " .. Dots(qc.all) .. " Spieler gespeichert (max. " .. Dots(ns.People.MAX) .. ")")
end

-- GScout-Aktualisierung: hoechstens alle 2 s neu bauen
local oldRefresh = ns.RefreshUI
ns.RefreshUI = function(...)
    oldRefresh(...)
    if GL.frame and GL.frame:IsVisible() and not GL.queued then
        GL.queued = true
        ns.After("Unguilded", 2, function() GL.queued = false; GL:Refresh() end)
    end
end

ns.Suite:RegisterModule({
    id = "gildenlos",
    name = "Spieler",
    parent = "gscout",
    hidden = true,
    create = function(p) GL:Create(p) end,
    onShow = function() GL:Refresh() end,
    onResize = function(p, w, h) GL:Layout(w, h) end,
})
