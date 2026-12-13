-- CBAS - Jaeger: Logik fuer Anfaenger und Fortgeschrittene
-- Liest nur (nichts wird benutzt, gekauft oder gezaubert):
--   * Fernkampf-Werte: Treffer (Forever: ein gemeinsamer Wert), Krit, Fernkampf-Angriffskraft, Waffen-DPS
--   * Begleiter: da/tot, Zufriedenheit, Stufe, Familie
--   * Munition (Platz 0), Koecher/Munitionsbeutel in den Taschen, Fernkampfwaffe (Art, Mindeststufe)
--   * Aspekte (Buff-Namen), freie Talentpunkte, Lehrer-Besuch (TRAINER_SHOW), Haltbarkeit
-- Daraus: "Naechste Schritte" (Coach), "Bereit?", Ablauf im Kampf, Lage-Zeile.
-- Faehigkeiten-Stufen = Classic-Stufen (Forever kann leicht abweichen; "gelernt" kommt immer aus dem Spiel).
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Klassen
local S = ns.S
local HU = {}
ns.Hunter = HU

HU.HIT_CAP = 8      -- Treffer gegen Raid-Bosse in Forever (Icy Veins / conquestcapped, Nov. 2026)
HU.DEADZONE = "5–8 m"

function HU.db()
    local s = ns.db.settings
    s.hunter = s.hunter or {}
    local h = s.hunter
    if h.home == nil then h.home = true end
    h.trained = h.trained or {}
    return h
end

local function call(f, ...)
    if type(f) ~= "function" then return nil end
    local r = { pcall(f, ...) }
    if not r[1] then return nil end
    table.remove(r, 1)
    for i = 1, #r do r[i] = S(r[i]) end
    return r
end
local function one(f, ...) local r = call(f, ...); return r and r[1] end

function HU.IsHunter()
    if not UnitClass then return false end
    local _, file = UnitClass("player")
    return file == "HUNTER"
end

local function MyName()
    local n = one(UnitName, "player")
    return type(n) == "string" and n or "?"
end

