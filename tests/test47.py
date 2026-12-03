# 2.40.0: GScout-Spalte "Konk." = 60er eurer Klassen je Gilde
exec(open('/tmp/test39.py').read().split('# 2.29.2:')[0])
print("=== 2.40.0 Konkurrenz ===")
la.execute("UIParent._w=1920 UIParent._h=1080")
print(run('''
CBAS.db.settings.gsClasses={MAGE=true,WARRIOR=true}
local g={name="KonkTest",members={},memberCount=0,recruit={msgs={}},tags={},ranks={},maxRankIndex=0,instances={},wanted={},msgs={},loot={},countries={},onlineSlots={}}
CBAS.db.guilds["Konkurrenz-T"]=g
local function add(n,c,l) g.members[n]={class=c,level=l,seen=time()} g.memberCount=g.memberCount+1 end
add("A-x","MAGE",60) add("B-x","MAGE",60) add("C-x","MAGE",58) add("D-x","WARRIOR",60) add("E-x","PRIEST",60)
add("F-x","WARRIOR",60) add("G-x","WARRIOR",60) add("H-x","WARRIOR",60) add("I-x","WARRIOR",60)
local a,_,_,_,c60=CBAS.Stats(g)
assert(a==8 and c60.MAGE==2 and c60.WARRIOR==5 and c60.PRIEST==1, "Stats c60")
assert(CBAS.UI.Rivals(c60)==7 and CBAS.UI.Rivals(c60,"MAGE")==2)
local t=CBAS.UI.RivalsText(c60,a)
assert(t:find("ffffffff2",1,true) and t:find("ff40405",1,true), "Farben: "..t)
assert(CBAS.UI.RivalsText({},0)=="|cff555555-|r")
assert(CBAS.UI.RivalsSheet(c60)=="Krieger 5, Magier 2" or CBAS.UI.RivalsSheet(c60):find("5",1,true), CBAS.UI.RivalsSheet(c60))
return "OK"'''))
print("GScout:", run('CBAS.Suite:Toggle("gscout") CBAS.UI:Refresh()'))
print("Spalte sichtbar:", ev('CBAS.UI.colPos.rivals and CBAS.UI.colPos.rivals.w'))
print("Sortieren:", run('''CBAS.UI.cbMini:SetChecked(false) CBAS.UI.sortKey="rivals" CBAS.UI.sortDesc=false CBAS.UI:Refresh()
local seen; for i,e in ipairs(CBAS.UI.list) do if e.g.name=="KonkTest" then seen=i end end
assert(seen, "in Liste")
local txt; for _,r in ipairs(CBAS.UI.rows) do if r.key=="Konkurrenz-T" then txt=r.cells[CBAS.UI.CI.rivals]:GetText() end end
return txt and "Zelle ok" or ("nicht sichtbar, Platz "..seen)'''))
print("Detail:", run('''CBAS.UI.selected="Konkurrenz-T" local d=CBAS.UI:DetailText(CBAS.db.guilds["Konkurrenz-T"]) assert(d:find("Konkurrenz auf 60",1,true), "Detail") return "OK"'''))
print("Nur Mage -> schmaler:", run('''CBAS.db.settings.gsClasses={MAGE=true} CBAS.UI:Refresh() assert(CBAS.UI.colPos.rivals.w==CBAS.UI.RivalsWidth()) return CBAS.UI.colPos.rivals.w'''))
print("Sheet:", run('''local rows=CBAS.UI:SheetGuildRows("\\t",true) assert(#rows[1]==#rows[2], "Spaltenzahl") return #rows[1]'''))
