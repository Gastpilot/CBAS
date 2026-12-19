# 2.84.0: Gildies in Gruppensuche & Gruppe (Cockpit › Features › Gilde)
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('UIParent._w=1920 UIParent._h=1080')
GG='CBAS.GuildGroups'
def flush():
    for _ in range(5):
        T=list(lua.globals().TIMERS.values()); lua.globals().TIMERS=lua.table()
        for f in T: f()
lua.execute('''
IsInGuild=function() return true end
GetGuildInfo=function() return "Nachtwache" end
ROSTER={
 {"Anna-Treoninka","Offizier",1,60,"Krieger","Orgrimmar","","",true,0,"WARRIOR"},
 {"Bob-Treoninka","Mitglied",3,58,"Magier","","","",true,0,"MAGE"},
 {"Cleo-Treoninka","Mitglied",3,60,"Krieger","Tanaris","","",true,0,"WARRIOR"},
 {"Dora-Treoninka","Mitglied",3,60,"Priester","","","",false,0,"PRIEST"},
}
GetNumGuildMembers=function() return #ROSTER end
GetGuildRosterInfo=function(i) local r=ROSTER[i] return r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8],r[9],r[10],r[11],0,0,false end
PRINTS={}
local op=CBAS.Print
CBAS.Print=function(...) local t={} for _,v in ipairs({...}) do t[#t+1]=tostring(v) end PRINTS[#PRINTS+1]=table.concat(t," ") end
''')
K=lambda n: ev(GG+'.Key("%s")'%n)
assert ev(GG+'.On()')==True, "Standard an"
run(GG+'.ScanRoster()')
print("Online-Gildies:", ev('(function() local t={} for k in pairs(%s.guild) do t[#t+1]=k end table.sort(t) return table.concat(t,",") end)()'%GG))
assert ev(GG+'.guild[%r]'%K("Dora-Treoninka")) is None   # offline
# --- Quelle CBAS: Bob ist in Gruppe, dann eingetragen
print("Parse:", ev(GG+'.Parse("S1:1:3:0:Die Todesminen") ~= nil'), ev(GG+'.Parse("kaputt")'))
assert ev(GG+'.Parse("kaputt")') is None
run(GG+'.OnAddonMsg("S1:0:3:0:Die Todesminen","GUILD","Bob-Treoninka")')
b=K("Bob-Treoninka")
print("Bob:", ev(GG+'.Text(%s.Get(%r), true)'%(GG,b)))
assert ev(GG+'.Get(%r).n'%b)==3 and not ev(GG+'.Get(%r).lfg'%b)
assert ev('#PRINTS')==0   # Gruppe allein meldet nichts im Chat
run(GG+'.OnAddonMsg("S1:1:3:0:Scholomance","GUILD","Bob-Treoninka")')
print("Chat:", ev('PRINTS[#PRINTS]'))
assert "sucht eine Gruppe" in ev('PRINTS[#PRINTS]') and "Scholomance" in ev('PRINTS[#PRINTS]')
run(GG+'.OnAddonMsg("S1:1:3:0:Scholomance","GUILD","Bob-Treoninka")')
assert ev('#PRINTS')==1   # kein zweites Mal
# Fluestern zaehlt nicht, eigener Name zaehlt nicht
run(GG+'.OnAddonMsg("S1:1:1:0:x","WHISPER","Cleo-Treoninka")')
run(GG+'.OnAddonMsg("S1:1:1:0:x","GUILD","Anna-Treoninka")')
assert ev(GG+'.Get(%r)'%K("Cleo-Treoninka")) is None and ev(GG+'.Get(%r)'%K("Anna-Treoninka")) is None
# --- Quelle Gruppensuche: Cleo steht als Mitglied in einem Ergebnis
lua.execute('''
C_LFGList={
 GetSearchResults=function() return 2,{11,12} end,
 GetSearchResultInfo=function(id) if id==11 then return {leaderName="Fremd-Treoninka",numMembers=2,activityIDs={7}} end return {leaderName="Zed-Treoninka",numMembers=1,activityIDs={8}} end,
 GetSearchResultPlayerInfo=function(id,i) if id==11 then return ({ {name="Fremd-Treoninka"},{name="Cleo-Treoninka"} })[i] end return {name="Zed-Treoninka"} end,
 GetActivityInfoTable=function(id) return {fullName= id==7 and "Stratholme" or "Brunnen"} end,
}
''')
print("Treffer in der Suche:", ev(GG+'.ScanResults()'))
c=K("Cleo-Treoninka")
print("Cleo:", ev(GG+'.Text(%s.Get(%r), true)'%(GG,c)), "|", ev('PRINTS[#PRINTS]'))
assert ev(GG+'.Get(%r).src'%c)=="lfg" and ev(GG+'.Get(%r).what'%c)=="Stratholme" and ev(GG+'.Get(%r).n'%c)==2
# Ergebnis abgemeldet -> weg
lua.execute('C_LFGList.GetSearchResultInfo=function(id) return {isDelisted=true} end')
run(GG+'.OnResultUpdated(11)')
assert ev(GG+'.Get(%r)'%c) is None
# --- Verfall
lua.execute('%s.data[%r].cbas.t=time()-%s.EXPIRE.cbas-5'%(GG,b,GG))
assert ev(GG+'.Get(%r)'%b) is None
# --- Cockpit-Hinweis
assert ev(GG+'.CockpitRow()') is None
run(GG+'.OnAddonMsg("S1:1:1:0:Scholomance","GUILD","Bob-Treoninka")')
run(GG+'.OnAddonMsg("S1:0:5:0:Stratholme","GUILD","Cleo-Treoninka")')
print("Cockpit:", ev(GG+'.CockpitRow().title'), "|", ev(GG+'.CockpitRow().detail'))
assert "sucht eine Gruppe" in ev(GG+'.CockpitRow().title') and "Cleo" in ev(GG+'.CockpitRow().detail')
assert ev('(function() for _,r in ipairs(CBAS.Cockpit.Collect()) do if r.cat=="Gilde" then return true end end end)()')
# Klick auf die Zeile oeffnet LFGForever (Blizzards Fenster nie)
lua.execute('OPENED=0 LFGForever_ToggleWindow=function() OPENED=OPENED+1 end')
run('CBAS.GuildGroups.CockpitRow().fn()')
assert ev('OPENED')==1
# --- Seitenfenster an der Gruppensuche
assert ev('CBASGuildLFGPanel') is None or not ev('CBASGuildLFGPanel:IsShown()')
lua.execute('LFGParentFrame=CreateFrame("Frame") LFGParentFrame:Show()')
run(GG+'.P.Check()'); flush()
print("Panel an Blizzard (I):", ev('CBASGuildLFGPanel:IsShown()'), ev(GG+'.P.host==LFGParentFrame'), "|", ev('CBASGuildLFGPanel.count:GetText()'))
assert ev('CBASGuildLFGPanel:IsShown()') and ev(GG+'.P.host==LFGParentFrame')
print("Zeilen:", ev('CBASGuildLFGPanel.rows[1].name:GetText()'), "/", ev('CBASGuildLFGPanel.rows[1].info:GetText()'), "|", ev('CBASGuildLFGPanel.rows[2].name:GetText()'), "/", ev('CBASGuildLFGPanel.rows[2].info:GetText()'))
assert "Bob" in ev('CBASGuildLFGPanel.rows[1].name:GetText()') and "sucht" in ev('CBASGuildLFGPanel.rows[1].info:GetText()')
assert "Cleo" in ev('CBASGuildLFGPanel.rows[2].name:GetText()') and "5/5" in ev('CBASGuildLFGPanel.rows[2].info:GetText()')
lua.execute('TOLD=nil ChatFrameUtil={SendTell=function(n) TOLD=n end}')
run('CBASGuildLFGPanel.rows[1]:GetScript("OnClick")(CBASGuildLFGPanel.rows[1],"LeftButton")')
assert ev('TOLD') and "Bob" in ev('TOLD')
# LFGForever geht vor
lua.execute('LFGForeverFrame=CreateFrame("Frame") LFGForeverFrame:Show()')
run(GG+'.P.Check()'); assert ev(GG+'.P.host==LFGForeverFrame')
lua.execute('LFGForeverFrame:Hide() LFGParentFrame:Hide()')
run(GG+'.P.Check()'); assert not ev('CBASGuildLFGPanel:IsShown()')
# --- Wer offline geht, verschwindet
lua.execute('ROSTER[3][9]=false')
run(GG+'.ScanRoster()')
assert ev(GG+'.Get(%r)'%c) is None
# --- Quellen OHNE CBAS bei den Gildies
lua.execute('ROSTER[3][9]=true ROSTER[3][6]="Schwarzfelstiefen" ROSTER[2][6]="Orgrimmar"')
run(GG+'.ScanRoster()')
print("Zone:", ev(GG+'.Text(%s.Get(%r), true)'%(GG,c)), "| Quelle:", ev(GG+'.Sources(%s.Get(%r))'%(GG,c)))
assert ev(GG+'.Get(%r).inst'%c) and "Schwarzfelstiefen" in ev(GG+'.Get(%r).what'%c)
lua.execute('ROSTER[3][6]="Tanaris"'); run(GG+'.ScanRoster()')
assert ev(GG+'.Get(%r)'%c) is None
# selbst gelernte (Forever-eigene) Instanz
lua.execute('IsInInstance=function() return true,"party" end GetInstanceInfo=function() return "Lorenhall" end')
run(GG+'.LearnInstance()')
lua.execute('ROSTER[3][6]="Lorenhall" IsInInstance=function() return false end'); run(GG+'.ScanRoster()')
assert ev(GG+'.Get(%r).what'%c)=="Lorenhall"
lua.execute('ROSTER[3][6]="Tanaris"'); run(GG+'.ScanRoster()')
# Chat
cl=lua.eval(GG+'.ChatLFG')
for t,want in [("LFM Strat UD brauchen noch heal",True),("suche Schneider für Robe",False),("noch 1 DD für BRD, dann go",True),
               ("<Nachtwache> sucht noch Mitglieder, Gilde für Raids",False),("WTS [Schwarzer Lotus]",False),("LFG dm nord",True),("hi wie gehts",False)]:
    got=cl(t); print("Chat", repr(t), "->", got); assert (got is not None)==want, t
