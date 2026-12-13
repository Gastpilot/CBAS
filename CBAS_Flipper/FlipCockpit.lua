-- CBAS Flipper: Zeile(n) fuer das Cockpit (CBAS_Cockpit). Ohne Cockpit passiert nichts.
local ADDON = ...
local ns = _G.CBAS            -- Kern (CBAS) muss geladen sein: ## Dependencies
local function Hx(k) return ns.T.HEX[k] end
local function Ago(t)
    if not t then return "?" end
    return ns.Ago and ns.Ago(t) or (math.floor((time() - t) / 60) .. " Min.")
end
local function InGroup() return IsInGroup and IsInGroup() end

local function AHOpen()
    return (AuctionHouseFrame and AuctionHouseFrame:IsShown()) or (AuctionFrame and AuctionFrame:IsShown()) or false
end
local tipCache = { t = 0 }
local function TipCount(c)
    if tipCache.c == c and GetTime() - tipCache.t < 30 then return tipCache.n end
    local n = 0
    for _ in pairs(type(c.items) == "table" and c.items or {}) do n = n + 1 end
    tipCache.c, tipCache.t, tipCache.n = c, GetTime(), n
    return n
end

local function AHRow()
    local F = ns.Flip
    if not F then return nil end
    local open = AHOpen()
    local c, fresh = F.Claude()
    local r = { cat = "Auktionshaus", target = "flipper", prio = open and 400 or 70 }
    if not c then
        r.state, r.title = "idle", "Keine Claude-Tipps geladen"
        r.detail = "Tipps entstehen aus deinen Auctionator-Scans. Der Flipper rechnet trotzdem mit eigenen Daten."
    elseif not fresh then
        r.state, r.title = "warn", "Tipps sind älter als 3 Tage"
        r.detail = "Stand vor " .. Ago(c.generated) .. ". Veraltete Tipps werden ignoriert – neue Auswertung anfordern."
    else
        r.state = "ok"
        r.title = string.format("%d Kauf-Tipps bereit", TipCount(c))
        r.detail = "Stand vor " .. Ago(c.generated) .. (c.summary and c.summary.text and (" · " .. c.summary.text) or "")
    end
    if open then
        r.title = "Am Auktionshaus: " .. r.title
        if F.StepHint then
            local ok, hint = pcall(F.StepHint)
            if ok and hint then r.detail = hint end
        end
    end
    return r
end

ns.CockpitRow(AHRow)
