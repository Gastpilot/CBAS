# 2.80.0: Raid › Buffs – Buff-Erinnerung, per Klick im Raid-/Gruppenchat sagen (test79)
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
B='CBAS.Raid.Buffs'
lua.execute('''
-- Raid mit 6 Spielern: Priester, Magier, Druide, Krieger, Schurke, ich (Krieger)
MEM = {
  raid1 = { "Craphunt Qt", "WARRIOR", { "Machtwort: Seelenstärke", "Arkane Brillanz", "Fläschchen der Titanen", "Satt", "Elixier des Mungos" } },
  raid2 = { "Anna Licht", "PRIEST",  { "Machtwort: Seelenstärke", "Mal der Wildnis", "Arkane Intelligenz" } },
  raid3 = { "Bert Frost", "MAGE",    { "Gebet der Seelenstärke", "Arkane Brillanz" } },
  raid4 = { "Carl Baum", "DRUID",    { "Machtwort: Seelenstärke", "Mal der Wildnis" } },
  raid5 = { "Dora Axt", "WARRIOR",   { "Mal der Wildnis" } },
  raid6 = { "Emil Dolch", "ROGUE",   { "Machtwort: Seelenstärke", "Gabe der Wildnis" }, away = true },
}
IsInRaid = function() return true end
IsInGroup = function() return true end
UnitExists = function(u) return MEM[u] ~= nil or u == "player" end
UnitName = function(u) if u == "player" then u = "raid1" end local m = MEM[u]; if not m then return nil end local a, b = m[1]:match("(%S+) (%S+)") return a, b end
UnitClass = function(u) if u == "player" then u = "raid1" end local m = MEM[u]; return m and m[2], m and m[2] end
UnitIsVisible = function(u) return not (MEM[u] and MEM[u].away) end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function() return false end
UnitIsUnit = function(a, b) return (a == "player" and b == "raid1") or (a == "raid1" and b == "player") or a == b end
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetAuraDataByIndex = function(u, i)
  if u == "player" then u = "raid1" end
  local m = MEM[u]; if not m then return nil end
  local n = m[3][i]; if not n then return nil end
  return { name = n }
end
SENT = {}
SendChatMessage = function(msg, ch) SENT[#SENT + 1] = { msg, ch } end
C_ChatInfo = C_ChatInfo or {}
C_ChatInfo.SendChatMessage = nil
''')
# raid1 ist der Spieler selbst: Roster nutzt raid1..; "me" ueber unit=="player" -> im Mock ist raid1 nicht "player"
res=ev(B+'.Check()')
print("Mitglieder", res.members, "geprüft", res.checked, "außer Sicht", res.away)
assert res.members==6 and res.checked==5 and res.away==1
rows={r.b.key: r for r in res.rows.values()}
def miss(k): return sorted(list(rows[k].miss.values()))
print("Seelenstärke fehlt:", miss("fort")); assert miss("fort")==["Dora Axt"]
print("Mal der Wildnis fehlt:", miss("motw")); assert miss("motw")==["Bert Frost","Craphunt Qt"]
print("Arkane Intelligenz fehlt:", miss("int"), "(Krieger/Schurken brauchen sie nicht)"); assert miss("int")==["Carl Baum"]
print("Segen der Könige:", rows["kings"].active, rows["kings"].why); assert not rows["kings"].active and "Paladin" in rows["kings"].why
print("Göttlicher Willen:", rows["spirit"].why); assert rows["spirit"].why=="verteilt gerade niemand"
print("Fehlend insgesamt:", ev(B+'.MissingCount()')); assert ev(B+'.MissingCount()')==4

