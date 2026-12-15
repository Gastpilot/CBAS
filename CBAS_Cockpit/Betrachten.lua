-- CBAS (Craphunts Blacklisted Addon Suite) - Betrachten-Fenster erweitert (2.74.0)
-- Spielerwunsch: "beim Inspizieren anderer will ich die gleichen Details wie bei meinem eigenen Char."
-- Echte Charakterwerte (Angriffskraft, Krit-Chance ...) gibt das Spiel fuer fremde Spieler nicht heraus.
-- Was geht: Werte aus der Ausruestung zusammengezaehlt, Itemlevel (Schnitt und je Teil), fehlende
-- Verzauberungen und - falls der Client sie liefert - die Talentverteilung.
-- Seitenleiste rechts am Betrachten-Fenster + kleine Zahlen/Warnzeichen auf den Item-Plaetzen.
-- Nur lesen: Blizzards Fenster wird nicht veraendert, nur ergaenzt (HookScript).
local ADDON = ...
local ns = _G.CBAS            -- Kern-Namensraum! "..." waere hier der private Speicher von CBAS_Cockpit (2.74.3)
local S = ns.S

local IP = {}
ns.InspectPlus = IP

function IP.On() return ns.db and ns.db.settings and ns.db.settings.inspectPlus ~= false end

-- Plaetze: Slot-ID -> Name des Blizzard-Knopfs (Inspect<Name>) und deutscher Name
IP.SLOTS = {
    { 1, "HeadSlot", "Kopf" }, { 2, "NeckSlot", "Hals" }, { 3, "ShoulderSlot", "Schultern" }, { 4, "ShirtSlot", "Hemd" },
    { 5, "ChestSlot", "Brust" }, { 6, "WaistSlot", "Taille" }, { 7, "LegsSlot", "Beine" }, { 8, "FeetSlot", "Füße" },
    { 9, "WristSlot", "Handgelenke" }, { 10, "HandsSlot", "Hände" }, { 11, "Finger0Slot", "Ring 1" }, { 12, "Finger1Slot", "Ring 2" },
    { 13, "Trinket0Slot", "Schmuck 1" }, { 14, "Trinket1Slot", "Schmuck 2" }, { 15, "BackSlot", "Umhang" },
    { 16, "MainHandSlot", "Waffenhand" }, { 17, "SecondaryHandSlot", "Schildhand" }, { 18, "RangedSlot", "Distanz" },
    { 19, "TabardSlot", "Wappenrock" },
}
IP.SLOTNAME = {}
for _, s in ipairs(IP.SLOTS) do IP.SLOTNAME[s[1]] = s[3] end

-- Diese Plaetze sollten in Classic eine Verzauberung haben (Kopf/Beine/Schultern = Ruf-Zauber, bewusst nicht)
IP.ENCHANT = { [5] = true, [8] = true, [9] = true, [10] = true, [15] = true, [16] = true }
IP.OFFHAND_ENCH = { INVTYPE_SHIELD = true, INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true }

-- Reihenfolge der Werte: Grundwerte zuerst, dann Ruestung, Rest alphabetisch
IP.ORDER = { ITEM_MOD_STRENGTH_SHORT = 1, ITEM_MOD_AGILITY_SHORT = 2, ITEM_MOD_STAMINA_SHORT = 3, ITEM_MOD_INTELLECT_SHORT = 4,
    ITEM_MOD_SPIRIT_SHORT = 5, RESISTANCE0_NAME = 6 }
IP.FALLBACK = { ITEM_MOD_STRENGTH_SHORT = "Stärke", ITEM_MOD_AGILITY_SHORT = "Beweglichkeit", ITEM_MOD_STAMINA_SHORT = "Ausdauer",
    ITEM_MOD_INTELLECT_SHORT = "Intelligenz", ITEM_MOD_SPIRIT_SHORT = "Willenskraft", RESISTANCE0_NAME = "Rüstung" }

function IP.StatLabel(key)
    local g = rawget(_G, key)
    if type(g) == "string" and g ~= "" then return g end
    if IP.FALLBACK[key] then return IP.FALLBACK[key] end
    return (tostring(key):gsub("^ITEM_MOD_", ""):gsub("_SHORT$", ""):gsub("_", " "):lower():gsub("^%l", string.upper))
end

