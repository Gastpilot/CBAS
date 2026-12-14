-- CBAS Jaeger › Reichweitenring (seit 2.69.0, Spielerwunsch: "Kreis um meinen Char auf dem Boden – ich hab
-- Probleme, beim Hunter den Abstand zu halten, wo ich schiessen kann und wo nicht").
--
-- Echte Kreise auf dem Boden kann ein Addon nicht zeichnen (keine 3D-Welt-Grafik). Darum: ein flacher Ring
-- auf dem Bildschirm unter deinem Char, der die FARBE wechselt, sobald du ein angreifbares Ziel hast:
--   gruen  = Schussreichweite (Auto-Schuss trifft)
--   rot    = TOTZONE: zu nah zum Schiessen, zu weit fuer Nahkampf -> Schritt zurueck
--   gelb   = Nahkampf (Raptorstoss / Zurechtstutzen erreichbar)
--   grau   = zu weit weg
-- Quellen: IsSpellInRange fuer Auto-Schuss (75) und Raptorstoss (2973) / Zurechtstutzen (2974),
-- dazu CheckInteractDistance(…, 3) (~10 m) um Totzone und "zu weit" zu unterscheiden; liefert das Spiel das
-- (im Kampf) nicht, entscheidet der letzte Zustand (vorher Nahkampf/Totzone -> Totzone, sonst zu weit).
-- Leichtgewichtig: rechnet nur, solange ein angreifbares Ziel da ist, 10x pro Sekunde, sonst gar nicht.
-- 2.69.3: Eichen 1:1 in der Draufsicht (/crap ring eichen), Zoom-Ausgleich ueber GetCameraZoom.
-- 2.69.2: Radar im Massstab 5/8/35/40 m + weisser Mob-Ring (geschaetzter Abstand, live).
-- 2.69.1: drei Ringe (Nahkampf/Totzone/Schuss), aktive Zone hell; Standard an den Fuessen (CENTER 0/-165).
-- Schalter: Cockpit › Features › Kampf (settings.hunterRing, nil = an). /crap ring [an|aus|verschieben|groesse N|zurueck]
local ADDON = ...
local ns = _G.CBAS
local S = ns.S
local RG = {}
ns.HunterRing = RG

local TEX = "Interface\\AddOns\\CBAS\\Media\\Ring"
local SHOT, MELEE1, MELEE2 = 75, 2973, 2974
-- Radar im Massstab (2.69.2, Spielerwunsch: "als Massstab verwenden, live sehen, wie der Mob meine Grenze
-- ueberschreitet"): Ringe proportional zu 5 / 8 / 35 m, Aussenrand = RG.MAXD m. Dazu ein weisser Ring fuer den
-- Mob, der den geschaetzten Abstand zeigt und beim Naeherkommen schrumpft.
-- Grenze: WoW gibt Addons keinen echten Abstand zu Gegnern und keine Projektion auf den Boden. Der Abstand ist
-- eine Stufe aus Faehigkeits-Reichweiten (5, 8, 35, 100 m) und CheckInteractDistance (~10, ~11, 28 m; die
-- liefert das Spiel nur ausserhalb des Kampfs - also genau beim Anlaufen).
RG.MAXD = 40
RG.ZONES = { { st = "melee", d = 5 }, { st = "dead", d = 8 }, { st = "ok", d = 35 } }
for _, z in ipairs(RG.ZONES) do z.k = z.d / RG.MAXD end
local MARK = 1130    -- Mal des Jaegers: 100 m, ohne Mindestreichweite
RG.STATES = {
    ok    = { c = { 0.30, 0.95, 0.40 }, text = "Schussreichweite" },
    dead  = { c = { 1.00, 0.22, 0.22 }, text = "TOTZONE – Schritt zurück!" },
    melee = { c = { 1.00, 0.82, 0.15 }, text = "Nahkampf" },
    far   = { c = { 0.60, 0.62, 0.66 }, text = "Zu weit weg" },
}

local function Cfg() return ns.db.settings end
function RG.On() return ns.db and Cfg().hunterRing ~= false end
function RG.IsHunter()
    if not UnitClass then return false end
    local ok, _, file = pcall(UnitClass, "player")
    return ok and S(file) == "HUNTER"
end

---------------------------------------------------------------------------
-- Reichweite
---------------------------------------------------------------------------
local names = {}
local function SpellName(id)
    if names[id] ~= nil then return names[id] or nil end
    local n
    if C_Spell and C_Spell.GetSpellName then local ok, v = pcall(C_Spell.GetSpellName, id); n = ok and S(v) end
    if not n and GetSpellInfo then local ok, v = pcall(GetSpellInfo, id); n = ok and S(v) end
    names[id] = n or false
    return n
end

-- true / false / nil (unbekannt)
local function InRange(id, unit)
    local n = SpellName(id)
    if C_Spell and C_Spell.IsSpellInRange then
        local ok, v = pcall(C_Spell.IsSpellInRange, n or id, unit)
        v = ok and S(v)
        if v ~= nil then return v == true or v == 1 end
    end
    if n and IsSpellInRange then
        local ok, v = pcall(IsSpellInRange, n, unit)
        v = ok and S(v)
        if v ~= nil then return v == 1 or v == true end
    end
    return nil
end
RG.InRange = InRange

local function Close(unit)
    if not CheckInteractDistance then return nil end
    local ok, v = pcall(CheckInteractDistance, unit, 3)
    v = ok and S(v)
    if v == nil then return nil end
    return v and true or false
end

-- CheckInteractDistance: 3 = ~10 m, 2 = ~11 m, 4 = 28 m -> true/false/nil
local function Within(unit, i)
    if not CheckInteractDistance then return nil end
    local ok, v = pcall(CheckInteractDistance, unit, i)
    v = ok and S(v)
    if v == nil then return nil end
    return v and true or false
end

-- Abstandsstufe zum Ziel: lo, hi in Metern (hi nil = weiter als lo)
function RG.Band(unit, st)
    unit = unit or "target"
    if st == "melee" then return 0, 5 end
    if st == "dead" then return 5, 8 end
    if st == "ok" then
        local w10, w11, w28 = Within(unit, 3), Within(unit, 2), Within(unit, 4)
        if w10 then return 8, 10 end
        if w11 then return 10, 11 end
        if w28 then return 11, 28 end
        if w28 == false then return 28, 35 end
        return 8, 35
    end
    local m = InRange(MARK, unit)
    if m == false then return 100, nil end
    return 35, 100
end

function RG.HasTarget()
    if not (UnitExists and S(UnitExists("target"))) then return false end
    if UnitIsDead and S(UnitIsDead("target")) then return false end
    return UnitCanAttack and S(UnitCanAttack("player", "target")) and true or false
end

local last = "far"
function RG.State(unit)
    unit = unit or "target"
    local shot = InRange(SHOT, unit)
    if shot then last = "ok"; return "ok" end
    local melee = InRange(MELEE1, unit)
    if melee == nil then melee = InRange(MELEE2, unit) end
    if melee then last = "melee"; return "melee" end
    local close = Close(unit)
    local st
    if close == true then st = "dead"
    elseif close == false then st = "far"
    elseif shot == false and (last == "melee" or last == "dead") then st = "dead"
    else st = "far" end
    last = st
    return st
end
function RG.ResetLast() last = "far" end

---------------------------------------------------------------------------
-- Anzeige
---------------------------------------------------------------------------
local f
function RG.Frame()
    if f then return f end
    f = CreateFrame("Frame", "CBASHunterRing", UIParent)
    f:SetFrameStrata("BACKGROUND")
    f:SetClampedToScreen(true)
    f:EnableMouse(false)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) s:StartMoving() end)
    f:SetScript("OnDragStop", function(s)
        s:StopMovingOrSizing()
        local cx, cy = s:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if cx and ux then Cfg().hunterRingPos = { math.floor(cx - ux + 0.5), math.floor(cy - uy + 0.5) } end
        RG.Place()
    end)
    -- drei Ringe wie ein Radar (2.69.1, Spielerwunsch "mehrere Ringe, um alles zu sehen"):
    -- innen Nahkampf (gelb), Mitte Totzone (rot), aussen Schussreichweite (gruen).
    -- Der Ring der Zone, in der das Ziel gerade ist, leuchtet; die anderen bleiben schwach sichtbar.
    f.rings = {}
    for _, z in ipairs(RG.ZONES) do
        local t = f:CreateTexture(nil, "ARTWORK")
        t:SetPoint("CENTER")
        t:SetTexture(TEX)
        t.zone = z
        f.rings[z.st] = t
    end
    f.ring = f.rings.ok
    -- Mob-Ring: weiss, zeigt den geschaetzten Abstand
    local mk = f:CreateTexture(nil, "OVERLAY")
    mk:SetPoint("CENTER")
    mk:SetTexture(TEX)
    mk:SetVertexColor(1, 1, 1, 0.95)
    f.mob = mk
    f.mr = 1
    local lbl = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lbl:SetPoint("TOP", f, "BOTTOM", 0, -2)
    local fnt, size = lbl:GetFont()
    if fnt then lbl:SetFont(fnt, size or 13, "OUTLINE") end
    f.label = lbl
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("BOTTOM", f, "TOP", 0, 20)
    hint:SetText("Ring ziehen, dann /crap ring verschieben zum Festmachen")
    hint:Hide()
    f.hint = hint
    -- Totzone: Ring pulsiert
    local t = f.rings.dead
    local ag = t.CreateAnimationGroup and t:CreateAnimationGroup()
    if ag then
        ag:SetLooping("BOUNCE")
        local a = ag:CreateAnimation("Alpha")
        a:SetFromAlpha(1); a:SetToAlpha(0.35); a:SetDuration(0.35)
        f.pulse = ag
    end
    local acc = 0
    f:SetScript("OnUpdate", function(_, dt)
        acc = acc + (dt or 0)
        if acc < 0.1 then return end
        acc = 0
        pcall(RG.Update)
    end)
    f:Hide()
    RG.Place()
    return f
