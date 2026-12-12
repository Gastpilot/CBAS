-- CBAS - Flipper > Preiswache: Presets
-- "Raid": alle raidrelevanten Consumables in WoW Forever (Stand 11.12.2026) - Materialien UND Endprodukte.
-- Rezepte: Forever-Client 1.60.1 (Alchemie, Erste Hilfe, Kochen, Verzauberkunst, Schmiedekunst,
-- Ingenieurskunst). Nur handelbare Materialien - Haendlerware (Phiolen, Gewuerze, Tau) fehlt bewusst.
-- Hoechstpreis = Prozent vom Marktwert (wandert mit dem Markt), fuer jedes Teil einzeln aenderbar.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local F = ns.Flip
local G = F.Guard
local P = {}
G.Preset = P

-- { id, Verwendung }
P.GROUPS = {
    { key = "herbs", name = "Kräuter", desc = "Fläschchen, Elixiere, Tränke", items = {
        { 248822, "alle 4 Natur-Fläschchen (Hyjal/Barrow Deeps)" },
        { 248821, "Fl. der natürlichen Genauigkeit und Aggression" },
        { 248823, "Fl. der natürlichen Präzision und Schnelligkeit" },
        { 13468, "Fl. der Titanen, Weisheit, höchsten Macht, chromat. Widerstands" },
        { 13463, "Erh. Manatrank, Gr. Arkanelixier, Magieblut, alle Gr. Schutztränke, Fl. Weisheit/Macht/Präzision, Mender's, Spellblasting" },
        { 13465, "Mungo, Gr. Arkanelixier, Fl. Macht/Chromatisch/Aggression, Spellblasting, Weisentee" },
        { 13464, "Erh. Heiltrank (jetzt Erste Hilfe), Fl. Genauigkeit, Phalanx, Gr. Verjüngung" },
        { 13467, "Erh. Manatrank, Fl. Weisheit/Chromatisch/Schnelligkeit, Lebendige Aktion" },
        { 13466, "Mungo, Rohe Gewalt, Trollblut, Magieblut, Gr. Raserei-Trank" },
        { 8846, "Fl. der Titanen, Mächtiger Wuttrank, Grizzly, Wildheit, Rohe Gewalt, Feuerwasser" },
        { 8838, "Überragende Verteidigung, Phalanx, Mender's" },
        { 8839, "Grizzly, Gr. Raserei-Trank, Begrenzte Unverwundbarkeit" },
        { 8845, "Schattenmacht, Begrenzte Unverwundbarkeit, Wildheit" },
        { 4625, "Brillantes Zauberöl, Gr. Feuermacht" },
        { 3819, "Destilliertes Feuerwasser" },
        { 8831, "Brillantes Manaöl" },
        { 8836, "Gabe des Arthas" },
        { 3369, "Schattenöl (Gr. Schattenschutz)" },
        { 3820, "Trank der freien Aktion" },
    } },
    { key = "oils", name = "Öle & Fische fürs Labor", desc = "Steinschuppen, Schwarzmaul, Feuerflossen", items = {
        { 13423, "Fl. der Titanen, Gr. Steinschildtrank, Überragende Verteidigung" },
        { 13422, "wird zu Steinschuppenöl" },
        { 6370, "Trank der freien Aktion, Schattenöl" },
        { 6358, "wird zu Schwarzmaulöl" },
        { 6371, "Gr. Feuermacht" },
        { 6359, "wird zu Feueröl" },
        { 3824, "Gr. Schattenschutztrank" },
        { 10620, "Gr. Steinschildtrank" },
        { 10286, "Lebendige Aktion, Gr. Verjüngungstrank" },
    } },
    { key = "elem", name = "Elementar & Verzauberung", desc = "Schutztränke, Wetzsteine, Zauber-/Manaöle", items = {
        { 7068, "Gr. Feuerschutztrank (Onyxia!)" },
        { 7070, "Gr. Frostschutztrank" },
        { 7067, "Gr. Naturschutztrank, Elementarwetzstein" },
        { 7069, "Gr. Heiligschutztrank" },
        { 11176, "Gr. Arkanschutztrank" },
        { 14344, "Brillantes Zauberöl und Manaöl" },
    } },
    { key = "smith", name = "Schmied & Ingenieur", desc = "Steine, Granaten, Sprengladungen, Verbände", items = {
        { 12365, "Verdichteter Wetz-/Gewichtsstein, Elementarwetzstein, Sprengpulver" },
        { 12359, "Thoriumgranate, Thoriumapparat" },
        { 15992, "Thoriumgranate, Dynamit, Dunkeleisenbombe" },
        { 15994, "Thoriumgranate, Dunkeleisenbombe" },
        { 14047, "Granaten, Dynamit, Runenstoffverbände" },
        { 4338, "Goblin-Pioniersprengladung" },
        { 10507, "Goblin-Pioniersprengladung" },
        { 10560, "Goblin-Pioniersprengladung" },
    } },
    { key = "food", name = "Essen", desc = "Zutaten für Buff-Essen und Bankett", items = {
        { 13759, "Nachtflossensuppe (Mana)" },
        { 13755, "Gegrillter Tintenfisch (+1 % Krit)" },
        { 13756, "Heißgeräucherter Barsch (+1 % Krit)" },
        { 13893, "Machtfischsteak (+40 Angriffskraft)" },
        { 13760, "Gedünsteter Sonnenschuppenlachs (+40 Angriffskraft)" },
        { 13889, "Gebackener Lachs (Zaubermacht)" },
        { 4603, "Tüpfelgelbschwanz (+22 Zaubermacht)" },
        { 13890, "Gepanzerter Panzerfisch (+150 Rüstung)" },
        { 21024, "Dirges Chimaerokkoteletts (+25 Ausdauer)" },
        { 3712, "Schildkröteneintopf (+20 Ausdauer), Hummer-Bankett" },
        { 5471, "Dampfendes Hirschsteak (+20 Stärke)" },
        { 3730, "Bärenbruscitti (+20 Stärke)" },
        { 12202, "Swiftstrike-Steak (+20 Beweglichkeit)" },
        { 12203, "Flank au Poivre (+20 Beweglichkeit)" },
        { 3404, "Soaring Pamplona (+20 Intelligenz), Hummer-Bankett" },
        { 12223, "Bat Hachee (+20 Intelligenz)" },
        { 13888, "Großes Hummer-Bankett" },
        { 12184, "Raptor-Rouladen, Prähistorischer Raptor (Intelligenz), Zweifach gewürzte Raptorscheibe" },
    } },

    -- Endprodukte: die fertigen Raid-Consumables selbst
    { key = "p_flask", product = true, name = "Fläschchen", desc = "2 h, bleiben beim Tod", items = {
        { 274273, "Natürliche Genauigkeit: Ausdauer, in Hyjal/Barrow Deeps + Treffer" },
        { 274274, "Natürliche Aggression: Ausdauer, in Hyjal/Barrow Deeps + Krit" },
        { 274275, "Natürliche Präzision: Ausdauer, in Hyjal/Barrow Deeps weniger Ausweichen/Parieren des Gegners" },
        { 274276, "Natürliche Schnelligkeit (Hyjal/Barrow Deeps)" },
        { 13510, "Titanen: +1200 Leben" },
        { 13511, "Destillierte Weisheit: +2000 Mana" },
        { 13512, "Oberste Macht: +150 Zaubermacht" },
        { 13513, "Chromatischer Widerstand: +25 alle Widerstände" },
        { 13506, "Versteinerung: Immun gegen Schaden (Notfall)" },
    } },
    { key = "p_elixir", product = true, name = "Elixiere", desc = "Kampf- und Wächterelixiere", items = {
        { 250351, "Grizzly: +25 Stärke, +2 % Krit" },
        { 250350, "Wildheit: +18 Stärke, +18 Beweglichkeit" },
        { 13452, "Mungo: +25 Beweglichkeit, +2 % Krit" },
        { 13453, "Rohe Gewalt: +18 Stärke, +18 Ausdauer" },
        { 9206, "Riesen / große Stärke: +25 Stärke" },
        { 9187, "Große Beweglichkeit: +25 Beweglichkeit" },
        { 250329, "Phalanx (neu)" },
        { 250328, "List (neu)" },
        { 13445, "Große Verteidigung: +450 Rüstung" },
        { 20004, "Erhebliches Trollblut: +20 Leben/5 s" },
        { 3825, "Seelenstärke: +120 Leben" },
        { 9088, "Gabe des Arthas: Schattenwiderstand, Gegner +8 Schaden" },
        { 13454, "Großes Arkanelixier: +35 Zaubermacht" },
        { 9264, "Schattenmacht: +40 Schattenschaden" },
        { 21546, "Heilige Macht / Gr. Feuermacht" },
        { 17708, "Frostmacht: +15 Frostschaden" },
        { 250343, "Naturmacht (neu)" },
        { 20007, "Magieblut: +12 Mana/5 s" },
        { 250338, "Weise (neu)" },
        { 250348, "Wal (neu)" },
        { 250337, "Eule (neu)" },
        { 250336, "Bösartige Regeneration (neu)" },
        { 9179, "Große Intelligenz: +25 Intelligenz" },
        { 246948, "Destilliertes Feuerwasser (neu): Angriffskraft" },
        { 19931, "Gurubashi-Mojo-Wahnsinn" },
    } },
    { key = "p_potion", product = true, name = "Tränke", desc = "Heilen, Mana, Schutz, Notfall", items = {
        { 13446, "Erheblicher Heiltrank (jetzt Erste Hilfe)" },
        { 241650, "Erheblicher verfärbter Heiltrank (neu)" },
        { 250949, "Erheblicher Trank des Heilers (Mender's, neu)" },
        { 13444, "Erheblicher Manatrank" },
        { 13443, "Überragender Manatrank" },
        { 18253, "Erheblicher Verjüngungstrank" },
        { 250937, "Erheblicher Spellblasting-Trank (neu)" },
        { 250943, "Erheblicher Raserei-Trank (neu)" },
        { 13442, "Mächtiger Wuttrank" },
        { 13455, "Großer Steinschildtrank: +2000 Rüstung" },
        { 3387, "Begrenzte Unverwundbarkeit" },
        { 5634, "Freie Aktion" },
        { 20008, "Lebendige Aktion" },
        { 9030, "Wiederherstellungstrank" },
        { 13457, "Gr. Feuerschutz (Onyxia)" },
        { 13456, "Gr. Frostschutz" },
        { 13458, "Gr. Naturschutz" },
        { 13459, "Gr. Schattenschutz" },
        { 13461, "Gr. Arkanschutz" },
        { 13460, "Gr. Heiligschutz" },
        { 9224, "Dämonentöten (Hyjal!)" },
        { 250955, "Bestientöten (neu)" },
        { 250954, "Elementare Reinigung (neu)" },
        { 250950, "Giftiges Blut (neu)" },
        { 250951, "Ätzender Smog (neu)" },
    } },
    { key = "p_weapon", product = true, name = "Öle, Steine & Sprengstoff", desc = "Waffen-Buffs, Granaten, Verbände", items = {
        { 20749, "Brillantes Zauberöl: +36 Zaubermacht, +1 % Krit" },
        { 20748, "Brillantes Manaöl: +12 Mana/5 s, +25 Heilung" },
        { 18262, "Elementarwetzstein: +2 % Krit" },
        { 12404, "Verdichteter Wetzstein: +8 Schaden" },
        { 12643, "Verdichteter Gewichtsstein: +8 Schaden" },
        { 15993, "Thoriumgranate" },
        { 18641, "Dichtes Dynamit" },
        { 10646, "Goblin-Pioniersprengladung" },
        { 16005, "Dunkeleisenbombe" },
        { 14530, "Schwerer Runenstoffverband" },
    } },
    { key = "p_food", product = true, name = "Buff-Essen", desc = "ein Essen-Buff gleichzeitig", items = {
        { 21023, "Dirges Chimaerokkoteletts: +25 Ausdauer" },
        { 250068, "Herzhafter Schildkröteneintopf (neu): Ausdauer" },
        { 250065, "Pikante Hirschfrikadelle (neu): Stärke" },
        { 250071, "Dampfendes Hirschsteak (neu): Stärke" },
        { 250070, "Bärenbruscitti (neu): Stärke" },
        { 250072, "Swiftstrike-Steak (neu): Beweglichkeit" },
        { 250069, "Flank au Poivre (neu): Beweglichkeit" },
        { 250066, "Soaring Pamplona (neu): Intelligenz" },
        { 250067, "Bat Hachee (neu): Intelligenz" },
        { 250076, "Raptor-Rouladen (neu): Intelligenz" },
        { 250075, "Prähistorischer Raptor (neu): Intelligenz" },
        { 250077, "Zweifach gewürzte Raptorscheibe (neu)" },
        { 286152, "Gepanzerter Panzerfisch (neu): +Rüstung" },
        { 13934, "Machtfischsteak: +40 Angriffskraft" },
        { 13932, "Gedünsteter Sonnenschuppenlachs" },
        { 13935, "Gebackener Lachs" },
        { 13928, "Gegrillter Tintenfisch: +1 % Krit" },
        { 13929, "Scharfer geräucherter Barsch" },
        { 13931, "Nachtflossensuppe: Mana/5 s" },
        { 21217, "Weisenfisch Supreme: Mana/5 s" },
        { 18254, "Runn-Tum-Knollenüberraschung: +10 Intelligenz" },
        { 12218, "Monsteromelett" },
        { 18045, "Zartes Wolfsteak" },
        { 13933, "Hummereintopf" },
    } },
    { key = "p_drop", product = true, name = "Drops (Juju & Co.)", desc = "nicht herstellbar, aber handelbar", items = {
        { 12451, "Kraft des Juju: +30 Stärke" },
        { 12460, "Macht des Juju: +40 Angriffskraft" },
        { 12820, "Feuerwasser der Winterfelle: +35 Angriffskraft" },
        { 8410, "R.O.I.D.S.: +25 Stärke" },
    } },
}

