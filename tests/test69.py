# 2.66.0: Cockpit › Features + Gildenfenster erweitert (Berufe, Tooltip, CBAS-Gildenliste)
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('UIParent._w=1920 UIParent._h=1080')
GP='CBAS.GuildPlus'
# --- Notizen lesen
cases={
 "Alchi 300 / Kräuter":{"alch":300,"herb":0},
 "VZ300 Schneider 280":{"ench":300,"tail":280},
 "Main: Bergbau+Schmied":{"mine":0,"bs":0},
 "Twink von Inge, lvl 60":None,
 "Kürschner/Leder 225 Erste Hilfe 300":{"skin":0,"lw":225,"aid":300},
 "Engineering 300, Mining 290":{"eng":300,"mine":290},
}
for note,want in cases.items():
    got=ev('(function(n) local r=%s.ParseNote(n) if not r then return nil end local t={} for k,v in pairs(r) do t[#t+1]=k.."="..v end table.sort(t) return table.concat(t,",") end)'%GP)(note)
    exp=None if want is None else ",".join(sorted(f"{k}={v}" for k,v in want.items()))
    print(f"Notiz {note!r}: {got}")
    assert got==exp,(note,got,exp)
# --- Gildenliste (Mock)
lua.execute('''
IsInGuild=function() return true end
GetGuildInfo=function() return "Nachtwache" end
ROSTER={
 {"Anna-Treoninka","Offizier",1,60,"Krieger","Orgrimmar","Alchi 300 / Kräuter","",true,0,"WARRIOR"},
 {"Bob-Treoninka","Mitglied",3,58,"Magier","","Schneider","VZ 250",false,0,"MAGE"},
 {"Cleo-Treoninka","Mitglied",3,60,"Krieger","Tanaris","Twink von Anna","",true,0,"WARRIOR"},
}
GetNumGuildMembers=function() return #ROSTER end
GetGuildRosterInfo=function(i) local r=ROSTER[i] return r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8],r[9],r[10],r[11],0,0,false end
GetGuildRosterLastOnline=function(i) return 0,0,3,5 end
GetProfessions=function() return 1,2 end
GetProfessionInfo=function(i) if i==1 then return "Bergbau","",275 else return "Schmiedekunst","",260 end end
''')
print("Schalter aus -> kein Scan:", ev(GP+'.On()'), run(GP+'.ScanRoster()'), ev('#'+GP+'.roster'))
assert ev('#'+GP+'.roster')==0
print("Feature an:", run(GP+'.SetEnabled(true) '+GP+'.ScanRoster()'), ev(GP+'.On()'), "Mitglieder:", ev('#'+GP+'.roster'))
names=[ev(GP+'.roster[%d].name'%i) for i in (1,2,3)]
print("Namen:", names)
prof=lambda n: ev('(function(n) local t={} for _,x in ipairs(%s.Profs(n)) do t[#t+1]=x.key..":"..x.v..":"..x.s end return table.concat(t,",") end)'%GP)(n)
print("Anna:", prof(names[0]), "| Bob:", prof(names[1]), "| Cleo:", prof(names[2]))
assert prof(names[0]).startswith("alch:300:note") and "ench:250:note" in prof(names[1]) and prof(names[2])==""
print("Eigene Berufe (Anna = ich):", ev(GP+'.MyKey()'), prof(ev(GP+'.MyKey()')))
# Hand schlaegt Notiz; gestrichen bleibt gestrichen
print("/crap beruf Bob kein Schneider:", run('SlashCmdList["CBAS"]("beruf Bob Treoninka kein Schneider")'), prof(names[1]))
assert "tail" not in prof(names[1])
run(GP+'.ScanRoster()')
print("nach neuem Scan:", prof(names[1]))
assert "tail" not in prof(names[1])
print("/crap beruf Cleo Alchemie 150:", run('SlashCmdList["CBAS"]("beruf Cleo Treoninka Alchemie 150")'), prof(names[2]))
assert prof(names[2])=="alch:150:hand"
# Notiz geaendert -> alter Notiz-Beruf weg
lua.execute('ROSTER[1][7]="Kräuter"')
run(GP+'.ScanRoster()')
print("Anna nach Notiz-Änderung:", prof(names[0]))
assert "alch" not in prof(names[0]) and "herb" in prof(names[0])
# CBAS-Austausch
print("Senden:", run(GP+'.Share(true)'), ev('OUTBOX[#OUTBOX]'))
assert ev('OUTBOX[#OUTBOX]').startswith("P1:")
run(GP+'.OnAddonMsg("P1:tail=300,ench=275", "GUILD", "Dora-Treoninka")')
print("Dora per CBAS:", prof(ev(GP+'.Key("Dora-Treoninka")')))
assert prof(ev(GP+'.Key("Dora-Treoninka")'))=="tail:300:cbas,ench:275:cbas"
run(GP+'.OnAddonMsg("P1:tail=300,ench=275", "WHISPER", "Eve-Treoninka")')
assert prof(ev(GP+'.Key("Eve-Treoninka")'))==""
# Berufs-Link im Gildenchat
run(GP+'.OnGuildChat("Kann ich: |cffffd000|Htrade:Player-1:123:197|h[Schneiderei]|h|r", "Bob-Treoninka")')
print("Bob nach Link (Schneiderei von Hand gestrichen -> bleibt weg):", prof(names[1]))
assert "tail" not in prof(names[1])
run(GP+'.OnGuildChat("|cffffd000|Htrade:Player-1:123:333|h[Verzauberkunst]|h|r", "Bob-Treoninka")')
print("Bob nach Link Verzauberkunst:", prof(names[1]))
assert "ench:250:link" in prof(names[1])
# --- Features-Seite
print("Features öffnen:", run('SlashCmdList["CBAS"]("features")'), ev('CBAS.Suite.win.home.current'))
assert ev('CBAS.Suite.win.home.current')=="features"
print("Reiter Cockpit:", ev('(function() local t={} for _,b in ipairs(CBAS.Suite.win.home.tabBtns) do t[#t+1]=b:GetText() end return table.concat(t,", ") end)()'))
print("Zähler:", ev('CBAS.Features.UI.sum:GetText()'), "| Karten sichtbar:", ev('(function() local n=0 for _,c in ipairs(CBAS.Features.UI.cards) do if c:IsShown() then n=n+1 end end return n end)()'))
print("Karte 1:", ev('CBAS.Features.UI.cards[1].name:GetText()'), "|", ev('CBAS.Features.UI.cards[1].status:GetText()'))
assert ev('CBAS.Features.UI.cards[1].f.id')=="guildPlus"
# Filter Chat, Schalter Flaggen aus
print("Filter Chat:", run('for _,ch in ipairs(CBAS.Features.UI.chips) do if ch.group=="Chat" then ch:GetScript("OnClick")(ch) end end'), ev('CBAS.Features.UI.cards[1].name:GetText()'))
print("Flaggen aus:", run('local c=CBAS.Features.UI.cards[1] c.toggle:SetChecked(false) c.toggle:GetScript("OnClick")(c.toggle)'), ev('CBAS.db.settings.chatFlags'))
assert ev('CBAS.db.settings.chatFlags')==False
print("Einstellungen ›:", run('local c=CBAS.Features.UI.cards[1] c.more:GetScript("OnClick")()'), ev('CBAS.db.settings.lastSettingsCat'))
# Gilde-Schalter ueber die Karte aus/an
run('for _,ch in ipairs(CBAS.Features.UI.chips) do if ch.group=="Gilde" then ch:GetScript("OnClick")(ch) end end')
print("Gildenfenster aus (Karte):", run('local c=CBAS.Features.UI.cards[1] c.toggle:SetChecked(false) c.toggle:GetScript("OnClick")(c.toggle)'), ev(GP+'.On()'), ev('CBAS.Features.UI.cards[2].status:GetText()'))
assert not ev(GP+'.On()')
run('local c=CBAS.Features.UI.cards[1] c.toggle:SetChecked(true) c.toggle:GetScript("OnClick")(c.toggle)')
run(GP+'.ScanRoster()')
print("Status:", ev('CBAS.Features.UI.cards[1].status:GetText()'))
# Modul fehlt
lua.execute('CBAS._cf=CBAS.ChatFlags CBAS.ChatFlags=nil')
run('for _,ch in ipairs(CBAS.Features.UI.chips) do if ch.group=="Chat" then ch:GetScript("OnClick")(ch) end end')
print("ohne CBAS_Chat:", ev('CBAS.Features.UI.cards[1].status:GetText()'), ev('CBAS.Features.UI.cards[1].toggle:IsShown()'))
assert not ev('CBAS.Features.UI.cards[1].toggle:IsShown()')
lua.execute('CBAS.ChatFlags=CBAS._cf')
print("Größe 1300x800:", run('CBAS.Features.UI:Layout(1300,800)'), ev('CBAS.Features.UI.cards[1]:GetWidth()'))
print("Scrollen:", run('CBAS.Features.UI.group=nil CBAS.Features.UI:Layout(860,400) CBAS.Features.UI:Scroll(-1)'), ev('CBAS.Features.UI.scroll'), ev('CBAS.Features.UI.moreHint:GetText()'))
# --- Blizzard-Gildenfenster (Mock)
lua.execute('''
Enum=Enum or {} Enum.ClubType={BattleNet=0,Character=1,Guild=2}
local function newEntry(mi)
  local e=CreateFrame("Button")
  e.expanded=true e.mi=mi
  e.GetMemberInfo=function(s) return s.mi end
  e.GetMemberList=function() return { GetSelectedClubInfo=function() return {clubType=2, clubId=1} end } end
  e.RefreshExpandedColumns=CommunitiesMemberListEntryMixin.RefreshExpandedColumns
  e.OnEnter=CommunitiesMemberListEntryMixin.OnEnter
  return e
end
hooksecurefunc=function(t,k,f) local o=t[k] t[k]=function(...) o(...) return f(...) end end
CommunitiesMemberListEntryMixin={ RefreshExpandedColumns=function() end, OnEnter=function() end }
CommunitiesFrame=CreateFrame("Frame","CommunitiesFrame") CommunitiesFrame._h=600 CommunitiesFrame._w=814
for _,k in ipairs({"ChatTab","RosterTab","GuildInfoTab"}) do local t=CreateFrame("CheckButton") t:Show() CommunitiesFrame[k]=t end
CommunitiesFrame.GetSelectedClubId=function() return 1 end
CommunitiesFrame.UpdateCommunitiesTabs=function() end
CommunitiesFrame.SetDisplayMode=function() end
C_Club={GetClubInfo=function() return {clubType=2} end}
CommunitiesFrame.MemberList={ScrollBox={ForEachFrame=function(s,fn) for _,e in ipairs(ENTRIES or {}) do fn(e) end end}}
ENTRIES={}
CBAS.GuildPlus.hooked=nil
CBAS.GuildPlus.HookBlizzard()
NEWE=newEntry({name="Anna-Treoninka", level=60, guildRank="Offizier"})
''')
print("Zeile erzeugen + Spalten:", run('NEWE:RefreshExpandedColumns()'))
nicons=ev('(function() local n=0 for _,r in ipairs(NEWE._regions or {}) do if r._shown and r._tex then n=n+1 end end return n end)()')
print("Berufs-Symbole in der Zeile:", nicons, ev('(function() local t={} for _,r in ipairs(NEWE._regions or {}) do if r._shown and r._tex then t[#t+1]=r._tex end end return table.concat(t,",") end)()'))
assert nicons>=1
lua.execute('TIPL={} GameTooltip.AddLine=function(s,t) table.insert(TIPL,tostring(t)) end GameTooltip.AddDoubleLine=function(s,a,b) table.insert(TIPL,tostring(a).." | "..tostring(b)) end GameTooltip.GetOwner=function() return nil end')
print("Tooltip:", run('NEWE:OnEnter()'), ev('table.concat(TIPL," / ")'))
assert "Kräuterkunde" in ev('table.concat(TIPL," / ")')
# --- 2.72.0: Reiter "CBAS" im Gildenfenster statt eigenem Fenster
print("Reiter da:", ev('CBAS.GuildPlus.tab~=nil'), "| alter Knopf weg:", ev('CBAS.GuildPlus.btn==nil'))
assert ev('CBAS.GuildPlus.tab~=nil') and ev('CBAS.GuildPlus.btn==nil') and ev('CBASGuildPlusFrame==nil')
run('CBAS.GuildPlus.PlaceTab()'); print("Reiter sichtbar (Gilde gewählt):", ev('CBAS.GuildPlus.tab:IsShown()')); assert ev('CBAS.GuildPlus.tab:IsShown()')
run('CBAS.GuildPlus.tab:GetScript("OnClick")(CBAS.GuildPlus.tab)')
print("Liste im Gildenfenster:", ev('CBASGuildPlusPanel:IsShown()'), "| Eltern = Gildenfenster:", ev('CBASGuildPlusPanel:GetParent()==CommunitiesFrame'), "| Reiter gewählt:", ev('CBAS.GuildPlus.tab:GetChecked()'))
assert ev('CBASGuildPlusPanel:IsShown()') and ev('CBAS.GuildPlus.tab:GetChecked()')
lua.execute('CBASGuildPlusPanel:SetSize(640,420) CBAS.GuildPlus.List.Layout()')
L='CBAS.GuildPlus.List'
cols=lambda: ev('(function() local t={} for _,c in ipairs(%s.cols) do t[#t+1]=c.key end return table.concat(t,",") end)()'%L)
cells=lambda i: ev('(function() local r=%s.rows[%d] local t={} for _,c in ipairs(%s.cols) do t[#t+1]=r.cells[c.key]:GetText() end return table.concat(t," | ") end)()'%(L,i,L))
print("Spalten (640 breit):", cols())
assert "spec" in cols() and "note" in cols() and "ilvl" in cols()
print("Zeile 1:", cells(1)); print("Zeile 2:", cells(2)); print("Zeile 3:", cells(3))
print("Kopf:", ev(L+'.title:GetText()')); print("Fuß:", ev(L+'.foot:GetText()'))
print("Filter Alchemie:", run(L+'.prof="alch" '+L+'.Refresh()'), ev(L+'.title:GetText()'), "|", cells(1))
assert "Cleo" in cells(1)
print("Suche 'schmied':", run(L+'.prof=nil '+L+'.query="schmied" '+L+'.Refresh()'), ev(L+'.title:GetText()'), "|", cells(1))
print("Nur online + Sort Beruf 1:", run(L+'.query=nil '+L+'.onlineOnly=true '+L+'.sort="p1" '+L+'.Refresh()'), ev(L+'.title:GetText()'))
lua.execute(L+'.onlineOnly=false '+L+'.sort="online" '+L+'.Refresh()')
print("Rechtsklick ohne MenuUtil:", run(L+'.rows[1]:GetScript("OnClick")(%s.rows[1],"RightButton")'%L))
lua.execute('CBASGuildPlusPanel:SetSize(480,420) CBAS.GuildPlus.List.Layout()')
print("schmal (480): Spalten", cols()); assert "rank" not in cols()
lua.execute('CBASGuildPlusPanel:SetSize(900,420) CBAS.GuildPlus.List.Layout()')
print("breit (900): Spalten", cols()); assert "rank" in cols()
# Blizzard-Reiter geklickt -> CBAS-Liste weg
run('CommunitiesFrame.RosterTab:GetScript("OnClick")(CommunitiesFrame.RosterTab)')
print("Blizzard-Reiter geklickt -> weg:", not ev('CBASGuildPlusPanel:IsShown()'), "| gemerkt:", ev('CBAS.db.settings.guildPlusTab'))
assert not ev('CBASGuildPlusPanel:IsShown()') and ev('CBAS.db.settings.guildPlusTab') is None
run('SlashCmdList["CBAS"]("gildenfenster")'); lua.execute('for _,f in ipairs(TIMERS or {}) do pcall(f) end')
run('CBAS.GuildPlus.List.Show()')
run(GP+'.OnGuildFrame(false)'); print("Fenster zu -> Liste zu, Reiter bleibt gemerkt:", not ev('CBASGuildPlusPanel:IsShown()'), ev('CBAS.db.settings.guildPlusTab'))
assert ev('CBAS.db.settings.guildPlusTab')
# Spec + iLvl aus der Notiz
spec=lambda n: ev('(function(n) local a,b=CBAS.GuildPlus.ParseSpec(n) return tostring(a).." / "..tostring(b) end)')(n)
for note,exp in (("Furor/Schutz","Furor / Schutz"),("MS Heal OS Shadow","Heiler / Schatten"),("Tank | DD","Tank / DD"),("main: holy, off: ret","Heilig / Vergelter"),
                 ("OS Prot MS Fury","Furor / Schutz"),("Twink von Bill","nil / nil"),("Alchi 300 / Kräuter","nil / nil")):
    print("Spec", repr(note), "->", spec(note)); assert spec(note)==exp,(note,spec(note))
