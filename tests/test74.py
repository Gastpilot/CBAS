# 2.71.0: Raid › Onyxia Deep Breath auf der Minimap
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('''
LINES = {}
local function lineObj()
  local l = { pts = {}, shown = true }
  function l:SetColorTexture() end
  function l:ClearAllPoints() self.pts = {} end
  function l:SetStartPoint(p, rel, x, y) self.pts.s = { x, y } end
  function l:SetEndPoint(p, rel, x, y) self.pts.e = { x, y } end
  function l:SetThickness(w) self.w = w end
  function l:Show() self.shown = true end
  function l:Hide() self.shown = false end
  function l:IsShown() return self.shown end
  LINES[#LINES + 1] = l
  return l
end
local cf = CreateFrame
CreateFrame = function(...) local f = cf(...); f.CreateLine = function() return lineObj() end; return f end
Minimap = CreateFrame("Frame", "Minimap", UIParent); Minimap:SetSize(140, 140)
Minimap.GetZoom = function() return 0 end
IsIndoors = function() return true end
POS = nil
UnitPosition = function(u) if POS then return POS[1], POS[2], 0, 249 end return nil end
FACING = 0
GetPlayerFacing = function() return FACING end
INST = 249
GetInstanceInfo = function() return INST == 249 and "Onyxias Hort" or "Orgrimmar", "raid", 9, "", 40, 0, false, INST end
GetCVar = function(k) if k == "rotateMinimap" then return ROT or "0" end end
SOUNDS = 0
SOUNDKIT = { RAID_WARNING = 8959 }
PlaySound = function() SOUNDS = SOUNDS + 1 end
SECRET = {}
issecretvalue = function(v) return SECRET[v] == true end
T = 100
GetTime = function() return T end
''')
O='CBAS.Raid.Ony'
fire=lambda e,*a: lua.eval('function(e,...) CBAS.Raid.Ony.ev.h(CBAS.Raid.Ony.ev,e,...) end')(e,*a)
fire("PLAYER_ENTERING_WORLD")
print("in Onyxias Hort:", ev(O+'.InLair()'), "| lauscht:", ev(O+'.listening')); assert ev(O+'.listening')

# Geometrie
print("Kompass Westen:", ev(O+'.Compass(0,1)'), "Osten:", ev(O+'.Compass(0,-1)'), "NW:", ev(O+'.Compass(1,1)'))
assert ev(O+'.Compass(0,1)')=="W" and ev(O+'.Compass(0,-1)')=="E" and ev(O+'.Compass(1,1)')=="NW" and ev(O+'.Compass(-1,-1)')=="SE"
print("Blick Norden, Ziel Westen:", ev(O+'.Relative(0,1,0)')); assert ev(O+'.Relative(0,1,0)')=="nach links"
print("Blick Westen, Ziel Norden:", ev(O+'.Relative(1,0,math.pi/2)')); assert ev(O+'.Relative(1,0,math.pi/2)')=="nach rechts"
x,y=ev(O+'.ToMap(0,1,1,math.pi/2)'); print("drehende Minimap, Blick Westen, Punkt im Westen ->", round(x,3), round(y,3)); assert abs(x)<1e-9 and abs(y-1)<1e-9
x,y=ev(O+'.ToMap(10,0,2)'); print("Norden 10 m, 2 px/m ->", x, y); assert (x,y)==(0,20)
x,y=ev(O+'.ToMap(0,10,2)'); print("Westen 10 m ->", x, y); assert (x,y)==(-20,0)
c=ev(O+'.Clip(-100,0,100,0,70)'); print("Zuschneiden auf Kreis:", c); assert abs(c[0]+70)<1e-9 if isinstance(c,tuple) else True
print("ganz draußen:", ev(O+'.Clip(-100,90,100,90,70)')); assert ev(O+'.Clip(-100,90,100,90,70)') is None

# 1) Zauber-ID N->S, ich stehe mitten in der Hoehle (in der Bahn)
lua.execute('POS = { -23.6, -215.4 }')
fire("UNIT_SPELLCAST_START","boss1","guid",17086)
t1=ev('CBASOnyBreathWarn.t1:GetText()'); t2=ev('CBASOnyBreathWarn.t2:GetText()')
print(t1, "|", t2)
assert "Norden → Süden" in t1 and "IN DER BAHN" in t2
assert ev('CBASOnyBreathMap:IsShown()'), "Minimap-Strich fehlt"
band=ev('CBASOnyBreathMap.band')
s=band.pts.s; e=band.pts.e
print("Strich auf der Minimap: von", (round(s[1],1),round(s[2],1)), "nach", (round(e[1],1),round(e[2],1)), "Breite", round(band.w,1), "px")
assert s[2]>0 and e[2]<0 and abs(s[1])<2   # von oben (Norden) nach unten (Sueden), senkrecht
assert ev('SOUNDS')==1
# Blick nach Norden, Bahn N-S geht durch mich -> seitlich raus (links/rechts, Westen/Osten)
assert ("links" in t2 or "rechts" in t2) and ("Westen" in t2 or "Osten" in t2)