end

-- Massstab (2.69.3, Spielerwunsch "100 % = 1:1 der Spielwelt, geeicht in der Draufsicht"):
-- hunterRingK = Bildpunkte je Meter * Kamera-Abstand (aus dem Eichen). Von oben ist ein Bodenkreis ein Kreis,
-- seine Groesse haengt nur am Kamera-Abstand -> Bildpunkte je Meter = K / GetCameraZoom().
-- hunterRingAspect = Hoehe/Breite (1 = reine Draufsicht; flacher bei schraeger Kamera).
local function Zoom()
    if not GetCameraZoom then return nil end
    local ok, z = pcall(GetCameraZoom)
    z = ok and S(z)
    if type(z) ~= "number" or z < 0.5 then return nil end
    return z
end
RG.Zoom = Zoom

function RG.PxPerYard()
    local c = Cfg()
    if not c.hunterRingK then return nil end
    local z = (c.hunterRingZoom ~= false) and Zoom() or nil
    local zc = c.hunterRingKZoom or z or 1
    return c.hunterRingK / (z or zc) * ((c.hunterRingSize or 100) / 100)
end

function RG.Resize()
    if not f then return end
    local c = Cfg()
    local w, h
    local ppy = RG.PxPerYard()
    if ppy then
        w = math.floor(2 * RG.MAXD * ppy + 0.5)
        h = math.floor(w * (c.hunterRingAspect or 1) + 0.5)
    else
        local sc = (c.hunterRingSize or 100) / 100
        w = math.floor(360 * sc)
        h = math.floor(w * (c.hunterRingAspect or 0.42))   -- ungeeicht: flach wie Kreise auf dem Boden
    end
    w, h = math.max(40, math.min(4000, w)), math.max(10, math.min(4000, h))
    if f.w == w and f.h == h then return end
    f:SetSize(w, h)
    for _, z in ipairs(RG.ZONES) do
        local t = f.rings[z.st]
        t:SetSize(math.floor(w * z.k), math.floor(h * z.k))
    end
    f.w, f.h = w, h
    RG.SizeMob()