---------------------------------------------------------------------------
-- Faehigkeiten (Rang 1). lvl = Classic-Lernstufe, cat = Gruppe, why = ein Satz fuer Anfaenger
---------------------------------------------------------------------------
HU.CATS = {
    { key = "dmg", name = "Schaden" },
    { key = "pet", name = "Begleiter" },
    { key = "ctl", name = "Kontrolle & Überleben" },
    { key = "asp", name = "Aspekte" },
}
HU.SPELLS = {
    { id = 75, lvl = 1, de = "Auto-Schuss", cat = "dmg", why = "Schießt von allein – läuft im Kampf immer. Nicht durch Laufen unterbrechen." },
    { id = 2973, lvl = 1, de = "Raptorstoß", cat = "dmg", why = "Nahkampf-Schlag. Nur wenn ein Gegner an dir klebt." },
    { id = 1978, lvl = 4, de = "Schlangenbiss", cat = "dmg", why = "Gift über Zeit – lohnt bei Gegnern, die länger leben." },
    { id = 1130, lvl = 6, de = "Mal des Jägers", cat = "dmg", why = "Vor dem Kampf aufs Ziel: mehr Fernkampf-Angriffskraft gegen dieses Ziel." },
    { id = 3044, lvl = 6, de = "Arkaner Schuss", cat = "dmg", why = "Sofort-Schuss, gut im Laufen und als Füller." },
    { id = 5116, lvl = 8, de = "Erschütternder Schuss", cat = "ctl", why = "Verlangsamt – zum Abstand gewinnen oder Flüchtende stoppen." },
    { id = 2974, lvl = 12, de = "Zurechtstutzen", cat = "ctl", why = "Verlangsamt im Nahkampf. Danach wegdrehen und schießen." },
    { id = 2643, lvl = 18, de = "Mehrfachschuss", cat = "dmg", why = "Trifft bis zu 3 Gegner. In Gruppen nicht auf Schaf/Falle schießen!" },
    { id = 781, lvl = 20, de = "Rückzug", cat = "ctl", why = "Senkt deine Bedrohung im Nahkampf." },
    { id = 1499, lvl = 20, de = "Eiskältefalle", cat = "ctl", why = "Friert einen Gegner ein – dein wichtigstes Werkzeug in Dungeons." },
    { id = 3045, lvl = 26, de = "Schnellfeuer", cat = "dmg", why = "+40 % Schusstempo für 15 s – bei Bossen und schweren Gegnern." },
    { id = 5384, lvl = 30, de = "Totstellen", cat = "ctl", why = "Alle Gegner vergessen dich. Rettet dich, wenn du zu viel Bedrohung hast." },
    { id = 13809, lvl = 28, de = "Frostfalle", cat = "ctl", why = "Verlangsamt alles in der Fläche." },
    { id = 13813, lvl = 34, de = "Sprengfalle", cat = "dmg", why = "Flächenschaden mit Falle." },
    { id = 3034, lvl = 36, de = "Vipernbiss", cat = "ctl", why = "Saugt Mana – gegen Heiler und Zauberer." },
    { id = 1510, lvl = 40, de = "Salve", cat = "dmg", why = "Flächenschaden (kanalisiert), viel Mana." },
    { id = 19801, lvl = 60, de = "Beruhigender Schuss", cat = "ctl", why = "Nimmt Bossen die Raserei – im Raid oft deine Aufgabe." },
    { id = 1515, lvl = 10, de = "Wildtier zähmen", cat = "pet", why = "Ab Stufe 10 über die Jäger-Quest beim Lehrer." },
    { id = 883, lvl = 10, de = "Tier rufen", cat = "pet", why = "Holt deinen Begleiter." },
    { id = 6991, lvl = 10, de = "Tier füttern", cat = "pet", why = "Hält den Begleiter glücklich (+25 % Schaden)." },
    { id = 982, lvl = 10, de = "Tier wiederbeleben", cat = "pet", why = "Holt den toten Begleiter zurück." },
    { id = 136, lvl = 12, de = "Tier heilen", cat = "pet", why = "Heilt den Begleiter über Zeit – hält ihn als Tank am Leben." },
    { id = 1513, lvl = 14, de = "Wildtier ängstigen", cat = "ctl", why = "Lässt ein Wildtier fliehen." },
    { id = 1462, lvl = 24, de = "Wildtierkunde", cat = "pet", why = "Zeigt Futter und Fähigkeiten eines Tiers – vor dem Zähmen nützlich." },
    { id = 13163, lvl = 4, de = "Aspekt des Affen", cat = "asp", why = "Mehr Ausweichen – nur im Nahkampf." },
    { id = 13165, lvl = 10, de = "Aspekt des Falken", cat = "asp", why = "Mehr Fernkampf-Angriffskraft – dein Standard im Kampf." },
    { id = 5118, lvl = 20, de = "Aspekt des Geparden", cat = "asp", why = "+30 % Laufgeschwindigkeit – nur zum Reisen (Treffer = betäubt)." },
    { id = 13159, lvl = 30, de = "Aspekt des Rudels", cat = "asp", why = "Laufgeschwindigkeit für die Gruppe – nicht im Kampf!" },
    { id = 20043, lvl = 46, de = "Aspekt der Wildnis", cat = "asp", why = "Naturwiderstand für die Gruppe (bestimmte Bosse)." },
}
-- Talent-Faehigkeiten (nur anzeigen, wenn gelernt)
HU.TALENT_SPELLS = {
    { id = 19434, de = "Gezielter Schuss", cat = "dmg", why = "Treffsicherheit: starker Schuss mit Zauberzeit." },
    { id = 19503, de = "Streuschuss", cat = "ctl", why = "Desorientiert kurz – Zeit für eine Falle." },
    { id = 19577, de = "Einschüchterung", cat = "pet", why = "Begleiter betäubt sein Ziel und zieht Bedrohung." },
    { id = 19574, de = "Zorn des Wildtiers", cat = "pet", why = "Begleiter macht 18 s viel mehr Schaden." },
    { id = 19506, de = "Aura des Volltreffers", cat = "dmg", why = "Angriffskraft für die Gruppe." },
    { id = 19306, de = "Gegenangriff", cat = "ctl", why = "Nach Parieren: Schlag, der festhält." },
    { id = 19263, de = "Abschreckung", cat = "ctl", why = "Kurz fast unberührbar im Nahkampf." },
    { id = 19386, de = "Stich des Flügeldrachen", cat = "ctl", why = "Schläfert ein – zweite Kontrolle neben der Falle." },
}

local nameCache = {}
function HU.SpellName(e)
    local n = nameCache[e.id]
    if n then return n end
    if C_Spell and C_Spell.GetSpellName then n = one(C_Spell.GetSpellName, e.id) end
    if type(n) ~= "string" and GetSpellInfo then n = one(GetSpellInfo, e.id) end
    if type(n) ~= "string" or n == "" then n = e.de end
    nameCache[e.id] = n
    return n
end

-- true / false / nil (nicht pruefbar)
function HU.Known(id)
    local f = IsPlayerSpell or IsSpellKnown
    if not f then return nil end
    local r = one(f, id)
    if r == true then return true end
    if IsSpellKnown and f ~= IsSpellKnown then
        if one(IsSpellKnown, id) == true then return true end
    end
    if r == nil then return nil end
    return false
end

---------------------------------------------------------------------------
-- Werte
---------------------------------------------------------------------------
local CR_HIT_MELEE, CR_HIT_RANGED = 6, 7
local last = {}
local function keep(k, v) if v ~= nil then last[k] = v; return v end return last[k] end

