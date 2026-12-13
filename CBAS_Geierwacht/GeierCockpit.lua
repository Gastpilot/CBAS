-- CBAS Geierwacht: Zeile(n) fuer das Cockpit (CBAS_Cockpit). Ohne Cockpit passiert nichts.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local function Hx(k) return ns.T.HEX[k] end
local function Ago(t)
    if not t then return "?" end
    return ns.Ago and ns.Ago(t) or (math.floor((time() - t) / 60) .. " Min.")
end
local function InGroup() return IsInGroup and IsInGroup() end

local function GroupRow()
    if not InGroup() then
        return { prio = 10, state = "idle", cat = "Gruppe", title = "Keine Gruppe",
            detail = "Geierwacht und Can I have it springen an, sobald du in einer Gruppe bist.", target = "geier" }
    end
    local GW = ns.Geier
    local geier, frag = {}, {}
    if ns.LFGInfo and ns.LFGInfo.GeierStats then geier, frag = ns.LFGInfo.GeierStats() end
    local bad, warn, n, notes = 0, 0, 0, {}
    for _, unit in ipairs((GW and GW.GroupUnits()) or {}) do
        if unit ~= "player" and UnitExists(unit) then
            local nm, rl = UnitName(unit)
            nm, rl = ns.S(nm), ns.S(rl)
            if nm then
                n = n + 1
                local full = ns.NormFull(ns.FullName(nm, rl))
                local why
                local key = ns.db.players[full]
                local g = key and ns.db.guilds[key]
                local mark = GW and GW.db().marked and GW.db().marked[full]
                if g and g.blacklist then why = "Blacklist-Gilde"
                elseif mark then why = "markiert" .. (type(mark) == "table" and mark.note and (": " .. mark.note) or "")
                elseif geier[full] then why = geier[full] .. "x Geier-Bedarf" end
                if why then
                    bad = bad + 1
                    notes[#notes + 1] = Hx("bad") .. full .. "|r " .. Hx("dim") .. "(" .. why .. ")|r"
                elseif frag[full] then
                    warn = warn + 1
                    notes[#notes + 1] = Hx("warn") .. full .. "|r " .. Hx("dim") .. "(" .. frag[full] .. "x fragwürdig)|r"
                end
            end
        end
    end
    local run = GW and GW.CurrentRun and GW.CurrentRun()
    local where = run and GW.RunTitle and GW.RunTitle(run)
    local r = { cat = IsInRaid and IsInRaid() and "Raid" or "Gruppe", target = "geier" }
    if bad > 0 then
        r.prio, r.state = 320, "bad"
        r.title = string.format("%d von %d Mitspielern auffällig", bad, n)
    elseif warn > 0 then
        r.prio, r.state = 260, "warn"
        r.title = string.format("%d Mitspieler mit fragwürdigem Bedarf", warn)
    else
        r.prio, r.state = 200, "ok"
        r.title = string.format("Gruppe sauber – %d Mitspieler geprüft", n)
        notes[1] = "Niemand auf der Blacklist, keine Geier bekannt" .. (where and (" · " .. where) or "") .. "."
    end
    r.detail = table.concat(notes, "  ·  ")
    return r
end

local function CIHIRow()
    local CI = ns.CanIHave
    if not CI then return nil end
    local _, list = CI.db()
    local e = list and list[1]
    if not e or not e.link then return nil end
    local recent = time() - (e.t or 0) < 900
    return {
        prio = (recent and InGroup()) and 280 or 30,
        state = (e.state == "need") and "ok" or ((e.state == "no") and "bad" or "warn"),
        cat = "Can I have it",
        title = (CI.STATE_TXT[e.state] or "Geprüft") .. "  " .. e.link,
        detail = (e.why and e.why ~= "" and e.why or "Letzte Prüfung") .. Hx("dim") .. " · vor " .. Ago(e.t) .. "|r",
        target = "cihi",
    }
end

ns.CockpitRow(GroupRow)
ns.CockpitRow(CIHIRow)