end

function RG.Place()
    if not f then return end
    local c = Cfg()
    f.w = nil
    RG.Resize()
    f:ClearAllPoints()
    local p = c.hunterRingPos
    -- Standard: Mitte der Ringe auf Hoehe der Fuesse (2.69.1; vorher -95 = Huefte)
    f:SetPoint("CENTER", UIParent, "CENTER", p and p[1] or 0, p and p[2] or -165)
end

-- Mob-Ring auf Radius r (Anteil 0..1 von RG.MAXD), weich nachgefuehrt
function RG.SizeMob()
    if not (f and f.mob and f.w) then return end
    local r = math.max(0.04, math.min(1, f.mr or 1))
    f.mob:SetSize(math.max(6, math.floor(f.w * r)), math.max(3, math.floor(f.h * r)))
end

local function BandText(lo, hi)
    if not lo then return "" end
    if not hi then return "über " .. lo .. " m" end
    if lo == 0 then return "unter " .. hi .. " m" end
    return lo .. "–" .. hi .. " m"
end
RG.BandText = BandText

function RG.Paint(st)
    local s = RG.STATES[st] or RG.STATES.far
    for _, z in ipairs(RG.ZONES) do
        local zc = RG.STATES[z.st].c
        local active = (z.st == st)
        f.rings[z.st]:SetVertexColor(zc[1], zc[2], zc[3], active and 1 or (st == "far" and 0.18 or 0.28))
    end
    local lo, hi = RG.Band("target", st)
    if RG.unlocked then lo, hi = nil, nil end
    local goal
    if lo then
        local mid = hi and (lo + hi) / 2 or RG.MAXD
        if lo >= 35 then mid = RG.MAXD end
        goal = math.min(RG.MAXD, mid) / RG.MAXD
    end
    if goal then
        f.mr = (f.mr or goal) + (goal - (f.mr or goal)) * 0.5
        if math.abs(f.mr - goal) < 0.005 then f.mr = goal end
        RG.SizeMob()
        f.mob:SetShown(true)
        f.mob:SetAlpha((lo >= 35) and 0.45 or 0.95)
    else
        f.mob:Hide()
    end
    RG.band = lo and BandText(lo, hi) or nil
    f.label:SetText(s.text .. (RG.band and ("  ·  " .. RG.band) or ""))
    f.label:SetTextColor(s.c[1], s.c[2], s.c[3])
    if f.pulse then
        if st == "dead" then if not f.pulse:IsPlaying() then f.pulse:Play() end
        elseif f.pulse:IsPlaying() then f.pulse:Stop() end
    end
    if st ~= RG.cur and st == "dead" and Cfg().hunterRingSound and PlaySound and SOUNDKIT then
        pcall(PlaySound, SOUNDKIT.RAID_WARNING or 8959, "Master")
    end
    RG.cur = st
