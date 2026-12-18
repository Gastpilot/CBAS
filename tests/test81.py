# 2.82.0: Lorenhall Reals - Laufzeit je Dungeon + Kristall-Bosse der Terrasse
exec(open('/tmp/test30.py').read().split('print("Einstellungen:"')[0])
la.execute('''
NOW=1000000 time=function() return NOW end
RESET=NOW+20*3600 GetQuestResetTime=function() local d=RESET-NOW while d<=0 do d=d+86400 end return d end
UnitLevel=function() return 60 end GetLocale=function() return "deDE" end
INST=nil IsInInstance=function() return INST ~= nil end
GetInstanceInfo=function() return "X","party",1,"",5,0,false,INST end
UnitIsDead=function() return true end
TGT=nil UnitGUID=function() return TGT end
UnitName=function(u) if u=="target" then return TNAME end return "Anna","Treoninka" end
function ENTER(z, login, reload) INST=z FIRE("PLAYER_ENTERING_WORLD", login or false, reload or false) end
function KILLNPC(npc, name) TGT="Creature-0-1-1-1-"..npc.."-000" TNAME=name FIRE("UNIT_HEALTH","target") end
''')
I='CBAS.Inis'
print("Terrasse Bosse:", la.eval('#%s.byKey.nanaya.d.bosses'%I), la.eval('%s.Value(%s.byKey.cinder)'%(I,I)))
# Lauf Terrasse: rein, Kristall-Boss (deutscher Name gelernt), Nanaya per Encounter
print("rein:", run('ENTER(3001)'), la.eval('%s.db().run.zone'%I))
print("Cinder:", run('NOW=NOW+300 KILLNPC(261974, "Glut")'), la.eval('%s.DoneAt(%s.byKey.cinder) ~= nil'%(I,I)), la.eval('%s.Name(%s.byKey.cinder)'%(I,I)))
print("nochmal UNIT_HEALTH:", run('NOW=NOW+5 KILLNPC(261974, "Glut")'), la.eval('%s.db().run.kills.cinder.e'%I))
print("Lage drin:", la.eval('%s.HomeRow().detail'%I))
# raus zum Reparieren (5 Min., zaehlt nicht), wieder rein
print("raus/rein:", run('NOW=NOW+60 ENTER(nil) NOW=NOW+300 ENTER(3001)'), la.eval('%s.db().run.out'%I))
print("Nanaya:", run('NOW=NOW+600 FIRE("ENCOUNTER_END", 3502, "Nanaya", 1, 5, 1)'), la.eval('%s.db().run.kills.nanaya.e'%I))
print("raus, 20 Min. warten:", run('NOW=NOW+30 ENTER(nil) NOW=NOW+1200 ENTER(nil)'), la.eval('%s.db().run == nil'%I))
print("gespeichert:", la.eval('#%s.db().times.shaper'%I), la.eval('%s.db().times.shaper[1].s'%I), la.eval('%s.db().times.shaper[1].n'%I))
# zweiter Lauf: Reset der Instanz -> gleicher Boss nach erneutem Betreten = neuer Lauf
la.execute('NOW=NOW+86400')
print("Lauf 2:", run('ENTER(3001) NOW=NOW+400 KILLNPC(261974,"Glut") NOW=NOW+20 ENTER(nil) NOW=NOW+40 ENTER(3001) NOW=NOW+500 KILLNPC(261974,"Glut")'),
      "alt:", la.eval('%s.db().times.shaper[1].s'%I), "neu laeuft ab:", la.eval('%s.db().run.kills.cinder.e'%I))
# Komplett (alle 11 Bosse) -> beim Verlassen sofort abgeschlossen
la.execute('''for i,b in ipairs(CBAS.Inis.byKey.nanaya.d.bosses) do NOW=NOW+60 CBAS.Inis.RunKill(b) end''')
print("alle Bosse, raus:", run('ENTER(nil)'), la.eval('%s.db().run == nil'%I), la.eval('#%s.db().times.shaper'%I))
t=la.eval('%s.Times("shaper")'%I)
print("Times:", t.avg, t.cnt, t.full, t.fullN, t.best, t.n)
# geteilte Zone Duesterbruch: Ost + West in einem Lauf
print("DM:", run('NOW=NOW+3600 ENTER(429) NOW=NOW+600 KILLNPC(11492,"Alzzin") NOW=NOW+900 KILLNPC(11486,"Tortheldrin") NOW=NOW+10 ENTER(nil) NOW=NOW+1000 FIRE("PLAYER_LOGIN")'),
      la.eval('%s.db().times.dme[1].s'%I), la.eval('%s.db().times.dmw[1].s'%I))
