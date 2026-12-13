# 2.64.0: CBAS_Mara - Maraudon-Farm (Route, Coach, Bereit-Check, Runs/Std., Tooltip)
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
la.execute('''
NOW=time({year=2026,month=12,day=13,hour=12}) time=function(t) if t then return os.time(t) end return NOW end
CLOCK=1000 GetTime=function() return CLOCK end
UnitClass=function() return "Krieger","WARRIOR",1 end UnitLevel=function() return 60 end
INST={"Kalimdor","none"} GetInstanceInfo=function() return INST[1],INST[2],0,"",5,0,false,INST[3] end
HP=5200 HPMAX=5400 UnitHealth=function(u) if u=="player" then return HP end return 1000 end UnitHealthMax=function(u) if u=="player" then return HPMAX end return 1000 end
COUNT={[17191]=1,[14530]=12,[13446]=4,[12404]=3,[20130]=1}
C_Item=C_Item or {} C_Item.GetItemCount=function(id) return COUNT[id] or 0 end
EQUIP={[13]=19141,[14]=11810,[16]=111,[17]=222}
GetInventoryItemID=function(u,s) return EQUIP[s] end
GetInventoryItemDurability=function(s) if s==16 then return 60,100 end return nil end
C_Container=C_Container or {} C_Container.GetContainerNumFreeSlots=function() return 2 end
C_Container.GetContainerNumSlots=function(b) return b==0 and 2 or 0 end
BAGV=0 C_Container.GetContainerItemInfo=function(b,s) if s==1 then return {itemID=500,stackCount=BAGV} end end
GetItemInfo=function(id) if id==500 then return "Kram",nil,1,1,1,"","",20,"",1,250 end return "Item"..id end
C_Container.GetItemCooldown=function(id) return 0,0,1 end
MONEY=1000000 GetMoney=function() return MONEY end
GetWeaponEnchantInfo=function() return true end
IsPlayerSpell=function(id) return id==23881 or id==12975 or id==871 or id==12328 or id==18499 end
C_Spell={GetSpellName=function(id) return "Spell"..id end, GetSpellCooldown=function(n) return {startTime=0,duration=0} end, GetSpellInfo=function() return {} end}
TGT=nil UnitExists=function(u) if u=="player" then return true end return u=="target" and TGT~=nil end
UnitGUID=function(u) if u=="target" and TGT then return "Creature-0-1-2-3-"..TGT.id.."-0000" end return "Player-1-1" end
UnitIsDead=function(u) return u=="target" and TGT and TGT.dead or false end
UnitAffectingCombat=function(u) if u=="player" then return INCOMBAT end return u=="target" and TGT and not TGT.dead end
UnitIsPlayer=function() return false end
INCOMBAT=false
STACKS=0 C_UnitAuras={GetAuraDataByIndex=function(u,i,f) if u=="player" and f=="HARMFUL" and i==1 and STACKS>0 then return {name="Blutung",applications=STACKS} end end,
  GetPlayerAuraBySpellID=function() return nil end}
PLATES={} C_NamePlate={GetNamePlates=function() return PLATES end}
''')
U='CBAS.Mara'
print("Modul:", la.eval('CBAS.Mara~=nil'), "Schritt draußen:", la.eval(U+'.Step().id'))
R=la.eval(U+'.Ready()')
print("Bereit:", [(R[i].text, R[i].ok, R[i].detail) for i in range(1,len(R)+1)])
print("Summe:", la.eval(U+'.ReadySummary()'))
# rein
la.execute('INST={"Maraudon","party",349} FIRE("PLAYER_ENTERING_WORLD")')
print("Run:", la.eval('#CBAS.db.mara.runs'), "Schritt:", la.eval(U+'.Step().id'), "HUD:", la.eval('CBASMaraHUD and CBASMaraHUD:IsShown()'))
print("HUD-Text:", la.eval('CBASMaraHUD.title:GetText()'), "|", la.eval('CBASMaraHUD.head:GetText()'), "|", la.eval('CBASMaraHUD.num:GetText()'))
# Gizlock Kampf, Flammenwerfer, wenig HP
la.execute('TGT={id=13601} INCOMBAT=true FIRE("PLAYER_REGEN_DISABLED") HP=2000')
la.execute('UnitChannelInfo=function(u) return "Goblin Dragon Gun",nil,nil,0,(CLOCK+3)*1000 end FIRE("UNIT_SPELLCAST_CHANNEL_START","target")')
print("Schritt Kampf:", la.eval(U+'.Step().id'))
A=la.eval(U+'.Advice('+U+'.State())')
print("Giz-Rat:", A.head, [(A.alerts[i].lvl, A.alerts[i].text) for i in range(1,len(A.alerts)+1)])
print("HUD Update:", run('CBAS.Mara.HUD.Update(true)'), la.eval('CBASMaraHUD.alerts[1]:GetText()'), "|", la.eval('CBASMaraHUD.cds:GetText()'))
# eigene Zauber: Sunder x3, Demo
la.execute('C_Spell.GetSpellName=function(id) return ({[7386]="Rüstung zerreißen",[1160]="Demoralisierungsruf",[6343]="Donnerknall"})[id] or ("Spell"..id) end')
la.execute('for i=1,3 do FIRE("UNIT_SPELLCAST_SUCCEEDED","player","x",7386) end FIRE("UNIT_SPELLCAST_SUCCEEDED","player","x",1160)')
st=la.eval(U+'.State()')
print("Debuffs:", st.deb.sunder, round(st.deb.demo), round(st.deb.clap))
# Boss tot
la.execute('UnitChannelInfo=nil FIRE("UNIT_SPELLCAST_CHANNEL_STOP","target") TGT.dead=true FIRE("UNIT_HEALTH","target") INCOMBAT=false FIRE("PLAYER_REGEN_ENABLED")')
print("nach Gizlock:", la.eval(U+'.Step().id'), "Kill:", la.eval('CBAS.Mara.Cur().k[13601]'))
# Ausruestung fuer Landslide gemerkt, dann geaendert
la.execute('CBAS.Mara.SaveGear(12203) EQUIP[16]=333 EQUIPPED={} EquipItemByName=function(id,slot) EQUIP[slot]=id end')
A=la.eval(U+'.Advice('+U+'.State())')
print("Gear-Hinweis:", [A.alerts[i].text for i in range(1,len(A.alerts)+1)])
print("Anlegen:", la.eval(U+'.EquipFor(12203)'), la.eval('EQUIP[16]'))
# Add gezogen unterwegs
la.execute('PLATES={{namePlateUnitToken="nameplate1"}} UnitThreatSituation=function() return 3 end UnitName=function(u) return "Theradrim Guardian" end INCOMBAT=true')
la.execute('local og=UnitGUID UnitGUID=function(u) if u=="nameplate1" then return "Creature-0-1-2-3-11784-01" end return og(u) end UnitAffectingCombat=function(u) if u=="player" or u=="nameplate1" then return true end return false end UnitIsUnit=function() return false end')
A=la.eval(U+'.Advice('+U+'.State())')
print("Add:", [(A.alerts[i].lvl,A.alerts[i].text) for i in range(1,len(A.alerts)+1)])
la.execute('PLATES={} INCOMBAT=false')
# Weiter von Hand bis Rotgrip
print("Weiter:", la.eval(U+'.Move(1).id'), la.eval(U+'.Move(1).id'), la.eval(U+'.Move(1).id'), la.eval(U+'.Move(1).id'), "| Kills:", la.eval('CBAS.Mara.Cur().k[12203]'), la.eval('CBAS.Mara.Cur().k[12201]'))
print("Zurück:", la.eval(U+'.Move(-1).id'), la.eval('CBAS.Mara.Cur().k[12201]'))
la.execute('CBAS.Mara.Move(1)')
# Rotgrip: Stapel 8 -> Luffa
la.execute('TGT={id=13596} INCOMBAT=true FIRE("PLAYER_REGEN_DISABLED") STACKS=8 HP=3000')
A=la.eval(U+'.Advice('+U+'.State())')
print("Rotgrip 8:", la.eval(U+'.Step().id'), [(A.alerts[i].lvl,A.alerts[i].text) for i in range(1,len(A.alerts)+1)])
la.execute('C_Container.GetItemCooldown=function(id) if id==19141 then return CLOCK-10,300,1 end return 0,0,1 end STACKS=11')
A=la.eval(U+'.Advice('+U+'.State())')
print("Rotgrip 11:", [(A.alerts[i].lvl,A.alerts[i].text) for i in range(1,len(A.alerts)+1)][:2])
la.execute('MIRROR=1 FIRE("MIRROR_TIMER_START","BREATH",12000,60000)')
A=la.eval(U+'.Advice('+U+'.State())')
print("Luft:", A.alerts[1].text)
la.execute('FIRE("MIRROR_TIMER_STOP","BREATH")')
# Princess Staubwolke
la.execute('STACKS=0 TGT={id=12201} FIRE("PLAYER_REGEN_DISABLED") UnitCastingInfo=function() return "Dust Field",nil,nil,0,(CLOCK+2)*1000 end FIRE("UNIT_SPELLCAST_START","target") HP=2500')
A=la.eval(U+'.Advice('+U+'.State())')
print("Princess:", la.eval(U+'.Step().id'), [(A.alerts[i].lvl,A.alerts[i].text) for i in range(1,len(A.alerts)+1)][:3])
la.execute('UnitCastingInfo=nil FIRE("UNIT_SPELLCAST_STOP","target") HasFullControl=function() return false end')
A=la.eval(U+'.Advice('+U+'.State())')
print("Furcht:", [A.alerts[i].text for i in range(1,len(A.alerts)+1)][:2])
la.execute('HasFullControl=nil')
# Rotgrip tot -> Run fertig -> Reset
la.execute('TGT={id=13596,dead=true} FIRE("UNIT_HEALTH","target") INCOMBAT=false FIRE("PLAYER_REGEN_ENABLED")')
print("Run fertig:", la.eval('CBAS.Mara.Cur().done'), la.eval(U+'.Step().id'))
# Gold: 3 g Geld + 10 Teile a 2,5 s
la.execute('MONEY=MONEY+30000 BAGV=10 CLOCK=CLOCK+10 FIRE("BAG_UPDATE_DELAYED")')
s=la.eval(U+'.Session()')
print("Sitzung:", s.gain, s.runs, la.eval(U+'.Gold(32500)'))
# Sperre: 5 Runs
la.execute('for i=1,4 do INST={"Kalimdor","none"} FIRE("PLAYER_ENTERING_WORLD") NOW=NOW+300 CBAS.Mara.FinishRun("t") INST={"Maraudon","party",349} FIRE("PLAYER_ENTERING_WORLD") end')
lk=la.eval(U+'.Lockout()')
print("Sperre:", lk.used, lk.left, lk.wait, "Runs:", la.eval('#CBAS.db.mara.runs'))
# Tooltip
L=la.eval(U+'.TooltipLines(12206)')
print("Tooltip Behemoth:", L[1][1], "|", L[2][1])
L=la.eval(U+'.TooltipLines(13601)')
print("Tooltip Gizlock:", [L[i][1] for i in range(1,len(L)+1)])
print("Tooltip egal:", la.eval(U+'.TooltipLines(999)'))
# Ansicht
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("mara")'), la.eval('CBAS.Suite.current'), la.eval('CBAS.Mara.UI.panel~=nil'))
UIU='CBAS.Mara.UI'
print("  Kopf:", la.eval(UIU+'.hero.title:GetText()'), "|", la.eval(UIU+'.hero.right:GetText()'), "|", la.eval(UIU+'.hero.right2:GetText()'))
print("  Bereit 1:", la.eval(UIU+'.ready.rows[1].t:GetText()'), la.eval(UIU+'.ready.rows[1].d:GetText()'))
print("  Route 3:", la.eval(UIU+'.route.rows[3].t:GetText()'))
print("  Klick Schritt 9:", run(UIU+'.route.rows[9]._scripts.OnClick()'), la.eval(UIU+'.det.title:GetText()'), "|", la.eval(UIU+'.det.gear:GetText()')[:40])
print("  Größe:", run(UIU+':Layout(1400,900)'), run(UIU+':Layout(860,545)'))
print("  Schalter:", run('local cb=CBAS.Mara.UI.foot.toggles[2] cb:SetChecked(false) cb._scripts.OnClick(cb)'), la.eval('CBAS.db.mara.set.sound'))
print("  Merken/Anlegen:", run(UIU+'.det.save._scripts.OnClick()'), run(UIU+'.det.equip._scripts.OnClick()'), run(UIU+'.det.here._scripts.OnClick()'))
print("/crap mara luffa 6:", run('SlashCmdList["CBAS"]("mara luffa 6")'), la.eval('CBAS.db.mara.set.luffa'), "| /mara trank 30:", run('SlashCmdList["CBASMARA"]("trank 30")'), la.eval('CBAS.db.mara.set.pot'), "| /crap version:", run('SlashCmdList["CBAS"]("version")'))
print("/crap mara hud:", run('SlashCmdList["CBAS"]("mara hud")'), run('SlashCmdList["CBAS"]("mara hud")'))
print("Lage:", la.eval(U+'.HomeRow().title'), "|", la.eval(U+'.HomeRow().detail'))
print("Tasten:", run('CBAS_MaraNext() CBAS_MaraBack() CBAS_MaraEquip() CBAS_MaraToggle()'))
# gesperrte Werte (secret) -> nichts darf brechen
la.execute('issecretvalue=function() return true end')
print("Secret:", run('local st=CBAS.Mara.State() local A=CBAS.Mara.Advice(st) CBAS.Mara.HUD.Show() CBAS.Mara.HUD.Update(true)'), la.eval('CBASMaraHUD.hpTxt:GetText()'))

