-- CBAS - Flipper > Preiswache: Presets
-- "Raid-Mats": alle Materialien fuer raidrelevante Consumables in WoW Forever (Stand 11.12.2026).
-- Rezepte: Forever-Client 1.60.1 (Alchemie, Erste Hilfe, Kochen, Verzauberkunst, Schmiedekunst,
-- Ingenieurskunst). Nur handelbare Materialien - Haendlerware (Phiolen, Gewuerze, Tau) fehlt bewusst.
-- Hoechstpreis = Prozent vom Marktwert (wandert mit dem Markt), fuer jedes Teil einzeln aenderbar.
local ADDON, ns = ...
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
        f:SetSize(460, 420)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        if f.title and f.title.SetText then f.title:SetText("Preset: Raid-Mats") end
        local intro = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        intro:SetPoint("TOPLEFT", 16, -32)
        intro:SetWidth(428)
        intro:SetJustifyH("LEFT")
        intro:SetText("Alle handelbaren Materialien für raidrelevante Consumables in WoW Forever: Natur-Fläschchen und klassische Fläschchen, "
            .. "Elixiere, Tränke (auch Schutztränke für Onyxia), Öle, Wetzsteine, Sprengstoff, Verbände und Buff-Essen. "
            .. T.HEX.dim .. "Händlerware wie Phiolen und Gewürze fehlt.|r")
        f.toggles = {}
        local y = -96
        for i, g in ipairs(P.GROUPS) do
            local cb = T.Toggle(f, string.format("%s (%d)", g.name, #g.items), g.desc, function() P.Refresh() end, 420)
            cb:SetPoint("TOPLEFT", 18, y)
            cb:SetChecked(true)
            cb.key = g.key
            f.toggles[i] = cb
            y = y - cb.rowHeight
        end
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
        f.info:SetWidth(424)
        f.info:SetJustifyH("LEFT")
        local add = T.Button(f, "In die Wache legen", 180, 26, "primary")
        add:SetPoint("BOTTOMLEFT", 16, 14)
        add:SetScript("OnClick", function()
            local keys, pct = P.Keys(), tonumber(f.pct:GetText())
            if not pct or pct < 1 or pct > 200 then ns.Print("Preset: Prozent bitte zwischen 1 und 200.") return end
            F.db().settings.guardPresetPct = pct
            local a, k = P.Apply(keys, pct)
            ns.Print(string.format("Preiswache: %d Raid-Mats eingetragen (Höchstpreis %d %% vom Marktwert)%s.", a, pct,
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
    f.info:SetText(string.format("%d Materialien ausgewählt · gekauft wird, was höchstens %d %% vom Marktwert kostet.\n"
        .. "Viele Einträge = eine Sniper-Runde dauert länger (grob 1 s je Gegenstand).%s", n, pct,
        P.Installed() > 0 and ("\nSchon in der Wache: " .. P.Installed() .. " Preset-Einträge (werden auf den neuen Prozentwert gesetzt).") or ""))
end