# Reload drin -> zaehlt nicht
print("Reload:", run('ENTER(229, false, true) NOW=NOW+300 KILLNPC(9568,"Wyrmthalak") NOW=NOW+10 ENTER(nil) NOW=NOW+1000 ENTER(nil)'), la.eval('%s.db().times.lbrs == nil'%I))
# Ansicht
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("inis")'))
for i in range(1,5):
    print("  Karte:", la.eval('CBAS.Inis.UI.order[%d].name:GetText()'%i), "|", la.eval('CBAS.Inis.UI.order[%d].avg:GetText()'%i))
print("Kopf-Tooltip:", run('for _,c in ipairs(CBAS.Inis.UI.order) do c.head:GetScript("OnEnter")(c.head) end'))
print("Boss-Tooltip:", run('for _,c in ipairs(CBAS.Inis.UI.order) do for _,r in ipairs(c.rows) do if r.b and r.b.k=="vitrix" then r:GetScript("OnEnter")(r) end end end'))
# (Karten haben ein Feld h = Hoehe -> FIRE des Mocks geht danach nicht mehr; direkt aufrufen)
print("laeuft-Anzeige:", run('INST=3001 CBAS.Inis.RunEnter(3001) NOW=NOW+125 CBAS.Inis.UI:Refresh()'), la.eval('(function() for _,c in ipairs(CBAS.Inis.UI.order) do if c.e.d.key=="shaper" then return c.avg:GetText() end end end)()'))
print("Begrenzung:", run('local IN=CBAS.Inis for i=1,40 do IN.db().run=nil IN.RunEnter(109) NOW=NOW+200 IN.RunKill(IN.byKey.avatar) NOW=NOW+5 IN.RunLeave() NOW=NOW+1000 IN.RunCheck() end'), la.eval('#%s.db().times.st'%I))
# 2.82.1: Beschwoer-Hinweis hinter dem Boss
print("need:", la.eval('CBAS.Inis.byKey.bolt.need'), la.eval('CBAS.Inis.byKey.kirtonos.need'), la.eval('CBAS.Inis.byKey.urok.need'))
print("Zeile:", run('CBAS.Inis.db().hide=nil for _,c in ipairs(CBAS.Inis.char and {} or {}) do end CBAS.Inis.Char().k={} CBAS.Inis.UI:Refresh()'),
      la.eval('(function() for _,c in ipairs(CBAS.Inis.UI.order) do for _,r in ipairs(c.rows) do if r.b and r.b.k=="bolt" and r:IsShown() then return r.name:GetText() end end end end)()'))
print("Tooltip Kirtonos:", run('for _,c in ipairs(CBAS.Inis.UI.order) do for _,r in ipairs(c.rows) do if r.b and r.b.k=="kirtonos" then r:GetScript("OnEnter")(r) end end end'))
# 2.82.2: Strat-Hinweise, Hammerschmied
print("Strat:", la.eval('CBAS.Inis.byKey.ezra.need'), la.eval('CBAS.Inis.byKey.malown.need'), la.eval('CBAS.Inis.byKey.hammersmith.need'), la.eval('CBAS.Inis.Value(CBAS.Inis.byKey.hammersmith)'))
# 2.82.3: Layout - Kacheln, fertige Dungeons klein am Ende, Beschwoer-Spalte
print("fertig:", run('local IN=CBAS.Inis for _,b in ipairs(IN.byKey.gandling.d.bosses) do IN.Mark(b,"hand") end IN.UI:Refresh()'))
la.execute('_O=CBAS.Inis.UI.order')
n=int(la.eval('#_O'))
print("  letzte Karte:", la.eval('_O[%d].name:GetText()'%n), "|", la.eval('_O[%d].sub:GetText()'%n), "| h", la.eval('_O[%d].h'%n), "| sep", la.eval('_O[%d].sep:IsShown()'%n))
print("  Kachel Reals:", la.eval('CBAS.Inis.UI.tiles.reals.val:GetText()'), la.eval('CBAS.Inis.UI.tiles.reals.bar.frac'))
print("  Bolt-Spalte:", la.eval('(function() for _,c in ipairs(_O) do for _,r in ipairs(c.rows) do if r.b and r.b.k=="bolt" and r:IsShown() then return r.name:GetText().." | "..r.need:GetText().." | "..r.n:GetText() end end end end)()'))
# 2.82.4: zweispaltig - Instanz links, Bosse rechts
la.execute('CBAS.Inis.UI:Layout(860,573)')
c='CBAS.Inis.UI.order[1]'
print("2-spaltig 860:", la.eval(c+'.name:GetText()'), "| Zeilen", la.eval(c+'.nrows'), "| h", la.eval(c+'.h'), "| W", la.eval(c+'._w'))
la.execute('CBAS.Inis.UI:Layout(1600,900)')
print("2-spaltig 1600:", la.eval(c+'.h'), "| max scroll", la.eval('CBAS.Inis.UI.maxScroll'))
# 2.82.5: Rolle + Team je Lauf, Zeiten je Rolle
la.execute('''
UnitExists=function(u) return u=="player" or u=="party1" or u=="party2" end
local NM={player="Craphunt",party1="Snezu",party2="Turok"}
local CL={player="WARRIOR",party1="PRIEST",party2="MAGE"}
local GR={player="TANK",party1="HEALER",party2="DAMAGER"}
UnitName=function(u) if u=="target" then return TNAME end return NM[u] or "Anna" end
UnitClass=function(u) return "x", CL[u] end
UnitGroupRolesAssigned=function(u) return GR[u] or "NONE" end
RAID_CLASS_COLORS={WARRIOR={colorStr="ffc69b6d"},PRIEST={colorStr="ffffffff"},MAGE={colorStr="ff3fc7eb"}}
CBAS.Klassen=CBAS.Klassen or {} 
ROLE="tank" CBAS.Klassen.Spec=function() return {role=ROLE} end
''')
print("MyRole:", la.eval('CBAS.Inis.MyRole()'))
la.execute('''local IN=CBAS.Inis
local function Lauf(sec, role)
  ROLE=role IN.db().run=nil INST=109 IN.RunEnter(109) 
  for _,b in ipairs(IN.byKey.avatar.d.bosses) do NOW=NOW+sec IN.RunKill(b) end
  NOW=NOW+5 IN.RunLeave()
end
Lauf(100,"tank") Lauf(80,"fury") Lauf(60,"fury") Lauf(120,"tank")''')
for r in ["tank","dd"]:
    t=la.eval('CBAS.Inis.Times("st","%s")'%r)
    print(" ", r, "avg", t.avg, "cnt", t.cnt, "best", t.best, "team", la.eval('CBAS.Inis.UI.TeamText(CBAS.Inis.Times("st","%s").bestE)'%r))
