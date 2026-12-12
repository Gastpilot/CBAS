-- CBAS Klassen-Basis: Ausruestungs-Ansicht (je Rolle: Rang, Ziel-Teil, Verzauberung, Gewinn)
-- (frueher Teil von Warri: TankUI.lua)
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local TK = ns.Tank
TK.UI = TK.UI or {}
local UI = TK.UI
local unpack = unpack or table.unpack

local function Small(p, font, r, g, b)
    local fs = p:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    if r then fs:SetTextColor(r, g, b) end
    return fs
end

-- Ausruestung
---------------------------------------------------------------------------
local G = {}
G.__index = G
local function NewGear(role)
    return setmetatable({ role = role }, G)
end
UI.NewGear = NewGear
UI.GEARS = UI.GEARS or {}     -- jede Klasse haengt ihre Ausruestungs-Ansichten an (Warri: tank, fury; Jaeger: hunter)
local QCOL = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000", "e6cc80", "00ccff" }

-- Spalten (Breiten zusammen = 820, per Ziehen an den Kanten verstellbar)
G.COLS = {
    { key = "slot",  title = "Platz",      w = 62,  font = "GameFontDisableSmall" },
    { key = "item",  title = "Getragen",   w = 166 },
    { key = "rank",  title = "Rang",       w = 54 },
    { key = "ilvl",  title = "St.",        w = 26 },
    { key = "ench",  title = "Verzauberung", w = 216 },
    { key = "bis",   title = "Ziel",       w = 194 },
    { key = "gain",  title = "Gewinn",     w = 58 },
    { key = "dur",   title = "Halt.",      w = 44 },
}
local COL_MIN, COL_X0 = 22, 8

function G:ColKey()
    local R = TK.ROLES[self.role]
    if R then return R.colKey or (self.role .. "cols") end
    return self.role == "fury" and "fcols" or "cols"
end
function G:Widths()
    local saved = TK.db()[self:ColKey()]
    local w = {}
    local sum, n = 0, #G.COLS
    for i, c in ipairs(G.COLS) do
        w[i] = (type(saved) == "table" and tonumber(saved[c.key])) or c.w
        sum = sum + w[i]
    end
    if math.abs(sum - 820) > 1 then for i, c in ipairs(G.COLS) do w[i] = c.w end end
    return w
end

-- alle Spalten neu setzen (Kopf, Kanten, Zeilen)
function G:Layout()
    local w = self:Widths()
    local x = COL_X0
    for i, c in ipairs(G.COLS) do
        local h = self.heads[i]
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", self.panel, "TOPLEFT", 16 + x, -58)
        h:SetWidth(w[i] - 4)
        for _, r in ipairs(self.rows) do
            local fs = r[c.key]
            fs:ClearAllPoints()
            fs:SetPoint("LEFT", r, "LEFT", x, 0)
            fs:SetWidth(w[i] - 4)
        end
        if c.key == "ench" then
            -- Mausfläche über der Verzauberung: was drauf ist, was empfohlen ist, Materialien
            for _, r in ipairs(self.rows) do
                if r.hitEnch then
                    r.hitEnch:ClearAllPoints()
                    r.hitEnch:SetPoint("TOPLEFT", r, "TOPLEFT", x, 0)
                    r.hitEnch:SetSize(w[i], 22)
                end
            end
        end
        if c.key == "bis" then
            -- Mausfläche über Ziel + Gewinn: zeigt das Ziel-Teil statt des getragenen
            local gw = w[i]
            for j = i + 1, #G.COLS do if G.COLS[j].key == "gain" then gw = gw + w[j] end end
            for _, r in ipairs(self.rows) do
                if r.hitBis then
                    r.hitBis:ClearAllPoints()
                    r.hitBis:SetPoint("TOPLEFT", r, "TOPLEFT", x, 0)
                    r.hitBis:SetSize(gw, 22)
                end
            end
        end
        x = x + w[i]
        local g = self.grips[i]
        if g then
            g:ClearAllPoints()
            g:SetPoint("TOPLEFT", self.panel, "TOPLEFT", 16 + x - 4, -54)
        end
    end
