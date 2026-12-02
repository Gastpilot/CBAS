# 2.38.0: frei ziehbares Fenster, GScout neu (Kennzahlen = Schnellfilter, Chips, dynamische Zeilen/Spalten,
# Karteikarte mit Notiz-Reiter), Export fuer Google Sheets
exec(open('/tmp/test39.py').read().split('# 2.29.2:')[0])
print("=== 2.38.0 ===")
la.execute("UIParent._w=1920 UIParent._h=1080")
print("GScout öffnen:", run('CBAS.Suite:Toggle("gscout") CBAS.UI:Refresh()'))
print("Startgröße:", ev('CBAS.Suite.frame._cbasW'), ev('CBAS.Suite.frame._cbasH'), "| Zeilen:", ev('CBAS.UI.visRows'), "| Liste breit:", ev('CBAS.UI.listW'))
print("Zusatzspalten klein:", ev('CBAS.UI.activeCols.days and "ja" or "nein"'))
print("Größer ziehen:", run('CBAS.Suite:SetFrameSize(1500, 900) CBAS.Suite:Layout()'))
print("  neu:", ev('CBAS.db.settings.frameSize[1]'), ev('CBAS.db.settings.frameSize[2]'), "| Zeilen:", ev('CBAS.UI.visRows'), "| Zeilenobjekte:", ev('#CBAS.UI.rows'), "| Liste breit:", ev('CBAS.UI.listW'), "| Karte:", ev('CBAS.UI.detailW'))
print("  Zusatzspalten:", ev('CBAS.UI.activeCols.days and "Raidtage" or "-"'), ev('CBAS.UI.activeCols.seen and "Gesehen" or "-"'), ev('CBAS.UI.activeCols.ilvl and "iLvl" or "-"'))
print("  Zelle Gesehen:", run('CBAS.UI:Refresh()'), ev('CBAS.UI.rows[1].cells[12]:GetText()'))
print("Zu klein -> Minimum:", run('CBAS.Suite:SetFrameSize(300, 200) CBAS.Suite:Layout()'), ev('CBAS.Suite.frame._cbasW'), ev('CBAS.Suite.frame._cbasH'), ev('CBAS.db.settings.frameSize'))
print("Rechtsklick Griff:", run('CBAS.Suite:SetFrameSize(1200,700) CBAS.Suite.grip._scripts.OnClick()'), ev('CBAS.Suite.frame._cbasW'))
print("Andere Ansicht groß:", run('CBAS.Suite:SetFrameSize(1400,800) CBAS.Suite:Select("settings")'), ev('CBAS.Settings.panel.whLbl:GetText()'))
print("Zurück:", run('CBAS.Suite:Select("gscout")'), ev('CBAS.UI.visRows'))
# Kennzahlen
la.execute('''for _,g in pairs(CBAS.db.guilds) do if g.name=="Bravo" then g.favorite=true g.firstSeen=time() end end CBAS.UI:Refresh()''')
print("Kennzahlen:", [(ev('CBAS.UI.kpis[%d].key'%i), ev('CBAS.UI.kpis[%d].count'%i)) for i in range(1,6)])
print("Klasse-Kachel:", ev('CBAS.UI.kpis[3].lbl:GetText()'))
for k in ["me","fav","new","hot"]:
    run('CBAS.UI:SetQuick("%s")'%k)
    print("  nur", k, "->", [ev('CBAS.UI.list[%d].g.name'%i) for i in range(1,ev('#CBAS.UI.list')+1)], "aktiv:", ev('CBAS.UI.kpis[%d].active'%({"me":3,"fav":5,"new":4,"hot":2}[k])))