local function ItemLevel(link)
    if C_Item and C_Item.GetDetailedItemLevelInfo then
        local ok, v = pcall(C_Item.GetDetailedItemLevelInfo, link)
        if ok and tonumber(v) and v > 0 then return v end
    end
    if GetDetailedItemLevelInfo then
        local ok, v = pcall(GetDetailedItemLevelInfo, link)
        if ok and tonumber(v) and v > 0 then return v end
    end
    if GetItemInfo then
        local ok, _, _, _, v = pcall(GetItemInfo, link)
        if ok and tonumber(v) and v > 0 then return v end
    end
end
IP.ItemLevel = ItemLevel

local function EquipLoc(link)
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not f then return nil end
    local ok, _, _, _, loc = pcall(f, link)
    if ok and type(loc) == "string" then return loc end
end

local function Stats(link)
    local f = (C_Item and C_Item.GetItemStats) or GetItemStats
    if not f then return nil end
    local ok, t = pcall(f, link)
    if ok and type(t) == "table" then return t end
end

-- Verzauberung aus dem Link: item:ID:ENCHANT:...
function IP.EnchantID(link)
    if type(link) ~= "string" then return nil end
    local e = link:match("item:%-?%d+:(%-?%d*)")
    return tonumber(e or "") or 0
end

-- Alles aus der Ausruestung einer Einheit lesen. Rueckgabe-Tabelle:
-- { items = {[slot]={link,ilvl,missing}}, avg, n, stats = {{key,label,v}}, missing = {Namen}, pending = bool }
function IP.Scan(unit)
    local r = { items = {}, stats = {}, missing = {}, n = 0 }
    if not (unit and GetInventoryItemLink) then return r end
    local class
    if UnitClass then class = S(select(2, UnitClass(unit))) end
    local sum, cnt, twoHand = 0, 0, false
    local tot = {}
    for _, s in ipairs(IP.SLOTS) do
        local slot = s[1]
        local ok, link = pcall(GetInventoryItemLink, unit, slot)
        link = ok and S(link) or nil
        if link then
            local it = { link = link, ilvl = ItemLevel(link) }
            local loc = EquipLoc(link)
            if slot ~= 4 and slot ~= 19 then
                if it.ilvl then sum, cnt = sum + it.ilvl, cnt + 1 else r.pending = true end
                if slot == 16 and loc == "INVTYPE_2HWEAPON" then twoHand = true end
            end
            local need = IP.ENCHANT[slot] or (slot == 17 and loc and IP.OFFHAND_ENCH[loc])
                or (slot == 18 and class == "HUNTER" and loc ~= "INVTYPE_THROWN" and loc ~= "INVTYPE_RELIC")
            if need and IP.EnchantID(link) == 0 then
                it.missing = true
                r.missing[#r.missing + 1] = s[3]
            end
            local st = Stats(link)
            if st then
                for k, v in pairs(st) do
                    if type(v) == "number" and v ~= 0 then tot[k] = (tot[k] or 0) + v end
                end
            else
                r.pending = true
            end
            r.items[slot] = it
            r.n = r.n + 1
        end
    end
    -- Schnitt wie Blizzard: 16 Plaetze (ohne Hemd/Wappenrock), Zweihaender zaehlt doppelt
    if cnt > 0 then
        if twoHand and not r.items[17] then sum, cnt = sum + (r.items[16].ilvl or 0), cnt + 1 end
        r.avg = sum / math.max(cnt, 16)
        r.avgItems = sum / cnt
    end
    if C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel then
        local ok, v = pcall(C_PaperDollInfo.GetInspectItemLevel, unit)
        v = ok and S(v)
        if tonumber(v) and v > 0 then r.blizz = v end
    end
    for k, v in pairs(tot) do r.stats[#r.stats + 1] = { key = k, label = IP.StatLabel(k), v = v } end
    table.sort(r.stats, function(a, b)
        local oa, ob = IP.ORDER[a.key] or 99, IP.ORDER[b.key] or 99
        if oa ~= ob then return oa < ob end
        return a.label < b.label
    end)
    r.talents = IP.Talents()
    return r
end

-- Talentverteilung beim Inspizieren (nur wenn der Client sie hergibt)
function IP.Talents()
    if not (GetNumTalentTabs and GetTalentTabInfo) then return nil end
    local ok, n = pcall(GetNumTalentTabs, true)
    if not ok or not tonumber(n) or n < 1 or n > 4 then return nil end
    local out, any = {}, false
    for i = 1, n do
        local r = { pcall(GetTalentTabInfo, i, true) }
        if not r[1] then return nil end
        local name, pts
        if type(r[2]) == "number" then name, pts = r[3], r[6] else name, pts = r[2], r[4] end
        if type(name) ~= "string" or not tonumber(pts) then return nil end
        if pts > 0 then any = true end
        out[#out + 1] = { name = name, pts = pts }
    end
    return any and out or nil
end

---------------------------------------------------------------------------
-- Anzeige
---------------------------------------------------------------------------
local ROW_H = 15

function IP.Create()
    if IP.panel then return IP.panel end
    local fr = _G.InspectFrame
    if not fr then return nil end
    local T = ns.T
    local f = CreateFrame("Frame", "CBASInspectPanel", fr)
    f:SetWidth(200)
    f:SetPoint("TOPLEFT", fr, "TOPRIGHT", 2, 0)
    f:SetPoint("BOTTOMLEFT", fr, "BOTTOMRIGHT", 2, 0)
    if T and T.Box then T.Box(f, { 0.055, 0.06, 0.075, 0.96 }, T.C.line) end
    f:SetFrameLevel((fr:GetFrameLevel() or 1) + 5)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 10, -10)
    title:SetPoint("TOPRIGHT", -10, -10)
    if title.SetJustifyH then title:SetJustifyH("LEFT") end
    f.title = title
    f.rows = {}
    f:SetScript("OnSizeChanged", function() IP.Render() end)
    IP.panel = f
    return f
end

local function Row(i)
    local f = IP.panel
    local r = f.rows[i]
    if r then return r end
    r = {}
    r.l = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.r = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.l:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -30 - (i - 1) * ROW_H)
    r.r:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -30 - (i - 1) * ROW_H)
    if r.l.SetJustifyH then r.l:SetJustifyH("LEFT"); r.r:SetJustifyH("RIGHT") end
    r.l:SetWidth(150)
    f.rows[i] = r
    return r