end

function RG.Update()
    if not f then return end
    RG.Resize()                                   -- Zoom-Ausgleich (billig: nur bei Aenderung)
    if RG.calib then RG.CalibTick(); return end
    if RG.unlocked then RG.Paint("ok"); return end
    if not (RG.On() and RG.IsHunter() and RG.HasTarget()) then
        f:Hide(); RG.cur = nil; RG.ResetLast(); f.mr = 1
        return
    end
    RG.Paint(RG.State("target"))
end

function RG.Check()
    if not ns.db then return end
    local show = RG.unlocked or RG.calib or (RG.On() and RG.IsHunter() and RG.HasTarget())
    if show then RG.Frame():Show(); pcall(RG.Update)
    elseif f then f:Hide(); RG.cur = nil; RG.ResetLast() end
end

---------------------------------------------------------------------------
-- Eichen in der Draufsicht
---------------------------------------------------------------------------
function RG.CalibTick()
    -- Ringe zeigen den Zustand des Ziels; genau beim Wechsel auf "Schussreichweite" (35 m) ein Signal
    local st = RG.HasTarget() and RG.State("target") or "far"
    if st == "ok" and RG.calibLast ~= "ok" and RG.calibLast ~= nil then
        if PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master") end
        if RaidNotice_AddMessage and RaidWarningFrame then
            pcall(RaidNotice_AddMessage, RaidWarningFrame, "JETZT 35 m – stehen bleiben und grünen Ring an den Mob drehen", { r = 0.3, g = 1, b = 0.4 })
        end
    end
    RG.calibLast = st
    RG.Paint(st == "far" and "ok" or st)
    local c = Cfg()
    f.label:SetText(string.format("EICHEN · Mausrad = Größe · Umschalt+Mausrad = Neigung (%d %%) · ziehen = Mitte · /crap ring eichen = fertig",
        math.floor((c.hunterRingAspect or 1) * 100 + 0.5)))