print("nochmal klicken = alle:", run('CBAS.UI:SetQuick("hot")'), ev('CBAS.UI.quick'), ev('#CBAS.UI.list'))
print("Signatur enthält Schnellfilter:", ev('CBAS.UI:ListScanSig()'))
# Chips
print("Chip:", run('local c=CBAS.UI.cbFaction c:SetChecked(true) c._scripts.OnClick(c) c:SetChecked(false) c._scripts.OnClick(c)'), ev('CBAS.UI.cbFaction:GetChecked()'))
# leere Liste
print("Leer:", run('CBAS.UI.search:SetText("zzzz") CBAS.UI:Refresh()'), ev('CBAS.UI.empty:GetText()').split("\n")[0], ev('CBAS.UI.empty:IsShown()'))
la.execute('CBAS.UI.search:SetText("") CBAS.UI:Refresh()')
# Karteikarte
print("Karte:", run('CBAS.UI.selected=CBAS.UI.list[1].key CBAS.UI.tab="profile" CBAS.UI:UpdateDetail()'), ev('CBAS.UI.dTitle:GetText()'), "|", ev('CBAS.UI.dSub:GetText()'), "|", ev('CBAS.UI.dScore:GetText()'))
print("Notiz-Reiter:", run('CBAS.UI.tab="notes" CBAS.UI:UpdateDetail()'), ev('CBAS.UI.dNotePage:IsShown()'), ev('CBAS.UI.dScroll:IsShown()'))
print("Wertung:", run('CBAS.UI.rateBtns[4]:GetScript("OnClick")()'), ev('CBAS.UI:Sel().rating'), ev('CBAS.UI.tabBtns[4]:GetText()'))
print("Keine Auswahl:", run('CBAS.UI.selected=nil CBAS.UI.tab="profile" CBAS.UI:UpdateDetail()'), ev('CBAS.UI.dSub:GetText()'))
# Sheets
print("Sheets-Menü:", run('CBAS.UI:ToggleExportMenu() CBAS.UI.sheetBtn:GetScript("OnClick")()'), ev('CBAS.UI.expMenu:IsShown()'))
txt=ev('CBAS.UI.sheetFrame.eb:GetText()')
lines=txt.split("\n")
print("Kopf:", lines[0].split("\t")[:6], "Spalten:", len(lines[0].split("\t")))
print("Zeilen:", len(lines)-1, "| erste:", lines[1].split("\t")[:7], "| gleiche Spaltenzahl:", all(len(l.split("\t"))==len(lines[0].split("\t")) for l in lines))
print("Info:", ev('CBAS.UI.sheetFrame.info:GetText()'))
print("Zelle säubern:", ev('CBAS.UI.SheetCell("|cffff0000rot|r\\tTab\\nZeile|x;y")'), ev('CBAS.UI.SheetCell("=SUMME(A1)")'), ev('CBAS.UI.SheetCell("-5")'), ev('CBAS.UI.SheetCell("a;b",";")'))
print("Semikolon:", run('CBAS.db.settings.sheet.sep=";" CBAS.UI:ShowSheetExport()'), ev('CBAS.UI.sheetFrame.eb:GetText()').split("\n")[0][:60])
print("Spieler/alle:", run('CBAS.db.settings.sheet.all=true CBAS.UI:ShowSheetExport("players")'), ev('CBAS.UI.sheetFrame.eb:GetText()').split("\n")[0])
print("Slash sheet:", run('CBAS.db.settings.sheet=nil SlashCmdList["CBAS"]("sheet")'), ev('CBAS.db.settings.sheet.kind'), repr(ev('CBAS.db.settings.sheet.sep')))
print("Tippen setzt zurück:", run('local e=CBAS.UI.sheetFrame.eb e:SetText("x") e._scripts.OnTextChanged(e,true)'), ev('#CBAS.UI.sheetFrame.eb:GetText()') > 10)
print("Nebenfenster ziehbar:", ev('CBAS.UI.sheetFrame._cbasGrip ~= nil'))
print("CSV weiter da:", run('CBAS.UI:ShowExport()'), ev('CBAS.UI.exportFrame.eb:GetText()').split("\n")[0][:40])
# DBM mithoeren: Client-Sprache als Flaggen-Quelle
CF='CBAS.ChatFlags'
def dbm(sender, loc, cmd="V"):
    msg="\t3\t%s\t20261124\t12.1.26\t12.1.26\t%s\ttrue\t0\t0\t0"%(cmd,loc)
    la.eval('function(m,s) for _,fr in ipairs(FRAMES) do if fr.h then fr.h(fr,"CHAT_MSG_ADDON","D5",m,"RAID",s) end end end')(msg, sender)
