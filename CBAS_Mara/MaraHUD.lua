-- CBAS - Mara-Farm: Coach-Overlay
-- Kleines verschiebbares Fenster: Schritt X/10, was JETZT zu tun ist, Warnungen (rot = sofort),
-- Lebensbalken, Abklingzeiten (Verband, Trank, Letztes Gefecht, Schildwall, Todeswunsch, Luffa).
-- Kritische Warnungen zusaetzlich als Ton + grosse Schrift in der Bildschirmmitte (abschaltbar).
-- Erscheint automatisch in Maraudon. Tasten: Einstellungen > Tastaturbelegung > AddOns > CBAS Mara-Farm.
local ADDON = ...
local ns = _G.CBAS
local M = ns.Mara
local H = {}
M.HUD = H
local S = ns.S

BINDING_HEADER_CBASMARA = "CBAS Mara-Farm"
BINDING_NAME_CBASMARA_NEXT = "Mara: nächster Schritt"
BINDING_NAME_CBASMARA_BACK = "Mara: Schritt zurück"
BINDING_NAME_CBASMARA_EQUIP = "Mara: Ausrüstung für den nächsten Boss anlegen"
BINDING_NAME_CBASMARA_TOGGLE = "Mara: Coach-Overlay an/aus"

local W = 330
local ICON_OK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t"
local ICON_NO = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:12|t"
local LVLCOL = { [3] = "|cffff5555", [2] = "|cffffc738", [1] = "|cffededf2" }

local function FS(p, font, col)
    local f = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if col then f:SetTextColor(col[1], col[2], col[3]) end
    f:SetJustifyH("LEFT")
    return f
end

function H.Create()
    if H.f then return H.f end
    local T = ns.T
    local C = T.C
    local f = CreateFrame("Frame", "CBASMaraHUD", UIParent)
    H.f = f
    ns.TimeFrame(f, "Mara-Overlay")
    f:SetSize(W, 200)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) if not M.Set("locked") then s:StartMoving() end end)
    f:SetScript("OnDragStop", function(s)
        s:StopMovingOrSizing()
        local p, _, rp, x, y = s:GetPoint()
        M.db().set.pos = { p or "CENTER", rp or "CENTER", x or 0, y or 0 }
    end)
    T.Box(f, { 0.05, 0.055, 0.07, 0.88 }, C.line)
    f:Hide()

    f.flash = f:CreateTexture(nil, "BACKGROUND", nil, 2)
    f.flash:SetTexture(T.WHITE)
    f.flash:SetAllPoints()
    f.flash:SetVertexColor(1, 0.1, 0.1, 0)

    f.title = FS(f, "GameFontNormalSmall", C.accentHi)
    f.title:SetPoint("TOPLEFT", 10, -8)
    f.title:SetWidth(W - 80)
    f.title:SetWordWrap(false)
    f.num = FS(f, "GameFontDisableSmall")
    f.num:SetPoint("TOPRIGHT", -10, -8)
    f.num:SetJustifyH("RIGHT")

    f.head = FS(f, "GameFontHighlightLarge")
    f.head:SetPoint("TOPLEFT", 10, -24)
    f.head:SetWidth(W - 20)

    -- naechste Taste (Bosskampf)
    f.keyIcon = f:CreateTexture(nil, "ARTWORK")
    f.keyIcon:SetSize(26, 26)
    f.key = FS(f, "GameFontNormalLarge", C.ok)
    f.keyWhy = FS(f, "GameFontDisableSmall")
    f.keyWhy:SetWidth(W - 56)
    -- danach / Zwischenzeit
    f.subNext = FS(f, "GameFontDisableSmall")
    f.subNext:SetWidth(W - 20)
    f.split = FS(f, "GameFontHighlightSmall")
    f.split:SetWidth(W - 20)

    f.alerts = {}
    for i = 1, 3 do
        local a = FS(f, i == 1 and "GameFontNormalLarge" or "GameFontNormal")
        a:SetWidth(W - 20)
        f.alerts[i] = a
    end
    f.lines = {}
    for i = 1, 4 do
        local l = FS(f, "GameFontHighlightSmall", C.dim)
        l:SetWidth(W - 20)
        f.lines[i] = l
    end

    f.hpBg = f:CreateTexture(nil, "ARTWORK", nil, 0)
    f.hpBg:SetTexture(T.WHITE)
    f.hpBg:SetVertexColor(1, 1, 1, 0.07)
    f.hpBg:SetHeight(6)
    f.hp = f:CreateTexture(nil, "ARTWORK", nil, 1)
    f.hp:SetTexture(T.WHITE)
    f.hp:SetHeight(6)
    f.hpTxt = FS(f, "GameFontDisableSmall")

    f.cds = FS(f, "GameFontHighlightSmall")
    f.cds:SetWidth(W - 20)

    local function btn(text, w, fn, tip)
        local b = T.Button(f, text, w, 18, "quiet")
        b:SetScript("OnClick", fn)
        if T.Tip then T.Tip(b, text, tip) end
        return b
    end
    f.back = btn("Zurück", 56, function() M.Back(); H.Update(true) end, "Einen Feinschritt zurück.")
    f.next = btn("Weiter", 56, function() M.Next(); H.Update(true) end, "Feinschritt erledigt. Opener haken sich selbst ab, Bosskills erkennt CBAS auch selbst.")
    f.equip = btn("Anlegen", 64, function() H.Equip() end, "Gemerkte Ausrüstung für den nächsten Boss anlegen (nur außerhalb des Kampfes).")
    f.open = btn("Mehr", 44, function() ns.Suite:Toggle("mara") end, "Mara-Farm im CBAS-Fenster öffnen.")
    f.close = btn("x", 18, function() H.Hide(true) end, "Overlay schließen (in Maraudon geht es beim nächsten Betreten wieder auf).")

    local acc = 0
    f:SetScript("OnUpdate", function(_, dt)
        acc = acc + (dt or 0)
        if acc < 0.25 then return end
        acc = 0
        H.Update()
    end)
    H.Place()
    return f
