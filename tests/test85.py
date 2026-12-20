# 2.84.4: Raid-Stresstest – alle Module, 40er-Raid im Kampf, gesperrte Chat-Texte.
# Prueft: keine Lua-Fehler, kein Netzwerkverkehr (Addon-Nachrichten, Inspektion, /who, Gildenliste) im Raid-Kampf,
# und wie viel Rechenzeit jedes CBAS-Modul je Raid-Minute braucht.
from lupa import LuaRuntime
import sys
lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute('PNAME="Anna"')
lua.execute(open('/tmp/stub.lua').read())
lua.execute(open('/tmp/uimock.lua').read())
lua.execute(r'''
UnitFullName=function(u) return "Anna","Treoninka" end
-- gesperrter Wert: verhaelt sich wie ein "secret string" im Midnight-Client (jede Verwendung = Fehler)
local function boom() error("secret value used (Test)",2) end
SECRET=setmetatable({}, {__index=boom,__concat=boom,__len=boom,__eq=boom,__lt=boom,__le=boom,__tostring=boom,__call=boom})
rtype=type
type=function(v) if rawequal(v,SECRET) then return "string" end return rtype(v) end
issecretvalue=function(v) return rawequal(v,SECRET) end
issecret=issecretvalue
canaccessvalue=function(v) return not rawequal(v,SECRET) end
local sf,sm,sg,sl,sl2=string.find,string.match,string.gsub,string.lower,string.len
for _,k in ipairs({"find","match","gsub","lower","upper","sub","len","format","gmatch","byte","rep"}) do
  local o=string[k]
  string[k]=function(s,...) if rawequal(s,SECRET) then error("secret value used (Test: string."..k..")",2) end
    for i=1,select("#",...) do if rawequal((select(i,...)),SECRET) then error("secret value used (Test: string."..k.." arg)",2) end end
    return o(s,...) end
end
tos=tostring
tostring=function(v) if rawequal(v,SECRET) then error("secret value used (Test: tostring)",2) end return tos(v) end

NOW=1000
TTCB={}
Enum=Enum or {} Enum.TooltipDataType={Item=0,Spell=1,Unit=2}
TooltipDataProcessor={AddTooltipPostCall=function(k,f) table.insert(TTCB,{k=k,f=f}) end}
GetTime=function() return NOW end
local T0=os.time() time=function(t) if t then return os.time(t) end return T0+math.floor(NOW) end
-- Ereignis-Register je Frame (echtes Verhalten: nur angemeldete Ereignisse kommen an)
local CF=CreateFrame
CreateFrame=function(...)
  local o=CF(...)
  rawset(o,"_ev",{})
  o.RegisterEvent=function(s,e) s._ev[e]=true return true end
  o.RegisterUnitEvent=function(s,e,...) local u={} for _,x in ipairs({...}) do u[x]=true end s._ev[e]=u return true end
  o.UnregisterEvent=function(s,e) s._ev[e]=nil end
  o.UnregisterAllEvents=function(s) rawset(s,"_ev",{}) end
  o.IsEventRegistered=function(s,e) return s._ev[e]~=nil end
  return o
end
function FIRE(e,...)
  for _,fr in ipairs(FRAMES) do
    local r=rawget(fr,"_ev") and fr._ev[e]
    if fr.h and r then
      local unit=...
      if r==true or (type(r)=="table" and r[unit]) then fr.h(fr,e,...) end
    end
  end
end
TICKERS={}
C_Timer.NewTicker=function(d,f,n) local t={d=d,f=f,next=NOW+d,n=n} function t:Cancel() self.dead=true end table.insert(TICKERS,t) return t end
C_Timer.NewTimer=function(d,f) local t={d=d,f=f,next=NOW+d,n=1} function t:Cancel() self.dead=true end table.insert(TICKERS,t) return t end
C_Timer.After=function(d,f) table.insert(TICKERS,{d=d,f=f,next=NOW+(d or 0),n=1}) end
''')
ns = lua.table()
sys.path.insert(0, 'tests'); from toc import files
for f in files():
    src = open(f, encoding='utf-8').read()
    lua.eval('function(ns,s,n) local c,e=load(s,n) if not c then error(e) end return c("CBAS",ns) end')(ns, src, f)
