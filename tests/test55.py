# 2.48.0: Spieler-Datenbank nur Max-Level, 100.000 Plätze, Max-Level-Filter standardmäßig an
exec(open('/tmp/test34.py').read().split('print("Einstellungen:"')[0])
run=la.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
ev=la.eval
P='CBAS.People'
print("Grenze:", ev(P+'.MAX'), "Max-Level:", ev(P+'.MaxLvl()'))
assert ev(P+'.MAX')==100000
la.execute('''
CBAS.db.people={}
local g,k=CBAS.GetGuild("Testgilde", nil, true, "test")
CBAS.AddMember(g,k,"Hoch Sechzig",{level=60,class="MAGE"})
CBAS.AddMember(g,k,"Klein Zwanzig",{level=20,class="MAGE"})
CBAS.NoteGuildless("Ohne Stufe",{class="ROGUE"},"chat")
CBAS.NoteGuildless("Ohne Gilde Klein",{level=45},"who")
''')
db=ev(P+'.DB()')
print("gespeichert:", sorted(db.keys()))
assert "Hoch Sechzig" in db and "Ohne Stufe" in db and "Klein Zwanzig" not in db and "Ohne Gilde Klein" not in db
print("Gildenmitglied trotzdem gezählt:", ev('CBAS.db.guilds[select(2,CBAS.GetGuild("Testgilde"))]') is not None)
# markierter Low-Level bleibt
la.execute('''local db=CBAS.People.DB() db["Markiert Klein"]={l=30,s=time(),rate=2} db["Alt Klein"]={l=30,s=time()}''')
la.execute('CBAS.NoteGuildless("Markiert Klein",{level=31},"who")')
print("Trim:", ev(P+'.Trim()'), bool(ev(P+'.DB()["Markiert Klein"]')), ev(P+'.DB()["Alt Klein"]'))
assert ev(P+'.DB()["Markiert Klein"]') and ev(P+'.DB()["Alt Klein"]') is None
# Ansicht: Max-Level an, Ohne-Stufe ausgeblendet
G='CBAS.Gildenlos'
print("Ansicht:", run('CBAS.Suite:Toggle("gildenlos")'), "Max-Level an:", ev(G+'.cb60:GetChecked()'))
names=[ev(G+'.list[%d].full'%i) for i in range(1, ev('#'+G+'.list')+1)]
print(" Liste:", names, "|", ev(G+'.count:GetText()'))
assert ev(G+'.cb60:GetChecked()') and "Ohne Stufe" not in names and "Hoch Sechzig" in names and "100.000" in ev(G+'.count:GetText()')
print(" aus:", run('local c='+G+'.cb60 c:SetChecked(false) c._scripts.OnClick(c)'), ev('CBAS.db.settings.gl60'), "Ohne Stufe sichtbar:", "Ohne Stufe" in [ev(G+'.list[%d].full'%i) for i in range(1, ev('#'+G+'.list')+1)])
assert ev('CBAS.db.settings.gl60')==False
la.execute('local c='+G+'.cb60 c:SetChecked(true) c._scripts.OnClick(c)')
# Zeilenklick baut die Liste nicht neu
print(" Zeilenklick:", run('local L='+G+'.list local r='+G+'.rows[1] r._scripts.OnClick(r) assert('+G+'.list==L, "Liste neu gebaut")'), ev(G+'.selected'))
print("Punkte:", ev(G+'.Dots(100000)'), ev(G+'.Dots(999)'), ev(G+'.Dots(1234567)'))
assert ev(G+'.Dots(1234567)')=="1.234.567" and ev(G+'.Dots(999)')=="999"