# 2.74.1: Pfeilspitze am Ziel (Sueden = unten): beide Striche gehen vom Bahnende nach oben zurueck
a1=ev('CBASOnyBreathMap.ah1'); a2=ev('CBASOnyBreathMap.ah2')
print("Pfeil:", (round(a1.pts.s[1],1),round(a1.pts.s[2],1)), "->", (round(a1.pts.e[1],1),round(a1.pts.e[2],1)), "/", (round(a2.pts.e[1],1),round(a2.pts.e[2],1)))
assert a1.pts.s[2]==e[2] and a1.pts.e[2]>e[2] and a2.pts.e[2]>e[2] and a1.pts.e[1]*a2.pts.e[1]<0
dg=lambda k: ev('CBAS.db.raid.ony.diag.'+k)
print("Protokoll: Besuche", dg('visits'), "Zauber", dg('casts'), "mit ID", dg('castIds'))
assert dg('visits')>=1 and dg('castIds')>=1
# 2) seitlich stehen -> sicher
lua.execute('POS = { -23.6, -190 }')
run(O+'.Draw()'); t2=ev('CBASOnyBreathWarn.t2:GetText()'); print("25 m westlich:", t2); assert "Sicher" in t2

# 3) Emote danach aendert die Richtung nicht
fire("CHAT_MSG_RAID_BOSS_EMOTE","%s holt tief Luft...")
assert "Norden → Süden" in ev('CBASOnyBreathWarn.t1:GetText()')

# 4) Zeit abgelaufen -> weg
lua.execute('T = 200'); run(O+'.active.until_ = 0'); lua.eval('function() CBAS.Raid.Ony.ticker._scripts.OnUpdate(CBAS.Raid.Ony.ticker, 1) end')()
print("nach Ablauf sichtbar:", ev('CBASOnyBreathWarn:IsShown()')); assert not ev('CBASOnyBreathWarn:IsShown()')

# 5) gesperrte Zauber-ID + Emote -> Warnung ohne Richtung
# (S() verwirft gesperrte Werte -> beim Handler kommt nil an)
fire("UNIT_SPELLCAST_START","boss1","guid",None)
print("gesperrte ID allein:", ev(O+'.active'))
assert ev(O+'.active') is None
fire("CHAT_MSG_RAID_BOSS_EMOTE","%s takes in a deep breath...")
print("Emote:", ev('CBASOnyBreathWarn.t1:GetText()'), "|", ev('CBASOnyBreathWarn.t2:GetText()'))
assert "Richtung unbekannt" in ev('CBASOnyBreathWarn.t2:GetText()')
# Zauber-ID kommt doch noch lesbar -> Richtung wird nachgetragen
fire("UNIT_SPELLCAST_START","boss1","guid",18609)
print("Nachgetragen:", ev('CBASOnyBreathWarn.t1:GetText()')); assert "Westen → Osten" in ev('CBASOnyBreathWarn.t1:GetText()')
run(O+'.Hide()')

# 6) keine eigene Position -> Raum-Radar neben der Minimap
lua.execute('POS = nil')
fire("UNIT_SPELLCAST_START","boss1","guid",18617)
print("ohne Position: Minimap", ev('CBASOnyBreathMap:IsShown()'), "| Radar", ev('CBASOnyBreathRadar:IsShown()'), "|", ev('CBASOnyBreathWarn.t2:GetText()'))
assert ev('CBASOnyBreathRadar:IsShown()') and not ev('CBASOnyBreathMap:IsShown()')
rb=ev('CBASOnyBreathRadar.band'); s=rb.pts.s; e=rb.pts.e
print("Radar NO->SW:", (round(s[1]),round(s[2])), "->", (round(e[1]),round(e[2]))); assert s[1]>0 and s[2]>0 and e[1]<0 and e[2]<0
run(O+'.Hide()')

