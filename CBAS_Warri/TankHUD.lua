-- CBAS - Warri: Tank-Overlay (kleines Fenster auf dem Bildschirm)
-- Zeigt live: Schildblock (laeuft / bereit / Abklingzeit, Ladungen), Rache (ausgeloest?),
-- Schildschlag, am Ziel: Ruestung zerreissen (Stapel + Restzeit), Donnerknall, Demoralisierungsruf,
-- dazu die Notfall-Faehigkeiten. Nur in Tank-Skillung.
-- Werte kommen aus Auren/Abklingzeiten des Spiels; sind sie im Kampf gesperrt ("secret"),
-- rechnet das Overlay mit den eigenen Zaubern (UNIT_SPELLCAST_SUCCEEDED) und der Grund-Abklingzeit.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local H = {}
TK.HUD = H
local S = ns.S

-- Zauber (Classic-IDs, Rang 1; Abfragen laufen ueber den Namen -> alle Raenge)
H.SPELLS = {
    block  = { id = 2565,  dur = 7,  label = "Schildblock" },
    revenge = { id = 6572, label = "Rache" },
    slam   = { id = 23922, label = "Schildschlag" },
    sunder = { id = 7386,  dur = 30, label = "Rüstung zerr.", target = true },
    clap   = { id = 6343,  dur = 30, label = "Donnerknall", target = true },
    demo   = { id = 1160,  dur = 30, label = "Demo-Ruf", target = true },
    stand  = { id = 12975, label = "Letztes Gefecht" },
    wall   = { id = 871,   label = "Schildwall" },
}
H.ORDER = { "block", "revenge", "slam", "sunder", "clap", "demo" }

local W, ROW = 214, 20

function H.db()
    local t = TK.db()
    t.hud = t.hud or {}
    local h = t.hud
    if h.on == nil then h.on = true end
    if h.combatOnly == nil then h.combatOnly = false end
    return h
end

local function now() return GetTime and GetTime() or 0 end

local nameCache = {}
local function SpellName(sp)
    if nameCache[sp.id] ~= nil then return nameCache[sp.id] or nil end
    local n
    if C_Spell and C_Spell.GetSpellName then local ok, v = pcall(C_Spell.GetSpellName, sp.id); n = ok and v or nil end
    if not n and GetSpellInfo then local ok, v = pcall(GetSpellInfo, sp.id); n = ok and v or nil end
    nameCache[sp.id] = n or false
    return n
end

local knownT, known = -99, {}
local function Known(sp)
    local t = now()
    if t - knownT > 10 then known = {}; knownT = t end
    if known[sp.id] ~= nil then return known[sp.id] end
    local n = SpellName(sp)
    local k = false
    if n then
        if C_Spell and C_Spell.GetSpellInfo then local ok, v = pcall(C_Spell.GetSpellInfo, n); k = ok and v ~= nil end
        if not k and GetSpellInfo then local ok, v = pcall(GetSpellInfo, n); k = ok and v ~= nil end
    end
    if not k and IsPlayerSpell then local ok, v = pcall(IsPlayerSpell, sp.id); k = ok and v and true or false end
    known[sp.id] = k
    return k
end

-- Aura (Spieler oder Ziel) per Name: Restzeit, Gesamtdauer, Stapel
local function Aura(unit, name, filter)
    if not name then return nil end
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, a = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, filter)
        if ok then
            if not a then return false end
            local exp, dur = S(a.expirationTime), S(a.duration)
            local st = S(a.applications) or S(a.charges)
            if exp == nil and dur == nil then return nil end   -- gesperrt
            return true, exp, dur, st
        end
    end
    for i = 1, 40 do
        local a
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local ok, v = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
            a = ok and v or nil
        end
        if not a then break end
        local n = S(a.name)
        if n == nil then return nil end
        if n == name then return true, S(a.expirationTime), S(a.duration), S(a.applications) end
    end
    return false
end

-- Abklingzeit: Rest in Sekunden (0 = bereit), nil = unbekannt
local lastCast = {}
local function Cooldown(sp)
    local n = SpellName(sp)
    if not n then return nil end
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, cd = pcall(C_Spell.GetSpellCooldown, n)
        if ok and type(cd) == "table" then
            local st, du = S(cd.startTime), S(cd.duration)
            if st and du then
                if du <= 1.6 then return 0 end           -- nur globale Abklingzeit
                return math.max(0, st + du - now())
            end
        end
    elseif GetSpellCooldown then
        local ok, st, du = pcall(GetSpellCooldown, n)
        st, du = S(st), S(du)
        if ok and st and du then
            if du <= 1.6 then return 0 end
            return math.max(0, st + du - now())
        end
    end
    -- Ersatz: eigener Zauber + Grund-Abklingzeit
    local t = lastCast[sp.id]
    if t then
        local base = GetSpellBaseCooldown and select(2, pcall(GetSpellBaseCooldown, sp.id))
        base = (type(base) == "number" and base > 0) and base / 1000 or nil
        if base then return math.max(0, t + base - now()) end
    end
    return nil
