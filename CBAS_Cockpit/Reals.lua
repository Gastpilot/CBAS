-- CBAS Cockpit - Lorenhall Reals (frueher "Inis", Modul-ID bleibt "inis"): Welche Dungeon-Bosse habe ich HEUTE schon gelegt?
-- Hintergrund (WoW Forever): Jeder Dungeon-Boss ab Stufe 55 (ausser Rare-Bossen) gibt einmal pro Tag
-- "Angelaufene Lorenhall-Reals" (Tarnished Undermine Real), Cap 165. Wer jeden Boss einmal am Tag legt,
-- sammelt am schnellsten. Mengen je Boss: Method.gg (WoW Forever, Stand Dez. 2026).
-- Erkennung (sprachunabhaengig):
--   1. ENCOUNTER_END / BOSS_KILL mit der Encounter-ID (IDs aus DBM-Party-Vanilla / DBM-Party-Forever)
--   2. Ziel stirbt und ist ein bekannter Boss (NPC-ID) - fuer Bosse ohne Encounter (z. B. Pusillin)
--   3. englischer oder schon gelernter (deutscher) Bossname
--   4. von Hand: Klick auf den Boss hakt ab / nimmt zurueck
-- Haken gelten je Charakter bis zum taeglichen Server-Reset (GetQuestResetTime).
-- Leichtgewichtig: Ereignisse nur in Instanzen ausgewertet, Ansicht rechnet nur, wenn sie offen ist.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local S = ns.S
local IN = {}
ns.Inis = IN

IN.CAP = 165
IN.SOURCE = "Method.gg (Reals je Boss), Blizzard-Hotfix 15.12. (Kristall-Bosse Terrasse), Encounter-IDs aus DBM"

-- k = Schluessel, en = englisch, de = deutsch (wo bekannt), n = Reals (nil = unbestaetigt), enc = Encounter-IDs, npc = NPC-IDs
IN.DUNGEONS = {
    { key = "bmh", name = "Blackmaw Hold", zone = 2974, bosses = {
        { k = "impaan", en = "Impaan the Imprisoner", de = "Impaan der Kerkermeister", n = 1, enc = { 3316 } },
        { k = "bonesnout", en = "Bonesnout the Unbroken", de = "Knochenschnauze der Ungebrochene", n = 1, enc = { 3322 } },
        { k = "withermaw", en = "Withermaw", de = "Welkschlund", n = 1, enc = { 3315 } },
        { k = "bloodmane", en = "Elder Shaman Bloodmane", de = "Schamanenältester Bloodmane", n = 1, enc = { 3327 } },
        { k = "behemoth", en = "Blackmaw Behemoth", de = "Behemoth des Schwarzschlunds", n = 1, enc = { 3323 } },
        { k = "unbound", en = "Unbound Spirit", de = "Ungebundener Geist", n = 1, enc = { 3336 } },
        { k = "varrox", en = "Varrox Bleakhoof", n = 1, enc = { 3334 } },
    } },
    { key = "brd", name = "Schwarzfelstiefen", zone = 230, bosses = {
        { k = "fineous", en = "Fineous Darkvire", n = 1, enc = { 234 }, npc = { 9056 } },
        { k = "incendius", en = "Lord Incendius", n = 1, enc = { 232 }, npc = { 9017 } },
        { k = "baelgar", en = "Bael'Gar", n = 1, enc = { 235 }, npc = { 9016 } },
        { k = "angerforge", en = "General Angerforge", n = 1, enc = { 236 }, npc = { 9033 } },
        { k = "argelmach", en = "Golem Lord Argelmach", n = 1, enc = { 237 }, npc = { 8983 } },
        { k = "hurley", en = "Hurley Blackbreath", n = 1, enc = { 238 }, npc = { 9537 } },
        { k = "phalanx", en = "Phalanx", n = 1, enc = { 239 }, npc = { 9502 } },
        { k = "seven", en = "The Seven", n = nil, enc = { 243 }, npc = { 9035, 9036, 9037, 9038, 9039, 9040, 9034 } },
        { k = "flamelash", en = "Ambassador Flamelash", n = 1, enc = { 242 }, npc = { 9156 } },
        { k = "magmus", en = "Magmus", n = 1, enc = { 244 }, npc = { 9938 } },
        { k = "emperor", en = "Emperor Dagran Thaurissan", n = 2, enc = { 245, 2790 }, npc = { 9019 } },
    } },
    { key = "lbrs", name = "Untere Schwarzfelsspitze", zone = 229, bosses = {
        { k = "omokk", en = "Highlord Omokk", n = 1, enc = { 267 }, npc = { 9196 } },
        { k = "voshgajin", en = "Shadow Hunter Vosh'gajin", n = 1, enc = { 268 }, npc = { 9236 } },
        { k = "voone", en = "War Master Voone", n = 1, enc = { 269 }, npc = { 9237 } },
        { k = "smolderweb", en = "Mother Smolderweb", n = 1, enc = { 270 }, npc = { 10596 } },
        { k = "urok", en = "Urok Doomhowl", n = 1, need = "Kopf + Spieß", how = "Omokks Kopf (von Hochlord Omokk) mit dem Roughshod-Spieß am Tributhaufen von Urok einsetzen. Danach kommen erst Oger-Wellen.", enc = { 271 }, npc = { 10584 } },
        { k = "halycon", en = "Halycon", n = 1, enc = { 274 }, npc = { 10220 } },
        { k = "gizrul", en = "Gizrul the Slavener", n = 1, enc = { 273 }, npc = { 10268 } },
        { k = "wyrmthalak", en = "Overlord Wyrmthalak", n = 3, enc = { 275 }, npc = { 9568 } },
    } },
    { key = "ubrs", name = "Obere Schwarzfelsspitze", zone = 229, bosses = {
        { k = "emberseer", en = "Pyroguard Emberseer", n = 1, enc = { 3062 }, npc = { 9816 } },
        { k = "rend", en = "Warchief Rend Blackhand", n = 1, enc = { 3063 }, npc = { 10429 } },
        { k = "beast", en = "The Beast", n = 1, enc = { 3068 }, npc = { 10430 } },
        { k = "drakkisath", en = "General Drakkisath", n = 3, enc = { 3069 }, npc = { 10363 } },
    } },
    { key = "dme", name = "Düsterbruch Ost", zone = 429, bosses = {
        { k = "pusillin", en = "Pusillin", n = 1, npc = { 14354 } },
        { k = "zevrim", en = "Zevrim Thornhoof", n = 1, enc = { 343 }, npc = { 11490 } },
        { k = "hydrospawn", en = "Hydrospawn", n = 1, enc = { 344 }, npc = { 13280 } },
        { k = "lethtendris", en = "Lethtendris", n = 1, enc = { 345 }, npc = { 14327 } },
        { k = "alzzin", en = "Alzzin the Wildshaper", n = 1, enc = { 346 }, npc = { 11492 } },
    } },
    { key = "dmn", name = "Düsterbruch Nord", zone = 429, bosses = {
        { k = "gordok", en = "King Gordok", n = 3, enc = { 368 }, npc = { 11501 } },
    } },
    { key = "dmw", name = "Düsterbruch West", zone = 429, bosses = {
        { k = "tendris", en = "Tendris Warpwood", n = 1, enc = { 350 }, npc = { 11489 } },
        { k = "kalendris", en = "Magister Kalendris", n = 1, enc = { 348 }, npc = { 11487 } },
        { k = "illyanna", en = "Illyanna Ravenoak", n = 1, enc = { 347 }, npc = { 11488 } },
        { k = "immolthar", en = "Immol'thar", n = 1, enc = { 349 }, npc = { 11496 } },
        { k = "tortheldrin", en = "Prince Tortheldrin", n = 1, enc = { 361 }, npc = { 11486 } },
    } },
    { key = "scholo", name = "Scholomance", zone = 289, bosses = {
        { k = "kirtonos", en = "Kirtonos the Herald", n = 1, need = "Blut", how = "Blut der Unschuldigen im Kohlebecken auf dem Balkon (Kammer der Beschwörung). Das Blut droppt die Blutverwalterin des Kirtonos (und Jandice/Krastinov), sobald du die Quest \"Kirtonos der Herold\" einmal gemacht hast.", enc = { 2805, 451 }, npc = { 10506 } },
        { k = "jandice", en = "Jandice Barov", n = 1, enc = { 2804, 452 }, npc = { 10503 } },
        { k = "rattlegore", en = "Rattlegore", n = 1, enc = { 2811, 453 }, npc = { 11622 } },
        { k = "marduk", en = "Marduk Blackpool", n = 1, enc = { 2809, 454 }, npc = { 10433 } },
        { k = "vectus", en = "Vectus", n = 1, enc = { 2813, 455 }, npc = { 10432 } },
        { k = "ras", en = "Ras Frostwhisper", n = 1, enc = { 2810, 456 }, npc = { 10508 } },
        { k = "malicia", en = "Instructor Malicia", n = 1, enc = { 2803, 457 }, npc = { 10505 } },
        { k = "theolen", en = "Doctor Theolen Krastinov", n = 1, enc = { 2802, 458 }, npc = { 11261 } },
        { k = "polkelt", en = "Lorekeeper Polkelt", n = 1, enc = { 2808, 459 }, npc = { 10901 } },
        { k = "ravenian", en = "The Ravenian", n = 1, enc = { 2812, 460 }, npc = { 10507 } },
        { k = "alexei", en = "Lord Alexei Barov", n = 1, enc = { 2807, 461 }, npc = { 10504 } },
        { k = "illucia", en = "Lady Illucia Barov", n = 1, enc = { 2806, 462 }, npc = { 10502 } },
        { k = "gandling", en = "Darkmaster Gandling", n = 1, enc = { 2801, 463 }, npc = { 1853 } },
    } },
    { key = "shaper", name = "Shaper's Terrace", zone = 3001, bosses = {
        { k = "titanosaur", en = "Titanosaur", de = "Titanosaurus", n = 1, enc = { 3498 } },
        { k = "venomridge", en = "Venomridge", de = "Giftkamm", n = 1, enc = { 3501 } },
        { k = "thunderhoof", en = "Thunderhoof", n = 1, enc = { 3500 } },
        { k = "direhorn", en = "Direhorn Matriarch", de = "Terrorhornmatriarchin", n = 1, enc = { 3507 } },
        { k = "ravasaur", en = "Izha'Rel and Tor'Rel", de = "Ravasaurusjäger", alt = { "Ravasaur Hunters" }, n = 1, enc = { 3499 } },
        { k = "kingop", en = "King Op", de = "König Op", n = nil, enc = { 3504 } },
        -- Kristall-Bosse: geben seit dem Hotfix vom 15.12.2026 auch Reals (Menge unbestaetigt -> 1, lernt beim Looten)
        { k = "snowtalon", en = "Snowtalon", n = 1, npc = { 262297 }, need = "15x blau", how = "15 blaue Machtkristalle (Un'Goro) am blauen Kontrollpult in der Höhle hinter dem linken Wasserfall, nördlich von Titanosaurus" },
        { k = "cinder", en = "Cinder", n = 1, npc = { 261974 }, need = "15x rot", how = "15 rote Machtkristalle (Un'Goro) am roten Kontrollpult oben am Bergpfad im Westen (an den Feuerelementaren vorbei)" },
        { k = "bolt", en = "Bolt", n = 1, npc = { 262081 }, need = "15x gelb", how = "15 gelbe Machtkristalle (Un'Goro) am gelben Kontrollpult direkt hinter Giftkamm, in den Teergruben" },
        { k = "vitrix", en = "Vitrix", n = 1, npc = { 272561 }, need = "15x grün", how = "15 grüne Machtkristalle (Un'Goro) am grünen Kontrollpult in der Höhle hinter dem Bergtor bei den Raptoren Izha'Rel und Tor'Rel (Norden)" },
        { k = "nanaya", en = "Nanaya", n = 1, enc = { 3502 } },
    } },
    -- 2.82.9 (Spielerwunsch): lebendig + untot in einem Block; wing = Ueberschrift in der Bossliste
    { key = "strat", name = "Stratholme", zone = 329, bosses = {
        { k = "unforgiven", wing = "Lebendig", en = "The Unforgiven", n = 1, enc = { 472 }, npc = { 10516 } },
        { k = "timmy", en = "Timmy the Cruel", n = 1, need = "Platz leeren", how = "Alle Gegner auf dem Kreuzfahrerplatz töten, dann kommt Timmy.", enc = { 474 }, npc = { 10808 } },
        { k = "malor", en = "Malor the Zealous", alt = { "Commander Malor" }, n = 1, enc = { 476 }, npc = { 11032 } },
        { k = "malown", en = "Postmaster Malown", n = 1, need = "3 Briefkästen", how = "Der Stratholme-Kurier (Geist, läuft am Königsplatz) droppt 3 Briefkasten-Schlüssel. Beim 3. geöffneten Briefkasten kommt Malown mit 3 Untoten Postboten (Fluch entfernen, Furcht).", enc = { 1885 }, npc = { 11143 } },
        { k = "ezra", en = "Ezra Grimm", alt = { "Fras Siabi" }, n = 1, npc = { 11058 }, need = "Kiste", how = "Tabakkiste (Holzkiste) in seinem Laden anklicken, dann kommt er. Vorher die Gasse leeren, die Kiste zieht alles in der Nähe. Seit Hotfix 9.12. klappt das zuverlässig." },
        { k = "hammersmith", en = "Crimson Hammersmith", n = nil, npc = { 11120 }, need = "Pläne", how = "Schmiedepläne auf dem Boden auf dem Weg zu Kanonenmeister Willey anklicken. Ob er Reals gibt, ist nicht belegt: CBAS lernt es beim Looten." },
        { k = "willey", en = "Cannon Master Willey", n = 1, enc = { 475 }, npc = { 10997 } },
        { k = "galford", en = "Archivist Galford", n = 1, enc = { 477 }, npc = { 10811 } },
        { k = "balnazzar", en = "Balnazzar", n = 1, enc = { 478 }, npc = { 10813, 10812 } },
        { k = "nerubenkan", wing = "Untot", en = "Nerub'enkan", n = 1, enc = { 480 }, npc = { 10437 } },
        { k = "anastari", en = "Baroness Anastari", n = 1, enc = { 479 }, npc = { 10436 } },
        { k = "maleki", en = "Maleki the Pallid", n = 1, enc = { 481 }, npc = { 10438 } },
        { k = "barthilas", en = "Magistrate Barthilas", n = 1, enc = { 482 }, npc = { 10435 } },
        { k = "ramstein", en = "Ramstein the Gorger", n = 1, enc = { 483 }, npc = { 10439 } },
        { k = "rivendare", en = "Baron Rivendare", n = 2, enc = { 484 }, npc = { 10440 } },
    } },
    { key = "st", name = "Versunkener Tempel", zone = 109, bosses = {
        { k = "atalalarion", en = "Atal'alarion", n = 1, enc = { 3582 }, npc = { 8580 } },
        { k = "morphaz", en = "Morphaz & Hazzas", n = 1, enc = { 490, 491, 3586, 3585 }, npc = { 5719, 5722 } },
        { k = "jammalan", en = "Jammal'an & Ogom", n = 1, enc = { 488, 3589 }, npc = { 5710, 5711 } },
        { k = "dreamscythe", en = "Dreamscythe & Weaver", n = 1, enc = { 486, 487, 3588, 3587 }, npc = { 5721, 5720 } },
        { k = "eranikus", en = "Shade of Eranikus", n = 1, enc = { 493, 3584 }, npc = { 5709 } },
        { k = "avatar", en = "Avatar of Hakkar", n = 1, enc = { 492, 3583 }, npc = { 8443 } },
    } },
}

