# 2.70.0: Fury-Coach - naechste Taste, Kampf-Aufzeichnung, Schadensmesser, Diagnose, Overlay, Ansicht
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('''
UnitClass=function() return "Krieger","WARRIOR" end
UnitLevel=function(u) if u=="target" then return -1 end return 60 end
UnitHealthMax=function() return 5000 end
UnitHealth=function() return 4000 end
UnitStat=function(u,i) local t={300,120,280} return t[i],t[i] end
UnitArmor=function() return 3000,3000 end
GetHitModifier=function() return 5 end
GetExpertisePercent=function() return 3 end
GetCritChance=function() return 22 end
UnitAttackPower=function() return 1600,250,0 end
UnitAttackSpeed=function() return 2.6,1.8 end
INV={[16]="|cffa335ee|Hitem:15002:1900:0:0|h[Schwert]|h|r",[17]="|cffa335ee|Hitem:15005:0:0:0|h[Axt]|h|r"}
GetInventoryItemLink=function(u,s) return INV[s] end
GetItemInfoInstant=function(l) return 1,"Waffe","x","INVTYPE_WEAPON" end
GetShapeshiftForm=function() return 3 end
SPELLNAMES={[23881]="Blutdurst",[1680]="Wirbelwind",[5308]="Hinrichten",[78]="Heldenhafter Stoß",[6673]="Schlachtruf",[12328]="Todeswunsch",[18499]="Berserkerwut",[6603]="Automatischer Angriff",[12721]="Tiefe Wunden",[845]="Spalten"}
C_Spell=C_Spell or {}
C_Spell.GetSpellName=function(id) return SPELLNAMES[id] end
C_Spell.GetSpellInfo=function(n) for _,v in pairs(SPELLNAMES) do if v==n then return {name=n} end end return nil end
C_Spell.GetSpellTexture=function(id) return 136012 end
CD={}
C_Spell.GetSpellCooldown=function(n) local c=CD[n] or 0 return {startTime=GetTime(), duration=c} end
USABLE={["Hinrichten"]=false}
C_Spell.IsSpellUsable=function(n) if USABLE[n]==nil then return true end return USABLE[n] end
C_Spell.IsCurrentSpell=function(n) return false end
RAGE=40
UnitPower=function(u,t) return RAGE end
UnitAffectingCombat=function() return true end
UnitExists=function(u) return true end
UnitCanAttack=function() return true end
UnitIsDead=function() return false end
UnitName=function(u) if u=="target" then return "Onyxia" end return "Craphunt","Qt" end
UnitClassification=function() return "worldboss" end
AURAS={}
C_UnitAuras=C_UnitAuras or {}
C_UnitAuras.GetAuraDataBySpellName=function(u,n,f) for _,a in ipairs(AURAS) do if a==n then return {name=a} end end return nil end
C_UnitAuras.GetAuraDataByIndex=function(u,i) local n=AURAS[i] return n and {name=n} or nil end
''')
FC='CBAS.Klassen.FC'
print("Fury erkannt:", ev(FC+'.IsFury()'))
assert ev(FC+'.IsFury()')
def nk():
    k=ev('(function() local L='+FC+'.Live() local k='+FC+'.NextKey(L) return k and (k.key.." | "..k.text) or "nil" end)()')
    return k
