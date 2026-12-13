# 2.64.0: eigenes Fenster je Modul, Unteransichten als Reiter, Modulliste am Minimap-Knopf
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('UIParent._w=1920 UIParent._h=1080 CBASModuleList=nil UnitClass=UnitClass or function() return "Krieger","WARRIOR",1 end UnitExists=UnitExists or function(u) return u=="player" end')
print("Fenster:", ev('(function() local t={} for _,W in ipairs(CBAS.Suite.windows) do t[#t+1]=W.root..":"..#W.views end return table.concat(t," ") end)()'))
assert ev('CBAS.Suite.win.home~=nil and CBAS.Suite.win.flipper~=nil and CBAS.Suite.win.settings~=nil')
assert ev('CBAS.Suite.win.tracker==nil'), "Erholtbonus ist Reiter im Cockpit, kein eigenes Fenster"
# zwei Fenster gleichzeitig
print("Lage + Flipper:", run('CBAS.Suite:Select("home") CBAS.Suite:Select("flipper")'), ev('CBASWin_home:IsShown()'), ev('CBASWin_flipper:IsShown()'))
assert ev('CBASWin_home:IsShown() and CBASWin_flipper:IsShown()')
# Reiter: Unteransicht im selben Fenster
print("Reiter Erholtbonus:", run('for _,b in ipairs(CBAS.Suite.win.home.tabBtns) do if b.id=="chars" then b:GetScript("OnClick")(b) end end'), ev('CBAS.Suite.win.home.current'), ev('CBAS.Suite.panels.chars:IsShown()'), ev('CBAS.Suite.panels.home:IsShown()'))
assert ev('CBAS.Suite.win.home.current')=="chars" and ev('CBAS.Suite.panels.chars:IsShown()') and not ev('CBAS.Suite.panels.home:IsShown()')
print("Titel:", ev('CBAS.Suite.win.home.title:GetText()'))
# Modulliste
print("Modulliste:", run('if CBAS.Suite.list then CBAS.Suite.list:Hide() end CBAS.Suite:Toggle(nil, CBASMinimapButton)'), ev('CBAS.Suite.list:IsShown()'), ev('(function() local t={} for _,b in ipairs(CBAS.Suite.list.items) do t[#t+1]=b:GetText()..(b.state:GetText()~="" and "*" or "") end return table.concat(t,", ") end)()'))
print("Klick Flipper (zu):", run('for _,b in ipairs(CBAS.Suite.list.items) do if b.root=="flipper" then b:GetScript("OnClick")(b) end end'), ev('CBASWin_flipper:IsShown()'))
assert not ev('CBASWin_flipper:IsShown()')
print("Klick Flipper (auf, letzte Ansicht):", run('CBAS.Suite:Select("preiswache") CBASWin_flipper:Hide() CBAS.Suite:ToggleWindow("flipper")'), ev('CBAS.Suite.win.flipper.current'))
assert ev('CBAS.Suite.win.flipper.current')=="preiswache"
# Einstellungen ueber das Zahnrad: eigenes Fenster, zweiter Klick schliesst
print("Zahnrad:", run('CBAS.Suite.win.home.gear:GetScript("OnClick")()'), ev('CBASWin_settings:IsShown()'), run('CBAS.Suite.win.home.gear:GetScript("OnClick")()'), ev('CBASWin_settings:IsShown()'))
# Groesse je Fenster
print("Groesse Flipper:", run('CBAS.Suite:SetFrameSize(1200, 800, false, CBAS.Suite.win.flipper) CBAS.Suite:Layout(true)'), ev('CBAS.db.settings.winSize.flipper[1]'), ev('CBAS.db.settings.winSize.home'))
assert ev('CBAS.db.settings.winSize.flipper[1]')==1200 and ev('CBAS.db.settings.winSize.home')==None
print("Inhalt Flipper:", ev('CBAS.Suite:ContentSize("flipper")'), "| Lage:", ev('CBAS.Suite:ContentSize("home")'))
# Zoom fuer alle
print("Zoom 120 %:", run('CBAS.Suite:SetFrameScale(1.2)'), ev('CBASWin_home:GetScale()'), ev('CBASWin_flipper:GetScale()'))
# alle Ansichten einmal in ihrem Fenster
print("alle Ansichten:", run('for _,m in ipairs(CBAS.Suite.modules) do CBAS.Suite:Select(m.id) assert(CBAS.Suite.panels[m.id]:IsShown()) end'))
# Lage-Zeile oeffnet anderes Fenster
print("BG aus -> alle zu:", run('CBAS.Suite:HideAll()'), ev('(function() for _,W in ipairs(CBAS.Suite.windows) do if W.frame:IsShown() then return false end end return true end)()'))
print("/crap = Modulliste:", run('SlashCmdList["CBAS"]("")'), ev('CBAS.Suite.list:IsShown()'))
print("Esc schliesst:", ev('(function() for _,n in ipairs(UISpecialFrames) do if n=="CBASWin_flipper" then return true end end return false end)()'))
# 2.65.0: Cockpit (Uebersicht mit Tracker), Erholtbonus ohne Stufe 60 und mit Bankchars
print("Cockpit-Reiter:", ev('(function() local t={} for _,b in ipairs(CBAS.Suite.win.home.tabBtns) do t[#t+1]=b:GetText() end return table.concat(t,", ") end)()'))
assert ev('CBAS.Suite.panels.tracker==nil') and ev('CBAS.Tracker.UI.panel==CBAS.Suite.panels.home')
lua.execute('''local db=CBAS.Chars.db() local now=time()
db["Bankfrau-Nethergarde"]={level=12,xp=10,xpMax=1000,rested=500,t=now-3600,ok=true}
db["Twink-Nethergarde"]={level=30,xp=10,xpMax=5000,rested=100,t=now-3600,ok=true}
db["Main-Nethergarde"]={level=60,xp=0,xpMax=0,max=true,t=now-3600,ok=true}''')
names=lambda h: ev('(function() local t={} for _,e in ipairs(CBAS.Chars.Visible(%s)) do t[#t+1]=e.key end return table.concat(t,",") end)()'%h)
print("sichtbar:", names('false'))
assert "Main-Nethergarde" not in names('false') and "Bankfrau-Nethergarde" in names('false')
print("Bankfrau ausblenden:", ev('CBAS.Chars.Hide("Bankfrau")'), "| sichtbar:", names('false'), "| ausgeblendet:", names('true'))
assert "Bankfrau-Nethergarde" not in names('false') and "Bankfrau-Nethergarde" in names('true')
print("Ansicht:", run('CBAS.Suite:Select("chars") CBAS.Chars.UI:Refresh()'), ev('CBAS.Chars.UI.sum:GetText()'), "|", ev('CBAS.Chars.UI.hidBtn:GetText()'))
print("Ausgeblendete zeigen:", run('CBAS.Chars.UI.hidBtn:GetScript("OnClick")()'), ev('CBAS.Chars.UI.sum:GetText()'), ev('CBAS.Chars.UI.rows[1].key'))
print("wieder einblenden (Zeilenknopf):", run('CBAS.Chars.UI.rows[1].del:GetScript("OnClick")()'), names('false'), "| Liste:", ev('#CBAS.Chars.HiddenNames()'))
assert "Bankfrau-Nethergarde" in names('false')
print("Reiter-Namen:", ev('CBAS.Suite.byId.chars.name'), "|", ev('CBAS.Suite.byId.inis.name'), "|", ev('CBAS.Suite.byId.home.name'))