function P.Count(keys)
    local n = 0
    for _, g in ipairs(P.GROUPS) do if not keys or keys[g.key] then n = n + #g.items end end
    return n
end

-- Preset in die Wache legen. Vorhandene eigene Eintraege bleiben unangetastet.
function P.Apply(keys, pct)
    local d = G.db()
    local added, kept = 0, 0
    for _, g in ipairs(P.GROUPS) do
        if keys[g.key] then
            for _, it in ipairs(g.items) do
                local id, uses = it[1], it[2]
                local e = d[id]
                if e and not e.preset then
                    kept = kept + 1
                    e.uses = e.uses or uses
                else
                    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
                    local info = F.ItemInfo and F.ItemInfo(id)
                    if e then
                        e.pct, e.max, e.on, e.uses = pct, nil, true, uses
                    else
                        d[id] = { link = info and info.link or nil, pct = pct, on = true, added = time(), hits = 0, bought = 0,
                            preset = "raid", group = g.key, uses = uses }
                        added = added + 1
                    end
                end
            end
        end
    end
    if F.Snipe then F.Snipe.list = nil end
    return added, kept
end

-- Preset-Eintraege entfernen (eigene bleiben)
function P.Remove()
    local d, n = G.db(), 0
    for id, e in pairs(d) do
        if e.preset == "raid" then d[id] = nil; n = n + 1 end
    end
    if F.Snipe then F.Snipe.list = nil end
    return n
