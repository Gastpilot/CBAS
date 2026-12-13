# 2.46.0: Einstellungen im Reiter + gestaffeltes Einblenden aller Ansichten
exec(open('/tmp/test34.py').read().split('print("Einstellungen:"')[0])
run=la.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
ev=la.eval
la.execute('CLK=1000 GetTime=function() return CLK end')
print("Öffnen:", run('CBAS.Suite:Toggle("geier")'))
# Unterpunkte Einstellungen
for tab in ("gscout","geier","flipper","mage","warri","jaeger"):
    sid="set_"+tab
    print(" ", tab, "->", ev('CBAS.Suite.byId.%s and CBAS.Suite.byId.%s.parent'%(sid,sid)), ev('CBAS.Suite.subBtns.%s and CBAS.Suite.subBtns.%s[#CBAS.Suite.subBtns.%s].id'%(tab,tab,tab)))
    assert ev('CBAS.Suite.subBtns.%s[#CBAS.Suite.subBtns.%s].id'%(tab,tab))==sid, "Einstellungen als letzter Unterpunkt"
print("Warri-Einstellungen:", run('CBAS.Suite:Select("set_warri")'), ev('CBAS.Suite.titleText:GetText()'), ev('#CBAS.Suite.panels.set_warri.checks'))
assert ev('#CBAS.Suite.panels.set_warri.checks')==4
print("Schalter Tank-Overlay:", run('''local p=CBAS.Suite.panels.set_warri local cb for _,c in ipairs(p.checks) do if c.label:GetText():find("Tank%-Overlay anzeigen") then cb=c end end
cb:SetChecked(true) cb._scripts.OnClick(cb) assert(CBAS.Klassen.HUD.db().on==true) cb:SetChecked(false) cb._scripts.OnClick(cb) assert(CBAS.Klassen.HUD.db().on==false)'''))
print("Global ohne Modulbereiche:", run('CBAS.Suite:Select("settings")'), sorted(k for k in ev('CBAS.Settings.panel.pages').keys()))
assert ev('CBAS.Settings.panel.pages.tank')==None and ev('CBAS.Settings.panel.pages.bgalarm')!=None
print("SelectCat(hunter) springt:", run('CBAS.Settings.SelectCat("hunter")'), ev('CBAS.Suite.current'))
assert ev('CBAS.Suite.current')=="set_jaeger"
# Einblenden
print("Wechsel zu Flipper:", run('CBAS.Suite:Select("flipper")'), "Lauf:", ev('CBAS.Suite.reveal~=nil'), "Teile:", ev('CBAS.Suite.reveal and #CBAS.Suite.reveal.items'))
assert ev('CBAS.Suite.reveal~=nil') and ev('#CBAS.Suite.reveal.items')>0
a0=ev('CBAS.Suite.reveal.items[1]:GetAlpha()')
n=ev('#CBAS.Suite.reveal.items')
delays=[ev('rawget(CBAS.Suite.reveal.items[%d],"cbasDelay")'%i) for i in range(1,n+1)]
print("Takt:", ev('CBAS.Suite.reveal.step'), "letzter Start:", round(max(delays),2), "Behälter:", sum(1 for i in range(1,n+1) if ev('rawget(CBAS.Suite.reveal.items[%d],"cbasBox")'%i)))
assert len(set(round(d,3) for d in delays))>3, "Einträge nacheinander, nicht gleichzeitig"
assert 0.6 <= max(delays) <= 1.45
la.execute('CLK=CLK+0.15 CBAS.Suite:RevealTick()')
a1=ev('CBAS.Suite.reveal.items[1]:GetAlpha()')
aL=ev('CBAS.Suite.reveal.items[#CBAS.Suite.reveal.items]:GetAlpha()')
print("nach 0,15 s: erster", round(a1,2), "letzter", aL)
assert aL==0
la.execute('CLK=CLK+2 CBAS.Suite:RevealTick()')
print("Alpha:", a0, round(a1,2), ev('CBAS.Suite.panels.flipper:GetChildren():GetAlpha()'), "fertig:", ev('CBAS.Suite.reveal==nil'))
assert a0==0 and 0<a1<1 and ev('CBAS.Suite.reveal==nil')
print("gleiche Ansicht erneut:", run('CBAS.Suite:Select("flipper")'), ev('CBAS.Suite.reveal==nil'))
assert ev('CBAS.Suite.reveal==nil'), "Refresh derselben Ansicht blendet nicht neu ein"
print("Lage eigenes:", run('CBAS.Suite:Select("home")'), ev('CBAS.Suite.reveal==nil'))
print("Fenster zu/auf:", run('CBAS.Suite.frame:Hide() if CBAS.Suite.frame._scripts.OnHide then CBAS.Suite.frame._scripts.OnHide(CBAS.Suite.frame) end CBAS.Suite:Toggle("geier")'), ev('CBAS.Suite.reveal~=nil'))
la.execute('CBAS.db.settings.noAnim=true')
print("abgeschaltet:", run('CBAS.Suite:Select("mage")'), ev('CBAS.Suite.reveal==nil'))
assert ev('CBAS.Suite.reveal==nil')
