-- CBAS - Mara-Farm: Ansicht im CBAS-Fenster (Hauptreiter "Mara-Farm")
-- Oben: Lage (Schritt, Sperre, Gold/Std.) + Coach-Overlay-Knopf. Darunter drei Spalten:
-- Bereit-Check | Route (10 Schritte, anklickbar) | Schritt-Details mit Ausruestung je Boss.
-- Unten: Schalter (Overlay, Ton, Mitte-Warnung, Tooltip, Sperren).
local ADDON = ...
local ns = _G.CBAS
local M = ns.Mara
local UI = {}
M.UI = UI

local ICON = {
    [true] = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t",
    [false] = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14|t",
    maybe = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:14|t",
}

local function FS(p, font, col)
    local f = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if col then f:SetTextColor(col[1], col[2], col[3]) end
    f:SetJustifyH("LEFT")
    f:SetJustifyV("TOP")
    return f
end
local function Tip(w)
    w:EnableMouse(true)
    w:HookScript("OnEnter", function(self)
        local t = rawget(self, "_tipT")
        if not t then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(t, 1, 1, 1, 1, true)
        local b = rawget(self, "_tipB")
        local C = ns.T.C
        if b then GameTooltip:AddLine(b, C.dim[1], C.dim[2], C.dim[3], true) end
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
end
local function SetTip(w, t, b) rawset(w, "_tipT", t); rawset(w, "_tipB", b) end
local function Card(p, title)
    local T = ns.T
    local c = T.Card(p)
    c.cap = FS(c, "GameFontNormalSmall", T.C.accentHi)
    c.cap:SetPoint("TOPLEFT", 12, -9)
    c.cap:SetText(T.Upper(title))
    return c
end

function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C

    -- Kopf
    local hero = T.Card(p)
    self.hero = hero
    hero.icon = hero:CreateTexture(nil, "ARTWORK")
    hero.icon:SetSize(40, 40)
    hero.icon:SetPoint("TOPLEFT", 12, -12)
    hero.icon:SetTexture("Interface\\Icons\\INV_Misc_Gem_Diamond_02")
    hero.title = FS(hero, "GameFontHighlightLarge")
    hero.title:SetPoint("TOPLEFT", 62, -12)
    hero.sub = FS(hero, "GameFontDisableSmall")
    hero.sub:SetPoint("TOPLEFT", 62, -34)
    hero.right = FS(hero, "GameFontNormal", C.accentHi)
    hero.right:SetJustifyH("RIGHT")
    hero.right2 = FS(hero, "GameFontDisableSmall")
    hero.right2:SetJustifyH("RIGHT")
    hero.hud = T.Button(hero, "Coach-Overlay", 120, 24, "primary")
    hero.hud:SetScript("OnClick", function() M.HUD.Toggle(); UI:Refresh() end)
    hero.done = T.Button(hero, "Run fertig", 86, 20, "quiet")
    hero.done:SetScript("OnClick", function() M.FinishRun("von Hand"); UI:Refresh() end)
    hero.sess = T.Button(hero, "Sitzung neu", 90, 20, "quiet")
    hero.sess:SetScript("OnClick", function() M.SessionStart(false); UI:Refresh() end)
    if T.Tip then
        T.Tip(hero.hud, "Coach-Overlay", "Das kleine Fenster, das dich durch Maraudon führt. Geht in Maraudon von selbst auf.")
        T.Tip(hero.done, "Run fertig", "Den laufenden Run abschließen (z. B. wenn du vor Rotgrip resetten willst).")
        T.Tip(hero.sess, "Sitzung neu", "Gold/Stunde ab jetzt neu messen.")
    end

    -- Bereit-Check
    self.ready = Card(p, "Bereit-Check")
    self.ready.rows = {}
    -- Route
    self.route = Card(p, "Route")
    self.route.rows = {}
    for i, s in ipairs(M.STEPS) do
        local r = CreateFrame("Button", nil, self.route)
        r:SetHeight(22)
        r.bg = r:CreateTexture(nil, "BACKGROUND")
        r.bg:SetTexture(T.WHITE)
        r.bg:SetAllPoints()
        r.n = FS(r, "GameFontDisableSmall")
        r.n:SetPoint("LEFT", 6, 0)
        r.n:SetWidth(18)
        r.n:SetJustifyV("MIDDLE")
        r.t = FS(r, "GameFontHighlightSmall")
        r.t:SetPoint("LEFT", 26, 0)
        r.t:SetJustifyV("MIDDLE")
        r.t:SetWordWrap(false)
        r:SetScript("OnClick", function() UI.sel = i; UI:Refresh() end)
        self.route.rows[i] = r
    end
    self.route.auto = T.Button(self.route, "Folgen", 60, 18, "quiet")
    self.route.auto:SetScript("OnClick", function() UI.sel = nil; M.Auto(); UI:Refresh() end)
    if T.Tip then T.Tip(self.route.auto, "Folgen", "Die Ansicht folgt wieder deinem aktuellen Schritt.") end

    -- Schritt-Details
    local d = Card(p, "Schritt")
    self.det = d
    d.title = FS(d, "GameFontHighlightLarge")
    d.title:SetPoint("TOPLEFT", 12, -26)
    d.todo = FS(d, "GameFontNormal", C.accentHi)
    d.tips = FS(d, "GameFontHighlightSmall")
    d.tips:SetSpacing(3)
    d.gear = FS(d, "GameFontHighlightSmall", C.dim)
    d.gearState = FS(d, "GameFontHighlightSmall")
    d.video = FS(d, "GameFontDisableSmall")
    d.save = T.Button(d, "Aktuelle Ausrüstung merken", 180, 20, "normal")
    d.save:SetScript("OnClick", function()
        local s = UI:SelStep()
        if s.boss then M.SaveGear(s.boss); ns.Print("Mara: Ausrüstung für " .. M.BOSS[s.boss].short .. " gemerkt.") end
        UI:Refresh()
    end)
    d.equip = T.Button(d, "Anlegen", 80, 20, "quiet")
    d.equip:SetScript("OnClick", function()
        local s = UI:SelStep()
        if s.boss then local _, msg = M.EquipFor(s.boss); ns.Print("Mara: " .. msg) end
        UI:Refresh()
    end)
    d.here = T.Button(d, "Hier weitermachen", 130, 20, "quiet")
    d.here:SetScript("OnClick", function()
        local s = UI:SelStep()
        local cur = M.Step()
        M.Move(s.n - cur.n)
        UI:Refresh()
    end)
    if T.Tip then
        T.Tip(d.save, "Ausrüstung merken", "Leg an, was du für diesen Boss willst (Waffen + Schmuck), dann hier klicken. Das Overlay erinnert dich vorher und legt es per Knopf/Taste an.")
        T.Tip(d.here, "Hier weitermachen", "Setzt deinen Fortschritt auf diesen Schritt (Bosse davor gelten als erledigt).")
    end

    -- Fuss: Schalter
    local foot = T.Card(p)
    self.foot = foot
    foot.toggles = {}
    local TOG = {
        { "hudAuto", "Overlay in Maraudon", "Coach geht beim Betreten von selbst auf." },
        { "sound", "Warnton", "Ton bei roten Warnungen (Luffa, Trank, Adds, Luft)." },
        { "center", "Große Warnung", "Rote Warnungen zusätzlich groß in der Bildschirmmitte." },
        { "tooltip", "Mob-Tooltip", "Beim Drüberfahren: Rolle, Gefahr und Tipp für jeden Gegner in Maraudon." },
        { "locked", "Overlay fest", "Overlay lässt sich nicht mehr verschieben." },
    }
    for i, t in ipairs(TOG) do
        local cb = T.Toggle(foot, t[2], nil, function(c) M.db().set[t[1]] = c:GetChecked() and true or false; if t[1] == "hudAuto" then M.HUD.Auto() end end, 150)
        cb.key = t[1]
        if T.Tip then T.Tip(cb, t[2], t[3]) end
        foot.toggles[i] = cb
    end
    foot.limits = FS(foot, "GameFontDisableSmall")
    Tip(foot)

    -- jede Sekunde neu, solange die Ansicht offen ist (haengt am Panel -> laeuft sonst nicht)
    local acc = 0
    local tick = CreateFrame("Frame", nil, p)
    ns.TimeFrame(tick, "Mara-Ansicht")
    tick:SetScript("OnUpdate", function(_, dt)
        acc = acc + (dt or 0)
        if acc < 1 then return end
        acc = 0
        UI:Refresh()
    end)

    self:Layout(p:GetWidth(), p:GetHeight())
end

function UI:SelStep() return M.STEPS[self.sel or M.Step().n] end

function UI:Layout(w, h)
    if not self.panel then return end
    if not w or w < 300 then w = 860 end
    if not h or h < 300 then h = 545 end
    local pad, top = 12, -30
    local hero = self.hero
    hero:ClearAllPoints()
    hero:SetPoint("TOPLEFT", pad, top)
    hero:SetSize(w - 2 * pad, 64)
    hero.hud:ClearAllPoints(); hero.hud:SetPoint("TOPRIGHT", -12, -10)
    hero.sess:ClearAllPoints(); hero.sess:SetPoint("TOPRIGHT", -12, -38)
    hero.done:ClearAllPoints(); hero.done:SetPoint("RIGHT", hero.sess, "LEFT", -4, 0)
    hero.right:ClearAllPoints(); hero.right:SetPoint("TOPRIGHT", -146, -12)
    hero.right2:ClearAllPoints(); hero.right2:SetPoint("TOPRIGHT", -146, -32)

    local footH = 54
    local y = top - 64 - 8
    local colH = h + y - footH - 8 - 8
    local inner = w - 2 * pad - 16
    local w1 = math.floor(inner * 0.33)
    local w2 = math.floor(inner * 0.25)
    local w3 = inner - w1 - w2
    self.ready:ClearAllPoints(); self.ready:SetPoint("TOPLEFT", pad, y); self.ready:SetSize(w1, colH)
    self.route:ClearAllPoints(); self.route:SetPoint("TOPLEFT", self.ready, "TOPRIGHT", 8, 0); self.route:SetSize(w2, colH)
    self.det:ClearAllPoints(); self.det:SetPoint("TOPLEFT", self.route, "TOPRIGHT", 8, 0); self.det:SetSize(w3, colH)
    self.foot:ClearAllPoints(); self.foot:SetPoint("BOTTOMLEFT", pad, 8); self.foot:SetSize(w - 2 * pad, footH)
    self.w1, self.w2, self.w3, self.colH = w1, w2, w3, colH

    for i, r in ipairs(self.route.rows) do
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 6, -28 - (i - 1) * 24)
        r:SetWidth(w2 - 12)
        r.t:SetWidth(w2 - 40)
    end
    self.route.auto:ClearAllPoints(); self.route.auto:SetPoint("TOPRIGHT", -8, -6)

    local d = self.det
    local tw = w3 - 24
    for _, f in ipairs({ d.title, d.todo, d.tips, d.gear, d.gearState, d.video }) do f:SetWidth(tw) end

    local tx = 12
    for _, cb in ipairs(self.foot.toggles) do
        cb:ClearAllPoints(); cb:SetPoint("TOPLEFT", tx, -10)
        tx = tx + math.max(130, math.floor((w - 2 * pad - 24) / 6))
    end
    self.foot.limits:ClearAllPoints(); self.foot.limits:SetPoint("BOTTOMLEFT", 12, 8)
    self.foot.limits:SetWidth(w - 2 * pad - 24)
    self:Refresh()
