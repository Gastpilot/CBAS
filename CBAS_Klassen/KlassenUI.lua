-- CBAS Klassen-Basis: Dashboard-Bausteine (Upgrades, Wohin?, Ausruestungs-Puppe, Bereit?, Consumables),
-- Skillungs-Erkennung, Rang-Farben. Die Klassen-Dashboards (Warri, Jaeger) bauen darauf auf.
-- (frueher Teil von Warri: Dashboard)
-- Oben: Charakter-Streifen (Spec, Rolle jetzt, Pre-BiS-Fortschritt als 17 Felder).
-- Links: Tank-Karte (Verteidigungs-Balken, Kampftafel, drei Kennzahlen),
--        drei Upgrade-Kacheln, "Wohin?" = Fundorte nach Gewinn.
-- Rechts: Ausruestungs-Puppe (Symbole mit Rang-Rahmen) und die Fury-Karte.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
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
function TK.FocusButtons(parent, x, y, w, role)
    local T = ns.T
    local set = { role = role or "tank" }
    w = w or 76
    local FT = TK.FocusTable(role)
    for i, key in ipairs(TK.FocusOrder(role)) do
        local b = T.Button(parent, FT[key].name, w, 20, "normal")
        b:SetPoint("TOPLEFT", x + (i - 1) * (w + 4), y)
        b.key = key
        b:SetScript("OnClick", function()
            local R = TK.ROLES[role]
            if R then TK.db()[R.focusKey] = key
            elseif role == "fury" and FT[key].toggle then
                -- Schalter "Realistisch": gilt fuer die wowtbc-Liste (Wowhead hat keine realistische Liste)
                local db = TK.db()
                if db.ffocus ~= "wowtbc" then db.ffocus = "wowtbc"; db.fReal = true else db.fReal = not db.fReal end
            elseif role == "fury" then TK.db().ffocus = key else TK.db().focus = key end
            TK.Dirty()
            if TK.UI and TK.UI.Changed then TK.UI.Changed() end
        end)
        local tip = FT[key].tip or (role == "fury" and key == "wowhead") and "Liste von Wowhead (Babyhoof, Stand 05.12.2026): BiS / Great / Good / Option. Wowhead hat nur diese eine Liste."
            or (role == "fury" and key == "wowtbc") and "Liste von wowtbc.gg (Pre-Raid, gesimmt): absolutes BiS mit allen Alternativen. Ohne Ranked-PvP und epische BoE-Weltdrops."
            or (role == "fury" and key == "real") and "Realistische wowtbc-Liste: zusätzlich ohne alle Epics und BoE-Weltdrops. Nochmal klicken = zurück zur absoluten Liste."
            or (key == "wowhead") and "Genau die Reihenfolge der Wowhead-Liste, ohne CBAS-Bewertung (eher Bedrohung, z. B. Lionheart Helm)."
            or (key == "threat") and "Treffer bis zum Cap und Waffenkunde bis keine Paraden mehr zählen am meisten, dazu Stärke und Krit. Verteidigung bis krit-immun zählt weiter. Nur Teile aus der Wowhead-Liste."
            or (key == "bal") and "Erst die Caps: Verteidigung bis krit-immun und Treffer bis zum Cap zählen voll, darüber kaum. Danach Ausdauer und Vermeidung. Nur Teile aus der Wowhead-Liste."
            or "Verteidigung, Ausdauer, Ausweichen, Parieren, Blocken zählen am meisten; Treffer nur bis zum Cap. Nur Teile aus der Wowhead-Liste."
        T.Tip(b, FT[key].name, tip)
        set[#set + 1] = b
    end
    focusSets[#focusSets + 1] = set
    return set
end
function TK.FocusRefresh()
    for _, set in ipairs(focusSets) do
        local f = TK.Focus(set.role)
        for _, b in ipairs(set) do
            if b.key == "real" and set.role == "fury" then
                ns.T.SetActive(b, f == "wowtbc" and TK.db().fReal and true or false)
            else
                ns.T.SetActive(b, b.key == f)
            end
        end
    end
end
-- Kurzname der aktuellen Fury-Liste (Dashboard, Tabellen-Kopf)
function TK.FuryListName()
    local k = TK.FuryListKey and TK.FuryListKey() or "wowhead"
    return (k == "wowtbcR" and "wowtbc realistisch") or (k == "wowtbc" and "wowtbc absolut") or "Wowhead 05.12."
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
    if pj.role and TK.ROLES[pj.role] then
        return Hx.dim .. "Mit allen Zielen (" .. pj.n .. "):|r  " .. part("Treffer", pj.hit0, pj.hit, pj.hitCap, true)
    end
    if pj.role == "fury" then
        return Hx.dim .. "Mit allen Zielen (" .. pj.n .. "):|r  " .. part("Treffer", pj.hit0, pj.hit, pj.hitCap, true) .. "   " .. part("Waffenkunde", pj.exp0, pj.exp, pj.expCap, true)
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
ns.TimeFrame(tev, "WarriUI")
tev:SetScript("OnEvent", function(_, __cbasEv) if ns.Off(__cbasEv) then return end TK.SpecDirty(); TK.Dirty(); if D.panel and D.panel:IsVisible() then D:Refresh() end end)

---------------------------------------------------------------------------
-- Aufbau
---------------------------------------------------------------------------
local LEFT_W, RX, RW = 540, 572, 272
local DOLL_L = { 1, 2, 3, 15, 5, 9 }
local DOLL_R = { 10, 6, 7, 8, 11, 12, 13, 14 }
local DOLL_B = { 16, 17, 18 }

function D:BuildCommon(p, role, V)
    local T = ns.T
    local C = T.C
    -- Upgrade-Kacheln
    -- Umschalter unten links: Upgrades | Consumables
    local up = CreateFrame("Frame", nil, p)
    up:SetAllPoints(p)
    V.upView = up
    local cv = CreateFrame("Frame", nil, p)
    cv:SetAllPoints(p)
    V.consView = cv
    V.tabs = {}
    for i, tb in ipairs({ { "up", "Upgrades" }, { "cons", "Consumables" } }) do
        local b = T.Button(p, tb[2], i == 1 and 84 or 132, 20, "normal")
        b:SetPoint("TOPLEFT", 16 + (i - 1) * 88, -266)
        b.key = tb[1]
        b:SetScript("OnClick", function()
            if V.setPan then V.setPan(tb[1]) else TK.db().dpanel = tb[1] end
            if V.onPan then V.onPan() else D:Refresh() end
        end)
        T.Tip(b, tb[2], i == 1 and "Nächste große Upgrades und wo du sie holst." or "Alle Consumables für diese Rolle: aktiv, in den Taschen oder fehlt. Gold markiert = Raid-Satz.")
        V.tabs[i] = b
    end
    self:BuildCons(cv, role, V)
    V.focusBtns = TK.FocusButtons(up, 16 + LEFT_W - #TK.FocusOrder(role) * 70 + 4, -266, 66, role)
    local proj = FS(up, "GameFontHighlightSmall")
    proj:SetPoint("TOPLEFT", 16, -378)
    proj:SetWidth(LEFT_W)
    proj:SetWordWrap(false)
    V.proj = proj
    V.tiles = {}
    local TW = (LEFT_W - 16) / 3
    for i = 1, 3 do
        local t = T.Card(up)
        t:SetPoint("TOPLEFT", 16 + (i - 1) * (TW + 8), -288)
        t:SetSize(TW, 84)
        Clickable(t, V.gearTarget)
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
            -- das vorgeschlagene Teil selbst zeigen (nicht das getragene)
            local ok = r.cand[2] and GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, r.cand[2])
            if ok then GameTooltip:AddLine(" ") else GameTooltip:SetText(TK.NameOf(r.cand), 1, 1, 1) end
            GameTooltip:AddDoubleLine("Rang", TK.RankText(r.cand[1]), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
            GameTooltip:AddDoubleLine("Quelle", TK.Src(r.cand[4]), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
            GameTooltip:AddDoubleLine("Jetzt", r.link and (TK.RankText(r.rank)) or "leer", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
            GameTooltip:AddLine(r.exact and "Gewinn aus den echten Werten beider Teile." or "Das Spiel lädt die Werte des Teils noch – solange sortiert CBAS nach dem Rang.", C.dim[1], C.dim[2], C.dim[3], true)
            GameTooltip:Show()
        end)
        t:HookScript("OnLeave", GameTooltip_Hide)
        V.tiles[i] = t
    end
    local none = FS(up, "GameFontDisable")
    none:SetPoint("TOPLEFT", 28, -324)
    none:SetText("Alles BiS – nichts mehr zu holen vor dem Raid.")
    V.none = none

    -- Wohin?
    local wc = T.Card(up)
    wc:SetPoint("TOPLEFT", 16, -394)
    wc:SetSize(LEFT_W, 146)
    local wcap = Cap(wc, "Wohin? – Fundorte nach Gewinn")
    wcap:SetPoint("TOPLEFT", 14, -10)
    V.places = {}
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
                for _, x in ipairs(TK.SlotsFor(role)) do if x.id == it.slot then sl = x.name end end
                GameTooltip:AddDoubleLine((sl or "") .. ": " .. TK.NameOf(it.cand), TK.Src(it.cand[4]), 1, 1, 1, C.dim[1], C.dim[2], C.dim[3])
            end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        V.places[i] = r
    end

    -- Ausruestungs-Puppe
    local dc = T.Card(p)
    dc:SetPoint("TOPLEFT", RX, -110)
    dc:SetSize(RW, 430)
    local R = TK.ROLES[role]
    local dcap = Cap(dc, (R and R.dollCap) or (role == "fury" and "Ausrüstung · Fury-BiS" or "Ausrüstung · Tank-BiS"))
    dcap:SetPoint("TOPLEFT", 14, -10)
    V.doll = {}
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
        b:SetScript("OnClick", function() ns.Suite:Toggle(V.gearTarget) end)
        b:SetScript("OnEnter", function(s)
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            local r = s.r
            if r and r.link and GameTooltip.SetInventoryItem then GameTooltip:SetInventoryItem("player", sid)
            else GameTooltip:SetText("leer", 1, 1, 1) end
            if r then
                GameTooltip:AddLine(" ")
                local c = TK.RankColor(r.rank)
                GameTooltip:AddLine(((R and R.listName) or (role == "fury" and "Fury-Liste: " or "Tank-Liste: ")) .. TK.RankText(r.rank), c[1], c[2], c[3])
                if r.cand then GameTooltip:AddLine("Upgrade: " .. TK.NameOf(r.cand) .. " – " .. TK.Src(r.cand[4]), C.accentHi[1], C.accentHi[2], C.accentHi[3], true) end
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        V.doll[sid] = b
    end
    for i, sid in ipairs(DOLL_L) do Slot(sid, 14, -32 - (i - 1) * 37) end
    for i, sid in ipairs(DOLL_R) do Slot(sid, RW - 46, -32 - (i - 1) * 37) end
    for i, sid in ipairs(DOLL_B) do Slot(sid, RW / 2 - 56 + (i - 1) * 40, -32 - 6 * 37 - 8) end
    local mid = FS(dc, "GameFontNormalHuge", C.text)
    mid:SetPoint("TOP", 0, -46)
    mid:SetJustifyH("CENTER")
    V.mid = mid
    local midSub = FS(dc, "GameFontDisableSmall")
    midSub:SetPoint("TOP", mid, "BOTTOM", 0, -2)
    midSub:SetJustifyH("CENTER")
    midSub:SetText("Plätze BiS")
    V.midSub = midSub
    local leg = FS(dc, "GameFontHighlightSmall")
    leg:SetPoint("TOP", midSub, "BOTTOM", 0, -12)
    leg:SetJustifyH("LEFT")
    leg:SetSpacing(3)
    V.leg = leg
    local src = FS(dc, "GameFontDisableSmall")
    src:SetPoint("TOP", 0, -306)
    src:SetWidth(RW - 20)
    src:SetJustifyH("CENTER")
    src:SetText((R and R.src) or (role == "fury" and "Liste: Wowhead 05.12." or "Liste: Wowhead, Phase 1, Stand 22.11."))
    V.src = src
    -- Bereit? (Tank) unten in der Puppen-Karte
    local rcap = Cap(dc, "Bereit?")
    rcap:SetPoint("TOPLEFT", 14, -330)
    V.ready = {}
    for i = 1, 5 do
        local fs = FS(dc, "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", 14, -346 - (i - 1) * 14)
        fs:SetWidth(RW - 28)
        fs:SetWordWrap(false)
        V.ready[i] = fs
    end
end

-- Consumables-Karte (unten links, statt Upgrades)
local CONS_LH, CONS_TOP, CONS_H = 13, -42, 248
function D:BuildCons(p, role, V)
    local T = ns.T
    local C = T.C
    local cc = T.Card(p)
    cc:SetPoint("TOPLEFT", 16, -292)
    cc:SetSize(LEFT_W, CONS_H)
    local R = TK.ROLES[role]
    local cap = Cap(cc, (R and R.consCap) or (role == "fury" and "Consumables · Fury" or "Consumables · Tank"))
    cap:SetPoint("TOPLEFT", 14, -10)
    local sum = FS(cc, "GameFontHighlightSmall")
    sum:SetPoint("TOPLEFT", 14, -25)
    sum:SetWidth(LEFT_W - 28)
    sum:SetWordWrap(false)
    local leg = FS(cc, "GameFontDisableSmall")
    leg:SetPoint("TOPRIGHT", -14, -11)
    leg:SetJustifyH("RIGHT")
    leg:SetText(T.HEX.ok .. "grün = aktiv|r  ·  Zahl = in Taschen  ·  " .. Hex(GOLD) .. "gold = Raid-Satz|r")
    local CW = (LEFT_W - 28 - 20) / 3
    local rows, heads = {}, {}
    for i = 1, 52 do
        local r = CreateFrame("Frame", nil, cc)
        r:SetSize(CW, CONS_LH)
        r.core = r:CreateTexture(nil, "ARTWORK")
        r.core:SetTexture(T.WHITE)
        r.core:SetSize(2, CONS_LH - 2)
        r.core:SetPoint("LEFT", 0, 0)
        r.core:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.95)
        r.ic = r:CreateTexture(nil, "ARTWORK")
        r.ic:SetSize(11, 11)
        r.ic:SetPoint("LEFT", 5, 0)
        r.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.val = FS(r, "GameFontHighlightSmall")
        r.val:SetPoint("RIGHT", 0, 0)
        r.val:SetJustifyH("RIGHT")
        r.val:SetWidth(50)
        r.name = FS(r, "GameFontHighlightSmall")
        r.name:SetPoint("LEFT", 20, 0)
        r.name:SetPoint("RIGHT", r.val, "LEFT", -2, 0)
        r.name:SetWordWrap(false)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(s)
            local e = s.e
            if not e then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            if e.id and GameTooltip.SetItemByID then
                local ok = pcall(GameTooltip.SetItemByID, GameTooltip, e.id)
                if not ok then GameTooltip:SetText(e.name, 1, 1, 1) end
            else
                GameTooltip:SetText(e.name, 1, 1, 1)
            end
            GameTooltip:AddLine(" ")
            if e.fx then GameTooltip:AddLine("CBAS: " .. e.fx, C.accentHi[1], C.accentHi[2], C.accentHi[3], true) end
            if e.note then GameTooltip:AddLine(e.note, C.dim[1], C.dim[2], C.dim[3], true) end
            local st = e.state == "active" and ("aktiv" .. (TK.Cons.Left(e.left) and (" – noch " .. TK.Cons.Left(e.left)) or ""))
                or (e.special and "nicht aktiv") or (e.count and e.count > 0 and ("in den Taschen: " .. e.count)) or "nicht in den Taschen"
            GameTooltip:AddLine(st, 1, 1, 1)
            if e.core then GameTooltip:AddLine("Raid-Satz: " .. e.core .. (e.core == "Fläschchen" and " (eins davon)" or ""), GOLD[1], GOLD[2], GOLD[3]) end
            if not e.special and not e.id then GameTooltip:AddLine("Noch ohne Item-ID – CBAS erkennt es am Namen, sobald es in deinen Taschen liegt.", C.dim[1], C.dim[2], C.dim[3], true) end
            GameTooltip:AddLine("Quelle: " .. TK.Cons.SOURCE, C.dim[1], C.dim[2], C.dim[3])
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        r:Hide()
        rows[i] = r
    end
    for i = 1, 8 do
        local h = FS(cc, "GameFontNormalSmall", C.accentHi)
        h:Hide()
        heads[i] = h
    end
    V.cons = { card = cc, sum = sum, rows = rows, heads = heads, CW = CW }
end

-- Status lesen (auch fuer die Zahl am Umschalter) und, wenn sichtbar, die Karte fuellen
function D:RefreshCons(V, role, show)
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local list, sum = TK.Cons.Status(role)
    local col = sum.ok >= sum.all and Hx.ok or (sum.ok >= sum.all - 2 and Hx.warn or Hx.bad)
    V.tabs[2]:SetText("Consumables " .. col .. sum.ok .. "/" .. sum.all .. "|r")
    if not show then return sum end
    local K = V.cons
    K.sum:SetText("Raid-Satz " .. col .. sum.ok .. "/" .. sum.all .. "|r" .. Hx.dim .. " dabei · " .. sum.active .. " aktiv|r"
        .. (#sum.missing > 0 and (Hx.dim .. " · fehlt: |r" .. Hx.warn .. table.concat(sum.missing, ", ") .. "|r") or ""))
    local maxL = math.floor((CONS_H + CONS_TOP - 6) / CONS_LH)
    local c, l, ri, hi = 0, 0, 0, 0
    local function pos(f, x0)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", K.card, "TOPLEFT", 14 + c * (K.CW + 10) + (x0 or 0), CONS_TOP - l * CONS_LH)
    end
    local byCat = {}
    for _, e in ipairs(list) do byCat[e.cat] = byCat[e.cat] or {}; table.insert(byCat[e.cat], e) end
    for _, cat in ipairs(TK.Cons.CATS) do
        local items = byCat[cat.key]
        if items then
            if l > 0 and l + 2 > maxL then c, l = c + 1, 0 end
            hi = hi + 1
            local h = K.heads[hi]
            if h then pos(h); h:SetText(T.Upper(cat.name)); h:Show() end
            l = l + 1
            for _, e in ipairs(items) do
                if l >= maxL then c, l = c + 1, 0 end
                ri = ri + 1
                local r = K.rows[ri]
                if not r then break end
                r.e = e
                pos(r)
                r.core:SetShown(e.core ~= nil)
                local tex
                if e.special == "fed" then tex = "Interface\\Icons\\INV_Misc_Food_14"
                elseif e.special then tex = "Interface\\Icons\\INV_Stone_SharpeningStone_05"
                elseif e.id then tex = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id)) or (GetItemIcon and GetItemIcon(e.id)) end
                r.ic:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
                r.ic:SetDesaturated(e.state == "none")
                local left = TK.Cons.Left(e.left)
                if e.state == "active" then
                    r.name:SetText(Hx.ok .. e.name .. "|r")
                    r.val:SetText(Hx.ok .. (left or "aktiv") .. "|r")
                elseif e.state == "have" then
                    r.name:SetText(e.name)
                    r.val:SetText(e.count .. " St.")
                else
                    r.name:SetText(Hx.dim .. e.name .. "|r")
                    r.val:SetText(Hx.dim .. ((e.special == "oh" and e.noOH) and "keine" or "–") .. "|r")
                end
                r:Show()
                l = l + 1
            end
        end
    end
    for i = ri + 1, #K.rows do K.rows[i]:Hide(); K.rows[i].e = nil end
    for i = hi + 1, #K.heads do K.heads[i]:Hide() end
    return sum
end


function D:RefreshCommon(V, role, s, plan)
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local order = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
    -- Umschalter Upgrades | Consumables
    local pan = V.getPan and V.getPan() or (TK.db().dpanel == "cons" and "cons" or "up")
    for _, b in ipairs(V.tabs) do T.SetActive(b, b.key == pan) end
    V.upView:SetShown(pan == "up")
    V.consView:SetShown(pan == "cons")
    self:RefreshCons(V, role, pan == "cons")
    -- Upgrades
    for i, t in ipairs(V.tiles) do
        local r = plan.ups[i]
        t.r = r
        if r then
            local sl
            for _, x2 in ipairs(TK.SlotsFor(role)) do if x2.id == r.slot then sl = x2.name end end
            local c = TK.RankColor(r.cand[1])
            t.stripe:SetVertexColor(c[1], c[2], c[3], 0.9)
            local tex = GetItemIcon and GetItemIcon(r.cand[2]) or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(r.cand[2]))
            t.ic:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
            t.slot:SetText(T.Upper(sl or "") .. "  " .. Hex(c) .. TK.RankText(r.cand[1]) .. "|r")
            t.name:SetText(TK.NameOf(r.cand))
            if r.exact then
                t.gain:SetText("+" .. math.floor(r.gain + 0.5) .. Hx.dim .. " Punkte · " .. TK.FocusTable(role)[plan.focus].name .. "|r")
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
    V.none:SetShown(#plan.ups == 0)
    TK.FocusRefresh()
    if role == "fury" and V.src and not TK.ROLES[role] then V.src:SetText("Liste: " .. TK.FuryListName()) end
    V.proj:SetText(TK.ProjText(plan.proj))

    -- Wohin?
    local maxG = plan.places[1] and math.max(1, plan.places[1].gain) or 1
    if plan.places[1] and plan.places[1].gain <= 0 then maxG = 1 end
    for i, r in ipairs(V.places) do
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
    for sid, b in pairs(V.doll) do
        local r = plan.res[sid]
        b.r = r
        local tex = GetInventoryItemTexture and GetInventoryItemTexture("player", sid)
        b.ic:SetTexture(tex or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        b.ic:SetDesaturated(not tex)
        local c = TK.RankColor(r and r.rank)
        T.Box(b, { 0, 0, 0, 0.4 }, { c[1], c[2], c[3], 1 })
    end
    V.mid:SetText(plan.bis .. Hx.dim .. "/" .. plan.all .. "|r")
    local cnt = { 0, 0, 0, 0, 0, 0 }
    for _, sid in ipairs(order) do
        local rr = plan.res[sid]
        local rk = (rr and not rr.skip) and rr.rank or -9
        if rk == -9 then
        elseif rk >= 5 then cnt[1] = cnt[1] + 1 elseif rk >= 4 then cnt[2] = cnt[2] + 1 elseif rk >= 3 then cnt[3] = cnt[3] + 1
        elseif rk >= 2 then cnt[4] = cnt[4] + 1 elseif rk >= 0 then cnt[5] = cnt[5] + 1 else cnt[6] = cnt[6] + 1 end
    end
    local LG = { { 5, "BiS" }, { 4, "sehr gut" }, { 3, "gut" }, { 2, "Option" }, { 0, "andere" }, { -1, "leer" } }
    local lines = {}
    for i, l in ipairs(LG) do
        if cnt[i] > 0 then lines[#lines + 1] = Hex(TK.RankColor(l[1])) .. cnt[i] .. "  " .. l[2] .. "|r" end
    end
    V.leg:SetText(table.concat(lines, "\n"))

    -- Bereit? (nur Tank-Themen)
    local R = TK.ROLES[role]
    local rd = (R and R.ready and R.ready(s)) or (role == "fury" and TK.FuryReady(s) or TK.Ready(s))
    for i, fs in ipairs(V.ready) do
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

-- Bausteine fuer die Klassen-Module
TK.W = { FS = FS, Cap = Cap, Clickable = Clickable, Bar = Bar, Hex = Hex, GOLD = GOLD,
    LEFT_W = LEFT_W, RX = RX, RW = RW, DOLL_L = DOLL_L, DOLL_R = DOLL_R, DOLL_B = DOLL_B }
