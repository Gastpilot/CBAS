# Ladereihenfolge seit 2.61.0: Kern (CBAS) und Module (CBAS_*), wie WoW sie laedt.
# files() liefert Pfade relativ zum Repo-Wurzelordner, z. B. "CBAS/Core/Core.lua".
MODULES = ["CBAS_Cockpit", "CBAS_GScout", "CBAS_Geierwacht", "CBAS_Chat", "CBAS_Flipper", "CBAS_Mage", "CBAS_Klassen", "CBAS_Warri", "CBAS_Jaeger", "CBAS_PvP", "CBAS_Mara", "CBAS_Raid", "CBAS_Leistung", "CBAS_Titel"]
def toc(addon):
    return [addon + '/' + l.strip().replace(chr(92), '/') for l in open(addon + '/' + addon + '.toc', encoding='utf-8') if l.strip().endswith('.lua')]
def files(mods=None, filt=None):
    out = toc('CBAS')
    for m in (MODULES if mods is None else mods):
        out += toc(m)
    if filt: out = [f for f in out if filt(f)]
    return out
