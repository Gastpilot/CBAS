# 2.56.0: Flipper > Kisten - Weekly-Beutel (Undermine Satchel von Pix) extra zaehlen
exec(open('/tmp/test59.py').read().split('print("Login:"')[0])
la.execute('''
BAG[2]={itemID=888,stackCount=2,hyperlink="|cff1eff00|Hitem:888::|h[Undermine Satchel]|h|r"}
local gn=C_Item.GetItemNameByID
C_Item.GetItemNameByID=function(id) if id==888 then return "Undermine Satchel" end if id==889 then return "Geheimnisvoller Beutel" end return gn(id) end
''')
print("Login:", run('FIRE("PLAYER_LOGIN")'), la.eval('CBAS.Kisten.state.snap'), la.eval('CBAS.Kisten.state.snapSat'), la.eval('CBAS.db.kisten.ids[888]'))
print("Namen:", la.eval('CBAS.Kisten.KindOfName("Undermine Satchel")'), la.eval('CBAS.Kisten.KindOfName("Ranzen aus Undermine")'), la.eval('CBAS.Kisten.KindOfName("Beschädigte Vorratskiste aus Undermine")'), la.eval('CBAS.Kisten.KindOfName("Leinenbeutel")'))
# Beutel 1: per Benutzen (Hook), 47g
la.execute('''LOOT={{l="|cff|Hitem:5555::|h[Ding]|h|r",n=1}}''')
print("B1:", run('GT=110 C_Container.UseContainerItem(0,2) FIRE("LOOT_OPENED") BAG[2].stackCount=1 MONEY=MONEY+470000 FIRE("BAG_UPDATE_DELAYED") FIRE("LOOT_CLOSED") CBAS.Kisten.Finish()'),
      la.eval('CBAS.db.kisten.sat.opens'), la.eval('CBAS.db.kisten.sat.money'), "Kisten:", la.eval('CBAS.db.kisten.opens'))
# Beutel 2: Quelle = Item-GUID, kein Hook, Beutel verschwindet; nur Gold (12g)
la.execute('LOOTSRC="Item-1-2-3" LOOT={} GT=200 FIRE("BAG_UPDATE_DELAYED")')
print("B2:", run('FIRE("LOOT_OPENED") BAG[2]=nil MONEY=MONEY+120000 FIRE("BAG_UPDATE_DELAYED") FIRE("LOOT_CLOSED") CBAS.Kisten.Finish()'),
      la.eval('CBAS.db.kisten.sat.opens'), la.eval('CBAS.db.kisten.sat.minMoney'), la.eval('CBAS.db.kisten.sat.maxMoney'))
# Kiste weiterhin getrennt
la.execute('LOOT={{l="|cff|Hitem:12360::|h[Arkanit]|h|r",n=1}} GT=300 FIRE("BAG_UPDATE_DELAYED")')
print("Kiste:", run('FIRE("LOOT_OPENED") BAG[1].stackCount=2 MONEY=MONEY+500 FIRE("BAG_UPDATE_DELAYED") FIRE("LOOT_CLOSED") CBAS.Kisten.Finish()'),
      la.eval('CBAS.db.kisten.opens'), la.eval('CBAS.db.kisten.money'), "Beutel:", la.eval('CBAS.db.kisten.sat.opens'))
# Belohnung bei Pix lernen (unbekannter Name)
la.execute('''GetQuestID=function() return 96088 end UnitName=function(u) if u=="npc" then return "Pix Xizzix" end return "Craphunt","Qt" end
GetQuestItemLink=function(k,i) if k=="reward" and i==1 then return "|cff|Hitem:889::|h[Geheimnisvoller Beutel]|h|r" end end''')
print("Lernen:", run('FIRE("QUEST_COMPLETE")'), la.eval('CBAS.db.kisten.ids[889]'))
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("kisten")'), la.eval('CBAS.Suite.titleText:GetText()'))
print("Tab:", run('local b=CBAS.Kisten.UI.tabs[2] b:GetScript("OnClick")(b)'), la.eval('CBAS.Kisten.UI.kind'))
for i in range(1,6): print("  stat",i, la.eval('CBAS.Kisten.UI.stats[%d].l:GetText()'%i), la.eval('CBAS.Kisten.UI.stats[%d].v:GetText()'%i), la.eval('CBAS.Kisten.UI.stats[%d].s:GetText()'%i))
print("  row1", [la.eval('CBAS.Kisten.UI.rows[1].cells[%d]:GetText()'%k) for k in range(1,8)])
print("  foot:", la.eval('CBAS.Kisten.UI.foot:GetText()'))
print("Reset Beutel:", run('local b=CBAS.Kisten.UI.reset b:GetScript("OnClick")(b) b:GetScript("OnClick")(b)'), la.eval('CBAS.db.kisten.sat.opens'), "Kisten bleiben:", la.eval('CBAS.db.kisten.opens'), la.eval('CBAS.db.kisten.ids[888]'))
print("  leer:", la.eval('CBAS.Kisten.UI.empty:IsShown()'))
print("Tab Kisten:", run('local b=CBAS.Kisten.UI.tabs[1] b:GetScript("OnClick")(b)'), la.eval('CBAS.Kisten.UI.stats[1].l:GetText()'), la.eval('CBAS.Kisten.UI.stats[1].v:GetText()'))
