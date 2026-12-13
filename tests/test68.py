# 2.64.0: eigenes Fenster je Modul, Unteransichten als Reiter, Modulliste am Minimap-Knopf
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('UIParent._w=1920 UIParent._h=1080 CBASModuleList=nil UnitClass=UnitClass or function() return "Krieger","WARRIOR",1 end UnitExists=UnitExists or function(u) return u=="player" end')
print("Fenster:", ev('(function() local t={} for _,W in ipairs(CBAS.Suite.windows) do t[#t+1]=W.root..":"..#W.views end return table.concat(t," ") end)()'))
assert ev('CBAS.Suite.win.home~=nil and CBAS.Suite.win.flipper~=nil and CBAS.Suite.win.settings~=nil')
assert ev('CBAS.Suite.win.tracker==nil'), "Tracker ist Reiter der Lage, kein eigenes Fenster"
# zwei Fenster gleichzeitig
print("Lage + Flipper:", run('CBAS.Suite:Select("home") CBAS.Suite:Select("flipper")'), ev('CBASWin_home:IsShown()'), ev('CBASWin_flipper:IsShown()'))
assert ev('CBASWin_home:IsShown() and CBASWin_flipper:IsShown()')
# Reiter: Unteransicht im selben Fenster
print("Reiter Tracker:", run('for _,b in ipairs(CBAS.Suite.win.home.tabBtns) do if b.id=="tracker" then b:GetScript("OnClick")(b) end end'), ev('CBAS.Suite.win.home.current'), ev('CBAS.Suite.panels.tracker:IsShown()'), ev('CBAS.Suite.panels.home:IsShown()'))
assert ev('CBAS.Suite.win.home.current')=="tracker" and ev('CBAS.Suite.panels.tracker:IsShown()') and not ev('CBAS.Suite.panels.home:IsShown()')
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
