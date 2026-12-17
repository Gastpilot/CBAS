# 2.81.0: Raid › Beute-Verteilung (Raids + Dungeons, Grafik, Geierwacht-Übernahme) (test80)
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
L='CBAS.Raid.Loot'
lua.execute('''
INST = "party"
IsInInstance = function() return true, INST end
GetInstanceInfo = function() return INST == "party" and "Stratholme" or "Onyxias Hort", INST, 1, "Normal", 5, 0, false, 329 end
GRP = { {"Craphunt Qt","WARRIOR"}, {"Snezu Indica","MAGE"}, {"Turok Thunderclaw","DRUID"}, {"Jáson Todd","ROGUE"}, {"Couscous Blackthorn","HUNTER"} }
IsInRaid = function() return INST == "raid" end
IsInGroup = function() return true end
UnitExists = function(u) if u == "player" then return true end local i = tonumber(u:match("party(%d)")) return i and GRP[i + 1] ~= nil end
UnitName = function(u) local i = u == "player" and 1 or (tonumber(u:match("%d")) + 1) local m = GRP[i]; if not m then return nil end local a, b = m[1]:match("(%S+) (%S+)") return a, b end
UnitClass = function(u) local i = u == "player" and 1 or (tonumber(u:match("%d")) + 1) local m = GRP[i]; return m and m[2], m and m[2] end
C_Item = C_Item or {}
C_Item.GetItemQualityByID = nil
C_Item.GetItemInfoInstant = function(id) if id == 12843 then return id, "Quest", "", "", 0, 12, 0 end return id, "Rüstung", "", "INVTYPE_CHEST", 0, 4, 0 end
function LOOT(who, id, q, name) return who .. " erhält Beute: |cnIQ" .. q .. ":|Hitem:" .. id .. "::::::::60:1491:::::::::|h[" .. (name or "Ding") .. "]|h|r." end
''')
# Muster pruefen
w=lua.eval('function(m) return CBAS.Raid.ParseLoot(m) end')(ev('LOOT("Snezu Indica", 13346, 3, "Roben")'))
print("Beutezeile erkannt:", w)
assert w and w[0]=="Snezu Indica" and w[2]==13346 and w[3]==3
# Dungeon: Gruppe + Beute (Snezu bekommt viel)
lua.execute('CBAS.Raid.Loot.ev = nil')
fire=lua.eval('function(e,...) local f = CBAS.Raid.Loot._ev end')
for who,id,q in [("Snezu Indica",13346,3),("Snezu Indica",22408,3),("Snezu Indica",11979,2),("Snezu Indica",13373,3),
                 ("Turok Thunderclaw",16732,3),("Craphunt Qt",248713,2),("Snezu Indica",12843,2),("Snezu Indica",18422,4)]:
    lua.eval('function(m) return CBAS.Raid.Loot.OnLoot(m) end')(ev('LOOT("%s", %d, %d)'%(who,id,q)))
d=ev(L+'.db().dungeons'); print("Dungeon-Läufe:", len(d), "| Beute im Lauf:", len(d[1].loot), "| Teilnehmer:", sorted(m.name for m in d[1].members.values()))
assert len(d)==1 and len(d[1].loot)==8 and len(list(d[1].members.keys()))==5
res=ev(L+'.Collect({scope="run", minQ=2, gear=true})')
pl=[(p.name, p.n) for p in res.players.values()]
print("Verteilung (nur Ausrüstung):", pl, "| gesamt", res.total, "| fair", round(res.fair,2))
assert pl[0]==("Snezu Indica",5) and res.total==7 and len(pl)==5 and pl[-1][1]==0   # Geißelstein (Quest) zählt nicht
res2=ev(L+'.Collect({scope="run", minQ=3, gear=false})'); print("ab Blau, alles:", res2.total); assert res2.total==5
print("Fazit:", ev(L+'.Summary('+L+'.Collect({scope="run", minQ=2, gear=true}))'))
assert "am meisten: Snezu (5" in ev(L+'.Summary('+L+'.Collect({scope="run", minQ=2, gear=true}))')

# Raid-Beute landet nicht mehr im Dungeon und umgekehrt
lua.execute('INST = "raid"')
assert lua.eval('function(m) return CBAS.Raid.Loot.OnLoot(m) end')(ev('LOOT("Snezu Indica", 1, 4)')) is None
lua.execute('INST = "party"')
before=len(ev('CBAS.Raid.db().raids'))
r=lua.eval('function(m) return CBAS.Raid.OnLoot(m) end')(ev('LOOT("Snezu Indica", 2, 4)'))
print("Dungeon-Beute im Raid-Log:", r); assert r is None and len(ev('CBAS.Raid.db().raids'))==before

