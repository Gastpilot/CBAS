-- CBAS Titel - alle in WoW: Forever erreichbaren Titel, sortiert nach Herkunft.
-- Quellen (Stand 16.12.2026): Client-Daten laut foreverdb.net/titles (40 Titel), Warcraft Tavern
-- (Datamining 16.09.), warcraft.wiki.gg Legacy System (keine Titel im Belohnungspfad),
-- Blizzard-Raidartikel (Barrow Deeps, Hyjal, Onyxia: keine Titel).
--
-- Was das Spiel live liefert:
--   GetNumTitles / GetTitleName(id) / IsTitleKnown(id)  -> Name in Spielsprache + "hast du"
--   GetCurrentTitle / SetCurrentTitle(id)               -> aktiver Titel (nur auf Klick)
-- PvP-Raenge haben feste IDs (1-14 Allianz, 15-28 Horde). Die neuen Forever-Titel haben
-- unbekannte IDs -> CBAS sucht sie einmal ueber den Namen (deutsch + englisch) und merkt sich
-- die ID (CBASDB.titles.ids). Titel aus dem Spiel, die nicht in der Liste stehen, erscheinen
-- unter "Sonstige" - so faellt neuer Inhalt sofort auf.
-- Je Char wird gespeichert, welche Titel er hat (CBASDB.titles.chars, max. 40 Chars / 180 Tage).
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local S = ns.S
local TI = {}
ns.Titel = TI

local function N(v) v = S(v); return type(v) == "number" and v or nil end
local function Low(s) return (s:lower():gsub("Ä", "ä"):gsub("Ö", "ö"):gsub("Ü", "ü")) end

---------------------------------------------------------------------------
-- Kategorien (Reihenfolge = Anzeige). empty = Erklaerung, wenn es (noch) keine Titel gibt.
---------------------------------------------------------------------------
TI.CATS = {
    { id = "prof", name = "Berufe", icon = "Interface\\Icons\\Trade_BlackSmithing",
      desc = "Zertifizierung kaufen (80 Merchant's Favor), benutzen = Titel für alle Chars des Accounts. Anzeigen geht ab Skill 300 im Beruf." },
    { id = "pvp", name = "PvP", icon = "Interface\\Icons\\INV_BannerPVP_01",
      desc = "Ehrenränge 1–14. Jeder Rang hat einen eigenen Titel, je Fraktion verschieden. Den Weg zu Rang 14 zeigt der PvP-Reiter." },
    { id = "rep", name = "Ruf", icon = "Interface\\Icons\\INV_Misc_Note_02",
      desc = "Über Ruf und Quests. Anzeigen nur, solange der Ruf stimmt." },
    { id = "world", name = "Welt & Events", icon = "Interface\\Icons\\Trade_Fishing",
      desc = "Zeitlich begrenzt: hält nur bis zur nächsten Runde." },
    { id = "raid", name = "Schlachtzüge", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_Black",
      empty = "Bisher keine. Barrow Deeps, Hyjal und Onyxia geben keinen Titel (Stand 16.12.). Kommt einer dazu, erscheint er hier bzw. unter „Sonstige“." },
    { id = "legacy", name = "Vermächtnis", icon = "Interface\\Icons\\INV_Misc_Book_09",
      empty = "Keine Titel. Der Belohnungspfad gibt bei 15/25/40/55 Punkten Spielzeug, Haustier, Wappenrock und Reittier (Spectral Bear); die Bäume geben Talente." },
    { id = "unknown", name = "Noch unbekannt", icon = "Interface\\Icons\\INV_Misc_QuestionMark",
      desc = "Stehen in den Spieldaten, aber niemand weiß bisher, wie man sie bekommt." },
    { id = "other", name = "Sonstige aus dem Spiel", icon = "Interface\\Icons\\INV_Misc_Gem_Variety_01",
      desc = "Kennt das Spiel, aber nicht die CBAS-Liste – vermutlich neu.",
      empty = "Keine – die CBAS-Liste deckt alle Titel des Spiels ab." },
}
TI.CATBY = {}
for i, c in ipairs(TI.CATS) do c.order = i; TI.CATBY[c.id] = c end

