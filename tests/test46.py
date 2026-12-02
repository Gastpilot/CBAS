# 2.39.0: Ruf im Mob-Tooltip (lernt aus Kill + Ruf-Meldung)
exec(open('/tmp/test39.py').read().split('# 2.29.2:')[0])
print("=== 2.39.0 ===")
la.execute('''
FACTION_STANDING_INCREASED="Euer Ruf bei der Fraktion %s hat sich um %d verbessert."
FACTION_STANDING_LABEL4="Neutral" FACTION_STANDING_LABEL5="Freundlich" FACTION_STANDING_LABEL6="Wohlwollend"
STAND=5
C_Reputation={GetNumFactions=function() return 2 end, GetFactionDataByIndex=function(i)
  if i==1 then return {name="Holzschlundfeste",reaction=STAND} end return {name="Kategorie",isHeader=true} end}
TGT=nil
UnitExists=function(u) if u=="target" then return TGT~=nil end return u=="player" end
UnitIsPlayer=function(u) return false end
UnitIsDead=function(u) return u=="target" and TGT and TGT.dead or false end
UnitGUID=function(u) return u=="target" and TGT and TGT.guid or nil end
UnitName=function(u) if u=="target" and TGT then return TGT.name end return "Craphunt","Qt" end
UnitIsTapDenied=function() return false end
function FIREALL(e,...) for _,fr in ipairs(FRAMES) do if fr.h then fr.h(fr,e,...) end end end
''')
MR='CBAS.MobRep'
print("Muster:", ev(MR+'.ParseGain("Euer Ruf bei der Fraktion Holzschlundfeste hat sich um 5 verbessert.")'), ev(MR+'.ParseGain("Reputation with Timbermaw Hold increased by 10.")'), ev(MR+'.ParseGain("irgendwas")'))
print("NPC-ID:", ev(MR+'.NpcID("Creature-0-4372-0-12-7158-0000ABCDEF")'), ev(MR+'.NpcID("Player-1-0ABC")'))
def kill(n, guid, rep=True):
    la.execute('TGT={guid="%s",name="Totenwaldkrieger",dead=false} FIREALL("PLAYER_TARGET_CHANGED") TGT.dead=true FIREALL("UNIT_HEALTH","target")'%guid)
    if rep: la.execute('FIREALL("CHAT_MSG_COMBAT_FACTION_CHANGE","Euer Ruf bei der Fraktion Holzschlundfeste hat sich um %d verbessert.")'%n)
    for f in list(la.globals().TIMERS.values()): f()
    la.execute('TIMERS={}')
la.execute('TIMERS=TIMERS or {}')
kill(5,"Creature-0-1-0-1-7158-01")
print("gelernt:", ev(MR+'.Lines(7158)[1][1]'))
print("Tooltip-Text:", run('local l=%s.Lines(7158) assert(l[1][2]>0.3)'%MR))
la.execute('STAND=6 FIREALL("UPDATE_FACTION")')
kill(0,"Creature-0-1-0-1-7158-02",False); kill(0,"Creature-0-1-0-1-7158-03",False)
print("ohne Ruf:", ev(MR+'.Lines(7158)[1][1]'))
print("Name-Suche:", ev(MR+'.Lines(nil,"Totenwaldkrieger")[1][1]'))
kill(0,"Creature-0-1-0-1-7158-03",False)
print("gleicher Mob doppelt nicht gezählt:", ev('CBAS.db.mobRep[7158].k'))
for i in range(3): kill(0,"Creature-0-1-0-1-999-0%d"%i,False)
print("Mob ohne Ruf:", ev(MR+'.Lines(999)[1][1]'))
print("Plündern zählt nicht:", run('TGT={guid="Creature-0-1-0-1-999-77",name="X",dead=true} FIREALL("PLAYER_TARGET_CHANGED") FIREALL("UNIT_HEALTH","target")'), ev('CBAS.db.mobRep[999].k'))
print("aus:", run('CBAS.db.settings.mobRep=false TGT={guid="Creature-0-1-0-1-999-88",name="X",dead=true} FIREALL("UNIT_HEALTH","target")'), ev('CBAS.db.mobRep[999].k'))
print("Tooltip-Hook:", run('CBAS.db.settings.mobRep=nil GameTooltip.GetUnit=function() return "Totenwaldkrieger","target" end TGT={guid="Creature-0-1-0-1-7158-09",name="Totenwaldkrieger",dead=false} LINES={} GameTooltip.AddLine=function(_,t) LINES[#LINES+1]=t end CBAS.MobRep.OnTooltip(GameTooltip)'), ev('LINES[1]'))
print("Aufräumen:", run(MR+'.Cleanup()'), ev('CBAS.db.mobRep[7158] ~= nil'))