il=lambda n: ev('CBAS.GuildPlus.NoteIlvl(...)',) if False else ev('(function(n) return CBAS.GuildPlus.NoteIlvl(n) end)')(n)
for note,exp in (("ilvl 62",62),("Fury iL:58",58),("Bill 60",None),("Itemlevel 61",61)):
    print("iLvl", repr(note), "->", il(note)); assert il(note)==exp,(note,il(note))
print("Aufräumen:", run('CBAS.db.gplus.g.Nachtwache["Alt"]={p={alch={v=1,s="note"}},t=1} '+GP+'.Cleanup()'), ev('CBAS.db.gplus.g.Nachtwache["Alt"]'))
print("Version:", ev('CBAS.VERSION'))
# --- 2.67.1: Cockpit-Hinweise ohne Layer/GScout/PvP, dafuer Weekly-Reset
cats=lambda: ev('(function() local t={} for _,r in ipairs(CBAS.Cockpit.Collect()) do t[#t+1]=r.cat end return table.concat(t,",") end)()')
print("Hinweise (Reset weit weg):", cats())
assert "Layer" not in cats() and "Gilden" not in cats() and "PvP" not in cats() and "Weekly" not in cats()
lua.execute('CBAS.Tracker.db().tasks[#CBAS.Tracker.db().tasks+1]={id=9001,text="Test-Weekly",period="week"} CBAS._uw=CBAS.Tracker.UntilWeekly CBAS.Tracker.UntilWeekly=function() return 20*3600 end')
print("Hinweise (Di, 20 Std. vor Reset):", cats(), "|", ev('(function() for _,r in ipairs(CBAS.Cockpit.Collect()) do if r.cat=="Weekly" then return r.title.." / "..r.detail end end end)()'))
assert cats().startswith("Weekly")
lua.execute('local _,c=CBAS.Tracker.db() c.done[9001]=true')
print("nach Abhaken:", cats())
lua.execute('CBAS.Tracker.UntilWeekly=CBAS._uw')
# Spec/iLvl aus der Notiz erscheinen in der Liste
lua.execute('ROSTER[3][7]="Furor/Schutz ilvl 62"')
run(GP+'.ScanRoster()')
lua.execute('CBASGuildPlusPanel:SetSize(700,420) CBAS.GuildPlus.List.Show() CBAS.GuildPlus.List.Layout()')
row=[cells(i) for i in (1,2,3)]
cleo=[r for r in row if "Cleo" in r][0]; print("Cleo mit Notiz-Spec:", cleo)
assert "Furor" in cleo and "Schutz" in cleo and "62" in cleo
# 2.72.1: Liste liegt ueber hohen Blizzard-Teilen (Scrollbalken)
lua.execute('SB=CreateFrame("Frame",nil,CommunitiesFrame) SB:SetFrameLevel(700) SB:Show() CBAS.GuildPlus.List.Show()')
print("Scrollbalken-Ebene 700, Liste:", ev('CBASGuildPlusPanel:GetFrameLevel()'), "Reiter:", ev('CBAS.GuildPlus.tab:GetFrameLevel()'))
assert ev('CBASGuildPlusPanel:GetFrameLevel()')>700 and ev('CBAS.GuildPlus.tab:GetFrameLevel()')>ev('CBASGuildPlusPanel:GetFrameLevel()')