end

function G:Create(p)
    if self.panel then return end
    local me = self
    local role = self.role
    self.panel = p
    local T = ns.T
    local C = T.C
    local top = Small(p, "GameFontHighlightSmall", C.dim[1], C.dim[2], C.dim[3])
    top:SetPoint("TOPLEFT", 16, -38)
    top:SetPoint("RIGHT", -(#TK.FocusOrder(role) * 82 + 16), 0)
    local nf = #TK.FocusOrder(role)
    self.focusBtns = TK.FocusButtons(p, 828 + 16 - nf * 82 + 4, -34, 78, role)
    local R = TK.ROLES[role]
    self.top = top
    top:SetText("Rang = wo dein Teil in der Pre-BiS-Liste steht (– = nicht drin). Ziel = bestes Teil der Liste, das dir noch fehlt. Gewinn = Punkte der Ausrichtung mehr als jetzt. Quelle: " .. ((R and R.source) or (role == "fury" and TK.BIS_SOURCE_FURY or TK.BIS_SOURCE)) .. ".")
    top:SetWordWrap(true)
    self.heads, self.grips = {}, {}
    for i, c in ipairs(G.COLS) do
        local fs = Small(p, "GameFontNormalSmall", C.accentHi[1], C.accentHi[2], C.accentHi[3])
        fs:SetText(T.Upper((c.key == "stats" and R and R.statsTitle) or c.title))
        fs:SetWordWrap(false)
        self.heads[i] = fs
        if i < #G.COLS then
            -- Kante zwischen Spalte i und i+1: ziehen = links breiter, rechts schmaler
            local g = CreateFrame("Frame", nil, p)
            g:SetSize(8, 16 + #TK.SlotsFor(role) * 23)
            local lv = p.GetFrameLevel and p:GetFrameLevel()
            g:SetFrameLevel((type(lv) == "number" and lv or 1) + 20)
            local ln = g:CreateTexture(nil, "OVERLAY")
            ln:SetTexture(T.WHITE)
            ln:SetWidth(1)
            ln:SetPoint("TOP", 0, 0)
            ln:SetPoint("BOTTOM", 0, 0)
            ln:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0)
            g.ln = ln
            g:EnableMouse(true)
            g:SetScript("OnEnter", function(s)
                s.ln:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.8)
                GameTooltip:SetOwner(s, "ANCHOR_TOP")
                GameTooltip:SetText("Spaltenbreite", 1, 1, 1)
                GameTooltip:AddLine("Ziehen: „" .. c.title .. "“ breiter/schmaler. Doppelklick: alle Breiten zurücksetzen.", C.dim[1], C.dim[2], C.dim[3], true)
                GameTooltip:Show()
            end)
            local drag, lastDown
            g:SetScript("OnLeave", function(s)
                if not drag then s.ln:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0) end
                GameTooltip_Hide()
            end)
            g:SetScript("OnMouseDown", function(s, btn)
                if btn ~= "LeftButton" then return end
                local now = GetTime and GetTime() or 0
                if lastDown and now - lastDown < 0.35 then
                    TK.db()[me:ColKey()] = nil
                    lastDown = nil
                    me:Layout()
                    return
                end
                lastDown = now
                local w = me:Widths()
                local cx = GetCursorPosition and GetCursorPosition() or 0
                drag = { x = cx, a = w[i], b = w[i + 1], w = w }
                GameTooltip_Hide()
            end)
            g:SetScript("OnMouseUp", function(s)
                if not drag then return end
                local t = {}
                for k, col in ipairs(G.COLS) do t[col.key] = drag.w[k] end
                TK.db()[me:ColKey()] = t
                drag = nil
                if not (s.IsMouseOver and s:IsMouseOver()) then s.ln:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0) end
            end)
            g:SetScript("OnUpdate", function(s)
                local d = drag
                if not d then return end
                local cx = GetCursorPosition and GetCursorPosition() or d.x
                local sc = (s.GetEffectiveScale and tonumber(s:GetEffectiveScale())) or 1
                local dx = (cx - d.x) / sc
                dx = math.max(COL_MIN - d.a, math.min(d.b - COL_MIN, dx))
                d.w[i] = math.floor(d.a + dx + 0.5)
                d.w[i + 1] = d.a + d.b - d.w[i]
                local t = {}
                for k, col in ipairs(G.COLS) do t[col.key] = d.w[k] end
                TK.db()[me:ColKey()] = t
                me:Layout()
            end)
            self.grips[i] = g
        end
    end
    self.rows = {}
    for i = 1, #TK.SlotsFor(role) do
        local r = CreateFrame("Button", nil, p)
        r:SetSize(828, 22)
        r:SetPoint("TOPLEFT", 16, -74 - (i - 1) * 23)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetTexture(T.WHITE)
        bg:SetAllPoints()
        bg:SetVertexColor(1, 1, 1, i % 2 == 0 and 0.025 or 0)
        local rk = r:CreateTexture(nil, "ARTWORK")
        rk:SetTexture(T.WHITE)
        rk:SetWidth(3)
        rk:SetPoint("TOPLEFT")
        rk:SetPoint("BOTTOMLEFT")
        r.rk = rk
        for _, c in ipairs(G.COLS) do
            local fs = Small(r, c.font or "GameFontHighlightSmall")
            fs:SetWordWrap(false)
            r[c.key] = fs
        end
        local hb = CreateFrame("Frame", nil, r)
        hb:EnableMouse(true)
        hb:SetScript("OnEnter", function(s) me:TargetTip(s, r) end)
        hb:SetScript("OnLeave", GameTooltip_Hide)
        r.hitBis = hb
        local he = CreateFrame("Frame", nil, r)
        he:EnableMouse(true)
        he:SetScript("OnEnter", function(s) me:EnchTip(s, r) end)
        he:SetScript("OnLeave", GameTooltip_Hide)
        r.hitEnch = he
        r:SetScript("OnEnter", function(s)
            if not s.r then return end
            GameTooltip:SetOwner(s, "ANCHOR_RIGHT")
            if s.r.link and GameTooltip.SetInventoryItem then
                GameTooltip:SetInventoryItem("player", s.r.slot.id)
            else
                GameTooltip:SetText(s.r.slot.name .. ": leer", 1, 1, 1)
            end
            local eb = TK.EnchRec(me.role, s.r.slot.id)
            if eb and not eb.none then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Verzauberung: " .. eb.short .. " (" .. eb.name .. ") – Maus auf die Spalte zeigt die Materialien", C.dim[1], C.dim[2], C.dim[3], true)
            elseif s.r.slot.tip then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Verzauberung (klassische Wahl): " .. s.r.slot.tip, C.dim[1], C.dim[2], C.dim[3], true)
            end
            local u = s.u
            local list = u and TK.ListFor(u.key, u.role)
            if list then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Pre-BiS-Liste " .. s.r.slot.name .. " (› = getragen):", C.accentHi[1], C.accentHi[2], C.accentHi[3])
                if u.rank == 0 then GameTooltip:AddLine("Dein Teil steht nicht in der Liste.", C.dim[1], C.dim[2], C.dim[3]) end
                for _, e in ipairs(list) do
                    local col = TK.RankColor(e[1])
                    local mark = (e[2] == u.id) and "› " or "   "
                    GameTooltip:AddDoubleLine(mark .. TK.RankText(e[1]) .. ": " .. TK.NameOf(e), TK.Src(e[4]), col[1], col[2], col[3], C.dim[1], C.dim[2], C.dim[3])
                end
                if u.cand then
                    GameTooltip:AddLine(" ")
                    if u.exact then
                        GameTooltip:AddLine(string.format("Ziel (%s): %s – %+d Punkte.", TK.FocusTable(u.role)[u.focus].name, TK.NameOf(u.cand), math.floor(u.gain + 0.5)), C.accentHi[1], C.accentHi[2], C.accentHi[3], true)
                        if u.focus ~= "wowhead" and u.focus ~= "wowtbc" then GameTooltip:AddLine((TK.ROLES[u.role] and TK.ROLES[u.role].capsText) or u.role == "fury" and "Bewertet bis zu deinen Caps (Treffer 8 %, Auto-Angriffe 27 %, Waffenkunde 6,5 %)." or "Bewertet bis zu deinen Caps (Verteidigung krit-immun, Treffer-Cap).", C.dim[1], C.dim[2], C.dim[3], true) end
                    elseif u.pending then
                        GameTooltip:AddLine("Ziel vorerst nach Wowhead-Reihenfolge – das Spiel lädt noch Werte der Listen-Teile.", C.dim[1], C.dim[2], C.dim[3], true)
                    elseif u.odd then
                        GameTooltip:AddLine("Ziel: " .. TK.NameOf(u.cand) .. ". Wowhead stuft es höher ein, aber aus den gelesenen Werten ergibt sich kein Plus – vermutlich fehlen Werte (z. B. „Anlegen:“-Effekte wie Verteidigung). Die Reihenfolge der Liste gilt.", C.warn[1], C.warn[2], C.warn[3], true)
                    else
                        GameTooltip:AddLine("Ziel: " .. TK.NameOf(u.cand) .. ". Den Gewinn zeigt CBAS, sobald das Spiel die Werte des Teils geladen hat.", C.dim[1], C.dim[2], C.dim[3], true)
                    end
                end
            end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", GameTooltip_Hide)
        self.rows[i] = r
    end
    self:Layout()
    local sum = Small(p, "GameFontHighlight")
    sum:SetPoint("TOPLEFT", 16, -74 - #TK.SlotsFor(role) * 23 - 8)
    sum:SetPoint("RIGHT", -16, 0)
    self.sum = sum
end

-- Tooltip über der Ziel-Spalte: das Ziel-Teil selbst (Werte aus dem Spiel), dazu Rang, Quelle, Gewinn
function G:TargetTip(owner, r)
    local u = r.u
    if not (u and u.cand and (u.rank or 0) < 5) then
        local f = r.GetScript and r:GetScript("OnEnter")
        if f then f(r) end
        return
    end
    local C = ns.T.C
    local e = u.cand
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local ok = e[2] and GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, e[2])
    if not ok then GameTooltip:SetText(TK.NameOf(e), 1, 1, 1) end
    GameTooltip:AddLine(" ")
    local slot = r.r and r.r.slot and r.r.slot.name or ""
    GameTooltip:AddLine("CBAS-Ziel " .. slot .. ": " .. TK.RankText(e[1]), C.accentHi[1], C.accentHi[2], C.accentHi[3])
    GameTooltip:AddDoubleLine("Quelle", TK.Src(e[4]), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
    GameTooltip:AddDoubleLine("Jetzt getragen", (r.r and r.r.link and r.r.name) or "leer", C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
    if u.exact then
        GameTooltip:AddDoubleLine("Gewinn", string.format("%+d Punkte", math.floor((u.gain or 0) + 0.5)), C.dim[1], C.dim[2], C.dim[3], 1, 1, 1)
    end
    GameTooltip:Show()
end

-- Tooltip über der Verzauberungs-Spalte
function G:EnchTip(owner, w)
    local r = w.r
    if not r then return end
    local C = ns.T.C
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(r.slot.name .. ": Verzauberung", 1, 1, 1)
    local es = TK.EnchState(r, self.role)
    if not r.link then
        GameTooltip:AddLine("Nichts angelegt.", C.dim[1], C.dim[2], C.dim[3])
    elseif r.enchant then
        local col = es.state == "best" and C.ok or (es.state == "alt" and C.text or C.warn)
        GameTooltip:AddDoubleLine("Drauf", es.text or ("vorhanden (Nr. " .. r.enchant .. ")"), C.dim[1], C.dim[2], C.dim[3], col[1], col[2], col[3])
        if es.state == "best" then GameTooltip:AddLine("Das ist die empfohlene Verzauberung.", C.ok[1], C.ok[2], C.ok[3])
        elseif es.state == "alt" then GameTooltip:AddLine("Das ist die günstigere Alternative.", C.dim[1], C.dim[2], C.dim[3]) end
    else
        GameTooltip:AddDoubleLine("Drauf", "nichts", C.dim[1], C.dim[2], C.dim[3], C.warn[1], C.warn[2], C.warn[3])
    end
    if es.best then
        GameTooltip:AddLine(" ")
        TK.EnchTipBlock(es.best, "Empfohlen")
        if es.alt then
            GameTooltip:AddLine(" ")
            TK.EnchTipBlock(es.alt, "Alternative")
        end
    elseif r.slot.tip then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Klassische Wahl: " .. r.slot.tip, C.dim[1], C.dim[2], C.dim[3], true)
    end
    if not r.slot.ench and not es.best then
        GameTooltip:AddLine("Für diesen Platz ist keine Verzauberung verfügbar.", C.dim[1], C.dim[2], C.dim[3])
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Quelle: " .. TK.ENCH_SRC, C.dim[1], C.dim[2], C.dim[3], true)
    GameTooltip:Show()
end

-- Zellentext Verzauberung: was drauf ist (grün = empfohlen) bzw. was fehlt
function G:EnchCell(r)
    local Hx = ns.T.HEX
    local es = TK.EnchState(r, self.role)
    local best = es.best
    if best and best.none then
        return r.enchant and (Hx.ok .. (es.text or "vorhanden") .. "|r") or (Hx.dim .. "keine VZ verfügbar|r")
    end
    if r.enchant then
        local t = es.text or "vorhanden"
        if es.state == "best" then return "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t " .. Hx.ok .. t .. "|r" end
        if es.state == "alt" then return Hx.text .. t .. "|r" .. (best and (Hx.dim .. " · besser " .. best.short .. "|r") or "") end
        if es.state == "unknown" then return Hx.ok .. t .. "|r" .. (best and (Hx.dim .. " · Ziel " .. best.short .. "|r") or "") end
        return Hx.warn .. t .. "|r" .. (best and (Hx.dim .. " · besser " .. best.short .. "|r") or "")
    end
    if not r.slot.ench and not best then return Hx.dim .. "keine VZ verfügbar|r" end
    local need = r.needEnchant or (best and r.slot.ench ~= "opt")
    local lead = need and (Hx.warn .. "fehlt|r") or (Hx.dim .. "optional|r")
    return lead .. (best and (Hx.dim .. " → |r" .. best.short) or "")
end

local function StatText(st, role)
    local t = {}
    local R = TK.ROLES[role]
    for _, k in ipairs((R and R.statOrder) or (role == "fury" and TK.STAT_ORDER_FURY or TK.STAT_ORDER)) do
        local v = st[k]
        if v and v ~= 0 then t[#t + 1] = TK.Num(v) .. " " .. TK.STAT_SHORT[k] end
    end
    return table.concat(t, " · ")
end

function G:Refresh()
    if not self.panel then return end
    local Hx = ns.T.HEX
    local role = self.role
    if role == "fury" and self.top and not TK.ROLES[role] then
        TK.SyncFury()
        self.top:SetText("Rang = wo dein Teil in der Liste steht (– = nicht drin). Ziel = nächstbesseres Teil der Liste, das dir noch fehlt. Quelle: " .. TK.BIS_SOURCE_FURY .. ".")
    end
    local rows, sum, missE, missO, repair = TK.Gear(role)
    local plan = TK.UpgradePlan(nil, role)
    for i, w in ipairs(self.rows) do
        local r = rows[i]
        w.r = r
        local u = plan.res[r.slot.id]
        w.u = u
        local rc = TK.RankColor(u and u.rank)
        w.rk:SetVertexColor(rc[1], rc[2], rc[3], 1)
        if u then
            -- Rang des getragenen Teils
            if u.rank > 0 then w.rank:SetText(TK.Hex(rc) .. TK.RankText(u.rank) .. "|r")
            elseif u.rank == 0 then w.rank:SetText(Hx.dim .. "–|r")
            else w.rank:SetText("") end
            -- Ziel + Gewinn
            if u.rank >= 5 then
                w.bis:SetText("|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t " .. Hx.ok .. "BiS erreicht|r")
                w.gain:SetText("")
            elseif u.cand then
                local cc = TK.RankColor(u.cand[1])
                w.bis:SetText(TK.Hex(cc) .. TK.NameOf(u.cand) .. "|r" .. Hx.dim .. " · " .. TK.Where(u.cand[4]) .. "|r")
                if u.exact then
                    w.gain:SetText(((u.gain or 0) >= 25 and Hx.accent or Hx.text) .. "+" .. math.floor(u.gain + 0.5) .. "|r")
                elseif u.odd then
                    w.gain:SetText(Hx.warn .. "?|r")
                else
                    w.gain:SetText(Hx.dim .. "lädt|r")
                end
            else
                w.bis:SetText(Hx.dim .. "–|r")
                w.gain:SetText("")
            end
        else
            w.rank:SetText("")
            w.bis:SetText("")
            w.gain:SetText("")
        end
        w.slot:SetText(r.slot.name)
        if r.link then
            local q = QCOL[r.quality or 1] or "ffffff"
            w.item:SetText("|cff" .. q .. r.name .. "|r")
            w.ilvl:SetText(r.ilvl and tostring(r.ilvl) or "")
            w.ench:SetText(self:EnchCell(r))
            if r.dur then
                local pc = math.floor(r.dur * 100 + 0.5)
                w.dur:SetText((pc < 10 and Hx.bad or (pc < 30 and Hx.warn or Hx.dim)) .. pc .. " %|r")
            else
                w.dur:SetText("")
            end
        else
            w.item:SetText(Hx.dim .. "leer|r")
            w.ilvl:SetText("")
            w.ench:SetText("")
            w.dur:SetText("")
        end
    end
    local top = plan.ups[1]
    local nxt = top and ("  ·  Größtes Upgrade: " .. Hx.accent .. TK.NameOf(top.cand) .. "|r" .. Hx.dim .. " (" .. TK.Where(top.cand[4]) .. ")|r") or ""
    local place = plan.places[1]
    local plc = place and ("  ·  Bester Fundort: " .. Hx.accent .. place.name .. "|r" .. Hx.dim .. " (" .. place.n .. (place.n == 1 and " Teil" or " Teile") .. ")|r") or ""
    TK.FocusRefresh()
    self.sum:SetText("Pre-BiS " .. plan.bis .. "/" .. plan.all .. "  ·  Ausrichtung: " .. TK.FocusTable(role)[plan.focus].name .. nxt .. plc .. "\n"
        .. TK.ProjText(plan.proj) .. "\n"
        .. "Summe aus Ausrüstung: " .. (StatText(sum, role) ~= "" and StatText(sum, role) or "–")
        .. "  ·  " .. (missE > 0 and (Hx.warn .. missE .. " Pflicht-Verzauberung(en) fehlen|r") or (Hx.ok .. "Alle Pflicht-Verzauberungen drauf|r"))
        .. (missO > 0 and (Hx.dim .. "  ·  " .. missO .. " optionale offen (Kopf/Schultern/Beine)|r") or "")
        .. (repair and repair < 0.3 and (Hx.bad .. "  ·  reparieren!|r") or ""))
end

function UI.Changed()
    if UI.panel and UI.panel:IsVisible() then UI:Refresh() end
    for _, gi in ipairs(UI.GEARS) do if gi.panel and gi.panel:IsVisible() then gi:Refresh() end end
    if ns.Hunter and ns.Hunter.Changed then ns.Hunter.Changed() end
    if TK.FuryUI and TK.FuryUI.panel and TK.FuryUI.panel:IsVisible() then TK.FuryUI:Refresh() end
    if TK.Dash and TK.Dash.panel and TK.Dash.panel:IsVisible() then TK.Dash:Refresh() end
end
