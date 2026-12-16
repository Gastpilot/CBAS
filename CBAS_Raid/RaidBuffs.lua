-- CBAS Raid › Buffs (2.80.0). Spielerwunsch: "Buff-Reminder: an fehlende Buffs erinnern und per Klick im
-- Gruppen- oder Raidchat sagen".
--
-- Prueft die Klassen-Buffs aller Mitglieder in Sichtweite (Seelenstaerke, Mal der Wildnis, Arkane Intelligenz,
-- Goettlicher Willen, Schattenschutz, Segen der Koenige/Macht/Weisheit/Rettung) und zeigt, wem was fehlt.
--   * Ein Buff wird nur erwartet, wenn eine passende Klasse in der Gruppe ist (kein Priester -> keine Seelenstaerke).
--   * Talent-/Absprache-Buffs (Goettlicher Willen, Schattenschutz, Segen) erst, wenn mindestens einer ihn hat –
--     dann verteilt sie offenbar jemand, und wer ihn nicht hat, fehlt.
--   * Mana-Buffs nur fuer Mana-Klassen, Segen der Macht nur fuer Nahkampf/Jaeger, Rettung nicht fuer Krieger.
--   * Tote, Getrennte, Spieler ausser Sicht und gesperrte Auren werden nicht als "fehlt" gezaehlt.
-- Dazu "Dir fehlt": eigenes Faeschchen/Elixier/Essen (aus der Consumables-Erkennung).
-- Erinnerung: beim Bereitschaftscheck geht ein kleines Fenster auf, wenn etwas fehlt (Schalter buffReminder).
-- Chat: NUR auf Klick (Knopf "Raid"/"Gruppe"), hoechstens alle 3 s, lange Listen in mehrere Zeilen geteilt.
-- Buff-Namen kommen aus dem Spiel (C_Spell.GetSpellName je Zauber-ID, Client-Sprache), Rueckfall de/en.
local ADDON = ...
local ns = _G.CBAS
local S = ns.S
local R = ns.Raid
if not R then return end
local B = {}
R.Buffs = B

local function pk(ok, ...) if ok then return ... end end
local function P(f, ...) if f then return pk(pcall(f, ...)) end end
local function now() return GetTime and GetTime() or 0 end

R.DEFAULTS.buffReminder = true

local MANA = { PRIEST = true, MAGE = true, WARLOCK = true, DRUID = true, SHAMAN = true, PALADIN = true, HUNTER = true }
local MELEE = { WARRIOR = true, ROGUE = true, HUNTER = true }
-- by = Klasse, die den Buff gibt; seen = erst erwartet, wenn ihn jemand hat; mana/only/notClass = wer ihn braucht
B.LIST = {
    { key = "fort",   label = "Seelenstärke",       ids = { 1243, 21562 },  by = "PRIEST",  names = { "machtwort: seelenstärke", "gebet der seelenstärke", "power word: fortitude", "prayer of fortitude" } },
    { key = "motw",   label = "Mal der Wildnis",    ids = { 1126, 21849 },  by = "DRUID",   names = { "mal der wildnis", "gabe der wildnis", "mark of the wild", "gift of the wild" } },
    { key = "int",    label = "Arkane Intelligenz", ids = { 1459, 23028 },  by = "MAGE",    need = MANA, names = { "arkane intelligenz", "arkane brillanz", "arcane intellect", "arcane brilliance" } },
    { key = "spirit", label = "Göttlicher Willen",  ids = { 14752, 27681 }, by = "PRIEST",  need = MANA, seen = true, names = { "göttlicher willen", "gebet der willenskraft", "divine spirit", "prayer of spirit" } },
    { key = "shadow", label = "Schattenschutz",     ids = { 976, 27683 },   by = "PRIEST",  seen = true, names = { "schattenschutz", "gebet des schattenschutzes", "shadow protection", "prayer of shadow protection" } },
    { key = "kings",  label = "Segen der Könige",   ids = { 20217, 25898 }, by = "PALADIN", seen = true, names = { "segen der könige", "großer segen der könige", "blessing of kings", "greater blessing of kings" } },
    { key = "might",  label = "Segen der Macht",    ids = { 19740, 25782 }, by = "PALADIN", seen = true, need = MELEE, names = { "segen der macht", "großer segen der macht", "blessing of might", "greater blessing of might" } },
    { key = "wisdom", label = "Segen der Weisheit", ids = { 19742, 25894 }, by = "PALADIN", seen = true, need = MANA, notClass = { HUNTER = true }, names = { "segen der weisheit", "großer segen der weisheit", "blessing of wisdom", "greater blessing of wisdom" } },
    { key = "salv",   label = "Segen der Rettung",  ids = { 1038, 25895 },  by = "PALADIN", seen = true, notClass = { WARRIOR = true }, names = { "segen der rettung", "großer segen der rettung", "blessing of salvation", "greater blessing of salvation" } },
}
B.CLASS_DE = { PRIEST = "Priester", DRUID = "Druide", MAGE = "Magier", PALADIN = "Paladin" }

