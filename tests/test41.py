# 2.30.0: Tank-Helfer (Krieger): Werte, Kampftafel, Grenzen, Ausruestung, Lage
exec(open('/tmp/test34.py').read().split('print("Einstellungen:"')[0])
run=la.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
ev=la.eval
la.execute('''
UnitClass=function() return "Krieger","WARRIOR" end
UnitLevel=function() return 60 end
UnitHealthMax=function() return 7200 end
UnitStat=function(u,i) local t={120,80,420} return t[i],t[i] end
UnitArmor=function() return 6000,7400 end
DEF={300,112}
UnitDefense=function() return DEF[1],DEF[2] end
GetDodgeChance=function() return 9.5 end
GetParryChance=function() return 11.2 end
GetBlockChance=function() return 18.0 end
GetShieldBlock=function() return 160 end
GetHitModifier=function() return 5 end
GetExpertisePercent=function() return 2 end
GetCritChance=function() return 12 end
UnitAttackPower=function() return 900,100,0 end
INV={[1]="|cffa335ee|Hitem:16478:0:0:0|h[Helm des Feldherrn]|h|r",[5]="|cff0070dd|Hitem:15000:1891:0:0|h[Brust]|h|r",
     [9]="|cff0070dd|Hitem:15001:0:0:0|h[Armschienen]|h|r",[16]="|cff0070dd|Hitem:15002:1900:0:0|h[Schwert]|h|r",
     [17]="|cff0070dd|Hitem:15003:0:0:0|h[Turmschild]|h|r",[11]="|cff1eff00|Hitem:15004:0:0:0|h[Ring der Wut]|h|r"}
GetInventoryItemLink=function(u,s) return INV[s] end
GetItemInfoInstant=function(l) if l:find("15003") then return 15003,"Rüstung","Schilde","INVTYPE_SHIELD" end return 1,"x","y","INVTYPE_CHEST" end
STATS={["15000"]={ITEM_MOD_STAMINA_SHORT=20,ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=10,RESISTANCE0_NAME=600},
       ["15003"]={ITEM_MOD_STAMINA_SHORT=12,ITEM_MOD_BLOCK_VALUE_SHORT=40,ITEM_MOD_BLOCK_RATING_SHORT=2},
       ["15004"]={ITEM_MOD_STRENGTH_SHORT=10,ITEM_MOD_CRIT_RATING_SHORT=1}}
GetItemStats=function(l) local id=l:match("item:(%d+)") return STATS[id] or {} end
GetItemInfo=function(l) return l:match("%[(.-)%]"),l,4,62 end
GetInventoryItemDurability=function(s) if s==1 then return 10,100 end return 80,100 end
AURAS={"Fläschchen der Titanen","Satt","Machtwort: Seelenstärke"}
C_UnitAuras=C_UnitAuras or {}
C_UnitAuras.GetAuraDataByIndex=function(u,i) local n=AURAS[i] return n and {name=n} or nil end
GetShapeshiftForm=function() return 2 end
GetShapeshiftFormInfo=function(i) return "icon", true, true, 71 end
TAL={{"Vorahnung",3,5},{"Schildspezialisierung",5,5},{"Letztes Gefecht",1,1},{"Trotz",2,5}}
GetNumTalentTabs=function() return 1 end
GetNumTalents=function() return #TAL end
GetTalentInfo=function(t,i) local x=TAL[i] return x[1],"",1,1,x[2],x[3] end
''')
TK='CBAS.Tank'
s=la.eval('function() return '+TK+'.Stats() end')()
print("Werte:", s.hp, s.armor, s["def"], s.dodge, s.parry, s.block, s.blockValue, s.hit, s.exp, s.shield)
t0=la.eval('function() local s='+TK+'.Stats() return '+TK+'.Table(s,63,false) end')()
t1=la.eval('function() local s='+TK+'.Stats() return '+TK+'.Table(s,63,true) end')()
f=lambda t: {k: round(t[k],2) for k in ["miss","dodge","parry","block","crit","crush","hit","avoid"]}
print("Tafel Boss:", f(t0))
print("mit Schildblock:", f(t1))
bp=la.eval('function() local s='+TK+'.Stats() return ('+TK+'.Breakpoints(s,63)) end')()
for e in bp.values(): print(" Grenze:", e.name, e.now, "/", e.goal, bool(e.ok), "|", e.miss)
la.execute('DEF={300,140}'); la.execute(TK+'.Dirty()')
print("440 Def:", la.eval('function() local s='+TK+'.Stats() local b='+TK+'.Breakpoints(s,63) return b[1].ok, b[1].miss end')())
print("gegen +1:", f(la.eval('function() local s='+TK+'.Stats() return '+TK+'.Table(s,61,false) end')()))
la.execute('DEF={300,112}')
rows=la.eval('function() return {'+TK+'.Gear()} end')()
print("Ausrüstung: fehlende Pflicht-Verz.", rows[3], "optional", rows[4], "Haltbarkeit min", rows[5])
print(" Summe:", dict(rows[2].items()))
print("Bereit:", [ (e.state, e.text) for e in la.eval('function() return '+TK+'.Ready('+TK+'.Stats()) end')().values()])
la.execute('AURAS={"Großer Segen der Rettung"}')
print("Rettung:", [e.text for e in la.eval('function() return '+TK+'.Ready('+TK+'.Stats()) end')().values()][:4])
la.execute(TK+'.Dirty()')
print("Lage:", ev(TK+'.HomeRow().title'), "|", ev(TK+'.HomeRow().detail'), ev(TK+'.HomeRow().prio'))
print("Lage gesamt:", run('CBAS.Suite:Toggle("home")'), [r.cat for r in la.eval('CBAS.Home and CBAS.Home.Collect and CBAS.Home.Collect() or {}').values()] if ev('CBAS.Home') else "")
print("Ansicht:", run('CBAS.Suite:Toggle("tank")'), ev('CBAS.Suite.titleText:GetText()'))
print(" Kopf:", ev(TK+'.UI.head:GetText()'))
print(" Unterzeile:", ev(TK+'.UI.sub:GetText()'))
print(" Grenze 1:", ev(TK+'.UI.bp[1].name:GetText()'), ev(TK+'.UI.bp[1].val:GetText()'), ev(TK+'.UI.bp[1].note:GetText()'))
print(" Werte:", [ev(TK+'.UI.vals[%d]:GetText()'%i)+" = "+ev(TK+'.UI.vals[%d]:GetText()'%(i+13)) for i in (1,4,5,8,11)])
print(" Bereit 1:", ev(TK+'.UI.ready[1].fs:GetText()'))
print("Stufe +1:", run(TK+'.UI.lvlBtns[3]._scripts.OnClick('+TK+'.UI.lvlBtns[3])'), ev(TK+'.db().diff'), ev(TK+'.UI.cap:GetText()'), ev(TK+'.UI.head:GetText()'))
la.execute(TK+'.db().diff=3')
print("Ausrüstung-Ansicht:", run('CBAS.Suite:Toggle("tankgear")'), ev('CBAS.Suite.titleText:GetText()'))
G=TK+'.UI.G'
for i in (1,3,5,6,15,16):
    print("  ", ev(G+'.rows[%d].slot:GetText()'%i), "|", ev(G+'.rows[%d].item:GetText()'%i), "|", ev(G+'.rows[%d].stats:GetText()'%i), "|", ev(G+'.rows[%d].ench:GetText()'%i), "|", ev(G+'.rows[%d].dur:GetText()'%i))
print(" Summe:", ev(G+'.sum:GetText()'))
print("Slash:", run('SlashCmdList["CBAS"]("tank gear")') if ev('SlashCmdList and SlashCmdList["CBAS"]') else "kein Slash", ev('CBAS.Suite.titleText:GetText()'))
print("Einstellungen:", run('CBAS.Suite:Select("settings")'))
la.execute(TK+'.db().home=false '+TK+'.Dirty()'); print("Lage aus:", ev(TK+'.HomeRow()'))
la.execute('UnitClass=function() return "Magier","MAGE" end INV[17]=nil '+TK+'.db().home=true '+TK+'.Dirty()'); print("Magier ohne Schild:", ev(TK+'.HomeRow()'))
