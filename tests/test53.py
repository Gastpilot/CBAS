# 2.46.0: BG-Alarm (Einladung melden: Ton, Blinken, Text, Screenshot) + Einstellungsbereich
exec(open('/tmp/test34.py').read().split('print("Einstellungen:"')[0])
run=la.eval('function(code) local f=load(code) local ok,e=xpcall(f, debug.traceback) return ok and "OK" or e end')
ev=la.eval
la.execute('''
CALLS={sound=0,flash=0,shot=0,msg={}}
PlaySound=function(id,ch) CALLS.sound=CALLS.sound+1 CALLS.ch=ch return true end
FlashClientIcon=function() CALLS.flash=CALLS.flash+1 end
Screenshot=function() CALLS.shot=CALLS.shot+1 end
RaidWarningFrame={} ChatTypeInfo={RAID_WARNING={r=1,g=0,b=0}}
RaidNotice_AddMessage=function(f,m) table.insert(CALLS.msg,m) end
TICKS={}
C_Timer.NewTicker=function(d,f) local t={f=f,cancelled=false} function t:Cancel() self.cancelled=true end if (CBAS.perfOrig[f] or f)==CBAS.BGAlarm.Tick then table.insert(TICKS,t) end return t end
BF={[1]={"none"},[2]={"queued","Arathibecken"}}
GetMaxBattlefieldID=function() return 2 end
GetBattlefieldStatus=function(i) local b=BF[i] return b[1], b[2] end
GetBattlefieldPortExpiration=function(i) return 85 end
CV={Sound_EnableSoundWhenGameIsInBackground="0"}
GetCVar=function(k) return CV[k] end
SetCVar=function(k,v) CV[k]=v end
''')
BA='CBAS.BGAlarm'
print("Standard:", ev(BA+'.db().on'), ev(BA+'.db().sound'), ev(BA+'.db().flash'), ev(BA+'.db().shot'))
la.execute('FIRE("UPDATE_BATTLEFIELD_STATUS")')
assert ev('CALLS.sound')==0, "nur in der Warteschlange: kein Alarm"
la.execute('CBAS.BGAlarm.db().shot=true BF[2]={"confirm","Arathibecken"} FIRE("UPDATE_BATTLEFIELD_STATUS")')
print("Einladung:", ev('CALLS.sound'), ev('CALLS.ch'), ev('CALLS.flash'), ev('CALLS.msg[1]'), "Ticker:", ev('#TICKS'))
assert ev('CALLS.sound')==1 and ev('CALLS.ch')=="Master" and ev('CALLS.flash')==1 and "85" in ev('CALLS.msg[1]')
for f in list(la.globals().TIMERS.values()): f()
print("Screenshot:", ev('CALLS.shot'))
assert ev('CALLS.shot')==1
la.execute('FIRE("UPDATE_BATTLEFIELD_STATUS") TICKS[1].f()')
print("Wiederholung:", ev('CALLS.sound'), "Ticker:", ev('#TICKS'), "Screenshots:", ev('CALLS.shot'))
assert ev('CALLS.sound')==2 and ev('#TICKS')==1 and ev('CALLS.shot')==1, "kein zweiter Ticker/Screenshot"
la.execute('BF[2]={"active","Arathibecken"} FIRE("UPDATE_BATTLEFIELD_STATUS")')
print("beigetreten -> aus:", ev('TICKS[1].cancelled'), ev('next(CBAS.BGAlarm.active)==nil'))
assert ev('TICKS[1].cancelled')
la.execute('CBAS.BGAlarm.db().on=false BF[1]={"confirm","Kriegshymnenschlucht"} FIRE("UPDATE_BATTLEFIELD_STATUS")')
assert ev('next(CBAS.BGAlarm.active)==nil'), "ausgeschaltet: kein Alarm"
la.execute('CBAS.BGAlarm.db().on=true BF[1]={"none"}')
# Einstellungen
print("Einstellungen:", run('CBAS.Suite:Select("settings")'), run('CBAS.Settings.SelectCat("bgalarm")'), ev('CBAS.Settings.panel.cat'))
assert ev('CBAS.Settings.panel.cat')=="bgalarm"
print("  Ton-Status:", ev('CBAS.Settings.panel.bgSoundLbl:GetText()'))
print("  Test:", run('CBAS.BGAlarm.Test()'), ev('CALLS.msg[#CALLS.msg]'))
print("  Hintergrund an:", run('CBAS.BGAlarm.BackgroundSound(true) CBAS.Settings.Show()'), ev('CV.Sound_EnableSoundWhenGameIsInBackground'), ev('CBAS.Settings.panel.bgSoundLbl:GetText()'))
assert ev('CBAS.BGAlarm.BackgroundSoundOn()')
# Befehle
print("/crap bg:", run('SlashCmdList.CBAS("bg")'), ev('CBAS.Settings.panel.cat'))
print("/crap bg test:", run('SlashCmdList.CBAS("bg test")'), ev('CALLS.msg[#CALLS.msg]'))
print("/crap leistung:", run('SlashCmdList.CBAS("leistung")'), ev('CBAS.Suite.titleText:GetText()'))
assert "Leistung" in ev('CBAS.Suite.titleText:GetText()')