---------------------------------------------------------------------------
-- Titel. pre = Titel vor dem Namen. pat = Suchwoerter (klein) fuer den Namen im Spiel.
-- tid = feste Titel-ID (nur PvP). faction = nur fuer diese Fraktion.
---------------------------------------------------------------------------
local PROF = {
    { "alch", "Alchemist", "der Alchemist", { "alchem" } },
    { "bs", "Blacksmith", "der Schmied", { "schmied", "blacksmith" } },
    { "ench", "Enchanter", "der Verzauberer", { "verzauber", "enchanter" } },
    { "eng", "Engineer", "der Ingenieur", { "ingenieur", "engineer" } },
    { "lw", "Leatherworker", "der Lederer", { "lederer", "lederverarb", "leatherworker" } },
    { "tail", "Tailor", "der Schneider", { "schneider", "tailor" } },
}
TI.LIST = {}
for _, p in ipairs(PROF) do
    TI.LIST[#TI.LIST + 1] = { key = "prof_" .. p[1], cat = "prof", en = "the " .. p[2], de = p[3], pat = p[4],
        prof = p[1], skill = 300,
        how = "Zertifizierung für " .. p[2] .. " (80 Merchant's Favor) benutzen · Skill 300 zum Anzeigen" }
end

-- PvP: Rang, Allianz (en, de), Horde (en, de)
TI.PVP = {
    { "Private", "Gefreiter", "Scout", "Späher" },
    { "Corporal", "Fußknecht", "Grunt", "Grunzer" },
    { "Sergeant", "Landsknecht", "Sergeant", "Waffenträger" },
    { "Master Sergeant", "Feldwebel", "Senior Sergeant", "Schlachtrufer" },
    { "Sergeant Major", "Fähnrich", "First Sergeant", "Rottenmeister" },
    { "Knight", "Leutnant", "Stone Guard", "Steingardist" },
    { "Knight-Lieutenant", "Hauptmann", "Blood Guard", "Blutgardist" },
    { "Knight-Captain", "Kürassier", "Legionnaire", "Zornbringer" },
    { "Knight-Champion", "Ritter der Allianz", "Centurion", "Klinge der Horde" },
    { "Lieutenant Commander", "Feldkommandant", "Champion", "Feldherr" },
    { "Commander", "Rittmeister", "Lieutenant General", "Sturmreiter" },
    { "Marshal", "Marschall", "General", "Kriegsherr" },
    { "Field Marshal", "Feldmarschall", "Warlord", "Kriegsfürst" },
    { "Grand Marshal", "Großmarschall", "High Warlord", "Oberster Kriegsfürst" },
}
for r, e in ipairs(TI.PVP) do
    TI.LIST[#TI.LIST + 1] = { key = "pvp_a" .. r, cat = "pvp", en = e[1], de = e[2], pre = true, faction = "Alliance",
        rank = r, tid = r, how = "Ehrenrang " .. r .. (r == 14 and " – höchster Rang" or "") }
    TI.LIST[#TI.LIST + 1] = { key = "pvp_h" .. r, cat = "pvp", en = e[3], de = e[4], pre = true, faction = "Horde",
        rank = r, tid = 14 + r, how = "Ehrenrang " .. r .. (r == 14 and " – höchster Rang" or "") }
end