end

function P.Installed()
    local n = 0
    for _, e in pairs(G.db()) do if e.preset == "raid" then n = n + 1 end end
    return n
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
function P.Open()
    local T = ns.T
    local f = P.f
    if not f then
        f = T.Window("CBASGuardPreset")
        f:SetSize(760, 560)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        if f.title and f.title.SetText then f.title:SetText("Preset: Raid-Consumables") end
        local intro = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        intro:SetPoint("TOPLEFT", 16, -32)
        intro:SetWidth(728)
        intro:SetJustifyH("LEFT")
        intro:SetText("Links alle handelbaren Materialien, rechts die fertigen Raid-Consumables selbst – Fläschchen (auch die neuen Natur-Fläschchen), "
            .. "Elixiere, Tränke inkl. Schutztränke, Öle, Steine, Sprengstoff, Buff-Essen und Drops wie Juju. Gruppen einzeln an/aus. "
            .. T.HEX.dim .. "Händlerware wie Phiolen und Gewürze fehlt.|r")
        f.toggles = {}
        local ys = { [false] = -112, [true] = -112 }
        for _, d in ipairs({ { false, "MATERIALIEN" }, { true, "ENDPRODUKTE (fertige Consumables)" } }) do
            local h = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            h:SetPoint("TOPLEFT", d[1] and 384 or 18, -92)
            h:SetText(d[2])
        end
        for i, g in ipairs(P.GROUPS) do
            local prod = g.product and true or false
            local cb = T.Toggle(f, string.format("%s (%d)", g.name, #g.items), g.desc, function() P.Refresh() end, 350)
            cb:SetPoint("TOPLEFT", prod and 384 or 18, ys[prod])
            cb:SetChecked(true)
            cb.key = g.key
            f.toggles[i] = cb
            ys[prod] = ys[prod] - cb.rowHeight
        end
        local y = math.min(ys[false], ys[true])
        local l = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        l:SetPoint("TOPLEFT", 18, y - 8)
        l:SetText("Höchstpreis: Prozent vom Marktwert")
        local e = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
        e:SetSize(50, 20)
        e:SetPoint("LEFT", l, "RIGHT", 12, 0)
        e:SetAutoFocus(false)
        e:SetNumeric(true)
        e:SetText(tostring(F.db().settings.guardPresetPct or 60))
        e:SetScript("OnEscapePressed", e.ClearFocus)
        e:SetScript("OnEnterPressed", e.ClearFocus)
        e:SetScript("OnTextChanged", function() P.Refresh() end)
        f.pct = e
        local pl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        pl:SetPoint("LEFT", e, "RIGHT", 6, 0)
        pl:SetText("%")
        f.info = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        f.info:SetPoint("TOPLEFT", 18, y - 36)
        f.info:SetWidth(724)
        f.info:SetJustifyH("LEFT")
        local add = T.Button(f, "In die Wache legen", 180, 26, "primary")
        add:SetPoint("BOTTOMLEFT", 16, 14)
        add:SetScript("OnClick", function()
            local keys, pct = P.Keys(), tonumber(f.pct:GetText())
            if not pct or pct < 1 or pct > 200 then ns.Print("Preset: Prozent bitte zwischen 1 und 200.") return end
            F.db().settings.guardPresetPct = pct
            local a, k = P.Apply(keys, pct)
            ns.Print(string.format("Preiswache: %d Raid-Einträge eingetragen (Höchstpreis %d %% vom Marktwert)%s.", a, pct,
                k > 0 and (", " .. k .. " eigene Einträge unverändert") or ""))
            P.Refresh()
            if G.UI and G.UI.panel and G.UI.panel:IsVisible() then G.UI:Refresh() end
        end)
        f.add = add
        local rm = T.Button(f, "Preset entfernen", 130, 22, "quiet")
        rm:SetPoint("BOTTOMRIGHT", -16, 16)
        rm:SetScript("OnClick", function(b)
            if b.armed and GetTime() - b.armed < 4 then
                b.armed = nil; b:SetText("Preset entfernen")
                ns.Print(string.format("Preiswache: %d Preset-Einträge entfernt, eigene bleiben.", P.Remove()))
                P.Refresh()
                if G.UI and G.UI.panel and G.UI.panel:IsVisible() then G.UI:Refresh() end
            else
                b.armed = GetTime(); b:SetText("Sicher? Nochmal")
            end
        end)
        f.rm = rm
        P.f = f
    end
    f:Show()
    P.Refresh()
end

function P.Keys()
    local k = {}
    for _, cb in ipairs(P.f and P.f.toggles or {}) do if cb:GetChecked() then k[cb.key] = true end end
    return k
end

function P.Refresh()
    local f = P.f
    if not f then return end
    local n = P.Count(P.Keys())
    local pct = tonumber(f.pct:GetText()) or 60
    f.info:SetText(string.format("%d Einträge ausgewählt · gekauft wird, was höchstens %d %% vom Marktwert kostet.\n"
        .. "Viele Einträge = eine Sniper-Runde dauert länger (grob 1 s je Gegenstand).%s", n, pct,
        P.Installed() > 0 and ("\nSchon in der Wache: " .. P.Installed() .. " Preset-Einträge (werden auf den neuen Prozentwert gesetzt).") or ""))
end
