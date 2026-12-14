# 2.69.0: Jaeger-Reichweitenring
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('''
CLASS="HUNTER" UnitClass=function() return "Jäger", CLASS end
TGT={exists=true, attack=true, dead=false}
UnitExists=function(u) if u=="target" then return TGT.exists end return true end
UnitIsDead=function(u) return u=="target" and TGT.dead end
UnitCanAttack=function() return TGT.attack end
RANGE={[75]=false,[2973]=false,[2974]=false} CLOSE=false
GetSpellInfo=function(id) return ({[75]="Automatischer Schuss",[2973]="Raptorstoß",[2974]="Zurechtstutzen"})[id] end
local byName={["Automatischer Schuss"]=75,["Raptorstoß"]=2973,["Zurechtstutzen"]=2974}
C_Spell=nil
IsSpellInRange=function(n,u) local v=RANGE[byName[n]] if v==nil then return nil end return v and 1 or 0 end
CheckInteractDistance=function(u,i) return CLOSE end
''')
RG='CBAS.HunterRing'
def st(shot,melee,close):
    lua.execute('RANGE[75]=%s RANGE[2973]=%s RANGE[2974]=%s CLOSE=%s'%(shot,melee,melee,close))
    return ev(RG+'.State("target")')
print("schießen:", st('true','false','false')); assert st('true','false','false')=="ok"
print("Nahkampf:", st('false','true','true')); assert st('false','true','true')=="melee"
print("Totzone:", st('false','false','true')); assert st('false','false','true')=="dead"
print("zu weit:", st('false','false','false')); assert st('false','false','false')=="far"
# im Kampf liefert CheckInteractDistance nichts -> letzter Zustand entscheidet
st('false','true','nil'); print("Nahkampf -> zurückgehen, Abstand unbekannt:", st('false','false','nil')); assert st('false','false','nil')=="dead"
st('true','false','nil'); print("Schuss -> weg, Abstand unbekannt:", st('false','false','nil')); assert st('false','false','nil')=="far"
# Anzeige
lua.execute('RANGE[75]=false RANGE[2973]=false RANGE[2974]=false CLOSE=true')
run(RG+'.Check()')
print("Ring sichtbar:", ev('CBASHunterRing:IsShown()'), "|", ev('CBASHunterRing.label:GetText()'))
assert ev('CBASHunterRing:IsShown()') and "TOTZONE" in ev('CBASHunterRing.label:GetText()')
lua.execute('TGT.attack=false'); run(RG+'.Check()')
print("freundliches Ziel -> weg:", ev('CBASHunterRing:IsShown()')); assert not ev('CBASHunterRing:IsShown()')
lua.execute('TGT.attack=true CLASS="WARRIOR"'); run(RG+'.Check()')
print("Krieger -> weg:", ev('CBASHunterRing:IsShown()')); assert not ev('CBASHunterRing:IsShown()')
lua.execute('CLASS="HUNTER"')
print(run('SlashCmdList["CBAS"]("ring aus")'), ev(RG+'.On()')); assert not ev(RG+'.On()')
run(RG+'.Check()'); assert not ev('CBASHunterRing:IsShown()')
print(run('SlashCmdList["CBAS"]("ring an")'), ev(RG+'.On()'))
print(run('SlashCmdList["CBAS"]("ring groesse 140")'), ev('CBAS.db.settings.hunterRingSize'), ev('CBASHunterRing:GetWidth()'))
print(run('SlashCmdList["CBAS"]("ring verschieben")'), ev(RG+'.unlocked'), ev('CBASHunterRing:IsShown()'))
run('SlashCmdList["CBAS"]("ring verschieben")')
print(run('SlashCmdList["CBAS"]("ring zurueck")'), ev('CBAS.db.settings.hunterRingSize'))
run('SlashCmdList["CBAS"]("features")')
run('for _,ch in ipairs(CBAS.Features.UI.chips) do if ch.group=="Kampf" then ch:GetScript("OnClick")(ch) end end')
print("Karte:", ev('CBAS.Features.UI.cards[1].name:GetText()'), "|", ev('CBAS.Features.UI.cards[1].status:GetText()'))
assert ev('CBAS.Features.UI.cards[1].f.id')=="hunterRing"
print("Version:", ev('CBAS.VERSION'))
# 2.69.1: drei Ringe, aktive Zone hell
lua.execute('RANGE[75]=false RANGE[2973]=false RANGE[2974]=false CLOSE=true')
lua.execute('for _,t in pairs(CBASHunterRing.rings) do t.SetVertexColor=function(s,r,g,b,a) s._a=a end end')
run(RG+'.Check()')
a=lambda z: ev('CBASHunterRing.rings.%s._a'%z)
print("Totzone: Alpha melee/dead/ok:", a("melee"), a("dead"), a("ok"))
print("Größen:", [ev('CBASHunterRing.rings.%s:GetWidth()'%z) for z in ("melee","dead","ok")])
assert a("dead")==1 and a("melee")<0.5 and a("ok")<0.5
lua.execute('RANGE[75]=true'); run(RG+'.Update()')
print("Schuss: Alpha melee/dead/ok:", a("melee"), a("dead"), a("ok")); assert a("ok")==1 and a("dead")<0.5
# 2.69.2: Radar im Massstab + Mob-Ring
lua.execute('CheckInteractDistance=function(u,i) return CID[i] end CID={} RANGE[1130]=true')
GetSpellInfoFix=lua.execute('local o=GetSpellInfo GetSpellInfo=function(id) if id==1130 then return "Mal des Jägers" end return o(id) end')
lua.execute('''local o=IsSpellInRange IsSpellInRange=function(n,u) if n=="Mal des Jägers" then local v=RANGE[1130] if v==nil then return nil end return v and 1 or 0 end return o(n,u) end''')
def band(shot,melee,cid):
    lua.execute('RANGE[75]=%s RANGE[2973]=%s RANGE[2974]=%s CID={%s}'%(shot,melee,melee,cid))
    st=ev(RG+'.State("target")')
    return ev('(function(s) local a,b=CBAS.HunterRing.Band("target",s) return CBAS.HunterRing.BandText(a,b) end)')(st)