end

function RG.OnWheel(d)
    if not RG.calib then return end
    local c = Cfg()
    if IsShiftKeyDown and IsShiftKeyDown() then
        c.hunterRingAspect = math.max(0.15, math.min(1, (c.hunterRingAspect or 1) + (d > 0 and 0.02 or -0.02)))
    else
        -- Groesse: K so aendern, dass der Ring 2 % groesser/kleiner wird
        local z = Zoom() or 1
        if not c.hunterRingK then
            local w = f and f.w or 360
            c.hunterRingK = (w / (2 * RG.MAXD)) * z
            c.hunterRingKZoom = z
        end
        c.hunterRingK = c.hunterRingK * (d > 0 and 1.02 or 1 / 1.02)
        c.hunterRingSize = nil
    end
    f.w = nil
    RG.Resize()
end

function RG.Calibrate()
    local fr = RG.Frame()
    local c = Cfg()
    if not RG.calib then
        RG.calib, RG.calibLast = true, nil
        if not c.hunterRingK then
            local z = Zoom() or 1
            c.hunterRingK = ((fr.w or 360) / (2 * RG.MAXD)) * z
            c.hunterRingKZoom = z
            c.hunterRingAspect = c.hunterRingAspect or 1
        end
        fr:EnableMouse(true)
        fr:EnableMouseWheel(true)
        fr:SetScript("OnMouseWheel", function(_, d) RG.OnWheel(d) end)
        fr.hint:SetText("Kamera ganz nach oben (Draufsicht) · Mob anvisieren · langsam hinlaufen bis zum Signal")
        fr.hint:Show()
        ns.Print("Eichen: Kamera ganz nach oben drehen, so dass du von oben auf deinen Char schaust. Mob anvisieren, langsam aus der Ferne hinlaufen. Beim Signal (genau 35 m) stehen bleiben und mit dem Mausrad über den Ringen den GRÜNEN Ring genau an den Mob drehen. Umschalt+Mausrad = Neigung (100 % = rund). Ziehen = Mitte auf deinen Char. Fertig: /crap ring eichen")
    else
        RG.calib = false
        fr:EnableMouse(RG.unlocked and true or false)
        fr:EnableMouseWheel(false)
        fr.hint:SetText("Ring ziehen, dann /crap ring verschieben zum Festmachen")
        fr.hint:SetShown(RG.unlocked and true or false)
        local z = Zoom()
        ns.Print(string.format("Geeicht: %.1f Bildpunkte je Meter bei Kamera-Abstand %s. Zoom-Ausgleich %s.",
            RG.PxPerYard() or 0, z and string.format("%.1f", z) or "?", c.hunterRingZoom == false and "aus" or "an"))
    end
    RG.Check()
end

function RG.SetEnabled(v)
    if v then Cfg().hunterRing = nil else Cfg().hunterRing = false end
    RG.Check()
end