-- Index: Encounter-ID, NPC-ID, Name -> Boss (Boss.d = Dungeon)
local byEnc, byNpc, byName, byKey = {}, {}, {}, {}
local function Low(s) return type(s) == "string" and s:lower() or nil end
for _, d in ipairs(IN.DUNGEONS) do
    for _, b in ipairs(d.bosses) do
        b.d = d
        byKey[b.k] = b
        for _, id in ipairs(b.enc or {}) do byEnc[id] = b end
        for _, id in ipairs(b.npc or {}) do byNpc[id] = b end
        byName[Low(b.en)] = b
        if b.de then byName[Low(b.de)] = b end
        for _, a in ipairs(b.alt or {}) do byName[Low(a)] = b end
    end
end
IN.byKey = byKey

---------------------------------------------------------------------------
-- Daten
---------------------------------------------------------------------------
function IN.db()
    local db = ns.db
    db.inis = db.inis or {}
    local t = db.inis
    t.chars = t.chars or {}
    t.names = t.names or {}            -- gelernte Bossnamen im Client (Schluessel -> Name)
    t.hide = t.hide                    -- Erledigte ausblenden
    t.reals = t.reals or {}            -- [Boss] = { n, how = "gelernt"/"hand", t } - selbst gesehene/gesetzte Reals
    t.times = t.times or {}            -- [Dungeon] = { {s Sekunden, t Start, n Bosse, of Bosse gesamt}, ... } neueste zuerst
    -- 2.82.9: Strat lebendig/untot zusammengelegt -> alte Laufzeiten zusammenfuehren
    if t.times.stratl or t.times.stratu then
        local m = t.times.strat or {}
        for _, k in ipairs({ "stratl", "stratu" }) do
            for _, e in ipairs(t.times[k] or {}) do m[#m + 1] = e end
            t.times[k] = nil
        end
        table.sort(m, function(a, b) return (a.t or 0) > (b.t or 0) end)
        while #m > 30 do table.remove(m) end
        t.times.strat = m
    end
    return t
end

local function CharKey()
    local nm, rl = UnitName("player")
    if UnitFullName then
        local n2, r2 = UnitFullName("player")
        nm, rl = n2 or nm, r2 or rl
    end
    return ns.NormFull(ns.FullName(S(nm) or "?", S(rl)))
end

function IN.Char()
    local t = IN.db()
    local key = CharKey()
    local c = t.chars[key]
    if not c then c = { k = {} }; t.chars[key] = c end
    c.k = c.k or {}
    c.seen = time()
    return c, key
end

-- Beginn des aktuellen Tages (letzter Server-Reset)
function IN.DayStart()
    local u = ns.Tracker and ns.Tracker.UntilDaily and ns.Tracker.UntilDaily() or 86400
    return time() + u - 86400
end

function IN.Name(b)
    local n = IN.db().names[b.k]
    if n and n ~= "" then return n end
    if b.de and GetLocale and GetLocale() == "deDE" then return b.de end
    return b.en
end

-- Reals eines Bosses: selbst gesehen oder von Hand gesetzt schlaegt die Liste
function IN.Value(b)
    local o = IN.db().reals[b.k]
    if o and o.n then return o.n, o.how end
    return b.n, b.n and "liste" or nil
end

-- Lernen beim Looten: Leiche eines heute frisch gelegten Bosses oeffnen -> liegen Reals drin?
-- Quelle der Beute (GUID -> NPC-ID) sagt, von welchem Boss sie ist. Kein Real im Loot = 0.
IN.fresh = {}                      -- [Boss] = GetTime() des Kills (nur heute neu abgehakte)
function IN.StartLearn(b)
    IN.fresh[b.k] = GetTime()
end

function IN.Learn(b, n)
    local t = IN.db()
    local old = IN.Value(b)
    t.reals[b.k] = { n = n, how = "gelernt", t = time() }
    if old ~= n then
        ns.Print(string.format("Lorenhall Reals: %s gibt %s (selbst gesehen, vorher stand %s). Korrigiert.",
            IN.Name(b), n == 0 and "keine Reals" or (n .. " Real" .. (n == 1 and "" or "s")), old and tostring(old) or "?"))
    end
    IN.Changed()
end

local function IsRealName(name)
    local l = type(name) == "string" and name:lower()
    return l and (l:find("undermine", 1, true) or l:find("lorenhall", 1, true)) and true or false
end

-- 2.83.1 (Spieler: "Cinder Real gelootet, nichts abgehakt"): selbstheilend.
-- * Boss ueber NPC-ID aus der Liste ODER gelernte Zuordnung (db.npcMap) ODER Name (gesehen per Ziel/Maus)
-- * Real von einem Boss gelootet = Boss gelegt (auch wenn der Kill verpasst wurde)
-- * Real von unbekannter Quelle im Dungeon -> db.pending; Shift+Klick auf den Boss ordnet zu
IN.seen = {}                       -- [npcID] = Name (diese Sitzung, aus Ziel/Mouseover in Dungeons)
function IN.See(unit)
    local npc = IN.NpcID(UnitGUID and UnitGUID(unit))
    local nm = npc and S(UnitName(unit))
    if npc and type(nm) == "string" and nm ~= "" then IN.seen[npc] = nm end
end

function IN.BossByNpc(npc)
    if not npc then return nil end
    if byNpc[npc] then return byNpc[npc] end
    local m = IN.db().npcMap
    return m and m[npc] and byKey[m[npc]] or nil
end

-- Boss zu einer NPC-ID ueber den Namen finden (nur Bosse des aktuellen Dungeons); merkt die ID
function IN.BossByName(npc, name, zone)
    local b = byName[Low(name)] or (name and IN.LearnedByName(name))
    if b and zone and b.d.zone ~= zone then b = nil end
    if b and npc and not byNpc[npc] then
        local t = IN.db()
        t.npcMap = t.npcMap or {}
        t.npcMap[npc] = b.k
    end
    return b
end

function IN.OnLoot()
    if not GetNumLootItems then return end
    local here = IN.HereZone()
    if not here and not next(IN.fresh) then return end
    local q, max = IN.Reals()
    local atCap = q and max and max > 0 and q >= max
    local n = S(GetNumLootItems()) or 0
    local found, real = {}, {}      -- [Boss] = Reals / hatte Real-Slot
    for slot = 1, n do
        local isReal = false
        local okT, slotType = pcall(GetLootSlotType, slot)
        local _, name, qty = GetLootSlotInfo(slot)
        if (S(slotType) == 3 or (LOOT_SLOT_CURRENCY and S(slotType) == LOOT_SLOT_CURRENCY)) and IsRealName(S(name)) then isReal = true end
        local src = { GetLootSourceInfo and GetLootSourceInfo(slot) }
        for i = 1, #src, 2 do
            local npc = IN.NpcID(src[i])
            local cnt = isReal and (S(src[i + 1]) or S(qty) or 1) or 0
            local b = IN.BossByNpc(npc) or (npc and IN.seen[npc] and IN.BossByName(npc, IN.seen[npc], here))
            if b and (IN.fresh[b.k] or isReal) then
                found[b.k] = (found[b.k] or 0) + cnt
                if isReal then real[b.k] = true end
            elseif npc and isReal and here then
                IN.AddPending(npc, IN.seen[npc], here, cnt)
            end
        end
    end
    for k, v in pairs(found) do
        local b = byKey[k]
        if real[k] and not IN.DoneAt(b) then IN.RunKill(b); IN.Mark(b, "auto") end
        IN.fresh[k] = nil
        if v > 0 or not atCap then IN.Learn(b, math.min(5, v)) end
    end
end

-- unbekannte Real-Quelle merken (eine Chatzeile je NPC)
function IN.AddPending(npc, name, zone, cnt)
    local t = IN.db()
    t.pending = t.pending or {}
    local p = t.pending[npc]
    if not p then
        local dn
        for _, d in ipairs(IN.DUNGEONS) do if d.zone == zone then dn = d.name; break end end
        ns.Print(string.format("Lorenhall Reals: Real von %s gelootet (%s) - CBAS kennt diesen Boss noch nicht. Im Cockpit › Lorenhall Reals: Shift+Klick auf den richtigen Boss.",
            name and ("„" .. name .. "“") or ("NPC " .. npc), dn or "Dungeon"))
    end
    t.pending[npc] = { name = name or (p and p.name), zone = zone, n = math.max(cnt or 1, 1), t = time() }
    IN.Changed()
end

-- juengste offene Real-Quelle in einer Zone (24 Std.)
function IN.PendingFor(zone)
    local best, bnpc
    for npc, p in pairs(IN.db().pending or {}) do
        if p.zone == zone and time() - (p.t or 0) < 86400 and (not best or p.t > best.t) then best, bnpc = p, npc end
    end
    return best, bnpc
end

-- Shift+Klick: Quelle diesem Boss zuordnen -> ID merken, Name merken, abhaken, Reals lernen
function IN.Assign(key)
    local b = byKey[key]
    if not b then return false end
    local p, npc = IN.PendingFor(b.d.zone)
    if not p then return false end
    local t = IN.db()
    t.npcMap = t.npcMap or {}
    t.npcMap[npc] = b.k
    if p.name and p.name ~= b.en then t.names[b.k] = p.name end
    t.pending[npc] = nil
    if not IN.DoneAt(b) then IN.Mark(b, "auto") end
    IN.fresh[b.k] = nil
    IN.Learn(b, math.min(5, p.n or 1))
    ns.Print(string.format("Lorenhall Reals: %s zugeordnet - ab jetzt erkennt CBAS ihn selbst.", IN.Name(b)))
    return true
end

-- von Hand: Rechtsklick schaltet 0 -> 1 -> 2 -> 3 -> Liste
function IN.CycleValue(key)
    local b = byKey[key]
    if not b then return end
    local t = IN.db()
    local o = t.reals[b.k]
    local cur = o and o.n
    if cur == nil then t.reals[b.k] = { n = 0, how = "hand", t = time() }
    elseif cur >= 3 then t.reals[b.k] = nil
    else t.reals[b.k] = { n = cur + 1, how = "hand", t = time() } end
    IN.Changed()
end

function IN.DoneAt(b, c)
    c = c or IN.Char()
    local e = c.k[b.k]
    local t = type(e) == "table" and e.t or e
    if type(t) == "number" and t >= IN.DayStart() then return t, type(e) == "table" and e.how or nil end
    return nil
end

local listeners = {}
function IN.OnChange(fn) listeners[#listeners + 1] = fn end
function IN.Changed()
    for _, fn in ipairs(listeners) do pcall(fn) end
    if IN.UI and IN.UI.panel and IN.UI.panel:IsVisible() then IN.UI:Refresh() end
end

function IN.Mark(b, how)
    local c = IN.Char()
    if IN.DoneAt(b, c) then return false end
    c.k[b.k] = { t = time(), how = how or "auto" }
    if how ~= "hand" then IN.StartLearn(b) end
    IN.Changed()
    return true
end

function IN.Unmark(b)
    IN.Char().k[b.k] = nil
    IN.Changed()
end

function IN.Toggle(key)
    local b = byKey[key]
    if not b then return end
    if IN.DoneAt(b) then IN.Unmark(b) else IN.Mark(b, "hand") end
end

-- Encounter-Ende (Erfolg) -> Boss suchen und abhaken, Namen lernen
function IN.OnEncounter(id, name, ok)
    id, name = tonumber(S(id)), S(name)
    if ok == false then return nil end
    local b = (id and byEnc[id]) or byName[Low(name)] or (name and IN.LearnedByName(name))
    if not b then return nil end
    if type(name) == "string" and name ~= "" and name ~= b.en then IN.db().names[b.k] = name end
    IN.RunKill(b)
    IN.Mark(b, "auto")
    return b
end

function IN.LearnedByName(name)
    local l = Low(name)
    for k, n in pairs(IN.db().names) do if Low(n) == l then return byKey[k] end end
    return nil
end

-- Ziel gestorben: NPC-ID aus der GUID
function IN.NpcID(guid)
    guid = S(guid)
    if type(guid) ~= "string" then return nil end
    local kind, npc = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(npc) end
    return nil
end

function IN.OnTargetDead()
    local dead = UnitIsDead and S(UnitIsDead("target"))
    if dead ~= true then return nil end
    local npc = IN.NpcID(UnitGUID and UnitGUID("target"))
    local b = IN.BossByNpc(npc) or IN.BossByName(npc, S(UnitName("target")), IN.HereZone())
    if not b then return nil end
    -- Name im Client merken (z. B. deutscher Bossname)
    local nm = S(UnitName("target"))
    if type(nm) == "string" and nm ~= "" and nm ~= b.en and not b.enc then IN.db().names[b.k] = nm end
    IN.RunKill(b)
    IN.Mark(b, "auto")
    return b
end

-- Reals: Bestand aus der Waehrungsliste (ID wird gelernt, Name de/en)
local function IsReal(name)
    local l = Low(name)
    return l and (l:find("undermine", 1, true) or l:find("lorenhall", 1, true)) and true or false
end

function IN.Reals()
    if not C_CurrencyInfo then return nil end
    local t = IN.db()
    if t.realId and C_CurrencyInfo.GetCurrencyInfo then
        local ok, i = pcall(C_CurrencyInfo.GetCurrencyInfo, t.realId)
        if ok and type(i) == "table" and i.quantity then return S(i.quantity), S(i.maxQuantity) end
    end
    if not (C_CurrencyInfo.GetCurrencyListSize and C_CurrencyInfo.GetCurrencyListInfo) then return nil end
    local ok, n = pcall(C_CurrencyInfo.GetCurrencyListSize)
    if not ok or type(n) ~= "number" then return nil end
    for i = 1, math.min(n, 200) do
        local ok2, info = pcall(C_CurrencyInfo.GetCurrencyListInfo, i)
        if ok2 and type(info) == "table" and not info.isHeader and IsReal(S(info.name)) then
            if C_CurrencyInfo.GetCurrencyListLink then
                local ok3, link = pcall(C_CurrencyInfo.GetCurrencyListLink, i)
                local id = ok3 and type(S(link)) == "string" and tonumber(S(link):match("currency:(%d+)"))
                if id then t.realId = id end
            end
            return S(info.quantity), S(info.maxQuantity)
        end
    end
    return nil
end

-- Ueberblick fuer heute
function IN.Summary()
    local c = IN.Char()
    local s = { total = 0, got = 0, open = 0, bosses = 0, done = 0, list = {} }
    for _, d in ipairs(IN.DUNGEONS) do
        local e = { d = d, total = 0, open = 0, n = 0, done = 0, unk = 0 }
        for _, b in ipairs(d.bosses) do
            local bn = IN.Value(b)
            local v = bn or 0
            e.n = e.n + 1
            e.total = e.total + v
            if IN.DoneAt(b, c) then e.done = e.done + 1; s.got = s.got + v
            else e.open = e.open + v; if not bn then e.unk = e.unk + 1 end end
        end
        s.total, s.open = s.total + e.total, s.open + e.open
        s.bosses, s.done = s.bosses + e.n, s.done + e.done
        s.list[#s.list + 1] = e
    end
    return s
end

-- in welchem Dungeon der Liste stehe ich gerade? (Zonen-ID; geteilte Zonen -> mehrere)
function IN.HereZone()
    if not (IsInInstance and GetInstanceInfo) then return nil end
    local inside = S(IsInInstance())
    if inside ~= true then return nil end
    local ok, _, _, _, _, _, _, _, id = pcall(GetInstanceInfo)
    id = ok and tonumber(S(id)) or nil
    return id
end

function IN.Dur(s)
    s = math.max(0, math.floor(s or 0))
    if s >= 3600 then return string.format("%d Std. %d Min.", math.floor(s / 3600), math.floor(s % 3600 / 60)) end
    return math.floor(s / 60) .. " Min."
end

-- 23:05 bzw. 1:02:05
function IN.Clock(s)
    s = math.max(0, math.floor(s or 0))
    if s >= 3600 then return string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s % 3600 / 60), s % 60) end
    return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

---------------------------------------------------------------------------
-- Laufzeiten je Dungeon (2.82.0, Spielerwunsch): Betreten bis zum letzten Boss-Kill.
-- Zeit draussen (Reparieren, Geist laufen) zaehlt nicht. Wer innerhalb von 15 Min. wieder
-- reingeht, bleibt im selben Lauf. Faellt ein Boss, der in diesem Lauf schon vor dem
-- letzten Betreten lag, ist es eine neue Instanz (Reset) -> neuer Lauf ab diesem Betreten.
-- Geteilte Zonen (Duesterbruch, Schwarzfelsspitze, Strat): die Zeit wird nach den
-- gelegten Bossen auf die Fluegel verteilt. Ein Lauf nach /reload oder Login drin zaehlt nicht
-- (Start unbekannt). Gespeichert: 30 Laeufe je Dungeon, accountweit.
---------------------------------------------------------------------------
IN.RUN_GAP = 15 * 60
IN.RUN_MAX = 30
IN.RUN_AVG = 10                -- Durchschnitt ueber die letzten 10 Laeufe
local zoneSet = {}
for _, d in ipairs(IN.DUNGEONS) do zoneSet[d.zone] = true end

function IN.RunEnter(here, late)
    local t = IN.db()
    local r, now = t.run, time()
    if r and r.zone == here and (not r.left or now - r.left <= IN.RUN_GAP) then
        if r.left then r.out = (r.out or 0) + (now - r.left); r.left = nil end
        r.entered = now
        r.mlast = IN.MoneyNow()
        return r
    end
    if r then IN.RunFinish() end
    if here and zoneSet[here] then
        t.run = { zone = here, start = now, entered = now, out = 0, kills = {}, late = late and true or nil, mlast = IN.MoneyNow(), loot = {} }
    end
    return t.run
end

function IN.RunLeave()
    local r = IN.db().run
    if not r or r.left then return end
    r.left = time()
    -- alle Bosse der betroffenen Dungeons gelegt -> gleich abschliessen
    local per = {}
    for k in pairs(r.kills or {}) do
        local b = byKey[k]
        if b then per[b.d.key] = (per[b.d.key] or 0) + 1 end
    end
    local any, full = false, true
    for dk, n in pairs(per) do
        any = true
        for _, d in ipairs(IN.DUNGEONS) do if d.key == dk and n < #d.bosses then full = false end end
    end
    if any and full then IN.RunFinish() end
end

-- Gold je Lauf (2.82.6, Spielerwunsch): Geld (PLAYER_MONEY-Zuwachs, nicht am Händler/Briefkasten/Handel)
-- + eigene Beute (CHAT_MSG_LOOT "Ihr erhaltet Beute"), bewertet beim Abschluss: Händlerpreis und bester Preis
-- (AH-Marktwert minus Gebühr, falls handelbar und Flipper/Auctionator/TSM da sind; sonst Händler).
IN.moneyBusy = false
function IN.MoneyNow() return GetMoney and tonumber(S(GetMoney())) or nil end

local function ActiveRun()
    local r = IN.db().run
    if not r or r.left or r.late then return nil end
    return r
end

local function AddLoot(r, e)
    r.loot = r.loot or {}
    if #r.loot >= 400 then return end
    e.e = time() - r.start - (r.out or 0)
    r.loot[#r.loot + 1] = e
end

function IN.OnMoney()
    local r = ActiveRun()
    local m = IN.MoneyNow()
    if not r or not m then return end
    local d = m - (r.mlast or m)
    r.mlast = m
    if d > 0 and not IN.moneyBusy then AddLoot(r, { m = d }) end
end

local selfPrefix
local function SelfPrefixes()
    if selfPrefix then return selfPrefix end
    selfPrefix = {}
    for _, g in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF" }) do
        local f = _G[g]
        local pre = type(f) == "string" and f:match("^(.-)%%")
        if pre and pre ~= "" then selfPrefix[#selfPrefix + 1] = pre end
    end
    selfPrefix[#selfPrefix + 1] = "Ihr erhaltet Beute: "
    selfPrefix[#selfPrefix + 1] = "You receive loot: "
    return selfPrefix
end

-- liefert link, id, Anzahl fuer eigene Beute-Zeilen, sonst nil
function IN.ParseSelfLoot(msg)
    msg = S(msg)
    if type(msg) ~= "string" then return nil end
    local mine = false
    for _, pre in ipairs(SelfPrefixes()) do
        if msg:sub(1, #pre) == pre then mine = true; break end
    end
    if not mine then return nil end
    local link = msg:match("(|c[^|]*|Hitem:.-|h|r)") or msg:match("(|Hitem:.-|h)")
    local id = link and tonumber(link:match("item:(%d+)"))
    if not id then return nil end
    local n = tonumber(msg:match("|rx(%d+)") or msg:match("|r%s*x(%d+)") or msg:match("[x×](%d+)%.?%s*$")) or 1
    return link, id, n
end

function IN.OnLootMsg(msg)
    local r = ActiveRun()
    if not r then return end
    local link, id, n = IN.ParseSelfLoot(msg)
    if link then AddLoot(r, { l = link, id = id, n = n }) end
end

-- Stueckwert: Kisten-Modul (Haendler/AH) wenn da, sonst Haendlerpreis aus GetItemInfo
function IN.ItemValue(id, link)
    local K = ns.Kisten
    if K and K.ItemValue then
        local ok, v = pcall(K.ItemValue, id, link)
        if ok and type(v) == "table" then return v.vendor or 0, v.best or v.vendor or 0 end
    end
    local ok, sell = pcall(function() return select(11, GetItemInfo(link or id)) end)
    sell = ok and tonumber(S(sell)) or 0
    return sell, sell
end

function IN.Gold(c)
    local F = ns.Flip
    if F and F.Money then return F.Money(c, true) end
    if not c or c <= 0 then return "-" end
    local g = math.floor(c / 10000)
    if g > 0 then return "|cffffd700" .. g .. "g|r" end
    return "|cffc7c7cf" .. math.floor(c / 100) .. "s|r"
end

-- Beute-Eintraege eines Zeitfensters zusammenfassen
local function SumLoot(loot, from, to)
    local gm, gv, gb, items = 0, 0, 0, {}
    local byId = {}
    for _, e in ipairs(loot or {}) do
        if (e.e or 0) > from and (e.e or 0) <= to then
            if e.m then gm = gm + e.m
            elseif e.id then
                local v, b = IN.ItemValue(e.id, e.l)
                gv, gb = gv + v * e.n, gb + b * e.n
                local it = byId[e.id]
                if not it then it = { l = e.l, id = e.id, n = 0, b = b }; byId[e.id] = it; items[#items + 1] = it end
                it.n = it.n + e.n
            end
        end
    end
    table.sort(items, function(a, b) return (a.b or 0) * a.n > (b.b or 0) * b.n end)
    while #items > 8 do table.remove(items) end
    return gm, gv, gb, items
end

-- Rolle (2.82.5, Spielerwunsch: Tank- und DD-Laeufe trennen): Skillung (CBAS_Klassen) > Gruppenrolle > DD
IN.ROLES = { tank = "Tank", heal = "Heiler", dd = "DD" }
IN.ROLE_ORDER = { "tank", "dd", "heal" }
function IN.MyRole()
    local K = ns.Klassen
    if K and K.Spec then
        local ok, sp = pcall(K.Spec)
        local r = ok and type(sp) == "table" and type(sp.role) == "string" and sp.role:lower() or nil
        if r == "tank" then return "tank" end
        if r and r:find("heal", 1, true) then return "heal" end
        if r then return "dd" end
    end
    local g = UnitGroupRolesAssigned and S(UnitGroupRolesAssigned("player"))
    if g == "TANK" then return "tank" elseif g == "HEALER" then return "heal" end
    return "dd"
end

-- Gruppe merken (alle, die bei einem Boss-Kill dabei waren; max. 8)
function IN.RunTeam(r)
    r.team = r.team or {}
    local seen = {}
    for _, m in ipairs(r.team) do seen[m.n] = true end
    local units = { "player", "party1", "party2", "party3", "party4" }
    for _, u in ipairs(units) do
        if UnitExists == nil or S(UnitExists(u)) then
            local nm = S(UnitName(u))
            if type(nm) == "string" and nm ~= "" and nm ~= UNKNOWNOBJECT and not seen[nm] and #r.team < 8 then
                local _, cls = UnitClass(u)
                local role = UnitGroupRolesAssigned and S(UnitGroupRolesAssigned(u))
                r.team[#r.team + 1] = { n = nm, c = S(cls), r = (u == "player") and IN.MyRole() or (role == "TANK" and "tank" or role == "HEALER" and "heal" or role == "DAMAGER" and "dd" or nil), me = (u == "player") or nil }
                seen[nm] = true
            end
        end
    end
end

function IN.RunKill(b)
    local t = IN.db()
    local r = t.run
    if not r or r.left or not b or b.d.zone ~= r.zone then return end
    r.kills = r.kills or {}
    local old = r.kills[b.k]
    if old then
        if (old.at or 0) >= (r.entered or 0) then return end   -- derselbe Kill (UNIT_HEALTH feuert oft)
        -- schon vor dem letzten Betreten gelegt: neue Instanz
        local entered = r.entered            -- echtes Betreten (sonst gaebe es keinen alten Kill davor)
        r.left = r.left or time()
        IN.RunFinish()
        t.run = { zone = b.d.zone, start = entered, entered = entered, out = 0, kills = {}, mlast = IN.MoneyNow(), loot = {} }
        r = t.run
    end
    local now = time()
    r.kills[b.k] = { e = now - r.start - (r.out or 0), at = now }
    r.role = IN.MyRole()
    pcall(IN.RunTeam, r)
end

function IN.RunFinish()
    local t = IN.db()
    local r = t.run
    t.run = nil
    if not r or r.late then return nil end
    local per = {}
    for k, e in pairs(r.kills or {}) do
        local b = byKey[k]
        local el = type(e) == "table" and e.e
        if b and type(el) == "number" then
            local p = per[b.d.key] or { d = b.d, n = 0, last = 0 }
            p.n = p.n + 1
            if el > p.last then p.last = el end
            per[b.d.key] = p
        end
    end
    local segs = {}
    for _, p in pairs(per) do segs[#segs + 1] = p end
    table.sort(segs, function(a, b) return a.last < b.last end)
    local from, saved = 0, {}
    local lootFrom = -1
    for k, p in ipairs(segs) do
        local dur = p.last - from
        from = p.last
        -- Beute: bis 60 s nach dem letzten Boss dieses Fluegels, beim letzten Fluegel alles danach
        local lootTo = (k < #segs) and (p.last + 60) or math.huge
        local gm, gv, gb, items
        if r.loot then gm, gv, gb, items = SumLoot(r.loot, lootFrom, lootTo) end   -- Lauf von vor 2.82.6: kein Gold
        lootFrom = lootTo
        if dur >= 60 then
            local l = t.times[p.d.key] or {}
            t.times[p.d.key] = l
            table.insert(l, 1, { s = dur, t = r.start, n = p.n, of = #p.d.bosses, role = r.role, team = r.team,
                gm = gm, gv = gv, gb = gb, items = items })
            while #l > IN.RUN_MAX do table.remove(l) end
            saved[#saved + 1] = p.d.key
        end
    end
    if #saved > 0 then IN.Changed() end
    return saved
end

-- alter Lauf (draussen > 15 Min. oder > 6 Std. alt) -> abschliessen
function IN.RunCheck()
    local r = IN.db().run
    if not r then return end
    local now = time()
    if (r.left and now - r.left > IN.RUN_GAP) or now - (r.start or now) > 6 * 3600 then IN.RunFinish() end
end

-- laufende Zeit im aktuellen Lauf (nil, wenn keiner laeuft)
function IN.RunNow(here)
    local r = IN.db().run
    if not r or r.left or r.late or (here and r.zone ~= here) then return nil end
    return time() - r.start - (r.out or 0)
end

-- Kennzahlen je Dungeon: avg (letzte 10), full (Ø nur komplette), best, n, list
-- Kennzahlen je Dungeon, wahlweise nur eine Rolle: avg (letzte 10), full (Ø nur komplette), best (+ bestE = der Lauf), n, list
-- role = "tank"/"dd"/"heal" filtert; role = "?" = alte Laeufe ohne Rolle; nil = alle
function IN.Times(key, role)
    local all = IN.db().times[key]
    if not all or #all == 0 then return nil end
    local l = {}
    for _, e in ipairs(all) do
        if role == nil or (role == "?" and not e.role) or e.role == role then l[#l + 1] = e end
    end
    if #l == 0 then return nil end
    local sum, cnt, fs, fc, bestE, anyE = 0, 0, 0, 0, nil, nil
    for i, e in ipairs(l) do
        if i <= IN.RUN_AVG then sum, cnt = sum + e.s, cnt + 1 end
        if e.of and e.n >= e.of then
            if fc < IN.RUN_AVG then fs, fc = fs + e.s, fc + 1 end
            if not bestE or e.s < bestE.s then bestE = e end
        end
        if not anyE or e.s < anyE.s then anyE = e end
    end
    -- Gold: nur Laeufe mit Gold-Daten (ab 2.82.6), letzte 10
    local gN, gSum, gVend, gMon, gSec, gBestE = 0, 0, 0, 0, 0, nil
    local drops = {}
    for _, e in ipairs(l) do
        if e.gm and gN < IN.RUN_AVG then
            gN = gN + 1
            local tot = e.gm + (e.gb or 0)
            gSum, gVend, gMon, gSec = gSum + tot, gVend + e.gm + (e.gv or 0), gMon + e.gm, gSec + e.s
            if not gBestE or tot > gBestE.gm + (gBestE.gb or 0) then gBestE = e end
            for _, it in ipairs(e.items or {}) do
                local d = drops[it.id]
                if not d then d = { l = it.l, n = 0, v = 0, runs = 0 }; drops[it.id] = d end
                d.n, d.v, d.runs = d.n + it.n, d.v + (it.b or 0) * it.n, d.runs + 1
            end
        end
    end
    local top = {}
    for _, d in pairs(drops) do top[#top + 1] = d end
    table.sort(top, function(a, b) return a.v > b.v end)
    local gold = gN > 0 and { n = gN, avg = gSum / gN, avgVendor = gVend / gN, avgMoney = gMon / gN,
        perHour = gSec > 0 and gSum / gSec * 3600 or nil, bestE = gBestE, top = top } or nil
    return { avg = cnt > 0 and sum / cnt or nil, cnt = cnt, full = fc > 0 and fs / fc or nil, fullN = fc,
        best = bestE and bestE.s or nil, bestE = bestE, fastE = anyE, n = #l, list = l, gold = gold }
end

-- Rollen, fuer die es Laeufe gibt (Reihenfolge Tank, DD, Heiler, dann alte ohne Rolle)
function IN.TimeRoles(key)
    local all = IN.db().times[key]
    local has, out = {}, {}
    for _, e in ipairs(all or {}) do has[e.role or "?"] = true end
    for _, r in ipairs(IN.ROLE_ORDER) do if has[r] then out[#out + 1] = r end end
    if has["?"] then out[#out + 1] = "?" end
    return out
end

function IN.HomeRow()
    if not ns.db then return nil end
    local lvl = UnitLevel and S(UnitLevel("player"))
    if type(lvl) ~= "number" or lvl < 55 then return nil end
    local Hx = ns.T.HEX
    local s = IN.Summary()
    local r = { cat = "Reals", target = "inis" }
    local have = IN.Reals()
    local here = IN.HereZone()
    if have and have >= IN.CAP then
        r.prio, r.state = 60, "warn"
        r.title = "Reals am Cap (" .. have .. "/" .. IN.CAP .. ")"
        r.detail = "Bei Pix Xizzix (Beutebucht) ausgeben, sonst verfallen die Reals der Bosse heute."
        return r
    end
    if here then
        local open = {}
        for _, e in ipairs(s.list) do
            if e.d.zone == here then
                for _, b in ipairs(e.d.bosses) do if not IN.DoneAt(b) then open[#open + 1] = IN.Name(b) end end
            end
        end
        if #open > 0 then
            r.prio, r.state = 70, "info"
            r.title = "Hier noch " .. #open .. (#open == 1 and " Boss" or " Bosse") .. " mit Reals offen"
            r.detail = table.concat(open, "  ·  ", 1, math.min(6, #open)) .. (#open > 6 and (Hx.dim .. "  …|r") or "")
            local run = IN.RunNow(here)
            if run then
                local avg
                for _, e in ipairs(s.list) do
                    local tm = e.d.zone == here and (IN.Times(e.d.key, IN.MyRole()) or IN.Times(e.d.key))
                    if tm and tm.avg then avg = tm.avg; break end
                end
                r.detail = r.detail .. Hx.dim .. "  ·  Lauf " .. IN.Clock(run) .. (avg and (" (Ø " .. IN.Clock(avg) .. ")") or "") .. "|r"
            end
            return r
        end
    end
    if s.open <= 0 then
        r.prio, r.state = 10, "ok"
        r.title = "Alle Bosse heute gelegt"
        r.detail = s.got .. " Reals · neu in " .. IN.Dur(ns.Tracker and ns.Tracker.UntilDaily() or 0)
        return r
    end
    table.sort(s.list, function(a, b) return a.open > b.open end)
    local t = {}
    for i = 1, math.min(3, #s.list) do
        local e = s.list[i]
        if e.open > 0 then t[#t + 1] = e.d.name .. Hx.dim .. " " .. e.open .. "|r" end
    end
    r.prio, r.state = 22, "info"
    r.title = "Reals heute: " .. s.got .. " von " .. s.total .. (have and (Hx.dim .. "  ·  Bestand " .. have .. "/" .. IN.CAP .. "|r") or "")
    r.detail = "Am meisten offen: " .. table.concat(t, "  ·  ")
    return r
end

---------------------------------------------------------------------------
-- Ansicht: Karten je Dungeon (Spalten nach Fensterbreite), Mausrad scrollt
---------------------------------------------------------------------------
local UI = {}
IN.UI = UI
-- 2.82.3 (Spielerwunsch "uebersichtlicher"): Kennzahl-Kacheln oben, Fortschrittsbalken je Dungeon,
-- feste Spalten in den Boss-Zeilen, Zebra-Streifen, fertige Dungeons klein ans Ende.
local CARD_W, GAP, HEAD_H, ROW_H, N_W = 268, 10, 52, 17, 34
-- 2.82.4 (Spielerwunsch): jede Instanz eine breite Zeile, links die Instanz, rechts ihre Bosse
local LEFT_W, LEFT_H, BOSS_COL_MIN = 250, 80, 250
local HERO_H = 62
local TOP = -38 - HERO_H - 12             -- erste Kartenzeile

local function FS(p, font, col)
    local f = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if col then f:SetTextColor(col[1], col[2], col[3]) end
    return f
end

-- duenner Balken: bg + fill; SetFrac(0..1), Breite kommt von aussen (bar.w)
local function Bar(p, h)
    local T = ns.T
    local b = { }
    b.bg = p:CreateTexture(nil, "ARTWORK")
    b.bg:SetTexture(T.WHITE)
    b.bg:SetVertexColor(1, 1, 1, 0.07)
    b.bg:SetHeight(h or 3)
    b.fill = p:CreateTexture(nil, "ARTWORK", nil, 1)
    b.fill:SetTexture(T.WHITE)
    b.fill:SetHeight(h or 3)
    b.fill:SetPoint("TOPLEFT", b.bg, "TOPLEFT")
    b.frac, b.w = 0, 100
    function b:Place(w) self.w = math.max(1, w or self.w); self.bg:SetWidth(self.w); self:Paint() end
    function b:Set(frac, col) self.frac = math.max(0, math.min(1, frac or 0)); if col then self.fill:SetVertexColor(col[1], col[2], col[3], 0.95) end; self:Paint() end
    function b:Paint()
        local w = math.floor(self.w * self.frac + 0.5)
        if w < 1 then self.fill:Hide() else self.fill:Show(); self.fill:SetWidth(w) end
    end
    function b:Show(on) if on == false then self.bg:Hide(); self.fill:Hide() else self.bg:Show(); self:Paint() end end
    return b
end
UI.Bar = Bar

local TILES = {
    { k = "reals", cap = "Reals heute", tip = "Wie viele Reals du heute schon geholt hast, von allen, die die Bosse in der Liste zusammen geben." },
    { k = "bosses", cap = "Bosse heute", tip = "Gelegte Bosse von allen Bossen in der Liste. Gilt je Charakter." },
    { k = "have", cap = "Bestand", tip = "Deine Reals im Moment. Am Cap (165) gehen neue Reals verloren: vorher bei Pix Xizzix (Beutebucht) ausgeben." },
    { k = "reset", cap = "Neuer Tag in", tip = "Täglicher Server-Reset: danach geben alle Bosse wieder Reals." },
}

function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local T = ns.T
    local C = T.C
    local hero = T.Card(p)
    hero:SetPoint("TOPLEFT", 16, -38)
    hero:SetSize(828, HERO_H)
    self.hero = hero
    self.tiles = {}
    for i, d in ipairs(TILES) do
        local t = CreateFrame("Frame", nil, hero)
        t:SetSize(150, 44)
        t.cap = FS(t, "GameFontNormalSmall", C.dim)
        t.cap:SetPoint("TOPLEFT", 0, 0)
        t.cap:SetText(T.Upper(d.cap))
        t.val = FS(t, "GameFontHighlightLarge")
        t.val:SetPoint("TOPLEFT", 0, -14)
        t.bar = Bar(t, 3)
        t.bar.bg:SetPoint("TOPLEFT", 0, -38)
        if t.EnableMouse then t:EnableMouse(true) end
        T.Tip(t, d.cap, d.tip)
        self.tiles[d.k] = t
        self.tiles[i] = t
    end
    self.hide = T.Chip(hero, "Erledigte ausblenden")
    self.hide:SetPoint("RIGHT", -12, 0)
    self.hide:SetScript("OnClick", function(b) IN.db().hide = b:GetChecked() and true or nil; self.scroll = 0; self:Refresh() end)
    T.Tip(self.hide, "Erledigte ausblenden", "Zeigt nur Bosse, die heute noch Reals geben. Fertige Dungeons stehen sowieso klein am Ende.")

    local body = CreateFrame("Frame", nil, p)
    body:SetAllPoints(p)
    self.body = body
    if p.SetClipsChildren then pcall(p.SetClipsChildren, p, true) end
    self.cards = {}
    self.scroll = 0
    if p.EnableMouseWheel then p:EnableMouseWheel(true) end
    p:SetScript("OnMouseWheel", function(_, delta)
        self.scroll = math.max(0, math.min(self.maxScroll or 0, (self.scroll or 0) - delta * 48))
        self:Place()
    end)
    self.more = FS(p, "GameFontDisableSmall")
    self.more:SetPoint("BOTTOMRIGHT", -18, 8)
    self.src = FS(p, "GameFontDisableSmall")
    self.src:SetPoint("BOTTOMLEFT", 18, 8)
    self.src:SetText("Klick = abhaken · Rechtsklick = Reals setzen · Maus auf Kartenkopf = Laufzeiten · Gelb = zum Beschwören nötig")
    self.ticker = 0
    p:SetScript("OnUpdate", function(_, el)
        self.ticker = self.ticker + el
        if self.ticker > 30 then self.ticker = 0; self:Refresh() end
    end)
    self:LayoutHero(828)
end

function UI:LayoutHero(W)
    local chipW = 170
    local area = W - 28 - chipW
    local tw = math.floor((area - 3 * 18) / 4)
    for i = 1, #TILES do
        local t = self.tiles[i]
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", self.hero, "TOPLEFT", 14 + (i - 1) * (tw + 18), -10)
        t:SetWidth(tw)
        t.bar:Place(tw)
    end
end

function UI:Card(i)
    local c = self.cards[i]
    if c then return c end
    local T = ns.T
    local C = T.C
    c = T.Card(self.body)
    c:SetSize(CARD_W, 100)
    c.stripe = c:CreateTexture(nil, "ARTWORK")
    c.stripe:SetTexture(T.WHITE)
    c.stripe:SetPoint("TOPLEFT")
    c.stripe:SetPoint("BOTTOMLEFT")
    c.stripe:SetWidth(3)
    -- Spalte 1: die Instanz
    c.name = FS(c, "GameFontNormal", C.text)
    c.name:SetPoint("TOPLEFT", 12, -9)
    c.name:SetWidth(LEFT_W - 70)
    c.name:SetJustifyH("LEFT")
    c.name:SetWordWrap(false)
    c.cnt = FS(c, "GameFontHighlightSmall")
    c.cnt:SetPoint("TOPRIGHT", c, "TOPLEFT", LEFT_W - 10, -10)
    c.cnt:SetJustifyH("RIGHT")
    c.bar = Bar(c, 3)
    c.bar.bg:SetPoint("TOPLEFT", 12, -27)
    c.sub = FS(c, "GameFontDisableSmall")
    c.sub:SetPoint("TOPLEFT", 12, -35)
    c.sub:SetWidth(LEFT_W - 22)
    c.sub:SetJustifyH("LEFT")
    c.sub:SetWordWrap(false)
    c.avg = FS(c, "GameFontDisableSmall")
    c.avg:SetPoint("TOPLEFT", 12, -50)
    c.avg:SetJustifyH("LEFT")
    c.gold = FS(c, "GameFontDisableSmall")
    c.gold:SetPoint("TOPLEFT", 12, -64)
    c.gold:SetJustifyH("LEFT")
    -- Trennlinie zwischen den Spalten
    c.sep = c:CreateTexture(nil, "ARTWORK")
    c.sep:SetTexture(T.WHITE)
    c.sep:SetVertexColor(1, 1, 1, 0.06)
    c.sep:SetWidth(1)
    c.sep:SetPoint("TOPLEFT", LEFT_W, -8)
    c.sep:SetPoint("BOTTOMLEFT", LEFT_W, 8)
    -- Spalte 2 bei fertigen Instanzen: eine Zeile Text
    c.done = FS(c, "GameFontDisableSmall")
    c.done:SetPoint("TOPLEFT", LEFT_W + 14, -12)
    c.done:SetJustifyH("LEFT")
    c.head = CreateFrame("Frame", nil, c)
    c.head:SetPoint("TOPLEFT", 0, 0)
    c.head:SetPoint("BOTTOMLEFT", 0, 0)
    c.head:SetWidth(LEFT_W)
    if c.head.EnableMouse then c.head:EnableMouse(true) end
    c.head:SetScript("OnEnter", function(h) UI:HeadTip(h, c.e) end)
    c.head:SetScript("OnLeave", function() GameTooltip_Hide() end)
    c.rows = {}
    self.cards[i] = c
    return c
end

local function ClassHex(cls)
    local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
    if c and c.colorStr then return "|c" .. c.colorStr end
    if c and c.r then return string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) end
    return "|cffededf2"
end
UI.ClassHex = ClassHex

-- Team eines Laufs: "Name (Rolle), …" in Klassenfarben
function UI.TeamText(e)
    if not e or not e.team or #e.team == 0 then return nil end
    local t = {}
    for _, m in ipairs(e.team) do
        t[#t + 1] = ClassHex(m.c) .. m.n .. "|r" .. (m.r and ("|cff8f949f " .. (IN.ROLES[m.r] or m.r) .. "|r") or "")
    end
    return table.concat(t, "|cff8f949f, |r")
end

function UI:HeadTip(owner, e)
    if not e then return end
    local C = ns.T.C
    local d = e.d
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(d.name, 1, 1, 1)
    GameTooltip:AddDoubleLine("Reals heute", e.open .. " offen · " .. (e.total - e.open) .. " geholt", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
    local roles = IN.TimeRoles(d.key)
    if #roles == 0 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Noch keine Laufzeit. CBAS misst vom Betreten bis zum letzten Boss (Zeit draußen zählt nicht), getrennt nach deiner Rolle.", C.dim[1], C.dim[2], C.dim[3], true)
    end
    for _, role in ipairs(roles) do
        local tm = IN.Times(d.key, role)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(role == "?" and "Ältere Läufe (ohne Rolle)" or ("Als " .. IN.ROLES[role]), C.accentHi[1], C.accentHi[2], C.accentHi[3])
        GameTooltip:AddDoubleLine("Ø Laufzeit", IN.Clock(tm.avg) .. "  (" .. tm.cnt .. (tm.cnt == 1 and " Lauf" or " Läufe") .. ")", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        if tm.full then GameTooltip:AddDoubleLine("Ø alle Bosse", IN.Clock(tm.full) .. "  (" .. tm.fullN .. ")", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1) end
        local be = tm.bestE or tm.fastE
        if be then
            GameTooltip:AddDoubleLine(tm.bestE and "Bestzeit (alle Bosse)" or "Schnellster Lauf", IN.Clock(be.s) .. "  ·  " .. date("%d.%m.", be.t)
                .. (tm.bestE and "" or ("  ·  " .. be.n .. "/" .. (be.of or "?") .. " Bosse")), C.dim[1], C.dim[2], C.dim[3], C.ok[1], C.ok[2], C.ok[3])
            local team = UI.TeamText(be)
            GameTooltip:AddLine("Team: " .. (team or "|cff8f949fnicht gespeichert (Lauf vor 2.82.5)|r"), 1, 1, 1, true)
        end
        if tm.gold and tm.gold.perHour then
            GameTooltip:AddDoubleLine("Gold pro Stunde", IN.Gold(tm.gold.perHour), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        end
    end
    local all = IN.Times(d.key)
    local g = all and all.gold
    if g then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Gold (letzte " .. g.n .. (g.n == 1 and " Lauf" or " Läufe") .. ", nur deine Beute)", C.accentHi[1], C.accentHi[2], C.accentHi[3])
        GameTooltip:AddDoubleLine("Ø pro Lauf", IN.Gold(g.avg), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        GameTooltip:AddDoubleLine("  davon Münzen", IN.Gold(g.avgMoney), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        GameTooltip:AddDoubleLine("  nur Händlerpreis", IN.Gold(g.avgVendor), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        if g.perHour then GameTooltip:AddDoubleLine("Ø pro Stunde", IN.Gold(g.perHour), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1) end
        if g.bestE then GameTooltip:AddDoubleLine("Bester Lauf", IN.Gold(g.bestE.gm + (g.bestE.gb or 0)) .. "  ·  " .. date("%d.%m.", g.bestE.t), C.dim[1], C.dim[2], C.dim[3], C.ok[1], C.ok[2], C.ok[3]) end
        for i = 1, math.min(4, #g.top) do
            local it = g.top[i]
            GameTooltip:AddDoubleLine("  " .. (it.l or "?") .. (it.n > 1 and (" x" .. it.n) or ""), IN.Gold(it.v), 1, 1, 1, 1, 1, 1)
        end
        GameTooltip:AddLine("Wert = höherer von Händler- und AH-Preis (minus 5 % Gebühr, nur handelbare Sachen).", C.dim[1], C.dim[2], C.dim[3], true)
    end
    if all then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Letzte Läufe", C.accentHi[1], C.accentHi[2], C.accentHi[3])
        for i = 1, math.min(6, #all.list) do
            local r = all.list[i]
            local full = r.of and r.n >= r.of
            GameTooltip:AddDoubleLine(date("%d.%m. %H:%M", r.t) .. (r.role and ("  " .. IN.ROLES[r.role]) or ""), IN.Clock(r.s) .. "  ·  " .. r.n .. "/" .. (r.of or "?") .. " Bosse" .. (r.gm and ("  ·  " .. IN.Gold(r.gm + (r.gb or 0))) or ""),
                C.dim[1], C.dim[2], C.dim[3], full and C.ok[1] or 1, full and C.ok[2] or 1, full and C.ok[3] or 1)
        end
    end
    local run = IN.RunNow(d.zone)
    if run and IN.HereZone() == d.zone then
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Jetzt (" .. IN.ROLES[IN.MyRole()] .. ")", "läuft seit " .. IN.Clock(run), C.dim[1], C.dim[2], C.dim[3], C.accent[1], C.accent[2], C.accent[3])
    end
    GameTooltip:Show()
end

function UI:Row(c, j)
    local r = c.rows[j]
    if r then return r end
    local T = ns.T
    r = CreateFrame("Button", nil, c)
    r:SetSize(CARD_W - 16, ROW_H)
    r:SetPoint("TOPLEFT", 8, -HEAD_H - (j - 1) * ROW_H)
    r.j = j
    r.hl = r:CreateTexture(nil, "BACKGROUND")
    r.hl:SetTexture(T.WHITE)
    r.hl:SetAllPoints()
    r.hl:SetVertexColor(1, 1, 1, 0)
    -- Zebra-Streifen (jede zweite Zeile), damit man in langen Listen nicht verrutscht
    r.zebra = r:CreateTexture(nil, "BACKGROUND", nil, -1)
    r.zebra:SetTexture(T.WHITE)
    r.zebra:SetAllPoints()
    r.zebra:SetVertexColor(1, 1, 1, (j % 2 == 0) and 0.025 or 0)
    r.ic = r:CreateTexture(nil, "ARTWORK")
    r.ic:SetSize(12, 12)
    r.ic:SetPoint("LEFT", 3, 0)
    r.name = FS(r, "GameFontHighlightSmall")
    r.name:SetPoint("LEFT", 19, 0)
    r.name:SetWidth(CARD_W - 70)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    -- Reals: feste Spalte rechts
    r.n = FS(r, "GameFontHighlightSmall")
    r.n:SetPoint("RIGHT", -4, 0)
    r.n:SetWidth(N_W)
    r.n:SetJustifyH("RIGHT")
    -- Beschwoer-Hinweis: eigene Spalte links neben den Reals (nicht mehr an den Namen gehaengt)
    r.need = FS(r, "GameFontNormalSmall")
    r.need:SetPoint("RIGHT", -4 - N_W - 6, 0)
    r.need:SetJustifyH("RIGHT")
    r.need:SetTextColor(ns.T.C.warn[1], ns.T.C.warn[2], ns.T.C.warn[3])
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(s, btn)
        if not s.b then return end
        if btn == "LeftButton" and IsShiftKeyDown and IsShiftKeyDown() and IN.PendingFor(s.b.d.zone) then IN.Assign(s.b.k)
        elseif btn == "RightButton" then IN.CycleValue(s.b.k) else IN.Toggle(s.b.k) end
        if s:IsMouseOver() and s:GetScript("OnEnter") then s:GetScript("OnEnter")(s) end
    end)
    r:SetScript("OnEnter", function(s)
        s.hl:SetVertexColor(1, 1, 1, 0.05)
        local b = s.b
        if not b then return end
        local C = ns.T.C
        GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
        GameTooltip:SetText(IN.Name(b), 1, 1, 1)
        if IN.Name(b) ~= b.en then GameTooltip:AddLine(b.en, C.dim[1], C.dim[2], C.dim[3]) end
        if b.how then GameTooltip:AddLine("Zum Beschwören: " .. b.how, C.warn[1], C.warn[2], C.warn[3], true) end
        local pend = IN.PendingFor(b.d.zone)
        if pend then GameTooltip:AddLine("Shift+Klick: Real von " .. (pend.name and ("„" .. pend.name .. "“") or "unbekanntem Boss") .. " diesem Boss zuordnen", C.accent[1], C.accent[2], C.accent[3], true) end
        local v, how = IN.Value(b)
        local o = IN.db().reals[b.k]
        local src = how == "gelernt" and ("selbst gesehen am " .. date("%d.%m.", o.t)) or (how == "hand" and "von dir gesetzt") or "laut Liste (Method.gg)"
        GameTooltip:AddDoubleLine("Reals", (v and tostring(v) or "unbestätigt") .. " · " .. src, C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
        if how ~= "liste" and b.n ~= v then GameTooltip:AddDoubleLine("Liste sagt", b.n and tostring(b.n) or "?", C.dim[1], C.dim[2], C.dim[3], C.dim[1], C.dim[2], C.dim[3]) end
        GameTooltip:AddLine("Rechtsklick: Reals von Hand setzen (0, 1, 2, 3, zurück zur Liste)", C.dim[1], C.dim[2], C.dim[3], true)
        local t, how = IN.DoneAt(b)
        if t then
            GameTooltip:AddDoubleLine("Heute", "gelegt um " .. date("%H:%M", t) .. (how == "hand" and " (von Hand)" or ""), C.dim[1], C.dim[2], C.dim[3], C.ok[1], C.ok[2], C.ok[3])
            GameTooltip:AddLine("Klick: Haken zurücknehmen", C.dim[1], C.dim[2], C.dim[3])
        else
            GameTooltip:AddDoubleLine("Heute", "offen", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
            GameTooltip:AddLine("Klick: von Hand abhaken (falls CBAS den Kill nicht gesehen hat)", C.dim[1], C.dim[2], C.dim[3], true)
        end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function(s) s.hl:SetVertexColor(1, 1, 1, 0); GameTooltip_Hide() end)
    c.rows[j] = r
    return r
end

function UI:Layout(w, h)
    if not self.panel then return end
    self.W = math.max(828, (w or 860) - 32)
    self.H = h or 545
    self.hero:SetWidth(self.W)
    self:LayoutHero(self.W)
    self:Refresh()
end

-- Spaltenbreiten in einer Zeile (Name bekommt, was uebrig bleibt)
local function FitRow(r, rw)
    r:SetWidth(rw)
    local nw = (r.need:IsShown() and (r.need:GetText() or "") ~= "") and (r.need:GetStringWidth() + 8) or 0
    r.name:SetWidth(math.max(40, rw - 19 - N_W - 10 - nw))
end

-- Instanzen untereinander, volle Breite; rechts die Bosse in 1..n Unterspalten (von oben nach unten)
function UI:Place()
    if not self.order then return end
    local W = self.W or 828
    local viewH = (self.H or 545) + TOP - 26
    local rightW = W - LEFT_W - 16
    local bc = math.max(1, math.floor(rightW / BOSS_COL_MIN))
    local colW = math.floor(rightW / bc)
    local y0 = 0
    for _, c in ipairs(self.order) do
        c:SetWidth(W)
        c.bar:Place(LEFT_W - 22)
        local n = c.nrows or 0
        local per = n > 0 and math.ceil(n / math.min(bc, n)) or 0
        for k = 1, n do
            local r = c.rows[k]
            local col, row = math.floor((k - 1) / per), (k - 1) % per
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", c, "TOPLEFT", LEFT_W + 8 + col * colW, -8 - row * ROW_H)
            FitRow(r, colW - 8)
            r.zebra:SetVertexColor(1, 1, 1, (row % 2 == 1) and 0.03 or 0)
        end
        c.h = n > 0 and math.max(LEFT_H, 16 + per * ROW_H) or ((c.gold:GetText() or "") ~= "" and 58 or 50)
        c:SetHeight(c.h)
        c:ClearAllPoints()
        local y = TOP - y0 + (self.scroll or 0)
        c:SetPoint("TOPLEFT", self.panel, "TOPLEFT", 16, y)
        c:SetShown((y <= TOP + 1) and (y - c.h >= TOP - viewH - 1))
        y0 = y0 + c.h + GAP
    end
    self.maxScroll = math.max(0, y0 - GAP - viewH)
    if (self.scroll or 0) > self.maxScroll then self.scroll = self.maxScroll end
    self.more:SetText(self.maxScroll > 0 and ("Mausrad: mehr Dungeons (" .. math.floor((self.scroll or 0) / math.max(1, self.maxScroll) * 100 + 0.5) .. " %)") or "")
end

function UI:Refresh()
    if not self.panel then return end
    local T = ns.T
    local C, Hx = T.C, T.HEX
    local db = IN.db()
    local hide = db.hide and true or false
    self.hide:SetChecked(hide)
    local s = IN.Summary()
    local have = IN.Reals()
    local untilReset = ns.Tracker and ns.Tracker.UntilDaily() or 0
    -- Kacheln
    local tl = self.tiles
    tl.reals.val:SetText(Hx.ok .. s.got .. "|r" .. Hx.dim .. " / " .. s.total .. "|r")
    tl.reals.bar:Set(s.total > 0 and s.got / s.total or 0, C.ok)
    tl.bosses.val:SetText(s.done .. Hx.dim .. " / " .. s.bosses .. "|r")
    tl.bosses.bar:Set(s.bosses > 0 and s.done / s.bosses or 0, C.accent)
    if have then
        local cap = have >= IN.CAP
        tl.have.val:SetText((cap and Hx.warn or Hx.text) .. have .. "|r" .. Hx.dim .. " / " .. IN.CAP .. "|r")
        tl.have.bar:Set(have / IN.CAP, cap and C.warn or C.dim)
        tl.have.bar:Show(true)
    else
        tl.have.val:SetText(Hx.dim .. "?|r")
        tl.have.bar:Show(false)
    end
    tl.reset.val:SetText(IN.Dur(untilReset))
    tl.reset.bar:Show(false)

    local here = IN.HereZone()
    -- Reihenfolge: hier drin zuerst, dann nach offenen Reals (die meisten zuerst), fertige ans Ende
    local list = s.list
    for _, e in ipairs(list) do
        e.here = (here and e.d.zone == here) and 1 or 0
        e.fin = (e.open == 0 and e.unk == 0) and 1 or 0
    end
    table.sort(list, function(a, b)
        if a.here ~= b.here then return a.here > b.here end
        if a.fin ~= b.fin then return a.fin < b.fin end
        if a.open ~= b.open then return a.open > b.open end
        if a.total ~= b.total then return a.total > b.total end
        return a.d.name < b.d.name
    end)
    self.order = {}
    local c = IN.Char()
    for i, e in ipairs(list) do
        local card = self:Card(i)
        local fin = e.fin == 1
        card.e = e
        card.name:SetText((e.here == 1 and (Hx.accent .. "› |r") or "") .. (fin and Hx.dim or "") .. e.d.name .. (fin and "|r" or ""))
        card.cnt:SetText((fin and Hx.ok or Hx.text) .. e.done .. "/" .. e.n .. "|r" .. Hx.dim .. " Bosse|r")
        card.done:SetText(fin and (Hx.ok .. "heute alles gelegt|r") or "")
        card.bar:Set(e.n > 0 and e.done / e.n or 0, fin and C.ok or (e.here == 1 and C.accent or C.warn))
        if fin then
            card.sub:SetText(Hx.ok .. e.total .. " Reals geholt|r")
        else
            card.sub:SetText(Hx.text .. e.open .. "|r" .. Hx.dim .. " Reals offen" .. (e.total - e.open > 0 and (" · " .. (e.total - e.open) .. " geholt") or "") .. (e.unk > 0 and (" · " .. e.unk .. " ?") or "") .. "|r")
        end
        local run = e.here == 1 and IN.RunNow(e.d.zone)
        local parts = {}
        for _, role in ipairs(IN.TimeRoles(e.d.key)) do
            local tm = IN.Times(e.d.key, role)
            if tm and tm.avg and role ~= "?" then parts[#parts + 1] = Hx.dim .. IN.ROLES[role] .. " Ø |r" .. IN.Dur(tm.avg) end
        end
        if #parts == 0 then
            local tm = IN.Times(e.d.key)
            if tm and tm.avg then parts[1] = Hx.dim .. "Ø |r" .. IN.Dur(tm.avg) end
        end
        card.avg:SetText(run and (Hx.accent .. "läuft " .. IN.Clock(run) .. "|r" .. Hx.dim .. " (" .. IN.ROLES[IN.MyRole()] .. ")|r")
            or (#parts > 0 and table.concat(parts, Hx.dim .. "  ·  |r") or (Hx.dim .. "noch keine Laufzeit|r")))
        card.avg:ClearAllPoints()
        if fin then card.avg:SetPoint("TOPLEFT", LEFT_W + 14, -28) else card.avg:SetPoint("TOPLEFT", 12, -50) end
        local ga = IN.Times(e.d.key)
        ga = ga and ga.gold
        card.gold:SetText(ga and (Hx.dim .. "Gold Ø |r" .. IN.Gold(ga.avg) .. Hx.dim .. " pro Lauf" .. (ga.perHour and ("  ·  |r" .. IN.Gold(ga.perHour) .. Hx.dim .. "/Std.") or "") .. "|r") or "")
        card.gold:ClearAllPoints()
        if fin then card.gold:SetPoint("TOPLEFT", LEFT_W + 14, -42) else card.gold:SetPoint("TOPLEFT", 12, -64) end
        local sc = e.here == 1 and C.accent or (fin and C.ok or (e.done > 0 and C.warn or C.dim))
        card.stripe:SetVertexColor(sc[1], sc[2], sc[3], 0.9)
        T.Box(card, fin and { 1, 1, 1, 0.02 } or C.card, e.here == 1 and C.accent or C.line)
        local j = 0
        if not fin then                    -- fertige Dungeons: nur der Kopf
            -- Fluegel mit sichtbaren Bossen (fuer Ueberschriften wie "Lebendig" / "Untot")
            local wingVis, curWing = {}, nil
            for _, b in ipairs(e.d.bosses) do
                curWing = b.wing or curWing
                if curWing and not (hide and IN.DoneAt(b, c)) then wingVis[curWing] = true end
            end
            curWing = nil
            local pend = IN.PendingFor(e.d.zone)
            if pend then
                j = j + 1
                local h = self:Row(card, j)
                h.b = nil
                h.ic:SetVertexColor(1, 1, 1, 0)
                h.name:SetText(Hx.warn .. "Real von " .. (pend.name and ("„" .. pend.name .. "“") or "unbekannt") .. ": Shift+Klick auf den Boss|r")
                h.need:SetText("")
                h.n:SetText("")
                h:Show()
            end
            for _, b in ipairs(e.d.bosses) do
                local done = IN.DoneAt(b, c)
                if b.wing then
                    curWing = b.wing
                    if wingVis[curWing] then
                        j = j + 1
                        local h = self:Row(card, j)
                        h.b = nil
                        h.ic:SetVertexColor(1, 1, 1, 0)
                        h.name:SetText(Hx.accent .. T.Upper(b.wing) .. "|r")
                        h.need:SetText("")
                        h.n:SetText("")
                        h:Show()
                    end
                end
                if not (hide and done) then
                    j = j + 1
                    local r = self:Row(card, j)
                    r.b = b
                    if done then
                        r.ic:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
                        r.ic:SetVertexColor(1, 1, 1, 1)
                        r.name:SetText(Hx.dim .. IN.Name(b) .. "|r")
                        r.need:SetText("")
                    else
                        r.ic:SetTexture(T.WHITE)
                        r.ic:SetVertexColor(1, 1, 1, 0.18)
                        r.name:SetText(IN.Name(b))
                        r.need:SetText(b.need or "")
                    end
                    r.ic:SetSize(done and 12 or 6, done and 12 or 6)
                    local bn, how = IN.Value(b)
                    r.n:SetText(bn and ((done and Hx.dim or (bn == 0 and Hx.dim) or (bn > 1 and Hx.accent or Hx.text)) .. (bn == 0 and "keine" or ("x" .. bn)) .. ((how == "gelernt" or how == "hand") and "*" or "") .. "|r") or (Hx.dim .. "?|r"))
                    r:Show()
                end
            end
        end
        for k = j + 1, #card.rows do card.rows[k]:Hide(); card.rows[k].b = nil end
        card.nrows = j
        card:Show()
        self.order[#self.order + 1] = card
    end
    for k = #list + 1, #self.cards do self.cards[k]:Hide() end
    self:Place()
end

ns.Suite:RegisterModule({
    id = "inis",
    name = "Lorenhall Reals",
    parent = "home",
    desc = "Welche Dungeon-Bosse hast du heute schon gelegt? Jeder gibt einmal am Tag Lorenhall-Reals.",
    create = function(p) UI:Create(p) end,
    onShow = function() UI.scroll = 0; UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})

---------------------------------------------------------------------------
-- Ereignisse (Kill-Erkennung nur in Instanzen)
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "ENCOUNTER_END", "BOSS_KILL", "CURRENCY_DISPLAY_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "LOOT_OPENED", "LOOT_READY",
    "PLAYER_MONEY", "CHAT_MSG_LOOT", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "MERCHANT_SHOW", "MERCHANT_CLOSED", "MAIL_SHOW", "MAIL_CLOSED", "TRADE_SHOW", "TRADE_CLOSED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
if ev.RegisterUnitEvent then pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "target") end
ns.TimeFrame(ev, "Inis")
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4, a5) if ns.Off(event) then return end
    if event == "ENCOUNTER_END" then
        -- encounterID, name, difficulty, groupSize, success
        if S(a5) == 1 or S(a5) == true then IN.OnEncounter(a1, a2, true) end
    elseif event == "BOSS_KILL" then
        IN.OnEncounter(a1, a2, true)
    elseif event == "UNIT_HEALTH" then
        if S(a1) ~= "target" or ns.Busy() or not IN.HereZone() then return end   -- Raid: aus (feuert dauernd)
        IN.See("target")
        IN.OnTargetDead()
    elseif event == "PLAYER_TARGET_CHANGED" then
        if IN.HereZone() then IN.See("target") end
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        if IN.HereZone() then IN.See("mouseover") end
    elseif event == "CURRENCY_DISPLAY_UPDATE" then
        if IN.UI.panel and IN.UI.panel:IsVisible() then IN.UI:Refresh() end
    elseif event == "LOOT_OPENED" or event == "LOOT_READY" then
        if IN.HereZone() then pcall(IN.OnLoot) end
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- a1 = Erst-Login, a2 = /reload
        local here = IN.HereZone()
        if here then IN.RunEnter(here, S(a1) == true or S(a2) == true) else IN.RunLeave(); IN.RunCheck() end
    elseif event == "PLAYER_MONEY" then
        if IN.db().run then IN.OnMoney() end
    elseif event == "CHAT_MSG_LOOT" then
        if IN.db().run then IN.OnLootMsg(a1) end
    elseif event == "MERCHANT_SHOW" or event == "MAIL_SHOW" or event == "TRADE_SHOW" then
        IN.moneyBusy = true
    elseif event == "MERCHANT_CLOSED" or event == "MAIL_CLOSED" or event == "TRADE_CLOSED" then
        IN.moneyBusy = false
        local r = IN.db().run
        if r then r.mlast = IN.MoneyNow() end
    elseif event == "PLAYER_LOGOUT" then
        IN.RunLeave()
    elseif event == "PLAYER_LOGIN" then
        IN.Cleanup()
    end
end)

-- alte Chars (60 Tage) und alte Haken (2 Tage) aufraeumen
function IN.Cleanup()
    IN.RunCheck()
    local t = IN.db()
    local now = time()
    for k, c in pairs(t.chars) do
        if (c.seen or 0) < now - 60 * 86400 then t.chars[k] = nil
        else
            for bk, e in pairs(c.k or {}) do
                local tt = type(e) == "table" and e.t or e
                if type(tt) ~= "number" or tt < now - 2 * 86400 then c.k[bk] = nil end
            end
        end
    end
end