# Chat: nur auf Klick, Raid
ok=ev('('+B+'.Say("RAID"))'); sent=ev('SENT')
print("Raid-Ansage:", [ (s[1], s[2]) for s in sent.values()])
assert ok and len(sent)==1 and sent[1][2]=="RAID" and "Seelenstärke fehlt (1): Dora" in sent[1][1] and "Mal der Wildnis fehlt (2): Bert, Craphunt" in sent[1][1]
# Sperre gegen Spam (3 s)
assert ev('('+B+'.Say("RAID"))')==False and len(ev('SENT'))==1
# einzelner Buff in die Gruppe
lua.execute('CBAS.Raid.Buffs.lastSay = -100 SENT = {}')
ok=ev('('+B+'.Say("PARTY","int"))'); sent=ev('SENT')
print("Gruppe, nur Int:", sent[1][1], sent[1][2])
assert sent[1][2]=="PARTY" and "Arkane Intelligenz fehlt (1): Carl – Magier bitte buffen" in sent[1][1] and "Seelenstärke" not in sent[1][1]
# lange Listen werden geteilt (<= 255 Zeichen)
long=lua.eval('function() local r = { rows = {} } for i=1,9 do local m = {} for j=1,12 do m[j] = "Spielername"..j.." X" end r.rows[i] = { active = true, miss = m, b = { label = "Buff Nummer "..i, key = "k"..i, by = "PRIEST" } } end return CBAS.Raid.Buffs.Lines(r) end')()
print("lange Ansage:", len(long), "Zeilen, längste", max(len(x.encode()) for x in long.values()), "Bytes")
assert 1 < len(long) <= 3 and all(len(x.encode()) <= 260 for x in long.values())
# ausserhalb einer Gruppe -> nichts senden
lua.execute('IsInRaid = function() return false end IsInGroup = function() return false end SENT = {} CBAS.Raid.Buffs.lastSay = -100')
print("ohne Gruppe:", ev('('+B+'.Say("RAID"))'), len(ev('SENT'))); assert len(ev('SENT'))==0
lua.execute('IsInRaid = function() return true end IsInGroup = function() return true end')

# Senden gesperrt (Midnight) -> Meldung, kein Fehler
lua.execute('SendChatMessage = function() error("blocked") end CBAS.Raid.Buffs.lastSay = -100')
print("gesperrt:", ev('('+B+'.Say("RAID"))'))

# Erinnerung beim Bereitschaftscheck
shown=ev(B+'.Remind()')
print("Erinnerung:", shown); print(ev('CBASRaidBuffReminder.txt:GetText()'))
assert shown and ev('CBASRaidBuffReminder:IsShown()') and "Mal der Wildnis" in ev('CBASRaidBuffReminder.txt:GetText()')
print(run('SlashCmdList["CBAS"]("raid fehlt aus")')); assert ev('CBAS.Raid.db().set.buffReminder')==False
assert ev(B+'.Remind()')==False
print(run('SlashCmdList["CBAS"]("raid fehlt an")'))

# Namen aus dem Spiel (andere Sprache)
lua.execute('''C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) if id == 1243 then return "Power Word: Fortitude" end end
CBAS.Raid.Buffs.byName = nil CBAS.Raid.Buffs.fromGame = nil''')
assert ev(B+'.Names()["power word: fortitude"]')=="fort" and ev(B+'.fromGame')

# Ansicht
print(run('CBAS.Suite:Select("raidbuffs")'))
r=lua.eval('''function() local V = CBAS.Raid.Buffs.UI
  return V.top.info:GetText(), V.list.rows[2].txt:GetText(), V.list.rows[2].raid:IsShown(), V.list.rows[6].txt:GetText(), V.top.me:GetText() end''')()
print("Kopf:", r[0]); print("Mal der Wildnis:", r[1], "| Knopf Raid:", r[2]); print("Könige:", r[3]); print("Ich:", r[4])
assert "Mal der Wildnis" in r[4]   # ich (raid1) bin im Raid nicht "player" -> ueber UnitIsUnit erkannt
assert "Geprüft 5 von 6" in r[0] and "fehlt bei 2" in r[1] and r[2] and "kein Paladin" in r[3]
print("OK")
