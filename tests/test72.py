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
# 2.67.0: CBAS_Raid - Softres-Import, Wuerfe, Beute, Consumables
la.execute('''
NOW=time({year=2026,month=12,day=14,hour=19}) time=function(t) if t then return os.time(t) end return NOW end
CLOCK=5000 GetTime=function() return CLOCK end
function TICK(s) CLOCK=CLOCK+s NOW=NOW+s end
INRAID=true IsInRaid=function() return INRAID end IsInGroup=function() return INRAID end
IsInInstance=function() return true,"raid" end GetInstanceInfo=function() return "Hyjal Summit","raid",9,"",20 end
ROSTER={ {"Craphunt","Qt","WARRIOR"}, {"Kage","Yami","WARRIOR"}, {"Linata","Lock","WARLOCK"}, {"Snezu","Indica","MAGE"}, {"Fremder","Typ","ROGUE"} }
local function idx(u) if u=="player" then return 1 end return tonumber(u:match("^raid(%d+)$")) end
UnitExists=function(u) local i=idx(u) return i~=nil and ROSTER[i]~=nil end
UnitName=function(u) local i=idx(u) local r=i and ROSTER[i] if r then return r[1], r[2] end end
UnitClass=function(u) local i=idx(u) local r=i and ROSTER[i] if r then return r[3], r[3] end end
UnitIsConnected=function() return true end UnitIsVisible=function() return true end
BUFFS={ raid1={{name="Flask of the Titans",spellId=17626},{name="Elixir of the Mongoose",spellId=17538},{name="Well Fed",spellId=24799},{name="Rallying Cry of the Dragonslayer",spellId=22888}},
  raid2={{name="Elixir of Giants",spellId=11405}}, raid3={}, raid4={{name="Fläschchen der höchsten Macht",spellId=17628},{name="Satt",spellId=1}}, raid5={{name="Power Word: Fortitude",spellId=10938}} }
C_UnitAuras={GetAuraDataByIndex=function(u,i,f) local b=BUFFS[u] or (u=="player" and BUFFS.raid1) return b and b[i] end}
InCombatLockdown=function() return false end
C_Item=C_Item or {} C_Item.GetItemNameByID=function(id) return "Item"..id end C_Item.GetItemQualityByID=function(id) return id==999 and 1 or 4 end
''')
CSV="""Item Name,Item ID,From,Raider Name,Raider Class,Raider Spec,Raider Note,Extra Reserves,Date
Soulrip Staff,280001,Kathris the Haunted,Linata Lock,Warlock,Affliction,,0,2026-12-11 17:51:00
Astral Veil,279001,Time-Lost Battalion,Linata Lock,Warlock,Affliction,,0,2026-12-11 17:51:00
Astral Veil,279001,Time-Lost Battalion,Snezu Indica,Mage,Arcane,,0,2026-12-11 23:19:00
Rumination,279002,Time-Lost Battalion,Kage Yami,Warrior,Fury,"Note, with comma",1,2026-12-12 00:56:00
Dreadmire Hatchet,278227,Old Gloomlurker,Craphunt Qt,Warrior,Fury,,0,2026-12-12 15:50:07
"Wyr'raendor, the Rotcleaver",279003,Ancient of Decay,Abwesend Spieler,Paladin,Retribution,,0,2026-12-12 15:50:07
"""
U='CBAS.Raid'
print("Leer:", la.eval(U+'.ImportSoftres("")'))
L=la.eval(U+'.ImportSoftres')(CSV)
print("Import:", L.n, la.eval('CBAS.Raid.SRUI.Count')(L.players), L.title)
print("Komma-Name:", la.eval(U+'.SR().items[279003].name'), "| Notiz:", la.eval(U+'.SR().players["kage yami"].note'), "+", la.eval(U+'.SR().players["kage yami"].plus'))
sr=la.eval(U+'.SRFor(279001)')[0]; print("Astral Veil SR:", [(sr[i].name, sr[i].inRaid) for i in range(1,len(sr)+1)])
print("Abwesend:", la.eval(U+'.SRFor(279003)')[0][1].inRaid)
m,n=la.eval(U+'.SRCheck()'); print("Fehlen:", [m[i] for i in range(1,len(m)+1)], "| ohne SR:", [n[i] for i in range(1,len(n)+1)])
print("Tooltip:", [la.eval(U+'.TooltipLines(278227)')[i] for i in (1,2)], [la.eval(U+'.TooltipLines(279001)')[i] for i in (1,2)], la.eval(U+'.TooltipLines(1)'))
# Ansage + Wuerfe
link="|cffa335ee|Hitem:279001::::::::60:::::|h[Astral Veil]|h|r"
la.execute('FIRE("CHAT_MSG_RAID_WARNING", %r, "Raidleiter Rl")' % link)
print("Runde:", la.eval(U+'.sess.id'), la.eval(U+'.sess.sr'), "Popup:", la.eval('CBASRaidRolls and CBASRaidRolls:IsShown()'))
for msg in ["Linata Lock würfelt. Ergebnis: 44 (1-100)", "Fremder Typ würfelt. Ergebnis: 99 (1-100)", "Snezu Indica würfelt. Ergebnis: 71 (1-100)", "Snezu Indica würfelt. Ergebnis: 98 (1-100)", "Kage Yami würfelt. Ergebnis: 100 (1-50)"]:
    la.execute('FIRE("CHAT_MSG_SYSTEM", %r)' % msg)