cases=[("false","false","[3]=false,[2]=false,[4]=false","35–100 m"),
       ("true","false","[3]=false,[2]=false,[4]=false","28–35 m"),
       ("true","false","[3]=false,[2]=false,[4]=true","11–28 m"),
       ("true","false","[3]=false,[2]=true,[4]=true","10–11 m"),
       ("true","false","[3]=true,[2]=true,[4]=true","8–10 m"),
       ("false","false","[3]=true,[2]=true,[4]=true","5–8 m"),
       ("false","true","[3]=true,[2]=true,[4]=true","unter 5 m")]
for sh,me,cid,exp in cases:
    got=band(sh,me,cid); print("Anlaufen:", got); assert got==exp,(got,exp)
lua.execute('RANGE[1130]=false RANGE[75]=false RANGE[2973]=false RANGE[2974]=false CID={[3]=false,[2]=false,[4]=false}')
print("weit:", ev('(function() local s=CBAS.HunterRing.State("target") local a,b=CBAS.HunterRing.Band("target",s) return CBAS.HunterRing.BandText(a,b) end)()'))
# Mob-Ring schrumpft beim Anlaufen
lua.execute('RANGE[1130]=true RANGE[75]=true CID={[3]=false,[2]=false,[4]=false}')
run(RG+'.Check()')
w=[]
for cid in ("[4]=false","[4]=true","[4]=true,[2]=true","[4]=true,[2]=true,[3]=true"):
    lua.execute('CID={%s}'%cid)
    for _ in range(8): run(RG+'.Update()')
    w.append(ev('CBASHunterRing.mob:GetWidth()'))
print("Mob-Ring Breite beim Anlaufen:", w, "| Ringe:", [ev('CBASHunterRing.rings.%s:GetWidth()'%z) for z in ("melee","dead","ok")], "| Text:", ev('CBASHunterRing.label:GetText()'))
assert w==sorted(w,reverse=True) and w[0]>w[-1]
