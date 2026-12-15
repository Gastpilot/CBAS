# 2.76.0: Raid › Softres automatisch aus Gargul (test76)
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
R='CBAS.Raid'
lua.execute('IsInGroup = function() return true end')

# ohne Gargul
print("ohne Gargul:", ev(R+'.GargulData()')); assert ev(R+'.GargulData()')[0] is None
print("Sync ohne Gargul:", ev(R+'.SyncGargul()')); assert ev(R+'.SyncGargul()')==False
print("Zustand:", ev(R+'.gargulState')); assert ev(R+'.gargulState')=="fehlt"

# Gargul geladen, aber leer (so sah es heute Nacht aus)
lua.execute('''Gargul = { DB = { SoftRes = {} }, Events = { reg = {}, register = function(self, id, ev, fn) self.reg[ev] = fn end } }''')
print("Gargul leer:", ev(R+'.SyncGargul()'), ev(R+'.gargulState')); assert ev(R+'.gargulState')=="leer"

# Raidleiter sendet die Liste -> Gargul speichert sie
lua.execute('''
Gargul.DB.SoftRes = {
  MetaData = { id = "penZjB4e", url = "https://softres.it/raid/penZjB4e", importedAt = 1797300000, updatedAt = 1797200000 },
  SoftReserves = {
    { name = "craphunt qt", class = "warrior", note = "", plusOnes = 2, Items = { 17068 } },
    { name = "belandria frostfire", class = "mage", note = "BiS", plusOnes = 0, Items = { 279031, 17068 } },
    { name = "kage yami", class = "warrior", note = "", plusOnes = 0, Items = {} },
  } }
''')
print("Sync:", run(R+'.SyncGargul()'))
l=ev(R+'.SR()')
print("aktive Liste:", l.title, "|", l.n, "Reservierungen | Quelle", l.src)
assert l.src=="gargul" and l.n==3 and l.gid=="penZjB4e"
print("Spieler:", sorted([p.name for p in l.players.values()]))
assert ev(R+'.SR().players["craphunt qt"].name')=="Craphunt Qt" and ev(R+'.SR().players["craphunt qt"].plus')==2
assert ev(R+'.SR().players["belandria frostfire"].class')=="MAGE"
by=ev('#'+R+'.SR().items[17068].by'); print("Deathbringer (17068) reserviert von", by); assert by==2
assert ev(R+'.HasSR(17068, "craphunt qt")')
assert ev(R+'.SR().players["kage yami"]') is None   # ohne Gegenstand nicht als Reservierer

# nichts Neues -> nichts doppelt
assert ev(R+'.SyncGargul()')==False and ev('#'+R+'.db().lists')==1
# Spieler laedt selbst eine CSV -> die bleibt aktiv, solange Gargul sich nicht aendert
lua.execute(R+'''.ImportSoftres("Item Name,Item ID,From,Raider Name,Raider Class,Raider Spec,Raider Note,Extra Reserves,Date\\nDreadmire Hatchet,278227,Boss,Craphunt Qt,Warrior,Fury,,0,2026-12-14")''')
assert ev(R+'.SR().src') is None
assert ev(R+'.SyncGargul()')==False and ev(R+'.SR().src') is None
print("eigene CSV bleibt aktiv:", ev(R+'.SR().title'))
# Gargul bekommt neue Reservierung -> gleiche Liste wird ersetzt (nicht doppelt) und aktiv
lua.execute('table.insert(Gargul.DB.SoftRes.SoftReserves, { name = "okay cool", class = "mage", Items = { 19019 } }) Gargul.DB.SoftRes.MetaData.updatedAt = 1797300500')
print("Sync nach Änderung:", run(R+'.SyncGargul()'))
assert ev(R+'.SR().src')=="gargul" and ev(R+'.SR().n')==4
n=lua.eval('function() local c=0 for _,l in ipairs(CBAS.Raid.db().lists) do if l.src=="gargul" then c=c+1 end end return c end')()
print("Gargul-Listen gespeichert:", n, "| alle Listen:", ev('#'+R+'.db().lists')); assert n==1 and ev('#'+R+'.db().lists')==2
# Gargul loescht nach 10 Std. -> CBAS behaelt die Liste
lua.execute('Gargul.DB.SoftRes = {}')
assert ev(R+'.SyncGargul()')==False and ev(R+'.SR().src')=="gargul"
print("nach Gargul-Löschen noch da:", ev(R+'.SR().n'), "Reservierungen")

# Schalter
print(run('SlashCmdList["CBAS"]("raid gargul")')); assert ev(R+'.db().set.gargulSR')==False
lua.execute('Gargul.DB.SoftRes = { MetaData = { id = "X1", importedAt = 1797400000 }, SoftReserves = { { name = "a b", Items = { 1 } } } }')
assert ev(R+'.SyncGargul()')==False
print(run('SlashCmdList["CBAS"]("raid gargul")')); assert ev(R+'.SR().gid')=="X1"

# Ansicht
print(run('CBAS.Suite:Select("raidsr")'))
txt=lua.eval('''function()
  local SV = CBAS.Raid.SRUI
  return SV.imp.gargul:GetText(), SV.imp.which:GetText(), SV.imp.gbtn:IsShown()
end''')()
print("Hinweis:", txt[0]); print("Liste:", txt[1])
assert "automatisch aus Gargul" in txt[0] and "Gargul" in txt[1] and txt[2]
print("Version:", ev('CBAS.VERSION')); assert ev('CBAS.VERSION').startswith("2.76")
print("OK")
