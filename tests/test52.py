# 2.45.0: Reiter Leistung (Addon-Profiler-Dashboard)
exec(open('/tmp/test34.py').read().split('print("Einstellungen:"')[0])
run=la.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
ev=la.eval
la.execute('''
Enum=Enum or {}
Enum.AddOnProfilerMetric={SessionAverageTime=0,RecentAverageTime=1,EncounterAverageTime=2,LastTime=3,PeakTime=4,
  CountTimeOver1Ms=5,CountTimeOver5Ms=6,CountTimeOver10Ms=7,CountTimeOver50Ms=8,CountTimeOver100Ms=9,CountTimeOver500Ms=10,CountTimeOver1000Ms=11}
ADD={ {"CBAS","Craphunts Suite"}, {"Details","Details! Damage Meter"}, {"DBM-Core","Deadly Boss Mods"}, {"Blizzard_Test","x"}, {"Aus","aus"} }
PM={ CBAS={0.12,0.10,0.05,0.2,8,2,0,0,0,0,0,0}, Details={1.8,2.4,4.5,2.1,240,500,300,80,25,6,1,0}, ["DBM-Core"]={0.4,0.3,1.5,0.3,60,90,20,5,1,0,0,0} }
C_AddOns=C_AddOns or {}
C_AddOns.GetNumAddOns=function() return #ADD end
C_AddOns.GetAddOnInfo=function(i) return ADD[i][1], ADD[i][2] end
C_AddOns.IsAddOnLoaded=function(i) return ADD[i][1]~="Aus" end
C_AddOnProfiler={
  GetAddOnMetric=function(n,m) local t=PM[n] return t and t[m+1] or 0 end,
  GetOverallMetric=function(m) local s=0 for _,t in pairs(PM) do s=s+(t[m+1] or 0) end return s end,
  GetApplicationMetric=function(m) if m==1 then return 16 end if m==3 then return 17 end return 20 end }
GetFramerate=function() return 58.4 end
GetNetStats=function() return 0,0,45,62 end
UpdateAddOnMemoryUsage=function() end
GetAddOnMemoryUsage=function(n) return ({CBAS=8200,Details=45000,["DBM-Core"]=30500})[n] or 0 end
InCombatLockdown=function() return false end
IsInInstance=function() return true,"raid" end
GetRealZoneText=function() return "Geschmolzener Kern" end
''')
PF='CBAS.Perf'
print("verfügbar:", ev(PF+'.Available()'), [ev(PF+'.Addons()[%d].name'%i) for i in range(1, ev('#'+PF+'.Addons()')+1)])
rows=ev('function() local r=CBAS.Perf.Rows() table.sort(r,function(a,b) return a.score>b.score end) return r end')()
for r in rows.values(): print("  ", r.name, r.score, round(r.now,2), r.c50, ev(PF+'.Verdict(%d)'%r.score))
first=list(rows.values())[0]
assert first.name=="Details" and first.score>=50
# Messen: Verlauf + Ruckler-Protokoll
for i in range(10): la.execute(PF+'.Sample()')
print("Verlauf:", ev('#'+PF+'.hist'), ev(PF+'.hist[1].fps'), ev(PF+'.hist[1].add'))
la.execute('PM.Details[9]=31 PM.Details[10]=8 PM.Details[5]=310')
for i in range(5): la.execute(PF+'.Sample()')
print("Protokoll:", ev('#'+PF+'.log'), ev(PF+'.log[1].name'), ev(PF+'.log[1].n50'), ev(PF+'.log[1].n100'), ev(PF+'.log[1].peak'), ev(PF+'.log[1].ctx'))
assert ev(PF+'.log[1].name')=="Details" and ev(PF+'.log[1].n50')==6
# Ansicht
print("Ansicht:", run('CBAS.Suite:Toggle("perf")'), ev('CBAS.Suite.titleText:GetText()'))
U=PF+'.UI'
for k in ("fps","net","add","spk","mem"):
    print("  Kachel", k, ev(U+'.tiles.%s.val:GetText()'%k), "|", ev(U+'.tiles.%s.sub:GetText()'%k))
print("  Zeilen:", [[ev(U+'.lines[%d].cells[%d]:GetText()'%(i,c)) for c in (1,2,3,7,8)] for i in (1,2,3)])
print("  Protokoll:", ev(U+'.detCard.cap:GetText()'), ev(U+'.detCard.body:GetText()')[:200])
print("  Auswahl:", run('local r='+U+'.lines[1] r._scripts.OnClick(r)'), ev(U+'.detCard.cap:GetText()'))
print("  Details:", ev(U+'.detCard.body:GetText()').replace("\n"," / ")[:600])
print("  CBAS:", run(U+'.selected="CBAS" '+U+':Refresh()'), ev(U+'.detCard.body:GetText()').split("\n")[-3:])
print("  Sortieren Speicher:", run('local h='+U+'.headers[8] h._scripts.OnClick(h)'), ev(U+'.rows[1].name'))
print("  Messpunkt:", run('local b=nil for _,c in ipairs({'+U+'.panel:GetChildren()}) do end '+PF+'.SetMark() '+U+':Refresh()'), ev(U+'.tiles.spk.val:GetText()'), ev('#'+PF+'.log'))
print("  Bericht:", run(PF+'.ShowReport()'))
rep=ev(PF+'.ShowReport()')
print("  ", rep[1]); print("  ", rep[2]); print("  ", rep[5]); print("  ", rep[6])
print("  Größe:", run('CBAS.Suite:SetFrameSize(1400, 900)'), ev(U+'.nRows'))
# ohne Profiler
la.execute('C_AddOnProfiler=nil')
print("ohne Profiler:", run('CBAS.Perf.UI:Refresh()'), ev(U+'.noProf:IsShown()'), ev(U+'.tiles.add.val:GetText()'))
