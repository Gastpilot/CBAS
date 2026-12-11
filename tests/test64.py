# 2.58.1: Treffer-Fenster - Ueberspringen, Warum-Abschnitt, Countdown, Protokoll
exec(open('/tmp/test62.py').read().split('print("Set:"')[0])
G='CBAS.Flip.Guard'
print("Set:", la.eval('select(2,%s.Set("4338","10g"))'%G), la.eval('select(2,%s.Set("8838","1g"))'%G))
def tick(n=1):
    for _ in range(n):
        la.execute('NOW=NOW+0.3 for _,t in ipairs(TICKS) do if not t.dead then t.f() end end')
run('CBAS.Flip.Snipe.Toggle(true)'); tick(3)
cur=log()[-1]; print("Suche:", cur, "|", la.eval('CBAS.Flip.Snipe.Status()'))
while cur!='search 4338':
    la.execute('RES={} FIRE("COMMODITY_SEARCH_RESULTS_UPDATED",%s)'%cur.split()[1]); tick(3); cur=log()[-1]
# Treffer mit Ausreisser (naechstes Angebot 15g)
la.execute('IRES={{auctionID=31,buyoutAmount=40000,quantity=1},{auctionID=32,buyoutAmount=150000,quantity=1}} FIRE("ITEM_SEARCH_RESULTS_UPDATED",{itemID=4338})')
la.execute('CBAS.Flip.Guard.Alert.Refresh()')
print("Body:", la.eval('CBASGuardAlert.body:GetText()'))
print("Status:", la.eval('CBASGuardAlert.status:GetText()'))
print("Knoepfe:", la.eval('CBASGuardAlert.skip:IsShown()'), la.eval('CBASGuardAlert.pause:IsShown()'), la.eval('CBASGuardAlert.stop:IsShown()'))
n=len(log()); tick(5); print("wartet:", len(log())==n)
print("Ueberspringen:", run('CBASGuardAlert.skip:GetScript("OnClick")(CBASGuardAlert.skip)'), la.eval('CBASGuardAlert:IsShown()'), la.eval('%s.Skipped(4338)'%G))
seen=[]
for i in range(4):
    tick(3); seen.append(log()[-1]); la.execute('RES={} FIRE("COMMODITY_SEARCH_RESULTS_UPDATED",%s)'%log()[-1].split()[1])
print("sucht weiter ohne 4338:", seen)
print("Protokoll:", la.eval('%s.LogText(CBAS.Flip.db().guardLog[1])'%G))
# Kein Ausreisser: alles billig
la.execute('NOW=NOW+700'); tick(3)
cur=log()[-1]
while cur!='search 4338':
    la.execute('RES={} FIRE("COMMODITY_SEARCH_RESULTS_UPDATED",%s)'%cur.split()[1]); tick(3); cur=log()[-1]
la.execute('IRES={{auctionID=41,buyoutAmount=40000,quantity=1},{auctionID=42,buyoutAmount=42000,quantity=1}} FIRE("ITEM_SEARCH_RESULTS_UPDATED",{itemID=4338})')
la.execute('CBAS.Flip.Guard.Alert.Refresh()')
print("Body2:", la.eval('CBASGuardAlert.body:GetText()').split("Warum?")[-1])
print("Pausieren:", run('CBASGuardAlert.pause:GetScript("OnClick")(CBASGuardAlert.pause)'), la.eval('CBAS.Flip.db().guard[4338].on'))
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("preiswache")'), la.eval('CBAS.Flip.Guard.UI.lastHit:GetText()'))
print("Status Ansicht:", la.eval('CBAS.Flip.Guard.UI.status:GetText()'))
print("Tooltip:", run('local b=CBAS.Flip.Guard.UI.start b:GetScript("OnEnter")(b)'))
