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
-- 2.69.1: drei Ringe (Nahkampf/Totzone/Schuss), aktive Zone hell; Standard an den Fuessen (CENTER 0/-165).
-- Schalter: Cockpit › Features › Kampf (settings.hunterRing, nil = an). /crap ring [an|aus|verschieben|groesse N|zurueck]
local ADDON = ...
local ns = _G.CBAS
local S = ns.S
local RG = {}
ns.HunterRing = RG

local TEX = "Interface\\AddOns\\CBAS\\Media\\Ring"
local SHOT, MELEE1, MELEE2 = 75, 2973, 2974
-- Ringe von innen nach aussen: Anteil an der Gesamtbreite
RG.ZONES = { { st = "melee", k = 0.36 }, { st = "dead", k = 0.62 }, { st = "ok", k = 1.0 } }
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

function RG.Place()
    if not f then return end
    local c = Cfg()
    local sc = (c.hunterRingSize or 100) / 100
    local w = math.floor(260 * sc)
    local h = math.floor(w * 0.42)          -- flach wie Kreise auf dem Boden
    f:SetSize(w, h)
    for _, z in ipairs(RG.ZONES) do
        local t = f.rings[z.st]
        t:SetSize(math.floor(w * z.k), math.floor(h * z.k))
    end
    f:ClearAllPoints()
    local p = c.hunterRingPos
    -- Standard: Mitte der Ringe auf Hoehe der Fuesse (2.69.1; vorher -95 = Huefte)
    f:SetPoint("CENTER", UIParent, "CENTER", p and p[1] or 0, p and p[2] or -165)
end

function RG.Paint(st)
    local s = RG.STATES[st] or RG.STATES.far
    for _, z in ipairs(RG.ZONES) do
        local zc = RG.STATES[z.st].c
        local active = (z.st == st)
        f.rings[z.st]:SetVertexColor(zc[1], zc[2], zc[3], active and 1 or (st == "far" and 0.18 or 0.28))
    end
    f.label:SetText(s.text)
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
    if RG.unlocked then RG.Paint("ok"); return end
    if not (RG.On() and RG.IsHunter() and RG.HasTarget()) then
        f:Hide(); RG.cur = nil; RG.ResetLast()
        return
    end
    RG.Paint(RG.State("target"))
end

function RG.Check()
    if not ns.db then return end
    local show = RG.unlocked or (RG.On() and RG.IsHunter() and RG.HasTarget())
    if show then RG.Frame():Show(); pcall(RG.Update)
    elseif f then f:Hide(); RG.cur = nil; RG.ResetLast() end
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
        c.hunterRingPos, c.hunterRingSize = nil, nil
        RG.Place(); ns.Print("Ring wieder in der Mitte unter dem Char, Größe 100 %.")
    elseif rest:find("^ton") then
        c.hunterRingSound = not c.hunterRingSound
        ns.Print("Warnton bei Totzone " .. (c.hunterRingSound and "an." or "aus."))
    else
        ns.Print("Reichweitenring (Jäger): /crap ring an|aus · verschieben · groesse 50-250 · zurueck · ton. Grün = schießen, rot = Totzone, gelb = Nahkampf, grau = zu weit.")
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
    if event == "PLAYER_TARGET_CHANGED" then RG.ResetLast() end
    pcall(RG.Check)
end)
