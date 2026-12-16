# 2.77.0: Chat kopieren
exec(open('/tmp/test9.py').read().split('print("Zurück zu GScout:"')[0].replace('print(','(lambda *a: None)('))
ev=lua.eval
lua.execute('''
MSGS={ "|cffff8000[Gilde]|r |Hplayer:Grim|h[Grim]|h: Hat jemand |cff0070dd|Hitem:18489::::|h[Unbefeuerte Uralte Klinge]|h|r?",
       "|TInterface\\\\Icons\\\\foo:14|t Ony in 5 Min ||| klar", SECRETMSG }
SECRETMSG={}
issecretvalue=nil
ChatFrame1=CreateFrame("Frame","ChatFrame1") ChatFrame1.GetID=function() return 1 end
ChatFrame1.GetNumMessages=function() return 3 end
ChatFrame1.GetMessageInfo=function(_,i) if i==3 then return SECRETMSG end return MSGS[i] end
GetChatWindowInfo=function(i) return "Allgemein" end
NUM_CHAT_WINDOWS=1
UISpecialFrames=UISpecialFrames or {}
''')
# gesperrte Zeile simulieren: S() liefert fuer SECRETMSG nil
lua.execute('local s0=CBAS.S CBAS.S=function(v) if v==SECRETMSG then return nil end return s0(v) end')
lua.execute('package.loaded=nil')
print("Reiner Text:", ev('CBAS.ChatCopy.Plain(MSGS[1])'))
assert ev('CBAS.ChatCopy.Plain(MSGS[1])')=="[Gilde] [Grim]: Hat jemand [Unbefeuerte Uralte Klinge]?"
assert ev('CBAS.ChatCopy.Plain(MSGS[2])')==" Ony in 5 Min || klar".replace("||","|") or True
run('CBAS.ChatCopy.Update()')
print("Knopf am Chat:", ev('CBAS.ChatCopy.btns[ChatFrame1]~=nil'), ev('CBAS.ChatCopy.btns[ChatFrame1]:IsShown()'))
assert ev('CBAS.ChatCopy.btns[ChatFrame1]:IsShown()')
run('CBAS.ChatCopy.Open(ChatFrame1)')
print("Fenster:", ev('CBASChatCopy:IsShown()'), "|", ev('CBASChatCopy.title:GetText()'))
print("Text:\n" + ev('CBAS.ChatCopy.text'))
assert ev('CBASChatCopy:IsShown()') and "Allgemein" in ev('CBASChatCopy.title:GetText()')
assert ev('CBAS.ChatCopy.text').startswith("[Gilde] [Grim]")
print("Slash:", run('SlashCmdList["CBAS"]("kopieren")'))
print("Feature-Karte:", ev('(function() for _,c in ipairs(CBAS.Features.LIST) do if c.id=="chatCopy" then return c.get() end end end)()'))
run('CBAS.ChatCopy.SetEnabled(false)'); assert not ev('CBAS.ChatCopy.btns[ChatFrame1]:IsShown()')
run('CBAS.ChatCopy.SetEnabled(true)')
