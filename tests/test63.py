# 2.58.0: Preiswache - Preset Raid-Mats, Hoechstpreis in Prozent vom Marktwert
exec(open('/tmp/test60.py').read().split('G=\'CBAS.Flip.Guard\'')[0])
G='CBAS.Flip.Guard'
print("Prozent-Eintrag:", la.eval('select(2,%s.Set("4338","60%%"))'%G), "max:", la.eval('%s.MaxOf(CBAS.Flip.db().guard[4338],4338)'%G), "Markt:", la.eval('CBAS.Flip.Prices(4338).market'))
print("Prozent falsch:", la.eval('select(2,%s.Set("4338","500%%"))'%G))
print("Gruppen:", la.eval('#%s.Preset.GROUPS'%G), "alle:", la.eval('%s.Preset.Count()'%G))
print("Fenster:", run('%s.Preset.Open()'%G), la.eval('CBASGuardPreset:IsShown()'), la.eval('CBASGuardPreset.info:GetText()'))
print("Anwenden:", run('CBASGuardPreset.pct:SetText("70") CBASGuardPreset.add:GetScript("OnClick")(CBASGuardPreset.add)'))
n=sum(1 for k in la.eval('CBAS.Flip.db().guard').keys()); print("Eintraege:", n, "Preset:", la.eval('%s.Preset.Installed()'%G))
print("eigener 4338 unveraendert:", la.eval('CBAS.Flip.db().guard[4338].pct'), la.eval('CBAS.Flip.db().guard[4338].preset'))
print("Aktiv (mit Marktwert):", list(la.eval('%s.Active()'%G).values()))
print("8838 Preset:", la.eval('CBAS.Flip.db().guard[8838].pct'), la.eval('%s.MaxOf(CBAS.Flip.db().guard[8838],8838)'%G), la.eval('CBAS.Flip.db().guard[8838].uses'))
print("Ansicht:", run('UIParent._w=1920 UIParent._h=1080 CBAS.Suite:Toggle("preiswache")'))
U='CBAS.Flip.Guard.UI'
for i in range(1,4): print("  row",i,[la.eval('%s.rows[%d].cells[%d]:GetText()'%(U,i,k)) for k in (1,2,3)])
print("Tooltip:", run('local r=%s.rows[1] r:GetScript("OnEnter")(r)'%U))
print("Fill:", run('local r=%s.rows[1] r:GetScript("OnClick")(r,"LeftButton")'%U), la.eval('%s.price:GetText()'%U))
print("Preset-Knopf:", run('%s.preBtn:GetScript("OnClick")(%s.preBtn)'%(U,U)))
print("Entfernen:", run('local b=CBASGuardPreset.rm b:GetScript("OnClick")(b) b:GetScript("OnClick")(b)'), [k for k in la.eval('CBAS.Flip.db().guard').keys()])