print("ohne Schlachtruf:", nk()); assert nk().startswith("bs")
lua.execute('AURAS={"Schlachtruf","Schlaghagel"}')
print("alles bereit, 40 Wut:", nk()); assert nk().startswith("ww")
lua.execute('CD["Wirbelwind"]=10')
print("WW auf CD:", nk()); assert nk().startswith("bt")
lua.execute('CD["Blutdurst"]=6 RAGE=80')
print("beides CD, 80 Wut:", nk()); assert nk().startswith("hs")
lua.execute('RAGE=20 CD["Blutdurst"]=1')
k=nk(); print("BT gleich bereit, 20 Wut:", k); assert "sparen" in k
lua.execute('CD["Blutdurst"]=0 CD["Wirbelwind"]=0 RAGE=50 USABLE["Hinrichten"]=true')
print("Hinrichten-Phase (1850 AK):", nk()); assert nk().startswith("ww")
lua.execute('CD["Wirbelwind"]=10')
print("Hinrichten-Phase, WW auf CD:", nk()); assert nk().startswith("ex")
lua.execute('USABLE["Hinrichten"]=false')
# Kampf aufzeichnen
lua.execute('_T=1000 GetTime=function() return _T end time=function() return 1765700000 end')
run(FC+'.Start()')
print("Kampf läuft:", ev(FC+'.cur ~= nil'), "Ziel:", ev(FC+'.cur.target'), "Boss:", ev(FC+'.cur.boss'))
# 60 s: BT 20 s lang bereit aber nicht gedrueckt, 8 s volle Wut
lua.execute('''
CD["Wirbelwind"]=10 CD["Blutdurst"]=0 RAGE=40
for i=1,200 do _T=_T+0.1 CBAS.Klassen.FC.Sample(0.1) end
CD["Blutdurst"]=6 RAGE=97
for i=1,80 do _T=_T+0.1 CBAS.Klassen.FC.Sample(0.1) end
RAGE=50
for i=1,320 do _T=_T+0.1 CBAS.Klassen.FC.Sample(0.1) end
for i=1,6 do CBAS.Klassen.FC.OnCast(23881) end
for i=1,4 do CBAS.Klassen.FC.OnCast(1680) end
for i=1,3 do CBAS.Klassen.FC.OnCast(78) end
''')
print("Leerlauf BT:", round(ev(FC+'.cur.idle.bt'),1), "voll:", round(ev(FC+'.cur.capT'),1), "Zauber BT:", ev(FC+'.cur.casts.bt'))
assert 18 < ev(FC+'.cur.idle.bt') < 21
# Schadensmesser vorbereiten (nach dem Kampf lesbar)
lua.execute('''
C_DamageMeter={
 GetAvailableCombatSessions=function() return {{sessionID=3,durationSeconds=60},{sessionID=7,durationSeconds=60}} end,
 GetCombatSessionFromID=function(id,t) assert(id==7) return {durationSeconds=60, combatSources={
   {name="Bigaxe Hau",classFilename="WARRIOR",totalAmount=48000,amountPerSecond=800,sourceGUID="G2",isLocalPlayer=false},
   {name="Magier Eins",classFilename="MAGE",totalAmount=54000,amountPerSecond=900,sourceGUID="G3",isLocalPlayer=false},
   {name="Craphunt Qt",classFilename="WARRIOR",totalAmount=27000,amountPerSecond=450,sourceGUID="G1",isLocalPlayer=true},
   {name="Wolf",classFilename="HUNTER",totalAmount=5000,amountPerSecond=83,sourceGUID="G4",isLocalPlayer=false,isPet=true},
 }} end,
 GetCombatSessionSourceFromID=function(id,t,guid)
   if guid=="G1" then return {combatSpells={{spellID=6603,totalAmount=17000},{spellID=23881,totalAmount=6000},{spellID=1680,totalAmount=2500},{spellID=78,totalAmount=1500}}} end
   return {combatSpells={{spellID=6603,totalAmount=21000},{spellID=23881,totalAmount=11000},{spellID=1680,totalAmount=6000},{spellID=78,totalAmount=8000},{spellID=12721,totalAmount=2000}}}
 end,
}
''')
lua.execute('ns_after={} CBAS.After=function(l,s,fn) ns_after[#ns_after+1]=fn end')
run(FC+'.Stop()')
print("gespeichert:", ev('#CBAS.db.furyFights'), "Dauer:", round(ev('CBAS.db.furyFights[1].dur')))
run('for _,fn in ipairs(ns_after) do fn() end')
print("Urteil:", ev(FC+'.Verdict(CBAS.db.furyFights[1])'))
assert "450 DPS" in ev(FC+'.Verdict(CBAS.db.furyFights[1])') and "Platz 3/3" in ev(FC+'.Verdict(CBAS.db.furyFights[1])')
print("Bester Krieger:", ev('CBAS.db.furyFights[1].dm.best.name'), ev('CBAS.db.furyFights[1].dm.best.dps'))
d=ev('(function() local t={} for _,e in ipairs('+FC+'.Diagnose(CBAS.db.furyFights[1])) do t[#t+1]=e.key.."="..(e.loss and math.floor(e.loss) or "-").." "..e.title end return table.concat(t,"\\n") end)()')
print("Diagnose:\n"+d)
assert "hit=" in d and "idle_bt=" in d and "cap=" in d and "cmp_hs" in d
# gesperrte Werte -> erneuter Versuch
lua.execute('''issecretvalue=function(v) return v=="SECRET" end''')
lua.execute('''
C_DamageMeter.GetCombatSessionFromID=function() return {combatSources={{name="X",totalAmount="SECRET",isLocalPlayer=true}}} end
ns_after={}
CBAS.Klassen.FC.ReadMeter(CBAS.db.furyFights[1], 1)
''')
print("gesperrt -> neuer Versuch geplant:", ev('#ns_after'))
# Ansicht + Overlay
print("Ansicht:", run('CBAS.Suite:Select("furycoach")'), run('CBAS.Klassen.FC.UI:Layout(1200,700)'))
print("Kopf:", ev('CBAS.Klassen.FC.UI.top.big:GetText()'))
print("Befund 1:", ev('CBAS.Klassen.FC.UI.fx.rows[1].t:GetText()'))
print("Verteilung 1:", ev('CBAS.Klassen.FC.UI.sp.rows[1].cells[1]:GetText()'), ev('CBAS.Klassen.FC.UI.sp.rows[1].cells[2]:GetText()'), ev('CBAS.Klassen.FC.UI.sp.rows[1].cells[3]:GetText()'))
print("Spielweise:", ev('CBAS.Klassen.FC.UI.pl.txt:GetText()').split("\n")[0])
print("Overlay:", run('CBAS.Klassen.FC.HUD.Refresh()'), ev('CBASFuryHUD and CBASFuryHUD:IsShown()'), ev('CBAS.Klassen.FC.HUD.key:GetText()'))
print("Slash hud:", run('SlashCmdList["CBAS"]("hud")'), ev(FC+'.db().hud'))
print("Slash fury coach:", run('SlashCmdList["CBAS"]("fury coach")'), ev('CBAS.Suite.current'))
print("Slash coach hs 70:", run('SlashCmdList["CBAS"]("coach hs 70")'), ev(FC+'.db().hsRage'))
print("Kampf zu kurz:", run(FC+'.Start() '+FC+'.Stop()'), ev('#CBAS.db.furyFights'))
