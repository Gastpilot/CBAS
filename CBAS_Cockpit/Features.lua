-- CBAS Cockpit › Features (seit 2.66.0): alle Zusatz-Funktionen, die nicht in einem eigenen Fenster leben,
-- auf einer Seite – Flaggen, BG-Alarm (auch aufs Handy), Tooltip-Erweiterungen, Oberflaeche, Gildenfenster.
-- Jede Karte: Symbol, Name, eine Erklaerzeile, Schalter, bei Bedarf "Einstellungen ›".
-- Fehlt das Modul, das die Funktion liefert, sagt die Karte welches (statt eines toten Schalters).
-- Module koennen eigene Karten mit ns.Feature({ ... }) anmelden (siehe Core.lua).
local ADDON = ...
local ns = _G.CBAS
local FE = {}
ns.Features = FE

local CARD_H, GAP, TOP = 78, 8, -70
local unpack = unpack or table.unpack

local function S() return ns.db.settings end
local function T() return ns.T end
local function Hx(k) return ns.T.HEX[k] end

FE.GROUPS = { "Gilde", "Oberfläche", "Welt", "Chat", "Tooltips", "Alarm" }   -- klassenneutral: Klassen-Sachen gehoeren in ihren Reiter

-- Einstellungen eines Bereichs oeffnen (Kern-Einstellungen oder Reiter eines Moduls)
local function OpenSettings(cat)
    local St = ns.Settings
    if ns.db then ns.db.settings.lastSettingsCat = cat end
    local tab = St and St.TabId and St.TabId(cat)
    if tab and ns.Suite.byId and ns.Suite.byId[tab] then ns.Suite:Select(tab); return end
    if St and St.panel then pcall(St.SelectCat, cat) end
    ns.Suite:Select("settings")
end
FE.OpenSettings = OpenSettings

local function BG() return ns.BGAlarm and ns.BGAlarm.db() end