# Geierwacht-Übernahme
lua.execute('''
CBAS.db.loot = { runs = {
  { id = 171, instance = true, itype = "party", zone = "Scholomance", start = 1797454728, stop = 1797459564,
    members = { ["Craphunt Qt"] = "WARRIOR", ["Anna Licht"] = "PRIEST", ["Bert Frost"] = "MAGE" } },
  { id = 172, instance = true, itype = "raid", zone = "Onyxias Hort", start = 1797460000, members = {} } },
  history = {
    { run = 171, player = "Anna Licht", won = true, link = "|cnIQ3:|Hitem:13346::|h[Roben]|h|r", t = 1797455000, kind = "need" },
    { run = 171, player = "Anna Licht", won = true, link = "|cnIQ3:|Hitem:13347::|h[X]|h|r", t = 1797455100, kind = "greed" },
    { run = 171, player = "Bert Frost", kind = "greed", link = "|cnIQ2:|Hitem:5::|h[Y]|h|r", t = 1797455200 },
    { run = 172, player = "Bert Frost", won = true, link = "|cnIQ4:|Hitem:6::|h[Z]|h|r", t = 1797460100 } } }
CBAS.Raid.db().lootSeeded = nil
''')
n=ev(L+'.SeedFromGeier()'); print("aus Geierwacht übernommen:", n, "Lauf/Läufe")
assert n==1 and ev(L+'.SeedFromGeier()')==0
runs=ev(L+'.Runs()'); print("Läufe:", [(x.kind, x.zone) for x in runs.values()])
sch=[x for x in runs.values() if x.zone=="Scholomance"][0]
assert len(sch.run.loot)==2 and len(list(sch.run.members.keys()))==3

# Zeiträume
allr=ev(L+'.Collect({scope="all", minQ=2, gear=false})'); print("Alles:", allr.total, "Gegenstände aus", len(allr.runs), "Läufen")
assert allr.total==10

# Ansicht
print(run('CBAS.Suite:Select("raidloot")'))
v=lua.eval('''function() local V = CBAS.Raid.Loot.UI
  return V.top.run:GetText(), V.top.sum:GetText(), V.chart.rows[1].name:GetText(), V.chart.rows[1].cnt:GetText(), V.chart.fair:IsShown(), V.chart.rows[1].seg[3]:IsShown() end''')()
print("Lauf:", v[0]); print("Fazit:", v[1]); print("Zeile 1:", v[2], v[3], "| faire Linie:", v[4])
assert v[4] and v[5] and "Snezu" in v[2]
print(run('SlashCmdList["CBAS"]("raid beute")'))
print("OK")

# 2.81.1: deutsche Würfelzeile (Positions-Platzhalter %1$s) + Forever-Links in Ansagen
pat=ev('CBAS.Raid.FmtToPattern("%1$s würfelt. Ergebnis: %2$d (%3$d-%4$d)")')
print("Würfelmuster:", pat)
m=lua.eval('function(p) return ("Craphunt Qt würfelt. Ergebnis: 87 (1-100)"):match(p) end')(pat)
print("erkannt:", m); assert m==("Craphunt Qt","87","1","100")
r=lua.eval('function() return CBAS.Raid.ParseRoll("Craphunt Qt würfelt. Ergebnis: 87 (1-100)") end')()
print("ParseRoll:", r); assert r==("Craphunt Qt",87,1,100)
# keine Fehler mehr bei normalen Systemmeldungen
print("Systemmeldung:", lua.eval('function() return pcall(CBAS.Raid.ParseRoll, "Plündern zu \\"Plündern als Gruppe\\" geändert.") end')())
assert lua.eval('function() return pcall(CBAS.Raid.ParseRoll, "Plündern zu \\"Plündern als Gruppe\\" geändert.") end')()==True
lk=lua.eval('function(m) return m:match("(|c%w+:?|Hitem:.-|h.-|h|r)") end')("{rt3} Gargul : I received |cnIQ1:|Hitem:9421::::|h[Stein]|h|r from Kl")
print("Link aus Chat:", lk); assert lk=="|cnIQ1:|Hitem:9421::::|h[Stein]|h|r"
print("OK 2.81.1")
