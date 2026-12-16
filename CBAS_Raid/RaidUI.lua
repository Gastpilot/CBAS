-- CBAS - Raid: Ansichten (Raid | Softres | Consumables) + Wuerfel-Fenster
local ADDON = ...
local ns = _G.CBAS
local R = ns.Raid
local S = ns.S

local CLASS_DE = { WARRIOR = "Krieger", PALADIN = "Paladin", HUNTER = "Jäger", ROGUE = "Schurke", PRIEST = "Priester",
    SHAMAN = "Schamane", MAGE = "Magier", WARLOCK = "Hexenmeister", DRUID = "Druide" }
local CLASS_EN = { warrior = "WARRIOR", paladin = "PALADIN", hunter = "HUNTER", rogue = "ROGUE", priest = "PRIEST",
    shaman = "SHAMAN", mage = "MAGE", warlock = "WARLOCK", druid = "DRUID" }

local function FS(p, font, col)
    local f = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if col then f:SetTextColor(col[1], col[2], col[3]) end
    f:SetJustifyH("LEFT")
    f:SetJustifyV("TOP")
    return f
end
local function Card(p, title)
    local T = ns.T
    local c = T.Card(p)
    c.cap = FS(c, "GameFontNormalSmall", T.C.accentHi)
    c.cap:SetPoint("TOPLEFT", 12, -9)
    c.cap:SetText(T.Upper(title))
    return c
end
local function ClassColor(cls, name)
    cls = cls and (CLASS_EN[cls:lower()] or cls:upper())
    local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
    if c and c.colorStr then return "|c" .. c.colorStr .. name .. "|r" end
    if c then return string.format("|cff%02x%02x%02x%s|r", c.r * 255, c.g * 255, c.b * 255, name) end
    return name
end
R.ClassColor = ClassColor
local function ItemName(id, fallback)
    local n = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id))
    return S(n) or fallback or ("#" .. id)
end
local function Ago(t)
    local d = time() - (t or 0)
    if d < 60 then return "gerade" end
    if d < 3600 then return math.floor(d / 60) .. " min" end
    return math.floor(d / 3600) .. " Std."
end

