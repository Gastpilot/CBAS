# 2.55.0: Flipper > Preiswache (eigene Hoechstpreise, Sniper prueft immer wieder)
src=open('/tmp/test22.py').read().split('la.execute(\'FIRE("AUCTION_HOUSE_SHOW")\')')[0]
exec(src)
la.execute('''
TICKS={} C_Timer.NewTicker=function(s,f) local t={f=f,Cancel=function(self) self.dead=true end} table.insert(TICKS,t) return t end
SOUNDS=0 PlaySound=function() SOUNDS=SOUNDS+1 end
NOTES={} RaidWarningFrame={} RaidNotice_AddMessage=function(f,t) table.insert(NOTES,t) end
NOW=100 GetTime=function() return NOW end
''')
la.execute('FIRE("AUCTION_HOUSE_SHOW")')
for f in list(la.globals().TIMERS.values()): f()
def tick(n=1):
    for _ in range(n):
        la.execute('NOW=NOW+0.3 for _,t in ipairs(TICKS) do if not t.dead then t.f() end end')
G='CBAS.Flip.Guard'
for t in ["12g 50s","12,5","80s","75k","1g5s","","abc","0"]:
    print("Preis", repr(t), la.eval('%s.ParseMoney(%r)'%(G,t)))
print("Set:", la.eval('select(2,%s.Set("|cffffffff|Hitem:4338::|h[Seidenstoff]|h|r","2s",5))'%G))
print("Set ID:", la.eval('select(2,%s.Set("8838","1g"))'%G))
print("Set falsch:", la.eval('select(2,%s.Set("Gibtsnicht","1g"))'%G), "|", la.eval('select(2,%s.Set("4338","xyz"))'%G))
print("Aktiv:", list(la.eval('%s.Active()'%G).values()))
print("Queue:", list(la.eval('CBAS.Flip.Auto.BuildQueue()').values())[:3])
print("an:", run('CBAS.Flip.Snipe.Toggle(true)'))
seen=[]
for i in range(6):
    tick(3); seen.append(log()[-1])
    la.execute('RES={} FIRE("COMMODITY_SEARCH_RESULTS_UPDATED",%s)'%log()[-1].split()[1])
print("Suchen (nur Wache, immer wieder):", seen, "| Runde", la.eval('CBAS.Flip.Snipe.round'))
print("Status:", la.eval('CBAS.Flip.Snipe.Status()'))
tick(3); cur=int(log()[-1].split()[1])
while cur!=4338:
    la.execute('RES={} FIRE("COMMODITY_SEARCH_RESULTS_UPDATED",%d)'%cur); tick(3); cur=int(log()[-1].split()[1])
la.execute('RES={{unitPrice=150,quantity=3},{unitPrice=300,quantity=10}} FIRE("COMMODITY_SEARCH_RESULTS_UPDATED",4338)')
print("Treffer:", la.eval('CBAS.Flip.Snipe.Status()'), "Ton:", la.globals().SOUNDS, "Bild:", list(la.globals().NOTES.values()))
AL='CBAS.Flip.Guard.Alert'
def alert():
    la.execute('%s.Refresh()'%AL)
    return [la.eval('CBASGuardAlert.head:GetText()'), la.eval('CBASGuardAlert.buy:GetText()'), la.eval('CBASGuardAlert.body:GetText()'), la.eval('CBASGuardAlert.hint:GetText()')]