# 7) unbekannter langer Boss-Zauber wird gemerkt
lua.execute('UnitCastingInfo = function() return "Atem", "", 0, 1000, 9000, false, "", false, 99999 end')
fire("UNIT_SPELLCAST_START","boss1","guid",99999)
print("unbekannt gemerkt:", ev('CBAS.db.raid.ony.unknown[1].name'), "| Warnung:", ev(O+'.active ~= nil'))
assert ev('CBAS.db.raid.ony.unknown[1].id')==99999 and ev(O+'.active ~= nil')
run(O+'.Hide()')
lua.execute('UnitCastingInfo = function() return "Flammenatem", "", 0, 1000, 5000, false, "", false, 18435 end')
fire("UNIT_SPELLCAST_START","boss1","guid",18435)
print("Flammenatem -> keine Warnung:", ev(O+'.active')); assert ev(O+'.active') is None
lua.execute('UnitCastingInfo = nil')

# 8) Befehle + Test ausserhalb (Raum um mich gelegt)
lua.execute('INST = 1; POS = { 1600, -4400 }')
fire("ZONE_CHANGED_NEW_AREA")
print("Orgrimmar lauscht:", ev(O+'.listening')); assert not ev(O+'.listening')
fire("UNIT_SPELLCAST_START","boss1","guid",17086)   # nicht registriert -> wuerde im Spiel gar nicht kommen; Handler prueft nicht
run(O+'.Hide()')
print(run('SlashCmdList["CBAS"]("raid ony test sw")'))
print("Test SW:", ev('CBASOnyBreathWarn.t1:GetText()'), "| Minimap:", ev('CBASOnyBreathMap:IsShown()'))
assert "Südwesten → Nordosten" in ev('CBASOnyBreathWarn.t1:GetText()') and ev('CBASOnyBreathMap:IsShown()')
b=ev('CBASOnyBreathMap.band'); print("Strich im Test:", b.pts.s[1], b.pts.s[2], "->", b.pts.e[1], b.pts.e[2])
assert abs(b.pts.s[1])<70 and abs(b.pts.e[1])<70
print(run('SlashCmdList["CBAS"]("raid ony aus")'), ev('CBAS.db.raid.set.onyBreath')); assert ev('CBAS.db.raid.set.onyBreath')==False
run(O+'.Hide()'); lua.execute('INST = 249'); fire("ZONE_CHANGED_NEW_AREA"); lua.execute('POS = {-23.6,-215.4}')
fire("UNIT_SPELLCAST_START","boss1","guid",17086); print("aus -> keine Anzeige:", ev(O+'.active')); assert ev(O+'.active') is None
print(run('SlashCmdList["CBAS"]("raid ony an")'))
print(run('SlashCmdList["CBAS"]("raid ony")'))
# 2.75.0: keine Cockpit-Karte mehr, sondern Raid › Encounter
print("Cockpit-Karte weg:", ev('(function() for _,f in ipairs(CBAS.FEATURES or {}) do if f.id=="onyBreath" then return false end end return true end)()'))
assert ev('(function() for _,f in ipairs(CBAS.FEATURES or {}) do if f.id=="onyBreath" then return false end end return true end)()')
print("Encounter:", ev('CBAS.Raid.EncRaids()[1].name'), "/", ev('CBAS.Raid.EncRaids()[1].list[1].boss'))
assert ev('CBAS.Raid.EncRaids()[1].list[1].boss')=="Onyxia"
lua.execute('''
ENCP=CreateFrame("Frame") ENCP:SetSize(900,560) ENCP:Show()
CBAS.Raid.EncUI:Create(ENCP)
''')
box=ev('CBAS.Raid.EncUI.boxes[CBAS.Raid.ENC[1]]')
print("Reiter: Raid-Knopf", ev('CBAS.Raid.EncUI.raidBtns[1]:GetText()'), "| Schalter", ev('#CBAS.Raid.EncUI.boxes[CBAS.Raid.ENC[1]].toggles'), "| Status:", ev('CBAS.Raid.EncUI.boxes[CBAS.Raid.ENC[1]].status:GetText()')[:80])
assert ev('#CBAS.Raid.EncUI.boxes[CBAS.Raid.ENC[1]].toggles')==2
lua.execute('local cb=CBAS.Raid.EncUI.boxes[CBAS.Raid.ENC[1]].toggles[1] cb:SetChecked(false) cb:GetScript("OnClick")(cb)')
print("Schalter aus -> onyBreath:", ev('CBAS.db.raid.set.onyBreath'))
lua.execute('CBAS.db.raid.set.onyBreath=true')
print("/crap raid encounter:", run('SlashCmdList["CBAS"]("raid encounter")'))
print("Version:", ev('CBAS.VERSION')); assert ev('CBAS.VERSION').startswith("2.")
print("Lua-Falle im Code: keine")

