# 2.27.0: Mage-Dienste (Portale, Wasser & Essen), Lage-Zeilen Mage + Addons, GScout "Weiter scannen"
exec(open('/tmp/test34.py').read().split('print("Einstellungen:"')[0])
run=la.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
ev=la.eval
la.execute('''
UnitClass=function(u) return "Magier","MAGE" end
UnitExists=function(u) return u=="player" end
KNOWN={[11416]=true,[11417]=true,[10140]=true,[10145]=true}
IsPlayerSpell=function(id) return KNOWN[id] or false end
ITEMS={[8079]=40,[8076]=0,[17032]=3}
GetItemCount=function(id) return ITEMS[id] or 0 end
InCombatLockdown=function() return false end
OPENED=nil ChatFrame_OpenChat=function(t) OPENED=t end
ChatFrame_SendTell=nil
INVITED=nil C_PartyInfo={InviteUnit=function(n) INVITED=n end, LeaveParty=function() LEFT=true end}
GetChannelList=function() return 1,"Allgemein",false,2,"Handel - Stadt",false end
TRADEMONEY=0 GetTargetTradeMoney=function() return TRADEMONEY end
ACCEPTED=false AcceptTrade=function() ACCEPTED=true end
TRADED=nil InitiateTrade=function(u) TRADED=u end
TRADEITEMS={} GetTradePlayerItemInfo=function(i) return TRADEITEMS[i] end
BAG={[0]={[1]=8079,[2]=8079,[3]=8076}}
C_Container={GetContainerNumSlots=function(b) return BAG[b] and 3 or 0 end,
  GetContainerItemID=function(b,s) return BAG[b] and BAG[b][s] end,
  PickupContainerItem=function(b,s) CURSOR=BAG[b][s] end}
ClickTradeButton=function(i) TRADEITEMS[i]="item"..tostring(CURSOR) end
ERR_TRADE_COMPLETE="Handel abgeschlossen."
''')
# Login-Ereignis erneut fuer das Mage-Modul (jetzt als Magier)
la.execute('for _,fr in ipairs(FRAMES) do if fr.h then fr.h(fr,"PLAYER_LOGIN") end end')
MG='CBAS.Mage'
print("Magier:", ev(MG+'.IsMage()'), "| Taste:", ev(MG+'.button ~= nil'))
for txt, w in [("WTB port to IF pls", False), ("suche Portal nach Orgrimmar", False), ("any mage for water?", False),
               ("WTS port to IF 1g", False), ("port sw?", True), ("lol port", False), ("brauche essen und wasser bitte", False)]:
    r = la.eval('function(t,w) local r='+MG+'.Parse(t,w) return r and (r.kind..":"..tostring(r.dest)..(r.food and "+essen" or "")) or "-" end')(txt, w)
    print("  Parse:", repr(txt), "->", r)
st=ev(MG+'.Stock()')
print("Vorrat:", st.water, st.food, st.runes, [p.key for p in st.portals.values()])
# Ohne Kunden: Essen fehlt -> zaubern; Wasser 40 < 6 Stacks -> zuerst Wasser
print("Schritt leer:", ev(MG+'.Next().text'), "| cast:", ev(MG+'.Next().cast'))
la.execute('ITEMS[8079]=200 ITEMS[8076]=60 '+MG+'.Dirty()')
print("Schritt Vorrat voll:", ev(MG+'.Next().text'))
print("Werbung:", run(MG+'.Step()'), ev('OPENED'))
print("danach:", ev(MG+'.Next().text'))
# Kunde im Handelschat
la.execute('FIRE("CHAT_MSG_CHANNEL","WTB port to Ironforge pls","Kunde-Eins","","2. Handel - Stadt","","",0,2,"Handel - Stadt")')
print("Kunden:", ev('#'+MG+'.customers'), ev(MG+'.customers[1].full'), ev(MG+'.customers[1].dest'), ev(MG+'.customers[1].src'))
print("1:", ev(MG+'.Next().text'), run(MG+'.Step()'), ev('OPENED'))
print("2:", ev(MG+'.Next().text'), run(MG+'.Step()'), ev('INVITED'))
print("3:", ev(MG+'.Next().text'))
la.execute('IsInGroup=function() return true end UnitExists=function(u) return u=="party1" or u=="player" end '
           'local on=UnitName UnitName=function(u) if u=="party1" or u=="NPC" then return "Kunde","Eins" end return on(u) end')
