# 2.84.3: Dungeon-Notschalter (Standard an) – CBAS ist in 5er-Instanzen still
exec(open('/tmp/test34.py').read().split('print("Einstellungen:"')[0])
ev=la.eval
la.execute('INST={false,"none"} IsInInstance=function() return INST[1], INST[2] end')
la.execute('CBAS.UpdateBG()')
assert ev('CBAS.off')==False, "draussen an"
la.execute('INST={true,"party"} CBAS.UpdateBG()')
assert ev('CBAS.off')==True, "im Dungeon still (Standard)"
la.execute('n=0 local t=CBAS.NewTicker("Test",1,function() n=n+1 end)')
la.execute('INST={true,"raid"} CBAS.UpdateBG()')
assert ev('CBAS.off')==False, "Raid nicht betroffen"
la.execute('CBAS.db.settings.dungeonOff=false INST={true,"party"} CBAS.UpdateBG()')
assert ev('CBAS.off')==False, "Schalter aus = laeuft im Dungeon"
la.execute('CBAS.db.settings.dungeonOff=nil CBAS.UpdateBG()')
assert ev('CBAS.off')==True
la.execute('INST={false,"none"} CBAS.UpdateBG()')
assert ev('CBAS.off')==False, "nach dem Dungeon wieder an"
print("Dungeon-Schalter: OK")
