-- CBAS GScout: Zeile(n) fuer das Cockpit (CBAS_Cockpit). Ohne Cockpit passiert nichts.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local function Hx(k) return ns.T.HEX[k] end
local function Ago(t)
    if not t then return "?" end
    return ns.Ago and ns.Ago(t) or (math.floor((time() - t) / 60) .. " Min.")
end
local function InGroup() return IsInGroup and IsInGroup() end

local gsCache = { t = -100 }
local function GScoutRow()
    if GetTime() - gsCache.t > 30 then
        local now = time()
        local total, recruit, new = 0, 0, 0
        for _, g in pairs(ns.db.guilds) do
            total = total + 1
            if g.recruit and (g.recruit.last or 0) > now - 30 * 86400 then recruit = recruit + 1 end
            if (g.firstSeen or 0) > now - 86400 then new = new + 1 end
        end
        gsCache = { t = GetTime(), total = total, recruit = recruit, new = new }
    end
    local c = gsCache
    return {
        prio = 90, state = c.new > 0 and "info" or "idle", cat = "Gilden",
        title = string.format("%d %s  ·  %d %s gerade", c.total, c.total == 1 and "Gilde" or "Gilden",
            c.recruit, c.recruit == 1 and "rekrutiert" or "rekrutieren"),
        detail = (c.new > 0 and (Hx("accent") .. c.new .. " neu seit gestern|r · ") or "") .. "Suchen, filtern und scannen im GScout.",
        target = "gscout",
    }
end

ns.CockpitRow(GScoutRow)
