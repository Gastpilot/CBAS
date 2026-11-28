-- CBAS - Warri: Dashboard (Hauptreiter)
-- Oben: Charakter-Streifen (Spec, Rolle jetzt, Pre-BiS-Fortschritt als 17 Felder).
-- Links: Tank-Karte (Verteidigungs-Balken, Kampftafel, drei Kennzahlen),
--        drei Upgrade-Kacheln, "Wohin?" = Fundorte nach Gewinn.
-- Rechts: Ausruestungs-Puppe (Symbole mit Rang-Rahmen) und die Fury-Karte.
local ADDON, ns = ...
local TK = ns.Tank
local S = ns.S
local D = {}
TK.Dash = D
local unpack = unpack or table.unpack

local GOLD = { 0.90, 0.80, 0.50 }
function TK.RankColor(rank)
    local C = ns.T.C
    if not rank or rank < 0 then return { 0.25, 0.26, 0.30 } end
    if rank >= 5 then return GOLD end
    if rank >= 4 then return C.ok end
    if rank >= 3 then return { 0.35, 0.60, 1.00 } end
    if rank >= 2 then return C.dim end
    return C.warn
end
function TK.RankText(rank)
    if not rank or rank < 0 then return "leer" end
    if rank == 0 then return "nicht gelistet" end
    return TK.RANK[rank] or "?"
end

-- Ausrichtungs-Schalter (Ueberleben | Ausgewogen | Bedrohung), gemeinsam fuer Dashboard und Ausruestung
local focusSets = {}
function TK.FocusButtons(parent, x, y, w)
    local T = ns.T
    local set = {}
    w = w or 76
    for i, key in ipairs(TK.FOCUS_ORDER) do
        local b = T.Button(parent, TK.FOCUS[key].name, w, 20, "normal")
        b:SetPoint("TOPLEFT", x + (i - 1) * (w + 4), y)
        b.key = key
        b:SetScript("OnClick", function()
            TK.db().focus = key
            TK.Dirty()
            if TK.UI and TK.UI.Changed then TK.UI.Changed() end
        end)
        local tip = (key == "wowhead") and "Genau die Reihenfolge der Wowhead-Liste, ohne CBAS-Bewertung (eher Bedrohung, z. B. Lionheart Helm)."
            or (key == "threat") and "Treffer bis zum Cap und Waffenkunde bis keine Paraden mehr zählen am meisten, dazu Stärke und Krit. Verteidigung bis krit-immun zählt weiter. Nur Teile aus der Wowhead-Liste."
            or (key == "bal") and "Erst die Caps: Verteidigung bis krit-immun und Treffer bis zum Cap zählen voll, darüber kaum. Danach Ausdauer und Vermeidung. Nur Teile aus der Wowhead-Liste."
            or "Verteidigung, Ausdauer, Ausweichen, Parieren, Blocken zählen am meisten; Treffer nur bis zum Cap. Nur Teile aus der Wowhead-Liste."
        T.Tip(b, TK.FOCUS[key].name, tip)
        set[#set + 1] = b
    end
    focusSets[#focusSets + 1] = set
    return set
end
function TK.FocusRefresh()
    local f = TK.Focus()
    for _, set in ipairs(focusSets) do for _, b in ipairs(set) do ns.T.SetActive(b, b.key == f) end end
end
-- "mit allen Zielen": Verteidigung und Treffer nach dem Tausch
function TK.ProjText(pj)
    local Hx = ns.T.HEX
    local ok = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t"
    local no = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:12|t"
    local function part(name, now, after, cap, pct)
        local f = pct and function(v) return TK.Pct(v) end or TK.Num
        return name .. " " .. f(now) .. Hx.dim .. " › |r" .. f(after) .. Hx.dim .. "/" .. f(cap) .. "|r " .. (after >= cap - 0.001 and ok or no)
    end
    return Hx.dim .. "Mit allen Zielen (" .. pj.n .. "):|r  " .. part("Verteidigung", pj.def0, pj.def, pj.defCap) .. "   " .. part("Treffer", pj.hit0, pj.hit, pj.hitCap, true)
end

local function Hex(c) return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255)) end
TK.Hex = Hex

local function FS(p, font, c)
    local fs = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    if c then fs:SetTextColor(c[1], c[2], c[3]) end
    return fs
end

local function Cap(p, text)
    local C = ns.T.C
    local fs = FS(p, "GameFontNormalSmall", C.accentHi)
    fs:SetText(ns.T.Upper(text))
    return fs
end

local function Clickable(f, target)
    f:EnableMouse(true)
    f:SetScript("OnMouseUp", function() ns.Suite:Toggle(target) end)
    local C = ns.T.C
    f:HookScript("OnEnter", function(s) ns.T.Box(s, { 1, 1, 1, 0.055 }, C.lineHi) end)
    f:HookScript("OnLeave", function(s) ns.T.Box(s, C.card, C.line) end)
end