end

-- Zeilen fuer die Seitenleiste: { left, right } oder { left } (Ueberschrift: head=true)
function IP.Lines(r)
    local H = ns.T and ns.T.HEX or { dim = "", ok = "", bad = "", accent = "" }
    local L = {}
    local function add(a, b, head) L[#L + 1] = { a, b, head = head } end
    if r.n == 0 then add(H.dim .. "Keine Ausrüstung gelesen – näher rangehen und neu betrachten.|r") return L end
    add("ITEMLEVEL", nil, true)
    local avg = r.blizz or r.avg
    add("Ø Itemlevel", avg and string.format("%.1f", avg) or "…")
    if r.avgItems and r.avg and math.abs(r.avgItems - r.avg) >= 0.5 then add(H.dim .. "Ø der angelegten Teile|r", string.format("%.1f", r.avgItems)) end
    add(H.dim .. "Teile angelegt|r", tostring(r.n))
    if r.talents then
        add(" ")
        add("TALENTE", nil, true)
        local t = {}
        for _, x in ipairs(r.talents) do t[#t + 1] = tostring(x.pts) end
        add(table.concat(t, " / "))
        for _, x in ipairs(r.talents) do if x.pts > 0 then add(H.dim .. x.name .. "|r", tostring(x.pts)) end end
    end
    add(" ")
    add("VERZAUBERUNGEN", nil, true)
    if #r.missing == 0 then add(H.ok .. "Alles verzaubert|r")
    else
        for _, n in ipairs(r.missing) do add(H.bad .. n .. "|r", H.bad .. "fehlt|r") end
    end
    add(" ")
    add("WERTE AUS AUSRÜSTUNG", nil, true)
    if #r.stats == 0 then add(H.dim .. (r.pending and "wird geladen …" or "keine") .. "|r") end
    for _, s in ipairs(r.stats) do add(s.label, "+" .. tostring(s.v)) end
    add(H.dim .. "ohne Verzauberungen, Sets und Buffs|r")
    return L
end

function IP.Render()
    local f = IP.panel
    if not (f and f:IsShown() and IP.data) then return end
    local T = ns.T
    f.title:SetText((T and T.HEX.accent or "") .. "CBAS|r  " .. (IP.data.name or ""))
    local lines = IP.Lines(IP.data)
    local h = f:GetHeight() or 0
    local maxRows = math.max(3, math.floor(((h > 0 and h or 420) - 40) / ROW_H))
    local n = math.min(#lines, maxRows)
    for i = 1, n do
        local x, r = lines[i], Row(i)
        local txt = x[1]
        if i == maxRows and #lines > maxRows then txt = (T and T.HEX.dim or "") .. "… (" .. (#lines - maxRows + 1) .. " weitere)|r"; x = { txt } end
        if x.head then
            r.l:SetText(T and T.Upper and T.Upper(txt) or txt)
            if r.l.SetTextColor and T then r.l:SetTextColor(T.C.accent[1], T.C.accent[2], T.C.accent[3]) end
        else
            r.l:SetText(txt)
            if r.l.SetTextColor then r.l:SetTextColor(1, 1, 1) end
        end
        r.r:SetText(x[2] or "")
        r.l:Show(); r.r:Show()
    end
    for i = n + 1, #f.rows do f.rows[i].l:Hide(); f.rows[i].r:Hide() end
end

-- kleine Zahl + rotes Zeichen auf den Item-Plaetzen
local marks = setmetatable({}, { __mode = "k" })
function IP.Mark()
    for _, s in ipairs(IP.SLOTS) do
        local b = rawget(_G, "Inspect" .. s[2])
        if type(b) == "table" and b.CreateFontString then
            local m = marks[b]
            if not m then
                m = { il = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall"), ex = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall") }
                m.il:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 2)
                m.ex:SetPoint("TOPRIGHT", b, "TOPRIGHT", -2, -1)
                m.ex:SetText("|cffff5555!|r")
                marks[b] = m
            end
            local it = IP.On() and IP.data and IP.data.items[s[1]]
            if it and it.ilvl and s[1] ~= 4 and s[1] ~= 19 then m.il:SetText(tostring(it.ilvl)); m.il:Show() else m.il:Hide() end
            if it and it.missing then m.ex:Show() else m.ex:Hide() end
        end
    end
end

function IP.Refresh()
    local fr = _G.InspectFrame
    if not (fr and fr:IsShown()) then return end
    if not IP.On() then
        if IP.panel then IP.panel:Hide() end
        IP.data = nil
        IP.Mark()
        return
    end
    local unit = rawget(fr, "unit") or "target"
    if not (UnitExists and UnitExists(unit)) then return end
    local data = IP.Scan(unit)
    data.name = S(UnitName(unit))
    IP.data = data
    local f = IP.Create()
    if f then f:Show() end
    IP.Render()
    IP.Mark()
    -- Item-Daten kommen manchmal erst nach dem Inspizieren: zweimal nachfassen
    if data.pending and (IP.tries or 0) < 2 then
        IP.tries = (IP.tries or 0) + 1
        ns.After("Betrachten", 0.6 * IP.tries, function() pcall(IP.Refresh) end)
    end
end

-- gedrosselt (GET_ITEM_INFO_RECEIVED kann viele Male feuern)
function IP.Soon()
    if IP.soon then return end
    IP.soon = true
    ns.After("Betrachten", 0.3, function() IP.soon = nil; pcall(IP.Refresh) end)
end

function IP.Hook()
    local fr = _G.InspectFrame
    if IP.hooked or not fr then return end
    IP.hooked = true
    fr:HookScript("OnShow", function() IP.tries = 0; IP.Soon() end)
    fr:HookScript("OnHide", function() IP.data = nil end)
    if fr:IsShown() then IP.Soon() end
end

function IP.SetEnabled(v)
    if v then ns.db.settings.inspectPlus = nil else ns.db.settings.inspectPlus = false end
    pcall(IP.Refresh)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "INSPECT_READY", "GET_ITEM_INFO_RECEIVED", "UNIT_INVENTORY_CHANGED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
if ns.TimeFrame then ns.TimeFrame(ev, "Betrachten") end
ev:SetScript("OnEvent", function(_, event, a1)
    if ns.Off and ns.Off(event) then return end
    if event == "PLAYER_LOGIN" or (event == "ADDON_LOADED" and a1 == "Blizzard_InspectUI") then
        pcall(IP.Hook)
        return
    end
    local fr = _G.InspectFrame
    if not (fr and fr:IsShown() and IP.On()) then return end
    if event == "INSPECT_READY" then
        local unit = rawget(fr, "unit") or "target"
        if a1 and UnitGUID and S(UnitGUID(unit)) ~= S(a1) then return end
        IP.tries = 0
        IP.Soon()
    elseif event == "UNIT_INVENTORY_CHANGED" then
        if a1 == (rawget(fr, "unit") or "target") then IP.Soon() end
    else
        IP.Soon()
    end
end)
