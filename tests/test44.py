# 2.37.0: Lage > Chars (Rested XP aller Chars)
exec(open('/tmp/test30.py').read().split('print("Einstellungen:"')[0])
la.execute('''
NOW=1000000 time=function() return NOW end
UnitLevel=function() return 42 end UnitXP=function() return 30000 end UnitXPMax=function() return 100000 end
GetXPExhaustion=function() return 20000 end IsResting=function() return true end
UnitClass=function() return "Krieger","WARRIOR" end GetRealZoneText=function() return "Orgrimmar" end
''')
print("speichern:", run('CBAS.Chars.Save()'), la.eval('CBAS.db.restChars["Anna Treoninka"] and CBAS.db.restChars["Anna Treoninka"].rested'), [k for k in la.eval('CBAS.db.restChars').keys()])
# zweiter Char, ausgeloggt vor 8 Std. im Gasthaus mit 10 %, dritter draussen
la.execute('''CBAS.db.restChars["Twink Eins"]={level=30,xp=0,xpMax=50000,rested=5000,resting=true,class="MAGE",t=NOW-8*3600}
CBAS.db.restChars["Twink Zwei"]={level=20,xp=0,xpMax=20000,rested=0,resting=false,class="WARRIOR",t=NOW-8*3600}
CBAS.db.restChars["Alt Voll"]={level=50,xp=0,xpMax=80000,rested=0,resting=true,class="MAGE",t=NOW-300*3600}
CBAS.db.restChars["Max Char"]={level=60,xp=0,xpMax=0,rested=0,resting=true,class="MAGE",max=true,t=NOW-3600}''')
L=la.eval('CBAS.Chars.List()')
for i in range(1,len(L)+1):
    e=L[i]; print("  ", e.key, round(e.p.pct,2), e.p.full, e.p.untilFull and int(e.p.untilFull))
print("Lage:", la.eval('CBAS.Chars.HomeRow().title'), "|", la.eval('CBAS.Chars.HomeRow().prio'))
print("Ansicht:", run('CBAS.Suite:Toggle("chars")'), la.eval('CBAS.Chars.UI.sum:GetText()'))
print("  Zeile1:", la.eval('CBAS.Chars.UI.rows[1].name:GetText()'), la.eval('CBAS.Chars.UI.rows[1].pct:GetText()'), la.eval('CBAS.Chars.UI.rows[1].pctSub:GetText()'))
print("  Zeile Max:", la.eval('CBAS.Chars.UI.rows[5].barTxt:GetText()'))
print("vergessen:", run('CBAS.Chars.Forget("Max Char")'), la.eval('CBAS.db.restChars["Max Char"] == nil'))
print("alt raus:", run('CBAS.db.restChars["Uralt"]={level=10,xpMax=1000,t=NOW-200*86400} CBAS.Chars.List()'), la.eval('CBAS.db.restChars["Uralt"] == nil'))
print("Logout speichert:", run('NOW=NOW+60 FIRE("PLAYER_LOGOUT")'), la.eval('CBAS.db.restChars["Anna Treoninka"].t == NOW'))
print("Dauer:", la.eval('CBAS.Chars.Dur(90000)'), la.eval('CBAS.Chars.Dur(7200)'), la.eval('CBAS.Chars.Dur(600)'))
# 2.50.1: Forever liefert beim Ausloggen 0/false/"" -> darf den guten Stand nicht ueberschreiben
la.execute('''UnitXP=function() return 0 end UnitXPMax=function() return 0 end GetXPExhaustion=function() return nil end
IsResting=function() return false end GetRealmName=function() return "" end''')
print("Logout leer:", run('NOW=NOW+60 FIRE("PLAYER_LOGOUT")'), la.eval('CBAS.db.restChars["Anna Treoninka"].xpMax'), la.eval('CBAS.db.restChars["Anna Treoninka"].rested'), la.eval('CBAS.db.restChars["Anna Treoninka"].resting'), la.eval('CBAS.db.restChars["Anna Treoninka"].t == NOW'))
print("Save leer:", run('CBAS.Chars.Save()'), la.eval('CBAS.db.restChars["Anna Treoninka"].xpMax'), la.eval('CBAS.db.restChars["Anna Treoninka"].resting'))
la.execute('CBAS.db.restChars["Kaputt Alt"]={level=5,xp=0,xpMax=0,rested=0,resting=false,class="PRIEST",server="",t=NOW-3600}')
print("Altdaten:", la.eval('CBAS.Chars.HasData(CBAS.db.restChars["Kaputt Alt"])'), run('CBAS.Chars.UI:Refresh()'))
for i in range(1,8):
    r=la.eval('CBAS.Chars.UI.rows[%d]'%i)
    if r.key=="Kaputt Alt": print("  Zeile:", r.barTxt.GetText(r.barTxt), r.pct.GetText(r.pct), r.sub.GetText(r.sub))
print("Lage ohne Altdaten:", la.eval('CBAS.Chars.HomeRow() and CBAS.Chars.HomeRow().title'))
# 2.50.2: ausgeruht-Wechsel speichert sofort
la.execute('''UnitXP=function() return 1000 end UnitXPMax=function() return 50000 end IsResting=function() return false end''')
run('CBAS.Chars.Save()')
la.execute('IsResting=function() return true end')
print("Resting sofort:", run('FIRE("PLAYER_UPDATE_RESTING")'), la.eval('CBAS.db.restChars["Anna Treoninka"].resting'))
