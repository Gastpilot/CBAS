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
GetNumTalentTabs=function() return 3 end
GetNumTalents=function(t) return t==3 and #TAL or 0 end
GetTalentInfo=function(t,i) if t~=3 then return nil end local x=TAL[i] return x[1],"",1,1,x[2],x[3] end
''')
TK='CBAS.Klassen'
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
rows=la.eval('function() return {'+TK+'.Gear("tank")} end')()
print("Ausrüstung: fehlende Pflicht-Verz.", rows[3], "optional", rows[4], "Haltbarkeit min", rows[5])
print(" Summe:", dict(rows[2].items()))
print("Bereit:", [ (e.state, e.text) for e in la.eval('function() return '+TK+'.Ready('+TK+'.Stats()) end')().values()])
la.execute('AURAS={"Großer Segen der Rettung"}')
print("Rettung:", [e.text for e in la.eval('function() return '+TK+'.Ready('+TK+'.Stats()) end')().values()][:4])
la.execute(TK+'.Dirty()')
print("Lage:", ev(TK+'.HomeRow().title'), "|", ev(TK+'.HomeRow().detail'), ev(TK+'.HomeRow().prio'))
print("Lage gesamt:", run('CBAS.Suite:Toggle("home")'), [r.cat for r in la.eval('CBAS.Cockpit and CBAS.Cockpit.Collect and CBAS.Cockpit.Collect() or {}').values()] if ev('CBAS.Cockpit') else "")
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
    print("  ", ev(G+'.rows[%d].slot:GetText()'%i), "|", ev(G+'.rows[%d].item:GetText()'%i), "|", ev(G+'.rows[%d].ench:GetText()'%i), "|", ev(G+'.rows[%d].dur:GetText()'%i))
print(" Summe:", ev(G+'.sum:GetText()'))
print("Slash:", run('SlashCmdList["CBAS"]("warri")') if ev('SlashCmdList and SlashCmdList["CBAS"]') else "kein Slash", ev('CBAS.Suite.titleText:GetText()'))
print("Einstellungen:", run('CBAS.Suite:Select("settings")'))
la.execute(TK+'.db().home=false '+TK+'.Dirty()'); print("Lage aus:", ev(TK+'.HomeRow()'))
la.execute('UnitClass=function() return "Magier","MAGE" end INV[17]=nil '+TK+'.db().home=true '+TK+'.Dirty()'); print("Magier ohne Schild:", ev(TK+'.HomeRow()'))
# 2.31.0: Warri-Dashboard, Skillung, Pre-BiS/Upgrades
la.execute('''
UnitClass=function() return "Krieger","WARRIOR" end
INV[17]="|cff0070dd|Hitem:15003:0:0:0|h[Turmschild]|h|r"
INV[1]="|cffa335ee|Hitem:12640:0:0:0|h[Löwenherzhelm]|h|r"
INV[11]="|cffa335ee|Hitem:19325:0:0:0|h[Don Julios Band]|h|r"
INV[12]="|cffa335ee|Hitem:13373:0:0:0|h[Band des Fleisches]|h|r"
TABS={{"Waffen",5},{"Furor",15},{"Schutz",31}}
GetNumTalentTabs=function() return 3 end
GetTalentTabInfo=function(i) return i*100, TABS[i][1], "beschr", 12345, TABS[i][2] end
GetActiveTalentGroup=function() return 1 end
GetInventoryItemTexture=function(u,s) return INV[s] and "Interface\\\\Icons\\\\x" or nil end
GetItemIcon=function(id) return "Interface\\\\Icons\\\\y" end
STATS["13498"]={ITEM_MOD_STAMINA_SHORT=25,ITEM_MOD_DEFENSE_SKILL_RATING_SHORT=12,RESISTANCE0_NAME=700}
''')
la.execute(TK+'.SpecDirty() '+TK+'.Dirty()')
sp=la.eval(TK+'.Spec(true)')
print("Skillung:", sp.main, sp.points, sp.role)
plan=la.eval('function() return '+TK+'.UpgradePlan(nil,"tank") end')()
print("Pre-BiS:", plan.bis, "/", plan.all, "gut+", plan.good)
for r in list(plan.ups.values())[:5]: print("  Upgrade:", r.slot, r.cand[3], "|", r.cand[4], "|", la.eval(TK+'.Where')(r.cand[4]), r.gain, r.jump, bool(r.exact))
print(" Ring2:", la.eval('function() local p='+TK+'.UpgradePlan(nil,"tank") return p.res[12].rank, p.res[12].cand and p.res[12].cand[3] end')())
print(" Kopf:", la.eval('function() local p='+TK+'.UpgradePlan(nil,"tank") return p.res[1].rank, p.res[1].cand end')())
for p in list(plan.places.values())[:4]: print("  Wohin:", p.name, p.n, p.gain)
print("Dashboard:", run('CBAS.Suite:Toggle("warri")'), ev('CBAS.Suite.titleText:GetText()'))
D=TK+'.Dash'
for k in ['who','spec','role','roleSub','bisCap','pill','big','bigSub','tblLb','tv.mid','tv.leg']:
    print("  ",k,":", ev(D+'.'+k+':GetText()'))
print("   Kachel1:", ev(D+'.tv.tiles[1].slot:GetText()'), "|", ev(D+'.tv.tiles[1].name:GetText()'), "|", ev(D+'.tv.tiles[1].gain:GetText()'), "|", ev(D+'.tv.tiles[1].where:GetText()'))
print("   Wohin1:", ev(D+'.tv.places[1].name:GetText()'), ev(D+'.tv.places[1].info:GetText()'))
print("   Ansicht tank sichtbar:", ev(D+'.tankView:IsShown()'), ev(D+'.furyView:IsShown()'))
print("Fury von Hand:", run(D+':SetMode("fury")'), ev(D+'.tankView:IsShown()'), ev(D+'.furyView:IsShown()'), ev(D+'.roleSub:GetText()'))
la.execute('TABS={{"Waffen",5},{"Furor",31},{"Schutz",15}} INV[17]="|cff0070dd|Hitem:15010:0:0:0|h[Klinge]|h|r" '+TK+'.SpecDirty() '+TK+'.Dirty()')
print("Skillung Furor:", run(D+':Refresh()'), ev(D+'.spec:GetText()'), "| Ansicht:", ev(D+'.furyView:IsShown()'), "| Lage-Tank:", ev(TK+'.HomeRow()'))
la.execute('TABS={{"Waffen",5},{"Furor",15},{"Schutz",31}} INV[17]="|cff0070dd|Hitem:15003:0:0:0|h[Turmschild]|h|r" '+TK+'.SpecDirty() '+TK+'.Dirty()')
print("zurück Schutz:", run(D+':Refresh()'), ev(D+'.tankView:IsShown()'), ev(D+'.role:GetText()'), ev(D+'.roleSub:GetText()'))
print("Tank-Ausrüstung:", run('CBAS.Suite:Toggle("tankgear")'), ev('CBAS.Suite.titleText:GetText()'))
for i in (1,9,11,12,16):
    print("  ", ev(G+'.rows[%d].slot:GetText()'%i), "|", ev(G+'.rows[%d].bis:GetText()'%i))
print(" Summe:", ev(G+'.sum:GetText()'))
print("Tank-Ansicht:", run('CBAS.Suite:Toggle("tank")'), ev('CBAS.Suite.titleText:GetText()'))
# 2.31.1: Name, Schalter, Daten-Check
la.execute('UnitFullName=function() return "Craphunt","Qt" end CBAS.Klassen.SpecDirty()')
print("Name:", run('CBAS.Suite:Toggle("warri")'), ev(D+'.who:GetText()'), "|", ev(D+'.roleBtns[1]:GetText()'), "|", ev(D+'.roleSub:GetText()'))
print("Bereit:", [ev(D+'.tv.ready[%d]:GetText()'%i) for i in (1,2,3)])
print("Check:", run('SlashCmdList["CBAS"]("warri check")'), ev("CBAS.UI.exportFrame and CBAS.UI.exportFrame.eb:GetText():sub(1,120)"), ev('CBAS.db.tankDiag.cbas'), ev('CBAS.db.tankDiag.api.GetHitModifier'), ev('CBAS.db.tankDiag.items["Brust"]'))
# 2.31.2: Spalten Rang/Ziel/Gewinn, Fraktion
la.execute('UnitFactionGroup=function() return "Horde" end')
print("Horde-Ringe:", [e[3] for e in la.eval('CBAS.Klassen.ListFor("ring","tank")').values()][:5])
print("Horde-Beine:", [e[3] for e in la.eval('CBAS.Klassen.ListFor("legs","tank")').values()][:3])
print("Ausrüstung:", run('CBAS.Suite:Toggle("tankgear")'))
for i in (1,2,9,11,12,16,17):
    print("  ", ev(G+'.rows[%d].slot:GetText()'%i), "|", ev(G+'.rows[%d].item:GetText()'%i), "|", ev(G+'.rows[%d].rank:GetText()'%i), "|", ev(G+'.rows[%d].bis:GetText()'%i), "|", ev(G+'.rows[%d].gain:GetText()'%i))
print("Dash:", run('CBAS.Suite:Toggle("warri")'), ev(D+'.tv.tiles[1].gain:GetText()'), "|", ev(D+'.tv.tiles[1].name:GetText()'), "|", ev(D+'.tv.places[1].info:GetText()'))
# 2.31.3: Anlegen-Werte aus dem Tooltip, kein "besser als die Liste"
la.execute('''C_TooltipInfo={GetHyperlink=function(l) if l:find("15003") then return {lines={{leftText="Turmschild"},{leftText="Anlegen: Erhöht Verteidigung um 7."},{leftText="+40 Blockwert"}}} end return {lines={}} end}''')
print("Schild-Werte:", dict(la.eval('CBAS.Klassen.ItemStats("|Hitem:15003:0:0:0|h")').items()))
print("Ausrüstung:", run('CBAS.Suite:Toggle("tankgear")'), [ev(G+'.rows[%d].gain:GetText()'%i) for i in (2,12,16)])
# 2.32.0: Ausrichtung + Overlay
for f in ("surv","bal","threat","wowhead"):
    la.execute('CBAS.Klassen.db().focus="%s" CBAS.Klassen.Dirty()'%f)
    pl=la.eval('CBAS.Klassen.UpgradePlan(nil,"tank")')
    print("Fokus", f, ":", [(r.slot, r.cand[3], r.gain and round(r.gain,1)) for r in list(pl.ups.values())[:4]], "| Proj:", round(pl.proj["def"],1), "/", pl.proj.defCap, round(pl.proj.hit,2), "/", pl.proj.hitCap)
la.execute('CBAS.Klassen.db().focus=nil')
print("Proj-Text:", ev('CBAS.Klassen.ProjText(CBAS.Klassen.UpgradePlan(nil,"tank").proj)'))
print("Dash:", run('CBAS.Suite:Toggle("warri")'), ev(D+'.tv.proj:GetText()'), "|", ev(D+'.tv.tiles[1].gain:GetText()'))
la.execute('''
SPELLKNOWN={[2565]="Schildblock",[6572]="Rache",[23922]="Schildschlag",[7386]="Rüstung zerreißen",[6343]="Donnerknall",[12975]="Letztes Gefecht",[871]="Schildwall"}
C_Spell=C_Spell or {}
C_Spell.GetSpellName=function(id) return SPELLKNOWN[id] end
C_Spell.GetSpellInfo=function(n) for id,x in pairs(SPELLKNOWN) do if x==n then return {name=n} end end end
C_Spell.GetSpellTexture=function(id) return 135096 end
CDS={["Schildblock"]={startTime=NOWT-2,duration=5},["Schildschlag"]={startTime=0,duration=0},["Letztes Gefecht"]={startTime=NOWT-60,duration=600}}
C_Spell.GetSpellCooldown=function(n) return CDS[n] or {startTime=0,duration=0} end
C_Spell.IsSpellUsable=function(n) return n=="Rache" end
GetTime=function() return NOWT end
UnitExists=function(u) return u=="target" end UnitCanAttack=function() return true end
TAURA={["Rüstung zerreißen"]={expirationTime=NOWT+18,duration=30,applications=3},["Donnerknall"]={expirationTime=NOWT+3,duration=30}}
PAURA={}
C_UnitAuras.GetAuraDataBySpellName=function(u,n) if u=="target" then return TAURA[n] end return PAURA[n] end
''')
print("HUD:", run('CBAS.Klassen.HUD.Refresh()'), ev('CBAS.Klassen.HUD.f and CBAS.Klassen.HUD.f:IsShown()'))
H='CBAS.Klassen.HUD'
def hud():
    run(H+':Update()')
    out=[]
    for i in range(1,7):
        if ev(H+'.rows[%d]:IsShown()'%i): out.append(ev(H+'.rows[%d].name:GetText()'%i)+"="+ev(H+'.rows[%d].val:GetText()'%i))
    return out, ev(H+'.foot:GetText()')
print(" ", hud())
la.execute('PAURA["Schildblock"]={expirationTime=NOWT+4.2,duration=7,applications=2}')
print(" Schildblock aktiv:", hud()[0][0])
la.execute('PAURA={} C_UnitAuras.GetAuraDataBySpellName=function(u,n) return {name=n} end CDS["Schildblock"]=nil C_Spell.GetSpellCooldown=function(n) return {} end FIRE("UNIT_SPELLCAST_SUCCEEDED","player","x",2565)')
print(" gesperrt + eigener Zauber:", hud()[0][0])
print("Slash hud:", run('SlashCmdList["CBAS"]("hud")'), ev(H+'.db().on'), ev(H+'.f:IsShown()'))
print("Einstellungen:", run('CBAS.Suite:Select("settings")'))
# 2.32.1: Spalten per Ziehen
print("Ausrüstung:", run('CBAS.Suite:Toggle("tankgear")'))
w0=list(la.eval('CBAS.Klassen.UI.G:Widths()').values()); print(" Breiten:", w0, sum(w0))
la.execute('CURX=100 GetCursorPosition=function() return CURX,0 end')
g=G+'.grips[2]'
run(g+'._scripts.OnMouseDown('+g+',"LeftButton")')
la.execute('CURX=160'); run(g+'._scripts.OnUpdate('+g+',0.1)'); run(g+'._scripts.OnMouseUp('+g+')')
w1=list(la.eval('CBAS.Klassen.UI.G:Widths()').values()); print(" nach Ziehen +60:", w1, sum(w1), "| gemerkt:", ev('CBAS.Klassen.db().cols.item'), ev('CBAS.Klassen.db().cols.rank'))
la.execute('CURX=0'); run(g+'._scripts.OnMouseDown('+g+',"LeftButton")'); la.execute('CURX=-500'); run(g+'._scripts.OnUpdate('+g+',0.1)'); run(g+'._scripts.OnMouseUp('+g+')')
print(" ganz klein:", list(la.eval('CBAS.Klassen.UI.G:Widths()').values())[:4])
la.execute('NOWT=NOWT+5'); run(g+'._scripts.OnMouseDown('+g+',"LeftButton")'); run(g+'._scripts.OnMouseDown('+g+',"LeftButton")')
print(" Doppelklick zurück:", list(la.eval('CBAS.Klassen.UI.G:Widths()').values()), ev('CBAS.Klassen.db().cols'))
# 2.32.2: Skillung auf allen Wegen
la.execute('GetNumTalentTabs=nil GetTalentTabInfo=nil GetSpecialization=function() return 3 end GetSpecializationInfo=function(i) return 73,"Schutz","",1,"TANK" end')
sp=la.eval('CBAS.Klassen.Spec(true)'); print("Spezialisierung:", sp.main, sp.role, sp.src)
la.execute('GetSpecialization=nil GetSpecializationInfo=nil IsPlayerSpell=function(id) return id==23881 end')
sp=la.eval('CBAS.Klassen.Spec(true)'); print("Fähigkeiten:", sp.main, sp.role, sp.src)
la.execute('''GetNumTalentTabs=function() return 3 end GetTalentTabInfo=function(i) return i*10,TABS[i][1],"x",123 end
TT={{2,3},{0,5,5},{5,5,5,5,3,1}} GetNumTalents=function(t) return #TT[t] end GetTalentInfo=function(t,i) return "T","",1,1,TT[t][i],5 end''')
sp=la.eval('CBAS.Klassen.Spec(true)'); print("Einzeltalente:", sp.main, sp.points, sp.role, sp.src)
la.execute('IsPlayerSpell=nil GetNumTalentTabs=nil')
print("nichts:", la.eval('CBAS.Klassen.Spec(true)'))
# 2.33.0: Fury
la.execute('''
TABS={{"Waffen",5},{"Furor",31},{"Schutz",15}}
GetNumTalentTabs=function() return 3 end GetTalentTabInfo=function(i) return i*10,TABS[i][1],"x",123,TABS[i][2] end
FT={{"Furious Precision",3,3},{"Blutdurst",1,1},{"Schlaghagel",3,5}}
GetNumTalents=function(t) return t==2 and #FT or 0 end
GetTalentInfo=function(t,i) if t~=2 then return nil end local x=FT[i] return x[1],"",1,1,x[2],x[3] end
INV[16]="|cffa335ee|Hitem:22384:1900:0:0|h[Persuader]|h|r"
INV[17]="|cff0070dd|Hitem:871:0:0:0|h[Flurry Axe]|h|r"
GetItemInfoInstant=function(l) if l:find("15003") then return 15003,"a","b","INVTYPE_SHIELD" end if l:find("22384") or l:find("871") then return 1,"w","x","INVTYPE_WEAPON" end return 1,"x","y","INVTYPE_CHEST" end
UnitAttackSpeed=function() return 2.7,1.5 end
GetHitModifier=function() return 6 end GetExpertisePercent=function() return 3 end GetCritChance=function() return 24 end
AURAS={"Schlachtruf","Segen der Könige","Satt"}
GetShapeshiftForm=function() return 3 end GetShapeshiftFormInfo=function() return "i",true,true,2458 end
STATS["22384"]={ITEM_MOD_DAMAGE_PER_SECOND_SHORT=45.5,ITEM_MOD_STRENGTH_SHORT=10}
STATS["12640"]={ITEM_MOD_STRENGTH_SHORT=18,ITEM_MOD_HIT_RATING_SHORT=2,ITEM_MOD_CRIT_RATING_SHORT=2}
''')
la.execute('CBAS.Klassen.SpecDirty() CBAS.Klassen.Dirty()')
print("Fury Skillung:", la.eval('CBAS.Klassen.SpecRole()'))
fs=la.eval('CBAS.Klassen.FuryStats()'); print("FuryStats:", fs.dw, fs.mhSpeed, fs.ohSpeed, fs.fp, fs.fpRank, fs.hit, fs.exp)
for k in ("yellow","mh","oh"):
    t=la.eval('CBAS.Klassen.FuryTable(CBAS.Klassen.FuryStats(),63,"%s")'%k); print(" Tafel",k,{x:round(t[x],2) for x in ["miss","dodge","glance","crit","hit"]})
