# 2.74.0: Betrachten-Fenster erweitert
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('''
ITEMS={
 [1]="|cff0070dd|Hitem:100:0:0|h[Helm]|h|r", [5]="|cff0070dd|Hitem:105:1891:0|h[Brust]|h|r", [8]="|cff0070dd|Hitem:108:0:0|h[Stiefel]|h|r",
 [9]="|cff0070dd|Hitem:109:1886:0|h[Arm]|h|r", [10]="|cff0070dd|Hitem:110:0:0|h[Hand]|h|r", [15]="|cff0070dd|Hitem:115:2621:0|h[Umhang]|h|r",
 [16]="|cff0070dd|Hitem:116:1900:0|h[Zweihand]|h|r", [4]="|cffffffff|Hitem:104:0:0|h[Hemd]|h|r",
}
ILV={[100]=60,[105]=62,[108]=58,[109]=55,[110]=60,[115]=57,[116]=66,[104]=1}
STATS={[100]={ITEM_MOD_STAMINA_SHORT=20,ITEM_MOD_STRENGTH_SHORT=10,RESISTANCE0_NAME=500},[105]={ITEM_MOD_STAMINA_SHORT=15,ITEM_MOD_STRENGTH_SHORT=12},
 [116]={ITEM_MOD_STRENGTH_SHORT=30,ITEM_MOD_CRIT_RATING_SHORT=1}}
local function id(l) return tonumber(l:match("item:(%d+)")) end
GetInventoryItemLink=function(u,s) return ITEMS[s] end
C_Item=C_Item or {}
C_Item.GetDetailedItemLevelInfo=function(l) return ILV[id(l)] end
C_Item.GetItemInfoInstant=function(l) local i=id(l) return i,nil,nil,(i==116 and "INVTYPE_2HWEAPON" or "INVTYPE_X") end
C_Item.GetItemStats=function(l) return STATS[id(l)] or {} end
C_PaperDollInfo=nil
UnitClass=function() return "Krieger","WARRIOR" end
UnitExists=function() return true end UnitName=function() return "Grimbart" end UnitGUID=function() return "Player-1-AB" end
ITEM_MOD_STAMINA_SHORT="Ausdauer" ITEM_MOD_STRENGTH_SHORT="Stärke" RESISTANCE0_NAME="Rüstung"
GetNumTalentTabs=function() return 3 end
GetTalentTabInfo=function(i) return 100+i, ({"Waffen","Furor","Schutz"})[i], "", "", ({0,31,20})[i] end
InspectFrame=CreateFrame("Frame","InspectFrame") InspectFrame.unit="target"
for _,s in ipairs(CBAS.InspectPlus.SLOTS) do CreateFrame("Button","Inspect"..s[2]) end
CBAS.InspectPlus.hooked=nil CBAS.InspectPlus.Hook()
InspectFrame:Show() CBAS.InspectPlus.Refresh()
''')
IP='CBAS.InspectPlus'
d=lambda k: ev(IP+'.data.'+k)
print("Teile:", d('n'), "| Ø:", d('avg'), "| Ø angelegte:", d('avgItems'))
# 7 Teile ohne Hemd, Zweihand zaehlt doppelt -> (60+62+58+55+60+57+66+66)/16
assert d('n')==8 and abs(d('avg')-(60+62+58+55+60+57+66+66)/16)<0.01
miss=ev('table.concat(%s.data.missing,",")'%IP); print("fehlende VZ:", miss)
assert miss=="Füße,Hände"
st=ev('(function() local t={} for _,s in ipairs(%s.data.stats) do t[#t+1]=s.label.."+"..s.v end return table.concat(t,", ") end)()'%IP); print("Werte:", st)
assert st.startswith("Stärke+52, Ausdauer+35, Rüstung+500")
print("Talente:", ev('(function() local t={} for _,x in ipairs(%s.data.talents) do t[#t+1]=x.name..x.pts end return table.concat(t," ") end)()'%IP))
print("Seitenleiste:", ev('CBASInspectPanel:IsShown()'), "|", ev('CBASInspectPanel.title:GetText()'))
lines=ev('(function() local t={} for _,x in ipairs(%s.Lines(%s.data)) do t[#t+1]=tostring(x[1])..(x[2] and (" = "..x[2]) or "") end return table.concat(t,"\\n") end)()'%(IP,IP))
print(lines)
assert "0 / 31 / 20" in lines and "fehlt" in lines
print("Kleinere Höhe -> gekürzt:", ev('(function() CBASInspectPanel:SetHeight(160) CBAS.InspectPlus.Render() local n=0 for _,r in ipairs(CBASInspectPanel.rows) do if r.l._shown then n=n+1 end end return n end)()'))
print("aus:", run(IP+'.SetEnabled(false)'), ev('CBASInspectPanel:IsShown()')); assert not ev('CBASInspectPanel:IsShown()')
run(IP+'.SetEnabled(true)'); assert ev('CBASInspectPanel:IsShown()')
print("Feature-Karte:", ev('(function() for _,c in ipairs(CBAS.Features.LIST) do if c.id=="inspectPlus" then return c.get() end end end)()'))
print("Version:", ev('CBAS.VERSION'))
