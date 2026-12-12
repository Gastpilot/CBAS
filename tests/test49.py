# 2.42.0: Jaeger › Leveln (Ausruestung je Stufe, Quests fuer dich, Coach-Verknuepfung)
exec(open('/tmp/test48.py').read().split('# Uebersicht')[0])
la.execute('''
UnitFactionGroup=function() return "Alliance","Allianz" end
UnitRace=function() return "Zwerg","Dwarf" end
LVL=22 KNOWN[1515]=nil
-- Itemdaten: bekannte IDs mit Stufe/Mindeststufe, sonst "noch nicht geladen"
ITEMS={[6469]={"Giftschlag",3,26,21},[279894]={"Kalibrierte Donnerbüchse",2,19,15},[273843]={"Fallenroot-Langbogen",3,30,25},
  [10411]={"Pfotenschuhe des Giftzahns",3,25,20},[1156]={"Juwelenbesetzter Ring",2,23,18},[284715]={"Erster-Maat-Band",2,22,18},
  [2041]={"Tunika von Westfall",2,24,20},[270015]={"Bravos Armbänder",2,22,18}}
GetItemInfo=function(l)
  if type(l)=="number" then local t=ITEMS[l] if t then return t[1],"link",t[2],t[3],t[4] end return nil end
  if l:find("3000") then return "Jagdbogen",l,2,18,10 end
  if l:find("3002") then return "Lederweste",l,2,25,20 end
  return l:match("%[(.-)%]"),l,2,20,15
end
''')
la.execute(HU+'.Dirty()')
plan=ev('function() return ('+HU+'.LevelPlan(22)) end')()
for p in list(plan.values())[:14]:
    s=[(c.e[5], c.now, c.need, c.est) for c in p.sugg.values()]
    print(" ", p.slot.name, s)
rng=plan[1]
assert rng.slot.key=="ranged" and rng.sugg[1].e[5]=="Venomstrike" and rng.sugg[1].now, "Fernkampf-Vorschlag"
ch=plan[7]
assert ch.slot.key=="chest" and len(list(ch.sugg.values()))==0, "Brust: Lederweste (25) ist besser als Tunika (24)"
ql=ev('function() return '+HU+'.QuestList(22) end')()
print("Quests:", [(q.title, q.reward, q.soon) for q in ql.values()])
assert list(ql.values())[0].key=="tame", "Zähm-Quest zuerst"
assert "Eisenschmiede" in list(ql.values())[0].why
coach=[e.title for e in ev('function() return ('+HU+'.Coach()) end')().values()]
print("Coach:", coach)
assert any("Bessere Fernkampfwaffe: Giftschlag" in t for t in coach)
assert any("Taming the Beast" in t for t in coach)
assert any("Upgrades für deine Stufe" in t or "Upgrade für deine Stufe" in t for t in coach)
# Questlog-Treffer und Ausblenden
la.execute('C_QuestLog=C_QuestLog or {} C_QuestLog.GetNumQuestLogEntries=function() return 1 end C_QuestLog.GetInfo=function(i) return {title="Underground Assault"} end')
la.execute(HU+'.Dirty()')
import time
ql=ev('function() return '+HU+'.QuestList(22) end')()
ua=[q for q in ql.values() if q.title=="Underground Assault"]
print("Questlog:", [(q.title, q.inLog) for q in ua])
la.execute(HU+'.HideQuest("tame", true)')
ql=ev('function() return '+HU+'.QuestList(22) end')()
assert not any(q.key=="tame" for q in ql.values()), "ausgeblendet"
# Taschen: Teil schon da
la.execute('CBAS.Klassen.Cons.Bags=function() return {id={[6469]=1},name={}} end '+HU+'.Dirty()')
plan=ev('function() return ('+HU+'.LevelPlan(22)) end')()
print("in Taschen:", plan[1].sugg[1].have)
print("Coach Waffe:", [e.why for e in ev('function() return ('+HU+'.Coach()) end')().values() if "Fernkampfwaffe" in e.title][0][:140])
# Ansicht
print("Ansicht:", run('CBAS.Suite:Toggle("jaegerlvl")'), ev('CBAS.Suite.titleText:GetText()'))
LV=HU+'.Lvl'
print(" Kopf:", ev(LV+'.cap:GetText()'), "|", ev(LV+'.sum:GetText()'))
for i in (1,2,7,13):
    print("  ", ev(LV+'.rows[%d].slot:GetText()'%i), "|", ev(LV+'.rows[%d].worn:GetText()'%i), "|", ev(LV+'.rows[%d].sug:GetText()'%i))