print("4 (in Gruppe, erst zahlen):", ev(MG+'.Next().text'), run(MG+'.Step()'), ev('TRADED'))
la.execute('TradeFrame=CreateFrame("Frame") TradeFrame:Show() FIRE("TRADE_SHOW")')
print("5 Handel ohne Gold:", ev(MG+'.Next().text'))
la.execute('TRADEMONEY=10000 FIRE("TRADE_MONEY_CHANGED")')
print("6:", ev(MG+'.Next().text'), run(MG+'.Step()'), ev('ACCEPTED'))
la.execute('TradeFrame:Hide() FIRE("TRADE_CLOSED") FIRE("UI_INFO_MESSAGE",0,"Handel abgeschlossen.")')
print("7:", ev(MG+'.Next().text'), "| cast:", ev(MG+'.Next().cast'))
# sichere Taste: PreClick setzt den Zauber
b='CBASMageButton'
print("Taste PreClick:", run(b+'._scripts.PreClick('+b+')'), "| Ziel:", ev(MG+'.pending and '+MG+'.pending.cast'))
la.execute(b+'._scripts.PostClick('+b+') FIRE("UNIT_SPELLCAST_SUCCEEDED","player","x",11416)')
print("8:", ev(MG+'.Next().text'), run(MG+'.Step()'), ev('LEFT'), "| Kunden:", ev('#'+MG+'.customers'))
print("Heute:", [x for x in la.eval('function() return {'+MG+'.Today()} end')().values()])
# Wasser-Kunde per Fluestern, Handel befuellen
la.execute('FIRE("CHAT_MSG_WHISPER","hast du wasser?","Kunde-Eins")')
c=MG+'.customers[1]'
la.execute(c+'.state="group" TRADEITEMS={} TRADEMONEY=0 TradeFrame:Show() FIRE("TRADE_SHOW")')
print("Wasser 1:", ev(MG+'.Next().text'), run(MG+'.Step()'), [x for x in la.globals().TRADEITEMS.values()])
print("Wasser 2:", ev(MG+'.Next().text'))
la.execute('TRADEMONEY=10000')
print("Wasser 3:", ev(MG+'.Next().text'))
# Oberflaeche
print("Tab:", run('CBAS.Suite:Toggle("mage")'), ev('CBAS.Suite.titleText:GetText()'), "|", ev(MG+'.UI.step:GetText()'))
print("Zeilen:", run(MG+'.UI:Refresh()'), ev('CBAS.Mage.UI.rows[1].name:GetText()'), "|", ev('CBAS.Mage.UI.rows[1].what:GetText()'))
print("Art umschalten:", run('CBAS.Mage.UI.kindBtn._scripts.OnClick()'), ev(c+'.kind'))
print("Preis ändern:", run('local e=CBAS.Mage.UI.edits[1] e:SetText("2,5") e._scripts.OnEnterPressed(e)'), ev(MG+'.db().portalPrice'))
print("Seitenleiste:", sorted(la.eval('CBAS.Suite.tabs').keys()))
# Lage
print("Lage:", run('CBAS.Suite:Select("home") CBAS.Cockpit:Refresh()'))
for i in range(1,8):
    r=ev('(CBAS.Cockpit.rows[%d] or {}).r'%i)
    if r: print("  ", r.prio, r.state, r.cat, "|", r.title)
# Einstellungen
print("Einstellungen Mage:", run('CBAS.Suite:Select("settings") CBAS.Settings.SelectCat("mage")'), ev('CBAS.Settings.panel.cat'))
# GScout: Weiter scannen
la.execute('NOWT=(NOWT or 0) GetTime=function() return NOWT end C_FriendList={SendWho=function(q) LASTQ=q end,GetNumWhoResults=function() return 0 end,GetWhoInfo=function() end}')
for i in range(6):
    la.execute('NOWT=NOWT+10')
    print("  Scan:", ev('CBAS.SmartScanLabel()'), "->", run('CBAS.SmartScanStep()'), ev('LASTQ'))
