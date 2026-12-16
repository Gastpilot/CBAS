-- CBAS - Chat kopieren (2.77.0)
-- Spielerwunsch: "im Cockpit ein Feature, das es mir ermoeglicht, aus dem Chat etwas rauszukopieren."
-- WoW-Chatfenster lassen sich nicht markieren. CBAS legt an jedes Chatfenster einen kleinen Knopf
-- (oben rechts, wird beim Drueberfahren deutlich) und oeffnet ein Fenster mit dem Chatverlauf als Text:
-- markieren, Strg+C, fertig. Nur lesen - CBAS schreibt nichts in den Chat.
-- Leicht: der Text wird erst beim Oeffnen gebaut, hoechstens CC.MAX Zeilen.
local ADDON = ...
local ns = _G.CBAS
local S = ns.S

local CC = {}
ns.ChatCopy = CC
CC.MAX = 500

function CC.On() return ns.db and ns.db.settings and ns.db.settings.chatCopy ~= false end

-- Chat-Zeile in reinen Text: Farben, Symbole und Link-Huellen weg, Linktext bleibt ("[Item]")
function CC.Plain(t)
    if type(t) ~= "string" then return nil end
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]-:", ""):gsub("|r", "")
    t = t:gsub("|H.-|h(.-)|h", "%1")
    t = t:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", "")
    t = t:gsub("||", "|")
    return t
end