local function ItemInstant(link)
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local r = link and call(f, link)
    if not r then return nil end
    return { id = r[1], typ = r[2], sub = r[3], loc = r[4], icon = r[5], class = r[6], subclass = r[7] }
end
HU.ItemInstant = ItemInstant

-- Fernkampfwaffe: Art (bow/gun/xbow/thrown/wand) und benoetigte Munition (arrow/bullet)
local function WeaponKind(info)
    if not info then return nil end
    local sc, st = info.subclass, type(info.sub) == "string" and info.sub:lower() or ""
    if sc == 18 or st:find("armbr", 1, true) or st:find("crossbow", 1, true) then return "xbow", "arrow" end
    if sc == 2 or st:find("bogen", 1, true) or st:find("bögen", 1, true) or st:find("bow", 1, true) then return "bow", "arrow" end
    if sc == 3 or st:find("schusswaffe", 1, true) or st:find("gun", 1, true) or st:find("gewehr", 1, true) then return "gun", "bullet" end
    if sc == 16 or st:find("wurf", 1, true) or st:find("thrown", 1, true) then return "thrown", nil end
    if sc == 19 or st:find("zauberstab", 1, true) or st:find("wand", 1, true) then return "wand", nil end
    if info.loc == "INVTYPE_THROWN" then return "thrown", nil end
    return "other", nil
end
HU.KIND_DE = { bow = "Bogen", xbow = "Armbrust", gun = "Schusswaffe", thrown = "Wurfwaffe", wand = "Zauberstab", other = "Fernkampf" }

local function AmmoKind(info)
    if not info then return nil end
    local st = type(info.sub) == "string" and info.sub:lower() or ""
    if info.subclass == 2 or st:find("pfeil", 1, true) or st:find("arrow", 1, true) then return "arrow" end
    if info.subclass == 3 or st:find("kugel", 1, true) or st:find("bullet", 1, true) then return "bullet" end
    return nil
end

function HU.Weapon()
    local link = GetInventoryItemLink and one(GetInventoryItemLink, "player", 18)
    if type(link) ~= "string" then return nil end
    local w = { link = link }
    local info = ItemInstant(link)
    w.kind, w.ammo = WeaponKind(info)
    w.icon = info and info.icon
    local gi = call(GetItemInfo, link)
    if gi then w.name, w.quality, w.ilvl, w.minLevel = gi[1], gi[3], gi[4], gi[5] end
    w.name = type(w.name) == "string" and w.name or link:match("%[(.-)%]") or "?"
    return w
end

function HU.Ammo()
    local a = {}
    local id = GetInventoryItemID and one(GetInventoryItemID, "player", 0)
    a.id = type(id) == "number" and id or nil
    local n = GetInventoryItemCount and one(GetInventoryItemCount, "player", 0)
    a.count = type(n) == "number" and n or nil
    a.slot = (GetInventoryItemID ~= nil)            -- gibt es den Munitionsplatz ueberhaupt?
    if a.id then
        local info = ItemInstant(a.id)
        a.kind = AmmoKind(info)
        a.icon = info and info.icon
        local gi = call(GetItemInfo, a.id)
        a.name = gi and gi[1]
    end
    return a
end

-- Koecher (Klasse 11, Unterklasse 2) oder Munitionsbeutel (3) in Taschenplatz 1-4
function HU.Quiver()
    local toInv = (C_Container and C_Container.ContainerIDToInventoryID) or ContainerIDToInventoryID
    for bag = 1, 4 do
        local inv = toInv and one(toInv, bag)
        local link = inv and GetInventoryItemLink and one(GetInventoryItemLink, "player", inv)
        if type(link) == "string" then
            local info = ItemInstant(link)
            local st = info and type(info.sub) == "string" and info.sub:lower() or ""
            if info and (info.class == 11 or st:find("köcher", 1, true) or st:find("quiver", 1, true) or st:find("munitionsbeutel", 1, true) or st:find("ammo pouch", 1, true)) then
                local kind = (info.subclass == 3 or st:find("beutel", 1, true) or st:find("pouch", 1, true)) and "bullet" or "arrow"
                return { link = link, kind = kind, name = link:match("%[(.-)%]") or "?", icon = info.icon }
            end
        end
    end
    return nil
end

function HU.Pet()
    local p = { has = false }
    p.exists = one(UnitExists, "pet") == true
    if p.exists then
        p.dead = one(UnitIsDead, "pet") == true
        p.name = one(UnitName, "pet")
        p.level = one(UnitLevel, "pet")
        p.family = one(UnitCreatureFamily, "pet")
        local h = call(GetPetHappiness)
        if h then p.happy, p.dmgPct = h[1], h[2] end
        p.has = true
    end
    return p
end
HU.HAPPY_DE = { [1] = "unglücklich", [2] = "zufrieden", [3] = "glücklich" }