for e in la.eval('CBAS.Klassen.FuryBreakpoints(CBAS.Klassen.FuryStats(),63)').values(): print(" Grenze:", e.name, e.now, "/", e.goal, bool(e.ok), "|", e.miss)
print(" Bereit:", [(e.state,e.text) for e in la.eval('CBAS.Klassen.FuryReady(CBAS.Klassen.FuryStats())').values()])
pl=la.eval('CBAS.Klassen.UpgradePlan(nil,"fury")'); print(" Fury-Plan:", pl.focus, pl.bis, "/", pl.all, [(r.slot, r.cand[3]) for r in list(pl.ups.values())[:5]])
print(" MH:", la.eval('function() local p=CBAS.Klassen.UpgradePlan(nil,"fury") return p.res[16].rank, p.res[17].rank end')())
print("Lage:", ev('CBAS.Klassen.FuryHomeRow().title'), "|", ev('CBAS.Klassen.FuryHomeRow().detail'))
print("Dashboard:", run('CBAS.Suite:Toggle("warri")'), ev(D+'.furyView:IsShown()'), ev(D+'.fc.big:GetText()'), "|", ev(D+'.fc.bigSub:GetText()'))
print("  ", ev(D+'.fc.tblLb:GetText()'), "|", ev(D+'.fc.kpi[1].v:GetText()'), ev(D+'.fc.kpi[3].l:GetText()'))
print("  Kachel:", ev(D+'.fv.tiles[1].name:GetText()'), ev(D+'.fv.tiles[1].gain:GetText()'), "| proj:", ev(D+'.fv.proj:GetText()'))
print("  bisCap:", ev(D+'.bisCap:GetText()'), "| Bereit1:", ev(D+'.fv.ready[1]:GetText()'))
print("Fury-Ansicht:", run('CBAS.Suite:Toggle("fury")'), ev('CBAS.Suite.titleText:GetText()'), "|", ev('CBAS.Klassen.FuryUI.head:GetText()'))
print("  sub:", ev('CBAS.Klassen.FuryUI.sub:GetText()'))
print("  Grenze1:", ev('CBAS.Klassen.FuryUI.bp[1].name:GetText()'), ev('CBAS.Klassen.FuryUI.bp[1].note:GetText()'))
print("Fury-Ausrüstung:", run('CBAS.Suite:Toggle("furygear")'), ev('CBAS.Suite.titleText:GetText()'))
FG='CBAS.Klassen.UI.FG'
for i in (1,15,16):
    print("  ", ev(FG+'.rows[%d].slot:GetText()'%i), "|", ev(FG+'.rows[%d].item:GetText()'%i), "|", ev(FG+'.rows[%d].rank:GetText()'%i), "|", ev(FG+'.rows[%d].bis:GetText()'%i), "|", ev(FG+'.rows[%d].ench:GetText()'%i))