print("Fenster:", la.eval('CBASGuardAlert:IsShown()'), alert())
print("Klick 1:", run('CBASGuardAlert.buy:GetScript("OnClick")(CBASGuardAlert.buy)'), log()[-1], alert()[:2])
la.execute('FIRE("COMMODITY_PRICE_UPDATED", 150, 450)')
print("Preis da:", alert()[:2])
print("Klick 2:", run('CBASGuardAlert.buy:GetScript("OnClick")(CBASGuardAlert.buy)'), log()[-1])
la.execute('FIRE("COMMODITY_PURCHASE_SUCCEEDED")')
print("Fertig:", alert()[:3])
print("Taste belegt:", run('GetBindingKey=function(k) if k=="CBAS_FLIPSTEP" then return "F5" end end'), la.eval('CBAS.Flip.Guard.HowToBuy()'))
print("gekauft:", la.eval('CBAS.Flip.db().guard[4338].bought'), "Treffer:", la.eval('CBAS.Flip.db().guard[4338].hits'), "Rest:", la.eval('%s.Left(CBAS.Flip.db().guard[4338])'%G))
# zweiter Treffer: nur noch 2 Stueck
for i in range(8):
    tick(3); cur=int(log()[-1].split()[1])
    if cur==4338: break
    la.execute('RES={} FIRE("COMMODITY_SEARCH_RESULTS_UPDATED",%d)'%cur)
la.execute('RES={{unitPrice=100,quantity=10}} FIRE("COMMODITY_SEARCH_RESULTS_UPDATED",4338)')
print("Taste:", step(), log()[-1])
la.execute('FIRE("COMMODITY_PRICE_UPDATED", 100, 200) CBAS.Flip.Step() FIRE("COMMODITY_PURCHASE_SUCCEEDED")')
print("Menge erreicht:", la.eval('CBAS.Flip.db().guard[4338].on'), "Aktiv:", list(la.eval('%s.Active()'%G).values()))
la.execute('INSERTED={} ChatEdit_InsertLink=function(l) table.insert(INSERTED,l) end')
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("preiswache")'), la.eval('CBAS.Suite.titleText:GetText()'))
U='CBAS.Flip.Guard.UI'
for i in range(1,3): print("  row",i,[la.eval('%s.rows[%d].cells[%d]:GetText()'%(U,i,k)) for k in range(1,9)], la.eval('%s.rows[%d].onoff:GetText()'%(U,i)))
print("  summe:", la.eval('%s.sum:GetText()'%U))
print("  status:", la.eval('%s.status:GetText()'%U), "|", la.eval('%s.start:GetText()'%U))
print("Tooltip:", run('local r=%s.rows[1] r:GetScript("OnEnter")(r) r:GetScript("OnLeave")(r)'%U))
print("Bearbeiten:", run('local r=%s.rows[2] r:GetScript("OnClick")(r,"LeftButton")'%U), la.eval('%s.price:GetText()'%U), la.eval('%s.qty:GetText()'%U))
print("Speichern:", run('%s.price:SetText("3s") %s.qty:SetText("") %s:Save()'%(U,U,U)), la.eval('%s.msg:GetText()'%U))
print("Pause:", run('local r=%s.rows[1] r:GetScript("OnClick")(r,"RightButton")'%U), list(la.eval('%s.Active()'%G).values()))
print("Entfernen:", run('local b=%s.rows[1].del b:GetScript("OnClick")(b) b:GetScript("OnClick")(b)'%U), [k for k in la.eval('CBAS.Flip.db().guard').keys()])
print("Shift-Klick:", run('%s.item:SetFocus() ChatEdit_InsertLink("|cff|Hitem:7076::|h[Erde]|h|r")'%U), la.eval('%s.item.linkText'%U))
print("Schalter aus:", run('local cb=%s.only cb:SetChecked(false) cb:GetScript("OnClick")(cb)'%U), la.eval('CBAS.Flip.db().settings.guardOnly'))
la.execute('CBAS.Flip.Snipe.list=nil NOW=NOW+60'); tick(3)
print("  gemischte Liste:", la.eval('#CBAS.Flip.Snipe.list'), la.eval('CBAS.Flip.Snipe.list[1]'))
print("Groesse:", run('%s:Layout(1600,900)'%U), la.eval('%s.nrows'%U))
print("Slash:", run('SlashCmdList["CBAS"]("wache")'))
print("aus:", run('CBAS.Flip.Snipe.Toggle(false)'))
# 2.58.1: Ueberspringen, Warum?, Status
la.execute('CBAS.Flip.Snipe.Toggle(true)')
print("Status:", la.eval('CBAS.Flip.Snipe.Status()'))