function HU.FreeTalentPoints()
    local n = one(UnitCharacterPoints, "player")
    if type(n) ~= "number" then n = one(GetUnspentTalentPoints) end
    if type(n) ~= "number" and C_ClassTalents and C_ClassTalents.GetUnspentTalentPoints then n = one(C_ClassTalents.GetUnspentTalentPoints) end
    return type(n) == "number" and n or nil
end

-- Aspekt aus den Buff-Namen
local ASPECTS = {
    { key = "hawk", de = "Falke", words = { "aspekt des falken", "aspect of the hawk" } },
    { key = "monkey", de = "Affe", words = { "aspekt des affen", "aspect of the monkey" } },
    { key = "cheetah", de = "Gepard", words = { "aspekt des geparden", "aspect of the cheetah" } },
    { key = "pack", de = "Rudel", words = { "aspekt des rudels", "aspect of the pack" } },
    { key = "wild", de = "Wildnis", words = { "aspekt der wildnis", "aspect of the wild" } },
    { key = "beast", de = "Wildtier", words = { "aspekt des wildtiers", "aspect of the beast" } },
}
function HU.Aspect(names)
    names = names or TK.AuraNames()
    for _, n in ipairs(names) do
        local l = n:lower()
        for _, a in ipairs(ASPECTS) do
            for _, w in ipairs(a.words) do if l:find(w, 1, true) then return a end end
        end
    end
    return nil
end

function HU.Stats()
    local s = {}
    s.level = one(UnitLevel, "player") or 1
    local function stat(i) local r = call(UnitStat, "player", i); return r and (r[2] or r[1]) end
    s.str, s.agi, s.sta, s.int = stat(1), stat(2), stat(3), stat(4)
    local rap = call(UnitRangedAttackPower, "player")
    if rap and type(rap[1]) == "number" then s.rap = keep("rap", rap[1] + (rap[2] or 0) + (rap[3] or 0)) else s.rap = last.rap end
    s.crit = keep("crit", one(GetRangedCritChance)) or keep("crit", one(GetCritChance)) or 0
    local hm = one(GetHitModifier) or 0
    local rr = one(GetCombatRatingBonus, CR_HIT_RANGED) or 0
    if rr == 0 then rr = one(GetCombatRatingBonus, CR_HIT_MELEE) or 0 end
    s.hit = hm + rr
    local rd = call(UnitRangedDamage, "player")
    if rd and type(rd[1]) == "number" and rd[1] > 0 and type(rd[2]) == "number" and type(rd[3]) == "number" then
        s.rspeed = rd[1]
        s.rdps = keep("rdps", (rd[2] + rd[3]) / 2 / rd[1])
    else
        s.rdps = last.rdps
    end
    s.mana = one(UnitPowerMax, "player", 0)
    s.hp = one(UnitHealthMax, "player")
    return s
end

-- Gegner fuer den Treffer-Cap: auf 60 Boss (Stufe +3), darunter gleiche Stufe
function HU.HitGoal(s)
    if (s.level or 1) >= 60 then return HU.HIT_CAP end
    return 5
end

---------------------------------------------------------------------------
-- Lehrer-Besuch merken (neue Raenge gibt es auf geraden Stufen)
---------------------------------------------------------------------------
function HU.Trained()
    local d = HU.db()
    local me = MyName()
    local lvl = one(UnitLevel, "player") or 1
    if d.trained[me] == nil then d.trained[me] = lvl end   -- erster Start: nicht gleich meckern
    return d.trained[me], lvl
end

