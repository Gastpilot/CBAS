# 2.60.0: Flipper > Gewinn - Herstellen / Snipen / Erzielt
exec(open('/tmp/test60.py').read().split('G=\'CBAS.Flip.Guard\'')[0])
G='CBAS.Flip.Guard'
# Marktwerte setzen (Prices-Cache umgehen)
la.execute('''
local MK={[13444]=50000,[13463]=8000,[13467]=6000,[8925]=nil,[13510]=900000,[8846]=10000,[13423]=5000,[13468]=150000,
 [13446]=30000,[13464]=9000,[4338]=1500}
local orig=CBAS.Flip.Prices
CBAS.Flip.Prices=function(x) local id=CBAS.Flip.ItemID(x) if MK[id] then return {market=MK[id],marketSrc="Test"} end return orig(x) end
local gi=C_Item.GetItemInfo
C_Item.GetItemInfo=function(x) local id=CBAS.Flip.ItemID(x) if id==8925 or id==3713 then return "Haendlerware","|cff|Hitem:"..id.."::|h[Haendlerware]|h|r",1,1,1,"","","",20,134400,500 end return gi(x) end
''')
PR='CBAS.Flip.Profit'
print("Manatrank Kosten:", la.eval('%s.CraftCost(13444)'%PR))
print("Titanen Kosten:", la.eval('%s.CraftCost(13510)'%PR))
print("Heiltrank:", la.eval('%s.CraftCost(13446)'%PR))
print("Set:", la.eval('select(2,%s.Set("4338","10s"))'%G))
la.execute('CBAS.Flip.Log("buy",4338,10,8000) CBAS.Flip.Log("sell",nil,10,14000,"Magiestoff")')
print("Erzielt 4338:", la.eval('%s.Realized()[4338].profit'%PR))
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("gewinn")'), la.eval('CBAS.Suite.titleText:GetText()'))
U='CBAS.Flip.Profit.UI'
print("Top:", la.eval('%s.top:GetText()'%U))
for i in range(1,5): print("  row",i,[la.eval('%s.rows[%d].cells[%d]:GetText()'%(U,i,k)) for k in range(1,9)])
print("Sort Snipe:", run('%s.heads[7]:GetScript("OnClick")(%s.heads[7])'%(U,U)), la.eval('%s.rows[1].cells[1]:GetText()'%U))
print("Filter verkauft:", run('%s.fbtn[4]:GetScript("OnClick")(%s.fbtn[4])'%(U,U)), la.eval('%s.rows[1].cells[1]:GetText()'%U), la.eval('%s.rows[1].cells[8]:GetText()'%U), la.eval('%s.rows[2]:IsShown()'%U))
print("Filter herstellbar:", run('%s.fbtn[2]:GetScript("OnClick")(%s.fbtn[2]) %s.heads[5]:GetScript("OnClick")(%s.heads[5])'%(U,U,U,U)), la.eval('%s.rows[1].cells[1]:GetText()'%U), la.eval('%s.rows[1].cells[5]:GetText()'%U))
print("Tooltip:", run('local r=%s.rows[1] r:GetScript("OnEnter")(r) r:GetScript("OnLeave")(r)'%U))
print("Groesse:", run('%s:Layout(1600,900)'%U), la.eval('%s.nrows'%U))
