# 2.67.2: Laenderflaggen - Gruppensuche-Quelle raus, Altdaten weg, von Hand setzen
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('''
local db=CBAS.db.country or {} CBAS.db.country=db
db["Earl Blackthorne"]={c="DE",t=time()}
db["Индарил Неревар"]={c="DE",t=time()}
db["Lucan Blackthorne"]={t=time(), v={DE=1}}
db["Capt Kush"]={t=time(), v={EN=3}, c="DE"}
db["Alt Eintrag"]={t=1, e="AT"}
''')
CO=lambda n: ev('(function(n) local c,s=CBAS.ChatFlags.CountryOf(n) return tostring(c).." / "..tostring(s) end)')(n)
print("Earl (nur Gruppensuche):", CO("Earl Blackthorne")); assert CO("Earl Blackthorne").startswith("nil")
print("Capt Kush (EN-Chat + alte Gruppensuche):", CO("Capt Kush")); assert CO("Capt Kush").startswith("GB / Sprache")
run('CBAS.ChatFlags.Cleanup()')
left=ev('(function() local t={} for k,e in pairs(CBAS.db.country) do t[#t+1]=k..(e.c and "(c)" or "") end table.sort(t) return table.concat(t,", ") end)()')
print("nach Aufräumen:", left)
assert "Earl" not in left and "(c)" not in left and "Capt Kush" in left and "Alt Eintrag" not in left
run('SlashCmdList["CBAS"]("land earl blackthorne GB")')
print("von Hand GB:", CO("Earl Blackthorne")); assert CO("Earl Blackthorne")=="GB / von Hand"
run('SlashCmdList["CBAS"]("land Capt Kush keine")')
print("von Hand keine:", CO("Capt Kush")); assert CO("Capt Kush").startswith("nil / von Hand")
run('SlashCmdList["CBAS"]("land Capt Kush auto")')
print("wieder auto:", CO("Capt Kush")); assert CO("Capt Kush").startswith("GB / Sprache")
run('SlashCmdList["CBAS"]("land Lucan Blackthorne UK")')
print("UK -> GB:", CO("Lucan Blackthorne"))
lua.execute('CBAS.db.country["Earl Blackthorne"].t=1')
run('CBAS.ChatFlags.Cleanup()')
print("Hand verfällt nicht:", CO("Earl Blackthorne")); assert CO("Earl Blackthorne")=="GB / von Hand"
print("Anzeigen:", run('SlashCmdList["CBAS"]("land Earl Blackthorne")'))
print("Version:", ev('CBAS.VERSION'))