print("Sperre:", run('CBAS.SmartScanStep()'), ev('CBAS.UI.nextBtn:GetText()'))
print("Menü:", run('CBAS.UI:ToggleScanMenu()'), ev('CBAS.UI.scanMenu:IsShown()'), ev('CBAS.UI.zoneBtn:GetText()'))
# 2.29.0: "Liste scannen" - angezeigte Liste von oben nach unten
la.execute('for _,n in ipairs({"Alpha","Bravo","Charlie","Delta"}) do CBAS.GetGuild(n, nil, true, "test") end')
la.execute('CBAS.UI:HideScanMenu() CBAS.Suite:Select("gscout") CBAS.UI.instFilter=nil CBAS.UI.sortKey="name" CBAS.UI.sortDesc=false if CBAS.UI.cbBlacklist then CBAS.UI.cbBlacklist:SetChecked(false) end CBAS.UI:Refresh() CBAS.db.settings.listScan=nil for _,g in pairs(CBAS.db.guilds) do g.whoScanT=nil end')
n=ev('#CBAS.UI.list')
print("Liste:", n, ev('CBAS.UI.listBtn:GetText()'))
names=[ev('CBAS.UI.list[%d].g.name'%i) for i in range(1,min(n,4)+1)]
got=[]
for i in range(min(n,4)):
    la.execute('NOWT=NOWT+10')
    run('CBAS.UI:ListScanStep()')
    got.append((ev('LASTQ'), ev('CBAS.UI.selected and CBAS.db.guilds[CBAS.UI.selected] and CBAS.db.guilds[CBAS.UI.selected].name'), ev('CBAS.UI:ListScanLabel()')))
print("Reihenfolge Liste:", names)
print("Gescannt:", got)
la.execute('NOWT=NOWT+1')
print("Sperre:", run('CBAS.UI:ListScanStep()'), ev('CBAS.UI.listBtn:GetText()'))
# alles frisch gescannt -> Meldung statt /who
la.execute('for _,g in pairs(CBAS.db.guilds) do g.whoScanT=time() end NOWT=NOWT+10 LASTQ=nil')
print("alles frisch:", run('CBAS.UI:ListScanStep()'), ev('LASTQ'))
print("Slash:", run('CBAS.db.settings.listScan=nil for _,g in pairs(CBAS.db.guilds) do g.whoScanT=nil end NOWT=NOWT+10 SlashCmdList.CBAS("liste")'), ev('LASTQ'))
# 2.29.1: Listen-Scan folgt der eigenen Sortierung; Spalte "Sucht"
la.execute('''local m={Alpha=5,Bravo=40,Charlie=12,Delta=25} for _,g in pairs(CBAS.db.guilds) do if m[g.name] then g.memberCount=m[g.name] end g.whoScanT=nil end
CBAS.UI.sortKey="members" CBAS.UI.sortDesc=true CBAS.UI:Refresh()''')
print("Reihenfolge Anzeige (Größe ab):", [ev('CBAS.UI.list[%d].g.name'%i) for i in range(1,ev('#CBAS.UI.list')+1)])
got=[]
for i in range(3):
    la.execute('NOWT=NOWT+10')
    run('CBAS.UI:ListScanStep()')
    got.append(ev('LASTQ'))
    if i==0:
        # Daten aendern sich waehrend des Scans: Charlie wird riesig -> Reihenfolge bleibt fest
        la.execute('for _,g in pairs(CBAS.db.guilds) do if g.name=="Charlie" then g.memberCount=99 end end CBAS.UI:Refresh()')
print("Scan-Reihenfolge:", got, "| Label:", ev('CBAS.UI:ListScanLabel()'))
print("Reihenfolge-Text:", ev('CBAS.UI:ListScanOrderText()'))
# Umsortieren -> wieder oben
la.execute('for _,g in pairs(CBAS.db.guilds) do g.whoScanT=nil end CBAS.UI.sortKey="name" CBAS.UI.sortDesc=true CBAS.UI:Refresh() NOWT=NOWT+10')
print("nach Umsortieren:", ev('CBAS.UI:ListScanLabel()'), run('CBAS.UI:ListScanStep()'), ev('LASTQ'))
print("Sortierung gemerkt:", ev('CBAS.db.settings.gsSort[1]'), ev('CBAS.db.settings.gsSort[2]'))
# Spalte Sucht
la.execute('''for _,g in pairs(CBAS.db.guilds) do if g.name=="Bravo" then g.wanted={PRIEST=true,MAGE=true,TANK=true} g.wantedTime=time() end
if g.name=="Delta" then g.wanted={WARRIOR=true,ROGUE=true,HUNTER=true,DRUID=true,SHAMAN=true} g.wantedTime=time()-40*86400 end end
CBAS.UI:Refresh()''')
for i in range(1,ev('#CBAS.UI.list')+1):
    nm=ev('CBAS.UI.list[%d].g.name'%i)
    if nm in ("Bravo","Delta"):
        print("  Sucht", nm, ":", ev('CBAS.UI.WantedIcons(CBAS.UI.list[%d].g)'%i))