dbm("Jean-Dupont","frFR"); dbm("Ivan-Petrov","ruRU"); dbm("Hans-Huber","deDE"); dbm("Joe-Smith","enUS"); dbm("Ana-Silva","ptBR"); dbm("Xx-Yy","deDE","GV")
for n in ["Jean Dupont","Ivan Petrov","Hans Huber","Joe Smith","Ana Silva","Xx Yy"]:
    print("DBM", n, ":", ev(CF+'.CountryOf("%s")'%n))
la.execute(CF+'.OnAddon("C:AT","Hans-Huber")')
print("CBAS schlägt DBM:", ev(CF+'.CountryOf("Hans Huber")'))
print("Gespeichert:", ev('CBAS.db.country["Jean Dupont"].d'), "| Zähler:", ev(CF+'.dbmCount'))
print("Kaputt:", run(CF+'.OnDBM("murks","A-B") '+CF+'.OnDBM(nil,nil) '+CF+'.OnDBM(string.rep("x",400),"A-B")'))
# feste Kompositionen zoomen
print("Warri groß:", run('CBAS.Suite:SetFrameSize(1500,900) CBAS.Suite:Select("warri")'), round(ev('CBAS.Suite.panels.warri._fit'),2), "| Mage:", run('CBAS.Suite:Select("mage")'), ev('#CBAS.Mage.UI.rows') if ev('CBAS.Mage.UI') else None)
for m in ["home","tracker","chars","gildenlos","geier","cihi","flipper","tank","tankgear","fury","furygear","settings"]:
    print("  Ansicht", m, run('CBAS.Suite:Select("%s")'%m), ev('CBAS.Suite.panels["%s"]._lw'%m))
print("Zurück klein:", run('CBAS.Suite:SetFrameSize(1036,577) CBAS.Suite:Layout() CBAS.Suite:Select("warri")'), ev('CBAS.Suite.panels.warri._fit'))
# 2.38.1: Geierwacht/CIHI im Battleground aus, auch mit bgActive
la.execute('CBAS.db.settings.bgActive=true IsInInstance=function() return true,"pvp" end CBAS.UpdateBG()')
la.execute('CBAS.Geier.lastError=nil N0=#CBAS.Geier.db().history')
la.eval('function() for _,fr in ipairs(FRAMES) do if fr.h then fr.h(fr,"CHAT_MSG_LOOT","Bedarf-Wurf - 87 für [Schwert] von Hans") end end end')()
print("BG: aus?", ev('CBAS.off'), "| InBG:", ev('CBAS.InBG()'), "| Verlauf unverändert:", ev('#CBAS.Geier.db().history==N0'))
la.execute('IsInInstance=function() return false,"none" end CBAS.UpdateBG()')
print("draußen wieder:", ev('CBAS.InBG()'))
# 2.38.2: Seitenleiste als Aufklappmenue
la.execute('CBAS.Suite:Select("tracker")')
def vis(id): return ev('(function() for _,l in pairs(CBAS.Suite.subBtns) do for _,b in ipairs(l) do if b.id=="%s" then return b:IsShown() end end end end)()'%id)
print("Tracker offen:", ev('CBAS.Suite.navOpen'), "| Tracker sichtbar:", vis("tracker"), "| Gildenlose sichtbar:", vis("gildenlos"), "| Zeichen Lage:", ev('CBAS.Suite.tabs.home.chev:GetText()'), "GScout:", ev('CBAS.Suite.tabs.gscout.chev:GetText()'))
print("Klick GScout:", run('CBAS.Suite.tabs.gscout:GetScript("OnClick")()'), ev('CBAS.Suite.current'), "| Gildenlose:", vis("gildenlos"), "| Tracker:", vis("tracker"))
print("Einstellungen lässt offen:", run('CBAS.Suite:Select("settings")'), ev('CBAS.Suite.navOpen'))
print("Hauptpunkte immer da:", all(ev('CBAS.Suite.tabs["%s"]:IsShown()'%m) for m in ["home","gscout","geier","flipper","warri"]))