print("  Rollen:", [la.eval('CBAS.Inis.TimeRoles("st")[%d]'%i) for i in range(1,4)])
print("Tooltip:", run('CBAS.Inis.UI:Refresh() for _,c in ipairs(CBAS.Inis.UI.order) do c.head:GetScript("OnEnter")(c.head) end'))
print("Ø-Zeile:", la.eval('(function() for _,c in ipairs(CBAS.Inis.UI.order) do if c.e.d.key=="st" then return c.avg:GetText() end end end)()'))
# 2.82.6: Gold je Lauf
la.execute('''
MONEY=1000000 GetMoney=function() return MONEY end
GetItemInfo=function(x) return "Item",x,2,60,60,"","",1,"",0,5000 end
''')
print("Parse:", la.eval('select(3, CBAS.Inis.ParseSelfLoot("Ihr erhaltet Beute: |cnIQ2:|Hitem:12345::::|h[Ding]|h|rx3."))'),
      la.eval('CBAS.Inis.ParseSelfLoot("Turok erhält Beute: |cnIQ2:|Hitem:12345::::|h[Ding]|h|r.") == nil'))
la.execute('''local IN=CBAS.Inis
ROLE="fury" IN.db().run=nil INST=109 IN.RunEnter(109)
NOW=NOW+30 MONEY=MONEY+25000 IN.OnMoney()
IN.OnLootMsg("Ihr erhaltet Beute: |cnIQ2:|Hitem:12345::::|h[Ding]|h|rx2.")
IN.moneyBusy=true NOW=NOW+5 MONEY=MONEY+999999 IN.OnMoney() IN.moneyBusy=false
NOW=NOW+5 MONEY=MONEY-5000 IN.OnMoney()
for _,b in ipairs(IN.byKey.avatar.d.bosses) do NOW=NOW+50 IN.RunKill(b) end
NOW=NOW+10 MONEY=MONEY+15000 IN.OnMoney()
IN.OnLootMsg("Ihr erhaltet Beute: |cnIQ4:|Hitem:777::::|h[Episch]|h|r.")
NOW=NOW+5 IN.RunLeave()''')
e=la.eval('CBAS.Inis.db().times.st[1]')
print("Lauf: gm", e.gm, "gv", e.gv, "gb", e.gb, "items", la.eval('#CBAS.Inis.db().times.st[1].items'))
g=la.eval('CBAS.Inis.Times("st").gold')
print("Gold: n", g.n, "avg", g.avg, "perHour", g.perHour, "Text", la.eval('CBAS.Inis.Gold(CBAS.Inis.Times("st").gold.avg)'))
print("Anzeige:", run('CBAS.Inis.UI:Refresh() for _,c in ipairs(CBAS.Inis.UI.order) do c.head:GetScript("OnEnter")(c.head) end'),
      la.eval('(function() for _,c in ipairs(CBAS.Inis.UI.order) do if c.e.d.key=="st" then return c.gold:GetText() end end end)()'))