print("Kopf:", [ev('CBAS.UI.headers[%d].col.label'%i) for i in range(1,11)])
la.execute('CBAS.UI.sortKey="wanted" CBAS.UI.sortDesc=true CBAS.UI:Refresh()')
print("nach 'Sucht' sortiert (Mage zuerst):", [ev('CBAS.UI.list[%d].g.name'%i) for i in range(1,4)])
print("Zelle:", ev('CBAS.UI.rows[1].cells[CBAS.UI.CI.wanted]:GetText()')[:60])
# 2.29.2: "Ohne Mini" blendet Ein-Charakter-Gilden unter 60 aus (Bankgilden)
la.execute('''for _,n in ipairs({"Bank1","Bank2","Twink60","Notiz1"}) do CBAS.GetGuild(n, nil, true, "test") end
for _,g in pairs(CBAS.db.guilds) do
  if g.name=="Bank1" then g.members={["Lager Eins"]={level=5}} g.memberCount=1 end
  if g.name=="Bank2" then g.members={} g.memberCount=1 end
  if g.name=="Twink60" then g.members={["Max Mustermann"]={level=60}} g.memberCount=1 end
  if g.name=="Notiz1" then g.members={["Lager Zwei"]={level=1}} g.memberCount=1 g.notes="Freunde" end
  g.whoScanT=nil
end
CBAS.UI.sortKey="name" CBAS.UI.sortDesc=false CBAS.UI.cbRecruit:SetChecked(false) CBAS.UI.cbTop:SetChecked(false) CBAS.UI:Refresh()''')
names=lambda: [ev('CBAS.UI.list[%d].g.name'%i) for i in range(1,ev('#CBAS.UI.list')+1)]
print("Ohne Mini an:", ev('CBAS.UI.cbMini:GetChecked()'), names(), "| ausgebl.:", ev('CBAS.UI.hiddenMini'))
print("Status:", ev('CBAS.UI.status:GetText()').split("\n")[0])
la.execute('NOWT=NOWT+10 CBAS.UI.scanOrder=nil')
seen=[]
for i in range(8):
    la.execute('NOWT=NOWT+10'); run('CBAS.UI:ListScanStep()'); seen.append(ev('LASTQ'))
print("Liste scannen ohne Bankgilden:", [x for x in dict.fromkeys(seen)])
la.execute('CBAS.UI.cbMini:SetChecked(false) CBAS.UI.cbMini._scripts.OnClick(CBAS.UI.cbMini)')
print("Ohne Mini aus:", names(), "| gemerkt:", ev('CBAS.db.settings.gsShowMini'))
la.execute('CBAS.UI.cbMini:SetChecked(true) CBAS.UI.cbMini._scripts.OnClick(CBAS.UI.cbMini)')
print("wieder an:", ev('CBAS.db.settings.gsShowMini'), ev('#CBAS.UI.list'))
# 2.42.2: Mini = weniger als 10 bekannte Mitglieder (auch mit 60er), Grenze per /crap mini
la.execute('''for _,n in ipairs({"Klein9","Gross15","Gesehen12"}) do CBAS.GetGuild(n, nil, true, "test") end
for _,g in pairs(CBAS.db.guilds) do
  if g.name=="Klein9" then g.members={["Hans Neun"]={level=60}} g.memberCount=9 end
  if g.name=="Gross15" then g.members={} g.memberCount=15 end
  if g.name=="Gesehen12" then g.members={} for i=1,12 do g.members["Spieler "..i]={level=30} end g.memberCount=3 end
end CBAS.UI:Refresh()''')
nm=names()
print("Mini<10:", nm)
assert "Klein9" not in nm and "Twink60" not in nm and "Gross15" in nm and "Gesehen12" in nm and "Notiz1" in nm
run('SlashCmdList["CBAS"]("mini 5")'); la.execute('CBAS.UI:Refresh()')
print("Mini<5:", names(), ev('CBAS.UI.MiniSize()'))
assert "Klein9" in names()
la.execute('CBAS.db.settings.gsMiniSize=nil')
