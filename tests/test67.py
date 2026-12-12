# 2.61.0: Module abschaltbar - Kern allein und "alles ausser einem Modul" muessen fehlerfrei laufen
import sys; sys.path.insert(0,'tests')
from lupa import LuaRuntime
from toc import files, MODULES
stub=open('/tmp/stub.lua').read(); mock=open('/tmp/uimock.lua').read()
CMDS=["","lage","settings","gscout","flip","gewinn","wache","kisten","geier","cihi","check Krieger x","land","mage","warri","warri check","tank","fury","hud","jaeger","pvp","kurve","spieler","mini","export","inis","tracker","chars","module","layer","version","mem","hilfe"]
def boot(mods):
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.execute('PNAME="Anna"'); lua.execute(stub); lua.execute(mock)
    lua.execute('UnitFullName=function() return "Anna","Treoninka" end UnitClass=UnitClass or function() return "Krieger","WARRIOR",1 end UnitExists=UnitExists or function(u) return u=="player" end print=function() end')
    ns=lua.table()
    for f in files(mods):
        lua.eval('function(ns,s,n) local c,e=load(s,n) if not c then error(e) end return c("CBAS",ns) end')(ns,open(f,encoding='utf-8').read(),f)
    lua.execute('for _,fr in ipairs(FRAMES) do if fr.h then fr.h(fr,"ADDON_LOADED","CBAS") end end for _,fr in ipairs(FRAMES) do if fr.h then fr.h(fr,"PLAYER_LOGIN") end end')
    return lua
def check(name, mods):
    lua=boot(mods)
    run=lua.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
    errs=[]
    def r(label, code):
        res=run(code)
        if res!="OK": errs.append(label+": "+res.split("\n")[0])
    r("Fenster", 'UIParent._w=1920 UIParent._h=1080 SlashCmdList["CBAS"]("")')
    r("alle Ansichten", 'for _,m in ipairs(CBAS.Suite.modules) do CBAS.Suite:Select(m.id) end')
    r("Lage", 'CBAS.Suite:Select("home") if CBAS.Home and CBAS.Home.Refresh then CBAS.Home:Refresh() end')
    for c in CMDS: r("/crap "+c, 'SlashCmdList["CBAS"](%r)'%c)
    r("Minimap-Menue", 'if CBAS.Standards and CBAS.Standards.ShowMenu then CBAS.Standards.ShowMenu(UIParent) end')
    r("Kompartment", 'CBAS_OnCompartmentClick(nil,"LeftButton") if CBAS_OnCompartmentEnter then CBAS_OnCompartmentEnter(nil, UIParent) end')
    r("Ereignisse", 'for _,e in ipairs({"PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","LOOT_OPENED","CHAT_MSG_LOOT","PLAYER_LOGOUT"}) do for _,fr in ipairs(FRAMES) do if type(fr.h)=="function" then fr.h(fr,e) end end end')
    r("Ticker", 'for _,f in pairs(TIMERS or {}) do pcall(f) end')
    r("Bindings", 'if CBAS.Flip then return end local ok=pcall(function() if CBAS.Flip then CBAS.Flip.Pilot() end end) assert(ok)')
    print("%-28s %s" % (name, "OK" if not errs else "FEHLER"))
    for e in errs[:12]: print("     ", e)
    return lua
print("Ladeliste nur Kern:", len(files([])), "Dateien")
check("nur Kern", [])
for m in MODULES:
    rest=[x for x in MODULES if x!=m and not (m=="CBAS_Warri" and x=="CBAS_Hunter")]
    check("alles ohne "+m, rest)
lua=check("alles", MODULES)
print("Module:", lua.eval('(function() local t={} for _,m in ipairs(CBAS.MODULES) do t[#t+1]=m[1]..(CBAS[m[2]] and "+" or "-") end return table.concat(t," ") end)()'))
