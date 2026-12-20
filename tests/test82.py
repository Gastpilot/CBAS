# 2.83.0: Kurze Kanalnamen
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('''
CHAT_RAID_GET="|Hchannel:RAID|h[Schlachtzug]|h %s: "
CHAT_RAID_LEADER_GET="|Hchannel:RAID|h[Schlachtzugsleiter]|h %s: "
CHAT_WHISPER_GET="%s flüstert: "
CHAT_GUILD_GET="|Hchannel:GUILD|h[Gilde]|h %s: "
CHAT_FOO_UNBEKANNT=nil
''')
run('CBAS.ChatShort.Update()')
print("Raid:", ev('CHAT_RAID_GET'), "| RL:", ev('CHAT_RAID_LEADER_GET'), "| W:", ev('CHAT_WHISPER_GET'))
# 2.84.2: Formatstrings werden nie mehr geschrieben (Taint -> kein Chat in Instanzen)
assert ev('CHAT_RAID_GET')=="|Hchannel:RAID|h[Schlachtzug]|h %s: "
assert ev('CHAT_WHISPER_GET')=="%s flüstert: "
assert ev('CHAT_GUILD_GET')=="|Hchannel:GUILD|h[Gilde]|h %s: "
assert ev('CHAT_BATTLEGROUND_GET') is None   # fehlt im Client -> nicht angelegt
sc=lambda s: ev('CBAS.ChatShort.ShortChannel(...)', ) if False else lua.eval('CBAS.ChatShort.ShortChannel')(s)
for a,b in [("1. Allgemein - Elwynnwald","1. Allgemein"),("2. Handel - Stadt","2. Handel"),("2. Handel (Dienste) - Stadt","2. Handel (Dienste)"),("4. SucheNachGruppe","4. SucheNachGruppe"),("5. lfgforever","5. lfgforever"),("Allgemein",None)]:
    print(a,"->",sc(a)); assert sc(a)==b, (a, sc(a))
f=lua.eval('CBAS.ChatShort.ChannelFilter')
r=f(None,"CHAT_MSG_CHANNEL","hi","Grim","","1. Allgemein - Elwynnwald","x","y",0,1,"Allgemein")
print("Filter:", r)
assert r[0]==False and r[4]=="1. Allgemein" and r[5]=="x" and r[8]==1
# 2.84.1: Blizzards Muster muss jeden gekuerzten Namen noch zerlegen koennen (sonst 'communityChannel' nil)
import re
for a in ["1. Allgemein - Elwynnwald","2. Handel - Stadt","12. MeinKanal - Zone"]:
    o=sc(a); assert o and re.match(r"(\d+. )(.*)", o), (a,o)
r2=f(None,"CHAT_MSG_CHANNEL","hi","Grim","","5. lfgforever","x")
assert r2 is False, r2   # nichts zu kuerzen -> unveraendert
c=ev('(function() for _,c in ipairs(CBAS.Features.LIST) do if c.id=="chatShort" then return c.get() end end end)()')
print("Feature-Karte:", c); assert c
run('CBAS.ChatShort.SetEnabled(false)'); assert ev('CHAT_RAID_GET')=="|Hchannel:RAID|h[Schlachtzug]|h %s: "
assert ev('CHAT_WHISPER_GET')=="%s flüstert: "
run('CBAS.ChatShort.SetEnabled(true)'); assert ev('CHAT_RAID_GET')=="|Hchannel:RAID|h[Schlachtzug]|h %s: "
lua.execute('IsInInstance=function() return true, "party" end')
assert f(None,"CHAT_MSG_CHANNEL","hi","Grim","","1. Allgemein - Elwynnwald","x") is False   # in Instanz nie anfassen
lua.execute('IsInInstance=function() return false, "none" end')
print("OK")