---------------------------------------------------------------------------
-- Coach: naechste Schritte, wichtigste zuerst
-- Eintrag: { prio, state = "bad"/"warn"/"info"/"ok", title, why, key }
---------------------------------------------------------------------------
function HU.Coach()
    local out = {}
    local function add(prio, state, key, title, why) out[#out + 1] = { prio = prio, state = state, key = key, title = title, why = why } end
    local s = HU.Stats()
    local L = s.level
    local Hx = ns.T.HEX
    local w = HU.Weapon()
    local a = HU.Ammo()
    local q = HU.Quiver()
    local pet = HU.Pet()
    local names = TK.AuraNames()
    local asp = HU.Aspect(names)

    -- Waffe & Munition
    if not w then
        add(99, "bad", "weapon", "Keine Fernkampfwaffe angelegt", "Als Jäger machst du fast deinen ganzen Schaden mit Bogen, Armbrust oder Schusswaffe. Beim Waffenhändler oder im Auktionshaus findest du eine.")
    else
        if w.ammo and a.slot then
            if not a.id or (a.count or 0) == 0 then
                add(97, "bad", "ammo", "Keine Munition – du kannst nicht schießen", "Deine " .. HU.KIND_DE[w.kind] .. " braucht " .. (w.ammo == "arrow" and "Pfeile" or "Kugeln") .. ". Kauf sie beim Gemischtwarenhändler oder Munitionshändler und leg sie in den Munitionsplatz.")
            elseif a.kind and a.kind ~= w.ammo then
                add(96, "bad", "ammo", "Falsche Munition angelegt", "Deine " .. HU.KIND_DE[w.kind] .. " schießt " .. (w.ammo == "arrow" and "Pfeile" or "Kugeln") .. ", angelegt sind aber " .. (a.kind == "arrow" and "Pfeile" or "Kugeln") .. ".")
            elseif a.count < 200 then
                add(86, "warn", "ammo", "Munition fast leer: " .. a.count .. " Schuss", "Ohne Munition hört der Auto-Schuss mitten im Kampf auf. Vor jedem Dungeon mindestens 1000 dabeihaben.")
            elseif a.count < 600 then
                add(42, "info", "ammo", "Munition: " .. a.count .. " Schuss", "Reicht noch eine Weile. Für einen Dungeon lieber 1000 oder mehr.")
            end
        end
        local lp = HU.LevelPlan and L < 60 and HU.LevelPlan(L)
        local rs = lp and lp[1] and lp[1].slot.key == "ranged" and lp[1].sugg[1]
        if rs and rs.now then
            add(66, "warn", "weaponnew", "Bessere Fernkampfwaffe: " .. HU.ItemName(rs.e), "Die Fernkampfwaffe ist dein wichtigstes Teil. Holen: " .. HU.GearSource(rs.e) .. "." .. (rs.have and " Liegt schon in deinen Taschen – anlegen!" or "") .. " Alle Vorschläge: Jäger › Leveln.")
        elseif w.minLevel and L - w.minLevel >= 10 and L < 60 then
            add(62, "warn", "weaponold", "Fernkampfwaffe ist alt (Stufe " .. w.minLevel .. ")", "Die Fernkampfwaffe ist dein wichtigstes Teil – Bogen-DPS zählt mehr als jeder Wert auf der Rüstung. Schau im Auktionshaus nach einer Waffe um Stufe " .. math.max(1, L - 3) .. "–" .. L .. ".")
        end
    end
    if L >= 10 and w and w.ammo and not q then
        add(38, "info", "quiver", "Kein Köcher / Munitionsbeutel", "Ein Köcher (Pfeile) bzw. Munitionsbeutel (Kugeln) macht deinen Auto-Schuss schneller und fasst viel Munition. Gibt es beim Händler, als Quest oder im Auktionshaus.")
    elseif q and w and w.ammo and q.kind ~= w.ammo then
        add(58, "warn", "quiver", "Köcher passt nicht zur Waffe", q.name .. " ist für " .. (q.kind == "arrow" and "Pfeile" or "Kugeln") .. " – deine Waffe braucht " .. (w.ammo == "arrow" and "Pfeile" or "Kugeln") .. ". Nur dann gibt es den Tempo-Bonus.")
    end

    -- Begleiter
    if L >= 10 then
        local tame = HU.Known(1515)
        if tame == false then
            local ti = HU.TameInfo and HU.TameInfo()
            add(94, "bad", "pet", "Hol dir deinen Begleiter (Quest „Taming the Beast“)", "Ab Stufe 10 gibt dir der Jägerlehrer die Zähm-Quest. Danach kämpft ein Tier für dich, hält Gegner fest und macht viel Schaden."
                .. (ti and (" Start: " .. ti.where .. ". Tiere: " .. ti.beasts .. ".") or ""))
        elseif pet.has and pet.dead then
            add(92, "bad", "pet", "Begleiter ist tot", "Mit „Tier wiederbeleben“ holst du ihn zurück (außerhalb des Kampfes).")
        elseif not pet.has then
            add(90, "warn", "pet", "Kein Begleiter dabei", "Mit „Tier rufen“ holst du ihn. Ohne Begleiter machst du deutlich weniger Schaden und Gegner laufen direkt zu dir.")
        else
            if pet.happy == 1 then
                add(88, "bad", "pet", "Begleiter ist unglücklich", "Er macht nur noch 75 % Schaden und kann weglaufen. Füttere ihn mit Essen, das er mag (Wildtierkunde zeigt es).")
            elseif pet.happy == 2 then
                add(44, "info", "pet", "Begleiter füttern", "Zufrieden = 100 % Schaden, glücklich = 125 %. Ein paar Bissen Futter lohnen sich.")
            end
            if type(pet.level) == "number" and pet.level < L - 4 then
                add(50, "warn", "petlvl", "Begleiter liegt " .. (L - pet.level) .. " Stufen zurück", "Er bekommt nur Erfahrung, wenn er mitkämpft. Liegt er weit zurück, zähm lieber ein neues Tier deiner Stufe.")
            end
        end
    end

    -- Talente & Lehrer
    local free = HU.FreeTalentPoints()
    if free and free > 0 then
        add(80, "warn", "talent", free .. (free == 1 and " Talentpunkt" or " Talentpunkte") .. " frei", "Talente (Taste N) machen dich deutlich stärker. Für Anfänger ist Tierherrschaft am einfachsten: der Begleiter wird stärker und hält mehr aus.")
    end
    local tr, lvl = HU.Trained()
    if L >= 2 and tr and math.floor(lvl / 2) * 2 > tr then
        add(70, "warn", "trainer", "Neue Fähigkeiten beim Jägerlehrer", "Jäger bekommen auf jeder geraden Stufe neue Ränge. Du bist Stufe " .. lvl .. " und warst zuletzt auf Stufe " .. tr .. " beim Lehrer (Hauptstädte und viele Dörfer).")
    end

    -- Aspekt
    if HU.Known(13165) and not asp then
        add(55, "warn", "aspect", "Kein Aspekt aktiv", "Im Kampf immer „Aspekt des Falken“ (mehr Fernkampf-Schaden). Zum Reisen „Aspekt des Geparden“.")
    elseif asp and (asp.key == "cheetah" or asp.key == "pack") then
        add(30, "info", "aspect", "Aspekt des " .. (asp.key == "pack" and "Rudels" or "Geparden") .. " aktiv", "Nur zum Laufen – wirst du getroffen, bist du kurz betäubt. Vor dem Kampf auf Falke wechseln.")
    end

    -- Haltbarkeit, Verzauberungen, Caps
    local _, _, missE, _, repair = TK.Gear("hunter")
    if repair and repair < 0.3 then
        add(repair < 0.1 and 84 or 74, repair < 0.1 and "bad" or "warn", "repair", "Reparieren! (" .. math.floor(repair * 100 + 0.5) .. " %)", "Kaputte Ausrüstung gibt keine Werte mehr. Jeder Schmied oder Rüstungshändler repariert.")
    end
    if L >= 60 then
        local goal = HU.HitGoal(s)
        if s.hit < goal - 0.001 then
            add(52, "warn", "hit", "Treffer " .. TK.Pct(s.hit) .. " von " .. TK.Pct(goal), "Gegen Raid-Bosse verfehlst du ohne Treffer 8 % deiner Schüsse. Bis 8 % ist Treffer dein bester Wert, danach Beweglichkeit.")
        end
        if missE > 0 then
            add(32, "info", "ench", missE .. (missE == 1 and " Verzauberung fehlt" or " Verzauberungen fehlen"), "Details unter Jäger › Ausrüstung (Spalte Verz.).")
        end
    end
    if L >= 20 then
        local empty = 0
        for _, sid in ipairs({ 2, 11, 12, 13, 14, 15 }) do
            if not (GetInventoryItemLink and one(GetInventoryItemLink, "player", sid)) then empty = empty + 1 end
        end
        if empty > 0 then add(26, "info", "empty", empty .. (empty == 1 and " Platz leer" or " Plätze leer") .. " (Hals, Ringe, Schmuck, Umhang)", "Auch grüne Teile mit Beweglichkeit sind ein Gewinn. Günstig im Auktionshaus.") end
    end
    if HU.LevelPlan and L < 60 then
        local lp, nNow = HU.LevelPlan(L)
        local others = 0
        for _, p in ipairs(lp) do
            if p.slot.key ~= "ranged" then for _, c in ipairs(p.sugg) do if c.now then others = others + 1 end end end
        end
        if others > 0 then
            add(46, "info", "lvlgear", others .. (others == 1 and " Upgrade" or " Upgrades") .. " für deine Stufe", "Teile aus Quests und Dungeons, die besser sind als deine – mit Quest-Namen und Gebiet unter Jäger › Leveln.")
        end
    end
    if #out == 0 then add(10, "ok", "ok", "Alles bereit", "Munition, Begleiter, Aspekt und Ausrüstung passen. Gute Jagd!") end
    table.sort(out, function(x, y) return x.prio > y.prio end)
    return out, s
end

---------------------------------------------------------------------------
-- Bereit? (5 Zeilen in der Puppen-Karte)
---------------------------------------------------------------------------
function HU.Ready(s)
    local out = {}
    local function add(state, text) out[#out + 1] = { state = state, text = text } end
    local asp = HU.Aspect()
    if asp then add(asp.key == "hawk" and "ok" or "warn", "Aspekt: " .. asp.de)
    elseif HU.Known(13165) then add("warn", "Kein Aspekt aktiv")
    else add("dim", "Aspekt des Falken ab Stufe 10") end
    local pet = HU.Pet()
    if pet.has and not pet.dead then
        local h = HU.HAPPY_DE[pet.happy]
        add((pet.happy == 1) and "bad" or ((pet.happy == 2) and "warn" or "ok"), "Begleiter " .. (h or "da") .. (type(pet.level) == "number" and (" · Stufe " .. pet.level) or ""))
    elseif pet.has then add("bad", "Begleiter tot")
    elseif (s.level or 1) >= 10 then add("warn", "Kein Begleiter")
    else add("dim", "Begleiter ab Stufe 10") end
    local w, a = HU.Weapon(), HU.Ammo()
    if not w then add("bad", "Keine Fernkampfwaffe")
    elseif w.ammo and a.slot then
        local n = a.count or 0
        add(n == 0 and "bad" or (n < 200 and "warn" or "ok"), "Munition: " .. n .. " Schuss")
    else add("ok", HU.KIND_DE[w.kind] or "Fernkampfwaffe") end
    local q = HU.Quiver()
    if q then add("ok", (q.kind == "bullet" and "Munitionsbeutel" or "Köcher") .. " dabei")
    elseif w and w.ammo then add("warn", "Kein Köcher") end
    local _, _, missE, _, repair = TK.Gear("hunter")
    if repair and repair < 0.3 then add(repair < 0.1 and "bad" or "warn", "Reparieren! (" .. math.floor(repair * 100 + 0.5) .. " %)")
    elseif (s.level or 1) >= 60 and missE > 0 then add("warn", missE .. " Verzauberung(en) fehlen")
    else add("ok", "Ausrüstung heil") end
    return out
end

---------------------------------------------------------------------------
-- Ablauf im Kampf, aus den gelernten Faehigkeiten
---------------------------------------------------------------------------
function HU.Flow()
    local steps = {}
    local function K(id) return HU.Known(id) == true end
    local function add(t, why) steps[#steps + 1] = { text = t, why = why } end
    local pet = HU.Pet()
    if pet.has and not pet.dead then
        add("Begleiter angreifen lassen, 2–3 Sekunden warten", "Er braucht einen Moment, um Bedrohung aufzubauen. Schießt du sofort los, rennt der Gegner zu dir.")
    end
    if K(1130) then add("Mal des Jägers aufs Ziel", "Vor dem ersten Schuss – kostet wenig und gilt den ganzen Kampf.") end
    if K(1978) then add("Schlangenbiss", "Lohnt sich bei Gegnern, die länger als ~10 s leben. Bei schnellen Kills weglassen und Mana sparen.") end
    if K(19434) then add("Gezielter Schuss, dann Arkaner Schuss / Mehrfachschuss", "Gezielter Schuss hat eine Zauberzeit – nicht bewegen. Die Sofortschüsse dazwischen.")
    elseif K(3044) then add("Arkaner Schuss" .. (K(2643) and " und Mehrfachschuss" or ""), "Sofortschüsse auf Abklingzeit, solange das Mana reicht.") end
    add("Auto-Schuss weiterlaufen lassen", "Stehen bleiben, wenn du kannst – jeder Schritt verzögert den nächsten Auto-Schuss.")
    if K(3045) then add("Bei Bossen: Schnellfeuer (+ Schmuck)", "Große Abklingzeiten zusammen zünden, am besten am Anfang des Kampfes.") end
    if K(2974) then add("Kommt ein Gegner zu dir: Zurechtstutzen, weglaufen, weiterschießen", "In der Totzone (" .. HU.DEADZONE .. ") geht weder Nahkampf noch Fernkampf – Abstand halten.") end
    if K(5384) then add("Zu viel Bedrohung? Totstellen", "Alle Gegner lassen von dir ab. Danach kurz warten, bevor du wieder schießt.") end
    return steps
end

---------------------------------------------------------------------------
-- Tipps je Stufenabschnitt (Erste Schritte)
---------------------------------------------------------------------------
HU.TIPS = {
    { from = 1, to = 9, title = "Stufe 1–9: die Grundlagen", list = {
        "Auto-Schuss ist dein Hauptschaden – ein Rechtsklick aufs Ziel startet ihn.",
        "Die Totzone (" .. HU.DEADZONE .. "): zu nah für Fernkampf, zu weit für Nahkampf. Abstand halten!",
        "Munition nicht vergessen: Pfeile für Bogen/Armbrust, Kugeln für Schusswaffen.",
        "Beweglichkeit ist dein Hauptwert. Teile mit Stärke oder Willenskraft sind zweite Wahl.",
        "Ab Stufe 10 bekommst du deinen Begleiter – darauf freuen!",
    } },
    { from = 10, to = 19, title = "Stufe 10–19: der Begleiter", list = {
        "Quest „Zähmen“ beim Jägerlehrer. Ein Tier in deiner Stufe ist ideal.",
        "Für Anfänger gut: Eber (viel Leben) oder Bär (Tank). Katzen machen mehr Schaden.",
        "Der Begleiter ist dein Tank: lass ihn zuerst angreifen, dann schießen.",
        "Glücklich = 125 % Schaden. Füttern (Tier füttern) mit Futter, das er mag.",
        "Aspekt des Falken im Kampf. Tier heilen hält den Begleiter am Leben.",
        "Talente: Tierherrschaft ist zum Leveln am leichtesten.",
    } },
    { from = 20, to = 39, title = "Stufe 20–39: Kontrolle", list = {
        "Eiskältefalle: in Dungeons wirst du oft gebeten, einen Gegner einzufrieren.",
        "Aspekt des Geparden zum Reisen – aber nicht im Kampf (Treffer = betäubt).",
        "Ab 30 Totstellen: wirkt wie ein Notknopf, wenn Gegner auf dich gehen.",
        "Köcher bzw. Munitionsbeutel macht den Auto-Schuss schneller.",
        "Leder tragen bis 40 – danach Kette.",
    } },
    { from = 40, to = 59, title = "Stufe 40–59: Kette & Dungeons", list = {
        "Ab 40 Kettenrüstung tragen. Beweglichkeit bleibt der wichtigste Wert.",
        "Salve für viele Gegner, Mehrfachschuss für 2–3.",
        "In Gruppen: nicht auf Ziele mit Falle/Schaf schießen, Mehrfachschuss vorsichtig.",
        "Bedarf nur auf Teile, die du wirklich trägst (Fernkampfwaffen, Kette/Leder mit Beweglichkeit).",
        "Begleiter in Dungeons auf „Passiv“ oder „Verteidigen“, damit er keine Gruppen zieht.",
    } },
    { from = 60, to = 99, title = "Stufe 60: Pre-Raid", list = {
        "Treffer bis 8 %, danach Beweglichkeit, dann Krit.",
        "Die Fernkampfwaffe zuerst verbessern – sie zählt mehr als jedes Rüstungsteil.",
        "Beruhigender Schuss (ab 60) nimmt Bossen die Raserei – oft deine Raid-Aufgabe.",
        "Mana wird knapp: Manatränke und Mana-Essen für lange Kämpfe.",
        "Upgrades und Fundorte: Jäger › Übersicht und Ausrüstung.",
    } },
}
function HU.TipsFor(level)
    for _, t in ipairs(HU.TIPS) do if level >= t.from and level <= t.to then return t end end
    return HU.TIPS[#HU.TIPS]
end

---------------------------------------------------------------------------
-- Lage-Zeile (nur Jaeger)
---------------------------------------------------------------------------
local cache, cacheT = nil, 0
function HU.HomeRow()
    if not HU.IsHunter() then return nil end
    if not HU.db().home then return nil end
    local now = GetTime and GetTime() or 0
    if cache and now - cacheT < 10 then return cache end
    local list, s = HU.Coach()
    local top = list[1]
    local Hx = ns.T.HEX
    local r = { cat = "Jäger", target = "jaeger" }
    r.title = top.title
    r.state = (top.state == "bad" or top.state == "warn") and "warn" or "ok"
    r.prio = top.prio >= 80 and 95 or (top.prio >= 50 and 60 or 20)
    local a, pet = HU.Ammo(), HU.Pet()
    local parts = {}
    if a.slot and HU.Weapon() and HU.Weapon().ammo then parts[#parts + 1] = Hx.dim .. "Munition |r" .. (a.count or 0) end
    if pet.has then parts[#parts + 1] = Hx.dim .. "Begleiter |r" .. (pet.dead and (Hx.bad .. "tot|r") or (HU.HAPPY_DE[pet.happy] or "da")) end
    if s.level >= 60 then parts[#parts + 1] = Hx.dim .. "Treffer |r" .. TK.Pct(s.hit) .. Hx.dim .. "/" .. TK.Pct(HU.HitGoal(s)) .. "|r" end
    if #list > 1 and list[2].prio >= 40 then parts[#parts + 1] = Hx.dim .. "danach: |r" .. list[2].title end
    r.detail = table.concat(parts, Hx.dim .. "  ·  |r")
    cache, cacheT = r, now
    return r
end
function HU.Dirty() cache = nil; if HU.LevelPlanDirty then HU.LevelPlanDirty() end end

local pend
local ev = CreateFrame("Frame")
for _, e in ipairs({ "TRAINER_SHOW", "UNIT_PET", "PLAYER_LEVEL_UP", "UNIT_HAPPINESS", "PET_UI_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "QUEST_LOG_UPDATE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ns.TimeFrame(ev, "Hunter")
ev:SetScript("OnEvent", function(_, e, ...)
    if ns.Off(e) then return end
    if e == "TRAINER_SHOW" then
        if HU.IsHunter() then
            local lvl = one(UnitLevel, "player")
            if type(lvl) == "number" then HU.db().trained[MyName()] = lvl end
        end
    elseif e == "UNIT_PET" and ... ~= "player" then
        return
    end
    -- haeufige Ereignisse gebuendelt (hoechstens alle 0,5 s neu zeichnen)
    if pend then return end
    pend = true
    local function go() pend = nil; HU.Dirty(); if HU.Changed then HU.Changed() end end
    if C_Timer and C_Timer.After then ns.After("Hunter", 0.5, go) else go() end
end)
