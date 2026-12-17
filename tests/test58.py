# 2.51.0: Lage > Inis (Bosse fuer Lorenhall-Reals, einmal am Tag)
exec(open('/tmp/test30.py').read().split('print("Einstellungen:"')[0])
la.execute('''
NOW=1000000 time=function() return NOW end
RESET=NOW+3600 GetQuestResetTime=function() local d=RESET-NOW while d<=0 do d=d+86400 end return d end
UnitLevel=function() return 60 end GetLocale=function() return "deDE" end
INST=nil IsInInstance=function() return INST ~= nil end
GetInstanceInfo=function() return "X","party",1,"",5,0,false,INST end
C_CurrencyInfo={GetCurrencyListSize=function() return 2 end,
  GetCurrencyListInfo=function(i) if i==1 then return {name="Ehre",quantity=5} end return {name="Angelaufener Lorenhall-Real",quantity=40,maxQuantity=165} end,
  GetCurrencyListLink=function(i) return "|Hcurrency:3001|h[x]|h" end,
  GetCurrencyInfo=function(id) return {quantity=41,maxQuantity=165} end}
''')
print("Summe:", la.eval('CBAS.Inis.Summary().total'), la.eval('CBAS.Inis.Summary().bosses'), "| Reals:", la.eval('CBAS.Inis.Reals()'), la.eval('CBAS.db.inis.realId'))
print("Lage:", la.eval('CBAS.Inis.HomeRow().title'), "|", la.eval('CBAS.Inis.HomeRow().detail'))
# Encounter Scholomance (Classic-ID) + deutscher Name lernen
print("Encounter:", run('FIRE("ENCOUNTER_END", 2805, "Kirtonos der Herold", 1, 5, 1)'), la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.kirtonos) ~= nil'), la.eval('CBAS.Inis.Name(CBAS.Inis.byKey.kirtonos)'))
print("fehlgeschlagen:", run('FIRE("ENCOUNTER_END", 451, "x", 1, 5, 0)'), la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.jandice) == nil'))
print("Retail-ID:", run('FIRE("ENCOUNTER_END", 452, "Jandice Barov", 1, 5, 1)'), la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.jandice) ~= nil'))
print("Forever deutsch (Name):", run('FIRE("BOSS_KILL", 999999, "Welkschlund")'), la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.withermaw) ~= nil'))
# Ziel tot (Pusillin ohne Encounter) - nur in Instanz
la.execute('''UnitGUID=function() return "Creature-0-1-429-1-14354-000" end UnitIsDead=function() return true end UnitName=function(u) if u=="target" then return "Pusillin" end return "Anna","Treoninka" end''')
print("Ziel tot draussen:", run('FIRE("UNIT_HEALTH","target")'), la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.pusillin) == nil'))
la.execute('INST=429')
print("Ziel tot drin:", run('FIRE("UNIT_HEALTH","target")'), la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.pusillin) ~= nil'))
print("Lage drin:", la.eval('CBAS.Inis.HomeRow().title'), "|", la.eval('CBAS.Inis.HomeRow().prio'))
print("Hand:", run('CBAS.Inis.Toggle("gordok")'), la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.gordok) ~= nil'), run('CBAS.Inis.Toggle("gordok")'), la.eval('CBAS.Inis.DoneAt(CBAS.Inis.byKey.gordok) == nil'))
print("Summe heute:", la.eval('CBAS.Inis.Summary().got'), la.eval('CBAS.Inis.Summary().done'))
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("inis")'), la.eval('CBAS.Suite.titleText:GetText()'))
print("  Kacheln:", la.eval('CBAS.Inis.UI.tiles.reals.val:GetText()'), la.eval('CBAS.Inis.UI.tiles.bosses.val:GetText()'), la.eval('CBAS.Inis.UI.tiles.have.val:GetText()'), la.eval('CBAS.Inis.UI.tiles.reset.val:GetText()'))
print("  Karte1:", la.eval('CBAS.Inis.UI.order[1].name:GetText()'), la.eval('CBAS.Inis.UI.order[1].cnt:GetText()'), la.eval('CBAS.Inis.UI.order[1].sub:GetText()'))
print("  Karte2:", la.eval('CBAS.Inis.UI.order[2].name:GetText()'), la.eval('CBAS.Inis.UI.order[2].sub:GetText()'))
print("  Zeile:", la.eval('CBAS.Inis.UI.order[1].rows[1].name:GetText()'), la.eval('CBAS.Inis.UI.order[1].rows[1].n:GetText()'))
print("  scroll max:", la.eval('CBAS.Inis.UI.maxScroll'))
print("ausblenden:", run('CBAS.db.inis.hide=true CBAS.Inis.UI:Refresh()'), la.eval('CBAS.Inis.UI.order[1].rows[1]:IsShown()'), la.eval('CBAS.Inis.UI.order[1].rows[1].name:GetText()'))
print("Tooltip:", run('local r=CBAS.Inis.UI.order[1].rows[1] r:GetScript("OnEnter")(r) r:GetScript("OnClick")(r)'))
print("Groesse:", run('CBAS.Inis.UI:Layout(1600,900)'), la.eval('CBAS.Inis.UI.W'), la.eval('CBAS.Inis.UI.maxScroll'))
# naechster Tag
print("Reset:", run('NOW=NOW+3700'), la.eval('CBAS.Inis.Summary().done'))
print("Slash:", run('SlashCmdList["CBAS"]("inis")'))
la.execute('C_CurrencyInfo.GetCurrencyInfo=function() return {quantity=165,maxQuantity=165} end')
print("Cap:", la.eval('CBAS.Inis.HomeRow().title'))
print("Login aufraeumen:", run('CBAS.db.inis.chars["Alt"]={k={},seen=-99999999} CBAS.Inis.Cleanup()'), la.eval('CBAS.db.inis.chars["Alt"] == nil'))
# 2.51.2: kompakt im Tracker
la.execute('NOW=NOW+86400 UnitLevel=function() return 60 end CBAS.Inis.Toggle("gordok")')
print("Tracker:", run('CBAS.Suite:Toggle("tracker")'))
la.execute('_DAY=(CBAS.Tracker.Items())')
for i in range(1,int(la.eval('#_DAY'))+1):
    e=la.eval('_DAY[%d]'%i)
    if str(e.id).startswith("inis"): print("  ", e.id, "|", e.text, "|", e.detail, "|", e.sub, e.done, e.partial)
print("Klick:", run('for _,r in ipairs(CBAS.Tracker.UI.day.rows) do if r.e and r.e.id=="inis" then r:GetScript("OnEnter")(r) r:GetScript("OnClick")(r) end end'), la.eval('CBAS.Suite.titleText:GetText()'))
la.execute('UnitLevel=function() return 40 end')
print("unter 55:", la.eval('(function() for _,e in ipairs((CBAS.Tracker.Items())) do if e.id=="inis" then return "da" end end return "weg" end)()'))
