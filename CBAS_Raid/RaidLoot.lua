-- CBAS Raid › Beute-Verteilung (2.81.0). Spielerwunsch: "Kriegen die Leute Loot? Ich will in einer Grafik sehen,
-- wer wie viel kriegt – ich hab das Gefuehl, manche kriegen alles. Auch in Gruppendungeons."
--
-- Daten:
--   * Raids: wie bisher CBASDB.raid.raids[].loot (ab "selten"); dazu jetzt .members (wer war dabei, auch ohne Beute).
--   * Dungeons (neu): CBASDB.raid.dungeons = { {t, last, zone, kind="dungeon", members{key={name,class}}, loot{...}} }
--     – ab "ungewoehnlich" (gruen), neuer Lauf bei anderem Dungeon oder nach 60 Min. Pause, max. 80 Laeufe.
--   * Einmalig uebernommen: fruehere Dungeon-Laeufe aus der Geierwacht (gewonnene Wuerfe + Teilnehmer).
-- Grafik: je Spieler ein Balken, nach Qualitaet eingefaerbt, mit Linie "fairer Anteil" (Beute / Teilnehmer).
-- Filter: Zeitraum (Lauf / heute / 7 Tage / alles), Raids/Dungeons, Mindestqualitaet, nur Ausruestung.
-- Nur lesen, nichts in den Chat.
local ADDON = ...
local ns = _G.CBAS
local S = ns.S
local R = ns.Raid
if not R then return end
local L = {}
R.Loot = L

local function pk(ok, ...) if ok then return ... end end
local function P(f, ...) if f then return pk(pcall(f, ...)) end end
local function N(v) v = S(v); return type(v) == "number" and v or nil end

L.MAX_RUNS, L.MAX_ITEMS, L.IDLE = 80, 150, 3600
R.DEFAULTS.lootScope = "run"
R.DEFAULTS.lootRaids = true
R.DEFAULTS.lootDungeons = true
R.DEFAULTS.lootMinQ = 2
R.DEFAULTS.lootGear = true

function L.db()
    local d = R.db()
    d.dungeons = d.dungeons or {}
    return d
end

---------------------------------------------------------------------------
-- Wo bin ich? Dungeon = Instanz "party"
---------------------------------------------------------------------------
function L.InDungeon()
    local _, typ = P(IsInInstance)
    return S(typ) == "party"
end

-- Teilnehmer in einen Lauf schreiben
function L.AddMembers(run)
    if not run then return end
    run.members = run.members or {}
    for key, m in pairs(R.Roster()) do
        local e = run.members[key] or {}
        e.name, e.class = m.name, m.class or e.class
        run.members[key] = e
    end
end