# 2.71.1: Fläschchen ohne "Fläschchen" im Buff-Namen, Arkane Brillanz kein Elixier, alle Elixiere sichtbar
C='CBAS.Raid.Classify'
for name,sid,want in [("Destillierte Weisheit",17627,"flask"),("Höchste Macht",None,"flask"),("Oberste Macht",None,"flask"),("Fläschchen der obersten Macht",None,"flask"),("Chromatischer Widerstand",17629,"flask"),
    ("Fläschchen der natürlichen Aggression",None,"flask"),("Fläschchen der Titanen",17626,"flask"),
    ("Arkane Brillanz",23028,None),("Arkane Intelligenz",10157,None),("Großes Arkanelixier",17539,"elixir"),
    ("Greater Armor",11348,"elixir"),("Große Rüstung",None,"elixir"),("Elixier des Wals",None,"elixir"),("Satt",None,"food")]:
    got=lua.eval('function(n,i) return CBAS.Raid.Classify(n,i) end')(name,sid)
    print(f"  {name}: {got}"); assert got==want, (name,got,want)
print("Kurz:", [ev('CBAS.Raid.Short("%s")'%n) for n in ["Großes Arkanelixier","Elixier des Mungos","Großes Magierblutelixier","Fläschchen der natürlichen Aggression","Elixier der Phalanx","Destillierte Weisheit"]])
assert ev('CBAS.Raid.Short("Großes Arkanelixier")')=="Gr. Arkan" and ev('CBAS.Raid.Short("Elixier des Mungos")')=="Mungo"
# Ansicht: sechs Elixiere -> Anzahl + Kurznamen, Tooltip-Flaeche
lua.execute('''
local d = CBAS.Raid.db()
d.raids[#d.raids + 1] = { t = time(), zone = "Onyxias Hort", sess = {}, loot = {}, checks = 1, cons = {
  ["snezu indica"] = { name="Snezu Indica", class="MAGE", n=1, flask=0, elixir=1, food=1, world=0,
  last = { t=time(), flask={}, elixir={"Arkane Brillanz","Feuermacht","Elixier der Phalanx","Elixier des Wals","Großes Arkanelixier","Großes Magierblutelixier","Schattenmacht"}, food={"Satt"}, world={}, other={} } } } }
''')
print(run('CBAS.Suite:Select("raidcons")'))
cell=ev('(function() local p=CBAS.Suite.panels.raidcons for _,f in ipairs(FRAMES) do end return nil end)()')
el=ev('(function() for k,v in pairs(CBAS.Raid) do end local t={} return t end)()')
# Zellen ueber die Zeilen-Objekte der Ansicht
txt=lua.eval('''function()
  for _, f in ipairs(FRAMES) do
    local rows = rawget(f, "rows")
    if type(rows) == "table" and rows[1] and rows[1][3] then return rows[1][3]:GetText(), rows[1].hit and rows[1].hit.cons and rows[1].hit.cons.name end
  end
end''')()
print("Elixier-Zelle:", txt)
assert txt[0].count(",")==5 and "6:" in txt[0] and "Gr. Arkan" in txt[0] and txt[1]=="Snezu Indica"
lua.eval('''function()
  for _, f in ipairs(FRAMES) do
    local rows = rawget(f, "rows")
    if type(rows) == "table" and rows[1] and rows[1].hit then rows[1].hit._scripts.OnEnter(rows[1].hit) return end
  end
end''')()
print("Tooltip ok")
print("Lua-Falle Ansicht: keine")
print("alter Eintrag 'Arkane Brillanz' ausgefiltert:", "Brillanz" not in txt[0]); assert "Brillanz" not in txt[0]

# 2.71.4: Namen aus dem Spiel (C_Spell.GetSpellName), unbekannte Buffs gemerkt
lua.execute('''
C_Spell = C_Spell or {}
local N = { [17626]="Fläschchen der Titanen", [17627]="Destillierte Weisheit", [17628]="Oberste Macht", [17629]="Chromatischer Widerstand",
  [17624]="Versteinerung", [11328]="Beweglichkeit", [11349]="Rüstung", [24361]="Regeneration", [11390]="Arkanes Elixier",
  [16323]="Juju-Macht", [24382]="Geist von Zanza" }
C_Spell.GetSpellName = function(id) return N[id] end
CBAS.Raid.byName = nil CBAS.Raid.namesTried = nil CBAS.Raid.classCache = {}
''')
for name,want in [("Oberste Macht","flask"),("Beweglichkeit","elixir"),("Rüstung","elixir"),("Regeneration","elixir"),
                  ("Arkanes Elixier","elixir"),("Juju-Macht","other"),("Geist von Zanza","other"),("Arkane Brillanz",None),("Machtwort: Seelenstärke",None)]:
    got=lua.eval('function(n) return CBAS.Raid.Classify(n) end')(name); print("  Spielname", name, "->", got); assert got==want,(name,got)
