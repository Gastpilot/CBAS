# 2.57.1: Stapel bei Einzelgegenstaenden - Preis gilt je Stueck (16g bei 3 Stueck = 48g)
src=open('/tmp/test22.py').read().split('la.execute(\'FIRE("AUCTION_HOUSE_SHOW")\')')[0]
exec(src)
la.execute('''
TICKS={} C_Timer.NewTicker=function(s,f) local t={f=f,Cancel=function(self) self.dead=true end} table.insert(TICKS,t) return t end
NOW=100 GetTime=function() return NOW end
MONEY=10000000 GetMoney=function() return MONEY end
''')
la.execute('FIRE("AUCTION_HOUSE_SHOW")')
for f in list(la.globals().TIMERS.values()): f()
G='CBAS.Flip.Guard'
print("Set:", la.eval('select(2,%s.Set("4338","10g"))'%G))
def tick(n=1):
    for _ in range(n):
        la.execute('NOW=NOW+0.3 for _,t in ipairs(TICKS) do if not t.dead then t.f() end end')
run('CBAS.Flip.Snipe.Toggle(true)'); tick(3)
print("Suche:", log()[-1])
# 3 Stueck zu je 16g (Feld = 160000): darf NICHT treffen
la.execute('IRES={{auctionID=21,buyoutAmount=160000,quantity=3}} FIRE("ITEM_SEARCH_RESULTS_UPDATED",{itemID=4338})')
print("16g x3:", la.eval('CBAS.Flip.cur.r and CBAS.Flip.cur.r.qty'), la.eval('CBAS.Flip.cur.list[1].unit'), la.eval('CBAS.Flip.Snipe.hitId'))
tick(3)
# 3 Stueck zu je 8g: Treffer, Kosten 24g
la.execute('IRES={{auctionID=22,buyoutAmount=80000,quantity=3}} FIRE("ITEM_SEARCH_RESULTS_UPDATED",{itemID=4338})')
print("8g x3:", la.eval('CBAS.Flip.cur.r.qty'), la.eval('CBAS.Flip.cur.r.cost'), la.eval('CBAS.Flip.Snipe.hitId'))
la.execute('CBAS.Flip.Guard.Alert.Refresh()')
print("Knopf:", la.eval('CBASGuardAlert.buy:GetText()'))
print("Kauf:", run('CBASGuardAlert.buy:GetScript("OnClick")(CBASGuardAlert.buy)'), log()[-1])
la.execute('MONEY=MONEY-240000 FIRE("PLAYER_MONEY")')
print("je Stueck bestaetigt:", la.eval('CBAS.Flip.db().settings.ahStackMode'), la.eval('CBAS.Flip.db().settings.ahStackChecked'), "ausgegeben", la.eval('CBAS.Flip.db().guard[4338].spent'))
# Gegenprobe: AH bucht nur den Feldwert ab -> Umstellen auf Gesamtpreis
la.execute('CBAS.Flip.db().settings.ahStackMode=nil CBAS.Flip.db().settings.ahStackChecked=nil NOW=NOW+60')
tick(3)
la.execute('IRES={{auctionID=23,buyoutAmount=90000,quantity=3}} FIRE("ITEM_SEARCH_RESULTS_UPDATED",{itemID=4338})')
la.execute('CBAS.Flip.Guard.Alert.Refresh()')
print("Kauf 2:", run('CBASGuardAlert.buy:GetScript("OnClick")(CBASGuardAlert.buy)'), log()[-1])
la.execute('MONEY=MONEY-90000 FIRE("PLAYER_MONEY")')
print("Gesamtpreis gelernt:", la.eval('CBAS.Flip.db().settings.ahStackMode'), "ausgegeben", la.eval('CBAS.Flip.db().guard[4338].spent'))
la.execute('IRES={{auctionID=24,buyoutAmount=160000,quantity=3}} FIRE("ITEM_SEARCH_RESULTS_UPDATED",{itemID=4338})')
print("jetzt je Stueck:", la.eval('CBAS.Flip.cur.list[1].unit'))
