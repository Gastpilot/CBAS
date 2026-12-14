# 2.68.0: Schilder ueber NPCs (Zeppelinmeister + eigene)
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('''
CV={nameplateShowFriendlyNPCs="0"}
C_CVar={GetCVar=function(k) return CV[k] end, SetCVar=function(k,v) CV[k]=v return true end}
InCombatLockdown=function() return COMBAT end
IsInInstance=function() return false end
POS={m=1411,x=0.9,y=0.9}
C_Map=C_Map or {}
C_Map.GetBestMapForUnit=function() return POS.m end
C_Map.GetPlayerMapPosition=function() return {x=POS.x,y=POS.y} end
C_Map.GetMapInfo=function(m) return {name=({[1411]="Durotar",[1420]="Tirisfal"})[m] or "?"} end
UNITS={}
UnitName=function(u) local x=UNITS[u] return x and x.name end
UnitGUID=function(u) local x=UNITS[u] return x and ("Creature-0-1-2-3-"..x.id.."-0000") end
PLATES={}
C_NamePlate={GetNamePlateForUnit=function(u) return PLATES[u] end, GetNamePlates=function() local t={} for u,p in pairs(PLATES) do t[#t+1]=p end return t end}
''')
SG='CBAS.Signs'
print("an (Standard):", ev(SG+'.On()'))
run(SG+'.Tick()'); print("weit weg: CVar", ev('CV.nameplateShowFriendlyNPCs')); assert ev('CV.nameplateShowFriendlyNPCs')=="0"
lua.execute('POS.x=0.51 POS.y=0.14'); run(SG+'.Tick()')
print("am Durotar-Turm: CVar", ev('CV.nameplateShowFriendlyNPCs')); assert ev('CV.nameplateShowFriendlyNPCs')=="1"
lua.execute('UNITS.nameplate1={name="Frezza",id=9564} PLATES.nameplate1=CreateFrame("Frame") PLATES.nameplate1.namePlateUnitToken="nameplate1"')
run('CBAS.Signs.Show("nameplate1")')
found=ev('(function() local f=CBAS.Signs.labels.nameplate1 return f and f.text._text.." / "..f.sub._text end)()')
print("Schild über Frezza:", found); assert found=="nach Unterstadt / Tirisfal"
lua.execute('UNITS.nameplate2={name="Snurk Bucksquick",id=12136} PLATES.nameplate2=CreateFrame("Frame")')
run('CBAS.Signs.Show("nameplate2")')
print("Schild über Snurk:", ev('CBAS.Signs.labels.nameplate2 and CBAS.Signs.labels.nameplate2.text._text'))
assert ev('CBAS.Signs.labels.nameplate2.text._text')=="nach Grom'gol"
print("Position gelernt:", ev('CBAS.db.signs.pos["Frezza"] and (CBAS.db.signs.pos["Frezza"].m.." "..CBAS.db.signs.pos["Frezza"].x)'))
lua.execute('UNITS.nameplate3={name="Gamon",id=6466} PLATES.nameplate3=CreateFrame("Frame")')
run('CBAS.Signs.Show("nameplate3")')
print("fremder NPC ohne Schild:", ev('CBAS.Signs.labels.nameplate3')); assert ev('CBAS.Signs.labels.nameplate3') is None
# Kampf: kein CVar-Wechsel
lua.execute('COMBAT=true POS.x=0.9 POS.y=0.9'); run(SG+'.Tick()')
print("weg, aber im Kampf: CVar", ev('CV.nameplateShowFriendlyNPCs')); assert ev('CV.nameplateShowFriendlyNPCs')=="1"
lua.execute('COMBAT=false'); run(SG+'.Tick()')
print("weg, nach Kampf: CVar", ev('CV.nameplateShowFriendlyNPCs')); assert ev('CV.nameplateShowFriendlyNPCs')=="0"
# Spieler hat Plaketten selbst an -> nicht anfassen
lua.execute('CV.nameplateShowFriendlyNPCs="1" POS.x=0.51 POS.y=0.14'); run(SG+'.Tick()'); lua.execute('POS.x=0.9'); run(SG+'.Tick()')
print("eigene Einstellung bleibt:", ev('CV.nameplateShowFriendlyNPCs')); assert ev('CV.nameplateShowFriendlyNPCs')=="1"
# eigenes Schild
lua.execute('UNITS.target={name="Gamon",id=6466}')
print(run('SlashCmdList["CBAS"]("schild Reparieren")'), ev('CBAS.db.signs.own[6466].text'))
assert ev('CBAS.db.signs.own[6466].text')=="Reparieren"
print("Liste:", run('SlashCmdList["CBAS"]("schild liste")'))
print("weg:", run('SlashCmdList["CBAS"]("schild weg")'), ev('CBAS.db.signs.own[6466]'))
# Feature-Karte
run('SlashCmdList["CBAS"]("features")')
run('for _,ch in ipairs(CBAS.Features.UI.chips) do if ch.group=="Welt" then ch:GetScript("OnClick")(ch) end end')
print("Karte Welt:", ev('CBAS.Features.UI.cards[1].name:GetText()'), "|", ev('CBAS.Features.UI.cards[1].status:GetText()'))
assert ev('CBAS.Features.UI.cards[1].f.id')=="npcSigns"
run('local c=CBAS.Features.UI.cards[1] c.toggle:SetChecked(false) c.toggle:GetScript("OnClick")(c.toggle)')
print("aus:", ev(SG+'.On()'), ev('CBAS.db.settings.npcSigns'))
print("Version:", ev('CBAS.VERSION'))
assert not ev(SG+'.On()') and ev('CBAS.db.settings.npcSigns')==False
run('local c=CBAS.Features.UI.cards[1] c.toggle:SetChecked(true) c.toggle:GetScript("OnClick")(c.toggle)')
assert ev(SG+'.On()')
# andere Schalter mit "aus = false": Berufe teilen, Ruf im Mob-Tooltip
for fid,key in (("guildShare","guildShare"),("mobRep","mobRep")):
    lua.execute('for _,f in ipairs(CBAS.Features.All()) do if f.id=="%s" then CBAS.Features.Set(f,false) end end'%fid)
    off=ev('CBAS.db.settings.%s'%key)
    lua.execute('for _,f in ipairs(CBAS.Features.All()) do if f.id=="%s" then CBAS.Features.Set(f,true) end end'%fid)
    on=ev('CBAS.db.settings.%s'%key)
    print(fid,"aus ->",off,"| an ->",on); assert off==False and on is None