rk,top,tie=la.eval(U+'.Ranking('+U+'.sess)')
print("Rang:", [(rk[i].name, rk[i].roll, rk[i].noSR, rk[i].dup, rk[i].range) for i in range(1,len(rk)+1)], "| Sieger:", top and top.name, tie)
print("Zeilen:", la.eval('table.concat(CBAS.Raid.RollLines(CBAS.Raid.sess), " / ")'))
# englisches Format + Kurzname
la.execute('FIRE("CHAT_MSG_SYSTEM", "Kage rolls 50 (1-100)")')
print("EN Wurf:", la.eval(U+'.sess.rolls[#CBAS.Raid.sess.rolls].key'), la.eval(U+'.sess.rolls[#CBAS.Raid.sess.rolls].noSR'))
# Beute: an Snezu (SR ok), danach Rumination an Fremden (nicht SR)
la.execute('FIRE("CHAT_MSG_LOOT", "Snezu Indica erhält Beute: %s.")' % link)
la.execute('LOOT_ITEM="%s receives loot: %s." FIRE("CHAT_MSG_LOOT", "Fremder Typ receives loot: |cffa335ee|Hitem:279002::::|h[Rumination]|h|r.")')
lt=la.eval(U+'.Cur().loot'); print("Beute:", [(lt[i].name, lt[i].id, lt[i].srOk, lt[i].srOthers, lt[i].roll) for i in range(1,len(lt)+1)])
la.execute('FIRE("CHAT_MSG_LOOT", "Fremder Typ receives loot: |cffffffff|Hitem:999::::|h[Leinen]|h|r.")'); print("graue/weiße ignoriert:", len(la.eval(U+'.Cur().loot')))
# Wurf ohne Ansage nach 2 Min.
la.execute('TICK(120) FIRE("CHAT_MSG_SYSTEM", "Linata Lock würfelt. Ergebnis: 12 (1-100)")'); print("ohne Ansage:", la.eval(U+'.sess.id'), len(la.eval(U+'.Cur().sess')))
# gesperrter Chat
# Consumables
n,l=la.eval(U+'.ScanRaid("Test")'); print("Scan:", n, l)
rows=la.eval(U+'.ConsRows()')
print("Cons:", [(rows[i].c.name, rows[i].miss, len(rows[i].c.last.flask), len(rows[i].c.last.elixir), len(rows[i].c.last.food), [rows[i].c.last.world[j] for j in range(1,len(rows[i].c.last.world)+1)]) for i in range(1,len(rows)+1)])
la.execute('BUFFS.raid2={{name="Elixir of Giants",spellId=11405},{name="Flask of the Titans",spellId=17626},{name="Well Fed",spellId=1}} CBAS.Raid.ScanRaid("2")')
c=la.eval(U+'.Cur().cons["kage yami"]'); print("Kage 2 Checks:", c.n, c.flask, c.elixir, c.food)
print("Ready-Check:", run('FIRE("READY_CHECK") for _,f in ipairs(TIMERS) do f() end TIMERS={}'), la.eval(U+'.Cur().checks'), la.eval(U+'.Cur().lastWhy'))
# Ansichten
print("Raid-Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("raid")'), la.eval(U+'.UI.panel~=nil'))
print("  Kopf:", la.eval(U+'.UI.hero.title:GetText()'), "|", la.eval(U+'.UI.hero.sub:GetText()'))
print("  Runde:", la.eval(U+'.UI.rolls.item:GetText()'), "|", la.eval(U+'.UI.rolls.txt:GetText()')[:120])
print("  zurück:", run('CBAS.Raid.UI.rolls.prev._scripts.OnClick()'), la.eval(U+'.UI.rolls.item:GetText()')[:60], "|", la.eval(U+'.UI.rolls.sr:GetText()'))
print("  Beute:", la.eval(U+'.UI.loot.txt:GetText()')[:200])
print("Softres-Ansicht:", run('CBAS.Suite:Toggle("raidsr")'), la.eval(U+'.SRUI.imp.which:GetText()'))
print("  Liste:", la.eval(U+'.SRUI.list.txt:GetText()')[:220])
print("  Abgleich:", la.eval(U+'.SRUI.side.txt:GetText()')[:200])
print("  Einfügen:", run('CBASRaidSRInput:SetText("Quatsch") CBAS.Raid.SRUI.imp.load._scripts.OnClick()'), len(la.eval('CBAS.db.raid.lists')))
print("Cons-Ansicht:", run('CBAS.Suite:Toggle("raidcons")'), la.eval(U+'.ConsUI.top.title:GetText()'))
print("  Zeile 1:", [la.eval(U+'.ConsUI.tab.rows[1][%d]:GetText()' % i) for i in range(1,7)])
print("  Fuß:", la.eval(U+'.ConsUI.tab.more:GetText()'))
print("  Größe:", run(U+'.ConsUI:Layout(1400,900)'), run(U+'.UI:Layout(860,545)'), run(U+'.SRUI:Layout(1200,700)'))
print("Cockpit:", la.eval(U+'.CockpitRow().title'), "|", la.eval(U+'.CockpitRow().detail'))
print("Befehle:", run('SlashCmdList["CBAS"]("raid sr") SlashCmdList["CBAS"]("raid popup") SlashCmdList["CBASRAID"]("fenster") SlashCmdList["CBAS"]("raid xyz")'), la.eval('CBAS.db.raid.set.rollPopup'))
# Item-Tooltip
la.execute('TT={lines={}} function TT:AddLine(t) table.insert(self.lines,t) end function TT:GetItem() return "x", "|Hitem:278227|h" end')
print("Tooltip-Hook:", run('CBAS.Raid.OnItemTooltip(TT, {id=278227})'), la.eval('TT.lines[1]'))
print("Speicher:", len(la.eval('CBAS.db.raid.raids')), "Raids,", len(la.eval('CBAS.db.raid.lists')), "Listen")