-- Name (klein) -> Buff-Schluessel; Namen aus dem Spiel, sobald es sie liefert
function B.Names()
    if B.byName and B.fromGame then return B.byName end
    local map, game = {}, 0
    for _, b in ipairs(B.LIST) do
        for _, n in ipairs(b.names) do map[n] = b.key end
        for _, id in ipairs(b.ids) do
            local n
            if C_Spell and C_Spell.GetSpellName then n = S(P(C_Spell.GetSpellName, id)) end
            if not n and GetSpellInfo then n = S(P(GetSpellInfo, id)) end
            if type(n) == "string" and n ~= "" then map[n:lower()] = b.key; game = game + 1 end
        end
    end
    B.byName = map
    B.fromGame = game > 0
    return map
end

-- Buffs einer Einheit: { key = true } oder nil (gesperrt)
function B.UnitBuffs(unit)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    local names = B.Names()
    local has = {}
    for i = 1, 40 do
        local a = P(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
        if not a then break end
        local n = S(a.name)
        if a.name ~= nil and n == nil then return nil end
        local k = n and names[n:lower()]
        if k then has[k] = true end
    end
    return has
end

local function Needs(b, cls)
    if not cls then return true end
    if b.notClass and b.notClass[cls] then return false end
    if b.need and not b.need[cls] then return false end
    return true
end

-- Pruefung: { members, checked, away, locked, dead, rows = { {b, active, why, miss = {name...}, have} }, me = {...} }
function B.Check()
    local roster = R.Roster()
    local res = { members = 0, checked = 0, away = 0, locked = 0, dead = 0, classes = {}, rows = {}, t = time() }
    local seenBuffs, people = {}, {}
    for key, m in pairs(roster) do
        res.members = res.members + 1
        if m.class then res.classes[m.class] = (res.classes[m.class] or 0) + 1 end
        local u = m.unit
        local visible = u == "player" or not UnitIsVisible or S(P(UnitIsVisible, u)) ~= false
        local online = S(P(UnitIsConnected, u)) ~= false
        local dead = UnitIsDeadOrGhost and S(P(UnitIsDeadOrGhost, u)) == true
        if not online or not visible then res.away = res.away + 1
        elseif dead then res.dead = res.dead + 1
        else
            local has = B.UnitBuffs(u)
            if not has then res.locked = res.locked + 1
            else
                res.checked = res.checked + 1
                people[#people + 1] = { key = key, name = m.name, class = m.class, has = has, me = (u == "player") or (UnitIsUnit and S(P(UnitIsUnit, u, "player")) == true) }
                for k in pairs(has) do seenBuffs[k] = (seenBuffs[k] or 0) + 1 end
            end
        end
    end
    table.sort(people, function(a, b) return (a.name or "") < (b.name or "") end)
    for _, b in ipairs(B.LIST) do
        local row = { b = b, miss = {}, have = seenBuffs[b.key] or 0, need = 0 }
        if not res.classes[b.by] then
            row.active, row.why = false, "kein " .. (B.CLASS_DE[b.by] or b.by) .. " dabei"
        elseif b.seen and row.have == 0 then
            row.active, row.why = false, "verteilt gerade niemand"
        else
            row.active = true
            for _, p in ipairs(people) do
                if Needs(b, p.class) then
                    row.need = row.need + 1
                    if not p.has[b.key] then
                        row.miss[#row.miss + 1] = p.name
                        if p.me then row.meMiss = true end
                    end
                end
            end
        end
        res.rows[#res.rows + 1] = row
    end
    -- eigene Consumables
    local me = { buffs = {}, cons = {} }
    for _, row in ipairs(res.rows) do if row.meMiss then me.buffs[#me.buffs + 1] = row.b.label end end
    local own = R.ScanUnit and R.ScanUnit("player")
    if own then
        if #(R.Clean and R.Clean(own.flask, "flask") or own.flask) == 0 then me.cons[#me.cons + 1] = "Fläschchen" end
        if #(R.Clean and R.Clean(own.elixir, "elixir") or own.elixir) == 0 then me.cons[#me.cons + 1] = "Elixier" end
        if #own.food == 0 then me.cons[#me.cons + 1] = "Essen" end
    end
    res.me = me
    B.last = res
    return res
end
function B.MissingCount(res)
    res = res or B.last
    local n = 0
    for _, row in ipairs(res and res.rows or {}) do if row.active then n = n + #row.miss end end
    return n
end

---------------------------------------------------------------------------
-- Chat (nur auf Klick)
---------------------------------------------------------------------------
local function Short(name)
    name = tostring(name or "?")
    return name:match("^(%S+)") or name
end
function B.NameList(list, max)
    max = max or 8
    local o = {}
    for i, n in ipairs(list) do
        if i > max then o[#o + 1] = "+" .. (#list - max); break end
        o[#o + 1] = Short(n)
    end
    return table.concat(o, ", ")
end
-- Textzeilen (je <= 250 Zeichen); key = nur dieser Buff, sonst alle fehlenden
function B.Lines(res, key)
    res = res or B.last
    if not res then return {} end
    local parts = {}
    for _, row in ipairs(res.rows) do
        if row.active and #row.miss > 0 and (not key or row.b.key == key) then
            local who = B.CLASS_DE[row.b.by]
            parts[#parts + 1] = row.b.label .. " fehlt (" .. #row.miss .. "): " .. B.NameList(row.miss)
                .. ((key and who) and (" – " .. who .. " bitte buffen") or "")
        end
    end
    if #parts == 0 then return {} end
    local lines, cur = {}, "[CBAS] "
    for _, p in ipairs(parts) do
        local add = (cur == "[CBAS] " and "" or " | ") .. p
        if #cur + #add > 250 then lines[#lines + 1] = cur; cur = "[CBAS] " .. p
        else cur = cur .. add end
    end
    lines[#lines + 1] = cur
    while #lines > 3 do table.remove(lines) end
    return lines
end
function B.Channel(want)
    local raid = IsInRaid and S(IsInRaid())
    local group = IsInGroup and S(IsInGroup())
    if want == "RAID" then return raid and "RAID" or nil end
    if want == "PARTY" then return group and "PARTY" or nil end
    return raid and "RAID" or (group and "PARTY") or nil
end
local function Send(msg, ch)
    local f = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if not f then return false end
    return pcall(f, msg, ch)
end
-- want = "RAID"/"PARTY"; liefert true oder false, Grund
function B.Say(want, key)
    local ch = B.Channel(want)
    if not ch then
        local why = want == "RAID" and "Du bist in keinem Raid." or "Du bist in keiner Gruppe."
        ns.Print("Buffs: " .. why)
        return false, why
    end
    if B.lastSay and now() - B.lastSay < 3 then return false, "zu schnell" end
    local res = B.Check()
    local lines = B.Lines(res, key)
    if #lines == 0 then
        ns.Print("Buffs: Es fehlt nichts – nichts zu sagen.")
        return false, "nichts"
    end
    B.lastSay = now()
    for _, l in ipairs(lines) do
        if not Send(l, ch) then
            ns.Print("Buffs: Senden nicht möglich (im Kampf oder in der Instanz gesperrt).")
            return false, "gesperrt"
        end
    end
    return true
end

---------------------------------------------------------------------------
-- Ansicht "Buffs"
---------------------------------------------------------------------------
local BV = {}
B.UI = BV
local ROWS = #B.LIST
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
function BV:Create(p)
    local T = ns.T
    self.panel = p
    local top = Card(p, "Buff-Check")
    self.top = top
    top.info = FS(top, "GameFontHighlightSmall", T.C.dim)
    top.info:SetPoint("TOPLEFT", 12, -26)
    top.check = T.Button(top, "Jetzt prüfen", 100, 22, "primary")
    top.check:SetScript("OnClick", function() B.Check(); BV:Refresh() end)
    top.raid = T.Button(top, "Alle → Raid", 100, 22)
    top.raid:SetScript("OnClick", function() B.Say("RAID"); BV:Refresh() end)
    top.party = T.Button(top, "Alle → Gruppe", 100, 22)
    top.party:SetScript("OnClick", function() B.Say("PARTY"); BV:Refresh() end)
    top.remind = T.Toggle(top, "Beim Bereitschaftscheck erinnern",
        "Kleines Fenster, wenn dir oder anderen etwas fehlt.", function(on) R.db().set.buffReminder = on and true or false end, 360)
    top.me = FS(top, "GameFontHighlight")
    local list = Card(p, "Klassen-Buffs")
    self.list = list
    list.rows = {}
    for i = 1, ROWS do
        local r = {}
        r.name = FS(list, "GameFontHighlight")
        r.txt = FS(list, "GameFontHighlightSmall")
        r.txt:SetWordWrap(false)
        r.raid = T.Button(list, "Raid", 54, 18, "quiet")
        r.party = T.Button(list, "Gruppe", 60, 18, "quiet")
        r.raid:SetScript("OnClick", function() if r.key then B.Say("RAID", r.key) end end)
        r.party:SetScript("OnClick", function() if r.key then B.Say("PARTY", r.key) end end)
        list.rows[i] = r
    end
    self:Layout(p:GetWidth(), p:GetHeight())
end
function BV:Layout(w, h)
    if not self.panel then return end
    if not w or w < 300 then w = 860 end
    if not h or h < 300 then h = 545 end
    local pad, y = 12, -30
    local inner = w - 2 * pad
    local top = self.top
    top:ClearAllPoints(); top:SetPoint("TOPLEFT", pad, y); top:SetSize(inner, 112)
    top.info:SetWidth(inner - 360)
    top.party:ClearAllPoints(); top.party:SetPoint("TOPRIGHT", -12, -10)
    top.raid:ClearAllPoints(); top.raid:SetPoint("RIGHT", top.party, "LEFT", -6, 0)
    top.check:ClearAllPoints(); top.check:SetPoint("RIGHT", top.raid, "LEFT", -6, 0)
    top.me:ClearAllPoints(); top.me:SetPoint("TOPLEFT", 12, -48); top.me:SetWidth(inner - 24)
    top.remind:ClearAllPoints(); top.remind:SetPoint("TOPLEFT", 12, -78)
    y = y - 120
    local list = self.list
    list:ClearAllPoints(); list:SetPoint("TOPLEFT", pad, y); list:SetSize(inner, h + y - 8)
    for i, r in ipairs(list.rows) do
        local ry = -30 - (i - 1) * 40
        r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", 12, ry); r.name:SetWidth(200)
        r.txt:ClearAllPoints(); r.txt:SetPoint("TOPLEFT", 12, ry - 17); r.txt:SetWidth(inner - 160)
        r.party:ClearAllPoints(); r.party:SetPoint("TOPRIGHT", -12, ry - 6)
        r.raid:ClearAllPoints(); r.raid:SetPoint("RIGHT", r.party, "LEFT", -4, 0)
    end
    self:Refresh()
end
function BV:Refresh()
    if not self.panel or not self.panel:IsVisible() then return end
    local Hx = ns.T.HEX
    if not B.last or time() - (B.last.t or 0) > 10 then pcall(B.Check) end
    local res = B.last
    local top = self.top
    local inGroup = B.Channel() ~= nil
    if res then
        local extra = {}
        if res.away > 0 then extra[#extra + 1] = res.away .. " außer Sicht" end
        if res.dead > 0 then extra[#extra + 1] = res.dead .. " tot" end
        if res.locked > 0 then extra[#extra + 1] = res.locked .. " gesperrt" end
        top.info:SetText(string.format("Geprüft %d von %d%s · %s", res.checked, res.members,
            #extra > 0 and (" (" .. table.concat(extra, ", ") .. ")") or "", date("%H:%M:%S", res.t)))
        local me = {}
        if #res.me.buffs > 0 then me[#me + 1] = "Buffs: " .. table.concat(res.me.buffs, ", ") end
        if #res.me.cons > 0 then me[#me + 1] = table.concat(res.me.cons, ", ") end
        top.me:SetText(#me > 0 and (Hx.bad .. "Dir fehlt: |r" .. table.concat(me, "  ·  ")) or (Hx.ok .. "Dir fehlt nichts.|r"))
    end
    top.raid:SetEnabled(B.Channel("RAID") ~= nil)
    top.party:SetEnabled(B.Channel("PARTY") ~= nil)
    if top.remind.SetChecked then top.remind:SetChecked(R.Set("buffReminder") and true or false) end
    for i, r in ipairs(self.list.rows) do
        local row = res and res.rows[i]
        r.key = row and row.b.key
        if row then
            local cls = row.b.by
            r.name:SetText((R.ClassColor and R.ClassColor(cls, row.b.label) or row.b.label))
            local txt, can = "", false
            if not row.active then txt = Hx.dim .. row.why .. "|r"
            elseif #row.miss == 0 then txt = Hx.ok .. "alle " .. row.need .. " haben ihn|r"
            else
                txt = Hx.bad .. "fehlt bei " .. #row.miss .. ":|r " .. B.NameList(row.miss, 14)
                can = inGroup
            end
            r.txt:SetText(txt)
            r.raid:SetShown(can and B.Channel("RAID") ~= nil)
            r.party:SetShown(can)
        else
            r.name:SetText(""); r.txt:SetText(""); r.raid:Hide(); r.party:Hide()
        end
    end
end

---------------------------------------------------------------------------
-- Erinnerung (kleines Fenster beim Bereitschaftscheck)
---------------------------------------------------------------------------
function B.Reminder()
    if B.rf then return B.rf end
    local T = ns.T
    local C = T.C
    local f = CreateFrame("Frame", "CBASRaidBuffReminder", UIParent)
    B.rf = f
    f:SetSize(340, 150)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(s) s:StartMoving() end)
    f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); local p, _, rp, x, y = s:GetPoint(); R.db().set.buffPos = { p, rp, x, y } end)
    T.Box(f, { 0.05, 0.055, 0.07, 0.92 }, C.line)
    f.cap = FS(f, "GameFontNormalSmall", C.accentHi)
    f.cap:SetPoint("TOPLEFT", 10, -8)
    f.cap:SetText(T.Upper("Buff-Erinnerung"))
    f.txt = FS(f, "GameFontHighlightSmall")
    f.txt:SetPoint("TOPLEFT", 10, -24)
    f.txt:SetWidth(320)
    f.txt:SetSpacing(3)
    f.close = T.Button(f, "x", 18, 16, "quiet")
    f.close:SetPoint("TOPRIGHT", -6, -6)
    f.close:SetScript("OnClick", function() f:Hide() end)
    f.raid = T.Button(f, "Im Raid sagen", 100, 20, "primary")
    f.raid:SetPoint("BOTTOMLEFT", 10, 8)
    f.raid:SetScript("OnClick", function() if B.Say("RAID") then f:Hide() end end)
    f.party = T.Button(f, "In Gruppe sagen", 106, 20)
    f.party:SetPoint("LEFT", f.raid, "RIGHT", 6, 0)
    f.party:SetScript("OnClick", function() if B.Say("PARTY") then f:Hide() end end)
    f.open = T.Button(f, "Öffnen", 60, 20, "quiet")
    f.open:SetPoint("BOTTOMRIGHT", -10, 8)
    f.open:SetScript("OnClick", function()
        f:Hide()
        ns.Suite:Toggle("raidbuffs")
    end)
    local p = R.db().set.buffPos
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("TOP", UIParent, "TOP", 0, -220) end
    f:Hide()
    return f
end
-- Fenster fuellen und zeigen, wenn etwas fehlt; true wenn gezeigt
function B.Remind(force)
    if not force and not R.Set("buffReminder") then return false end
    local res = B.Check()
    local Hx = ns.T.HEX
    local lines = {}
    local me = {}
    for _, x in ipairs(res.me.buffs) do me[#me + 1] = x end
    for _, x in ipairs(res.me.cons) do me[#me + 1] = x end
    if #me > 0 then lines[#lines + 1] = Hx.bad .. "Dir fehlt:|r " .. table.concat(me, ", ") end
    local n = 0
    for _, row in ipairs(res.rows) do
        if row.active and #row.miss > 0 then
            n = n + 1
            if n <= 5 then lines[#lines + 1] = row.b.label .. Hx.dim .. " (" .. #row.miss .. "):|r " .. B.NameList(row.miss, 6) end
        end
    end
    if n > 5 then lines[#lines + 1] = Hx.dim .. "… und " .. (n - 5) .. " weitere Buffs|r" end
    if #lines == 0 then
        if force then ns.Print("Buffs: Es fehlt nichts.") end
        if B.rf then B.rf:Hide() end
        return false
    end
    local f = B.Reminder()
    f.txt:SetText(table.concat(lines, "\n"))
    f:SetHeight(math.max(90, 60 + #lines * 16))
    f.raid:SetEnabled(n > 0 and B.Channel("RAID") ~= nil)
    f.party:SetEnabled(n > 0 and B.Channel("PARTY") ~= nil)
    f:Show()
    B.hideAt = time() + 45
    if ns.After then ns.After("Raid", 46, function() if B.rf and B.hideAt and time() >= B.hideAt then B.rf:Hide() end end) end
    return true
end

---------------------------------------------------------------------------
-- Ereignisse, Befehl, Ansicht anmelden
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ns.TimeFrame(ev, "Raid-Buffs")
ev:RegisterEvent("READY_CHECK")
ev:SetScript("OnEvent", function(_, event)
    if ns.Off(event) then return end
    if ns.InBG and ns.InBG() then return end
    if event == "READY_CHECK" then
        ns.After("Raid", 1.5, function() pcall(B.Remind) end)
    end
end)

function B.Slash(arg)
    arg = (arg or ""):lower()
    if arg == "raid" then B.Say("RAID")
    elseif arg == "gruppe" or arg == "party" then B.Say("PARTY")
    elseif arg == "an" or arg == "aus" then
        R.db().set.buffReminder = (arg == "an")
        ns.Print("Buff-Erinnerung beim Bereitschaftscheck " .. arg .. ".")
    else
        B.Remind(true)
    end
end

ns.Suite:RegisterModule({
    id = "raidbuffs", parent = "raid", name = "Buffs",
    desc = "Wem fehlen Klassen-Buffs – per Klick im Raid- oder Gruppenchat sagen",
    create = function(p)
        BV:Create(p)
        local acc = 0
        local t = CreateFrame("Frame", nil, p)
        ns.TimeFrame(t, "Raid-Ansicht")
        t:SetScript("OnUpdate", function(_, dt) acc = acc + (dt or 0); if acc >= 3 then acc = 0; BV:Refresh() end end)
    end,
    onShow = function() pcall(B.Check); BV:Refresh() end,
    onResize = function(p, w, h) BV:Layout(w, h) end,
})