-- Zeilen eines Chatfensters (neueste unten). Gesperrte Zeilen (Kampf/Instanz) werden als Hinweis gezaehlt.
function CC.Lines(cf, plain)
    local out, locked = {}, 0
    if not (cf and cf.GetNumMessages and cf.GetMessageInfo) then return out, locked end
    local ok, n = pcall(cf.GetNumMessages, cf)
    n = ok and S(n) or 0
    if type(n) ~= "number" then n = 0 end
    for i = math.max(1, n - CC.MAX + 1), n do
        local ok2, msg = pcall(cf.GetMessageInfo, cf, i)
        local txt = ok2 and S(msg) or nil
        if type(txt) == "string" then
            out[#out + 1] = plain and CC.Plain(txt) or txt
        elseif ok2 and msg ~= nil then
            locked = locked + 1
            out[#out + 1] = "‹Zeile gesperrt›"
        end
    end
    return out, locked
end

local function TabName(cf)
    local id = cf and cf.GetID and cf:GetID()
    if id and GetChatWindowInfo then
        local ok, name = pcall(GetChatWindowInfo, id)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return cf and cf.GetName and cf:GetName() or "Chat"
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
function CC.Create()
    if CC.win then return CC.win end
    local T = ns.T
    local f = T.Window("CBASChatCopy", UIParent)
    f:SetSize(620, 420)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    if f.SetToplevel then f:SetToplevel(true) end
    tinsert(UISpecialFrames, "CBASChatCopy")   -- Esc schliesst

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 14, -36)
    hint:SetPoint("TOPRIGHT", -14, -36)
    hint:SetJustifyH("LEFT")
    f.hint = hint

    local sf = CreateFrame("ScrollFrame", "CBASChatCopyScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -56)
    sf:SetPoint("BOTTOMRIGHT", -32, 44)
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject("ChatFontNormal")
    eb:SetWidth(560)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    -- nur lesen: Eingaben werden sofort zurueckgesetzt, Markieren und Kopieren geht
    eb:SetScript("OnTextChanged", function(s, user) if user and CC.text then s:SetText(CC.text); s:HighlightText() end end)
    sf:SetScrollChild(eb)
    f.sf, f.eb = sf, eb

    local all = T.Button(f, "Alles markieren", 130, 24, "primary")
    all:SetPoint("BOTTOMLEFT", 12, 12)
    all:SetScript("OnClick", function() eb:SetFocus(); eb:HighlightText() end)
    local col = T.Button(f, "Farben/Links: aus", 140, 24, "normal")
    col:SetPoint("LEFT", all, "RIGHT", 8, 0)
    col:SetScript("OnClick", function()
        ns.db.settings.chatCopyRaw = not ns.db.settings.chatCopyRaw or nil
        CC.Fill(CC.frame)
    end)
    f.col = col
    local cnt = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    cnt:SetPoint("BOTTOMRIGHT", -14, 18)
    f.cnt = cnt

    if T.MakeResizable then
        T.MakeResizable(f, "chatCopy", 420, 260, function(_, w) eb:SetWidth(w - 60) end)
    end
    f:Hide()
    CC.win = f
    return f
end

function CC.Fill(cf)
    local f = CC.win
    if not (f and cf) then return end
    local raw = ns.db.settings.chatCopyRaw
    local lines, locked = CC.Lines(cf, not raw)
    CC.text = table.concat(lines, "\n")
    f.title:SetText("Chat kopieren · " .. TabName(cf))
    f.hint:SetText("Text markieren und mit Strg+C kopieren. Strg+A oder der Knopf unten markiert alles."
        .. (locked > 0 and ("  |cffffd100" .. locked .. " Zeilen gesperrt (Kampf/Instanz).|r") or ""))
    f.col:SetText(raw and "Farben/Links: an" or "Farben/Links: aus")
    f.cnt:SetText(#lines .. " Zeilen" .. (#lines >= CC.MAX and (" (die letzten " .. CC.MAX .. ")") or ""))
    f.eb:SetText(CC.text)
    f.eb:SetCursorPosition(#CC.text)
    -- ans Ende springen (neueste Zeilen)
    ns.After("Chat kopieren", 0.05, function() if f.sf.GetVerticalScrollRange then f.sf:SetVerticalScroll(f.sf:GetVerticalScrollRange()) end end)
end

function CC.Open(cf)
    cf = cf or rawget(_G, "SELECTED_CHAT_FRAME") or rawget(_G, "DEFAULT_CHAT_FRAME")
    if not cf then return end
    local f = CC.Create()
    CC.frame = cf
    f:Show()
    CC.Fill(cf)
    f.eb:SetFocus()
    f.eb:HighlightText()
end

---------------------------------------------------------------------------
-- Knopf an jedem Chatfenster
---------------------------------------------------------------------------
CC.btns = {}
function CC.Button(cf)
    if CC.btns[cf] or not cf then return CC.btns[cf] end
    local b = CreateFrame("Button", nil, cf)
    b:SetSize(18, 18)
    b:SetPoint("TOPRIGHT", cf, "TOPRIGHT", -2, -2)
    b:SetFrameLevel((cf:GetFrameLevel() or 1) + 10)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    t:SetTexture("Interface\\Buttons\\UI-GuildButton-PublicNote-Up")
    b.tex = t
    b:SetAlpha(0.25)
    b:SetScript("OnEnter", function(s)
        s:SetAlpha(1)
        if GameTooltip then
            GameTooltip:SetOwner(s, "ANCHOR_LEFT")
            GameTooltip:SetText("Chat kopieren", 1, 1, 1)
            GameTooltip:AddLine("Öffnet diesen Chat als Text zum Markieren und Kopieren (Strg+C).", 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(s) s:SetAlpha(0.25); if GameTooltip then GameTooltip:Hide() end end)
    b:SetScript("OnClick", function() CC.Open(cf) end)
    CC.btns[cf] = b
    return b
end

function CC.Update()
    local n = rawget(_G, "NUM_CHAT_WINDOWS") or 10
    for i = 1, n do
        local cf = rawget(_G, "ChatFrame" .. i)
        if cf then
            local b = CC.Button(cf)
            if b then b:SetShown(CC.On()) end
        end
    end
    if not CC.On() and CC.win then CC.win:Hide() end
end

function CC.SetEnabled(v)
    if v then ns.db.settings.chatCopy = nil else ns.db.settings.chatCopy = false end
    CC.Update()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("UPDATE_CHAT_WINDOWS")
ev:SetScript("OnEvent", function() pcall(CC.Update) end)