run(GG+'.OnChat("LFM Strat brauchen heal","Cleo-Treoninka","CHAT_MSG_CHANNEL")')
print("Chat-Treffer:", ev(GG+'.Text(%s.Get(%r), true)'%(GG,c)), "|", ev('PRINTS[#PRINTS]'))
assert ev(GG+'.Get(%r).lfg'%c) and "Stratholme" in ev(GG+'.Get(%r).what'%c)
run(GG+'.OnChat("LFM Strat brauchen heal","Fremd-Treoninka","CHAT_MSG_CHANNEL")')
assert ev(GG+'.Get(%r)'%K("Fremd-Treoninka")) is None     # kein Gildie
# Gruppe bildet sich: LFM mit Rolle, du passt (Priester = Heal)
assert ev(GG+'.Phase(%s.Get(%r))'%(GG,c))=="form" and ev(GG+'.Get(%r).need.heal'%c)
lua.execute('UnitClass=function() return "Priester","PRIEST" end GetLFGRoles=nil SOUNDS=0 PlaySound=function() SOUNDS=SOUNDS+1 end')
print("passt:", ev(GG+'.Fits(%s.Get(%r))'%(GG,c)), "| Text:", ev(GG+'.Text(%s.Get(%r), true)'%(GG,c)))
assert ev(GG+'.Fits(%s.Get(%r))'%(GG,c))=="Heal"
print("Anfrage:", ev(GG+'.AskText(%s.Get(%r))'%(GG,c)))
assert "als Heal" in ev(GG+'.AskText(%s.Get(%r))'%(GG,c)) and "Stratholme" in ev(GG+'.AskText(%s.Get(%r))'%(GG,c))
run(GG+'.Clear(%r)'%c)
# neue Meldung mit Ton (andere Person: Bob)
run(GG+'.Clear(%r)'%b)
run(GG+'.OnChat("LFM BRD noch 1 Heal und 1 DD","Bob-Treoninka","CHAT_MSG_CHANNEL")')
print("Meldung:", ev('PRINTS[#PRINTS]'), "| Ton:", ev('SOUNDS'))
assert "bildet eine Gruppe" in ev('PRINTS[#PRINTS]') and "du passt als Heal" in ev('PRINTS[#PRINTS]') and ev('SOUNDS')==1
f,sk,rn=ev(GG+'.List()'); assert list(f.values())==[b]
print("Cockpit:", ev(GG+'.CockpitRow().title'), ev(GG+'.CockpitRow().prio'))
assert "du passt als Heal" in ev(GG+'.CockpitRow().title') and ev(GG+'.CockpitRow().prio')==140
# LFG allein = sucht (keine Gruppe im Aufbau)
w,k2,nd=lua.eval(GG+'.ChatLFG')("LFG Strat, bin Heal")
print("LFG allein:", w, k2); assert k2=="lfg"
run(GG+'.Clear(%r)'%b)
# DBM
run(GG+'.OnDBM("\t5\tGCB\t1234\t9\t0\tRagnaros\tCleo","GUILD","Cleo-Treoninka")')
print("DBM:", ev(GG+'.Text(%s.Get(%r), true)'%(GG,c)))
assert "Ragnaros" in ev(GG+'.Get(%r).what'%c) and ev(GG+'.Get(%r).inst'%c)
run(GG+'.Clear(%r)'%c)
# eigene Gruppe
lua.execute('IsInGroup=function() return true end IsInRaid=function() return false end GetNumGroupMembers=function() return 3 end UnitFullName=function(u) if u=="party1" then return "Cleo","Treoninka" end if u=="player" then return "Anna","Treoninka" end return nil end')
run(GG+'.ScanParty()')
print("Gruppe:", ev(GG+'.Text(%s.Get(%r), true)'%(GG,c)))
assert ev(GG+'.Get(%r).n'%c)==3
lua.execute('IsInGroup=function() return false end'); run(GG+'.ScanParty()')
assert ev(GG+'.Get(%r)'%c) is None
lua.execute('UnitFullName=function() return "Anna","Treoninka" end')
# --- OpenMap
lua.execute('''
ROSTER[2][9]=true ROSTER[3][9]=true ROSTER[2][6]="Tanaris" ROSTER[3][6]="Tanaris"
CreateVector2D=function(x,y) return {x=x,y=y,GetXY=function(v) return v.x,v.y end} end
C_Map={GetWorldPosFromMapPos=function(m,v) return 1, CreateVector2D(v.x*3000, v.y*2000) end,
       GetMapInfo=function(m) return {name= m==85 and "Orgrimmar" or "Tanaris"} end}
C_EncounterJournal={GetDungeonEntrancesForMap=function(m) if m==71 then return {{name="Zul'Farrak", position=CreateVector2D(0.40,0.20)}} end return {} end}
CLOCK=5000 GetTime=function() return CLOCK end
''')
run(GG+'.ScanRoster()')
run(GG+'.Clear(%r) '%b+GG+'.Clear(%r)'%c)
om=lambda who,txt: run(GG+'.OnOpenMap(%r,"GUILD",%r)'%(txt,who))
om("Bob-Treoninka","L1\t71\t0.5000\t0.5000\tMAGE\t52"); om("Cleo-Treoninka","L1\t71\t0.5050\t0.5050\tWARRIOR\t52")
run(GG+'.ScanMap()')
assert ev(GG+'.Get(%r)'%b) is None          # erst nach 1 Min. zusammen
lua.execute('CLOCK=CLOCK+70')
om("Bob-Treoninka","L1\t71\t0.5010\t0.5000\tMAGE\t52"); om("Cleo-Treoninka","L1\t71\t0.5050\t0.5040\tWARRIOR\t52")
run(GG+'.ScanMap()')
print("OpenMap zusammen:", ev(GG+'.Text(%s.Get(%r), true)'%(GG,b)), "| Quelle:", ev(GG+'.Sources(%s.Get(%r))'%(GG,b)))
assert "vermutlich Gruppe mit Cleo" in ev(GG+'.Get(%r).what'%b) and ev(GG+'.Get(%r).near'%b)
assert "Tanaris (50, 50)" in ev(GG+'.Text(%s.Get(%r), true)'%(GG,b))
_f,_s,grpL=ev(GG+'.List()')
print("Liste Gruppe:", list(grpL.values())); assert b in list(grpL.values())
# auseinander -> weg
om("Cleo-Treoninka","L1\t71\t0.9000\t0.9000\tWARRIOR\t52"); run(GG+'.ScanMap()')
assert ev(GG+'.Get(%r)'%b) is None
# am Instanzeingang
om("Cleo-Treoninka","L1\t71\t0.4005\t0.2005\tWARRIOR\t52"); run(GG+'.ScanMap()')
print("Eingang:", ev(GG+'.Get(%r).what'%c)); assert "Zul'Farrak" in ev(GG+'.Get(%r).what'%c)
# Hauptstadt zaehlt nicht
om("Bob-Treoninka","L1\t85\t0.5\t0.5\tMAGE\t52"); om("Cleo-Treoninka","L1\t85\t0.5\t0.5\tWARRIOR\t52")
lua.execute('CLOCK=CLOCK+70'); run(GG+'.ScanMap()'); lua.execute('CLOCK=CLOCK+70'); run(GG+'.ScanMap()')
assert ev(GG+'.Get(%r)'%b) is None
# L0 = aufgehoert zu teilen
om("Cleo-Treoninka","L0"); assert ev(GG+'.pos[%r]'%c) is None
# veraltet -> weg
lua.execute('CLOCK=CLOCK+200'); run(GG+'.ScanMap()'); assert ev(GG+'.pos[%r]'%b) is None
# --- Eigenen Stand senden
lua.execute('''
CLOCK=1000 GetTime=function() return CLOCK end
C_LFGList.HasActiveEntryInfo=function() return true end
C_LFGList.GetActiveEntryInfo=function() return {activityIDs={8}} end
IsInGroup=function() return false end
''')
n0=ev('#OUTBOX')
print("Senden eingetragen:", run(GG+'.SendStatus()'), ev('OUTBOX[#OUTBOX]'))
assert ev('OUTBOX[#OUTBOX]')=="S1:1:0:0:Brunnen"
lua.execute('CLOCK=CLOCK+30')
run(GG+'.SendStatus()'); assert ev('#OUTBOX')==n0+1     # unveraendert -> still
lua.execute('C_LFGList.HasActiveEntryInfo=function() return false end CLOCK=CLOCK+30')
run(GG+'.SendStatus()')
print("Senden ausgetragen:", ev('OUTBOX[#OUTBOX]'))
assert ev('OUTBOX[#OUTBOX]')=="S1:0:0:0:"
lua.execute('CLOCK=CLOCK+30'); run(GG+'.SendStatus()'); assert ev('#OUTBOX')==n0+2   # nichts los -> still
# Teilen aus -> nichts senden
run(GG+'.SetShare(false)')
lua.execute('C_LFGList.HasActiveEntryInfo=function() return true end CLOCK=CLOCK+30')
run(GG+'.SendStatus()'); assert ev('#OUTBOX')==n0+2
run(GG+'.SetShare(true)')
# --- Features-Karten in der Gruppe "Gilde"
print("Features:", run('SlashCmdList["CBAS"]("features")'))
run('for _,ch in ipairs(CBAS.Features.UI.chips) do if ch.group=="Gilde" then ch:GetScript("OnClick")(ch) end end')
ids=[ev('CBAS.Features.UI.cards[%d].f and CBAS.Features.UI.cards[%d].f.id'%(i,i)) for i in range(1,7)]
print("Gilde-Karten:", ids, "|", ev('CBAS.Features.UI.cards[3].status:GetText()'))
assert ids==["guildPlus","guildShare","guildLFG","guildLFGChat","guildLFGSound","guildLFGShare"]
assert ev('CBAS.Features.GROUPS[1]')=="Gilde"
# ausschalten ueber die Karte
run('local c=CBAS.Features.UI.cards[3] c.toggle:SetChecked(false) c.toggle:GetScript("OnClick")(c.toggle)')
assert ev(GG+'.On()')==False and ev('CBAS.db.settings.guildLFG')==False and ev(GG+'.CockpitRow()') is None
run('local c=CBAS.Features.UI.cards[3] c.toggle:SetChecked(true) c.toggle:GetScript("OnClick")(c.toggle)')
assert ev(GG+'.On()')==True
# --- Slash
print("/crap gildies:", run('SlashCmdList["CBAS"]("gildies")'), ev('PRINTS[#PRINTS]'))
flush()
print("OK")
