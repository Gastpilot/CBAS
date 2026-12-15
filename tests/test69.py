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
run('for _,ch in ipairs(CBAS.Features.UI.chips) do if ch.group=="Oberfläche" then ch:GetScript("OnClick")(ch) end end')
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
# --- 2.73.0: kein eigener Reiter/Liste mehr - alles in Blizzards Mitgliederliste
print("kein Reiter, keine Extra-Liste:", ev('CBAS.GuildPlus.tab==nil'), ev('CBASGuildPlusPanel==nil'), ev('CBASGuildPlusTab==nil'), ev('CBAS.GuildPlus.List==nil'))
assert ev('CBAS.GuildPlus.tab==nil') and ev('CBASGuildPlusPanel==nil') and ev('CBASGuildPlusTab==nil') and ev('CBAS.GuildPlus.List==nil')
run('SlashCmdList["CBAS"]("gildenfenster")'); lua.execute('for _,f in ipairs(TIMERS or {}) do pcall(f) end')
lua.execute('CBAS.db.settings.guildPlusTab=true'); run(GP+'.Cleanup()'); assert ev('CBAS.db.settings.guildPlusTab') is None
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
# Spec/iLvl aus der Notiz erscheinen als Symbol + Zahl in Blizzards Zeile
lua.execute('ROSTER[3][7]="Furor/Schutz ilvl 62"')
run(GP+'.ScanRoster()')
lua.execute('CLEO=CBAS.GuildPlus.byName and (function() for n in pairs(CBAS.GuildPlus.byName) do if n:find("Cleo") then return n end end end)()')
lua.execute('NEWC=(function() local e=CreateFrame("Button") e.expanded=true e.mi={name=CLEO} e.GetMemberInfo=function(s) return s.mi end e.GetMemberList=function() return { GetSelectedClubInfo=function() return {clubType=2} end } end return e end)()')
run(GP+'.DecorateEntry(NEWC)')
shown=ev('(function() local t={} for _,r in ipairs(NEWC._regions or {}) do if r._shown and r._tex then t[#t+1]=r._tex end end return table.concat(t,",") end)()')
print("Cleo-Zeile Symbole:", shown)
assert "InnerRage" in shown and "Alchemy" in shown
# 2.73.1: feste Plaetze - Spec steht immer an derselben Stelle, egal wie viele Berufe
lua.execute('GI=CreateFrame("Frame") GI:Show() NEWC.GuildInfo=GI '+GP+'.DecorateEntry(NEWC)')
ofs=lambda: ev('(function() local sp=CBAS.GuildPlus.SPECICON.Furor for _,r in ipairs(NEWC._regions) do if r._shown and r._tex==sp then local p=r._points and r._points[1] return p and p[4] end end end)()')
o1=ofs(); print("Spec-Platz (1 Beruf):", o1)
run('CBAS.GuildPlus.SetHand(CLEO,"herb",true) '+GP+'.DecorateEntry(NEWC)'); o2=ofs(); print("Spec-Platz (2 Berufe):", o2)
assert o1 is not None and o1==o2==ev(GP+'.SLOT.spec')
# Rechtsklick-Menue (Menu.ModifyMenu)
lua.execute('''
MODS={} Menu={ModifyMenu=function(tag,fn) MODS[tag]=fn end}
CBAS.GuildPlus.menuHooked=nil CBAS.GuildPlus.HookMenu()
local function node() local n={kids={}} function n:CreateDivider() end function n:CreateButton(t) local c=node() c.text=t table.insert(self.kids,c) return c end
  function n:CreateCheckbox(t,g,s) local c={text=t,get=g,set=s} table.insert(self.kids,c) return c end return n end
ROOT=node() MODS["MENU_UNIT_COMMUNITIES_GUILD_MEMBER"](nil, ROOT, {name=CLEO})
ROOT2=node() MODS["MENU_UNIT_COMMUNITIES_GUILD_MEMBER"](nil, ROOT2, {name="Fremder"})
''')
print("Menü:", ev('ROOT.kids[1] and ROOT.kids[1].text'), ev('#ROOT.kids[1].kids'), "Einträge | Fremder:", ev('#ROOT2.kids'))
assert ev('ROOT.kids[1].text')=="CBAS: Beruf eintragen" and ev('#ROOT2.kids')==0
lua.execute('for _,c in ipairs(ROOT.kids[1].kids) do if c.text:find("Schneider") then c.set() end end')
print("Schneider per Menü:", ev('(function() local x=CBAS.GuildPlus.Has(CLEO,"tail") return x and x.s end)()')); assert ev('(function() local x=CBAS.GuildPlus.Has(CLEO,"tail") return x and x.s end)()')=="hand"