---------------------------------------------------------------------------
-- Die Karten. Felder: id, group, name, icon, desc, get(), set(v), need (Feld in ns), new,
-- more = Einstellungs-Bereich | { label, fn }, status() -> Text, dep() -> Text wenn gerade wirkungslos
---------------------------------------------------------------------------
FE.LIST = {
    -- Gilde (2.75.0 aufgeloest, seit 2.84.0 wieder da - Spieler: "ein neues Feature ins Cockpit unter Gilde")
    { id = "guildPlus", group = "Gilde", new = true, need = "GuildPlus",
      name = "Gildenfenster erweitert", icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01",
      desc = "Blizzards Mitgliederliste (J) zeigt pro Zeile kleine Symbole: Spec aus der Notiz, Berufe und Itemlevel. Der Tooltip nennt alles ausführlich. Rechtsklick auf ein Mitglied › „CBAS: Beruf eintragen“.",
      get = function() return S().guildPlus and true or false end,
      set = function(v) ns.GuildPlus.SetEnabled(v) end,
      more = { label = "Gildenfenster öffnen ›", fn = function() ns.GuildPlus.Open() end },
      status = function() return ns.GuildPlus.StatusText() end },
    { id = "guildShare", group = "Gilde", new = true, need = "GuildPlus",
      name = "Eigene Berufe in der Gilde teilen", icon = "Interface\\Icons\\INV_Letter_15",
      desc = "CBAS-Nutzer deiner Gilde sehen deine Berufe samt Stufe – und du ihre. Unsichtbare Addon-Nachricht an die Gilde, höchstens alle 10 Minuten, nichts im Chat.",
      get = function() return S().guildShare ~= false end,
      set = function(v) if v then S().guildShare = nil else S().guildShare = false end; if v then pcall(ns.GuildPlus.Share, true) end end,
      dep = function() if not S().guildPlus then return "Wirkt erst mit „Gildenfenster erweitert“." end end },
    { id = "guildLFG", group = "Gilde", new = true, need = "GuildGroups",
      name = "Gildies in Gruppensuche & Gruppe", icon = "Interface\\Icons\\INV_Misc_GroupLooking",
      desc = "Öffnest du die Gruppensuche (I oder LFGForever), steht rechts daneben, wer aus der Gilde sucht oder in einer Gruppe ist. Ohne CBAS bei den anderen: aus Gildenliste (Instanz), Chat, Suchergebnissen, OpenMap, DBM und deiner Gruppe.",
      get = function() return S().guildLFG ~= false end,
      set = function(v) ns.GuildGroups.SetEnabled(v) end,
      status = function() return ns.GuildGroups.StatusText() end },
    { id = "guildLFGChat", group = "Gilde", new = true, need = "GuildGroups",
      name = "Im Chat melden", icon = "Interface\\Icons\\INV_Misc_Note_04",
      desc = "Eine Zeile im Chatfenster (nur für dich), sobald sich in der Gilde eine Gruppe bildet (mit fehlenden Rollen und ob du passt) oder ein Gildie eine Gruppe sucht. Je Person höchstens alle 30 Minuten.",
      get = function() return S().guildLFGChat ~= false end,
      set = function(v) if v then S().guildLFGChat = nil else S().guildLFGChat = false end end,
      dep = function() if S().guildLFG == false then return "Wirkt erst mit „Gildies in Gruppensuche & Gruppe“." end end },
    { id = "guildLFGSound", group = "Gilde", new = true, need = "GuildGroups",
      name = "Ton, wenn du in eine Gruppe passt", icon = "Interface\\Icons\\Ability_Warrior_RallyingCry",
      desc = "Bildet sich in der Gilde eine Gruppe, die genau deine Rolle sucht (Tank/Heal/DD – wie in der Gruppensuche angehakt, sonst nach Klasse), spielt CBAS den Bereitschafts-Ton.",
      get = function() return S().guildLFGSound ~= false end,
      set = function(v) if v then S().guildLFGSound = nil else S().guildLFGSound = false end end,
      dep = function() if S().guildLFG == false or S().guildLFGChat == false then return "Wirkt erst mit „Gildies in Gruppensuche & Gruppe“ und „Im Chat melden“." end end },
    { id = "guildLFGShare", group = "Gilde", new = true, need = "GuildGroups",
      name = "Eigenen Gruppenstatus teilen", icon = "Interface\\Icons\\INV_Misc_GroupNeedMore",
      desc = "Zugabe, falls ein Gildie doch CBAS hat: er sieht, ob du eingetragen oder in einer Gruppe bist. Unsichtbare Addon-Nachricht, nur bei Änderungen, nichts im Chat.",
      get = function() return S().guildLFGShare ~= false end,
      set = function(v) ns.GuildGroups.SetShare(v) end,
      dep = function() if S().guildLFG == false then return "Wirkt erst mit „Gildies in Gruppensuche & Gruppe“." end end },
    -- Chat
    { id = "chatCopy", group = "Chat", new = true, need = "ChatCopy",
      name = "Chat kopieren", icon = "Interface\\Buttons\\UI-GuildButton-PublicNote-Up",
      desc = "Kleiner Knopf oben rechts in jedem Chatfenster: öffnet den Verlauf als Text zum Markieren und Kopieren (Strg+C). Auch per /crap kopieren.",
      get = function() return S().chatCopy ~= false end,
      set = function(v) ns.ChatCopy.SetEnabled(v) end },
    { id = "chatShort", group = "Chat", new = true, need = "ChatShort",
      name = "Kurze Kanalnamen", icon = "Interface\\Icons\\INV_Misc_Note_02",
      desc = "[1. Allgemein] statt [1. Allgemein - Zone] (außerhalb von Instanzen). Kürzel wie [R]/[W] gibt es nicht mehr – sie haben den Chat in Instanzen blockiert.",
      get = function() return S().chatShort ~= false end,
      set = function(v) ns.ChatShort.SetEnabled(v) end },
    { id = "chatFlags", group = "Chat", need = "ChatFlags",
      name = "Länderflaggen im Chat", icon = "Interface\\AddOns\\CBAS\\Flags\\de",
      desc = "Vor jedem Spielernamen steht die Flagge seines Landes, sobald CBAS es kennt. Englisch wird als EN gekennzeichnet.",
      get = function() return S().chatFlags ~= false end,
      set = function(v) S().chatFlags = v and true or false; if ns.ChatFlags and ns.ChatFlags.UpdateSettings then pcall(ns.ChatFlags.UpdateSettings) end end,
      more = "chat" },
    { id = "lfgInfo", group = "Chat", need = "ChatFlags",
      name = "CBAS-Infos in der Gruppensuche", icon = "Interface\\Icons\\INV_Misc_GroupLooking",
      desc = "Unter jedem Eintrag in der Gruppensuche (Blizzard und LFGForever): Warnstufe, Sprachen, Gilden, Geier-Zahlen, gemeinsame Runs.",
      get = function() return S().lfgInfo ~= false end,
      set = function(v) S().lfgInfo = v and true or false; if ns.LFGInfo then pcall(ns.LFGInfo.RefreshRows) end end,
      more = "chat" },
    { id = "lfgFlags", group = "Chat", need = "ChatFlags",
      name = "Flaggen in der Gruppensuche", icon = "Interface\\AddOns\\CBAS\\Flags\\gb",
      desc = "In jeder Ergebniszeile links neben den Rollen: Flagge des Spielers bzw. der Gruppe. ? = Sprache noch unbekannt.",
      get = function() return S().lfgFlags ~= false end,
      set = function(v) S().lfgFlags = v and true or false; if ns.LFGInfo then pcall(ns.LFGInfo.OnResults) end end,
      more = "chat" },
    { id = "lfgBadges", group = "Chat", need = "ChatFlags",
      name = "Warn-Symbole in der Gruppensuche", icon = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
      desc = "Rot = Blacklist, markiert oder Geier · gelb = fragwürdiger Bedarf. Streifen links, Symbol rechts oben, Zahl = wie viele Spieler.",
      get = function() return S().lfgBadges ~= false end,
      set = function(v) S().lfgBadges = v and true or false; if ns.LFGInfo then pcall(ns.LFGInfo.RefreshRows) end end,
      more = "chat" },
    -- Tooltips
    { id = "tooltip", group = "Tooltips",
      name = "Gildeninfo im Spieler-Tooltip", icon = "Interface\\Icons\\INV_Misc_Note_01",
      desc = "Beim Überfahren eines Spielers: Leistung und Loot-System seiner Gilde, deine Notizen, Land.",
      get = function() return S().tooltip and true or false end,
      set = function(v) S().tooltip = v and true or false end },
    { id = "mobRep", group = "Tooltips",
      name = "Ruf im Mob-Tooltip", icon = "Interface\\Icons\\Achievement_Reputation_01",
      desc = "CBAS lernt bei jedem Kill, ob und wie viel Ruf ein Mob bringt – und ab welchem Rang nicht mehr. Steht dann im Tooltip, z. B. „Ruf: +5 Holzschlundfeste“.",
      get = function() return S().mobRep ~= false end,
      set = function(v) if v then S().mobRep = nil else S().mobRep = false end end },
    { id = "flipTooltip", group = "Tooltips", need = "Flip",
      name = "Flip-Info im Gegenstands-Tooltip", icon = "Interface\\Icons\\INV_Misc_Coin_02",
      desc = "AH- und Händler-Gewinn direkt beim Überfahren eines Gegenstands.",
      get = function() return S().flipTooltip ~= false end,
      set = function(v) S().flipTooltip = v and true or false end,
      more = "flipper" },
    -- Alarm
    { id = "bgAlarm", group = "Alarm", need = "BGAlarm",
      name = "BG-Alarm", icon = "Interface\\Icons\\Ability_Warrior_BattleShout",
      desc = "Ist die Battleground- oder Arena-Einladung da: Ton alle 3 s, blinkendes WoW-Symbol in der Taskleiste und großer Text mit Restzeit. CBAS nimmt nie selbst an.",
      get = function() return BG() and BG().on and true or false end,
      set = function(v) if BG() then BG().on = v end end,
      more = "bgalarm" },
    { id = "bgPhone", group = "Alarm", need = "BGAlarm",
      name = "BG-Alarm aufs Handy", icon = "Interface\\Icons\\INV_Misc_EngGizmos_20",
      desc = "Bei der Einladung macht CBAS einen Screenshot. Läuft auf dem PC Extras\\BG-Alarm-starten.bat, kommt eine Push-Nachricht über die App ntfy aufs Handy.",
      get = function() return BG() and BG().shot and true or false end,
      set = function(v) if BG() then BG().shot = v end end,
      more = { label = "Einrichten ›", fn = function() OpenSettings("bgalarm") end },
      dep = function() if BG() and not BG().on then return "Wirkt erst mit „BG-Alarm“." end end },
    { id = "layerChat", group = "Alarm",
      name = "Layerwechsel im Chat melden", icon = "Interface\\Icons\\Spell_Arcane_PortalDalaran",
      desc = "Eine Zeile im Chatfenster, wenn du den Layer wechselst. Der aktuelle Layer steht ohnehin oben in jedem CBAS-Fenster.",
      get = function() return S().layerChat and true or false end,
      set = function(v) S().layerChat = v and true or false end,
      more = "layer" },
    -- Oberflaeche
    -- (2.75.0) Kaufhilfe am AH -> Flipper › Einstellungen, Can-I-have-it beim Wuerfelfenster -> Geierwacht › Einstellungen:
    -- Modul-Sachen gehoeren in ihr Modul, nicht ins Cockpit (Spieler, 15.12.2026)
    { id = "inspectPlus", group = "Oberfläche", new = true, need = "InspectPlus",
      name = "Betrachten-Fenster erweitert", icon = "Interface\\Icons\\INV_Misc_Spyglass_02",
      desc = "Beim Betrachten anderer Spieler: Seitenleiste mit Ø-Itemlevel, Talentverteilung, fehlenden Verzauberungen und den zusammengezählten Werten der Ausrüstung. Auf jedem Platz steht das Itemlevel, ein rotes ! zeigt eine fehlende Verzauberung.",
      get = function() return S().inspectPlus ~= false end,
      set = function(v) ns.InspectPlus.SetEnabled(v) end },
    { id = "anim", group = "Oberfläche",
      name = "Ansichten animiert aufbauen", icon = "Interface\\Icons\\Spell_Arcane_Blink",
      desc = "Beim Öffnen einer Ansicht blenden die Bereiche von oben nach unten ein. Aus = sofort alles da.",
      get = function() return not S().noAnim end,
      set = function(v) S().noAnim = (not v) and true or nil end },
    { id = "minimap", group = "Oberfläche",
      name = "Minimap-Knopf", icon = "Interface\\AddOns\\CBAS\\Media\\Unicorn",
      desc = "Das Einhorn am Kartenrand: Linksklick öffnet CBAS, Rechtsklick zeigt das Schnellmenü.",
      get = function() return not S().minimapHide end,
      set = function(v) if ns.Standards then ns.Standards.SetMinimap(v) end end },
    { id = "mmRing", group = "Oberfläche",
      name = "Minimap-Knöpfe ohne goldene Ringe", icon = "Interface\\Icons\\INV_Misc_Map_01",
      desc = "Gilt für die Knöpfe aller Addons am Kartenrand (Questie, DBM, Details …). Nur Optik – Klicks bleiben gleich.",
      get = function() return not S().mmRing end,
      set = function(v) if ns.Standards then ns.Standards.SetRings(not v) end end },
}