-- aktueller Dungeon-Lauf (create = anlegen, wenn noetig)
function L.CurRun(create)
    local d = L.db()
    local r = d.dungeons[#d.dungeons]
    if not L.InDungeon() then return nil end
    local zone = R.Place()
    if r and r.zone == zone and time() - (r.last or r.t) < L.IDLE then
        r.last = time()
        return r
    end
    if not create then return nil end
    r = { t = time(), last = time(), zone = zone, kind = "dungeon", members = {}, loot = {} }
    d.dungeons[#d.dungeons + 1] = r
    while #d.dungeons > L.MAX_RUNS do table.remove(d.dungeons, 1) end
    return r
end

-- Beutezeile im Dungeon
function L.OnLoot(msg)
    if not L.InDungeon() then return nil end
    local who, link, id, q = R.ParseLoot(msg)
    if not who or (q or 0) < 2 then return nil end
    local run = L.CurRun(true)
    L.AddMembers(run)
    local key = R.Key(who)
    local e = { t = time(), id = id, link = link, key = key, name = S(who), q = q }
    run.loot[#run.loot + 1] = e
    while #run.loot > L.MAX_ITEMS do table.remove(run.loot, 1) end
    if run.members[key] == nil then run.members[key] = { name = S(who) } end
    return e
end

---------------------------------------------------------------------------
-- Einmalig: fruehere Dungeon-Laeufe aus der Geierwacht uebernehmen
---------------------------------------------------------------------------
function L.SeedFromGeier()
    local d = L.db()
    if d.lootSeeded then return 0 end
    local gw = ns.db and ns.db.loot
    if type(gw) ~= "table" or type(gw.runs) ~= "table" or type(gw.history) ~= "table" then return 0 end
    local byRun = {}
    for _, h in ipairs(gw.history) do
        if h.won and h.run and h.link then
            byRun[h.run] = byRun[h.run] or {}
            table.insert(byRun[h.run], h)
        end
    end
    local n = 0
    for _, r in ipairs(gw.runs) do
        if r.instance and r.itype == "party" and byRun[r.id] then
            local run = { t = r.start or r.last or time(), last = r.stop or r.last, zone = r.zone, kind = "dungeon",
                members = {}, loot = {}, gw = r.id }
            for full, cls in pairs(r.members or {}) do
                local k = R.Key(full)
                if k then run.members[k] = { name = full, class = type(cls) == "string" and cls or nil } end
            end
            for _, h in ipairs(byRun[r.id]) do
                local id = tonumber(h.link:match("|Hitem:(%d+)"))
                local k = R.Key(h.player)
                if id and k then
                    table.insert(run.loot, 1, { t = h.t, id = id, link = h.link, key = k, name = h.player, q = R.Quality(h.link, id) })
                    run.members[k] = run.members[k] or { name = h.player, class = h.class }
                end
            end
            if #run.loot > 0 then
                table.insert(d.dungeons, run)
                n = n + 1
            end
        end
    end
    table.sort(d.dungeons, function(a, b) return (a.t or 0) < (b.t or 0) end)
    while #d.dungeons > L.MAX_RUNS do table.remove(d.dungeons, 1) end
    d.lootSeeded = true
    return n
end

---------------------------------------------------------------------------
-- Auswertung
---------------------------------------------------------------------------
local GEAR = { [2] = true, [4] = true }
L.gearCache = {}
function L.IsGear(id)
    local c = L.gearCache[id]
    if c ~= nil then return c end
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local _, _, _, loc, _, cls = P(f, id)
    cls, loc = N(cls), S(loc)
    if cls == nil then return true end                -- unbekannt: lieber zaehlen
    c = GEAR[cls] == true or (type(loc) == "string" and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP_IGNORE" and loc ~= "INVTYPE_NON_EQUIP")
    L.gearCache[id] = c
    return c
end

-- Raid-Abende ohne members: Teilnehmer aus Consumables, Wuerfen und Beute ableiten
local function RaidMembers(r)
    local m = {}
    for k, v in pairs(r.members or {}) do m[k] = { name = v.name, class = v.class } end
    for k, c in pairs(r.cons or {}) do m[k] = m[k] or { name = c.name, class = c.class } end
    for _, s in ipairs(r.sess or {}) do
        for _, x in ipairs(s.rolls or {}) do if x.key then m[x.key] = m[x.key] or { name = x.name or x.key } end end
    end
    for _, e in ipairs(r.loot or {}) do if e.key then m[e.key] = m[e.key] or { name = e.name or e.key } end end
    return m
end

-- alle Laeufe (Raid-Abende + Dungeons), neueste zuerst: { run, kind, t, zone }
function L.Runs(opt)
    opt = opt or {}
    local d = L.db()
    local out = {}
    if opt.raids ~= false then
        for _, r in ipairs(d.raids or {}) do
            if #(r.loot or {}) > 0 or r.members then out[#out + 1] = { run = r, kind = "raid", t = r.t, zone = r.zone or "Raid" } end
        end
    end
    if opt.dungeons ~= false then
        for _, r in ipairs(d.dungeons or {}) do
            if #(r.loot or {}) > 0 then out[#out + 1] = { run = r, kind = "dungeon", t = r.t, zone = r.zone or "Dungeon" } end
        end
    end
    table.sort(out, function(a, b) return (a.t or 0) > (b.t or 0) end)
    return out
end

-- Auswertung: { players = { {key, name, class, n, q = {[2]=..}, items = {...}} }, total, runs, fair, max }
-- opt: scope ("run"/"today"/"week"/"all"), runIndex, raids, dungeons, minQ, gear
function L.Collect(opt)
    opt = opt or {}
    local runs = L.Runs(opt)
    local pick = {}
    local now = time()
    if opt.scope == "run" or not opt.scope then
        local r = runs[opt.runIndex or 1]
        if r then pick[1] = r end
    else
        local since = 0
        if opt.scope == "today" then
            local t = date("*t", now); t.hour, t.min, t.sec = 0, 0, 0
            since = time(t) - 6 * 3600            -- Abende nach Mitternacht zaehlen zum Vortag mit
        elseif opt.scope == "week" then since = now - 7 * 86400 end
        for _, r in ipairs(runs) do if (r.t or 0) >= since then pick[#pick + 1] = r end end
    end
    local players, list = {}, {}
    local total = 0
    local function P_(key, name, class)
        local p = players[key]
        if not p then
            p = { key = key, name = name or key, class = class, n = 0, runs = 0, q = {}, items = {} }
            players[key] = p
            list[#list + 1] = p
        end
        if class and not p.class then p.class = class end
        if name and (not p.name or p.name == key) then p.name = name end
        return p
    end
    for _, x in ipairs(pick) do
        local r = x.run
        local mem = x.kind == "raid" and RaidMembers(r) or (r.members or {})
        for k, m in pairs(mem) do local p = P_(k, m.name, m.class); p.runs = p.runs + 1 end
        for _, e in ipairs(r.loot or {}) do
            local q = e.q or R.Quality(e.link, e.id)
            if e.key and q >= (opt.minQ or 2) and (not opt.gear or L.IsGear(e.id)) then
                local p = P_(e.key, e.name)
                p.n = p.n + 1
                p.q[q] = (p.q[q] or 0) + 1
                p.items[#p.items + 1] = { link = e.link, id = e.id, t = e.t, zone = x.zone }
                total = total + 1
            end
        end
    end
    table.sort(list, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return (a.name or "") < (b.name or "")
    end)
    local max = list[1] and list[1].n or 0
    return { players = list, total = total, runs = pick, fair = #list > 0 and total / #list or 0, max = max, allRuns = runs }
end

-- Kurzfazit fuer die Kopfzeile
function L.Summary(res)
    if res.total == 0 then return "Keine Beute im gewählten Zeitraum." end
    local top = res.players[1]
    local share = math.floor(top.n / res.total * 100 + 0.5)
    local s = string.format("%d Gegenstände an %d Spieler · fairer Anteil %s je Spieler", res.total, #res.players, (string.format("%.1f", res.fair):gsub("%.", ",")))
    s = s .. string.format(" · am meisten: %s (%d = %d %%)", (top.name or "?"):match("^(%S+)") or top.name, top.n, share)
    local zero = 0
    for _, p in ipairs(res.players) do if p.n == 0 then zero = zero + 1 end end
    if zero > 0 then s = s .. " · " .. zero .. " ohne Beute" end
    return s
end

---------------------------------------------------------------------------
-- Ansicht "Beute"
---------------------------------------------------------------------------
local LV = {}
L.UI = LV
local QCOL = { [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 } }
local ROWS = 40
local function FS(p, font, col)
    local f = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if col then f:SetTextColor(col[1], col[2], col[3]) end
    f:SetJustifyH("LEFT"); f:SetJustifyV("TOP")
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
LV.SCOPES = { { "run", "Lauf" }, { "today", "Heute" }, { "week", "7 Tage" }, { "all", "Alles" } }
LV.QUAL = { { 2, "ab Grün" }, { 3, "ab Blau" }, { 4, "Episch" } }

function LV:Opt()
    local set = R.db().set
    return { scope = set.lootScope, runIndex = self.runIndex or 1, raids = set.lootRaids, dungeons = set.lootDungeons,
        minQ = set.lootMinQ, gear = set.lootGear }
end

function LV:Create(p)
    local T = ns.T
    self.panel = p
    self.runIndex = 1
    self.offset = 0
    local top = Card(p, "Beute-Verteilung")
    self.top = top
    top.scope = {}
    for i, s in ipairs(LV.SCOPES) do
        local c = T.Chip(top, s[2])
        c.key = s[1]
        c:SetScript("OnClick", function(b) R.db().set.lootScope = b.key; LV.runIndex = 1; LV.offset = 0; LV:Refresh() end)
        top.scope[i] = c
    end
    top.qual = {}
    for i, q in ipairs(LV.QUAL) do
        local c = T.Chip(top, q[2])
        c.key = q[1]
        c:SetScript("OnClick", function(b) R.db().set.lootMinQ = b.key; LV:Refresh() end)
        top.qual[i] = c
    end
    top.raids = T.Chip(top, "Raids")
    top.raids:SetScript("OnClick", function(b) R.db().set.lootRaids = b:GetChecked() and true or false; LV.runIndex = 1; LV:Refresh() end)
    top.dung = T.Chip(top, "Dungeons")
    top.dung:SetScript("OnClick", function(b) R.db().set.lootDungeons = b:GetChecked() and true or false; LV.runIndex = 1; LV:Refresh() end)
    top.gear = T.Chip(top, "Nur Ausrüstung")
    top.gear:SetScript("OnClick", function(b) R.db().set.lootGear = b:GetChecked() and true or false; LV:Refresh() end)
    top.prev = T.Button(top, "<", 22, 18, "quiet")
    top.next = T.Button(top, ">", 22, 18, "quiet")
    top.prev:SetScript("OnClick", function() LV.runIndex = (LV.runIndex or 1) + 1; LV.offset = 0; LV:Refresh() end)
    top.next:SetScript("OnClick", function() LV.runIndex = math.max(1, (LV.runIndex or 1) - 1); LV.offset = 0; LV:Refresh() end)
    top.run = FS(top, "GameFontHighlight")
    top.sum = FS(top, "GameFontHighlightSmall", T.C.dim)

    local ch = Card(p, "Wer hat wie viel bekommen")
    self.chart = ch
    ch:EnableMouseWheel(true)
    ch:SetScript("OnMouseWheel", function(_, delta)
        LV.offset = math.max(0, math.min((LV.maxOffset or 0), (LV.offset or 0) - delta * 3))
        LV:Refresh()
    end)
    ch.fair = ch:CreateTexture(nil, "OVERLAY")
    ch.fair:SetColorTexture(1, 1, 1, 0.55)
    ch.fair:SetWidth(1)
    ch.fairTxt = FS(ch, "GameFontHighlightSmall", T.C.dim)
    ch.legend = FS(ch, "GameFontHighlightSmall", T.C.dim)
    ch.empty = FS(ch, "GameFontHighlight", T.C.dim)
    ch.rows = {}
    for i = 1, ROWS do
        local r = CreateFrame("Frame", nil, ch)
        r:EnableMouse(true)
        r.name = FS(r, "GameFontHighlightSmall")
        r.name:SetWordWrap(false)
        r.bg = r:CreateTexture(nil, "BACKGROUND")
        r.bg:SetColorTexture(1, 1, 1, 0.04)
        r.seg = {}
        for q = 2, 5 do
            local t = r:CreateTexture(nil, "ARTWORK")
            t:SetColorTexture(QCOL[q][1], QCOL[q][2], QCOL[q][3], 0.85)
            r.seg[q] = t
        end
        r.cnt = FS(r, "GameFontHighlightSmall")
        r:SetScript("OnEnter", function(b) LV:RowTip(b) end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        ch.rows[i] = r
    end
    self:Layout(p:GetWidth(), p:GetHeight())
end

function LV:RowTip(b)
    local p = b.p
    if not p then return end
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:AddLine(R.ClassColor and R.ClassColor(p.class, p.name) or p.name)
    GameTooltip:AddLine(string.format("%d Gegenstände · %d Lauf/Läufe dabei", p.n, p.runs), 0.8, 0.8, 0.8)
    for i = #p.items, math.max(1, #p.items - 14), -1 do
        local it = p.items[i]
        GameTooltip:AddDoubleLine(it.link or ("#" .. it.id), (it.zone or "") .. " " .. date("%d.%m.", it.t or 0), 1, 1, 1, 0.6, 0.6, 0.6)
    end
    if #p.items > 15 then GameTooltip:AddLine("… und " .. (#p.items - 15) .. " weitere", 0.6, 0.6, 0.6) end
    GameTooltip:Show()
end

function LV:Layout(w, h)
    if not self.panel then return end
    if not w or w < 300 then w = 860 end
    if not h or h < 300 then h = 545 end
    self.w, self.h = w, h
    local pad, y = 12, -30
    local inner = w - 2 * pad
    local top = self.top
    top:ClearAllPoints(); top:SetPoint("TOPLEFT", pad, y); top:SetSize(inner, 104)
    local x = 12
    for _, c in ipairs(top.scope) do c:ClearAllPoints(); c:SetPoint("TOPLEFT", x, -26); x = x + c:GetWidth() + 4 end
    x = x + 14
    top.raids:ClearAllPoints(); top.raids:SetPoint("TOPLEFT", x, -26); x = x + top.raids:GetWidth() + 4
    top.dung:ClearAllPoints(); top.dung:SetPoint("TOPLEFT", x, -26); x = x + top.dung:GetWidth() + 14
    for _, c in ipairs(top.qual) do c:ClearAllPoints(); c:SetPoint("TOPLEFT", x, -26); x = x + c:GetWidth() + 4 end
    x = x + 10
    top.gear:ClearAllPoints(); top.gear:SetPoint("TOPLEFT", x, -26)
    top.prev:ClearAllPoints(); top.prev:SetPoint("TOPLEFT", 12, -56)
    top.run:ClearAllPoints(); top.run:SetPoint("LEFT", top.prev, "RIGHT", 8, 0); top.run:SetWidth(inner - 100)
    top.next:ClearAllPoints(); top.next:SetPoint("TOPRIGHT", -12, -56)
    top.sum:ClearAllPoints(); top.sum:SetPoint("TOPLEFT", 12, -80); top.sum:SetWidth(inner - 24)
    y = y - 112
    local ch = self.chart
    local chH = h + y - 8
    ch:ClearAllPoints(); ch:SetPoint("TOPLEFT", pad, y); ch:SetSize(inner, chH)
    self.rowH = 16
    self.visible = math.max(4, math.min(ROWS, math.floor((chH - 58) / self.rowH)))
    self.nameW = 150
    self.barX = 12 + self.nameW + 8
    self.barW = inner - self.barX - 70
    for i, r in ipairs(ch.rows) do
        local ry = -30 - (i - 1) * self.rowH
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, ry); r:SetSize(inner, self.rowH)
        r.name:ClearAllPoints(); r.name:SetPoint("LEFT", 12, 0); r.name:SetWidth(self.nameW)
        r.bg:ClearAllPoints(); r.bg:SetPoint("LEFT", self.barX, 0); r.bg:SetSize(self.barW, self.rowH - 4)
        r.cnt:ClearAllPoints(); r.cnt:SetPoint("LEFT", self.barX + self.barW + 8, 0)
    end
    ch.legend:ClearAllPoints(); ch.legend:SetPoint("BOTTOMLEFT", 12, 8); ch.legend:SetWidth(inner - 24)
    ch.empty:ClearAllPoints(); ch.empty:SetPoint("TOPLEFT", 12, -34); ch.empty:SetWidth(inner - 24)
    self:Refresh()
end

function LV:Refresh()
    if not self.panel or not self.panel:IsVisible() then return end
    local Hx = ns.T.HEX
    local set = R.db().set
    local opt = self:Opt()
    local res = L.Collect(opt)
    self.res = res
    local top = self.top
    for _, c in ipairs(top.scope) do c:SetChecked(c.key == (set.lootScope or "run")) end
    for _, c in ipairs(top.qual) do c:SetChecked(c.key == (set.lootMinQ or 2)) end
    top.raids:SetChecked(set.lootRaids ~= false)
    top.dung:SetChecked(set.lootDungeons ~= false)
    top.gear:SetChecked(set.lootGear and true or false)
    -- Lauf-Zeile
    local isRun = (set.lootScope or "run") == "run"
    local nRuns = #res.allRuns
    if isRun then
        self.runIndex = math.min(self.runIndex or 1, math.max(1, nRuns))
        local x = res.runs[1]
        top.run:SetText(x and ((x.kind == "raid" and "Raid: " or "Dungeon: ") .. (x.zone or "?") .. Hx.dim .. "  ·  " .. date("%d.%m. %H:%M", x.t or 0)
            .. "  ·  " .. (self.runIndex or 1) .. "/" .. nRuns .. "|r") or (Hx.dim .. "Noch kein Lauf mit Beute gespeichert.|r"))
        top.prev:SetEnabled((self.runIndex or 1) < nRuns)
        top.next:SetEnabled((self.runIndex or 1) > 1)
    else
        local names = { today = "Heute", week = "Letzte 7 Tage", all = "Alle gespeicherten Läufe" }
        top.run:SetText((names[set.lootScope] or "") .. Hx.dim .. "  ·  " .. #res.runs .. " Läufe|r")
    end
    top.prev:SetShown(isRun); top.next:SetShown(isRun)
    top.sum:SetText(L.Summary(res))
    -- Balken
    local ch = self.chart
    local list = res.players
    self.maxOffset = math.max(0, #list - self.visible)
    self.offset = math.min(self.offset or 0, self.maxOffset)
    local scaleMax = math.max(res.max, math.ceil(res.fair), 1)
    for i, r in ipairs(ch.rows) do
        local p = (i <= self.visible) and list[i + self.offset] or nil
        r.p = p
        if p then
            local me = R.Same(p.key, R.Key(R.UnitFull("player")))
            local nm = R.ClassColor and R.ClassColor(p.class, p.name) or p.name
            r.name:SetText((me and "» " or "") .. nm)
            local x = self.barX
            for q = 2, 5 do
                local n = p.q[q] or 0
                local seg = r.seg[q]
                if n > 0 then
                    local wq = math.max(1, math.floor(self.barW * n / scaleMax + 0.5))
                    seg:ClearAllPoints(); seg:SetPoint("LEFT", r, "LEFT", x, 0); seg:SetSize(wq, self.rowH - 4); seg:Show()
                    x = x + wq
                else seg:Hide() end
            end
            local share = res.total > 0 and math.floor(p.n / res.total * 100 + 0.5) or 0
            local col = (res.fair > 0 and p.n >= 2 * res.fair and p.n >= 3) and Hx.bad or ((p.n == 0) and Hx.dim or "")
            r.cnt:SetText(col .. p.n .. (res.total > 0 and (" · " .. share .. " %") or "") .. (col ~= "" and "|r" or ""))
            r:Show()
        else
            r:Hide()
        end
    end
    -- faire Linie
    if res.total > 0 and #list > 0 then
        local fx = self.barX + self.barW * res.fair / scaleMax
        local shown = math.min(#list, self.visible)
        ch.fair:ClearAllPoints()
        ch.fair:SetPoint("TOPLEFT", ch, "TOPLEFT", fx, -28)
        ch.fair:SetHeight(shown * self.rowH + 2)
        ch.fair:Show()
        ch.fairTxt:ClearAllPoints(); ch.fairTxt:SetPoint("BOTTOMLEFT", ch, "TOPLEFT", fx + 3, -28)
        ch.fairTxt:SetText("fair: " .. (string.format("%.1f", res.fair):gsub("%.", ",")))
        ch.fairTxt:Show()
        ch.empty:Hide()
    else
        ch.fair:Hide(); ch.fairTxt:Hide()
        ch.empty:SetText(#list > 0 and "Keine Beute mit diesem Filter – andere Qualität, „Nur Ausrüstung“ aus oder anderen Zeitraum wählen."
            or "Noch nichts gespeichert. CBAS schreibt ab jetzt Beute in Raids (ab Blau) und Dungeons (ab Grün) mit.")
        ch.empty:Show()
    end
    local more = self.maxOffset > 0 and ("  ·  Mausrad: " .. (self.offset + 1) .. "–" .. math.min(#list, self.offset + self.visible) .. " von " .. #list) or ""
    ch.legend:SetText("|cff1eff00■|r Grün  |cff0070dd■|r Blau  |cffa335ee■|r Episch  |cffff8000■|r Legendär  ·  weiße Linie = fairer Anteil · rot = mehr als doppelt so viel"
        .. more .. "  ·  Maus auf einen Namen: alle Gegenstände")
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ns.TimeFrame(ev, "Raid-Beute")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, a1)
    if ns.Off(event) then return end
    if event == "PLAYER_LOGIN" then
        for _, e in ipairs({ "CHAT_MSG_LOOT", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
        ns.After("Raid", 3, function() pcall(L.SeedFromGeier) end)
        return
    end
    if ns.InBG and ns.InBG() then return end
    if event == "CHAT_MSG_LOOT" then
        if a1 ~= nil and S(a1) == nil then return end
        pcall(L.OnLoot, a1)
    elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
        -- Teilnehmer merken (auch wer nichts bekommt)
        if L.InDungeon() then pcall(L.AddMembers, L.CurRun(true))
        elseif (IsInRaid and S(IsInRaid())) or R.InRaidInstance() then
            local r = R.Cur(true)
            if r then pcall(L.AddMembers, r) end
        end
    end
    if LV.panel and LV.panel:IsVisible() then pcall(LV.Refresh, LV) end
end)

ns.Suite:RegisterModule({
    id = "raidloot", parent = "raid", name = "Beute-Verteilung",
    desc = "Wer bekommt wie viel Beute – Raids und Dungeons als Balkengrafik",
    create = function(p) LV:Create(p) end,
    onShow = function() LV:Refresh() end,
    onResize = function(p, w, h) LV:Layout(w, h) end,
})