lua.execute('''
for _,fr in ipairs(FRAMES) do if fr.h then pcall(fr.h,fr,"ADDON_LOADED","CBAS") end end
for _,fr in ipairs(FRAMES) do if fr.h then pcall(fr.h,fr,"PLAYER_LOGIN") end end
''')

# ---------------------------------------------------------------- Raid-Umgebung
lua.execute(r'''
IsInRaid=function() return true end
IsInGroup=function() return true end
IsInInstance=function() return true,"raid" end
InCombatLockdown=function() return true end
UnitAffectingCombat=function() return true end
GetNumGroupMembers=function() return 40 end
local CL={"WARRIOR","MAGE","PRIEST","ROGUE","HUNTER","WARLOCK","DRUID","SHAMAN"}
UnitExists=function(u) return u=="player" or u=="target" or (u and (u:match("^raid%d+$") or u:match("^nameplate%d+$") or u=="mouseover")) and true or false end
UnitName=function(u) if u=="player" then return "Anna" end local n=u and u:match("%d+") return n and ("Spieler"..n) or "Ragnaros", n and "Treoninka" or nil end
UnitFullName=UnitName
UnitGUID=function(u) return "Player-1-"..tos(u) end
UnitClass=function(u) local n=tonumber((u or ""):match("%d+")) or 1 local c=CL[(n%8)+1] return c,c end
UnitIsPlayer=function(u) return u~="target" end
UnitIsConnected=function() return true end
UnitIsDead=function() return false end UnitIsDeadOrGhost=UnitIsDead UnitXPMax=function() return 1000 end UnitXP=function() return 0 end
UnitLevel=function() return 60 end
UnitHealth=function() return 50000 end
UnitHealthMax=function() return 100000 end
UnitIsUnit=function(a,b) return a==b end
GetRaidRosterInfo=function(i) local c=CL[(i%8)+1] return "Spieler"..i.."-Treoninka",0,1+math.floor((i-1)/5),60,c,c,"Molten Core",true,false end
GetGuildInfo=function() return "Nachtwache","Mitglied",3 end
GetInstanceInfo=function() return "Geschmolzener Kern","raid",9,"40 Spieler",40,0,false,409,40 end

-- Netzwerk zaehlen
NET={}
local function count(k) NET[k]=(NET[k] or 0)+1 end
C_ChatInfo.SendAddonMessage=function(p,m,c) count("Addon-Nachricht "..tos(c).." ("..tos(p)..")") return 0 end
C_ChatInfo.SendChatMessage=function(m,c) count("Chat "..tos(c)) end
SendChatMessage=C_ChatInfo.SendChatMessage
NotifyInspect=function() count("Inspizieren") end
CanInspect=function() return true end
CheckInteractDistance=function() return true end
C_FriendList={SendWho=function() count("/who") end}
C_GuildInfo=C_GuildInfo or {} C_GuildInfo.GuildRoster=function() count("Gildenliste") end
GuildRoster=function() count("Gildenliste") end
RequestRaidInfo=function() count("RequestRaidInfo") end
C_LFGList=C_LFGList or {} C_LFGList.Search=function() count("Gruppensuche") end

-- Fehler sammeln: jedes pcall, das scheitert, und jedes ungefangene Ereignis
ERR={}
local function note(e) local s=tos(e) s=s:gsub("^.-/CBAS","CBAS") ERR[s]=(ERR[s] or 0)+1 end
local rp=pcall
local function h(e) if tos(e):find("secret") and TRACE then local tb=debug.traceback("",2) local where={} for l in tb:gmatch("%[string \"([^\"]+)\"%]:(%d+)") do end for f,l in tb:gmatch('%[string "([^"]+)"%]:(%d+)') do where[#where+1]=f:gsub("^.-/","")..":"..l if #where>=3 then break end end return tos(e).."  @ "..table.concat(where," < ") end return e end
pcall=function(f,...) local r={xpcall(f,h,...)} if not r[1] then note(r[2]) end return table.unpack(r,1,select("#",...)+10) end
TRACE=true
NOTE=note ERRH=h
function SAFEFIRE(e,...) local ok,err=xpcall(FIRE,h,e,...) if not ok then note(err) end end
function RUNDUE()
  for _=1,4 do
    local due={}
    for i,t in ipairs(TICKERS) do if not t.dead and t.next<=NOW then due[#due+1]=t end end
    for _,t in ipairs(due) do
      local ok,err=rp(t.f,t) if not ok then note(err) end
      if t.n then t.n=t.n-1 if t.n<=0 then t.dead=true end end
      t.next=NOW+(t.d and t.d>0 and t.d or 0.05)
    end
    if #due==0 then break end
  end
end
''')
# Raid betreten (Ereignisse wie im Spiel)
lua.execute('''
CBAS.PerfReset()
SAFEFIRE("PLAYER_ENTERING_WORLD", false, false) SAFEFIRE("ZONE_CHANGED_NEW_AREA") SAFEFIRE("GROUP_ROSTER_UPDATE")
SAFEFIRE("PLAYER_REGEN_DISABLED") SAFEFIRE("ENCOUNTER_START", 663, "Lucifron", 9, 40)
NET={}  -- erst ab Kampfbeginn zaehlen
''')
# 60 s Bosskampf, 10 Schritte je Sekunde
lua.execute(r'''
local spells={6343,23881,25289,10151,11366,2050,25235,1680}
for step=1,600 do
  NOW=NOW+0.1
  for k=1,8 do local u="raid"..(((step*8+k)%40)+1)
    SAFEFIRE("UNIT_SPELLCAST_SUCCEEDED", u, "Cast-"..step, spells[k])
    SAFEFIRE("UNIT_SPELLCAST_START", u, "Cast-"..step, spells[k])
    SAFEFIRE("UNIT_HEALTH", u) SAFEFIRE("UNIT_AURA", u) SAFEFIRE("UNIT_POWER_UPDATE", u, "RAGE")
  end
  SAFEFIRE("UNIT_HEALTH","target") SAFEFIRE("UNIT_SPELLCAST_SUCCEEDED","player","Cast-p",23881)
  SAFEFIRE("SPELL_UPDATE_COOLDOWN") SAFEFIRE("ACTIONBAR_UPDATE_COOLDOWN") SAFEFIRE("BAG_UPDATE", 0)
  if step%5==0 then
    SAFEFIRE("CHAT_MSG_RAID", SECRET, SECRET, "", "", SECRET, "", 0, 0, "", 0, 1, SECRET)
    SAFEFIRE("CHAT_MSG_RAID_LEADER", SECRET, SECRET) SAFEFIRE("CHAT_MSG_RAID_WARNING", SECRET, SECRET)
    SAFEFIRE("CHAT_MSG_SAY", SECRET, SECRET) SAFEFIRE("CHAT_MSG_YELL", SECRET, SECRET)
    SAFEFIRE("CHAT_MSG_SYSTEM", SECRET) SAFEFIRE("CHAT_MSG_LOOT", SECRET, SECRET)
    SAFEFIRE("CHAT_MSG_MONSTER_YELL", SECRET, SECRET) SAFEFIRE("CHAT_MSG_RAID_BOSS_EMOTE", SECRET, SECRET)
    SAFEFIRE("CHAT_MSG_WHISPER", SECRET, SECRET) SAFEFIRE("CHAT_MSG_GUILD", SECRET, SECRET)
    SAFEFIRE("CHAT_MSG_CHANNEL", SECRET, SECRET, "", "2. Handel", SECRET, "", 0, 2, "Handel")
    SAFEFIRE("CHAT_MSG_ADDON", "D5", "\t1\tV\t1\t1\tx\tdeDE", "RAID", "Spieler3-Treoninka")
  end
  if step%3==0 then SAFEFIRE("NAME_PLATE_UNIT_ADDED","nameplate"..(step%20+1)) SAFEFIRE("UPDATE_MOUSEOVER_UNIT") SAFEFIRE("PLAYER_TARGET_CHANGED") end
  if step%50==0 then SAFEFIRE("GROUP_ROSTER_UPDATE") SAFEFIRE("UNIT_INVENTORY_CHANGED","raid5") SAFEFIRE("BAG_UPDATE_DELAYED") end
  RUNDUE()
end
SAFEFIRE("ENCOUNTER_END_DUMMY", 0)
-- Tooltips im Kampf: normale und gesperrte Werte
local function tip(unit, name)
  local t=setmetatable({},{__index=function(_,k) return function() end end})
  t.GetUnit=function() return name, unit end
  t.GetItem=function() return name, unit end
  t.AddLine=function() end t.AddDoubleLine=function() end t.Show=function() end t.NumLines=function() return 3 end
  t.GetName=function() return "GameTooltip" end t.IsForbidden=function() return false end
  return t
end
for _,c in ipairs(TTCB) do
  for _,v in ipairs({{"raid3","Spieler3"},{"mouseover",SECRET},{"target","Ragnaros"},{SECRET,SECRET}}) do
    local ok,err=xpcall(c.f,ERRH,tip(v[1],v[2]),{guid=(v[2]==SECRET) and SECRET or "Player-1-raid3",hyperlink="|cff0070dd|Hitem:16800::::::::60:::::|h[Arkanitstiefel]|h|r",id=16800,type=c.k})
    if not ok then NOTE(err) end
  end
end
-- Namen/GUIDs gesperrt (wie bei Gegnern im Kampf)
local un,ug,gg=UnitName,UnitGUID,GetGuildInfo
UnitName=function(u) if u~="player" then return SECRET,SECRET end return un(u) end
UnitFullName=UnitName
UnitGUID=function(u) if u~="player" then return SECRET end return ug(u) end
GetGuildInfo=function(u) if u~="player" then return SECRET,SECRET,SECRET end return gg(u) end
for step=1,100 do NOW=NOW+0.1
  SAFEFIRE("UNIT_HEALTH","target") SAFEFIRE("UPDATE_MOUSEOVER_UNIT") SAFEFIRE("PLAYER_TARGET_CHANGED")
  SAFEFIRE("NAME_PLATE_UNIT_ADDED","nameplate"..(step%20+1)) SAFEFIRE("GROUP_ROSTER_UPDATE")
  SAFEFIRE("UNIT_SPELLCAST_SUCCEEDED","raid"..(step%40+1),"c",6343) SAFEFIRE("INSPECT_READY", SECRET)
  RUNDUE()
end
for _,c in ipairs(TTCB) do local ok,err=xpcall(c.f,ERRH,tip("mouseover",SECRET),{guid=SECRET,type=c.k}) if not ok then NOTE(err) end end
UnitName,UnitGUID,GetGuildInfo,UnitFullName=un,ug,gg,un
SAFEFIRE("ENCOUNTER_END", 663, "Lucifron", 9, 40, 1) SAFEFIRE("PLAYER_REGEN_ENABLED")
''')
net = dict(lua.globals().NET.items())
err = dict(lua.globals().ERR.items())
print("Netzwerk im Raid-Kampf (60 s):", net if net else "nichts")
print("Tooltip-Haken:", lua.eval("#TTCB"), "| Lua-Probleme:", len(err))
for k, v in sorted(err.items(), key=lambda x: -x[1])[:40]:
    print("  PROBLEM-FEHLER %4dx  %s" % (v, k.replace("\n", " | ")[:260]))