-- Rangliste als Textzeilen
local function RollLines(s, maxN)
    local Hx = ns.T.HEX
    local list, top, tie = R.Ranking(s)
    local out = {}
    for i, e in ipairs(list) do
        if i > (maxN or 12) then out[#out + 1] = Hx.dim .. "+" .. (#list - maxN) .. " weitere|r"; break end
        local flags = {}
        if e.noSR then flags[#flags + 1] = "kein SR" end
        if e.dup then flags[#flags + 1] = "doppelt" end
        if e.range then flags[#flags + 1] = e.lo .. "-" .. e.hi end
        local bad = #flags > 0
        out[#out + 1] = (e == top and (Hx.ok .. "> ") or "   ") .. (bad and Hx.dim or "") .. string.format("%3d", e.roll) .. "  " .. e.name
            .. (bad and ("  (" .. table.concat(flags, ", ") .. ")") or "") .. ((bad or e == top) and "|r" or "")
    end
    if tie then out[#out + 1] = Hx.warn .. "Gleichstand oben: neu würfeln lassen|r" end
    local pend = R.Pending(s)
    if #pend > 0 then out[#out + 1] = Hx.warn .. "Noch nicht gewürfelt (SR): " .. table.concat(pend, ", ") .. "|r" end
    return out
end
R.RollLines = RollLines

local function SessTitle(s)
    if not s then return "Noch keine Würfelrunde" end
    if s.id == 0 then return "Würfe ohne Ansage" end
    return (s.link or ItemName(s.id)) .. (s.sr > 0 and ("  |cffffc738SR " .. s.sr .. "|r") or "")
end

---------------------------------------------------------------------------
-- Ansicht "Raid": aktuelle Wuerfelrunde + Beute
---------------------------------------------------------------------------
local V = {}
R.UI = V
function V:Create(p)
    self.panel = p
    local T = ns.T
    local C = T.C
    local hero = T.Card(p)
    self.hero = hero
    hero.title = FS(hero, "GameFontHighlightLarge")
    hero.title:SetPoint("TOPLEFT", 12, -12)
    hero.sub = FS(hero, "GameFontDisableSmall")
    hero.sub:SetPoint("TOPLEFT", 12, -34)
    hero.scan = T.Button(hero, "Consumables prüfen", 140, 24, "primary")
    hero.scan:SetScript("OnClick", function()
        local n, locked = R.ScanRaid("von Hand")
        ns.Print("Raid: " .. n .. " Spieler geprüft" .. (locked > 0 and (", " .. locked .. " gesperrt (im Kampf oder außer Reichweite)") or "") .. ".")
        ns.Suite:Toggle("raidcons")
    end)
    hero.pop = T.Button(hero, "Würfelfenster", 110, 20, "quiet")
    hero.pop:SetScript("OnClick", function() R.Popup.Toggle() end)
    if T.Tip then
        T.Tip(hero.scan, "Consumables prüfen", "Liest die Buffs aller Raidmitglieder in Sichtweite und speichert sie zu diesem Raid. Geht auch von selbst beim Bereitschaftscheck und jede Minute außerhalb des Kampfes.")
        T.Tip(hero.pop, "Würfelfenster", "Kleines Fenster mit der laufenden Würfelrunde. Geht bei jeder Ansage von selbst auf (abschaltbar).")
    end
    self.rolls = Card(p, "Würfelrunde")
    self.rolls.item = FS(self.rolls, "GameFontNormal")
    self.rolls.item:SetPoint("TOPLEFT", 12, -28)
    self.rolls.sr = FS(self.rolls, "GameFontHighlightSmall", C.dim)
    self.rolls.txt = FS(self.rolls, "GameFontHighlight")
    self.rolls.txt:SetSpacing(3)
    self.rolls.prev = T.Button(self.rolls, "<", 22, 18, "quiet")
    self.rolls.next = T.Button(self.rolls, ">", 22, 18, "quiet")
    self.rolls.pos = FS(self.rolls, "GameFontDisableSmall")
    self.rolls.prev:SetScript("OnClick", function() V.sel = math.max(1, (V.sel or V:SessCount()) - 1); V:Refresh() end)
    self.rolls.next:SetScript("OnClick", function() local n = V:SessCount(); V.sel = (V.sel or n) + 1; if V.sel >= n then V.sel = nil end; V:Refresh() end)
    self.loot = Card(p, "Beute")
    self.loot.txt = FS(self.loot, "GameFontHighlightSmall")
    self.loot.txt:SetPoint("TOPLEFT", 12, -28)
    self.loot.txt:SetSpacing(4)
    self.loot.note = FS(self.loot, "GameFontDisableSmall")
    self:Layout(p:GetWidth(), p:GetHeight())
end
function V:SessCount() local r = R.Cur(); return r and #r.sess or 0 end
function V:Layout(w, h)
    if not self.panel then return end
    if not w or w < 300 then w = 860 end
    if not h or h < 300 then h = 545 end
    local pad, y = 12, -30
    local inner = w - 2 * pad
    self.hero:ClearAllPoints(); self.hero:SetPoint("TOPLEFT", pad, y); self.hero:SetSize(inner, 58)
    self.hero.scan:ClearAllPoints(); self.hero.scan:SetPoint("TOPRIGHT", -12, -10)
    self.hero.pop:ClearAllPoints(); self.hero.pop:SetPoint("RIGHT", self.hero.scan, "LEFT", -6, 0)
    y = y - 66
    local colH = h + y - 8
    local w1 = math.floor((inner - 8) * 0.5)
    self.rolls:ClearAllPoints(); self.rolls:SetPoint("TOPLEFT", pad, y); self.rolls:SetSize(w1, colH)
    self.loot:ClearAllPoints(); self.loot:SetPoint("TOPLEFT", self.rolls, "TOPRIGHT", 8, 0); self.loot:SetSize(inner - w1 - 8, colH)
    self.rolls.item:SetWidth(w1 - 24)
    self.rolls.sr:SetWidth(w1 - 24)
    self.rolls.txt:SetWidth(w1 - 24)
    self.rolls.next:ClearAllPoints(); self.rolls.next:SetPoint("TOPRIGHT", -8, -6)
    self.rolls.prev:ClearAllPoints(); self.rolls.prev:SetPoint("RIGHT", self.rolls.next, "LEFT", -40, 0)
    self.rolls.pos:ClearAllPoints(); self.rolls.pos:SetPoint("LEFT", self.rolls.prev, "RIGHT", 4, 0); self.rolls.pos:SetWidth(34); self.rolls.pos:SetJustifyH("CENTER")
    self.loot.txt:SetWidth(inner - w1 - 32)
    self.loot.note:ClearAllPoints(); self.loot.note:SetPoint("BOTTOMLEFT", 12, 8); self.loot.note:SetWidth(inner - w1 - 32)
    self.maxRoll = math.max(4, math.floor((colH - 90) / 16))
    self.maxLoot = math.max(4, math.floor((colH - 60) / 30))
    self:Refresh()
end
function V:Refresh()
    if not self.panel or not self.panel:IsVisible() then return end
    local Hx = ns.T.HEX
    local raid = R.Cur()
    local list = R.SR()
    local roster = R.Roster()
    local n = 0
    for _ in pairs(roster) do n = n + 1 end
    self.hero.title:SetText("Raid" .. Hx.dim .. "  ·  " .. ((raid and raid.zone) or R.Place()) .. (raid and ("  ·  " .. date("%d.%m. %H:%M", raid.t)) or "") .. "|r")
    local missing, noSR = R.SRCheck()
    self.hero.sub:SetText(n .. " in der Gruppe  ·  " .. (list and (list.title .. ": " .. list.n .. " Reservierungen" .. (missing and #missing > 0 and (Hx.warn .. " · " .. #missing .. " fehlen|r") or "")) or (Hx.warn .. "keine Softres-Liste – unter „Softres“ einfügen|r"))
        .. (raid and ("  ·  " .. (raid.checks or 0) .. " Checks") or "") .. (R.lockedChat > 0 and (Hx.dim .. "  ·  " .. R.lockedChat .. " Chatzeilen gesperrt|r") or ""))
    -- Wuerfe
    local s
    local cnt = raid and #raid.sess or 0
    if raid and cnt > 0 then s = raid.sess[self.sel or cnt] end
    self.rolls.pos:SetText(cnt > 0 and ((self.sel or cnt) .. "/" .. cnt) or "")
    self.rolls.item:SetText(SessTitle(s) .. (s and ("  " .. Hx.dim .. Ago(s.t) .. "|r") or ""))
    local srTxt = ""
    if s and s.id ~= 0 then
        local sr = R.SRFor(s.id)
        if sr and #sr > 0 then
            local names = {}
            for _, p in ipairs(sr) do names[#names + 1] = (p.inRaid and "" or Hx.dim) .. p.name .. (p.inRaid and "" or " (fehlt)|r") end
            srTxt = "Reserviert: " .. table.concat(names, ", ")
        else
            srTxt = "Nicht reserviert: alle dürfen würfeln."
        end
    end
    self.rolls.sr:SetText(srTxt)
    self.rolls.sr:ClearAllPoints(); self.rolls.sr:SetPoint("TOPLEFT", self.rolls.item, "BOTTOMLEFT", 0, -4)
    self.rolls.txt:ClearAllPoints(); self.rolls.txt:SetPoint("TOPLEFT", self.rolls.sr, "BOTTOMLEFT", 0, -8)
    self.rolls.txt:SetText(s and (#s.rolls > 0 and table.concat(RollLines(s, self.maxRoll), "\n") or (Hx.dim .. "Noch keine Würfe.|r"))
        or (Hx.dim .. "Sobald jemand einen Gegenstand in Raidwarnung/Raid postet oder ein Würfelfenster aufgeht, sammelt CBAS hier die /roll-Ergebnisse.|r"))
    -- Beute
    local lines = {}
    if raid then
        for i = #raid.loot, math.max(1, #raid.loot - self.maxLoot + 1), -1 do
            local e = raid.loot[i]
            local tag = ""
            if e.sr > 0 and e.srOk then tag = Hx.ok .. " SR|r"
            elseif e.sr > 0 then tag = Hx.bad .. " ging an Nicht-SR" .. (e.srOthers and (" (SR: " .. e.srOthers .. ")") or "") .. "|r" end
            lines[#lines + 1] = (e.link or ItemName(e.id)) .. "\n   " .. (e.name or "?") .. (e.roll and (Hx.dim .. " (" .. e.roll .. ")|r") or "") .. tag .. Hx.dim .. "  " .. date("%H:%M", e.t) .. "|r"
        end
    end
    self.loot.txt:SetText(#lines > 0 and table.concat(lines, "\n") or (Hx.dim .. "Noch keine Beute ab Qualität „selten“.|r"))
    self.loot.note:SetText("Gespeichert je Raid-Abend (letzte " .. R.MAX_RAIDS .. "). Beute-Grenze: blau und besser.")
end

---------------------------------------------------------------------------
-- Ansicht "Softres"
---------------------------------------------------------------------------
local SV = {}
R.SRUI = SV
function SV:Create(p)
    self.panel = p
    local T = ns.T
    local C = T.C
    local imp = Card(p, "Liste einfügen")
    self.imp = imp
    imp.help = FS(imp, "GameFontHighlightSmall", C.dim)
    imp.help:SetPoint("TOPLEFT", 12, -26)
    imp.help:SetText("softres.it > dein Raid > „CSV“ > alles markieren und kopieren > hier ins Feld klicken > Strg+V > „Laden“.")
    imp.gargul = FS(imp, "GameFontHighlightSmall")
    imp.gargul:SetPoint("TOPLEFT", imp.help, "BOTTOMLEFT", 0, -2)
    imp.gbtn = T.Button(imp, "Aus Gargul holen", 120, 18, "quiet")
    imp.gbtn:SetScript("OnClick", function()
        if not R.SyncGargul(true) then
            local st = R.gargulState
            ns.Print("Raid: " .. (st == "fehlt" and "Gargul ist nicht geladen." or "Gargul hat gerade keine Softres-Liste."))
        end
        SV:Refresh()
    end)
    local eb = CreateFrame("EditBox", "CBASRaidSRInput", imp)
    imp.eb = eb
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject(ChatFontSmall or GameFontHighlightSmall)
    eb:SetMaxLetters(0)
    eb:SetHeight(60)
    T.Box(eb, { 0, 0, 0, 0.35 }, C.line)
    eb:SetTextInsets(6, 6, 4, 4)
    eb:SetScript("OnEscapePressed", function(e) e:ClearFocus() end)
    imp.load = T.Button(imp, "Laden", 80, 22, "primary")
    imp.load:SetScript("OnClick", function()
        local list, err = R.ImportSoftres(eb:GetText())
        if list then
            eb:SetText("")
            eb:ClearFocus()
            ns.Print("Raid: Softres geladen – " .. list.n .. " Reservierungen von " .. SV.Count(list.players) .. " Spielern.")
        else
            ns.Print("Raid: " .. (err or "Fehler"))
        end
        SV:Refresh()
    end)
    imp.prev = T.Button(imp, "<", 22, 18, "quiet")
    imp.next = T.Button(imp, ">", 22, 18, "quiet")
    imp.which = FS(imp, "GameFontHighlightSmall")
    imp.prev:SetScript("OnClick", function() local d = R.db(); if d.active and d.active < #d.lists then d.active = d.active + 1 end; SV:Refresh() end)
    imp.next:SetScript("OnClick", function() local d = R.db(); if d.active and d.active > 1 then d.active = d.active - 1 end; SV:Refresh() end)
    imp.del = T.Button(imp, "Liste löschen", 90, 18, "quiet")
    imp.del:SetScript("OnClick", function(b)
        if rawget(b, "_armed") and time() - b._armed < 5 then
            local d = R.db()
            if d.active then table.remove(d.lists, d.active) end
            d.active = #d.lists > 0 and 1 or nil
            rawset(b, "_armed", nil); b:SetText("Liste löschen")
        else rawset(b, "_armed", time()); b:SetText("Sicher?") end
        SV:Refresh()
    end)
    self.list = Card(p, "Reservierungen")
    self.list.txt = FS(self.list, "GameFontHighlightSmall")
    self.list.txt:SetPoint("TOPLEFT", 12, -28)
    self.list.txt:SetSpacing(4)
    self.side = Card(p, "Abgleich mit dem Raid")
    self.side.txt = FS(self.side, "GameFontHighlightSmall")
    self.side.txt:SetPoint("TOPLEFT", 12, -28)
    self.side.txt:SetSpacing(3)
    self:Layout(p:GetWidth(), p:GetHeight())
end
function SV.Count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end
function SV:Layout(w, h)
    if not self.panel then return end
    if not w or w < 300 then w = 860 end
    if not h or h < 300 then h = 545 end
    local pad, y = 12, -30
    local inner = w - 2 * pad
    self.imp:ClearAllPoints(); self.imp:SetPoint("TOPLEFT", pad, y); self.imp:SetSize(inner, 146)
    self.imp.help:SetWidth(inner - 160)
    self.imp.gargul:SetWidth(inner - 160)
    self.imp.gbtn:ClearAllPoints(); self.imp.gbtn:SetPoint("TOPRIGHT", -12, -22)
    self.imp.eb:ClearAllPoints(); self.imp.eb:SetPoint("TOPLEFT", 12, -58); self.imp.eb:SetWidth(inner - 120)
    self.imp.load:ClearAllPoints(); self.imp.load:SetPoint("TOPRIGHT", -12, -58)
    self.imp.prev:ClearAllPoints(); self.imp.prev:SetPoint("BOTTOMLEFT", 12, 8)
    self.imp.which:ClearAllPoints(); self.imp.which:SetPoint("LEFT", self.imp.prev, "RIGHT", 6, 0); self.imp.which:SetWidth(inner - 200)
    self.imp.next:ClearAllPoints(); self.imp.next:SetPoint("BOTTOMRIGHT", -110, 8)
    self.imp.del:ClearAllPoints(); self.imp.del:SetPoint("BOTTOMRIGHT", -12, 8)
    y = y - 154
    local colH = h + y - 8
    local w1 = math.floor((inner - 8) * 0.62)
    self.list:ClearAllPoints(); self.list:SetPoint("TOPLEFT", pad, y); self.list:SetSize(w1, colH)
    self.side:ClearAllPoints(); self.side:SetPoint("TOPLEFT", self.list, "TOPRIGHT", 8, 0); self.side:SetSize(inner - w1 - 8, colH)
    self.list.txt:SetWidth(w1 - 24)
    self.side.txt:SetWidth(inner - w1 - 32)
    self.maxLines = math.max(4, math.floor((colH - 40) / 15))
    self:Refresh()
end
function SV:Refresh()
    if not self.panel or not self.panel:IsVisible() then return end
    local Hx = ns.T.HEX
    local d = R.db()
    local list = R.SR()
    self.imp.which:SetText(list and ((d.active or 1) .. "/" .. #d.lists .. "  " .. list.title .. Hx.dim .. "  ·  " .. list.n .. " Reservierungen · geladen " .. date("%d.%m. %H:%M", list.t) .. "|r") or (Hx.dim .. "Noch keine Liste geladen.|r"))
    self.imp.del:SetShown(list ~= nil)
    local st = R.gargulState
    if st == nil then
        local ok, a, b = pcall(R.GargulData)
        st = ok and (a and "da" or b) or "fehlt"
    end
    local gtxt
    if list and list.src == "gargul" then
        gtxt = Hx.ok .. "Diese Liste kommt automatisch aus Gargul.|r" .. Hx.dim .. " Neue Reservierungen übernimmt CBAS von selbst.|r"
    elseif st == "fehlt" then
        gtxt = Hx.dim .. "Ohne Einfügen: Gargul installieren – dann übernimmt CBAS die Liste, sobald der Raidleiter sie in Gargul sendet.|r"
    elseif st == "da" then
        gtxt = Hx.dim .. "Gargul hat eine Liste – CBAS übernimmt sie gleich (oder „Aus Gargul holen“).|r"
    else
        gtxt = Hx.dim .. "Gargul ist bereit: sobald der Raidleiter die Liste in Gargul importiert und sendet, erscheint sie hier von selbst.|r"
    end
    if not R.Set("gargulSR") then gtxt = Hx.dim .. "Gargul-Übernahme ist aus (/crap raid gargul).|r" end
    self.imp.gargul:SetText(gtxt)
    self.imp.gbtn:SetShown(st ~= "fehlt")
    if not list then
        self.list.txt:SetText(Hx.dim .. "Hier erscheinen danach alle Spieler mit ihren Reservierungen. Gegenstände zeigen im Tooltip, wer sie reserviert hat.|r")
        self.side.txt:SetText("")
        return
    end
    local roster = R.Roster()
    local me = R.Key(R.UnitFull("player"))
    local rows = {}
    for key, p in pairs(list.players) do rows[#rows + 1] = { key = key, p = p } end
    table.sort(rows, function(a, b)
        local am, bm = R.Same(a.key, me), R.Same(b.key, me)
        if am ~= bm then return am end
        return a.p.name < b.p.name
    end)
    local lines = {}
    for _, r in ipairs(rows) do
        if #lines >= self.maxLines then lines[#lines + 1] = Hx.dim .. "…|r"; break end
        local inRaid = roster[r.key] ~= nil
        if not inRaid then for rk in pairs(roster) do if R.Same(rk, r.key) then inRaid = true end end end
        local items = {}
        for _, id in ipairs(r.p.items) do items[#items + 1] = ItemName(id, list.items[id] and list.items[id].name) end
        lines[#lines + 1] = (R.Same(r.key, me) and (Hx.accent .. "DU  |r") or "") .. ClassColor(r.p.class, r.p.name) .. (inRaid and "" or (Hx.dim .. " (nicht da)|r"))
            .. ((r.p.plus or 0) > 0 and (Hx.warn .. " +" .. r.p.plus .. "|r") or "") .. Hx.dim .. "  " .. (r.p.spec or "") .. "|r: " .. table.concat(items, ", ")
            .. (r.p.note and r.p.note ~= "" and (Hx.dim .. "  „" .. r.p.note .. "“|r") or "")
    end
    self.list.txt:SetText(table.concat(lines, "\n"))
    local missing, noSR = R.SRCheck()
    local side = {}
    side[#side + 1] = (#missing > 0 and Hx.warn or Hx.ok) .. "Reserviert, aber nicht in der Gruppe: " .. #missing .. "|r"
    for i = 1, math.min(#missing, 12) do side[#side + 1] = "  " .. missing[i] end
    side[#side + 1] = ""
    side[#side + 1] = (#noSR > 0 and Hx.warn or Hx.ok) .. "In der Gruppe ohne Reservierung: " .. #noSR .. "|r"
    for i = 1, math.min(#noSR, 12) do side[#side + 1] = "  " .. noSR[i] end
    -- meistreservierte Gegenstaende
    local top = {}
    for id, it in pairs(list.items) do top[#top + 1] = { id = id, n = #it.by, name = it.name } end
    table.sort(top, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
    side[#side + 1] = ""
    side[#side + 1] = Hx.accent .. "Am meisten reserviert|r"
    for i = 1, math.min(5, #top) do side[#side + 1] = "  " .. top[i].n .. "x  " .. ItemName(top[i].id, top[i].name) end
    self.side.txt:SetText(table.concat(side, "\n"))
end

---------------------------------------------------------------------------
-- Ansicht "Consumables"
---------------------------------------------------------------------------
local CV = {}
R.ConsUI = CV
-- Weltbuffs: auf WoW Forever wirken sie im Raid nicht mehr (Spieler, 15.12.2026) -> keine Spalte, kein Tooltip-Block.
-- Erkannt werden sie weiter (sonst landen sie unter "Sonstiges"), angezeigt aber nicht.
local CCOLS = { { "Spieler", 0.19 }, { "Fläschchen", 0.19 }, { "Elixiere", 0.42 }, { "Essen", 0.10 }, { "Quote", 0.10 } }
function CV:Create(p)
    self.panel = p
    local T = ns.T
    local C = T.C
    local top = T.Card(p)
    self.top = top
    top.title = FS(top, "GameFontHighlightLarge")
    top.title:SetPoint("TOPLEFT", 12, -12)
    top.sub = FS(top, "GameFontDisableSmall")
    top.sub:SetPoint("TOPLEFT", 12, -34)
    top.scan = T.Button(top, "Jetzt prüfen", 110, 24, "primary")
    top.scan:SetScript("OnClick", function() local n, locked = R.ScanRaid("von Hand"); CV.sel = nil
        ns.Print("Raid: " .. n .. " Spieler geprüft" .. (locked > 0 and (", " .. locked .. " gesperrt") or "") .. "."); CV:Refresh() end)
    top.prev = T.Button(top, "<", 22, 18, "quiet")
    top.next = T.Button(top, ">", 22, 18, "quiet")
    top.prev:SetScript("OnClick", function() local n = #R.db().raids; CV.sel = math.max(1, (CV.sel or n) - 1); CV:Refresh() end)
    top.next:SetScript("OnClick", function() local n = #R.db().raids; CV.sel = (CV.sel or n) + 1; if CV.sel >= n then CV.sel = nil end; CV:Refresh() end)
    if T.Tip then T.Tip(top.prev, "Früherer Raid", "Gespeicherte Consumables älterer Raid-Abende ansehen.") end
    self.tab = Card(p, "Wer hat was drin")
    self.tab.head, self.tab.rows = {}, {}
    for i, c in ipairs(CCOLS) do
        local h = FS(self.tab, "GameFontDisableSmall")
        h:SetText(T.Upper(c[1]))
        self.tab.head[i] = h
    end
    self.tab.more = FS(self.tab, "GameFontDisableSmall")
    self:Layout(p:GetWidth(), p:GetHeight())
end
function CV:Row(i)
    local r = self.tab.rows[i]
    if r then return r end
    r = {}
    for c = 1, #CCOLS do r[c] = FS(self.tab, "GameFontHighlightSmall"); r[c]:SetWordWrap(false) end
    -- unsichtbare Flaeche ueber der Zeile: Tooltip mit der vollstaendigen Liste
    local hit = CreateFrame("Frame", nil, self.tab)
    hit:EnableMouse(true)
    hit:SetScript("OnEnter", function(b)
        local c = b.cons
        if not c then return end
        local l0 = c.last or {}
        local l = { flask = R.Clean(l0.flask, "flask"), elixir = R.Clean(l0.elixir, "elixir"), food = l0.food, world = l0.world, other = l0.other }
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:AddLine(c.name or "?", 1, 1, 1)
        for _, k in ipairs({ "flask", "elixir", "food", "other" }) do
            local t = l[k] or {}
            GameTooltip:AddLine(R.CAT_NAME[k] .. " (" .. #t .. ")", 1, 0.82, 0)
            if #t == 0 then GameTooltip:AddLine("  –", 0.6, 0.6, 0.6) end
            for _, nm in ipairs(t) do GameTooltip:AddLine("  " .. nm, 0.9, 0.9, 0.9) end
        end
        GameTooltip:Show()
    end)
    hit:SetScript("OnLeave", GameTooltip_Hide)
    r.hit = hit
    self.tab.rows[i] = r
    return r
end
function CV:Layout(w, h)
    if not self.panel then return end
    if not w or w < 300 then w = 860 end
    if not h or h < 300 then h = 545 end
    local pad, y = 12, -30
    local inner = w - 2 * pad
    self.top:ClearAllPoints(); self.top:SetPoint("TOPLEFT", pad, y); self.top:SetSize(inner, 58)
    self.top.scan:ClearAllPoints(); self.top.scan:SetPoint("TOPRIGHT", -12, -10)
    self.top.next:ClearAllPoints(); self.top.next:SetPoint("RIGHT", self.top.scan, "LEFT", -12, 0)
    self.top.prev:ClearAllPoints(); self.top.prev:SetPoint("RIGHT", self.top.next, "LEFT", -4, 0)
    y = y - 66
    local tabH = h + y - 8
    self.tab:ClearAllPoints(); self.tab:SetPoint("TOPLEFT", pad, y); self.tab:SetSize(inner, tabH)
    self.colX, self.colW = {}, {}
    local x = 12
    for i, c in ipairs(CCOLS) do
        local cw = math.floor((inner - 24) * c[2])
        self.colX[i], self.colW[i] = x, cw - 6
        self.tab.head[i]:ClearAllPoints(); self.tab.head[i]:SetPoint("TOPLEFT", x, -28); self.tab.head[i]:SetWidth(cw - 6)
        x = x + cw
    end
    self.maxRows = math.max(4, math.floor((tabH - 70) / 18))
    self.tab.more:ClearAllPoints(); self.tab.more:SetPoint("BOTTOMLEFT", 12, 8); self.tab.more:SetWidth(inner - 24)
    self:Refresh()
end
local Clean = function(t, cat) return R.Clean(t, cat) end
local function Join(t, Hx, short)
    if not t or #t == 0 then return Hx.bad .. "fehlt|r" end
    if not short then return table.concat(t, ", ") end
    local o = {}
    for i, n in ipairs(t) do o[i] = R.Short(n) end
    return (#t > 1 and (Hx.dim .. #t .. ":|r ") or "") .. table.concat(o, ", ")
end
function CV:Refresh()
    if not self.panel or not self.panel:IsVisible() then return end
    local Hx = ns.T.HEX
    local d = R.db()
    local raid = self.sel and d.raids[self.sel] or d.raids[#d.raids]
    local n = #d.raids
    self.top.title:SetText("Consumables" .. Hx.dim .. "  ·  " .. (raid and ((raid.zone or "?") .. "  ·  " .. date("%d.%m. %H:%M", raid.t)) or "noch kein Raid") .. "|r")
    self.top.sub:SetText(raid and ((raid.checks or 0) .. " Checks" .. (raid.lastCheck and ("  ·  zuletzt vor " .. Ago(raid.lastCheck) .. " (" .. (raid.lastWhy or "") .. ")") or "")
        .. (self.sel and (Hx.warn .. "  ·  älterer Raid " .. self.sel .. "/" .. n .. "|r") or "")) or "Prüft beim Bereitschaftscheck, auf Knopfdruck und jede Minute außerhalb des Kampfes.")
    self.top.prev:SetShown(n > 1); self.top.next:SetShown(self.sel ~= nil)
    local rows = R.ConsRows(raid)
    for i = 1, math.max(#self.tab.rows, math.min(#rows, self.maxRows)) do
        local e = i <= self.maxRows and rows[i]
        local r = e and self:Row(i) or self.tab.rows[i]
        if r then
            if r.hit then
                r.hit.cons = e and e.c or nil
                if e then
                    r.hit:ClearAllPoints(); r.hit:SetPoint("TOPLEFT", self.colX[1], -44 - (i - 1) * 18)
                    r.hit:SetSize(self.tab:GetWidth() - 24, 18); r.hit:Show()
                else r.hit:Hide() end
            end
            for c, fs in ipairs(r) do
                if e then
                    fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", self.colX[c], -46 - (i - 1) * 18); fs:SetWidth(self.colW[c]); fs:Show()
                else fs:Hide() end
            end
            if e then
                local c, l0 = e.c, e.c.last or {}
                local l = { flask = Clean(l0.flask, "flask"), elixir = Clean(l0.elixir, "elixir"), food = l0.food, world = l0.world }
                local q = math.floor(e.score * 100 + 0.5)
                local vals = {
                    ClassColor(c.class, c.name or e.key),
                    Join(l.flask, Hx, true), Join(l.elixir, Hx, true), Join(l.food, Hx),
                    ((q >= 80 and Hx.ok) or (q >= 50 and Hx.warn) or Hx.bad) .. q .. " %|r",
                }
                for cc, fs in ipairs(r) do fs:SetText(vals[cc]) end
            end
        end
    end
    local lowN = 0
    for _, e in ipairs(rows) do if e.miss >= 2 then lowN = lowN + 1 end end
    self.tab.more:SetText((#rows > self.maxRows and ("+" .. (#rows - self.maxRows) .. " weitere (Fenster größer ziehen)  ·  ") or "")
        .. (#rows == 0 and "Noch keine Daten. „Jetzt prüfen“ im Raid oder Bereitschaftscheck starten." or (lowN .. " Spieler ohne mindestens zwei von Fläschchen/Elixier/Essen  ·  Quote = Anteil der Checks mit Fläschchen, Elixier und Essen  ·  Maus auf eine Zeile: alle Buffs")))
end

---------------------------------------------------------------------------
-- Wuerfelfenster (klein, verschiebbar)
---------------------------------------------------------------------------
local PU = {}
R.Popup = PU
function PU.Create()
    if PU.f then return PU.f end
    local T = ns.T
    local C = T.C
    local f = CreateFrame("Frame", "CBASRaidRolls", UIParent)
    PU.f = f
    ns.TimeFrame(f, "Raid-Würfelfenster")
    f:SetSize(280, 160)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) s:StartMoving() end)
    f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); local p, _, rp, x, y = s:GetPoint(); R.db().set.popPos = { p, rp, x, y } end)
    T.Box(f, { 0.05, 0.055, 0.07, 0.9 }, C.line)
    f.cap = FS(f, "GameFontNormalSmall", C.accentHi)
    f.cap:SetPoint("TOPLEFT", 10, -8)
    f.cap:SetText(T.Upper("Würfelrunde"))
    f.item = FS(f, "GameFontNormal")
    f.item:SetPoint("TOPLEFT", 10, -22)
    f.item:SetWidth(260)
    f.sr = FS(f, "GameFontHighlightSmall", C.dim)
    f.sr:SetWidth(260)
    f.txt = FS(f, "GameFontHighlightSmall")
    f.txt:SetWidth(260)
    f.txt:SetSpacing(2)
    f.close = T.Button(f, "x", 18, 16, "quiet")
    f.close:SetPoint("TOPRIGHT", -6, -6)
    f.close:SetScript("OnClick", function() f:Hide() end)
    local p = R.db().set.popPos
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("TOP", UIParent, "TOP", 0, -140) end
    f:Hide()
    return f
end
function PU.Update()
    local f = PU.f
    if not f or not f:IsShown() then return end
    local s = R.sess
    f.item:SetText(SessTitle(s))
    local sr = s and s.id ~= 0 and R.SRFor(s.id)
    local names = {}
    for _, p in ipairs(sr or {}) do names[#names + 1] = p.name .. (p.inRaid and "" or " (fehlt)") end
    f.sr:SetText(#names > 0 and ("SR: " .. table.concat(names, ", ")) or (s and s.id ~= 0 and "Nicht reserviert" or ""))
    f.sr:ClearAllPoints(); f.sr:SetPoint("TOPLEFT", f.item, "BOTTOMLEFT", 0, -3)
    f.txt:ClearAllPoints(); f.txt:SetPoint("TOPLEFT", f.sr, "BOTTOMLEFT", 0, -6)
    f.txt:SetText(s and #s.rolls > 0 and table.concat(RollLines(s, 8), "\n") or "|cff8f949fWarte auf Würfe …|r")
    f:SetHeight(40 + f.item:GetStringHeight() + f.sr:GetStringHeight() + f.txt:GetStringHeight() + 14)
end
function PU.Toggle()
    PU.Create()
    if PU.f:IsShown() then PU.f:Hide() else PU.f:Show(); PU.Update() end
end
function R.OnSession(s)
    if R.Set("rollPopup") and s.id ~= 0 then
        PU.Create()
        if not PU.f:IsShown() then PU.f:Show() end
    end
    PU.hideAt = time() + 180
    PU.Update()
end
-- nach 3 Min. ohne neue Wuerfe wieder zu
ns.NewTicker("Raid", 15, function()
    if PU.f and PU.f:IsShown() and PU.hideAt and time() > PU.hideAt then PU.f:Hide() end
end)

---------------------------------------------------------------------------
-- Einstellungen (kleine Leiste in der Consumables-Ansicht reicht nicht: eigene Schalter im Raid-Kopf per Befehl)
---------------------------------------------------------------------------
-- 2.71.5: hoechstens alle 0,5 s neu zeichnen (vorher bei jeder Raid-/Beute-/Systemnachricht)
local refreshAt, refreshQueued = 0, false
function R.Refresh()
    local t = GetTime and GetTime() or 0
    if t - refreshAt < 0.5 then
        if not refreshQueued then
            refreshQueued = true
            -- 2.72.0: der verzoegerte Aufruf zeichnet immer (sonst plant er sich bei stehender Uhr endlos neu ein)
            ns.After("Raid", 0.5, function() refreshQueued = false; refreshAt = -1; R.Refresh() end)
        end
        return
    end
    refreshAt = t
    if V.panel then V:Refresh() end
    if SV.panel then SV:Refresh() end
    if CV.panel then CV:Refresh() end
    PU.Update()
end

-- /crap raid ... und /cbraid ... (/raid ist der Raid-Chat von WoW)
function R.Slash(rest)
    rest = (rest or ""):lower()
    local cmd, arg = rest:match("^(%S*)%s*(.-)$")
    local set = R.db().set
    if cmd == "" then ns.Suite:Toggle("raid")
    elseif cmd == "sr" or cmd == "softres" then ns.Suite:Toggle("raidsr")
    elseif cmd == "cons" then ns.Suite:Toggle("raidcons")
    elseif cmd == "buffcheck" or cmd == "fehlt" or cmd == "erinnerung" or cmd == "reminder" then
        if R.Buffs then R.Buffs.Slash(arg) end
        return
    elseif cmd == "buffliste" or cmd == "klassenbuffs" then ns.Suite:Toggle("raidbuffs")
    elseif cmd == "beute" or cmd == "loot" or cmd == "verteilung" then ns.Suite:Toggle("raidloot")
    elseif cmd == "encounter" or cmd == "enc" or cmd == "boss" or cmd == "bosse" then ns.Suite:Toggle("raidenc")
    elseif cmd == "check" or cmd == "prüfen" then local n, l = R.ScanRaid("Befehl"); ns.Print("Raid: " .. n .. " geprüft, " .. l .. " gesperrt.")
    elseif cmd == "fenster" or cmd == "rolls" then PU.Toggle()
    elseif cmd == "gargul" then
        local set = R.db().set
        set.gargulSR = not set.gargulSR
        ns.Print("Raid: Softres aus Gargul übernehmen " .. (set.gargulSR and "an" or "aus") .. ".")
        if set.gargulSR then pcall(R.SyncGargul, true) end
        return
    elseif cmd == "buffs" or cmd == "unbekannt" then
        local u, t = R.db().unknownBuffs or {}, {}
        for n, c in pairs(u) do t[#t + 1] = { n, c } end
        table.sort(t, function(a, b) return a[2] > b[2] end)
        ns.Print("Raid: Buffs, die CBAS keiner Consumable-Gruppe zuordnet (häufigste zuerst) – ist ein Fläschchen/Elixier dabei, sag Bescheid:")
        for i = 1, math.min(40, #t) do ns.Print(string.format("  %s ×%d", t[i][1], t[i][2])) end
        if #t == 0 then ns.Print("  (noch keine)") end
        return
    elseif cmd == "ony" or cmd == "onyxia" or cmd == "atem" then if R.Ony then R.Ony.Slash(arg) end; return
    elseif cmd == "popup" or cmd == "tooltip" or cmd == "auto" then
        local key = ({ popup = "rollPopup", tooltip = "tooltip", auto = "autoScan" })[cmd]
        set[key] = not set[key]
        ns.Print("Raid: " .. cmd .. " " .. (set[key] and "an" or "aus"))
    else
        ns.Print("Raid: /crap raid [sr | cons | encounter | check | fenster | popup | tooltip | auto | ony | buffs | gargul | fehlt [raid|gruppe|an|aus] | buffliste | beute]  (kurz: /cbraid ...)")
        ns.Print("  encounter = Boss-Hilfen je Raid")
    end
    R.Refresh()
end
SLASH_CBASRAID1 = "/cbraid"
SlashCmdList["CBASRAID"] = function(msg) R.Slash(msg) end
do
    local orig = SlashCmdList["CBAS"]
    if orig then
        SlashCmdList["CBAS"] = function(msg)
            local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
            if (cmd or ""):lower() == "raid" then return R.Slash(rest) end
            return orig(msg)
        end
    end
end

---------------------------------------------------------------------------
-- Anmelden
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Ansicht "Encounter" (2.75.0): links die Raids, rechts je Boss seine Hilfen (Schalter, Test, Status)
---------------------------------------------------------------------------
local EV = { boxes = {} }
R.EncUI = EV
function EV:Create(p)
    self.panel = p
    local T = ns.T
    self.left = Card(p, "Raids")
    self.right = Card(p, "Encounter")
    self.raidBtns = {}
    self.empty = FS(self.right, "GameFontDisable")
    self.empty:SetText("Noch keine Boss-Hilfen.")
    self:Layout(p:GetWidth(), p:GetHeight())
end
-- ein Block je Encounter: Kopf, Beschreibung, Schalter, Knoepfe, Status
function EV:Box(e)
    local b = self.boxes[e]
    if b then return b end
    local T = ns.T
    b = { toggles = {}, btns = {} }
    b.icon = self.right:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(28, 28)
    b.icon:SetTexture(e.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    if b.icon.SetTexCoord then b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    b.title = FS(self.right, "GameFontHighlightLarge")
    b.title:SetText(e.boss)
    b.desc = FS(self.right, "GameFontDisableSmall")
    b.desc:SetText(e.desc or "")
    for i, it in ipairs(e.items or {}) do
        local cb = T.Toggle(self.right, it.name, it.desc, function(c)
            R.db().set[it.key] = c:GetChecked() and true or false
        end, 520)
        b.toggles[i] = cb
    end
    for i, a in ipairs(e.actions or {}) do
        local bt = T.Button(self.right, a.label, 90, 22, i == 1 and "primary" or "normal")
        bt:SetScript("OnClick", function() pcall(a.fn); EV:Refresh() end)
        if a.tip and T.Tip then T.Tip(bt, a.label, a.tip) end
        b.btns[i] = bt
    end
    b.status = FS(self.right, "GameFontHighlightSmall")
    b.status:SetSpacing(3)
    self.boxes[e] = b
    return b
end
function EV:Layout(w, h)
    if not self.panel then return end
    if not w or w < 300 then w = 860 end
    if not h or h < 300 then h = 545 end
    self.w, self.h = w, h
    local pad, y = 12, -30
    local lw = math.max(150, math.floor((w - 3 * pad) * 0.24))
    self.lw = lw
    self.left:ClearAllPoints(); self.left:SetPoint("TOPLEFT", pad, y); self.left:SetSize(lw, h + y - 8)
    self.right:ClearAllPoints(); self.right:SetPoint("TOPLEFT", pad * 2 + lw, y); self.right:SetSize(w - 3 * pad - lw, h + y - 8)
    self:Refresh()
end
function EV:Refresh()
    if not self.panel or not self.panel:IsVisible() then return end
    local T = ns.T
    local raids = R.EncRaids()
    if not self.sel or not (function() for _, r in ipairs(raids) do if r.name == self.sel then return true end end end)() then
        self.sel = raids[1] and raids[1].name
    end
    -- Raid-Liste
    for i, r in ipairs(raids) do
        local bt = self.raidBtns[i]
        if not bt then
            bt = T.Button(self.left, "", self.lw - 24, 24, "quiet")
            self.raidBtns[i] = bt
        end
        bt.raidName = r.name
        bt:SetScript("OnClick", function(s) EV.sel = s.raidName; EV:Refresh() end)
        bt:SetText(r.name .. "  " .. T.HEX.dim .. #r.list .. "|r")
        bt:SetWidth(self.lw - 24)
        bt:ClearAllPoints(); bt:SetPoint("TOPLEFT", 12, -32 - (i - 1) * 28)
        if T.SetActive then T.SetActive(bt, r.name == self.sel) end
        bt:Show()
    end
    for i = #raids + 1, #self.raidBtns do self.raidBtns[i]:Hide() end
    -- Encounter des gewaehlten Raids untereinander
    local rw = (self.w or 860) - 3 * 12 - (self.lw or 200)
    self.right.cap:SetText(T.Upper("Encounter" .. (self.sel and (" · " .. self.sel) or "")))
    self.empty:ClearAllPoints(); self.empty:SetPoint("TOPLEFT", 12, -34)
    self.empty:SetShown(#raids == 0)
    local y = -34
    for _, e in ipairs(R.ENC) do
        local b = self:Box(e)
        local show = e.raid == self.sel
        local all = { b.icon, b.title, b.desc, b.status }
        for _, x in ipairs(b.toggles) do all[#all + 1] = x end
        for _, x in ipairs(b.btns) do all[#all + 1] = x end
        for _, x in ipairs(all) do x:SetShown(show) end
        if show then
            b.icon:ClearAllPoints(); b.icon:SetPoint("TOPLEFT", 12, y)
            b.title:ClearAllPoints(); b.title:SetPoint("TOPLEFT", 48, y - 2)
            b.desc:ClearAllPoints(); b.desc:SetPoint("TOPLEFT", 48, y - 20); b.desc:SetWidth(rw - 64)
            y = y - 46
            for i, it in ipairs(e.items or {}) do
                local cb = b.toggles[i]
                cb:SetChecked(R.db().set[it.key] and true or false)
                cb:ClearAllPoints(); cb:SetPoint("TOPLEFT", 16, y)
                if cb.desc then cb.desc:SetWidth(math.max(200, rw - 80)) end
                y = y - 40
            end
            for i, bt in ipairs(b.btns) do
                bt:ClearAllPoints(); bt:SetPoint("TOPLEFT", 16 + (i - 1) * 98, y)
            end
            if #b.btns > 0 then y = y - 32 end
            local lines = {}
            if e.status then
                local ok, t = pcall(e.status)
                if ok and type(t) == "table" then
                    for i, l in ipairs(t) do if i > 1 then lines[#lines + 1] = l end end   -- Zeile 1 = an/aus, steht schon in den Schaltern
                end
            end
            b.status:SetText(table.concat(lines, "\n"))
            b.status:ClearAllPoints(); b.status:SetPoint("TOPLEFT", 16, y); b.status:SetWidth(rw - 32)
            y = y - math.max(16, (b.status:GetStringHeight() or 0)) - 22
        end
    end
end

local function Ticked(panel, obj, sec)
    local acc = 0
    local t = CreateFrame("Frame", nil, panel)
    ns.TimeFrame(t, "Raid-Ansicht")
    t:SetScript("OnUpdate", function(_, dt) acc = acc + (dt or 0); if acc >= sec then acc = 0; obj:Refresh() end end)
end
ns.Suite:RegisterModule({
    id = "raid", name = "Raid", subName = "Würfe & Beute",
    icon = "Interface\\Icons\\INV_Misc_Dice_01",
    desc = "Würfe, Beute und Softres im Raid – gespeichert je Raid-Abend",
    create = function(p) V:Create(p); Ticked(p, V, 2) end,
    onShow = function() V:Refresh() end,
    onResize = function(p, w, h) V:Layout(w, h) end,
})
ns.Suite:RegisterModule({
    id = "raidsr", parent = "raid", name = "Softres",
    desc = "softres.it-Liste einfügen: wer hat was reserviert, wer fehlt",
    create = function(p) SV:Create(p) end,
    onShow = function() SV:Refresh() end,
    onResize = function(p, w, h) SV:Layout(w, h) end,
})
ns.Suite:RegisterModule({
    id = "raidenc", parent = "raid", name = "Encounter",
    desc = "Boss-Hilfen nach Raid geordnet – z. B. Onyxias Deep Breath auf der Minimap",
    create = function(p) EV:Create(p); Ticked(p, EV, 2) end,
    onShow = function() EV:Refresh() end,
    onResize = function(p, w, h) EV:Layout(w, h) end,
})
ns.Suite:RegisterModule({
    id = "raidcons", parent = "raid", name = "Consumables",
    desc = "Wer hat Fläschchen, Elixiere und Essen drin – gespeichert je Raid",
    create = function(p) CV:Create(p); Ticked(p, CV, 3) end,
    onShow = function() CV:Refresh() end,
    onResize = function(p, w, h) CV:Layout(w, h) end,
})