end

function UI:ReadyRow(i)
    local R = self.ready.rows
    if R[i] then return R[i] end
    local r = CreateFrame("Frame", nil, self.ready)
    r:SetHeight(20)
    r.i = FS(r, "GameFontHighlightSmall")
    r.i:SetPoint("LEFT", 0, 0)
    r.i:SetWidth(18)
    r.t = FS(r, "GameFontHighlightSmall")
    r.t:SetPoint("LEFT", 20, 0)
    r.t:SetWordWrap(false)
    r.d = FS(r, "GameFontDisableSmall")
    r.d:SetJustifyH("RIGHT")
    r.d:SetPoint("RIGHT", 0, 0)
    r.d:SetWordWrap(false)
    Tip(r)
    R[i] = r
    return r
end

function UI:Refresh()
    if not self.panel or not self.panel:IsVisible() then return end
    local T = ns.T
    local Hx = T.HEX
    local C = T.C
    local cur = M.Step()
    local sel = self:SelStep()

    -- Kopf
    local bad, warn = M.ReadySummary()
    local lk = M.Lockout()
    local s = M.Session()
    local avg = M.AvgRun()
    self.hero.title:SetText("Maraudon-Farm" .. Hx.dim .. "  ·  " .. cur.n .. "/" .. #M.STEPS .. " " .. cur.title .. "|r")
    self.hero.sub:SetText(bad > 0 and (Hx.bad .. bad .. " Pflicht-Punkt" .. (bad > 1 and "e" or "") .. " offen im Bereit-Check|r")
        or (warn > 0 and (Hx.ok .. "Bereit|r" .. Hx.dim .. " · " .. warn .. " Hinweis" .. (warn > 1 and "e" or "") .. "|r") or (Hx.ok .. "Alles bereit|r")))
    self.hero.right:SetText((lk.left == 0 and (Hx.warn .. "Sperre: nächster Run in " .. M.Clock(lk.wait) .. "|r") or (lk.used .. " / " .. M.LOCK_MAX .. " Runs diese Stunde")))
    self.hero.right2:SetText(s and (M.Gold(s.gph) .. "/Std. · " .. s.runs .. " Runs · " .. M.Gold(s.gain) .. (avg and (" · Ø " .. M.Clock(avg) .. "/Run") or ""))
        or "Noch keine Sitzung · startet beim ersten Betreten")
    local hudOn = M.HUD.f and M.HUD.f:IsShown()
    self.hero.hud:SetText(hudOn and "Overlay aus" or "Coach-Overlay")

    -- Bereit-Check
    local list = M.Ready()
    local maxRows = math.max(4, math.floor((self.colH - 34) / 21))
    for i = 1, math.max(#self.ready.rows, math.min(#list, maxRows)) do
        local e = i <= maxRows and list[i]
        local r = e and self:ReadyRow(i) or self.ready.rows[i]
        if r then
            if not e then r:Hide() else
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", 12, -28 - (i - 1) * 21)
                r:SetWidth(self.w1 - 24)
                r.t:SetWidth(self.w1 * 0.52)
                r.d:SetWidth(self.w1 * 0.40)
                local icon = e.ok == true and ICON[true] or (e.ok == false and (e.need and ICON[false] or ICON.maybe) or ICON.maybe)
                r.i:SetText(icon)
                r.t:SetText(e.ok == false and e.need and (Hx.bad .. e.text .. "|r") or e.text)
                r.d:SetText(e.detail or "")
                SetTip(r, e.text, e.tip)
                r:Show()
            end
        end
    end

    -- Route
    local run = M.Cur()
    for i, r in ipairs(self.route.rows) do
        local st = M.STEPS[i]
        local done = i < cur.n
        r.n:SetText(i)
        local txt = st.title
        if st.kind == "boss" and run and run.k[st.boss] then txt = Hx.dim .. st.title .. "|r"
        elseif i == cur.n then txt = Hx.accent .. st.title .. "|r"
        elseif done then txt = Hx.dim .. st.title .. "|r" end
        r.t:SetText(txt)
        local a = (i == (self.sel or cur.n)) and 0.10 or (i == cur.n and 0.05 or 0)
        r.bg:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], a)
    end
    self.route.auto:SetShown(self.sel ~= nil)

    -- Details
    local d = self.det
    d.cap:SetText(T.Upper(sel.n == cur.n and "Jetzt" or ("Schritt " .. sel.n)))
    d.title:SetText(sel.title)
    d.todo:ClearAllPoints(); d.todo:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -6)
    d.todo:SetText(sel.todo)
    d.tips:ClearAllPoints(); d.tips:SetPoint("TOPLEFT", d.todo, "BOTTOMLEFT", 0, -8)
    local tips = {}
    for _, t in ipairs(sel.tips or {}) do tips[#tips + 1] = "· " .. t end
    d.tips:SetText(table.concat(tips, "\n"))
    d.gear:ClearAllPoints(); d.gear:SetPoint("TOPLEFT", d.tips, "BOTTOMLEFT", 0, -10)
    local hasBoss = sel.boss ~= nil
    d.gear:SetText(hasBoss and ("Ausrüstung: " .. (M.GEAR_HINT[sel.boss] or "")) or "")
    d.gearState:ClearAllPoints(); d.gearState:SetPoint("TOPLEFT", d.gear, "BOTTOMLEFT", 0, -6)
    if hasBoss then
        local diff = M.GearDiff(sel.boss)
        d.gearState:SetText(not diff and (Hx.dim .. "Noch nichts gemerkt.|r")
            or (#diff == 0 and (Hx.ok .. "Gemerkte Ausrüstung ist angelegt.|r")
            or (Hx.warn .. #diff .. " Teil" .. (#diff > 1 and "e" or "") .. " anders als gemerkt.|r")))
    else
        d.gearState:SetText("")
    end
    d.save:SetShown(hasBoss); d.equip:SetShown(hasBoss)
    d.save:ClearAllPoints(); d.save:SetPoint("TOPLEFT", d.gearState, "BOTTOMLEFT", 0, -8)
    d.equip:ClearAllPoints(); d.equip:SetPoint("LEFT", d.save, "RIGHT", 6, 0)
    d.video:ClearAllPoints(); d.video:SetPoint("BOTTOMLEFT", 12, 10)
    d.video:SetText(sel.video and ("Im Video: " .. sel.video) or "")
    d.here:SetShown(sel.n ~= cur.n)
    d.here:ClearAllPoints(); d.here:SetPoint("TOPRIGHT", -10, -22)

    -- Fuss
    local set = M.db().set
    for _, cb in ipairs(self.foot.toggles) do cb:SetChecked(set[cb.key] and true or false) end
    self.foot.limits:SetText(string.format("Grenzen: Verband unter %d %% · Trank unter %d %% · Schildwall/Letztes Gefecht unter %d %% · Luffa ab %d Stapeln · ändern: /crap mara luffa 8 (verband, trank, wall)",
        set.band, set.pot, set.wall, set.luffa))
    SetTip(self.foot, "Mara-Farm", "Tasten: Einstellungen > Tastaturbelegung > AddOns > CBAS Mara-Farm (Weiter, Zurück, Anlegen, Overlay).")
end

-- /crap mara [hud|luffa N|verband N|trank N|wall N|fertig|neu]
function M.Slash(rest)
    rest = (rest or ""):lower()
    local cmd, arg = rest:match("^(%S*)%s*(.-)$")
    local set = M.db().set
    local KEYS = { luffa = "luffa", verband = "band", trank = "pot", wall = "wall", hp = "minHP" }
    if cmd == "" then
        ns.Suite:Toggle("mara")
    elseif cmd == "hud" or cmd == "overlay" then
        M.HUD.Toggle()
    elseif KEYS[cmd] then
        local v = tonumber(arg)
        if v then set[KEYS[cmd]] = v; ns.Print("Mara: " .. cmd .. " = " .. v)
        else ns.Print("Mara: " .. cmd .. " ist " .. tostring(set[KEYS[cmd]]) .. " (ändern: /crap mara " .. cmd .. " <Zahl>)") end
    elseif cmd == "fertig" or cmd == "reset" then
        M.FinishRun("von Hand"); ns.Print("Mara: Run abgeschlossen.")
    elseif cmd == "neu" then
        M.SessionStart(false); ns.Print("Mara: Sitzung neu gestartet.")
    elseif cmd == "weiter" then CBAS_MaraNext()
    elseif cmd == "zurück" or cmd == "zurueck" then CBAS_MaraBack()
    else
        ns.Print("Mara: /crap mara [hud | weiter | zurück | fertig | neu | luffa N | verband N | trank N | wall N | hp N]")
    end
    if UI.panel then UI:Refresh() end
end

ns.Suite:RegisterModule({
    id = "mara",
    name = "Mara-Farm",
    icon = "Interface\\Icons\\INV_Misc_Gem_Diamond_02",
    desc = "Maraudon solo farmen (Krieger): Route, Boss-Hilfe, Bereit-Check, Gold pro Stunde",
    create = function(p) UI:Create(p) end,
    onShow = function() UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})


-- Befehle: /mara ... und /crap mara ... (der Kern kennt "mara" nicht -> hier vorschalten)
SLASH_CBASMARA1 = "/mara"
SlashCmdList["CBASMARA"] = function(msg) M.Slash(msg) end
do
    local orig = SlashCmdList["CBAS"]
    if orig then
        SlashCmdList["CBAS"] = function(msg)
            local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
            cmd = (cmd or ""):lower()
            if cmd == "mara" or cmd == "maraudon" or cmd == "farm" then return M.Slash(rest) end
            return orig(msg)
        end
    end
end
