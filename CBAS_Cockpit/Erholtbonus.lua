-- CBAS Cockpit - Erholtbonus (frueher "RestedXP"/"Chars", Modul-ID bleibt "chars"): Erholungsbonus aller eigenen Chars.
-- Chars auf Hoechststufe (60) erscheinen nicht. Bankchars u. a. lassen sich per Name ausblenden
-- (CBASDB.restHidden, gilt fuer den ganzen Account; "Name" passt auf jeden Server, "Name-Server" genau).
-- In der Charakterauswahl laufen keine Addons. Deshalb merkt sich CBAS bei jedem Char
-- Stufe, XP, Erholung und "ausgeruht?" (Gasthaus/Stadt) - beim Ausloggen und bei Aenderungen -
-- und rechnet ab dem Ausloggen hoch:
--   ausgeruht (Gasthaus/Stadt): 5 % einer Stufe je 8 Std.;  draussen: ein Viertel davon
--   Obergrenze: 150 % einer Stufe (anderthalb Stufen)
-- Gespeichert in CBASDB.restChars (fuer alle Chars des Accounts). Chars, die 120 Tage
-- nicht eingeloggt waren, fliegen raus. Ansicht rechnet nur, wenn sie offen ist.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local S = ns.S
local RC = {}
ns.Chars = RC

RC.RATE = 0.05 / (8 * 3600)      -- Anteil einer Stufe pro Sekunde (ausgeruht)
RC.OUT = 0.25                    -- Faktor draussen
RC.CAP = 1.5                     -- 150 % einer Stufe
local FORGET = 120 * 86400

function RC.db()
    ns.db.restChars = ns.db.restChars or {}
    return ns.db.restChars
end

local function Num(v) v = S(v); return type(v) == "number" and v or nil end

function RC.Key()
    local n, r = UnitName("player")
    if UnitFullName then
        local n2, r2 = UnitFullName("player")
        n, r = n2 or n, r2 or r
    end
    return ns.NormFull(ns.FullName(S(n) or "?", S(r)))
end

local function Str(v) v = S(v); return (type(v) == "string" and v ~= "") and v or nil end

-- aktuellen Char festhalten
-- logout = true: WoW: Forever liefert beim Ausloggen fuer XP, XP-Max, Erholung, IsResting und
-- GetRealmName nur noch 0/false/"" (bis 2.50.0 hat das die guten Werte ueberschrieben -> alles 0 %).
-- Deshalb beim Ausloggen nur den Zeitpunkt setzen; der Rest stammt vom letzten guten Stand.
-- Auch sonst werden XP-Werte nur uebernommen, wenn XP-Max > 0 ist.
function RC.Save(logout)
    if not ns.db then return end
    local key = RC.Key()
    if not key or key == "?" then return end
    local c = RC.db()[key]
    if logout then
        if c and c.ok then c.t = time() end
        return c
    end
    local lvl = Num(UnitLevel("player"))
    if not lvl or lvl < 1 then return end
    c = c or {}
    local _, cls = UnitClass("player")
    local xpMax = Num(UnitXPMax("player"))
    if xpMax and xpMax > 0 then
        c.xpMax = xpMax
        c.xp = Num(UnitXP("player")) or 0
        c.rested = Num(GetXPExhaustion and GetXPExhaustion()) or 0   -- nil = keine Erholung
        c.resting = (IsResting and S(IsResting())) and true or false
        c.ok = true
    else
        c.xp, c.xpMax, c.rested = c.xp or 0, c.xpMax or 0, c.rested or 0
    end
    c.level = lvl
    c.class = S(cls) or c.class
    c.zone = Str(GetRealZoneText and GetRealZoneText()) or c.zone
    c.server = Str(ns.ServerName and ns.ServerName() ~= "?" and ns.ServerName() or nil) or (c.server ~= "" and c.server or nil)
    c.max = lvl >= ns.MaxLevel()
    c.t = time()
    RC.db()[key] = c
    return c
end

-- hat der Char brauchbare Daten? (Altdaten bis 2.50.0 haben xpMax = 0)
function RC.HasData(c) return c.max or (c.xpMax or 0) > 0 end

