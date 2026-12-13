# 2.64: Mara-Farm Feinschritte, naechste Taste, Lernen, Auswertung (Boot wie test68)
import sys; sys.path.insert(0,'tests')
from lupa import LuaRuntime
from toc import files
la=LuaRuntime(unpack_returned_tuples=True)
la.execute('PNAME="Anna"'); la.execute(open('/tmp/stub.lua').read()); la.execute(open('/tmp/uimock.lua').read())
la.execute('UnitFullName=function() return "Anna","Treoninka" end')
ns=la.table()
for f in files():
    la.eval('function(ns,s,n) local c,e=load(s,n) if not c then error(e) end return c("CBAS",ns) end')(ns,open(f,encoding='utf-8').read(),f)
la.execute('function FIRE(e,...) for _,fr in ipairs(FRAMES) do if fr.h then fr.h(fr,e,...) end end end')
la.execute('FIRE("ADDON_LOADED","CBAS") FIRE("PLAYER_LOGIN")')
run=la.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
# 2.64: Mara-Farm Feinschritte, naechste Taste, Lernen, Auswertung
la.execute('''
NOW=time({year=2026,month=12,day=13,hour=12}) time=function(t) if t then return os.time(t) end return NOW end
CLOCK=1000 GetTime=function() return CLOCK end
function TICK(s) CLOCK=CLOCK+s NOW=NOW+s end
UnitClass=function() return "Krieger","WARRIOR",1 end UnitLevel=function() return 60 end
INST={"Maraudon","party",349} GetInstanceInfo=function() return INST[1],INST[2],0,"",5,0,false,INST[3] end
HP=5000 HPMAX=5000 THP=100
UnitHealth=function(u) if u=="player" then return HP end return THP end UnitHealthMax=function(u) if u=="player" then return HPMAX end return 100 end
COUNT={[17191]=1,[14530]=10,[13446]=4,[19141]=0}
C_Item=C_Item or {} C_Item.GetItemCount=function(id) return COUNT[id] or 0 end
EQUIP={[13]=19141,[14]=11810,[16]=111,[17]=222} GetInventoryItemID=function(u,s) return EQUIP[s] end
GetItemInfo=function(id) if id==222 then return "Schild",nil,1,1,1,"","",1,"INVTYPE_SHIELD" end return "Item"..id end
C_Container=C_Container or {} C_Container.GetContainerNumSlots=function() return 0 end C_Container.GetItemCooldown=function() return 0,0,1 end
MONEY=0 GetMoney=function() return MONEY end
IsPlayerSpell=function() return true end
NAMES={[7386]="Rüstung zerreißen",[1160]="Demoralisierungsruf",[6343]="Donnerknall",[6673]="Schlachtruf",[772]="Verwunden",[100]="Sturmangriff",[6572]="Rache",[2565]="Schildblock",[23881]="Blutdurst",[12328]="Todeswunsch",[5308]="Hinrichten",[78]="Heldenhafter Stoß"}
USABLE={} CDS={}
C_Spell={GetSpellName=function(id) return NAMES[id] or ("Spell"..id) end, GetSpellTexture=function(id) return 135000+id end,
  GetSpellCooldown=function(n) return {startTime=CLOCK,duration=CDS[n] or 0} end, GetSpellInfo=function() return {} end,
  IsSpellUsable=function(n) if USABLE[n]==nil then return true end return USABLE[n] end, IsSpellInRange=function() return true end}
RAGE=30 UnitPower=function() return RAGE end STANCE=2 GetShapeshiftForm=function() return STANCE end
TGT=nil UnitExists=function(u) if u=="player" or (u=="nameplate1" and PLATEID) then return true end return u=="target" and TGT~=nil end
UnitGUID=function(u) if u=="target" and TGT then return "Creature-0-1-2-3-"..TGT.id.."-0000" end if PLATEID and u=="nameplate1" then return "Creature-0-1-2-3-"..PLATEID.."-01" end return "Player-1-1" end
UnitIsDead=function(u) return u=="target" and TGT and TGT.dead or false end
INCOMBAT=false UnitAffectingCombat=function(u) if u=="player" then return INCOMBAT end return u=="target" and TGT and not TGT.dead end
UnitIsPlayer=function() return false end UnitName=function(u) return u=="nameplate1" and "Primordial Behemoth" or "X" end
C_UnitAuras={GetAuraDataByIndex=function(u,i,f) if f=="HELPFUL" and i==1 and GORE then return {name="Goredrinker",applications=GORE} end end, GetPlayerAuraBySpellID=function() return nil end}
PLATES={} C_NamePlate={GetNamePlates=function() return PLATES end}
function CAST(id) FIRE("UNIT_SPELLCAST_SUCCEEDED","player","x",id) end
function PULL(id) TGT={id=id} INCOMBAT=true FIRE("PLAYER_REGEN_DISABLED") end
function KILL() TGT.dead=true FIRE("UNIT_HEALTH","target") INCOMBAT=false FIRE("PLAYER_REGEN_ENABLED") for _,f in ipairs(TIMERS) do f() end TIMERS={} end
FIRE("PLAYER_ENTERING_WORLD")
''')
U='CBAS.Mara'
def adv(): return la.eval(U+'.Advice('+U+'.State())')
A=adv(); print("Start:", A.head, "| danach:", A.subNext, "|", A.subN, A.subMax)
la.execute('CAST(100)')  # Frosch-Charge hakt Feinschritt 1 ab
A=adv(); print("nach Charge:", A.subN, A.head)
print("Taste Weiter x3:", run('CBAS_MaraNext() CBAS_MaraNext() CBAS_MaraNext()'), adv().subN, "| Zurück:", run('CBAS_MaraBack()'), adv().subN)
# Gizlock: Opener per Zauber abhaken, auch Charge vor Kampfbeginn
la.execute('TGT={id=13601} CAST(100)')
print("Charge auf Boss -> Kampf:", la.eval(U+'.Step().id'))
la.execute('INCOMBAT=true FIRE("PLAYER_REGEN_DISABLED") CAST(6673) CAST(772) CAST(6343)')
A=adv(); print("Opener:", A.subN, A.head, "| Taste:", A.key and A.key.text)
la.execute('for i=1,5 do CAST(7386) end CAST(1160)')
A=adv(); print("nach Opener:", A.subN, A.head, "| Taste:", A.key.text, "-", A.key.why)
la.execute('USABLE["Rache"]=true'); print("Rache:", adv().key.text)
la.execute('USABLE["Rache"]=false RAGE=70 GORE=3 CDS["Todeswunsch"]=120'); print("Wut 70, Gore 3:", adv().key.text)
la.execute('GORE=0 RAGE=50'); print("Gore 0:", adv().key.text)
la.execute('THP=15'); print("Boss 15 %, Verteidigung:", adv().key.text)
la.execute('STANCE=1'); print("Kampfhaltung:", adv().key.text)
la.execute('THP=100 STANCE=2 HP=2000')
# Kampf dauert 90 s, niedrigste HP 40 %
la.execute('TICK(45) CBAS.Mara.State() TICK(45) MONEY=MONEY+25000')
print("Split im Kampf:", la.eval('CBAS.Mara.Learn.SplitText(CBAS.Mara.State())'))
la.execute('KILL() HP=5000')
st=la.eval('CBAS.Mara.Learn.Stats(13601)'); print("Gizlock:", st.n, st.avg, st.best, st.avgPath, st.value)
# Landslide: Weg 60 s, Kampf 120 s; Princess: Tod
la.execute('TICK(60) PULL(12203) TICK(120) KILL()')
la.execute('TICK(50) PULL(12201) HP=300 CBAS.Mara.State() UnitIsDeadOrGhost=function() return true end FIRE("PLAYER_DEAD")')
D=la.eval('CBAS.Mara.Learn.db().deaths'); print("Tod:", len(D), D[1].boss, D[1].why)
la.execute('UnitIsDeadOrGhost=function() return false end HP=5000 INCOMBAT=false FIRE("PLAYER_REGEN_ENABLED")')
print("nach Tod Schritt:", la.eval(U+'.Step().id'), "Stats Princess:", la.eval('CBAS.Mara.Learn.Stats(12201).deaths'))
# Princess dann doch, Rotgrip mit Luffa
la.execute('TICK(30) PULL(12201) TICK(150) KILL()')
la.execute('TICK(40) PULL(13596) STACKS=0')
la.execute('''C_UnitAuras.GetAuraDataByIndex=function(u,i,f) if u=="player" and f=="HARMFUL" and i==1 and STACKS>0 then return {name="Durchbohren",applications=STACKS} end end
COUNT[19141]=1 STACKS=7 CBAS.Mara.State() C_Container.GetItemCooldown=function(id) if id==19141 then return CLOCK,300,1 end return 0,0,1 end STACKS=0 CBAS.Mara.State() TICK(100)''')
la.execute('KILL()')
f=la.eval('CBAS.Mara.Learn.db().f[13596][1]'); print("Rotgrip-Kampf: Luffa bei", f.luffa, "Dauer", f.dur)
R=la.eval('CBAS.Mara.Learn.db().runs'); print("Run:", len(R), R[1].all, R[1].deaths, R[1].perfect, "| Run fertig:", la.eval('CBAS.Mara.Cur().done'))
# 4 perfekte Runs hintereinander (Gizlock ohne Probleme)
for i in range(4):
    la.execute('INST={"Kalimdor","none"} FIRE("PLAYER_ENTERING_WORLD") TICK(30) INST={"Maraudon","party",349} FIRE("PLAYER_ENTERING_WORLD") HP=5000')
    la.execute('for _,b in ipairs({13601,12203,12201,13596}) do TICK(20) PULL(b) TICK(60) KILL() end')
