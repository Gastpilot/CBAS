# 2.41.0: Jaeger-Reiter (Anfaenger-Coach, Begleiter, Munition, Ablauf, Erste Schritte, Ausruestung, Lage)
exec(open('/tmp/test34.py').read().split('print("Einstellungen:"')[0])
run=la.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
ev=la.eval
la.execute('''
UnitClass=function() return "Jäger","HUNTER" end
LVL=24
UnitLevel=function(u) if u=="pet" then return PETLVL end return LVL end
UnitXP=function() return 3000 end
UnitXPMax=function() return 12000 end
UnitStat=function(u,i) local t={40,120,90,60} return t[i],t[i] end
UnitHealthMax=function() return 1500 end
UnitPowerMax=function() return 900 end
UnitRangedAttackPower=function() return 300,20,0 end
GetRangedCritChance=function() return 6.5 end
GetHitModifier=function() return 2 end
UnitRangedDamage=function() return 2.8,40,60 end
KNOWN={[75]=true,[2973]=true,[1978]=true,[1130]=true,[3044]=true,[13163]=true,[13165]=true,[1515]=true,[883]=true,[982]=true,[6991]=true,[136]=true,[2974]=true,[2643]=true}
IsPlayerSpell=function(id) return KNOWN[id]==true end
INV={[18]="|cff1eff00|Hitem:3000:0:0:0|h[Jagdbogen]|h|r",[16]="|cff1eff00|Hitem:3001:0:0:0|h[Speer]|h|r",[5]="|cff1eff00|Hitem:3002:0:0:0|h[Lederweste]|h|r"}
GetInventoryItemLink=function(u,s) return INV[s] end
AMMO={id=2512,n=150}
GetInventoryItemID=function(u,s) if s==0 then return AMMO.id end end
GetInventoryItemCount=function(u,s) if s==0 then return AMMO.n end return 0 end
GetItemInfoInstant=function(l)
  if l==2512 then return 2512,"Projektil","Pfeil","INVTYPE_AMMO","i",6,2 end
  if l==2516 then return 2516,"Projektil","Kugel","INVTYPE_AMMO","i",6,3 end
  if type(l)=="string" and l:find("3000") then return 3000,"Waffe","Bögen","INVTYPE_RANGED","i",2,2 end
  if type(l)=="string" and l:find("3001") then return 3001,"Waffe","Stangenwaffen","INVTYPE_2HWEAPON","i",2,6 end
  if type(l)=="string" and l:find("3005") then return 3005,"Köcher","Köcher","INVTYPE_BAG","i",11,2 end
  return 1,"x","y","INVTYPE_CHEST","i",4,2
end
GetItemInfo=function(l) if type(l)=="string" and l:find("3000") then return "Jagdbogen",l,2,18,10 end if type(l)=="string" then return l:match("%[(.-)%]"),l,2,25,20 end return "Rauer Pfeil",nil,1,5,1 end
GetItemStats=function(l) if l:find("3000") then return {ITEM_MOD_AGILITY_SHORT=3,ITEM_MOD_DAMAGE_PER_SECOND_SHORT=8} end return {ITEM_MOD_AGILITY_SHORT=4} end
GetInventoryItemDurability=function(s) return 80,100 end
PET={exists=true,dead=false,happy=2}
PETLVL=23
UnitExists=function(u) if u=="pet" then return PET.exists end return true end
UnitIsDead=function(u) if u=="pet" then return PET.dead end return false end
UnitName=function(u) if u=="pet" then return "Knurrer" end return "Craphunt","Qt" end
UnitCreatureFamily=function() return "Eber" end
GetPetHappiness=function() return PET.happy,100,1 end
UnitCharacterPoints=function() return 2 end
AURAS={"Aspekt des Falken"}
C_UnitAuras=C_UnitAuras or {}
C_UnitAuras.GetAuraDataByIndex=function(u,i) local n=AURAS[i] return n and {name=n} or nil end
C_Container=C_Container or {}
BAGS={}
C_Container.ContainerIDToInventoryID=function(b) return 30+b end
''')
HU='CBAS.Hunter'
print("Jäger:", ev(HU+'.IsHunter()'))
s=ev('function() return '+HU+'.Stats() end')()
print("Werte:", s.level, s.agi, s.rap, s.crit, s.hit, round(s.rdps,2))
w=ev('function() return '+HU+'.Weapon() end')()
print("Waffe:", w.kind, w.ammo, w.minLevel, w.name)
a=ev('function() return '+HU+'.Ammo() end')()
print("Munition:", a.id, a.count, a.kind)
assert w.kind=="bow" and w.ammo=="arrow" and a.kind=="arrow"
la.execute(HU+'.db().trained["Craphunt"]=20')
coach=ev('function() return ('+HU+'.Coach()) end')()
titles=[e.title for e in coach.values()]
print("Coach:", titles)
assert any("Munition fast leer" in t for t in titles), "Munition knapp"
assert any("Talentpunkte" in t for t in titles), "Talente"
assert any("lehrer" in t.lower() for t in titles), "Lehrer"
assert any("Köcher" in t for t in titles), "Köcher"
# falsche Munition, toter Begleiter, Koecher da
la.execute('AMMO={id=2516,n=800} PET.dead=true INV[32]="|cff1eff00|Hitem:3005:0:0:0|h[Leichter Köcher]|h|r"')
titles=[e.title for e in ev('function() return ('+HU+'.Coach()) end')().values()]
print("Coach 2:", titles)
assert titles[0]=="Falsche Munition angelegt" and "Begleiter ist tot" in titles and not any("Kein Köcher" in t for t in titles)
la.execute('AMMO={id=2512,n=1200} PET.dead=false PET.happy=1 AURAS={"Aspekt des Geparden"} UnitCharacterPoints=function() return 0 end')
la.execute(HU+'.db().trained["Craphunt"]=24')
titles=[e.title for e in ev('function() return ('+HU+'.Coach()) end')().values()]
print("Coach 3:", titles)
print("Bereit:", [(e.state, e.text) for e in ev('function() return '+HU+'.Ready('+HU+'.Stats()) end')().values()])
print("Ablauf:", [e.text for e in ev('function() return '+HU+'.Flow() end')().values()])
la.execute('PET.happy=3 AURAS={"Aspekt des Falken"}')
la.execute('FIRE("TRAINER_SHOW")')
print("Lehrer gemerkt:", ev(HU+'.db().trained["Craphunt"]'))
la.execute(HU+'.Dirty()')
r=ev(HU+'.HomeRow()')
print("Lage:", r.title, "|", r.detail, r.prio)
print("Lage gesamt:", run('CBAS.Suite:Toggle("home")'), [x.cat for x in ev('CBAS.Home and CBAS.Home.Collect and CBAS.Home.Collect() or {}').values()] if ev('CBAS.Home') else "")
# Uebersicht
print("Ansicht:", run('CBAS.Suite:Toggle("jaeger")'), ev('CBAS.Suite.titleText:GetText()'))
D=HU+'.Dash'
print(" Streifen:", ev(D+'.who:GetText()'), "|", ev(D+'.spec:GetText()'))
print(" Begleiter:", ev(D+'.petLine:GetText()'))
print(" Munition:", ev(D+'.ammoLine:GetText()'))
print(" rechts:", ev(D+'.rCap:GetText()'))
print(" Schritt 1:", ev(D+'.coach[1].t:GetText()'), "/", ev(D+'.coach[1].w:GetText()'))
print(" Pan:", ev(D+':Pan()'), ev(D+'.flowView:IsShown()'), ev(D+'.flow[1].t:GetText()'))
print(" Puppe Mitte:", ev(D+'.V.mid:GetText()'), ev(D+'.V.midSub:GetText()'))
print(" Bereit 1:", ev(D+'.V.ready[1]:GetText()'))
print(" Tab Upgrades:", run('local b='+D+'.V.tabs[1] b._scripts.OnClick(b)'), ev(D+':Pan()'), ev(D+'.V.upView:IsShown()'), ev(D+'.flowView:IsShown()'))
print(" Tab Consumables:", run('local b='+D+'.V.tabs[2] b._scripts.OnClick(b)'), ev(D+':Pan()'), ev(D+'.V.consView:IsShown()'), ev(D+'.V.tabs[2]:GetText()'))
print(" Tab Ablauf:", run('local b='+D+'.V.tabs[3] b._scripts.OnClick(b)'), ev(D+':Pan()'), ev(D+'.flowView:IsShown()'))
# Stufe 60: Pre-BiS, Treffer-Cap
la.execute('LVL=60 INV[18]="|cff0070dd|Hitem:12653:0:0:0|h[Riphook]|h|r"')
la.execute(HU+'.Dirty() CBAS.Tank.Dirty()')
la.execute('GetItemInfoInstant_old=GetItemInfoInstant GetItemInfoInstant=function(l) if type(l)=="string" and l:find("12653") then return 12653,"Waffe","Bögen","INVTYPE_RANGED","i",2,2 end return GetItemInfoInstant_old(l) end')
print("60:", run(D+':Refresh()'), ev(D+'.rCap:GetText()'))
titles=[e.title for e in ev('function() return ('+HU+'.Coach()) end')().values()]
print(" Coach 60:", titles)
assert any("Treffer" in t for t in titles)
plan=ev('function() return CBAS.Tank.UpgradePlan(nil,"hunter") end')()
print(" Plan:", plan.bis, "/", plan.all, "Fernkampf Rang", plan.res[18].rank, "Nebenhand skip", plan.res[17].skip, "Ups", len(plan.ups))
assert plan.res[18].rank==5 and plan.res[17].skip==True and plan.all==16
print(" Proj:", ev('CBAS.Tank.ProjText(CBAS.Tank.UpgradePlan(nil,"hunter").proj)'))
print(" Tab Upgrades:", run('local b='+D+'.V.tabs[1] b._scripts.OnClick(b)'), ev(D+'.V.tiles[1].name:GetText()'), "|", ev(D+'.V.tiles[1].where:GetText()'))
print(" Puppe Mitte:", ev(D+'.V.mid:GetText()'), ev(D+'.V.midSub:GetText()'))
print(" Fokus:", [ev(D+'.V.focusBtns[%d]:GetText()'%i) for i in (1,2)], run('local b='+D+'.V.focusBtns[2] b._scripts.OnClick(b)'), ev('CBAS.Tank.db().hfocus'), ev('CBAS.Tank.Focus("hunter")'))
la.execute('CBAS.Tank.db().hfocus=nil')
cons=ev('function() local l,s=CBAS.Tank.Cons.Status("hunter") return s end')()
print(" Consumables:", cons.ok, "/", cons.all, list(cons.missing.values()))
# Erste Schritte
la.execute('LVL=24')
print("Erste Schritte:", run('CBAS.Suite:Toggle("jaegerguide")'), ev('CBAS.Suite.titleText:GetText()'))
GD=HU+'.Guide'
print(" Summe:", ev(GD+'.sum:GetText()'))
rows=[(ev(GD+'.rows[%d].name:GetText()'%i), ev(GD+'.rows[%d].st:GetText()'%i)) for i in range(1,12)]
print(" Zeilen:", rows)
print(" Tipps:", ev(GD+'.tCap:GetText()'), "|", ev(GD+'.tips:GetText()')[:120])
print(" Nächstes:", ev(GD+'.next:GetText()'))
# Ausruestung
print("Ausrüstung:", run('CBAS.Suite:Toggle("jaegergear")'), ev('CBAS.Suite.titleText:GetText()'))
GG=HU+'.Gear'
for i in (1,5,15,16,17):
    print("  ", ev(GG+'.rows[%d].slot:GetText()'%i), "|", ev(GG+'.rows[%d].item:GetText()'%i), "|", ev(GG+'.rows[%d].stats:GetText()'%i), "|", ev(GG+'.rows[%d].ench:GetText()'%i), "|", ev(GG+'.rows[%d].bis:GetText()'%i))
print(" Summe:", ev(GG+'.sum:GetText()'))
print(" Kopf Werte:", ev(GG+'.heads[5]:GetText()'))
# Warri bleibt heil
print("Warri:", run('CBAS.Suite:Toggle("warri")'), run('CBAS.Suite:Toggle("tankgear")'), run('CBAS.Suite:Toggle("furygear")'))
print("Slash:", run('SlashCmdList["CBAS"]("jäger start")') if ev('SlashCmdList and SlashCmdList["CBAS"]') else "kein Slash", ev('CBAS.Suite.titleText:GetText()'))
print("Einstellungen:", run('CBAS.Suite:Select("settings")'))
la.execute(HU+'.db().home=false '+HU+'.Dirty()'); print("Lage aus:", ev(HU+'.HomeRow()'))
la.execute('UnitClass=function() return "Krieger","WARRIOR" end '+HU+'.db().home=true '+HU+'.Dirty()'); print("Krieger:", ev(HU+'.HomeRow()'))