local function Bar(p, w, h)
    local T = ns.T
    local f = CreateFrame("Frame", nil, p)
    f:SetSize(w, h)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(T.WHITE)
    bg:SetAllPoints()
    bg:SetVertexColor(1, 1, 1, 0.06)
    local fg = f:CreateTexture(nil, "ARTWORK")
    fg:SetTexture(T.WHITE)
    fg:SetPoint("TOPLEFT")
    fg:SetPoint("BOTTOMLEFT")
    f.fg = fg
    f.W = w
    function f:Set(frac, col)
        frac = math.max(0, math.min(1, frac or 0))
        if frac < 0.005 then fg:Hide() else fg:Show(); fg:SetWidth(w * frac) end
        fg:SetVertexColor(col[1], col[2], col[3], 0.9)
    end
    return f
end

-- Skillung der AKTIVEN Talentgruppe. Mehrere Wege, weil der Forever-Client (Midnight-Basis)
-- nicht alle alten Classic-Funktionen hat:
--   1. Spezialisierung (GetSpecialization / C_SpecializationInfo) -> Rolle TANK/DAMAGER
--   2. Classic-Talentbaeume (GetTalentTabInfo: Punkte je Baum)
--   3. Punkte aus den Einzeltalenten (GetTalentInfo) je Baum
--   4. gelernte Kern-Faehigkeit: Schildschlag (Schutz), Blutdurst (Furor), Toedlicher Stoss (Waffen)
-- Krieger-Baeume: 1 Waffen, 2 Furor, 3 Schutz.
local TREE_DE = { "Waffen", "Furor", "Schutz" }
local SPEC_ID = { [71] = 1, [72] = 2, [73] = 3 }
local CORE = { { 23922, 3 }, { 23881, 2 }, { 12294, 1 } }    -- Schildschlag, Blutdurst, Toedlicher Stoss
local specCache, specT = nil, -99

local function call(f, ...)
    if type(f) ~= "function" then return nil end
    local r = { pcall(f, ...) }
    if not r[1] then return nil end
    table.remove(r, 1)
    return r
end

local function Group()
    local g = call(GetActiveTalentGroup)
    if not g and C_SpecializationInfo then g = call(C_SpecializationInfo.GetActiveSpecGroup) end
    g = g and S(g[1])
    return type(g) == "number" and g or nil
end

local function FromSpecialization()
    local idx = call(GetSpecialization)
    local getInfo = GetSpecializationInfo
    if (not idx or not idx[1]) and C_SpecializationInfo then
        idx = call(C_SpecializationInfo.GetSpecialization)
        getInfo = C_SpecializationInfo.GetSpecializationInfo or getInfo
    end
    idx = idx and S(idx[1])
    if type(idx) ~= "number" or idx < 1 then return nil end
    local info = call(getInfo, idx)
    if not info then return nil end
    local id, name, role = S(info[1]), S(info[2]), nil
    for j = 3, #info do local v = S(info[j]); if v == "TANK" or v == "DAMAGER" or v == "HEALER" then role = v end end
    local tree = SPEC_ID[id] or (role == "TANK" and 3) or nil
    if not tree and role ~= "TANK" then tree = idx <= 3 and idx or nil end
    return { main = type(name) == "string" and name or TREE_DE[tree or 1], idx = tree or idx,
        role = (role == "TANK" or tree == 3) and "tank" or "fury", points = nil, src = "Spezialisierung" }
end

