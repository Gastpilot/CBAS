# 2.79.0: Titel
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('''
UIParent._w=1920 UIParent._h=1080
TNAMES={}
for i=1,28 do TNAMES[i]="Rang"..i.." %s" end
TNAMES[29]="%s der Alchemist" TNAMES[30]="%s der Schmied" TNAMES[31]="Blutsegeladmiral %s"
TNAMES[32]="%s der Magram" TNAMES[33]="Meisterangler %s" TNAMES[34]="%s der Nachtklaue" TNAMES[35]="%s, Held der Zukunft"
KNOWN={[1]=true,[2]=true,[29]=true}
CURT=0
GetNumTitles=function() return 35 end
GetTitleName=function(i) return TNAMES[i], true end
IsTitleKnown=function(i) return KNOWN[i] or false end
GetCurrentTitle=function() return CURT end
SetCurrentTitle=function(i) CURT=i end
UnitFactionGroup=function() return "Alliance","Allianz" end
C_Reputation=C_Reputation or {}
C_Reputation.GetFactionDataByID=function(id) if id==93 then return {reaction=8,name="Magram"} end return nil end
''')
TI='CBAS.Titel'
print("Anzahl:", ev(TI+'.TOTAL'))
assert ev(TI+'.TOTAL')==40
run(TI+'.Scan(true)')
print("ID Alchemist:", ev(TI+'.game.prof_alch.id'), "Magram:", ev(TI+'.game.magram.id'), "Nightclaw:", ev(TI+'.game.nightclaw.id'))
assert ev(TI+'.game.prof_alch.id')==29 and ev(TI+'.game.nightclaw.id')==34 and ev(TI+'.game.angler.id')==33
print("Sonstige:", ev('#'+TI+'.extra'), ev(TI+'.extra[1] and '+TI+'.extra[1].name'))
assert ev('#'+TI+'.extra')==1
st=ev(TI+'.Status('+TI+'.BY.prof_alch)'); print("Alchemist:", st.state, st.text); assert st.state=="have"
st=ev(TI+'.Status('+TI+'.BY.magram)'); print("Magram:", st.state, st.text); assert st.state=="ready"
st=ev(TI+'.Status('+TI+'.BY.pvp_h1)'); print("Horde R1:", st.state); assert st.state=="other"
print("Anzeige:", ev(TI+'.Display('+TI+'.BY.prof_alch,'+TI+'.Status('+TI+'.BY.prof_alch))'), "|", ev(TI+'.Display('+TI+'.BY.pvp_a1,'+TI+'.Status('+TI+'.BY.pvp_a1))'))
g=ev('(function() local g,h,t='+TI+'.Build(nil,false) local o={} for _,x in ipairs(g) do o[#o+1]=x.cat.id..":"..#x.items end return table.concat(o," "),h,t end)()')
print("Gruppen:", g)
_,h,t=ev('(function() local g,h,t='+TI+'.Build(nil,false) return 0,h,t end)()')
print("Hast/gesamt:", h, t); assert t==27 and h==3, (h,t)
run(TI+'.Save()')
print("Gespeichert:", ev('(function() local n=0 for k in pairs(CBAS.db.titles.chars) do n=n+1 end return n end)()'))
# Ansicht
print("Slash:", run('SlashCmdList["CBAS"]("titel")'))
print("Ansicht:", ev('CBAS.Suite.current'))
assert ev('CBAS.Suite.current')=="titel"
run('CBAS.Titel.UI:Layout(1200,700)')
print("Kopf:", ev('CBAS.Titel.UI.sum:GetText()'))
print("Zeilen:", ev('#CBAS.Titel.UI.lines'), "sichtbar:", ev('CBAS.Titel.UI.nRows'))
run('CBAS.Titel.UI:Scroll(-1)'); print("Offset:", ev('CBAS.Titel.UI.offset'))
# Filter Schlachtzuege -> Kopf + Hinweis
run('CBAS.Titel.UI.filter="raid" CBAS.Titel.UI:Refresh()')
print("Raid:", ev('#CBAS.Titel.UI.lines'), ev('CBAS.Titel.UI.lines[2].note'))
assert ev('#CBAS.Titel.UI.lines')==2 and ev('CBAS.Titel.UI.lines[2].note')
# Klick auf bekannten Titel = tragen
run('CBAS.Titel.UI.filter="prof" CBAS.Titel.UI.offset=0 CBAS.Titel.UI:Refresh()')
run('CBAS.Titel.UI.rows[2]:GetScript("OnClick")(CBAS.Titel.UI.rows[2])')
print("Getragen:", ev('CURT')); assert ev('CURT')==29
run('CBAS.Titel.UI.rows[2]:GetScript("OnEnter")(CBAS.Titel.UI.rows[2])')
print("Modulliste:", run('CBAS.ModuleReport()'))
print("OK")