print("  Summe:", ev(FG+'.sum:GetText()'))
print("Slash fury gear:", run('SlashCmdList["CBAS"]("fury gear")'), ev('CBAS.Suite.titleText:GetText()'))
print("Tank-Ausrüstung noch ok:", run('CBAS.Suite:Toggle("tankgear")'), ev(G+'.rows[16].slot:GetText()'))
# 2.53.0: Spalte Verzauberung (Text aus dem Tooltip, Empfehlung, Materialien)
la.execute('''
INV[2]="|cff0070dd|Hitem:15010:9001:0:0|h[Kette]|h|r"
INV[10]="|cff0070dd|Hitem:15011:0:0:0|h[Handschuhe]|h|r"
ENCHT={[2]="Verzaubert: +5 Stärke",[5]="Verzaubert: Alle Werte +4",[16]="Verzaubert: Stärke +15",[9]="Verzaubert: Stärke +9"}
INV[9]="|cff0070dd|Hitem:15001:1885:0:0|h[Armschienen]|h|r"
C_TooltipInfo=C_TooltipInfo or {}
C_TooltipInfo.GetInventoryItem=function(u,s) return {lines={{leftText="Teil"},{leftText=ENCHT[s]}}} end
C_Item=C_Item or {} C_Item.GetItemCount=function(id) if id==16204 then return 5 end return 0 end
''')
la.execute(TK+'.Dirty() GT_=(GT_ or 0) GetTime=function() return 99999 end')
print("Verz. Fury:", run('CBAS.Suite:Toggle("furygear")'))
for i in range(1,18):
    t=ev(FG+'.rows[%d].ench:GetText()'%i)
    if t: print("  ", ev(FG+'.rows[%d].slot:GetText()'%i), "|", t)