local function FromTabs(group)
    local n = call(GetNumTalentTabs)
    n = n and S(n[1])
    if type(n) ~= "number" or n < 1 then return nil end
    local trees, any = {}, false
    for i = 1, n do
        local r = call(GetTalentTabInfo, i, false, false, group)
        local name, pts
        if r then
            for j = 1, #r do
                local v = S(r[j])
                if not name and type(v) == "string" and v ~= "" then name = v
                elseif name and pts == nil and type(v) == "number" and v >= 0 and v <= 61 and v == math.floor(v) then pts = v end
            end
        end
        -- Ersatz: Punkte aus den Einzeltalenten zusammenzaehlen
        if (pts == nil or pts == 0) and GetNumTalents and GetTalentInfo then
            local c = call(GetNumTalents, i)
            local sum = 0
            for t = 1, (c and S(c[1]) or 0) do
                local ti = call(GetTalentInfo, i, t, false, false, group)
                local rk = ti and S(ti[5])
                if type(rk) == "number" then sum = sum + rk end
            end
            if sum > 0 then pts = sum end
        end
        trees[i] = { name = name or TREE_DE[i] or ("Baum " .. i), pts = pts or 0 }
        if (pts or 0) > 0 then any = true end
    end
    if not any then return nil end
    local best, bestI = nil, nil
    for i, t in ipairs(trees) do if not best or t.pts > best.pts then best, bestI = t, i end end
    -- Baum am Namen erkennen (falls die Reihenfolge anders ist)
    local nm = best.name and best.name:lower() or ""
    if nm:find("schutz", 1, true) or nm:find("protection", 1, true) then bestI = 3
    elseif nm:find("furor", 1, true) or nm:find("fury", 1, true) then bestI = 2
    elseif nm:find("waffen", 1, true) or nm:find("arms", 1, true) then bestI = 1 end
    local pts = {}
    for _, t in ipairs(trees) do pts[#pts + 1] = t.pts end
    return { main = best.name, idx = bestI, points = table.concat(pts, "/"), role = (bestI == 3) and "tank" or "fury", src = "Talente" }
end

local function FromSpells()
    local f = IsPlayerSpell or IsSpellKnown
    if not f then return nil end
    for _, c in ipairs(CORE) do
        local r = call(f, c[1])
        if r and r[1] then return { main = TREE_DE[c[2]], idx = c[2], role = c[2] == 3 and "tank" or "fury", src = "Fähigkeiten" } end
    end
    return nil
end

function TK.Spec(force)
    local now = GetTime and GetTime() or 0
    if not force and specCache ~= nil and now - specT < 5 then return specCache or nil end
    specT = now
    local group = Group()
    local sp = FromTabs(group) or FromSpecialization() or FromSpells()
    if sp then sp.group = group end
    specCache = sp or false
    return sp
end
function TK.SpecDirty() specCache = nil end

-- Rolle nach Skillung (Ausruestung nur, wenn die Talente nicht lesbar sind)
function TK.SpecRole(s)
    local sp = TK.Spec()
    if sp then return sp.role, sp end
    s = s or TK.Stats()
    return s.shield and "tank" or "fury", nil
end

-- passt die Ausruestung zur Skillung?
function TK.Role(s)
    local role, sp = TK.SpecRole(s)
    local oh = GetInventoryItemLink and GetInventoryItemLink("player", 17)
    local dw = false
    if oh and not s.shield then
        local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
        local ok, _, _, _, loc = pcall(f, oh)
        dw = ok and (loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND")
    end
    local Hx = ns.T.HEX
    if role == "tank" then
        if not s.shield then return "Tank", Hx.bad .. "Schutz-Skillung, aber kein Schild!|r" end
        local st = TK.InDefStance()
        return "Tank", st == true and "Schild + Verteidigungshaltung" or (Hx.warn .. "nicht in Verteidigungshaltung|r")
    end
    if s.shield then return "Fury", Hx.warn .. "DD-Skillung, aber Schild angelegt|r" end
    return "Fury", dw and "zwei Einhänder" or (Hx.warn .. "keine zwei Einhänder|r")
end

local tev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_ENTERING_WORLD" }) do
    pcall(tev.RegisterEvent, tev, e)
end
tev:SetScript("OnEvent", function() TK.SpecDirty(); TK.Dirty(); if D.panel and D.panel:IsVisible() then D:Refresh() end end)

---------------------------------------------------------------------------
-- Aufbau
---------------------------------------------------------------------------
local LEFT_W, RX, RW = 540, 572, 272
local DOLL_L = { 1, 2, 3, 15, 5, 9 }
local DOLL_R = { 10, 6, 7, 8, 11, 12, 13, 14 }
local DOLL_B = { 16, 17, 18 }

function D:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C

    -- Charakter-Streifen
    local hero = T.Card(p)
    hero:SetPoint("TOPLEFT", 16, -36)
    hero:SetSize(828, 64)
    local icon = hero:CreateTexture(nil, "ARTWORK")
    icon:SetSize(40, 40)
    icon:SetPoint("LEFT", 14, 0)
    icon:SetTexture("Interface\\Icons\\INV_Sword_27")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    self.icon = icon
    local who = FS(hero, "GameFontNormalLarge", C.text)
    who:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -2)
    self.who = who
    local spec = FS(hero, "GameFontHighlightSmall", C.dim)
    spec:SetPoint("TOPLEFT", who, "BOTTOMLEFT", 0, -4)
    self.spec = spec
    local roleCap = FS(hero, "GameFontDisableSmall")
    roleCap:SetPoint("TOPLEFT", 330, -9)
    roleCap:SetText("Dashboard")
    self.role = roleCap
    local roleSub = FS(hero, "GameFontDisableSmall")
    roleSub:SetPoint("TOPLEFT", 330, -48)
    roleSub:SetWidth(280)
    roleSub:SetWordWrap(false)
    self.roleSub = roleSub
    local bisCap = FS(hero, "GameFontDisableSmall")
    bisCap:SetPoint("TOPRIGHT", -18, -12)
    bisCap:SetJustifyH("RIGHT")
    self.bisCap = bisCap
    self.segs = {}
    for i = 1, 17 do
        local s = hero:CreateTexture(nil, "ARTWORK")
        s:SetTexture(T.WHITE)
        s:SetSize(9, 16)
        s:SetPoint("TOPRIGHT", -18 - (17 - i) * 11, -32)
        self.segs[i] = s
    end
    local segHit = CreateFrame("Frame", nil, hero)
    segHit:SetPoint("TOPRIGHT", -18, -30)
    segHit:SetSize(17 * 11, 20)
    segHit:EnableMouse(true)
    segHit:SetScript("OnMouseUp", function() ns.Suite:Toggle("tankgear") end)
    T.Tip(segHit, "Pre-BiS-Fortschritt (Tank)", "Jedes Feld ist ein Platz: gold = BiS, grün = sehr gut, blau = gut, grau = Option, gelb = nicht in der Liste, dunkel = leer. Klick: Tank-Ausrüstung.")

    -- Rollen-Schalter (Tank | Fury); Standard = was du gerade spielst
    self.roleBtns = {}
    for i, rl in ipairs({ { "tank", "Tank" }, { "fury", "Fury" } }) do
        local btn = T.Button(hero, rl[2], 70, 20, "normal")
        btn:SetPoint("TOPLEFT", 330 + (i - 1) * 74, -24)
        btn:SetScript("OnClick", function() D:SetMode(rl[1]) end)
        T.Tip(btn, rl[2] .. "-Dashboard", "CBAS zeigt automatisch die Rolle deiner aktiven Skillung (meiste Punkte in Schutz = Tank, sonst Fury). Hier kannst du kurz in die andere Rolle schauen – beim nächsten Skillungswechsel gilt wieder die Skillung.")
        btn.mode = rl[1]
        self.roleBtns[i] = btn
    end

    local v = CreateFrame("Frame", nil, p)
    v:SetAllPoints(p)
    self.tankView = v
    local fv = CreateFrame("Frame", nil, p)
    fv:SetAllPoints(p)
    self.furyView = fv
    self:CreateFury(fv)
    p = v

    -- Tank-Karte
    local tc = T.Card(p)
    tc:SetPoint("TOPLEFT", 16, -110)
    tc:SetSize(LEFT_W, 150)
    Clickable(tc, "tank")
    local tcap = Cap(tc, "Tank")
    tcap:SetPoint("TOPLEFT", 14, -10)
    local pill = FS(tc, "GameFontHighlightSmall")
    pill:SetPoint("LEFT", tcap, "RIGHT", 10, 0)
    self.pill = pill
    local open = FS(tc, "GameFontDisableSmall")
    open:SetPoint("TOPRIGHT", -14, -10)
    open:SetText("Details ›")
    local big = FS(tc, "GameFontNormalHuge", C.text)
    big:SetPoint("TOPLEFT", 14, -28)
    self.big = big
    local bigSub = FS(tc, "GameFontDisableSmall")
    bigSub:SetPoint("BOTTOMLEFT", big, "BOTTOMRIGHT", 8, 3)
    self.bigSub = bigSub
    self.defBar = Bar(tc, LEFT_W - 28, 6)
    self.defBar:SetPoint("TOPLEFT", 14, -60)
    local mark = tc:CreateTexture(nil, "OVERLAY")
    mark:SetTexture(T.WHITE)
    mark:SetSize(2, 12)
    mark:SetPoint("TOPRIGHT", self.defBar, "TOPRIGHT", 0, 3)
    mark:SetVertexColor(1, 1, 1, 0.6)
    -- Kampftafel klein
    self.tbl = CreateFrame("Frame", nil, tc)
    self.tbl:SetSize(LEFT_W - 28, 10)
    self.tbl:SetPoint("TOPLEFT", 14, -76)
    self.tblSegs = {}
    local SEGC = { { 0.55, 0.58, 0.64 }, { 0.33, 0.86, 0.47 }, { 0.25, 0.75, 0.85 }, { 0.35, 0.55, 1.00 }, { 1.00, 0.33, 0.33 }, { 1.00, 0.60, 0.15 }, { 0.85, 0.85, 0.88 } }
    for i, c in ipairs(SEGC) do
        local t = self.tbl:CreateTexture(nil, "ARTWORK")
        t:SetTexture(T.WHITE)
        t:SetHeight(10)
        t:SetVertexColor(c[1], c[2], c[3], 0.85)
        self.tblSegs[i] = t
    end
    local tblLb = FS(tc, "GameFontDisableSmall")
    tblLb:SetPoint("TOPLEFT", self.tbl, "BOTTOMLEFT", 0, -3)
    self.tblLb = tblLb
    self.kpi = {}
    for i = 1, 3 do
        local k = CreateFrame("Frame", nil, tc)
        k:SetSize((LEFT_W - 28 - 16) / 3, 36)
        k:SetPoint("TOPLEFT", 14 + (i - 1) * ((LEFT_W - 28 - 16) / 3 + 8), -104)
        T.Box(k, { 1, 1, 1, 0.03 }, C.line)
        k.v = FS(k, "GameFontHighlight")
        k.v:SetPoint("TOPLEFT", 8, -4)
        k.l = FS(k, "GameFontDisableSmall")
        k.l:SetPoint("TOPLEFT", 8, -20)
        self.kpi[i] = k
    end

    -- Upgrade-Kacheln
    local uc = Cap(p, "Nächste große Upgrades")
    uc:SetPoint("TOPLEFT", 16, -272)
    self.focusBtns = TK.FocusButtons(p, 16 + LEFT_W - 4 * 70 + 4, -266, 66)
    local proj = FS(p, "GameFontHighlightSmall")
    proj:SetPoint("TOPLEFT", 16, -378)
    proj:SetWidth(LEFT_W)
    proj:SetWordWrap(false)
    self.proj = proj
    self.tiles = {}
    local TW = (LEFT_W - 16) / 3
    for i = 1, 3 do
        local t = T.Card(p)
        t:SetPoint("TOPLEFT", 16 + (i - 1) * (TW + 8), -288)
        t:SetSize(TW, 84)
        Clickable(t, "tankgear")
        local stripe = t:CreateTexture(nil, "ARTWORK")
        stripe:SetTexture(T.WHITE)
        stripe:SetHeight(2)
        stripe:SetPoint("TOPLEFT")
        stripe:SetPoint("TOPRIGHT")
        t.stripe = stripe
        t.ic = t:CreateTexture(nil, "ARTWORK")
        t.ic:SetSize(28, 28)
        t.ic:SetPoint("TOPLEFT", 10, -12)
        t.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        t.slot = FS(t, "GameFontDisableSmall")
        t.slot:SetPoint("TOPLEFT", 46, -12)
        t.name = FS(t, "GameFontHighlightSmall")
        t.name:SetPoint("TOPLEFT", 46, -26)
        t.name:SetWidth(TW - 54)
        t.name:SetWordWrap(false)
        t.gain = FS(t, "GameFontNormalLarge", C.accentHi)
        t.gain:SetPoint("TOPLEFT", 10, -48)
        t.where = FS(t, "GameFontDisableSmall")
        t.where:SetPoint("TOPLEFT", 10, -64)
        t.where:SetWidth(TW - 20)
        t.where:SetWordWrap(false)
        t:HookScript("OnEnter", function(s)
            if not s.r then return end
            local r = s.r
            GameTooltip:SetOwner(s, "ANCHOR_TOP")
            GameTooltip:SetText(TK.NameOf(r.cand), 1, 1, 1)
            GameTooltip:AddDoubleLine("Rang", TK.RankText(r.cand[1]), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
            GameTooltip:AddDoubleLine("Quelle", TK.Src(r.cand[4]), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
            GameTooltip:AddDoubleLine("Jetzt", r.link and (TK.RankText(r.rank)) or "leer", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
            GameTooltip:AddLine(r.exact and "Gewinn aus den echten Werten beider Teile." or "Das Spiel lädt die Werte des Teils noch – solange sortiert CBAS nach dem Rang.", C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end)
        t:HookScript("OnLeave", GameTooltip_Hide)
        self.tiles[i] = t
    end
    local none = FS(p, "GameFontDisable")
    none:SetPoint("TOPLEFT", 28, -324)
    none:SetText("Alles BiS – nichts mehr zu holen vor dem Raid.")
    self.none = none

    -- Wohin?
    local wc = T.Card(p)
    wc:SetPoint("TOPLEFT", 16, -394)
    wc:SetSize(LEFT_W, 146)
    local wcap = Cap(wc, "Wohin? – Fundorte nach Gewinn")
    wcap:SetPoint("TOPLEFT", 14, -10)
    self.places = {}
    for i = 1, 5 do
        local r = CreateFrame("Frame", nil, wc)
        r:SetSize(LEFT_W - 28, 22)
        r:SetPoint("TOPLEFT", 14, -28 - (i - 1) * 23)
        r.rank = FS(r, "GameFontNormal", C.accentHi)
        r.rank:SetPoint("LEFT", 0, 0)
        r.rank:SetWidth(16)
        r.name = FS(r, "GameFontHighlight")
        r.name:SetPoint("LEFT", 20, 0)
        r.name:SetWidth(190)
        r.name:SetWordWrap(false)
        r.bar = Bar(r, 200, 8)
        r.bar:SetPoint("LEFT", 214, 0)
        r.info = FS(r, "GameFontDisableSmall")
        r.info:SetPoint("LEFT", 422, 0)
        r.info:SetWidth(90)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            if not s.p then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            GameTooltip:SetText(s.p.name, 1, 1, 1)
            for _, it in ipairs(s.p.items) do
                local sl
                for _, x in ipairs(TK.SLOTS) do if x.id == it.slot then sl = x.name end end
                GameTooltip:AddDoubleLine((sl or "") .. ": " .. TK.NameOf(it.cand), TK.Src(it.cand[4]), 1, 1, 1, C.dim[1], C.dim[2], C.dim[3])
            end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        self.places[i] = r
    end

    -- Ausruestungs-Puppe
    local dc = T.Card(p)
    dc:SetPoint("TOPLEFT", RX, -110)
    dc:SetSize(RW, 430)
    local dcap = Cap(dc, "Ausrüstung · Tank-BiS")
    dcap:SetPoint("TOPLEFT", 14, -10)
    self.doll = {}
    local function Slot(sid, x, y)
        local b = CreateFrame("Button", nil, dc)
        b:SetSize(32, 32)
        b:SetPoint("TOPLEFT", x, y)
        T.Box(b, { 0, 0, 0, 0.4 }, { 0.25, 0.26, 0.30 })
        b.ic = b:CreateTexture(nil, "ARTWORK")
        b.ic:SetPoint("TOPLEFT", 2, -2)
        b.ic:SetPoint("BOTTOMRIGHT", -2, 2)
        b.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.sid = sid
        b:SetScript("OnClick", function() ns.Suite:Toggle("tankgear") end)
        b:SetScript("OnEnter", function(s)
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            local r = s.r
            if r and r.link and GameTooltip.SetInventoryItem then GameTooltip:SetInventoryItem("player", sid)
            else GameTooltip:SetText("leer", 1, 1, 1) end
            if r then
                GameTooltip:AddLine(" ")
                local c = TK.RankColor(r.rank)
                GameTooltip:AddLine("Tank-Liste: " .. TK.RankText(r.rank), c[1], c[2], c[3])
                if r.cand then GameTooltip:AddLine("Upgrade: " .. TK.NameOf(r.cand) .. " – " .. TK.Src(r.cand[4]), C.accentHi[1], C.accentHi[2], C.accentHi[3], true) end
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        self.doll[sid] = b
    end
    for i, sid in ipairs(DOLL_L) do Slot(sid, 14, -32 - (i - 1) * 37) end
    for i, sid in ipairs(DOLL_R) do Slot(sid, RW - 46, -32 - (i - 1) * 37) end
    for i, sid in ipairs(DOLL_B) do Slot(sid, RW / 2 - 56 + (i - 1) * 40, -32 - 6 * 37 - 8) end
    local mid = FS(dc, "GameFontNormalHuge", C.text)
    mid:SetPoint("TOP", 0, -46)
    mid:SetJustifyH("CENTER")
    self.mid = mid
    local midSub = FS(dc, "GameFontDisableSmall")
    midSub:SetPoint("TOP", mid, "BOTTOM", 0, -2)
    midSub:SetJustifyH("CENTER")
    midSub:SetText("Plätze BiS")
    local leg = FS(dc, "GameFontHighlightSmall")
    leg:SetPoint("TOP", midSub, "BOTTOM", 0, -12)
    leg:SetJustifyH("LEFT")
    leg:SetSpacing(3)
    self.leg = leg
    local src = FS(dc, "GameFontDisableSmall")
    src:SetPoint("TOP", 0, -306)
    src:SetWidth(RW - 20)
    src:SetJustifyH("CENTER")
    src:SetText("Liste: Wowhead, Phase 1, Stand 22.11.")
    -- Bereit? (Tank) unten in der Puppen-Karte
    local rcap = Cap(dc, "Bereit?")
    rcap:SetPoint("TOPLEFT", 14, -330)
    self.ready = {}
    for i = 1, 5 do
        local fs = FS(dc, "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", 14, -346 - (i - 1) * 14)
        fs:SetWidth(RW - 28)
        fs:SetWordWrap(false)
        self.ready[i] = fs
    end

    local acc = 0
    p:HookScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc >= 2 then acc = 0; D:Refresh() end
    end)
end

function D:CreateFury(v)
    local T = ns.T
    local C = T.C
    local c = T.Card(v)
    c:SetPoint("TOPLEFT", 16, -110)
    c:SetSize(828, 430)
    local cap = Cap(c, "Fury · 2× Einhand")
    cap:SetPoint("TOPLEFT", 18, -14)
    local big = FS(c, "GameFontNormalHuge", C.text)
    big:SetPoint("TOPLEFT", 18, -36)
    big:SetText("Das Fury-Dashboard kommt als Nächstes")
    local t = FS(c, "GameFontHighlight", C.dim)
    t:SetPoint("TOPLEFT", 18, -70)
    t:SetWidth(780)
    t:SetSpacing(4)
    t:SetText("Geplant: Trefferchance mit zwei Einhändern (weiße und gelbe Schläge), Krit-Cap, Waffenkunde, Waffen-Check (Haupt-/Nebenhand, Tempo), Fury-Pre-BiS mit Ausrüstungs-Puppe, nächste Upgrades und Wohin? – genau wie beim Tank.")
    local live = FS(c, "GameFontHighlight")
    live:SetPoint("TOPLEFT", 18, -130)
    live:SetWidth(780)
    live:SetSpacing(4)
    self.furyLive = live
    local back = T.Button(c, "Zum Tank-Dashboard", 180, 26, "normal")
    back:SetPoint("TOPLEFT", 18, -200)
    back:SetScript("OnClick", function() D:SetMode("tank") end)
end

local function SpecKey()
    local sp = TK.Spec()
    return sp and ((sp.group or 1) .. ":" .. sp.idx) or "?"
end
function D:SetMode(m)
    local d = TK.db()
    d.dash, d.dashSpec = m, SpecKey()
    D:Refresh()
end
function D:Mode(s)
    local d = TK.db()
    if d.dash and d.dashSpec == SpecKey() then return d.dash end
    d.dash, d.dashSpec = nil, nil
    return (TK.SpecRole(s))
end

function D:Refresh()
    if not self.panel then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local s = TK.Stats()
    local mode = self:Mode(s)
    for _, b in ipairs(self.roleBtns) do T.SetActive(b, b.mode == mode) end
    self.tankView:SetShown(mode == "tank")
    self.furyView:SetShown(mode == "fury")
    if mode == "fury" then
        self.furyLive:SetText("")
    end
    local L = TK.TargetLevel(s)
    local _, t0, t1 = TK.Breakpoints(s, L)
    local plan = TK.UpgradePlan()

    -- Streifen
    local fn, sn = nil, nil
    if UnitFullName then local ok, a, b = pcall(UnitFullName, "player"); if ok then fn, sn = ns.S(a), ns.S(b) end end
    if not fn and UnitName then fn, sn = UnitName("player") end
    local full = fn and (ns.FullName and ns.FullName(fn, sn) or fn) or "?"
    self.who:SetText(full .. Hx.dim .. "  ·  Stufe " .. s.level .. "|r")
    local sp = TK.Spec()
    self.spec:SetText(sp and ("Skillung: " .. sp.main .. "  " .. Hx.dim .. (sp.points and (sp.points .. "  ") or "") .. "›  " .. (sp.role == "tank" and "Tank" or "DD") .. "|r")
        or (Hx.warn .. "Skillung nicht lesbar – Rolle nach Ausrüstung|r"))
    local role, why = TK.Role(s)
    local specRole = TK.SpecRole(s)
    for _, b in ipairs(self.roleBtns) do
        b:SetText((b.mode == "tank" and "Tank" or "Fury") .. (b.mode == specRole and "  |TInterface\\COMMON\\Indicator-Green:10|t" or ""))
    end
    if mode ~= specRole then why = Hx.warn .. "Nur angeschaut – deine Skillung ist " .. (specRole == "tank" and "Tank" or "Fury") .. "|r" end
    self.roleSub:SetText(why)
    self.bisCap:SetText("Pre-BiS Tank  " .. Hx.text .. plan.bis .. "/" .. plan.all .. "|r" .. Hx.dim .. "  ·  gut+ " .. plan.good .. "|r")
    local order = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
    for i, sid in ipairs(order) do
        local c = TK.RankColor(plan.res[sid].rank)
        self.segs[i]:SetVertexColor(c[1], c[2], c[3], 0.9)
    end

    -- Tank-Karte
    local defGoal = 5 * L + 125
    local immune = s.def >= defGoal
    self.pill:SetText(immune and (Hx.ok .. "krit-immun|r") or (Hx.warn .. "noch nicht krit-immun|r"))
    self.big:SetText(TK.Num(s.def) .. Hx.dim .. " / " .. defGoal .. "|r")
    self.bigSub:SetText(immune and "Verteidigung – erreicht" or ("Verteidigung – noch " .. TK.Num(defGoal - s.def)))
    self.defBar:Set((s.def - 5 * s.level) / math.max(1, defGoal - 5 * s.level), immune and C.ok or C.warn)
    local keys = { "miss", "dodge", "parry", "block", "crit", "crush", "hit" }
    local x, W = 0, LEFT_W - 28
    for i, k in ipairs(keys) do
        local w = W * (t0[k] or 0) / 100
        local seg = self.tblSegs[i]
        seg:ClearAllPoints()
        if w >= 0.5 then seg:SetPoint("TOPLEFT", self.tbl, "TOPLEFT", x, 0); seg:SetWidth(w); seg:Show() else seg:Hide() end
        x = x + w
    end
    self.tblLb:SetText(string.format("Boss-Schläge: %s vermieden/geblockt · %s krit. · %s Schmetterschlag · mit Schildblock %s",
        TK.Pct(math.min(100, t0.avoid)), TK.Pct(t0.crit), TK.Pct(t0.crush), TK.Pct(math.min(100, t1.avoid))))
    local dr = TK.ArmorDR(s.armor, L)
    local eh = s.hp / math.max(0.25, 1 - dr / 100)
    local o = TK.Offense(L, s.level)
    local k = self.kpi
    k[1].v:SetText(TK.Num(eh)); k[1].l:SetText("effektives Leben (" .. TK.Num(s.hp) .. " HP)")
    k[2].v:SetText((t0.avoid >= 100 and Hx.ok or (t1.avoid >= 100 and Hx.warn or Hx.bad)) .. (t0.avoid >= 100 and "ja" or (t1.avoid >= 100 and "mit Schildblock" or "nein")) .. "|r")
    k[2].l:SetText("unschmetterbar")
    k[3].v:SetText((s.hit >= o.miss - 0.001 and Hx.ok or Hx.warn) .. TK.Pct(s.hit) .. "|r" .. Hx.dim .. " / " .. TK.Pct(o.miss) .. "|r")
    k[3].l:SetText("Trefferchance (Bedrohung)")

    -- Upgrades
    for i, t in ipairs(self.tiles) do
        local r = plan.ups[i]
        t.r = r
        if r then
            local sl
            for _, x2 in ipairs(TK.SLOTS) do if x2.id == r.slot then sl = x2.name end end
            local c = TK.RankColor(r.cand[1])
            t.stripe:SetVertexColor(c[1], c[2], c[3], 0.9)
            local tex = GetItemIcon and GetItemIcon(r.cand[2]) or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(r.cand[2]))
            t.ic:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
            t.slot:SetText(T.Upper(sl or "") .. "  " .. Hex(c) .. TK.RankText(r.cand[1]) .. "|r")
            t.name:SetText(TK.NameOf(r.cand))
            if r.exact then
                t.gain:SetText("+" .. math.floor(r.gain + 0.5) .. Hx.dim .. " Punkte · " .. TK.FOCUS[plan.focus].name .. "|r")
            elseif r.odd then
                t.gain:SetText(Hx.dim .. TK.JumpText(r) .. "|r")
            else
                t.gain:SetText(Hx.dim .. "Werte laden|r")
            end
            t.where:SetText(TK.Where(r.cand[4]) .. (TK.Where(r.cand[4]) ~= TK.Src(r.cand[4]) and (" · " .. TK.Src(r.cand[4])) or ""))
            t:Show()
        else
            t:Hide()
        end
    end
    self.none:SetShown(#plan.ups == 0)
    TK.FocusRefresh()
    self.proj:SetText(TK.ProjText(plan.proj))

    -- Wohin?
    local maxG = plan.places[1] and math.max(1, plan.places[1].gain) or 1
    if plan.places[1] and plan.places[1].gain <= 0 then maxG = 1 end
    for i, r in ipairs(self.places) do
        local pl = plan.places[i]
        r.p = pl
        if pl then
            r.rank:SetText(i)
            r.name:SetText(pl.name)
            r.bar:Set(maxG > 1 and pl.gain / maxG or pl.n / math.max(1, plan.places[1].n), i == 1 and C.accent or C.accentHi)
            r.info:SetText(pl.n .. (pl.n == 1 and " Teil" or " Teile") .. (pl.exactN > 0 and (" · +" .. math.floor(pl.gain + 0.5)) or ""))
            r:Show()
        else
            r:Hide()
        end
    end

    -- Puppe
    for sid, b in pairs(self.doll) do
        local r = plan.res[sid]
        b.r = r
        local tex = GetInventoryItemTexture and GetInventoryItemTexture("player", sid)
        b.ic:SetTexture(tex or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        b.ic:SetDesaturated(not tex)
        local c = TK.RankColor(r and r.rank)
        T.Box(b, { 0, 0, 0, 0.4 }, { c[1], c[2], c[3], 1 })
    end
    self.mid:SetText(plan.bis .. Hx.dim .. "/" .. plan.all .. "|r")
    local cnt = { 0, 0, 0, 0, 0, 0 }
    for _, sid in ipairs(order) do
        local rk = plan.res[sid].rank
        if rk >= 5 then cnt[1] = cnt[1] + 1 elseif rk >= 4 then cnt[2] = cnt[2] + 1 elseif rk >= 3 then cnt[3] = cnt[3] + 1
        elseif rk >= 2 then cnt[4] = cnt[4] + 1 elseif rk >= 0 then cnt[5] = cnt[5] + 1 else cnt[6] = cnt[6] + 1 end
    end
    local LG = { { 5, "BiS" }, { 4, "sehr gut" }, { 3, "gut" }, { 2, "Option" }, { 0, "andere" }, { -1, "leer" } }
    local lines = {}
    for i, l in ipairs(LG) do
        if cnt[i] > 0 then lines[#lines + 1] = Hex(TK.RankColor(l[1])) .. cnt[i] .. "  " .. l[2] .. "|r" end
    end
    self.leg:SetText(table.concat(lines, "\n"))

    -- Bereit? (nur Tank-Themen)
    local rd = TK.Ready(s)
    for i, fs in ipairs(self.ready) do
        local e = rd[i]
        if e then
            local ic = (e.state == "ok" and "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t") or (e.state == "bad" and "|TInterface\\RaidFrame\\ReadyCheck-NotReady:12|t")
                or (e.state == "warn" and "|TInterface\\RaidFrame\\ReadyCheck-Waiting:12|t") or "|TInterface\\Common\\Indicator-Gray:12|t"
            fs:SetText(ic .. " " .. (e.state == "dim" and Hx.dim or "") .. e.text .. (e.state == "dim" and "|r" or ""))
        else
            fs:SetText("")
        end
    end
end

ns.Suite:RegisterModule({
    id = "warri",
    name = "Warri",
    subName = "Übersicht",
    icon = "Interface\\Icons\\INV_Sword_27",
    desc = "Dein Krieger in seiner aktiven Skillung: Stand, BiS-Fortschritt, nächste Upgrades",
    create = function(p) D:Create(p) end,
    onShow = function() TK.Dirty() D:Refresh() end,
})