-- hochgerechneter Stand eines Chars: rested (XP), pct (0..150), full (bool), untilFull (s), live (bool)
function RC.Project(key, c, now)
    now = now or time()
    local live = key == RC.Key()
    local rested = c.rested or 0
    local max = (c.xpMax or 0) * RC.CAP
    if not live and c.t and (c.xpMax or 0) > 0 then
        local dt = math.max(0, now - c.t)
        local rate = RC.RATE * (c.resting and 1 or RC.OUT) * c.xpMax
        rested = math.min(max, rested + dt * rate)
    end
    local pct = (c.xpMax or 0) > 0 and (rested / c.xpMax * 100) or 0
    local untilFull
    if max > 0 and rested < max then
        local rate = RC.RATE * (c.resting and 1 or RC.OUT) * c.xpMax
        untilFull = rate > 0 and (max - rested) / rate or nil
    end
    return { rested = rested, pct = pct, full = max > 0 and rested >= max - 0.5, untilFull = untilFull, live = live }
end

-- alle Chars, sortiert: nicht-max zuerst, dann Erholung absteigend
function RC.List()
    local now, out = time(), {}
    for key, c in pairs(RC.db()) do
        if c.t and now - c.t > FORGET then
            RC.db()[key] = nil
        else
            local p = RC.Project(key, c, now)
            out[#out + 1] = { key = key, c = c, p = p }
        end
    end
    table.sort(out, function(a, b)
        if (a.c.max or false) ~= (b.c.max or false) then return not a.c.max end
        if math.abs(a.p.pct - b.p.pct) > 0.01 then return a.p.pct > b.p.pct end
        return a.key < b.key
    end)
    return out
end

-- ausgeblendete Chars (Bankchars): Schluessel = Name klein, ohne oder mit Server
function RC.Hidden()
    ns.db.restHidden = ns.db.restHidden or {}
    return ns.db.restHidden
end
local function lower(x) return (string.lower and x:lower()) or x end
function RC.IsHidden(key)
    local h = RC.Hidden()
    local k = lower(key or "")
    return h[k] or h[(k:match("^([^%-]+)")) or k] or false
end
-- Name (oder Name-Server) ausblenden; liefert den gespeicherten Schluessel oder nil + Fehler
function RC.Hide(name)
    name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil, "Bitte einen Namen eingeben." end
    local k = lower(name)
    RC.Hidden()[k] = true
    if RC.UI and RC.UI.panel then RC.UI:Refresh() end
    return k
end
function RC.Unhide(key)
    local h, k = RC.Hidden(), lower(key or "")
    h[k] = nil
    h[(k:match("^([^%-]+)")) or k] = nil
    if RC.UI and RC.UI.panel then RC.UI:Refresh() end
end
function RC.IsMax(c) return c.max or (c.level or 0) >= ns.MaxLevel() end

-- sichtbare Chars: ohne Hoechststufe, ohne ausgeblendete (hidden = true: nur die ausgeblendeten)
function RC.Visible(hidden)
    local out = {}
    for _, e in ipairs(RC.List()) do
        if not RC.IsMax(e.c) and (RC.IsHidden(e.key) and true or false) == (hidden and true or false) then out[#out + 1] = e end
    end
    return out
end
-- ausgeblendete Namen, auch solche ohne gespeicherten Char (fuer die Liste)
function RC.HiddenNames()
    local t = {}
    for k in pairs(RC.Hidden()) do t[#t + 1] = k end
    table.sort(t)
    return t
end

function RC.Forget(key) RC.db()[key] = nil; if RC.UI and RC.UI.panel then RC.UI:Refresh() end end

-- Dauer kurz: "14 Std.", "2 T. 3 Std.", "35 Min."
function RC.Dur(s)
    if not s then return "?" end
    if s >= 86400 then
        local d, h = math.floor(s / 86400), math.floor(s % 86400 / 3600)
        return d .. " T." .. (h > 0 and (" " .. h .. " Std.") or "")
    end
    if s >= 3600 then return math.floor(s / 3600 + 0.5) .. " Std." end
    return math.max(1, math.floor(s / 60 + 0.5)) .. " Min."
end
function RC.Ago(t)
    if not t then return "?" end
    local s = time() - t
    if s < 120 then return "gerade eben" end
    return "vor " .. RC.Dur(s)
end

-- Cockpit-Hinweis: andere Chars mit voller oder fast voller Erholung
function RC.HomeRow()
    if not ns.db then return nil end
    local me = RC.Key()
    local full, best, n = {}, nil, 0
    for _, e in ipairs(RC.Visible()) do
        if e.key ~= me and RC.HasData(e.c) then
            n = n + 1
            if e.p.full then full[#full + 1] = e end
            if not best then best = e end
        end
    end
    if n == 0 then return nil end
    local Hx = ns.T.HEX
    local r = { cat = "Erholtbonus", target = "chars" }
    if #full > 0 then
        r.prio, r.state = 45, "ok"
        r.title = #full == 1 and (full[1].key .. " ist voll erholt") or (#full .. " Chars voll erholt")
        local t = {}
        for i = 1, math.min(4, #full) do t[#t + 1] = full[i].key .. Hx.dim .. " (" .. full[i].c.level .. ")|r" end
        r.detail = table.concat(t, "  ·  ") .. Hx.dim .. "  –  150 % = anderthalb Stufen doppelte XP|r"
    else
        r.prio, r.state = 15, "info"
        r.title = "Am meisten erholt: " .. best.key .. " " .. math.floor(best.p.pct + 0.5) .. " %"
        r.detail = "Stufe " .. best.c.level .. " · voll in " .. RC.Dur(best.p.untilFull) .. (best.c.resting and " (Gasthaus/Stadt)" or Hx.warn .. " (draußen – nur ein Viertel so schnell)|r")
    end
    return r
end

---------------------------------------------------------------------------
-- Ansicht
---------------------------------------------------------------------------
local UI = {}
RC.UI = UI
local ROWS, ROW_H = 9, 44
local BAR_W = 300

local function FS(p, font, col)
    local f = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if col then f:SetTextColor(col[1], col[2], col[3]) end
    return f
end

function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C
    -- Streifen oben: Zusammenfassung
    local hero = T.Card(p)
    hero:SetPoint("TOPLEFT", 16, -38)
    hero:SetSize(828, 52)
    local cap = FS(hero, "GameFontNormalSmall", C.accentHi)
    cap:SetPoint("TOPLEFT", 14, -9)
    cap:SetText(T.Upper("Erholtbonus deiner Chars"))
    self.sum = FS(hero, "GameFontHighlightLarge")
    self.sum:SetPoint("TOPLEFT", 14, -25)
    self.note = FS(hero, "GameFontDisableSmall")
    self.note:SetPoint("TOPRIGHT", -14, -10)
    self.note:SetJustifyH("RIGHT")
    self.note:SetWidth(380)
    self.note:SetText("Gasthaus/Stadt: 5 % einer Stufe je 8 Std. · draußen ein Viertel · max. 150 %\nIn der Charakterauswahl laufen keine Addons – CBAS rechnet ab dem Ausloggen hoch.")

    self.hero = hero
    self.rows = {}
    for i = 1, ROWS do self:MakeRow(i) end
    self.more = FS(p, "GameFontDisableSmall")
    self.more:SetPoint("BOTTOMRIGHT", -18, 18)
    self.more:SetJustifyH("RIGHT")

    -- unten: Bankchars per Name ausblenden, Ausgeblendete zeigen
    local e = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    e:SetSize(200, 22)
    e:SetPoint("BOTTOMLEFT", 24, 14)
    e:SetAutoFocus(false)
    e:SetMaxLetters(40)
    self.edit = e
    local hint = FS(e, "GameFontDisable")
    hint:SetPoint("LEFT", 2, 0)
    hint:SetText("Name, z. B. Bankchar")
    e:SetScript("OnTextChanged", function(s) hint:SetShown((s:GetText() or "") == "" and not s:HasFocus()) end)
    e:SetScript("OnEditFocusGained", function() hint:Hide() end)
    e:SetScript("OnEditFocusLost", function(s) hint:SetShown((s:GetText() or "") == "") end)
    local add = T.Button(p, "Ausblenden", 110, 22)
    add:SetPoint("LEFT", e, "RIGHT", 8, 0)
    local function Add()
        local k, err = RC.Hide(e:GetText())
        if k then e:SetText(""); e:ClearFocus(); ns.Print("Erholtbonus: " .. k .. " ausgeblendet.") elseif err then ns.Print(err) end
    end
    add:SetScript("OnClick", Add)
    e:SetScript("OnEnterPressed", Add)
    e:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    T.Tip(add, "Bankchar ausblenden", "Name ohne Server blendet den Char auf allen Servern aus, Name-Server nur dort. Gilt für alle Chars des Accounts.")
    self.addBtn = add
    local sh = T.Button(p, "Ausgeblendete (0)", 150, 22, "quiet")
    sh:SetPoint("LEFT", add, "RIGHT", 8, 0)
    sh:SetScript("OnClick", function() UI.showHidden = not UI.showHidden; UI:Refresh() end)
    T.Tip(sh, "Ausgeblendete Chars", "Zeigt die ausgeblendeten Chars (Bankchars). Dort kannst du sie wieder einblenden.")
    self.hidBtn = sh
    self.empty = FS(p, "GameFontDisable")
    self.empty:SetPoint("TOP", 0, -140)
    self.empty:SetText("Noch keine Chars gespeichert.\nJeder Char erscheint hier, sobald er sich einmal mit dieser CBAS-Version ein- und ausgeloggt hat.")
    self.ticker = 0
    p:SetScript("OnUpdate", function(_, el)
        self.ticker = self.ticker + el
        if self.ticker > 30 then self.ticker = 0; self:Refresh() end
    end)
end

function UI:MakeRow(i)
    local T = ns.T
    local p = self.panel
    do
        local r = T.Card(p)
        r:SetPoint("TOPLEFT", 16, -98 - (i - 1) * (ROW_H + 4))
        r:SetSize(self.W or 828, ROW_H)
        r.stripe = r:CreateTexture(nil, "ARTWORK")
        r.stripe:SetTexture(T.WHITE)
        r.stripe:SetPoint("TOPLEFT", 0, 0)
        r.stripe:SetPoint("BOTTOMLEFT", 0, 0)
        r.stripe:SetWidth(3)
        r.name = FS(r, "GameFontHighlight")
        r.name:SetPoint("TOPLEFT", 14, -8)
        r.name:SetWidth(200)
        r.name:SetJustifyH("LEFT")
        r.name:SetWordWrap(false)
        r.sub = FS(r, "GameFontDisableSmall")
        r.sub:SetPoint("TOPLEFT", 14, -26)
        r.sub:SetWidth(200)
        r.sub:SetJustifyH("LEFT")
        r.sub:SetWordWrap(false)
        -- XP-Balken: Stufe (lila), Erholung (blau), Marke 100 %
        local bx = 230
        r.bar = r:CreateTexture(nil, "BACKGROUND", nil, 1)
        r.bar:SetTexture(T.WHITE)
        r.bar:SetVertexColor(1, 1, 1, 0.06)
        r.bar:SetPoint("TOPLEFT", bx, -10)
        r.bar:SetSize(BAR_W, 10)
        r.rest = r:CreateTexture(nil, "ARTWORK", nil, 1)
        r.rest:SetTexture(T.WHITE)
        r.rest:SetVertexColor(0.25, 0.55, 1.0, 0.85)
        r.rest:SetPoint("TOPLEFT", bx, -10)
        r.rest:SetHeight(10)
        r.xp = r:CreateTexture(nil, "ARTWORK", nil, 2)
        r.xp:SetTexture(T.WHITE)
        r.xp:SetVertexColor(0.60, 0.30, 0.85, 0.95)
        r.xp:SetPoint("TOPLEFT", bx, -10)
        r.xp:SetHeight(10)
        r.mark = r:CreateTexture(nil, "OVERLAY")
        r.mark:SetTexture(T.WHITE)
        r.mark:SetVertexColor(1, 1, 1, 0.5)
        r.mark:SetSize(1, 14)
        r.mark:SetPoint("TOPLEFT", bx + BAR_W / 1.5, -8)
        r.barTxt = FS(r, "GameFontDisableSmall")
        r.barTxt:SetPoint("TOPLEFT", bx, -26)
        r.barTxt:SetWidth(BAR_W)
        r.barTxt:SetJustifyH("LEFT")
        r.pct = FS(r, "GameFontHighlightLarge")
        r.pct:SetPoint("TOPRIGHT", -170, -7)
        r.pct:SetJustifyH("RIGHT")
        r.pct:SetWidth(90)
        r.pctSub = FS(r, "GameFontDisableSmall")
        r.pctSub:SetPoint("TOPRIGHT", -170, -27)
        r.pctSub:SetJustifyH("RIGHT")
        r.pctSub:SetWidth(120)
        r.where = FS(r, "GameFontHighlightSmall")
        r.where:SetPoint("TOPRIGHT", -36, -9)
        r.where:SetJustifyH("RIGHT")
        r.where:SetWidth(130)
        r.where:SetWordWrap(false)
        r.seen = FS(r, "GameFontDisableSmall")
        r.seen:SetPoint("TOPRIGHT", -36, -27)
        r.seen:SetJustifyH("RIGHT")
        r.seen:SetWidth(130)
        r.del = T.Button(r, "x", 20, 20, "quiet")
        r.del:SetPoint("RIGHT", -8, 0)
        T.Tip(r.del, "Ausblenden / einblenden", "Bankchar: aus der Liste nehmen (bleibt ausgeblendet, auch nach dem Einloggen). In der Liste der Ausgeblendeten: wieder einblenden.")
        r.del:SetScript("OnClick", function()
            if not r.key then return end
            if UI.showHidden then RC.Unhide(r.key) else RC.Hide(r.key) end
        end)
        r:Hide()
        self.rows[i] = r
        if self.W then self:SizeRow(r) end
    end
end

-- Breite einer Zeile setzen: Balken bekommt den zusaetzlichen Platz
function UI:SizeRow(r)
    local bw = self.barW or BAR_W
    r:SetWidth(self.W or 828)
    r.bar:SetWidth(bw)
    r.barTxt:SetWidth(bw)
    r.mark:ClearAllPoints()
    r.mark:SetPoint("TOPLEFT", 230 + bw / 1.5, -8)
end

-- Groesse (seit 2.38.0)
function UI:Layout(w, h)
    if not self.panel then return end
    self.W = math.max(828, (w or 860) - 32)
    self.barW = BAR_W + (self.W - 828)
    self.hero:SetWidth(self.W)
    self.nRows = math.max(ROWS - 1, math.floor(((h or 545) - 98 - 48) / (ROW_H + 4)))
    for i = #self.rows + 1, self.nRows do self:MakeRow(i) end
    for _, r in ipairs(self.rows) do self:SizeRow(r) end
    self:Refresh()
end

function UI:Refresh()
    if not self.panel then return end
    pcall(RC.Save)
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local list = RC.Visible(UI.showHidden)
    local nHidden = #RC.HiddenNames()
    -- ausgeblendete Namen ohne gespeicherten Char trotzdem zeigen (zum Wieder-Einblenden)
    if UI.showHidden then
        local have = {}
        for _, e in ipairs(list) do have[e.key:lower()] = true; have[(e.key:lower():match("^([^%-]+)")) or ""] = true end
        for _, k in ipairs(RC.HiddenNames()) do
            if not have[k] then list[#list + 1] = { key = k, c = { level = "?", xpMax = 0 }, p = { rested = 0, pct = 0 }, ghost = true } end
        end
    end
    local full = 0
    for _, e in ipairs(list) do if e.p.full and RC.HasData(e.c) then full = full + 1 end end
    if UI.showHidden then
        self.sum:SetText(Hx.warn .. #list .. " ausgeblendet|r" .. Hx.dim .. "  ·  + = wieder einblenden|r")
    else
        self.sum:SetText(#list .. (#list == 1 and " Char am Leveln" or " Chars am Leveln") .. Hx.dim .. "  ·  |r"
            .. (full > 0 and (Hx.ok .. full .. " voll erholt|r") or (Hx.dim .. "keiner voll erholt|r"))
            .. Hx.dim .. "  ·  Stufe 60 und Bankchars ausgeblendet|r")
    end
    self.hidBtn:SetText(UI.showHidden and "Zurück zur Liste" or ("Ausgeblendete (" .. nHidden .. ")"))
    ns.T.SetActive(self.hidBtn, UI.showHidden and true or false)
    self.empty:SetText(UI.showHidden and "Keine ausgeblendeten Chars." or "Keine Chars am Leveln.\nChars auf Stufe 60 und Bankchars erscheinen hier nicht. Jeder andere Char kommt dazu, sobald er sich einmal eingeloggt hat.")
    self.empty:SetShown(#list == 0)
    local me = RC.Key()
    local BAR_W = self.barW or BAR_W
    local nRows = self.nRows or ROWS
    for i, r in ipairs(self.rows) do
        local e = i <= nRows and list[i] or nil
        if not e then
            r:Hide(); r.key = nil
        else
            local c, p = e.c, e.p
            r.key = e.key
            local cc = c.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
            local col = cc and { cc.r or 1, cc.g or 1, cc.b or 1 } or C.text
            r.stripe:SetVertexColor(col[1], col[2], col[3], 0.9)
            local nm = (cc and cc.colorStr and ("|c" .. cc.colorStr) or "") .. e.key .. "|r"
            r.name:SetText(nm .. (e.key == me and (Hx.accent .. "  · du|r") or ""))
            r.sub:SetText("Stufe " .. (c.level or "?") .. ((c.server and c.server ~= "") and (Hx.dim .. " · " .. c.server .. "|r") or ""))
            local w = (c.xpMax or 0) > 0 and math.min(1, (c.xp or 0) / c.xpMax) or 0
            if e.ghost then
                r.xp:Hide(); r.rest:Hide(); r.mark:Hide()
                r.barTxt:SetText(Hx.dim .. "Noch nie mit CBAS eingeloggt|r")
                r.pct:SetText(Hx.dim .. "–|r")
                r.pctSub:SetText("")
            elseif c.max then
                r.xp:SetWidth(0.01); r.xp:Hide()
                r.rest:Hide(); r.mark:Hide()
                r.barTxt:SetText(Hx.dim .. "Höchststufe – kein XP mehr|r")
                r.pct:SetText(Hx.dim .. "–|r")
                r.pctSub:SetText("")
            elseif not RC.HasData(c) then
                -- Altdaten bis 2.50.0 (beim Ausloggen mit 0 ueberschrieben) oder noch nie richtig gespeichert
                r.xp:Hide(); r.rest:Hide(); r.mark:Hide()
                r.barTxt:SetText(Hx.warn .. "Noch keine XP-Daten – Char einmal einloggen|r")
                r.pct:SetText(Hx.dim .. "?|r")
                r.pctSub:SetText(Hx.dim .. "unbekannt|r")
            else
                r.xp:Show(); r.mark:Show()
                r.xp:SetWidth(math.max(0.01, w * BAR_W / 1.5))
                -- Erholung beginnt hinter der aktuellen XP, Balken = 1,5 Stufen
                local rw = math.min(BAR_W, (c.xp or 0) / math.max(1, c.xpMax) * BAR_W / 1.5 + p.rested / math.max(1, c.xpMax) * BAR_W / 1.5)
                r.rest:SetShown(p.rested > 0)
                r.rest:SetWidth(math.max(0.01, rw))
                r.barTxt:SetText(string.format("%d %% der Stufe", math.floor(w * 100 + 0.5)) .. Hx.dim .. "  ·  Erholung " .. math.floor(p.rested + 0.5) .. " XP|r")
                local pc = math.floor(p.pct + 0.5)
                local pcol = p.full and Hx.ok or (pc >= 100 and Hx.text or (pc >= 50 and Hx.warn or Hx.dim))
                r.pct:SetText(pcol .. pc .. " %|r")
                r.pctSub:SetText(p.full and (Hx.ok .. "voll|r") or ("voll in " .. RC.Dur(p.untilFull)))
            end
            r.where:SetText(not RC.HasData(c) and (Hx.dim .. "–|r") or c.resting and (Hx.ok .. "Gasthaus/Stadt|r") or (Hx.warn .. "draußen|r"))
            r.seen:SetText(e.ghost and "" or e.key == me and "jetzt eingeloggt" or ("aus " .. RC.Ago(c.t)))
            r.del:SetText(UI.showHidden and "+" or "x")
            T.Tip(r, e.key, (c.zone and ("Zuletzt in " .. c.zone .. ". ") or "")
                .. (c.resting and "Stand ausgeruht – volle Geschwindigkeit." or "Stand draußen – Erholung nur ein Viertel so schnell. Nächstes Mal im Gasthaus ausloggen."))
            r:Show()
        end
    end
    self.more:SetText(#list > nRows and ("+ " .. (#list - nRows) .. " weitere – Fenster höher ziehen zeigt mehr") or "")
end

ns.Suite:RegisterModule({
    id = "chars",
    name = "Erholtbonus",
    parent = "home",
    desc = "Erholungsbonus deiner Twinks (ohne Stufe 60 und Bankchars) – hochgerechnet seit dem Ausloggen",
    create = function(p) UI:Create(p) end,
    onShow = function() UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})

-- Speichern: beim Ausloggen und bei Aenderungen (gedrosselt)
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGOUT", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "PLAYER_UPDATE_RESTING", "PLAYER_XP_UPDATE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local saveQueued = false
ns.TimeFrame(ev, "Chars")
ev:SetScript("OnEvent", function(_, event) if ns.Off(event) then return end
    if event == "PLAYER_LOGOUT" then pcall(RC.Save, true); return end
    -- ausgeruht an/aus (Gasthaus, Stadt, Schlafsack): sofort speichern, sonst fehlt der Stand bei schnellem Ausloggen
    if event == "PLAYER_UPDATE_RESTING" then pcall(RC.Save); return end
    if saveQueued then return end
    saveQueued = true
    ns.After("Chars", 3, function() saveQueued = false; pcall(RC.Save) end)
end)