end

function H.Place()
    local f = H.f
    if not f then return end
    local set = M.db().set
    f:ClearAllPoints()
    local p = set.pos
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("RIGHT", UIParent, "RIGHT", -60, 120) end
    f:SetScale(set.scale or 1)
end

local warned = {}
local function Warn(a)
    local set = M.db().set
    local t = GetTime and GetTime() or 0
    if warned[a.key] and t - warned[a.key] < 4 then return end
    warned[a.key] = t
    if set.sound and PlaySound then pcall(PlaySound, M.SOUND.crit, "Master") end
    if set.center and RaidNotice_AddMessage and RaidWarningFrame then
        pcall(RaidNotice_AddMessage, RaidWarningFrame, a.text, ChatTypeInfo and ChatTypeInfo["RAID_WARNING"] or { r = 1, g = 0.2, b = 0.2 })
    end
end

local function CD(label, v)
    if v == nil then return nil end
    if v <= 0.5 then return ICON_OK .. label end
    return ICON_NO .. "|cff8f949f" .. label .. " " .. M.Clock(v) .. "|r"
end

function H.Update(force)
    local f = H.f
    if not f or not f:IsShown() then return end
    local st = M.State()
    local A = M.Advice(st)
    H.last = A
    local step = st.step
    local bossName = step.boss and M.BOSS[step.boss].short
    f.title:SetText(ns.T.Upper("Mara-Farm") .. " · " .. step.title)
    local lk = M.Lockout()
    f.num:SetText(step.n .. "/" .. #M.STEPS .. "  ·  " .. lk.used .. "/" .. M.LOCK_MAX .. " Runs")
    f.head:SetText((A.subN and ("|cff8f949f" .. A.subN .. "/" .. A.subMax .. "|r  ") or "") .. A.head)

    local y = -28 - f.head:GetStringHeight()
    -- naechste Taste
    if A.key then
        local icon = M.SpellIcon(A.key.key)
        f.keyIcon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        f.keyIcon:ClearAllPoints(); f.keyIcon:SetPoint("TOPLEFT", 10, y - 6)
        f.key:SetText(A.key.text)
        f.key:ClearAllPoints(); f.key:SetPoint("TOPLEFT", 42, y - 6)
        f.keyWhy:SetText(A.key.why or "")
        f.keyWhy:ClearAllPoints(); f.keyWhy:SetPoint("TOPLEFT", 42, y - 24)
        f.keyIcon:Show(); f.key:Show(); f.keyWhy:Show()
        y = y - 6 - math.max(28, 20 + f.keyWhy:GetStringHeight())
    else
        f.keyIcon:Hide(); f.key:Hide(); f.keyWhy:Hide()
    end
    -- danach
    if A.subNext and not A.key then
        f.subNext:SetText("danach: " .. A.subNext)
        f.subNext:ClearAllPoints(); f.subNext:SetPoint("TOPLEFT", 10, y - 4)
        f.subNext:Show()
        y = y - 4 - f.subNext:GetStringHeight()
    else
        f.subNext:Hide()
    end
    local crit = false
    for i, a in ipairs(f.alerts) do
        local x = A.alerts[i]
        if x then
            a:SetText(LVLCOL[x.lvl] .. x.text .. "|r")
            a:ClearAllPoints()
            a:SetPoint("TOPLEFT", 10, y - 4)
            a:Show()
            y = y - 6 - a:GetStringHeight()
            if x.lvl >= 3 then crit = true; Warn(x) end
        else
            a:Hide()
        end
    end
    -- weniger Tipps, wenn es brennt
    local maxLines = (crit or A.key) and 0 or (#A.alerts > 1 and 1 or (A.sub and 2 or 4))
    for i, l in ipairs(f.lines) do
        local t = A.lines[i]
        if t and i <= maxLines then
            l:SetText("· " .. t)
            l:ClearAllPoints()
            l:SetPoint("TOPLEFT", 10, y - 4)
            l:Show()
            y = y - 4 - l:GetStringHeight()
        else
            l:Hide()
        end
    end

    -- Zwischenzeit
    local sp = M.Learn and M.Learn.SplitText(st)
    if sp then
        f.split:SetText(sp)
        f.split:ClearAllPoints(); f.split:SetPoint("TOPLEFT", 10, y - 6)
        f.split:Show()
        y = y - 6 - f.split:GetStringHeight()
    else
        f.split:Hide()
    end
    -- Leben
    y = y - 10
    f.hpBg:ClearAllPoints(); f.hpBg:SetPoint("TOPLEFT", 10, y); f.hpBg:SetWidth(W - 90)
    local hp = st.hp
    f.hp:ClearAllPoints(); f.hp:SetPoint("TOPLEFT", 10, y)
    if hp then
        f.hp:SetWidth(math.max(1, (W - 90) * hp / 100))
        local s = M.db().set
        local c = hp < s.wall and ns.T.C.bad or (hp < s.band and ns.T.C.warn or ns.T.C.ok)
        f.hp:SetVertexColor(c[1], c[2], c[3], 0.9)
        f.hp:Show()
        f.hpTxt:SetText(math.floor(hp) .. " % HP" .. (st.stacks and st.stacks > 0 and ("  ·  " .. st.stacks .. " Stapel") or ""))
    else
        f.hp:Hide()
        f.hpTxt:SetText("HP gesperrt")
    end
    f.hpTxt:ClearAllPoints(); f.hpTxt:SetPoint("LEFT", f.hpBg, "RIGHT", 6, 0)

    -- Abklingzeiten
    y = y - 12
    local cd = st.cd
    local parts = {}
    for _, p in ipairs({ CD("Verband", cd.band), CD("Trank", cd.pot), CD("LG", cd.ls), CD("SW", cd.sw), CD("TW", cd.dw),
        (step.boss == 12201 or step.boss == 13601) and CD("Flask", cd.flask) or nil,
        step.boss == 13596 and CD("Luffa", cd.luffa) or nil }) do parts[#parts + 1] = p end
    f.cds:SetText(table.concat(parts, "  "))
    f.cds:ClearAllPoints(); f.cds:SetPoint("TOPLEFT", 10, y)
    y = y - f.cds:GetStringHeight() - 8

    -- Knoepfe
    f.back:ClearAllPoints(); f.back:SetPoint("TOPLEFT", 10, y)
    f.next:ClearAllPoints(); f.next:SetPoint("LEFT", f.back, "RIGHT", 4, 0)
    local showEquip = st.gearDiff and #st.gearDiff > 0 and not st.inCombat
    f.equip:SetShown(showEquip and true or false)
    f.equip:ClearAllPoints(); f.equip:SetPoint("LEFT", f.next, "RIGHT", 4, 0)
    f.open:ClearAllPoints(); f.open:SetPoint("TOPRIGHT", -30, y)
    f.close:ClearAllPoints(); f.close:SetPoint("TOPRIGHT", -8, y)
    f:SetHeight(-y + 26)

    f.flash:SetVertexColor(1, 0.1, 0.1, crit and (0.10 + 0.10 * math.abs(math.sin((GetTime and GetTime() or 0) * 5))) or 0)
    if bossName then f.title:SetText(ns.T.Upper("Mara-Farm") .. " · " .. step.title) end
end

function H.Equip()
    local st = M.Step()
    local boss = st.boss or M.NextBoss()
    if not boss then return end
    local ok, msg = M.EquipFor(boss)
    ns.Print("Mara: " .. M.BOSS[boss].short .. " – " .. msg)
    H.Update(true)
end

function H.Show()
    H.Create()
    H.closed = nil
    H.f:Show()
    H.Update(true)
end
function H.Hide(byUser)
    if byUser then H.closed = true end
    if H.f then H.f:Hide() end
end
function H.Toggle()
    if H.f and H.f:IsShown() then H.Hide(true) else H.Show() end
end
-- automatisch: in Maraudon an, draussen aus (ausser von Hand geoeffnet)
function H.Auto()
    local set = M.db().set
    if not set.hud then return end
    if M.InMara() then
        if set.hudAuto and not H.closed then H.Show() end
        H.auto = true
    elseif H.auto then
        H.auto = nil
        H.closed = nil
        -- nach dem Run noch sichtbar lassen (Reset-Schritt), beim naechsten Zonenwechsel ausserhalb zu
        if H.f and H.f:IsShown() and M.Step().id ~= "reset" then H.Hide() end
    end
end
function H.Bump() if H.f and H.f:IsShown() then H.Update(true) end end

-- Tasten (Bindings.xml)
function CBAS_MaraNext() M.Next(); H.Update(true) end
function CBAS_MaraBack() M.Back(); H.Update(true) end
function CBAS_MaraEquip() H.Equip() end
function CBAS_MaraToggle() H.Toggle() end