local MORE = {
    { key = "bloodsail", cat = "rep", en = "Bloodsail Admiral", de = "Blutsegeladmiral", pre = true, pat = { "blutsegel", "bloodsail" },
      rep = 87, repName = { "Bloodsail Buccaneers", "Blutsegelbukaniere" }, repMin = 5,
      how = "Ruf bei den Blutsegelbukanieren · anzeigen nur mit gutem Ruf dort (Weg im Detail noch nicht belegt)" },
    { key = "magram", cat = "rep", en = "of the Magram", de = "der Magram", pat = { "magram" },
      rep = 93, repName = { "Magram Clan Centaur", "Zentaurenklan der Magram" }, repMin = 8, rival = "gelkis",
      how = "Quest bei Ehrfürchtig mit den Magram (Desolace) · Titel gilt für den Account" },
    { key = "gelkis", cat = "rep", en = "of the Gelkis", de = "der Gelkis", pat = { "gelkis" },
      rep = 92, repName = { "Gelkis Clan Centaur", "Zentaurenklan der Gelkis" }, repMin = 8, rival = "magram",
      how = "Quest bei Ehrfürchtig mit den Gelkis (Desolace) · Gegenspieler der Magram" },
    { key = "angler", cat = "world", en = "Master Angler", de = "Meisterangler", pre = true, pat = { "angler" },
      how = "Wettangeln im Schlingendorntal gewinnen · hält ca. 6,5 Tage" },
    { key = "nightclaw", cat = "unknown", en = "of the Nightclaw", de = "der Nachtklaue", pat = { "nightclaw", "nachtklaue" },
      repName = { "Nightclaw", "Nachtklaue" }, repMin = 8,
      how = "Weg unbekannt · passt zur neuen Fraktion der Nightclaw-Druiden" },
    { key = "harbinger", cat = "unknown", en = "the Harbinger of Darkness", de = "der Vorbote der Finsternis", pat = { "harbinger", "vorbot", "finsternis" },
      how = "Weg unbekannt · nichts im Spiel oder bei Blizzard verrät ihn bisher" },
}
for _, e in ipairs(MORE) do TI.LIST[#TI.LIST + 1] = e end
TI.BY = {}
for i, e in ipairs(TI.LIST) do e.order = i; TI.BY[e.key] = e end
TI.TOTAL = #TI.LIST      -- 40

---------------------------------------------------------------------------
-- Speicher
---------------------------------------------------------------------------
local MAX_CHARS, FORGET = 40, 180 * 86400
function TI.db()
    ns.db.titles = ns.db.titles or {}
    local d = ns.db.titles
    d.ids = d.ids or {}          -- [key] = Titel-ID im Spiel
    d.chars = d.chars or {}      -- [Char] = { t, k = { [key] = true } }
    return d
end

function TI.Key()
    if ns.Chars and ns.Chars.Key then return ns.Chars.Key() end
    return S(UnitName("player")) or "?"
end

function TI.Faction()
    local ok, f = pcall(UnitFactionGroup, "player")
    f = ok and S(f) or nil
    return (f == "Alliance") and "Alliance" or "Horde"
end

---------------------------------------------------------------------------
-- Spiel abfragen
---------------------------------------------------------------------------
-- Titelname im Spiel ohne Platzhalter/Leerzeichen; nil = gibt es nicht
function TI.GameName(id)
    if not (id and GetTitleName) then return nil end
    local ok, nm = pcall(GetTitleName, id)
    nm = ok and S(nm) or nil
    if type(nm) ~= "string" then return nil end
    nm = nm:gsub("%%s", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return nm ~= "" and nm or nil
end

function TI.Known(id)
    if not (id and IsTitleKnown) then return false end
    local ok, k = pcall(IsTitleKnown, id)
    return ok and S(k) and true or false
end

function TI.NumGame()
    if not GetNumTitles then return 0 end
    local ok, n = pcall(GetNumTitles)
    return ok and N(n) or 0
end

-- Titel-IDs zuordnen (einmal je Sitzung; gelernte IDs bleiben gespeichert)
-- Ergebnis: TI.game = { [key] = { id, name } }, TI.extra = { {id, name, known} } (nicht in der Liste)
local scanned
function TI.Scan(force)
    if scanned and not force then return end
    scanned = true
    local d = TI.db()
    local game, used = {}, {}
    for _, e in ipairs(TI.LIST) do
        local id = e.tid or d.ids[e.key]
        local nm = id and TI.GameName(id)
        if nm then game[e.key] = { id = id, name = nm }; used[id] = true end
    end
    local n = math.min(TI.NumGame(), 2000)
    local rest = {}
    for id = 1, n do
        if not used[id] then
            local nm = TI.GameName(id)
            if nm then
                local l = Low(nm)
                local hit
                for _, e in ipairs(TI.LIST) do
                    if not game[e.key] and e.pat then
                        for _, p in ipairs(e.pat) do if l:find(p, 1, true) then hit = e; break end end
                    end
                    if hit then break end
                end
                if hit then
                    game[hit.key] = { id = id, name = nm }; d.ids[hit.key] = id; used[id] = true
                else
                    rest[#rest + 1] = { id = id, name = nm }
                end
            end
        end
    end
    -- Viele unbekannte = Client mit allen Retail-Titeln -> nur bekannte zeigen (sonst Hunderte Zeilen)
    local extra = {}
    for _, x in ipairs(rest) do
        x.known = TI.Known(x.id)
        if #rest <= 20 or x.known then extra[#extra + 1] = x end
    end
    TI.game, TI.extra, TI.extraHidden = game, extra, #rest - #extra
end

function TI.Current()
    if not GetCurrentTitle then return nil end
    local ok, id = pcall(GetCurrentTitle)
    id = ok and N(id) or nil
    return (id and id > 0) and id or nil
end

-- Klick: Titel tragen (id) bzw. ablegen (nil)
function TI.Wear(id)
    if not SetCurrentTitle then return false end
    local ok = pcall(SetCurrentTitle, id or -1)
    return ok
end

---------------------------------------------------------------------------
-- Fortschritt
---------------------------------------------------------------------------
TI.STANDING = { "Hasserfüllt", "Feindselig", "Unfreundlich", "Neutral", "Freundlich", "Wohlwollend", "Respektvoll", "Ehrfürchtig" }

local repCache = { t = -100 }
local function RepByName(names)
    if not (GetNumFactions and GetFactionInfo) then return nil end
    local ok, n = pcall(GetNumFactions)
    n = ok and N(n) or 0
    for i = 1, math.min(n, 300) do
        local ok2, nm, _, st = pcall(GetFactionInfo, i)
        nm = ok2 and S(nm)
        if type(nm) == "string" then
            for _, want in ipairs(names) do if nm == want then return N(st) end end
        end
    end
end
function TI.Rep(e)
    local now = GetTime and GetTime() or 0
    if now - repCache.t > 10 then repCache = { t = now } end
    if repCache[e.key] ~= nil then return repCache[e.key] or nil end
    local st
    local CR = C_Reputation
    if e.rep and CR and CR.GetFactionDataByID then
        local ok, d = pcall(CR.GetFactionDataByID, e.rep)
        if ok and type(d) == "table" then st = N(d.reaction) end
    end
    if not st and e.rep and GetFactionInfoByID then
        local ok, _, _, s = pcall(GetFactionInfoByID, e.rep)
        if ok then st = N(s) end
    end
    if not st and e.repName then st = RepByName(e.repName) end
    repCache[e.key] = st or false
    return st
end

-- eigene Berufe: { alch = 285, ... } (nutzt das Gildenfenster, sonst eigene Abfrage)
local profCache = { t = -100 }
function TI.Profs()
    local now = GetTime and GetTime() or 0
    if now - profCache.t < 10 and profCache.v then return profCache.v end
    local out = {}
    if ns.GuildPlus and ns.GuildPlus.MyProfs then
        local ok, v = pcall(ns.GuildPlus.MyProfs)
        if ok and type(v) == "table" then out = v end
    end
    if not next(out) then
        local WORDS = { alch = { "alchemie", "alchemy" }, bs = { "schmiedekunst", "blacksmithing" }, ench = { "verzauberkunst", "enchanting" },
            eng = { "ingenieurskunst", "engineering" }, lw = { "lederverarbeitung", "leatherworking" }, tail = { "schneiderei", "tailoring" } }
        local function put(name, lvl)
            if type(name) ~= "string" then return end
            local l = Low(name)
            for k, ws in pairs(WORDS) do for _, w in ipairs(ws) do if l == w then out[k] = N(lvl) or 0 end end end
        end
        if GetProfessions and GetProfessionInfo then
            local ok, a, b = pcall(GetProfessions)
            if ok then
                for _, idx in ipairs({ S(a) or 0, S(b) or 0 }) do
                    if idx ~= 0 then
                        local ok2, name, _, lvl = pcall(GetProfessionInfo, idx)
                        if ok2 then put(S(name), S(lvl)) end
                    end
                end
            end
        end
        if not next(out) and GetNumSkillLines and GetSkillLineInfo then
            local ok, n = pcall(GetNumSkillLines)
            for i = 1, math.min(ok and N(n) or 0, 80) do
                local ok2, name, hdr, _, rank = pcall(GetSkillLineInfo, i)
                if ok2 and not S(hdr) then put(S(name), S(rank)) end
            end
        end
    end
    profCache = { t = now, v = out }
    return out
end

function TI.PvPRank()
    if ns.PvP and ns.PvP.Read then
        local ok, st = pcall(ns.PvP.Read)
        if ok and type(st) == "table" then return st.rank or 0, st.live end
    end
    return nil
end

-- Status eines Titels: { state = "have"|"alt"|"ready"|"open"|"other", text, known, id, name }
--   have  = dieser Char hat ihn   alt = ein anderer Char hat ihn   ready = Bedingung erfuellt
--   open  = noch nicht            other = andere Fraktion
function TI.Status(e)
    TI.Scan()
    local g = TI.game and TI.game[e.key]
    local s = { id = g and g.id, name = g and g.name }
    s.known = g and TI.Known(g.id) or false
    local Hx = ns.T and ns.T.HEX or { ok = "", dim = "", warn = "" }
    if s.known then s.state, s.text = "have", "hast du"; return s end
    if e.faction and e.faction ~= TI.Faction() then s.state, s.text = "other", "andere Fraktion"; return s end
    local alt = TI.OnOtherChar(e.key)
    if alt then s.state, s.text = "alt", "hat " .. alt; return s end
    s.state = "open"
    if e.prof then
        local lvl = TI.Profs()[e.prof]
        if lvl then
            s.text = "Skill " .. lvl .. " / " .. e.skill
            if lvl >= e.skill then s.state, s.text = "ready", "Skill 300 – Zertifizierung fehlt" end
        else
            s.text = "Beruf nicht gelernt"
        end
    elseif e.rank then
        local r = TI.PvPRank()
        if r then
            s.text = "dein Rang " .. r .. " / " .. e.rank
        else
            s.text = "Rang " .. e.rank .. " nötig"
        end
    elseif e.rep or e.repName then
        local st = TI.Rep(e)
        if st then
            s.text = TI.STANDING[st] or ("Stufe " .. st)
            if e.repMin and st >= e.repMin then s.state, s.text = "ready", s.text .. " – Ruf reicht" end
        else
            s.text = "Ruf unbekannt"
        end
    else
        s.text = e.cat == "unknown" and "unbekannt" or "offen"
    end
    return s
end

---------------------------------------------------------------------------
-- Andere Chars
---------------------------------------------------------------------------
function TI.Save()
    if not ns.db then return end
    local key = TI.Key()
    if not key or key == "?" then return end
    TI.Scan()
    local k, any = {}, false
    for _, e in ipairs(TI.LIST) do
        local g = TI.game and TI.game[e.key]
        if g and TI.Known(g.id) then k[e.key] = true; any = true end
    end
    local chars = TI.db().chars
    chars[key] = { t = time(), k = k, f = TI.Faction() }
    -- aufraeumen: alt oder zu viele
    local now, list = time(), {}
    for n, c in pairs(chars) do
        if type(c) ~= "table" or (now - (c.t or 0)) > FORGET then chars[n] = nil else list[#list + 1] = { n, c.t or 0 } end
    end
    if #list > MAX_CHARS then
        table.sort(list, function(a, b) return a[2] > b[2] end)
        for i = MAX_CHARS + 1, #list do chars[list[i][1]] = nil end
    end
    return any
end

function TI.OnOtherChar(key)
    local me = TI.Key()
    for n, c in pairs(TI.db().chars) do
        if n ~= me and type(c) == "table" and c.k and c.k[key] then return (n:match("^(%S+)") or n) end
    end
end

---------------------------------------------------------------------------
-- Liste fuer die Ansicht: Kategorien mit Eintraegen
--   filter = Kategorie-ID oder nil (alle); both = beide Fraktionen bei PvP
---------------------------------------------------------------------------
function TI.Build(filter, both)
    TI.Scan()
    local fac = TI.Faction()
    local out, have, total = {}, 0, 0
    for _, c in ipairs(TI.CATS) do
        if not filter or filter == c.id then
            local items, h, n = {}, 0, 0
            if c.id == "other" then
                for _, x in ipairs(TI.extra or {}) do
                    local st = { id = x.id, name = x.name, known = x.known, state = x.known and "have" or "open", text = x.known and "hast du" or "Weg unbekannt" }
                    items[#items + 1] = { e = { key = "x" .. x.id, cat = "other", en = x.name, how = "Titel-ID " .. x.id }, s = st }
                    n = n + 1; if x.known then h = h + 1 end
                end
            else
                for _, e in ipairs(TI.LIST) do
                    if e.cat == c.id and (both or not e.faction or e.faction == fac) then
                        local st = TI.Status(e)
                        items[#items + 1] = { e = e, s = st }
                        if not (e.faction and e.faction ~= fac) then
                            n = n + 1; if st.known then h = h + 1 end
                        end
                    end
                end
            end
            have, total = have + h, total + n
            out[#out + 1] = { cat = c, items = items, have = h, n = n }
        end
    end
    return out, have, total
end

-- Anzeigename: Titel mit dem Vornamen des Chars ("Gefreiter Craphunt", "Craphunt der Alchemist")
function TI.Display(e, s)
    local nm = (s and s.name) or (GetLocale and S(GetLocale()) == "deDE" and e.de) or e.en or "?"
    local me = S(UnitName("player")) or "Name"
    me = me:match("^(%S+)") or me
    local pre = e.pre
    if s and s.id and GetTitleName then
        local ok, _, player = pcall(GetTitleName, s.id)
        -- 2. Rueckgabe "playerTitle": true = Name steht vorn (Titel hinten)
        if ok and S(player) ~= nil and e.cat == "other" then pre = not S(player) end
    end
    if pre then return nm .. " " .. me end
    return me .. " " .. nm
end

---------------------------------------------------------------------------
-- Ereignisse: Stand je Char merken
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "KNOWN_TITLES_UPDATE", "NEW_TITLE_EARNED", "OLD_TITLE_LOST" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local queued = false
ns.TimeFrame(ev, "Titel")
ev:SetScript("OnEvent", function(_, event) if ns.Off(event) then return end
    if event ~= "PLAYER_ENTERING_WORLD" then scanned = false end
    if event == "NEW_TITLE_EARNED" then
        ns.Print("Neuer Titel freigeschaltet – |cffffd100/crap titel|r zeigt alle.")
    end
    if queued then return end
    queued = true
    ns.After("Titel", 5, function()
        queued = false
        pcall(TI.Save)
        if TI.UI and TI.UI.panel and TI.UI.panel:IsShown() then pcall(TI.UI.Refresh, TI.UI) end
    end)
end)