lua.execute('''
C_UnitAuras = { GetAuraDataByIndex = function(u, i) local L = { {name="Arkane Brillanz", spellId=23028}, {name="Oberste Macht"}, {name="Satt"} } return L[i] end }
''')
r=ev('CBAS.Raid.ScanUnit("player")')
print("Scan:", list(r.flask.values()), "| unbekannt:", dict(ev('CBAS.db.raid.unknownBuffs')))
assert list(r.flask.values())==["Oberste Macht"] and ev('CBAS.db.raid.unknownBuffs["Arkane Brillanz"]')==1
print(run('SlashCmdList["CBAS"]("raid buffs")'))

# 2.71.5: Tempo – Zwischenspeicher + gebremstes Neuzeichnen
import time
lua.execute('CBAS.Raid.classCache = {}')
names=["Arkane Brillanz","Machtwort: Seelenstärke","Segen der Könige","Oberste Macht","Elixier des Mungos","Satt","Mal der Wildnis","Göttlicher Willen"]*5
f=lua.eval('function(t) for r=1,200 do for i=1,#t do CBAS.Raid.Classify(t[i]) end end end')
t0=time.time(); f(lua.table_from(names)); dt=time.time()-t0
print(f"8000 Buffs einordnen: {dt*1000:.1f} ms"); assert dt < 0.5
lua.execute('CALLS=0 local o=CBAS.Raid.Refresh CBAS.Raid.UIcount=0')
n=lua.eval('''function()
  local c=0 local V=CBAS.Suite.panels.raidcons
  local orig=CBAS.Raid.ConsRows CBAS.Raid.ConsRows=function(...) c=c+1 return orig(...) end
  T=500 for i=1,50 do CBAS.Raid.Refresh() end
  CBAS.Raid.ConsRows=orig return c end''')()
print("50 Nachrichten hintereinander -> neu gezeichnet:", n, "mal"); assert n <= 1

# 2.75.3: scheitert das runde Ony-Symbol (z. B. Maske), bleibt der Strich - und der Fehler wird gespeichert
lua.execute('''
CBAS.Raid.Ony.Hide()
if CBASOnyBreathMap then CBASOnyBreathMap:Hide() end
CBAS.Raid.Ony.mf=nil
local cf=CreateFrame
CreateFrame=function(t,n,p,...) local f=cf(t,n,p,...) f.CreateMaskTexture=function() error("Maske kaputt") end return f end
POS={ -23.6, -215.4 }
CBAS.Raid.Ony.Start("N","Test2")
CreateFrame=cf
''')
print("Strich trotz kaputtem Symbol:", ev('CBAS.Raid.Ony.mf:IsShown()'), ev('CBAS.Raid.Ony.mf.core._shown'), "| gespeichert:", ev('CBAS.db.raid.ony.diag.errs[1].m').replace("ehler",""))
assert ev('CBAS.Raid.Ony.mf:IsShown()') and "Maske kaputt" in ev('CBAS.db.raid.ony.diag.errs[1].m') and ev('CBAS.Raid.Ony.mf.ony~=nil')

print("Minimap-Overlay Ebene:", ev('CBAS.Raid.Ony.mf:GetFrameLevel()'))
assert ev('CBAS.Raid.Ony.mf:GetFrameLevel()')>=50

# 2.75.5: gesperrtes Emote nur im Onyxia-Kampf = Deep Breath ohne Richtung (wie DBM auf Forever)
lua.execute('CBAS.Raid.Ony.Hide() CBAS.Raid.Ony.fight=nil InCombatLockdown=function() return false end')
run(O+'.SecretEmote()'); print("gesperrtes Emote ausserhalb des Kampfs:", ev(O+'.active~=nil')); assert not ev(O+'.active~=nil')
fire("ENCOUNTER_START", 1084, "Onyxia", 9, 40)
print("Kampf erkannt:", ev(O+'.fight'))
run(O+'.SecretEmote()'); print("im Kampf ->", ev('CBASOnyBreathWarn.t1:GetText()'), "|", ev('CBASOnyBreathWarn.t2:GetText()'))
assert ev(O+'.active~=nil') and "Richtung unbekannt" in ev('CBASOnyBreathWarn.t2:GetText()')
fire("ENCOUNTER_END", 1084, "Onyxia", 9, 40, 1); assert not ev(O+'.fight')
print("Status:", [l for l in ev('table.concat(%s.Status(),"\\n")'%O).split("\n") if "Kämpfe" in l])
