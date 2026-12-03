# 2.49.0: CBAS aufschlüsseln – Timer, Ticker, Hooks, Tooltips, laufende Fenster werden mitgemessen
exec(open('/tmp/test52.py').read().split('# Ansicht')[0])
print("Measure:", run('''local f=CBAS.Measure("Testteil","Timer",function(a,b) local x=0 for i=1,20000 do x=x+i end return a+b,"z" end)
local r1,r2=f(2,3) assert(r1==5 and r2=="z") assert(CBAS.perfOrig[f]~=nil)'''), ev('CBAS.perf.all.Testteil.n'), ev('CBAS.perf.all.Testteil.ev.Timer.n'))
assert ev('CBAS.perf.all.Testteil.n')==1
print("After:", run('CBAS.After("Testteil2",1,function() end)'), run('for _,f in ipairs(TIMERS) do f() end'), ev('CBAS.perf.all.Testteil2 and CBAS.perf.all.Testteil2.n'))
assert ev('CBAS.perf.all.Testteil2.n')>=1
# laufendes Fenster
print("Fenster:", run('CBAS.Suite:Toggle("perf")'), run('local p=CBAS.Suite.panels.perf for i=1,3 do p._scripts.OnUpdate(p,0.4) end'))
assert ev('CBAS.perf.all["Ansicht Leistung"]') is not None, "OnUpdate der Ansicht gemessen"
print("  Öffnen gemessen:", ev('CBAS.perf.all["Ansicht Leistung"].ev["Öffnen"] and CBAS.perf.all["Ansicht Leistung"].ev["Öffnen"].n'))
parts=ev('(CBAS.Perf.Parts())')
names=[parts[i].name for i in range(1,len(parts)+1)]
print("Teile:", names[:8])
assert "Fenster Leistung" in names
# Knopf
U='CBAS.Perf.UI'
print("Knopf:", run('local b='+U+'.cbasBtn b._scripts.OnClick(b)'), ev(U+'.selected'))
body=ev(U+'.detCard.body:GetText()')
print(body.replace("\n"," / ")[:700])
assert "Was in CBAS rechnet" in body and "ms/s" in body
print("Bericht:", "CBAS-Teile" in "\n".join(ev('CBAS.Perf.ShowReport()').values()))
assert "CBAS-Teile" in "\n".join(ev('CBAS.Perf.ShowReport()').values())
print("Messpunkt:", run('CBAS.Perf.SetMark()'), ev('next(CBAS.perf.all)==nil'))
assert ev('next(CBAS.perf.all)==nil')
print("Arten:", ev('CBAS.Perf.KindText("NAME_PLATE_UNIT_ADDED")'), "|", ev('CBAS.Perf.KindText("Ticker 5 s")'), "|", ev('CBAS.Perf.PartName("ChatFlags")'))
