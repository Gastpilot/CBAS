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
# 2.69.4: keine Cockpit-Karte mehr (Cockpit klassenneutral), Einstellungen unter Jaeger › Einstellungen
print("Cockpit-Karte weg:", ev('(function() for _,f in ipairs(CBAS.Features.All()) do if f.id=="hunterRing" then return false end end return true end)()'))
assert ev('(function() for _,f in ipairs(CBAS.Features.All()) do if f.id=="hunterRing" then return false end end return true end)()')
print("Gruppen:", ev('table.concat(CBAS.Features.GROUPS, ", ")')); assert "Kampf" not in ev('table.concat(CBAS.Features.GROUPS, ",")')
run('CBAS.Suite:Select("set_jaeger")')
labels=ev('(function() local t={} for _,c in ipairs(CBAS.Settings.CATS or {}) do if c.id=="hunter" then for _,e in ipairs(c) do t[#t+1]=(e.section or e.label or "") end end end return table.concat(t," | ") end)()')
print("Jäger-Einstellungen:", labels)
assert "Reichweitenring" in labels and "Reichweitenring an den Füßen" in labels
y=ev('CBAS.Settings.HunterRingBlock(CreateFrame("Frame"), -10)'); print("Knopf-Block baut bis y =", y); assert y < -10
# Schalter in den Einstellungen wirkt
lua.execute('for _,c in ipairs(CBAS.Settings.CATS) do if c.id=="hunter" then for _,e in ipairs(c) do if e.label=="Reichweitenring an den Füßen" then e.set(false) end end end end')
print("über Einstellungen aus:", ev(RG+'.On()')); assert not ev(RG+'.On()')
lua.execute('for _,c in ipairs(CBAS.Settings.CATS) do if c.id=="hunter" then for _,e in ipairs(c) do if e.label=="Reichweitenring an den Füßen" then e.set(true) end end end end')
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
# 2.69.3: Eichen 1:1 in der Draufsicht + Zoom-Ausgleich
lua.execute('ZOOM=20 GetCameraZoom=function() return ZOOM end IsShiftKeyDown=function() return SHIFT end SHIFT=false')
run('SlashCmdList["CBAS"]("ring zurueck")')
print(run('SlashCmdList["CBAS"]("ring eichen")'), "Eichen:", ev(RG+'.calib'), ev('CBASHunterRing:IsShown()'))
w0=ev('CBASHunterRing:GetWidth()'); print("Start-Breite", w0, "Höhe", ev('CBASHunterRing:GetHeight()'))
for _ in range(10): run(RG+'.OnWheel(1)')
w1=ev('CBASHunterRing:GetWidth()'); print("nach 10x Mausrad hoch:", w1); assert w1>w0
lua.execute('SHIFT=true'); [run(RG+'.OnWheel(-1)') for _ in range(5)]; lua.execute('SHIFT=false')
print("Neigung:", ev('CBAS.db.settings.hunterRingAspect'), "Höhe", ev('CBASHunterRing:GetHeight()'))
# Signal bei 35 m
lua.execute('RANGE[75]=false RANGE[2973]=false RANGE[2974]=false CID={[4]=false} TGT.attack=true TGT.dead=false CLASS="HUNTER"')
run(RG+'.Update()'); lua.execute('SIG=nil PlaySound=function() SIG=true end RANGE[75]=true'); run(RG+'.Update()')
print("Signal bei 35 m:", ev('SIG')); assert ev('SIG')
print(run('SlashCmdList["CBAS"]("ring eichen")'), "fertig:", ev(RG+'.calib'), "px/m:", round(ev(RG+'.PxPerYard()'),2))
p20=ev(RG+'.PxPerYard()')
lua.execute('ZOOM=40'); run(RG+'.Update()')
p40=ev(RG+'.PxPerYard()'); print("Zoom 20 -> 40: px/m", round(p20,2), "->", round(p40,2), "| Breite", ev('CBASHunterRing:GetWidth()'))
assert abs(p40*2-p20)<0.01
run('SlashCmdList["CBAS"]("ring zoom aus")'); run(RG+'.Update()')
print("Zoom-Ausgleich aus, Zoom 40: px/m", round(ev(RG+'.PxPerYard()'),2)); assert abs(ev(RG+'.PxPerYard()')-p20)<0.01
run('SlashCmdList["CBAS"]("ring zoom an")')
run('SlashCmdList["CBAS"]("ring vergiss")'); print("vergessen:", ev('CBAS.db.settings.hunterRingK'))
# Wache: die Lua-Falle "x and false or nil" / "x and nil or false" darf nirgends vorkommen
import glob, re
bad=[]
for fn in glob.glob('/home/claude/cbas/CBAS*/**/*.lua', recursive=True):
    for i,l in enumerate(open(fn,encoding='utf-8'),1):
        if re.search(r'and\s+false\s+or\s+nil|and\s+nil\s+or\s+', l): bad.append(f"{fn}:{i}")
print("Lua-Falle im Code:", bad or "keine"); assert not bad
# Wache (2.74.3): Dateien ausserhalb des Kern-Ordners CBAS/ muessen den Kern ueber _G.CBAS holen.
# "local X, ns = ..." waere dort der private Speicher des Teil-Addons (im Test faellt das nicht auf).
badns=[]
for fn in glob.glob('/home/claude/cbas/CBAS_*/**/*.lua', recursive=True):
    if re.search(r'^local\s+\w+\s*,\s*ns\s*=\s*\.\.\.', open(fn,encoding='utf-8').read(), re.M): badns.append(fn.split('cbas/')[1])
print("Teil-Addons mit falschem Namensraum:", badns or "keine"); assert not badns