l=la.eval('CBAS.Mara.Learn.db()'); print("Perfekt:", l.perfect, "Serie", l.streak, "| Bestzeit", la.eval('CBAS.Mara.Learn.BestRun()'))
print("Grenzen Princess:", la.eval('CBAS.Mara.Learn.Limit("band",12201)'), la.eval('CBAS.Mara.Learn.LimitText(12201)'), "| Gizlock band:", la.eval('CBAS.Mara.Learn.Limit("band",13601)'))
print("Fokus:", la.eval('CBAS.Mara.Learn.Focus()'))
# knappe Princess-Kaempfe -> Verband frueher
la.execute('for i=1,3 do CBAS.Mara.FinishRun("t") TICK(20) PULL(12201) HP=500 CBAS.Mara.State() TICK(60) HP=5000 KILL() end')
print("nach 3x knapp:", la.eval('CBAS.Mara.Learn.Limit("band",12201)'), "| Advice nutzt:", run('local st=CBAS.Mara.State() st.boss=12201 st.inCombat=true st.hp=60 st.cd.band=0 st.cast="dust field" local A=CBAS.Mara.Advice(st) assert(A.alerts[1].text:find("STAUBWOLKE"), A.alerts[1].text)'))
# Gegner in der Naehe
la.execute('INCOMBAT=false TGT=nil PLATES={{namePlateUnitToken="nameplate1"}} PLATEID=12206')
A=adv(); print("Nähe:", [(A.alerts[i].lvl, A.alerts[i].text) for i in range(1,len(A.alerts)+1)][:2])
la.execute('PLATEID=13321'); A=adv(); print("Frosch:", [A.alerts[i].text for i in range(1,len(A.alerts)+1)][:2])
la.execute('PLATES={}')
# Auswertung
print("Auswertung:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("maralog")'), la.eval('CBAS.Mara.LogUI.panel~=nil'))
LG='CBAS.Mara.LogUI'
print("  Kopf:", la.eval(LG+'.top.big:GetText()'), "|", la.eval(LG+'.top.l1:GetText()'))
print("  Zeile Princess:", [la.eval(LG+'.boss.rows[3][%d]:GetText()'%i) for i in range(1,7)])
print("  Runs:", la.eval(LG+'.runs.txt:GetText()')[:160])
print("  Tode:", la.eval(LG+'.deaths.txt:GetText()')[:160])
print("  Größe:", run(LG+':Layout(1400,900)'), run(LG+':Layout(860,545)'))
print("Farm-Ansicht Details:", run('CBAS.Suite:Toggle("mara") CBAS.Mara.UI.sel=7 CBAS.Mara.UI:Refresh()'), la.eval('CBAS.Mara.UI.det.learn:GetText()'))
print("Kopf:", la.eval('CBAS.Mara.UI.hero.sub:GetText()'))
print("HUD:", run('CBAS.Mara.HUD.Show() CBAS.Mara.HUD.Update(true)'), la.eval('CBASMaraHUD.head:GetText()'))
print("Löschen:", run('local b=CBAS.Mara.LogUI.top.reset b._scripts.OnClick(b) b._scripts.OnClick(b)'), la.eval('CBAS.db.mara.learn==nil or #CBAS.Mara.Learn.db().runs==0'))
print("/mara auswertung:", run('SlashCmdList["CBASMARA"]("auswertung")'))