la.execute('_TT={} GameTooltip.AddLine=function(self,t) _TT[#_TT+1]=tostring(t) end GameTooltip.AddDoubleLine=function(self,a,b) _TT[#_TT+1]=tostring(a).." = "..tostring(b) end GameTooltip.SetText=function(self,t) _TT={tostring(t)} end')
for i in (2,9,10,16):
    la.execute('local r=%s.rows[%d] r.hitEnch:GetScript("OnEnter")(r.hitEnch)'%(FG,i))
    print(" tip", i, la.eval('table.concat(_TT," | ")'))
print("Verz. Tank:", run('CBAS.Suite:Toggle("tankgear")'))
for i in range(1,18):
    t=ev(G+'.rows[%d].ench:GetText()'%i)
    if t: print("  ", ev(G+'.rows[%d].slot:GetText()'%i), "|", t)
# 2.54.0: Fury-Listen Wowhead | wowtbc | Realistisch
def fplan():
    la.execute(TK+'.Dirty()')
    p = la.eval(TK+'.UpgradePlan(nil, "fury")')
    r16 = la.eval(TK+'.UpgradePlan(nil, "fury").res[16]')
    return ev(TK+'.Focus("fury")'), ev(TK+'.FuryListKey()'), ev('#'+TK+'.ListFor("ring","fury")'), (r16.cand[3] if r16 and r16.cand else None), ev(TK+'.ListFor("head","fury")[1][3]')
