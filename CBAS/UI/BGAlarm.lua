-- CBAS - BG-Alarm (seit 2.46.0): meldet die Einladung ins Battleground/Arena, auch wenn du nicht hinschaust
--   * Ton alle 3 s bis du annimmst/ablehnst oder die Einladung abläuft (Kanal "Master")
--   * Taskleisten-Symbol blinkt (FlashClientIcon), grosser Text mitten im Bild mit Restzeit
--   * Handy (optional): CBAS macht einen Screenshot -> das Windows-Skript Extras\BG-Alarm.ps1 sieht die
--     neue Datei im Screenshots-Ordner und schickt eine Push-Nachricht ueber ntfy.sh aufs Handy.
-- Nur lesen/melden: CBAS nimmt NICHT selbst an (das darf ein Addon nicht und soll es auch nicht).
local ADDON, ns = ...
local BA = {}
ns.BGAlarm = BA

local function S(v) return ns.S and ns.S(v) or v end
function BA.db()
    local s = ns.db.settings
    s.bgAlarm = s.bgAlarm or {}
    local d = s.bgAlarm
    if d.on == nil then d.on = true end
    if d.sound == nil then d.sound = true end
    if d.flash == nil then d.flash = true end
    if d.shot == nil then d.shot = false end
    return d
end

-- Toene (SoundKit-IDs der Blizzard-Oberflaeche); 8960 = Ready-Check, 8459 = PvP-Einladung
BA.SOUNDS = { 8459, 8960 }
local function Play()
    for _, id in ipairs(BA.SOUNDS) do
        if PlaySound and pcall(PlaySound, id, "Master") then return end
    end
end

-- offene Einladungen: { index = { map, expires } }
BA.active = {}
local ticker

local function Text(msg)
    if RaidNotice_AddMessage and RaidWarningFrame and ChatTypeInfo then
        pcall(RaidNotice_AddMessage, RaidWarningFrame, msg, ChatTypeInfo["RAID_WARNING"])
    elseif UIErrorsFrame then
        UIErrorsFrame:AddMessage(msg, 1, 0.25, 0.63)
    end
end

local function Remaining(i)
    if type(i) ~= "number" then return nil end
    local f = GetBattlefieldPortExpiration
    if not f then return nil end
    local ok, v = pcall(f, i)
    v = ok and S(v) or nil
    if type(v) ~= "number" then return nil end
    -- je nach Client Sekunden oder Millisekunden
    if v > 1000 then v = v / 1000 end
    return math.floor(v)
end

function BA.Tick()
    local any = false
    for i, a in pairs(BA.active) do
        any = true
        local rem = Remaining(i)
        local d = BA.db()
        if d.sound then Play() end
        if d.flash and FlashClientIcon then pcall(FlashClientIcon) end
        Text("|cffff40a0BG-EINLADUNG:|r " .. (a.map or "Battleground") .. (rem and (" – noch " .. rem .. " s") or ""))
    end
    if not any and ticker then ticker:Cancel(); ticker = nil end
end

function BA.Start(i, map)
    if BA.active[i] then return end
    BA.active[i] = { map = map, t = GetTime and GetTime() or 0 }
    local d = BA.db()
    if d.shot and Screenshot then
        -- kurz warten, damit das Einladungsfenster mit auf dem Bild ist
        if C_Timer and C_Timer.After then ns.After("BGAlarm", 0.6, function() pcall(Screenshot) end) else pcall(Screenshot) end
    end
    BA.lastPop = { map = map, t = time and time() or 0 }
    BA.Tick()
    if not ticker and C_Timer and C_Timer.NewTicker then ticker = ns.NewTicker("BGAlarm", 3, BA.Tick) end
    if ns.Print then ns.Print("|cffff40a0BG-Einladung:|r " .. (map or "Battleground") .. " – jetzt beitreten!") end
end

function BA.Stop(i)
    BA.active[i] = nil
    if not next(BA.active) and ticker then ticker:Cancel(); ticker = nil end
end

function BA.Scan()
    if not GetBattlefieldStatus then return end
    local n = (GetMaxBattlefieldID and S(GetMaxBattlefieldID())) or 3
    local seen = {}
    for i = 1, (type(n) == "number" and n or 3) do
        local ok, status, map = pcall(GetBattlefieldStatus, i)
        status, map = ok and S(status), ok and S(map)
        if status == "confirm" then
            seen[i] = true
            if BA.db().on then BA.Start(i, type(map) == "string" and map or nil) end
        end
    end
    for i in pairs(BA.active) do if not seen[i] then BA.Stop(i) end end
end

-- Testlauf aus den Einstellungen (ohne echte Einladung)
function BA.Test()
    BA.active.test = { map = "Testalarm" }
    local d = BA.db()
    if d.shot and Screenshot then pcall(Screenshot) end
    BA.Tick()
    if C_Timer and C_Timer.After then ns.After("BGAlarm", 4, function() BA.Stop("test") end) end
end

-- Ton auch, wenn WoW im Hintergrund ist (WoW-Einstellung, nur auf Klick)
function BA.BackgroundSound(on)
    if SetCVar then pcall(SetCVar, "Sound_EnableSoundWhenGameIsInBackground", on and "1" or "0") end
end
function BA.BackgroundSoundOn()
    local v = GetCVar and S(GetCVar("Sound_EnableSoundWhenGameIsInBackground"))
    return v == "1"
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
pcall(ev.RegisterEvent, ev, "UPDATE_BATTLEFIELD_STATUS")
pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
if ns.TimeFrame then ns.TimeFrame(ev, "BGAlarm") end
ev:SetScript("OnEvent", function(_, e)
    -- laeuft immer (auch mit Battleground-Notschalter): ist nur ein Wecker
    pcall(BA.Scan)
end)
