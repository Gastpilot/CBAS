# 2.34.0: Warri Consumables je Rolle (Taschen, Buffs, Satt, Waffensteine, Raid-Satz)
import io, contextlib
buf = io.StringIO()
with contextlib.redirect_stdout(buf):
    exec(open('/tmp/test41.py').read())
la.execute('''
BAGS={[0]={{itemID=13510,stackCount=3},{itemID=13442,stackCount=5},{itemID=250351,stackCount=4},{itemID=777001,stackCount=7}},[1]={{itemID=13442,stackCount=2},{itemID=18262,stackCount=2}}}
NAMES={[13510]="Fläschchen der Titanen",[13442]="Mächtiger Wuttrank",[250351]="Elixier des Grizzlys",[777001]="Destilliertes Feuerwasser",[18262]="Elementarwetzstein"}
C_Container={GetContainerNumSlots=function(b) return BAGS[b] and #BAGS[b] or 0 end,
  GetContainerItemInfo=function(b,s) return BAGS[b] and BAGS[b][s] end}
C_Item=C_Item or {}
C_Item.GetItemNameByID=function(id) return NAMES[id] end
C_Item.GetItemSpell=function(id) if id==250351 then return "Elixier des Grizzlys",999250 end if id==13510 then return "Fläschchen der Titanen",17626 end end
C_Item.GetItemIconByID=function(id) return 134000+id%1000 end
GetTime=function() return 1000 end
AURADATA={{name="Fläschchen der Titanen",spellId=17626,expirationTime=1000+5400},{name="Satt",spellId=1,expirationTime=1000+600},{name="Schlachtruf",spellId=2}}
C_UnitAuras.GetAuraDataByIndex=function(u,i) return AURADATA[i] end
GetWeaponEnchantInfo=function() return true,1500000,0,1,false,0,0,0 end
''')
la.execute('CBAS.Klassen.Cons.Dirty()')
fmt=lambda rows:[(r.key or r.special, r.state, r.count, r.left and int(r.left)) for r in rows.values()]
rows,sm=la.eval('function() return CBAS.Klassen.Cons.Status("fury") end')()
print("Fury:", fmt(rows))
print("Fury Satz:", sm.ok, "/", sm.all, "aktiv", sm.active, list(sm.missing.values()))
print("gelernt Feuerwasser:", ev('CBAS.Klassen.db().consIds.firewater'))
rows,sm=la.eval('function() return CBAS.Klassen.Cons.Status("tank") end')()
print("Tank:", fmt(rows))
print("Tank Satz:", sm.ok, "/", sm.all, list(sm.missing.values()))
print("Restzeit:", ev('CBAS.Klassen.Cons.Left(5400)'), ev('CBAS.Klassen.Cons.Left(600)'), ev('CBAS.Klassen.Cons.Left(35)'))
print("Name ohne Spiel:", ev('CBAS.Klassen.Cons.Name("gfort")'))
D='CBAS.Klassen.Dash'
print("Dashboard:", run('CBAS.Suite:Toggle("warri")'), "tab:", ev(D+'.fv.tabs[2]:GetText()'), "up sichtbar", ev(D+'.fv.upView:IsShown()'))
print("Umschalten:", run(D+'.fv.tabs[2]:GetScript("OnClick")()'), ev(D+'.fv.consView:IsShown()'), ev(D+'.fv.upView:IsShown()'))
print("  Summe:", ev(D+'.fv.cons.sum:GetText()'))
n=0
for i in range(1,53):
    if ev(D+'.fv.cons.rows[%d]:IsShown()'%i): n+=1
print("  Zeilen sichtbar:", n)
for i in (1,4,10):
    print("  Zeile", i, ev(D+'.fv.cons.rows[%d].name:GetText()'%i), "|", ev(D+'.fv.cons.rows[%d].val:GetText()'%i))
print("  Tooltip:", run(D+'.fv.cons.rows[4]:GetScript("OnEnter")('+D+'.fv.cons.rows[4])'))
print("Tank-Ansicht:", run(D+':SetMode("tank")'), ev(D+'.tv.consView:IsShown()'), ev(D+'.tv.cons.sum:GetText()'))
print("zurück Upgrades:", run(D+'.tv.tabs[1]:GetScript("OnClick")()'), ev(D+'.tv.upView:IsShown()'), ev(D+'.fv.upView:IsShown()'))
print("test41 Probleme:", sum(1 for l in buf.getvalue().splitlines() if 'Traceback' in l or 'attempt to' in l or 'FEHLER' in l))
