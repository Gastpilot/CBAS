-- CBAS Mage: Zeile(n) fuer die Lage (CBAS_Lage). Ohne Lage-Modul passiert nichts.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local function Hx(k) return ns.T.HEX[k] end
local function Ago(t)
    if not t then return "?" end
    return ns.Ago and ns.Ago(t) or (math.floor((time() - t) / 60) .. " Min.")
end
local function InGroup() return IsInGroup and IsInGroup() end

-- Mage-Dienste: wartende Kunden ganz oben, sonst Einnahmen und Vorrat (nur auf Magiern)
local function MageRow()
    local MG = ns.Mage
    if not (MG and MG.IsMage()) then return nil end
    MG.Prune()
    local open = {}
    for _, c in ipairs(MG.customers) do if c.state ~= "done" then open[#open + 1] = c end end
    local r = { cat = "Mage-Dienste", target = "mage" }
    if #open > 0 then
        r.prio, r.state = 330, "warn"
        r.title = #open == 1 and "1 Kunde wartet" or (#open .. " Kunden warten")
        local t = {}
        for i = 1, math.min(3, #open) do
            local c = open[i]
            local what = c.kind == "port" and ("Portal" .. (c.dest and (" " .. c.dest:upper()) or "")) or (c.kind == "food" and "Essen" or "Wasser")
            t[#t + 1] = c.full .. Hx("dim") .. " (" .. what .. ")|r"
        end
        r.detail = table.concat(t, "  ·  ") .. Hx("dim") .. "  –  Autopilot-Taste drücken|r"
        return r
    end
    local g, n = MG.Today()
    local st = MG.Stock()
    r.prio, r.state = 60, n > 0 and "ok" or "info"
    r.title = n > 0 and ("Heute " .. MG.Money(g) .. " aus " .. n .. (n == 1 and " Verkauf" or " Verkäufen")) or "Bereit für Kunden"
    r.detail = string.format("Wasser %.1f Stacks · Essen %.1f Stacks", st.water / MG.STACK, st.food / MG.STACK)
        .. (#st.portals > 0 and (" · Runen " .. st.runes) or "") .. " · Kunden erscheinen hier automatisch."
    return r
end

ns.LageRow(MageRow)