# Rechenzeit je Modul
rep = lua.eval('''(function() local t={} for label,p in pairs(CBAS.perf.all) do
  local top,tn="",0 for e,x in pairs(p.ev) do if x.n>tn then top,tn=e,x.n end end
  t[#t+1]=string.format("%-12s %6dx  meist: %s (%dx)", label, p.n, top, tn) end table.sort(t) return table.concat(t,"\\n") end)()''')
print("Aufrufe je Modul in 60 s Raid-Kampf:\n" + rep)
# Regeln fuer den Raid (seit 2.84.4)
assert len(err) == 0, "keine Lua-Fehler im Raid"
assert all(k == "RequestRaidInfo" for k in net), "kein Netzwerkverkehr im Raid-Kampf: %r" % net
n_tr = lua.eval('CBAS.perf.all.Tracker and CBAS.perf.all.Tracker.ev.UNIT_SPELLCAST_SUCCEEDED and CBAS.perf.all.Tracker.ev.UNIT_SPELLCAST_SUCCEEDED.n or 0')
assert n_tr <= 700, "Tracker bekommt nur eigene Zauber (%d)" % n_tr
assert lua.eval('CBAS.perf.all.Consumables.ev.BAG_UPDATE == nil'), "kein BAG_UPDATE"
print("Raid-Regeln: OK")