print(" Quests:", ev(LV+'.qn:GetText()'), [ (ev(LV+'.qrows[%d].t:GetText()'%i), ev(LV+'.qrows[%d].z:GetText()'%i)) for i in (1,2,3) if ev(LV+'.qrows[%d].e'%i)])
print(" Reset sichtbar:", ev(LV+'.reset:IsShown()'), run('local b='+LV+'.reset b._scripts.OnClick(b)'), ev(LV+'.reset:IsShown()'))
print(" x-Knopf:", run('local r='+LV+'.qrows[1] r.x._scripts.OnClick(r.x)'), ev(LV+'.qrows[1].t:GetText()'))
print(" Tooltip Zeile:", run('local r='+LV+'.rows[1] r._scripts.OnEnter(r)'), run('local r='+LV+'.qrows[1] r._scripts.OnEnter(r)'))
# Coach-Klick
print("Übersicht:", run('CBAS.Suite:Toggle("jaeger")'))
print(" Klick Coach:", run('local r='+HU+'.Dash.coach[1] if r._scripts.OnMouseUp then r._scripts.OnMouseUp(r) end'), ev('CBAS.Suite.titleText:GetText()'))
print("Slash:", run('SlashCmdList["CBAS"]("jäger leveln")'), ev('CBAS.Suite.titleText:GetText()'))
# Stufe 60: feste Quests
ql=ev('function() return '+HU+'.QuestList(60) end')()
print("60:", [q.title for q in ql.values()])
assert any(q.key=="pix" for q in ql.values()) and any(q.key=="rhok" for q in ql.values())
la.execute('LVL=60'); print(" Ansicht 60:", run(LV+':Refresh()'), ev(LV+'.sum:GetText()'))
# Horde: andere Quests
la.execute('UnitFactionGroup=function() return "Horde","Horde" end UnitRace=function() return "Tauren","Tauren" end '+HU+'.Dirty() '+HU+'.ResetHidden()')
ql=ev('function() return '+HU+'.QuestList(22) end')()
print("Horde:", [q.title for q in ql.values()][:6])
assert not any(q.title=="Underground Assault" for q in ql.values())
assert "Donnerfels" in [q for q in ql.values() if q.key=="tame"][0].why
assert not any(q.title in ("The Defias Brotherhood","Red Silk Bandanas") for q in ql.values())
plan=ev('function() return ('+HU+'.LevelPlan(22)) end')()
hr=[(c.e[5], c.e[3], c.est) for c in plan[1].sugg.values()]
print("Horde Fernkampf 22:", hr)
assert hr[0][0]=="Cliffrunner's Aim"
allp=[c.e[5] for p in plan.values() for c in p.sugg.values()]
print("Horde Vorschläge:", allp)
assert not any(n in allp for n in ("Lavishly Jeweled Ring","Impaling Harpoon","Lookie's Spyglass")), "keine Todesminen"
plan=ev('function() return ('+HU+'.LevelPlan(14)) end')()
print("Horde Fernkampf 14:", [(c.e[5], c.now) for c in plan[1].sugg.values()])
coach=[e.title for e in ev('function() return ('+HU+'.Coach()) end')().values()]
print("Horde Coach:", coach)
