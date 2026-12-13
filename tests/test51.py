# 2.44.0: Laenderflaggen in der Ergebnisliste der Gruppensuche (Blizzard + LFGForever)
exec(open('/tmp/test38.py').read().split('la.execute(\'FIRE("ADDON_LOADED","Blizzard_LFGBrowse")\')')[0])
la.execute('FIRE("ADDON_LOADED","Blizzard_LFGBrowse")')
import re
clean=lambda s: re.sub(r"\|T[^|]*Flags\\([a-z]+)[^|]*\|t", lambda m: "["+m.group(1).upper()+"]", s or "").replace("|cff8f949f","").replace("|cffaaaaaa","").replace("|r","")
# LFGForever-artige Zeilen: resultID + DataDisplay
la.execute('''
INFO[6]={leaderName="Fremd-Spieler",numMembers=1,name="Solo",comment=""}
MEMB[6]={{name="Fremd-Spieler",classFilename="ROGUE"}}
LIST=CreateFrame("Frame",nil,UIParent)
local function Row(id) local r=CreateFrame("Button",nil,LIST) r.resultID=id r.DataDisplay=CreateFrame("Frame",nil,r) return r end
F4=Row(4) F3=Row(3) F6=Row(6)
TIMERS={}
''')
# 1) Suche ohne Sprachfilter: seit 2.67.2 setzt der Suchfilter KEIN Land mehr (war falsch: 3385 DE-Flaggen)
la.execute('RESULTS={4,6} C_LFGList.Search(2,0,0,nil) FIRE("LFG_LIST_SEARCH_RESULTS_RECEIVED")')
for _ in range(3):
    for f in list(la.globals().TIMERS.values()): f()
    la.execute('TIMERS={}')
print("lfgLang ohne Filter:", la.eval('CBAS.ChatFlags.lfgLang'))
for r in ("F4","F6","F3"):
    print("  ", r, la.eval(r+'.resultID'), "Flagge:", clean(la.eval('rawget('+r+',"cbasFlag") and rawget('+r+',"cbasFlag").text._text')),
          la.eval('rawget('+r+',"cbasFlag") and rawget('+r+',"cbasFlag"):IsShown()'))
assert "[DE]" not in clean(la.eval('rawget(F6,"cbasFlag").text._text'))
# 2) Gruppe mit gemischten Sprachen: Pierre FR (aus frFR-Suche), Klaus DE, Tom unbekannt
la.execute('RESULTS={1} C_LFGList.Search(2,0,0,{frFR=true}) FIRE("LFG_LIST_SEARCH_RESULTS_RECEIVED")')
for f in list(la.globals().TIMERS.values()): f()
la.execute('TIMERS={} CBAS.LFGInfo.OnResults()')
print("Gruppe 3:", clean(la.eval('rawget(F3,"cbasFlag").text._text')), tuple(la.eval('function() return {CBAS.LFGInfo.Langs(3)} end')().values())[1:])
# 3) mehrere Sprachen gesucht -> neue Spieler bleiben "?"
la.execute('INFO[7]={leaderName="Neu-Unbekannt",numMembers=1} MEMB[7]={{name="Neu-Unbekannt"}} F7=CreateFrame("Button",nil,LIST) F7.resultID=7 F7.DataDisplay=CreateFrame("Frame",nil,F7)')
la.execute('NOWT=(NOWT or 0)+10 RESULTS={7} C_LFGList.Search(2,0,0,{deDE=true,enUS=true}) FIRE("LFG_LIST_SEARCH_RESULTS_RECEIVED")')
for f in list(la.globals().TIMERS.values()): f()
la.execute('TIMERS={} CBAS.LFGInfo.OnResults()')
print("mehrsprachig:", la.eval('CBAS.ChatFlags.lfgLang'), clean(la.eval('rawget(F7,"cbasFlag").text._text')))
assert clean(la.eval('rawget(F7,"cbasFlag").text._text')).strip()=="?"
# 4) Tooltip erklaert "?"
run('LFGBrowseSearchEntryTooltip_UpdateAndShow(LFGBrowseSearchEntryTooltip, 7)')
la.execute('LINES={} CBASLFGTooltip.AddLine=function(_,t) table.insert(LINES,t) end')
run('LFGBrowseSearchEntryTooltip_UpdateAndShow(LFGBrowseSearchEntryTooltip, 7)')
tl=[clean(v) for v in la.globals().LINES.values()]
print("Tooltip:", tl[:3])
assert any("Sprache unbekannt" in v for v in tl)
# 5) Schalter aus -> Flaggen weg, Warn-Symbole bleiben
print("aus:", run('CBAS.db.settings.lfgFlags=false CBAS.LFGInfo.OnResults()'), la.eval('rawget(F4,"cbasFlag"):IsShown()'), la.eval('rawget(F3,"cbasBadge") and rawget(F3,"cbasBadge"):IsShown()'))
la.execute('CBAS.db.settings.lfgFlags=nil')
print("Einstellungen:", run('CBAS.Suite:Select("settings") CBAS.Settings.SelectCat("chat")'), la.eval('CBAS.ChatFlags.box.lf:GetChecked()'))
print("Blizzard-Zeile ohne DataDisplay:", run('ROWX=CreateFrame("Button",nil,UIParent) ROWX.resultID=4 LFGBrowseSearchEntry_Update(ROWX)'), clean(la.eval('rawget(ROWX,"cbasFlag").text._text')))
