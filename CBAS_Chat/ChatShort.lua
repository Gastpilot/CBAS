-- CBAS - Kurze Kanalnamen (2.83.0)
-- Spielerwunsch: "nicht das da steht 'Schlachtzug' und der ganze sehr lange Formulierungswahnsinn.
-- Halte das so kurz wie moeglich."
--   [Schlachtzug] Name: ...        -> [R] Name: ...
--   [Schlachtzugsleiter] Name: ... -> [RL] Name: ...
--   Name flüstert: ...             -> [W] Name: ...
--   [1. Allgemein - Elwynnwald]    -> [1. Allgemein]
-- Feste Kanaele: Blizzards Formatstrings (CHAT_*_GET) bekommen kurze Fassungen - das ist nur Text,
-- keine Funktion wird ersetzt. Nummerierte Kanaele: offizieller Nachrichten-Filter kuerzt den
-- Kanalnamen (arg4). Gesperrte Texte (Instanz/Kampf) bleiben unveraendert.
-- 2.84.1: Blizzard zerlegt arg4 mit match("(%d+. )(.*)") (ChatFrameUtil.ResolvePrefixedChannelName).
-- Nur "5" oder "5 Name" ergab nil -> Lua-Fehler 'communityChannel' bei JEDER Kanalnachricht.
-- Darum bleibt die Form "<Nummer>. <Name>" immer erhalten; gekuerzt wird nur der Zonen-Anhang.
-- 2.84.2: In Instanzen kamen KEINE Chatnachrichten mehr an. Blizzard setzt dort gesperrte (secret) Texte
-- in CHAT_*_GET ein; von CBAS geschriebene Strings sind "tainted" -> Nachricht wird verworfen.
-- Darum schreibt CBAS die Formatstrings NIE mehr (CS.Apply ist leer). Nur noch der offizielle Filter
-- fuer nummerierte Kanaele, und der laeuft in Instanzen nicht. Regel: keine Blizzard-Globals schreiben.
local ADDON = ...
local ns = _G.CBAS

local CS = {}
ns.ChatShort = CS

function CS.On() return ns.db and ns.db.settings and ns.db.settings.chatShort ~= false end

local function L(chan, tag) return "|Hchannel:" .. chan .. "|h[" .. tag .. "]|h %s: " end

-- Kurzfassungen. Fehlt ein String im Client, wird er nicht angelegt.
CS.SHORT = {
    CHAT_GUILD_GET                = L("GUILD", "G"),
    CHAT_OFFICER_GET              = L("OFFICER", "O"),
    CHAT_PARTY_GET                = L("PARTY", "P"),
    CHAT_PARTY_LEADER_GET         = L("PARTY", "PL"),
    CHAT_PARTY_GUIDE_GET          = L("PARTY", "PL"),
    CHAT_RAID_GET                 = L("RAID", "R"),
    CHAT_RAID_LEADER_GET          = L("RAID", "RL"),
    CHAT_RAID_WARNING_GET         = "[RW] %s: ",
    CHAT_INSTANCE_CHAT_GET        = L("INSTANCE_CHAT", "I"),
    CHAT_INSTANCE_CHAT_LEADER_GET = L("INSTANCE_CHAT", "IL"),
    CHAT_BATTLEGROUND_GET         = L("BATTLEGROUND", "BG"),
    CHAT_BATTLEGROUND_LEADER_GET  = L("BATTLEGROUND", "BL"),
    CHAT_SAY_GET                  = "%s: ",
    CHAT_YELL_GET                 = "[!] %s: ",
    CHAT_WHISPER_GET              = "[W] %s: ",
    CHAT_WHISPER_INFORM_GET       = "[An] %s: ",
    CHAT_BN_WHISPER_GET           = "[W] %s: ",
    CHAT_BN_WHISPER_INFORM_GET    = "[An] %s: ",
}

CS.orig = {}
CS.applied = false

-- Nur schreiben, wo noetig (jedes Schreiben "verseucht" den String fuer Blizzards Code)
function CS.Apply()
    -- absichtlich leer (siehe 2.84.2): Schreiben von CHAT_*_GET bricht den Chat in Instanzen
    CS.applied = true
end

function CS.Restore()
    for k, v in pairs(CS.orig) do
        if _G[k] == CS.SHORT[k] then _G[k] = v end
    end
    CS.applied = false
end

-- Form "<Nummer>. <Name>" muss bleiben (Blizzard braucht sie), nur der Zonen-Anhang faellt weg.
-- CS.STD bleibt fuer Erkennung/Tests erhalten.
CS.STD = {
    ["allgemein"] = true, ["general"] = true, ["handel"] = true, ["trade"] = true,
    ["lokaleverteidigung"] = true, ["localdefense"] = true, ["weltverteidigung"] = true, ["worlddefense"] = true,
    ["suchenachgruppe"] = true, ["lookingforgroup"] = true, ["dienste"] = true, ["services"] = true,
    ["neulingschat"] = true, ["newcomerchat"] = true, ["gildenrekrutierung"] = true, ["guildrecruitment"] = true,
}

-- Prueft, ob Blizzard den Text noch aufloesen kann (gleiches Muster wie ResolvePrefixedChannelName)
function CS.Valid(s)
    if type(s) ~= "string" then return false end
    local prefix, rest = s:match("(%d+. )(.*)")
    if not prefix or not rest then return false end
    local R = ChatFrameUtil and ChatFrameUtil.ResolvePrefixedChannelName
    if R then
        local ok, res = pcall(R, s)
        if not ok or type(res) ~= "string" then return false end
    end
    return true
end

function CS.ShortChannel(s)
    if type(s) ~= "string" then return nil end
    local num, name = s:match("^(%d+)%.%s*(.+)$")
    if not num then return nil end
    name = name:gsub("%s+%-%s+.*$", "")
    if name == "" then return nil end
    local short = num .. ". " .. name
    if not CS.Valid(short) then return nil end
    return short
end

local function ChannelFilter(_, _, msg, author, a3, a4, ...)
    if ns.off or not CS.On() then return false end
    if IsInInstance and IsInInstance() then return false end
    if type(a4) ~= "string" or (issecretvalue and issecretvalue(a4)) then return false end
    local ok, short = pcall(CS.ShortChannel, a4)
    if not ok or not short or short == a4 then return false end
    return false, msg, author, a3, short, ...
end
CS.ChannelFilter = ChannelFilter

local hooked = false
function CS.Hook()
    if hooked then return end
    local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
    if not add then return end
    pcall(add, "CHAT_MSG_CHANNEL", ChannelFilter)
    hooked = true
end

function CS.Update()
    if CS.On() then CS.Apply(); CS.Hook() else CS.Restore() end
end

function CS.SetEnabled(v)
    if v then ns.db.settings.chatShort = nil else ns.db.settings.chatShort = false end
    CS.Update()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() pcall(CS.Update) end)