print("Liste Standard:", fplan())
print("Knöpfe:", run('CBAS.Suite:Toggle("furygear")'), [ev(FG+'.focusBtns[%d]:GetText()'%i) for i in (1,2,3)])
la.execute(FG+'.focusBtns[2]:GetScript("OnClick")('+FG+'.focusBtns[2])')
print("wowtbc:", fplan(), "|", ev(FG+'.top:GetText()')[-70:])
la.execute(FG+'.focusBtns[3]:GetScript("OnClick")('+FG+'.focusBtns[3])')
print("realistisch:", fplan(), [ev('CBAS.T.IsActive and CBAS.T.IsActive('+FG+'.focusBtns[%d]) or "-"'%i) for i in (1,2,3)])
la.execute(FG+'.focusBtns[3]:GetScript("OnClick")('+FG+'.focusBtns[3])')
print("wieder absolut:", fplan())
la.execute(FG+'.focusBtns[1]:GetScript("OnClick")('+FG+'.focusBtns[1])')
la.execute(FG+'.focusBtns[3]:GetScript("OnClick")('+FG+'.focusBtns[3])')
print("von Wowhead auf Realistisch:", fplan())
print("Dashboard:", run('CBAS.Suite:Toggle("warri")'), ev('CBAS.Klassen.UI.V and CBAS.Klassen.UI.V.src and CBAS.Klassen.UI.V.src:GetText()'))
