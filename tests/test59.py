# 2.52.0: Flipper > Kisten (Vorratskisten aus Undermine)
exec(open('/tmp/test30.py').read().split('print("Einstellungen:"')[0])
la.execute('''
GT=100 GetTime=function() return GT end
MONEY=50000 GetMoney=function() return MONEY end
BAG={[1]={itemID=777,stackCount=3,hyperlink="|cffffffff|Hitem:777::|h[Beschädigte Vorratskiste aus Undermine]|h|r"}}
C_Container=C_Container or {}
C_Container.GetContainerNumSlots=function(b) if b==0 then return 4 end return 0 end
C_Container.GetContainerItemInfo=function(b,s) if b==0 then return BAG[s] end end
C_Container.UseContainerItem=function() end
C_Item=C_Item or {} C_Item.GetItemNameByID=function(id) if id==777 then return "Beschädigte Vorratskiste aus Undermine" end return "X"..id end
C_Item.GetItemInfo=function(l) local id=tonumber(tostring(l):match("item:(%d+)")) if id==12360 then return "Arkanit",l,3,nil,nil,nil,nil,20,nil,1,25000,7,0,0 end if id==9999 then return "Gebunden",l,3,nil,nil,nil,nil,1,nil,1,500,4,0,1 end return "Ding",l,1,nil,nil,nil,nil,20,nil,1,100,7,0,0 end
LOOTSRC="Item-1-2-3" LOOT={}
GetLootSourceInfo=function(i) return LOOTSRC end
GetNumLootItems=function() return #LOOT end
GetLootSlotLink=function(i) return LOOT[i].l end
GetLootSlotInfo=function(i) return 1,"x",LOOT[i].n end
''')
print("Login:", run('FIRE("PLAYER_LOGIN")'), la.eval('CBAS.Kisten.state.snap'), la.eval('CBAS.db.kisten.ids[777]'))
# Kiste 1: Quelle Item, Kiste verschwindet aus der Tasche
la.execute('''LOOT={{l="|cff|Hitem:12360::|h[Arkanit]|h|r",n=2},{l="|cff|Hitem:5555::|h[Ding]|h|r",n=5}}''')
print("K1:", run('FIRE("LOOT_READY") FIRE("LOOT_OPENED") BAG[1].stackCount=2 MONEY=MONEY+1234 FIRE("BAG_UPDATE_DELAYED") FIRE("LOOT_CLOSED") CBAS.Kisten.Finish()'), la.eval('CBAS.db.kisten.opens'), la.eval('CBAS.db.kisten.money'))
# Kreatur-Beute: nicht zaehlen
la.execute('LOOTSRC="Creature-0-1-2-3-4-5"')
print("Mob:", run('FIRE("LOOT_OPENED") MONEY=MONEY+999 FIRE("LOOT_CLOSED") CBAS.Kisten.Finish()'), la.eval('CBAS.db.kisten.opens'))
# Kiste 2: Hook (Benutzen), Tasche schon vorher aktualisiert
la.execute('LOOTSRC=nil GT=200 FIRE("BAG_UPDATE_DELAYED")')
la.execute('''LOOT={{l="|cff|Hitem:9999::|h[Gebunden]|h|r",n=1}}''')
print("K2:", run('C_Container.UseContainerItem(0,1) BAG[1].stackCount=1 FIRE("BAG_UPDATE_DELAYED") FIRE("LOOT_OPENED") MONEY=MONEY+766 FIRE("LOOT_CLOSED") CBAS.Kisten.Finish()'), la.eval('CBAS.db.kisten.opens'), la.eval('CBAS.db.kisten.money'))
# fremdes Item (Muschel) ohne Kistenschwund: nicht zaehlen
la.execute('LOOTSRC="Item-9-9-9" GT=300 FIRE("BAG_UPDATE_DELAYED")')
print("Muschel:", run('FIRE("LOOT_OPENED") FIRE("LOOT_CLOSED") CBAS.Kisten.Finish()'), la.eval('CBAS.db.kisten.opens'))
print("Summe:", la.eval('CBAS.Kisten.Summary().money'), la.eval('CBAS.Kisten.Summary().vendor'), la.eval('CBAS.Kisten.Summary().best'), la.eval('CBAS.Kisten.Summary().rows[1].id'))
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("kisten")'), la.eval('CBAS.Suite.titleText:GetText()'))
for i in range(1,6): print("  stat",i, la.eval('CBAS.Kisten.UI.stats[%d].v:GetText()'%i), la.eval('CBAS.Kisten.UI.stats[%d].s:GetText()'%i))
for i in range(1,4): print("  row",i, [la.eval('CBAS.Kisten.UI.rows[%d].cells[%d]:GetText()'%(i,k)) for k in range(1,8)], la.eval('CBAS.Kisten.UI.rows[%d]:IsShown()'%i))
print("  foot:", la.eval('CBAS.Kisten.UI.foot:GetText()'))
print("Tooltip:", run('local r=CBAS.Kisten.UI.rows[1] r:GetScript("OnEnter")(r) r:GetScript("OnLeave")(r)'))
print("Groesse:", run('CBAS.Kisten.UI:Layout(1600,900)'), la.eval('CBAS.Kisten.UI.nrows'))
print("Slash:", run('SlashCmdList["CBAS"]("kisten")'))
print("Reset:", run('local b=CBAS.Kisten.UI.reset b:GetScript("OnClick")(b) b:GetScript("OnClick")(b)'), la.eval('CBAS.db.kisten.opens'), la.eval('CBAS.db.kisten.ids[777]'))