la.execute('issecretvalue=nil UnitIsDeadOrGhost=function() return true end')
A=la.eval(U+'.Advice('+U+'.State())')
print("Tot:", A.head, "|", A.alerts[1].text)
la.execute('UnitIsDeadOrGhost=function() return false end UnitAffectingCombat=function() return false end INST={"Kalimdor","none"} FIRE("PLAYER_ENTERING_WORLD")')
A=la.eval(U+'.Advice('+U+'.State())')
print("Sperre draußen:", la.eval(U+'.Step().id'), [A.alerts[i].text for i in range(1,len(A.alerts)+1)])
# alles gesperrt/unbekannt (so sieht es aus, wenn S() secret-Werte verwirft)
la.execute('UnitHealth=function() return nil end UnitHealthMax=function() return nil end C_UnitAuras=nil C_NamePlate=nil C_Spell=nil GetInstanceInfo=function() return "Maraudon","party",0,"",5,0,false,349 end UnitAffectingCombat=function() return true end TGT={id=13596} FIRE("PLAYER_REGEN_DISABLED")')
print("ohne Werte:", run('local A=CBAS.Mara.Advice(CBAS.Mara.State()) assert(A.head) CBAS.Mara.HUD.Show() CBAS.Mara.HUD.Update(true)'), la.eval('CBASMaraHUD.hpTxt:GetText()'), "|", la.eval('CBASMaraHUD.head:GetText()'))