-- Module koennen weitere Karten anmelden (ns.Feature im Kern)
function FE.All()
    local out = {}
    for _, f in ipairs(FE.LIST) do out[#out + 1] = f end
    for _, f in ipairs(ns.FEATURES or {}) do out[#out + 1] = f end
    return out
end

-- Modul fehlt? -> Name des Addons
function FE.Missing(f)
    if not f.need or ns[f.need] then return nil end
    local M = ns.MODNAME or {}
    local mod = M[f.need] or ({ GuildPlus = "CBAS_Cockpit", BGAlarm = "CBAS" })[f.need] or f.need
    return mod
end

function FE.IsOn(f)
    if FE.Missing(f) then return false end
    local ok, v = pcall(f.get)
    return ok and v and true or false
end

function FE.Set(f, v)
    if FE.Missing(f) then return end
    pcall(f.set, v and true or false)
    if ns.RefreshUI then pcall(ns.RefreshUI) end
end

function FE.Count()
    local on, all = 0, 0
    for _, f in ipairs(FE.All()) do
        if not FE.Missing(f) then
            all = all + 1
            if FE.IsOn(f) then on = on + 1 end
        end
    end
    return on, all
end

-- sichtbare Karten nach Filter
function FE.Visible(group)
    local out = {}
    for _, gname in ipairs(FE.GROUPS) do
        for _, f in ipairs(FE.All()) do
            if (f.group or "Oberfläche") == gname and (not group or group == gname) then out[#out + 1] = f end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Oberflaeche
---------------------------------------------------------------------------
local UI = { cards = {}, scroll = 0 }
FE.UI = UI

local function MakeCard(p)
    local Th, C = T(), T().C
    local c = Th.Card(p)
    c:SetHeight(CARD_H)
    local ic = c:CreateTexture(nil, "ARTWORK")
    ic:SetSize(30, 30)
    ic:SetPoint("TOPLEFT", 12, -12)
    c.icon = ic
    local name = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    name:SetPoint("TOPLEFT", 52, -10)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    c.name = name
    local badge = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    badge:SetPoint("LEFT", name, "RIGHT", 8, 0)
    badge:SetText("NEU")
    badge:SetTextColor(C.accentHi[1], C.accentHi[2], C.accentHi[3])
    c.badge = badge
    local desc = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    desc:SetPoint("TOPLEFT", 52, -28)
    desc:SetJustifyH("LEFT")
    desc:SetJustifyV("TOP")
    desc:SetHeight(26)
    desc:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    c.desc = desc
    local st = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    st:SetPoint("BOTTOMLEFT", 52, 8)
    st:SetJustifyH("LEFT")
    st:SetWordWrap(false)
    c.status = st
    local tg = Th.Toggle(c, "", nil, function(cb)
        local f = c.f
        if f then FE.Set(f, cb:GetChecked()); UI:Refresh() end
    end, 30)
    tg:SetPoint("TOPRIGHT", -14, -12)
    c.toggle = tg
    local more = Th.Button(c, "Einstellungen ›", 150, 18, "quiet")
    more:SetPoint("BOTTOMRIGHT", -8, 6)
    more:SetScript("OnClick", function()
        local f = c.f
        if not f or not f.more then return end
        if type(f.more) == "table" then pcall(f.more.fn) else OpenSettings(f.more) end
    end)
    c.more = more
    -- ganze Karte: Mausrad scrollt die Liste
    c:EnableMouseWheel(true)
    c:SetScript("OnMouseWheel", function(_, d) UI:Scroll(d) end)
    return c
end

function UI:Create(p)
    if self.panel then return end
    self.panel = p
    local Th, C = T(), T().C
    -- Filter-Chips
    self.chips = {}
    local x = 16
    local function chip(label, group)
        local ch = Th.Chip(p, label)
        ch:SetPoint("TOPLEFT", x, -36)
        ch.group = group
        ch:SetScript("OnClick", function(s) UI.group = s.group; UI.scroll = 0; UI:Refresh() end)
        x = x + ch:GetWidth() + 6
        self.chips[#self.chips + 1] = ch
    end
    chip("Alle", nil)
    for _, g in ipairs(FE.GROUPS) do chip(g, g) end
    local sum = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sum:SetPoint("TOPRIGHT", -20, -41)
    sum:SetJustifyH("RIGHT")
    self.sum = sum
    local more = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    more:SetPoint("BOTTOMRIGHT", -20, 10)
    more:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    self.moreHint = more
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, d) UI:Scroll(d) end)
    self.w, self.h = 860, 545
end

function UI:Scroll(d)
    self.scroll = math.max(0, (self.scroll or 0) - (d or 0))
    self:Refresh()
end

function UI:Layout(w, h)
    self.w, self.h = w or self.w, h or self.h
    self:Refresh()
end

function UI:Refresh()
    local p = self.panel
    if not p then return end
    for _, ch in ipairs(self.chips) do ch:SetChecked(ch.group == self.group) end
    local on, all = FE.Count()
    self.sum:SetText(string.format("%s%d|r von %d Features an", Hx("ok"), on, all))
    local list = FE.Visible(self.group)
    local W = math.max(400, (self.w or 860) - 32)
    local cols = W >= 760 and 2 or 1
    local cw = math.floor((W - GAP * (cols - 1)) / cols)
    local rowsFit = math.max(1, math.floor(((self.h or 545) + TOP - 24) / (CARD_H + GAP)))
    local totalRows = math.ceil(#list / cols)
    local maxScroll = math.max(0, totalRows - rowsFit)
    if self.scroll > maxScroll then self.scroll = maxScroll end
    local first = self.scroll * cols + 1
    local last = math.min(#list, first + rowsFit * cols - 1)
    local n = 0
    for i = first, last do
        n = n + 1
        local c = self.cards[n]
        if not c then c = MakeCard(p); self.cards[n] = c end
        self:Fill(c, list[i], cw)
        local k = n - 1
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", 16 + (k % cols) * (cw + GAP), TOP - math.floor(k / cols) * (CARD_H + GAP))
        c:SetWidth(cw)
        c:Show()
    end
    for k = n + 1, #self.cards do self.cards[k]:Hide() end
    if maxScroll > 0 then
        self.moreHint:SetText(string.format("Mausrad: weitere Features (%d/%d)", math.min(#list, last), #list))
    else
        self.moreHint:SetText("")
    end
end

function UI:Fill(c, f, cw)
    local C = T().C
    c.f = f
    c.icon:SetTexture(f.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    c.name:SetText(f.name or f.id)
    c.badge:SetShown(f.new and true or false)
    c.desc:SetWidth(cw - 52 - 60)
    c.desc:SetText(f.desc or "")
    c.status:SetWidth(cw - 52 - 170)
    local miss = FE.Missing(f)
    local isOn = FE.IsOn(f)
    if miss then
        c.toggle:Hide()
        c.status:SetText(Hx("warn") .. miss .. " ist aus|r" .. Hx("dim") .. " – unter AddOns einschalten|r")
        c.icon:SetDesaturated(true)
        c.name:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    else
        c.toggle:Show()
        c.toggle:SetChecked(isOn)
        c.icon:SetDesaturated(not isOn)
        c.name:SetTextColor(isOn and 1 or C.text[1], isOn and 1 or C.text[2], isOn and 1 or C.text[3])
        local txt
        local dep
        if f.dep then local okd, d = pcall(f.dep); dep = okd and d or nil end
        if isOn and type(dep) == "string" then
            txt = Hx("warn") .. dep .. "|r"
        elseif f.status then
            local ok, s = pcall(f.status)
            txt = ok and s or nil
        end
        if not txt then txt = isOn and (Hx("ok") .. "An|r") or (Hx("dim") .. "Aus|r") end
        c.status:SetText(txt)
    end
    -- Rahmen: an = pinker Rand
    if isOn then
        local a = C.accent
        T().Box(c, { a[1], a[2], a[3], 0.06 }, { a[1], a[2], a[3], 0.45 })
    else
        T().Box(c, C.card, C.line)
    end
    if f.more and not miss then
        c.more:SetText(type(f.more) == "table" and (f.more.label or "Öffnen ›") or "Einstellungen ›")
        c.more:Show()
    else
        c.more:Hide()
    end
end

ns.Suite:RegisterModule({
    id = "features",
    name = "Features",
    parent = "home",
    desc = "Alle Zusatz-Funktionen an einem Ort: Flaggen, BG-Alarm fürs Handy, Tooltip-Erweiterungen, Gildenfenster, Oberfläche",
    create = function(p) UI:Create(p) end,
    onShow = function() UI:Refresh() end,
    onResize = function(p, w, h) UI:Layout(w, h) end,
})
