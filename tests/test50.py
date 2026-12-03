# 2.43.0: Spieler-Datenbank (alle Spieler, Gilden-Historie, Grenzen) + GScout › Spieler
exec(open('/tmp/test34.py').read().split('print("Einstellungen:"')[0])
run=la.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
ev=la.eval
P='CBAS.People'
# Migration aus vorhandenen Daten
la.execute('''
CBAS.db.peopleVersion=nil CBAS.db.people=nil
local g=CBAS.GetGuild("Altgilde", nil, true, "test")
g.members["Alt Mitglied"]={level=40,class="HUNTER",seen=time()-3600}
CBAS.db.unguilded["Ohne Gilde"]={level=22,class="MAGE",seen=time()-7200,first=time()-86400,src="who",note="netter Mage",leftGuild="Weg"}
''')
print("Migration:", ev(P+'.Migrate()'), ev(P+'.Count()'))
p=ev(P+'.DB()["Alt Mitglied"]'); print(" Alt:", p.l, p.c, p.gn, p.h[1].n, p.h[1].x)
u=ev(P+'.DB()["Ohne Gilde"]'); print(" Ohne:", u.l, u.g, u.note, u.h[1].n)
assert p.gn=="Altgilde" and u.g==False and u.note=="netter Mage"
# Neue Spieler ueber AddMember / NoteGuildless
la.execute('''
local g1,k1=CBAS.GetGuild("Erste Gilde", nil, true, "test")
local g2,k2=CBAS.GetGuild("Zweite Gilde", nil, true, "test")
CBAS.AddMember(g1,k1,"Wechsel Spieler",{level=30,class="WARRIOR",zone="Brachland"})
CBAS.AddMember(g2,k2,"Wechsel Spieler",{level=31,class="WARRIOR"})
CBAS.NoteGuildless("Wechsel Spieler",{level=32,class="WARRIOR"},"who")
CBAS.AddMember(g1,k1,"Wechsel Spieler",{level=33,class="WARRIOR"})
''')
w=ev(P+'.DB()["Wechsel Spieler"]')
hist=[(h.n, bool(h.b)) for h in w.h.values()]
print("Historie:", hist, w.l, w.gn, w.z)
assert hist==[("Erste Gilde",True),("Zweite Gilde",True),("Erste Gilde",False)] and w.l==33
# Grenzen: 90 Tage, markierte bleiben, max-Zahl
la.execute('''
local db=CBAS.People.DB()
db["Uralt A"]={s=time()-100*86400}
db["Uralt Markiert"]={s=time()-100*86400,rate=3}
CBAS.People.MAX=5
for i=1,6 do db["Masse "..i]={s=time()-i*60} end
''')
print("Trim:", ev(P+'.Trim()'), ev(P+'.Count()'), ev(P+'.DB()["Uralt A"]'), bool(ev(P+'.DB()["Uralt Markiert"]')))
assert ev(P+'.DB()["Uralt A"]') is None and ev(P+'.DB()["Uralt Markiert"]') and ev(P+'.Count()')<=6
la.execute(P+'.MAX=20000')
# Blacklist ueber Geierwacht
print("Blacklist:", run(P+'.SetBlack("Wechsel Spieler", true, "Ninja")'), ev(P+'.IsBlack("Wechsel Spieler")'), bool(ev('CBAS.Geier.db().marked["Wechsel Spieler"]')))
# Ansicht
print("Ansicht:", run('CBAS.Suite:Toggle("gildenlos")'), ev('CBAS.Suite.titleText:GetText()'))
G='CBAS.Gildenlos'
print(" Chips:", [ev(G+'.qchips[%d].label:GetText()'%i) for i in range(1,5)])
print(" Zeilen:", ev('#'+G+'.list'), [ev(G+'.rows[%d].cells[1]:GetText()'%i) for i in range(1,4)])
print(" Zähler:", ev(G+'.count:GetText()'))
print(" Ohne Gilde:", run('local c='+G+'.qchips[2] c._scripts.OnClick(c)'), ev(G+'.quick'), [ev(G+'.list[%d].full'%i) for i in range(1, ev('#'+G+'.list')+1)])
print(" Markiert:", run('local c='+G+'.qchips[4] c._scripts.OnClick(c)'), [ev(G+'.list[%d].full'%i) for i in range(1, ev('#'+G+'.list')+1)])
assert "Wechsel Spieler" in [ev(G+'.list[%d].full'%i) for i in range(1, ev('#'+G+'.list')+1)]
print(" Alle:", run('local c='+G+'.qchips[1] c._scripts.OnClick(c)'), ev(G+'.quick'))
print(" Suche Historie:", run(G+'.search:SetText("Zweite") '+G+':Refresh()'), [ev(G+'.list[%d].full'%i) for i in range(1, ev('#'+G+'.list')+1)])
assert [ev(G+'.list[%d].full'%i) for i in range(1, ev('#'+G+'.list')+1)]==["Wechsel Spieler"]
la.execute(G+'.search:SetText("") '+G+':Refresh()')
print(" Auswahl:", run(G+'.selected="Wechsel Spieler" '+G+':Refresh()'))
print("  Name:", ev(G+'.cName:GetText()'), "|", ev(G+'.cSub:GetText()'))
print("  Karte:", ev(G+'.cBody:GetText()').replace("\n"," / ")[:400])
print("  Wertung 4:", run('local b='+G+'.rateBtns[4] b._scripts.OnClick(b)'), ev(P+'.DB()["Wechsel Spieler"].rate'))
print("  Notiz:", run('local n='+G+'.note n:SetText("Vorsicht") n._scripts.OnTextChanged(n,true)'), ev(P+'.DB()["Wechsel Spieler"].note'))
print("  BL-Knopf:", ev(G+'.blBtn:GetText()'), run('local b='+G+'.blBtn b._scripts.OnClick(b)'), ev(P+'.IsBlack("Wechsel Spieler")'))
print("  Gilde-Knopf:", run('local b='+G+'.guildBtn b._scripts.OnClick(b)'), ev('CBAS.Suite.current'), ev('CBAS.UI.search:GetText()'))
la.execute('CBAS.UI.search:SetText("")')
print(" Sortieren Stufe:", run('CBAS.Suite:Toggle("gildenlos")'), run('local h='+G+'.headers[2] h._scripts.OnClick(h)'), ev(G+'.sortKey'), ev(G+'.list[1].full'))
print(" Scan-Knopf:", run('local b='+G+'.scanBtn b._scripts.OnClick(b)'), ev('LASTQ'), ev(G+'.nextText:GetText()'))
print(" Größe:", run('CBAS.Suite:SetFrameSize(1500, 900)'), ev(G+'.nRows'), ev(G+'.card:GetWidth()'))
print(" Entfernen:", run(G+'.selected="Uralt Markiert" local b='+G+'.delBtn b._scripts.OnClick(b)'), ev(P+'.DB()["Uralt Markiert"]'))
print("Slash:", run('CBAS.Suite:Toggle("home") SlashCmdList["CBAS"]("spieler")'), ev('CBAS.Suite.current'))
