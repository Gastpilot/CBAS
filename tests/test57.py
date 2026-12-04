# 2.50.0: Reiter PvP (Rang 14, Wochengrenze, Prognose, BG-Protokoll)
exec(open('/tmp/test30.py').read().split('print("Einstellungen:"')[0])
la.execute('''
NOW=time({year=2026,month=12,day=4,hour=12}) time=function(t) if t then return os.time(t) end return NOW end
UnitLevel=function() return 60 end UnitFactionGroup=function() return "Horde","Horde" end
RP=9000
C_MajorFactions={
  GetMajorFactionProgressionInfo=function(id)
    if id~=2800 then return nil end
    local TOT={[0]=0,750,1650,2700,3900,5250,6750,8400,10200,12150,14250,16600,19100,21750,24750}
    local r=0 for i=1,14 do if RP>=TOT[i] then r=i end end
    return {renownLevel=r, renownReputationEarned=RP-TOT[r], renownLevelThreshold=(TOT[r+1] or TOT[14])-TOT[r],
      currentWeekProgressiveMaxLevel=8, previousWeekProgressiveMaxLevel=7, maxLevel=14}
  end,
  GetTotalReputationForRenownLevel=function(id,l) local TOT={[0]=0,750,1650,2700,3900,5250,6750,8400,10200,12150,14250,16600,19100,21750,24750} return TOT[l] end,
  GetRenownRewardsForLevel=function(id,l) if l==8 then return {{name="Elite-Armschienen", icon=1}} end return {} end,
}
HON=12000
C_CurrencyInfo={GetCurrencyInfo=function(id) if id==1792 then return {quantity=HON,maxQuantity=25000} end end}
C_QuestLog=C_QuestLog or {} C_QuestLog.IsQuestFlaggedCompleted=function(id) return id==96912 or id==96913 end
''')
print("Woche:", la.eval('CBAS.PvP.Week()'))
st=la.eval('CBAS.PvP.Read()')
print("Stand:", st.live, st.rank, st.total, "Grenze", st.capRank, st.capPts, "fehlt", st.toCap, "capped", st.capped)
print("Titel:", la.eval('CBAS.PvP.Title(14)'), "|", la.eval('CBAS.PvP.Title(7)'))
print("Lage:", la.eval('CBAS.PvP.HomeRow().title'), "|", la.eval('CBAS.PvP.HomeRow().prio'))
print("Ansicht:", run('CBAS.Suite:Toggle("pvp")'))
U='CBAS.PvP.UI'
print("  Kopf:", la.eval(U+'.hero.rank:GetText()'), "|", la.eval(U+'.hero.goal:GetText()'))
print("  Woche:", la.eval(U+'.week.big:GetText()'), "|", la.eval(U+'.week.l1:GetText()'))
print("  Prognose:", la.eval(U+'.fc.big:GetText()'), "|", la.eval(U+'.fc.l2:GetText()'))
print("  Ehre:", la.eval(U+'.hon.big:GetText()'), "|", la.eval(U+'.hon.l1:GetText()'), la.eval(U+'.hon.l2:GetText()'))
for i in range(1,5):
    print("  Plan", i, la.eval(U+'.todo.lines[%d]:IsShown() and %s.todo.lines[%d].t:GetText()'%(i,U,i)))
print("  Legacy:", la.eval(U+'.todo.legacy:GetText()'))
# BG-Spiel simulieren: Warteschlange, aktiv, Sieg, raus
la.execute('''
BFS={"queued","Arathibecken"} GetMaxBattlefieldID=function() return 1 end
GetBattlefieldStatus=function(i) return BFS[1],BFS[2] end GetBattlefieldTimeWaited=function() return 120000 end
FIRE("UPDATE_BATTLEFIELD_STATUS")
NOW=NOW+130 BFS={"active","Arathibecken"} IsInInstance=function() return true,"pvp" end
FIRE("PLAYER_ENTERING_WORLD")
GetBattlefieldWinner=function() return 0 end FIRE("UPDATE_BATTLEFIELD_SCORE")
NOW=NOW+1200 RP=RP+400 HON=HON+300
BFS={"none",nil} IsInInstance=function() return false,"none" end FIRE("PLAYER_ENTERING_WORLD")
''')
for f in list(la.globals().TIMERS.values()): f()
la.execute('''-- zweites Spiel, verloren
BFS={"queued","Kriegshymnenschlucht"} GetBattlefieldTimeWaited=function() return 600000 end FIRE("UPDATE_BATTLEFIELD_STATUS")
NOW=NOW+60 BFS={"active","Kriegshymnenschlucht"} IsInInstance=function() return true,"pvp" end FIRE("PLAYER_ENTERING_WORLD")
GetBattlefieldWinner=function() return 1 end FIRE("PVP_MATCH_COMPLETE")
NOW=NOW+1500 RP=RP+250 BFS={"none",nil} IsInInstance=function() return false,"none" end FIRE("PLAYER_ENTERING_WORLD")''')
for f in list(la.globals().TIMERS.values()): f()
g=la.eval('CBAS.db.pvp.games')
print("Spiele:", len(g), [(g[i].m, g[i].rp, g[i].h, g[i].win, g[i].q, g[i].d) for i in range(1,len(g)+1)])
M=la.eval('CBAS.PvP.MapStats()')
print("Karten:", [(M[i].map, M[i].n, round(M[i].rph or 0), M[i].win) for i in range(1,len(M)+1)])
print("Refresh:", run('CBAS.PvP.UI:Refresh()'), la.eval(U+'.bgs.rows[1] and '+U+'.bgs.rows[1].c[1]:GetText()'), la.eval(U+'.bgs.rows[1] and '+U+'.bgs.rows[1].c[6]:GetText()'))
print("  Woche l2:", la.eval(U+'.week.l2:GetText()'))
# Tempo aus Vorwochen
la.execute('local c=CBAS.db.pvp.chars[CBAS.PvP.Key()] c.w[2]=5250 c.w[3]=6750 c.w[4]=8400')
print("Tempo:", la.eval('CBAS.PvP.Pace()'))
print("Prognose:", run('CBAS.PvP.UI:Refresh()'), la.eval(U+'.fc.l2:GetText()'))
# Grenze erreicht
la.execute('RP=10300')
print("capped Lage:", la.eval('CBAS.PvP.HomeRow().title'), "|", la.eval('CBAS.PvP.HomeRow().detail'))
print("capped Ansicht:", run('CBAS.PvP.UI:Refresh()'), la.eval(U+'.week.big:GetText()'), "|", la.eval(U+'.week.l2:GetText()'))
print("Größe:", run('CBAS.PvP.UI:Layout(1400,900)'), la.eval(U+'.todoMax'), la.eval(U+'.bgMax'))
# ohne API
la.execute('C_MajorFactions=nil')
st=la.eval('CBAS.PvP.Read()')
print("ohne API:", st.live, st.total, st.rank, run('CBAS.PvP.UI:Refresh()'))
la.execute('UnitLevel=function() return 45 end CBAS.db.pvp=nil')
st=la.eval('CBAS.PvP.Read()')
print("Stufe 45:", st.capRank, st.byLevel, run('CBAS.PvP.UI:Refresh()'), la.eval('CBAS.PvP.HomeRow()'))
print("/crap pvp:", run('SlashCmdList["CBAS"]("pvp")'))
print("Zahl:", la.eval('CBAS.PvP.Num(24750)'), la.eval('CBAS.PvP.Num(500)'), la.eval('CBAS.PvP.Dur(4000)'))