# 2.82.9: Strat in einem Block mit Ueberschriften, alte Laufzeiten zusammengefuehrt
la.execute('local t=CBAS.Inis.db() t.times.stratl={{s=600,t=10,n=8,of=8}} t.times.stratu={{s=500,t=20,n=6,of=6}} CBAS.Inis.db()')
print("Migration:", la.eval('#CBAS.Inis.db().times.strat'), la.eval('CBAS.Inis.db().times.stratl == nil'), la.eval('CBAS.Inis.db().times.strat[1].s'))
la.execute('CBAS.Inis.db().hide=nil CBAS.Inis.Char().k={} CBAS.Inis.UI:Refresh()')
la.execute('_C=nil for _,c in ipairs(CBAS.Inis.UI.order) do if c.e.d.key=="strat" then _C=c end end')
print("Block:", la.eval('_C.name:GetText()'), "| Zeilen", la.eval('_C.nrows'))
print("  Zeile1:", la.eval('_C.rows[1].name:GetText()'), la.eval('_C.rows[1].b == nil'), "| Zeile11:", la.eval('_C.rows[11].name:GetText()'), "| Zeile12:", la.eval('_C.rows[12].name:GetText()'))
print("Header-Hover:", run('_C.rows[1]:GetScript("OnEnter")(_C.rows[1]) _C.rows[1]:GetScript("OnClick")(_C.rows[1],"LeftButton")'))
# 2.83.1: selbstheilende Erkennung (Cinder: falsche NPC-ID)
la.execute('''
local IN=CBAS.Inis
IN.Char().k={} IN.db().pending=nil IN.db().npcMap=nil IN.fresh={}
INST=3001
PRINTS={} local P=CBAS.Print CBAS.Print=function(t) PRINTS[#PRINTS+1]=t end
LOOT={}
GetNumLootItems=function() return #LOOT end
GetLootSlotType=function(i) return LOOT[i].real and 3 or 1 end
GetLootSlotInfo=function(i) return nil, LOOT[i].real and "Angelaufener Undermine-Real" or "Ding", LOOT[i].n end
GetLootSourceInfo=function(i) return LOOT[i].src, LOOT[i].n end
GUID=function(npc) return "Creature-0-1-1-1-"..npc.."-000" end
''')
# 1) Real von bekanntem Boss (Vitrix), Kill verpasst -> trotzdem abgehakt
la.execute('LOOT={{real=true,n=1,src=GUID(272561)}} CBAS.Inis.OnLoot()')
print("Vitrix nur gelootet -> abgehakt:", la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.vitrix) ~= nil'))
# 2) Cinder mit unbekannter ID, Name per Maus gesehen (deutscher Name unbekannt) -> pending
la.execute('TGT=GUID(299999) TNAME="Glutkralle" CBAS.Inis.See("target") LOOT={{real=true,n=1,src=GUID(299999)}} CBAS.Inis.OnLoot()')
p=la.eval('(CBAS.Inis.PendingFor(3001))')
print("unbekannt -> pending:", p.name, p.n, "| Chat:", la.eval('PRINTS[#PRINTS]'))
print("Cinder abgehakt?", la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.cinder) ~= nil'))
la.execute('CBAS.Inis.UI:Refresh() _C=nil for _,c in ipairs(CBAS.Inis.UI.order) do if c.e.d.key=="shaper" then _C=c end end')
print("Hinweiszeile:", la.eval('_C.rows[1].name:GetText()'))
# Shift+Klick auf Cinder
la.execute('IsShiftKeyDown=function() return true end for _,r in ipairs(_C.rows) do if r.b and r.b.k=="cinder" then r:GetScript("OnClick")(r,"LeftButton") end end IsShiftKeyDown=function() return false end')
print("zugeordnet:", la.eval('CBAS.Inis.db().npcMap[299999]'), la.eval('CBAS.Inis.Name(CBAS.Inis.byKey.cinder)'), la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.cinder) ~= nil'), la.eval('(CBAS.Inis.PendingFor(3001)) == nil'), "|", la.eval('PRINTS[#PRINTS]'))
# 3) naechster Tag: Ziel stirbt mit der gelernten ID -> automatisch
la.execute('CBAS.Inis.Char().k={} TGT=GUID(299999) TNAME="Glutkralle" UnitIsDead=function() return true end CBAS.Inis.OnTargetDead()')
print("naechstes Mal automatisch:", la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.cinder) ~= nil'))
# 4) Name passt (englisch) bei falscher ID -> ID wird gemerkt
la.execute('CBAS.Inis.Char().k={} TGT=GUID(288888) TNAME="Bolt" CBAS.Inis.OnTargetDead()')
print("Bolt per Name, ID gemerkt:", la.eval('CBAS.Inis.db().npcMap[288888]'))