function RG.Slash(rest)
    rest = (rest or ""):lower()
    local c = Cfg()
    local n = tonumber(rest:match("(%d+)"))
    if rest == "an" or rest == "on" then RG.SetEnabled(true); ns.Print("Reichweitenring an.")
    elseif rest == "aus" or rest == "off" then RG.SetEnabled(false); ns.Print("Reichweitenring aus.")
    elseif rest:find("^versch") or rest == "move" then
        RG.unlocked = not RG.unlocked
        local fr = RG.Frame()
        fr:EnableMouse(RG.unlocked)
        fr.hint:SetShown(RG.unlocked)
        ns.Print(RG.unlocked and "Ring frei: mit der Maus unter deinen Char ziehen, dann nochmal /crap ring verschieben." or "Ring festgemacht.")
        RG.Check()
    elseif rest:find("^gr") and n then
        c.hunterRingSize = math.max(50, math.min(250, n))
        RG.Place(); ns.Print("Ringgröße " .. c.hunterRingSize .. " %.")
    elseif rest:find("^zur") or rest == "reset" then
        c.hunterRingPos, c.hunterRingSize = nil, nil   -- Eichung bleibt (/crap ring vergiss loescht sie)
        RG.Place(); ns.Print("Ring wieder in der Mitte unter dem Char, Größe 100 %.")
    elseif rest:find("^eich") then
        RG.Calibrate()
    elseif rest:find("^zoom") then
        if rest:find("aus") or rest:find("off") then c.hunterRingZoom = false else c.hunterRingZoom = nil end
        if f then f.w = nil; RG.Resize() end
        ns.Print("Zoom-Ausgleich " .. (c.hunterRingZoom == false and "aus: Ringe bleiben gleich groß, egal wie weit du zoomst." or "an: Ringe wachsen und schrumpfen mit dem Kamera-Zoom."))
    elseif rest:find("^ungeeicht") or rest:find("^vergiss") then
        c.hunterRingK, c.hunterRingKZoom, c.hunterRingAspect = nil, nil, nil
        RG.Place(); ns.Print("Eichung gelöscht – wieder flacher Radar ohne Maßstab.")
    elseif rest:find("^ton") then
        c.hunterRingSound = not c.hunterRingSound
        ns.Print("Warnton bei Totzone " .. (c.hunterRingSound and "an." or "aus."))
    else
        ns.Print("Reichweitenring (Jäger): /crap ring an|aus · eichen (1:1 in der Draufsicht) · zoom an|aus · vergiss · verschieben · groesse 50-250 · zurueck · ton. Grün = schießen, rot = Totzone, gelb = Nahkampf, grau = zu weit.")
    end
end

function RG.StatusText()
    local H = ns.T.HEX
    if not RG.On() then return H.dim .. "Aus|r" end
    if not RG.IsHunter() then return H.ok .. "An|r" .. H.dim .. " – erscheint nur bei deinen Jägern|r" end
    return H.ok .. "An|r" .. H.dim .. " – sobald du ein Ziel hast, das du angreifen kannst|r"
end

if ns.Feature then
    ns.Feature({
        id = "hunterRing", group = "Kampf", new = true,
        name = "Reichweitenring (Jäger)", icon = "Interface\\Icons\\Ability_Hunter_SniperShot",
        desc = "Flacher Ring unter deinem Char, sobald du ein Ziel hast: grün = schießen, rot = Totzone (zu nah), gelb = Nahkampf, grau = zu weit.",
        get = function() return RG.On() end,
        set = function(v) RG.SetEnabled(v) end,
        more = { label = "Verschieben ›", fn = function() RG.Slash("verschieben") end },
        status = function() return RG.StatusText() end,
    })
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_TARGET_CHANGED", "UNIT_FLAGS", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ns.TimeFrame(ev, "Jäger-Ring")
ev:SetScript("OnEvent", function(_, event, unit)
    if ns.Off(event) then return end
    if event == "UNIT_FLAGS" and unit ~= "target" then return end
    if event == "PLAYER_TARGET_CHANGED" then RG.ResetLast(); if f then f.mr = 1 end end
    pcall(RG.Check)
end)
