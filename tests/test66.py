# 2.60.1: Inis - Reals je Boss beim Looten lernen, Rechtsklick setzt von Hand
exec(open('/tmp/test58.py').read().split('print("Summe:"')[0])
la.execute('''INST=230
LOOT={} LOOTSRC={}
GetNumLootItems=function() return #LOOT end
GetLootSlotType=function(i) return LOOT[i].ty end
GetLootSlotInfo=function(i) return 134400, LOOT[i].name, LOOT[i].q end
GetLootSourceInfo=function(i) return LOOT[i].src, LOOT[i].q end
''')
B='CBAS.Inis.byKey'
print("Liste:", la.eval('CBAS.Inis.Value(%s.hurley)'%B), la.eval('CBAS.Inis.Value(%s.fineous)'%B))
# Hurley per Encounter, Leiche ohne Real
print("Kill Hurley:", run('FIRE("ENCOUNTER_END", 238, "Hurley", 1, 5, 1)'), la.eval('CBAS.Inis.fresh.hurley ~= nil'))
la.execute('LOOT={{ty=1,name="Krug",q=1,src="Creature-0-1-230-1-9537-0001"}}')
print("Loot ohne Real:", run('FIRE("LOOT_OPENED")'), la.eval('CBAS.Inis.Value(%s.hurley)'%B), la.eval('select(2,CBAS.Inis.Value(%s.hurley))'%B))
# Fineous mit Real
run('FIRE("ENCOUNTER_END", 234, "Fineous", 1, 5, 1)')
la.execute('LOOT={{ty=3,name="Angelaufener Lorenhall-Real",q=1,src="Creature-0-1-230-1-9056-0001"},{ty=1,name="Ring",q=1,src="Creature-0-1-230-1-9056-0001"}}')
print("Loot mit Real:", run('FIRE("LOOT_OPENED")'), la.eval('CBAS.Inis.Value(%s.fineous)'%B), la.eval('select(2,CBAS.Inis.Value(%s.fineous))'%B))
# zweites Looten derselben Leiche lernt nicht nochmal
la.execute('LOOT={{ty=1,name="Ring",q=1,src="Creature-0-1-230-1-9056-0001"}}')
print("nochmal looten:", run('FIRE("LOOT_OPENED")'), la.eval('CBAS.Inis.Value(%s.fineous)'%B))
# Summe zaehlt Hurley mit 0
print("Summe:", la.eval('CBAS.Inis.Summary().got'))
print("Rechtsklick:", run('CBAS.Inis.CycleValue("phalanx")'), la.eval('CBAS.Inis.Value(%s.phalanx)'%B), run('CBAS.Inis.CycleValue("phalanx")'), la.eval('CBAS.Inis.Value(%s.phalanx)'%B))
for i in range(3): run('CBAS.Inis.CycleValue("phalanx")')
print("zurueck zur Liste:", la.eval('CBAS.Inis.Value(%s.phalanx)'%B), la.eval('select(2,CBAS.Inis.Value(%s.phalanx))'%B))
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("inis")'))
for c in range(1,4):
    try:
        card='CBAS.Inis.UI.order[%d]'%c
        if la.eval(card+'.name:GetText()')=='Schwarzfelstiefen' or 'Schwarzfels' in str(la.eval(card+'.name:GetText()')):
            for i in range(1,12):
                print("  ", la.eval(card+'.rows[%d].name:GetText()'%i), la.eval(card+'.rows[%d].n:GetText()'%i))
    except Exception as e: pass
print("Tooltip+Rechtsklick:", run('local c=CBAS.Inis.UI.order[1] local r=c.rows[1] r:GetScript("OnEnter")(r) r:GetScript("OnClick")(r,"RightButton")'))