end

local function Usable(sp)
    local n = SpellName(sp)
    if not n then return nil end
    local f = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
    if not f then return nil end
    local ok, u = pcall(f, n)
    if not ok then return nil end
    return S(u)
end

local function Fmt(sec)
    if sec >= 60 then return string.format("%d:%02d", math.floor(sec / 60), math.floor(sec % 60)) end
    if sec >= 10 then return string.format("%d s", math.floor(sec)) end
    return (string.format("%.1f s", sec):gsub("%.", ","))
end

---------------------------------------------------------------------------
-- Rahmen
---------------------------------------------------------------------------
function H:Build()
    if self.f then return end
    local T = ns.T
    local C = T.C
    local f = CreateFrame("Frame", "CBASTankHUD", UIParent)
    f:SetSize(W, 22 + #H.ORDER * ROW + 18)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    T.Box(f, { 0.05, 0.055, 0.07, 0.82 }, C.line)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) if not H.db().locked or IsShiftKeyDown() then s:StartMoving() end end)
    f:SetScript("OnDragStop", function(s)
        s:StopMovingOrSizing()
        local p, _, rp, x, y = s:GetPoint()
        H.db().pos = { p, rp, x, y }
    end)
    local pos = H.db().pos
    if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER", UIParent, "CENTER", 260, -120) end
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("TOPLEFT", 8, -6)
    title:SetText(T.Upper("Tank"))
    title:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPRIGHT", -8, -6)
    self.hint = hint
    self.rows = {}
    for i, key in ipairs(H.ORDER) do
        local sp = H.SPELLS[key]
        local r = CreateFrame("Frame", nil, f)
        r:SetSize(W - 12, ROW - 2)
        r:SetPoint("TOPLEFT", 6, -20 - (i - 1) * ROW)
        r.ic = r:CreateTexture(nil, "ARTWORK")
        r.ic:SetSize(ROW - 4, ROW - 4)
        r.ic:SetPoint("LEFT", 0, 0)
        r.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(T.WHITE)
        bg:SetPoint("TOPLEFT", ROW, 0)
        bg:SetPoint("BOTTOMRIGHT")
        bg:SetVertexColor(1, 1, 1, 0.05)
        r.bar = r:CreateTexture(nil, "BORDER")
        r.bar:SetTexture(T.WHITE)
        r.bar:SetPoint("TOPLEFT", ROW, 0)
        r.bar:SetPoint("BOTTOMLEFT", ROW, 0)
        r.barW = W - 12 - ROW
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.name:SetPoint("LEFT", ROW + 4, 0)
        r.name:SetText(sp.label)
        r.val = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.val:SetPoint("RIGHT", -4, 0)
        r.sp = sp
        r.key = key
        self.rows[i] = r
    end
    local foot = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    foot:SetPoint("BOTTOMLEFT", 8, 5)
    foot:SetPoint("BOTTOMRIGHT", -8, 5)
    foot:SetJustifyH("LEFT")
    foot:SetWordWrap(false)
    self.foot = foot
    local acc = 0
    ns.TimeFrame(f, "TankHUD Anzeige")
    f:SetScript("OnUpdate", function(_, el)
        acc = acc + (el or 0)
        if acc >= 0.1 then acc = 0; H:Update() end
    end)
    self.f = f
    f:Hide()
end

local function SetBar(r, frac, col, alpha)
    frac = math.max(0, math.min(1, frac or 0))
    if frac < 0.01 then r.bar:Hide() else r.bar:Show(); r.bar:SetWidth(r.barW * frac) end
    r.bar:SetVertexColor(col[1], col[2], col[3], alpha or 0.55)
end

function H:Update()
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local shown = 0
    local hasTarget = UnitExists and UnitExists("target") and UnitCanAttack and UnitCanAttack("player", "target")
    for _, r in ipairs(self.rows) do
        local sp, key = r.sp, r.key
        if not Known(sp) then
            r:Hide()
        else
            shown = shown + 1
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 6, -20 - (shown - 1) * ROW)
            r:Show()
            local tex = (C_Spell and C_Spell.GetSpellTexture and select(2, pcall(C_Spell.GetSpellTexture, sp.id))) or (GetSpellTexture and GetSpellTexture(sp.id))
            if type(tex) ~= "number" and type(tex) ~= "string" then tex = "Interface\\Icons\\INV_Misc_QuestionMark" end
            r.ic:SetTexture(tex)
            local name = SpellName(sp)
            if key == "block" then
                local on, exp, dur, st = Aura("player", name, "HELPFUL")
                if on == nil and lastCast[sp.id] and now() - lastCast[sp.id] < sp.dur then
                    on, exp, dur = true, lastCast[sp.id] + sp.dur, sp.dur
                end
                if on and exp then
                    local left = math.max(0, exp - now())
                    SetBar(r, left / math.max(0.1, dur or sp.dur), C.ok, 0.7)
                    r.val:SetText(Hx.ok .. Fmt(left) .. "|r" .. ((st and st > 0) and (Hx.dim .. " · " .. st .. "x|r") or ""))
                else
                    local cd = Cooldown(sp)
                    if cd == nil then SetBar(r, 0, C.dim); r.val:SetText(Hx.dim .. "?|r")
                    elseif cd <= 0 then SetBar(r, 1, C.accent, 0.35); r.val:SetText(Hx.accent .. "bereit|r")
                    else SetBar(r, 0, C.dim); r.val:SetText(Hx.dim .. Fmt(cd) .. "|r") end
                end
            elseif sp.target then
                if not hasTarget then
                    SetBar(r, 0, C.dim); r.val:SetText(Hx.dim .. "kein Ziel|r")
                else
                    local on, exp, dur, st = Aura("target", name, "HARMFUL")
                    if on == nil then
                        SetBar(r, 0, C.dim); r.val:SetText(Hx.dim .. "?|r")
                    elseif on and exp then
                        local left = math.max(0, exp - now())
                        local warn = left < 5
                        SetBar(r, left / math.max(1, dur or sp.dur), warn and C.warn or C.ok, 0.6)
                        local stk = (key == "sunder" and st) and ((st >= 5 and Hx.ok or Hx.warn) .. st .. "/5|r " ) or ""
                        r.val:SetText(stk .. (warn and Hx.warn or Hx.text) .. Fmt(left) .. "|r")
                    else
                        SetBar(r, 0, C.bad); r.val:SetText(Hx.bad .. "fehlt|r")
                    end
                end
            else
                local cd = Cooldown(sp)
                local use = Usable(sp)
                if key == "revenge" then
                    if use and (cd == nil or cd <= 0) then SetBar(r, 1, C.accent, 0.5); r.val:SetText(Hx.accent .. "jetzt!|r")
                    elseif cd and cd > 0 then SetBar(r, 0, C.dim); r.val:SetText(Hx.dim .. Fmt(cd) .. "|r")
                    else SetBar(r, 0, C.dim); r.val:SetText(Hx.dim .. "–|r") end
                else
                    if cd == nil then SetBar(r, 0, C.dim); r.val:SetText(Hx.dim .. "?|r")
                    elseif cd <= 0 then SetBar(r, 1, C.ok, 0.25); r.val:SetText(Hx.ok .. "bereit|r")
                    else SetBar(r, 0, C.dim); r.val:SetText(Hx.dim .. Fmt(cd) .. "|r") end
                end
            end
        end
    end
    self.f:SetHeight(22 + shown * ROW + 18)
    -- Notfall
    local parts = {}
    for _, key in ipairs({ "stand", "wall" }) do
        local sp = H.SPELLS[key]
        if Known(sp) then
            local cd = Cooldown(sp)
            parts[#parts + 1] = sp.label .. " " .. ((cd == nil and "?") or (cd <= 0 and (Hx.ok .. "bereit|r")) or (Hx.dim .. Fmt(cd) .. "|r"))
        end
    end
    self.foot:SetText(table.concat(parts, Hx.dim .. "  ·  |r"))
    self.hint:SetText(H.db().locked and "" or "ziehen")
end

function H.Visible()
    local d = H.db()
    if not d.on then return false end
    if not TK.IsWarrior() then return false end
    if TK.SpecRole and TK.SpecRole() ~= "tank" then return false end
    if d.combatOnly then
        local inC = (UnitAffectingCombat and UnitAffectingCombat("player")) or (InCombatLockdown and InCombatLockdown())
        if not inC then return false end
    end
    return true
end

function H.Refresh()
    if not H.Visible() then
        if H.f then H.f:Hide() end
        return
    end
    H:Build()
    H.f:Show()
    H:Update()
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TALENT_UPDATE",
    "ACTIVE_TALENT_GROUP_CHANGED", "CHARACTER_POINTS_CHANGED", "SPELLS_CHANGED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
-- nur eigene Zauber (sonst feuert das in Raid/BG bei jedem Zauber jedes Spielers)
if ev.RegisterUnitEvent then pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
else pcall(ev.RegisterEvent, ev, "UNIT_SPELLCAST_SUCCEEDED") end
ns.TimeFrame(ev, "TankHUD")
ev:SetScript("OnEvent", function(_, e, unit, _, spellID) if ns.Off(e) then return end
    if e == "UNIT_SPELLCAST_SUCCEEDED" then
        if unit ~= "player" then return end
        spellID = S(spellID)
        if not spellID then return end
        local n
        if C_Spell and C_Spell.GetSpellName then local ok, v = pcall(C_Spell.GetSpellName, spellID); n = ok and v or nil end
        if not n and GetSpellInfo then local ok, v = pcall(GetSpellInfo, spellID); n = ok and v or nil end
        for _, sp in pairs(H.SPELLS) do
            if sp.id == spellID or (n and n == SpellName(sp)) then lastCast[sp.id] = now() end
        end
        return
    end
    if e == "SPELLS_CHANGED" then known, knownT = {}, -99 end
    if C_Timer and C_Timer.After then ns.After("TankHUD", 0.2, H.Refresh) else H.Refresh() end
end)
