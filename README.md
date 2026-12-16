# CBAS – Craphunts Blacklisted Addon Suite

WoW-Forever-Addon (Midnight-Client, Interface 16001). Befehl im Spiel: `/crap`

| Ansicht | Inhalt |
|---|---|
| **Cockpit** | Übersicht: Jetzt-Streifen, die wichtigsten Hinweise (Mitspieler, AH, Update, Layer) und der Tracker heute / diese Woche (Raid-IDs, AH, Scans, eigene Aufgaben) · **Erholtbonus** der Twinks (ohne Stufe 60, Bankchars ausblendbar) · **Lorenhall Reals** · **Features** (alle Zusatz-Funktionen als Karten mit Schalter) · **Gildenfenster erweitert** (Berufe, Tooltip, CBAS-Gildenliste mit Berufe-Filter) |
| **GScout** | Gildendatenbank: Rekrutierung, Loot-System, Leistungswert, Layer, Leistungskurve · Ansicht „Gildenlose“ |
| **Geierwacht** | Passt der Bedarf-Wurf zu Klasse und Spec? Main-/Offspec, Runs |
| **Can I have it** | Offspec-Teile fair bekommen: Rat bei jedem Drop (wer braucht es als Mainspec?) und höfliche, fertige Texte |
| **Flipper** | AH- und Händler-Flips mit Auctionator/TSM: Autopilot-Taste, 2h-Modus, Lager & Einstellen, Sniper, Preiswache (eigene Höchstpreise), Verlauf/Prognose, Claude-Tipps |
| **Mage-Dienste** | Portale, Wasser & Essen verkaufen: Kunden aus dem Chat, Autopilot-Taste (anschreiben, einladen, handeln, Portal), Vorrat, Preise |
| Chat | Länderflaggen vor Spielernamen: `[Gruppe] 🇩🇪 Name`, Englisch als EN |
| Gruppensuche | CBAS-Infos zu jedem Suchergebnis (Blizzard & LFGForever): Sprache, Gilde, Leistung, Geier-Warnungen · Warn-Symbole direkt in der Ergebnisliste |
| Einstellungen | nach Bereichen sortiert, Version & Download-Link · Minimap-Knopf |

## Module (seit 2.61.0)
CBAS ist in einen Kern und einzelne Addons aufgeteilt. Alle stecken in einer Zip; unter AddOns kann man abschalten, was man nicht braucht. Daten und Einstellungen liegen im Kern.

| Addon | Inhalt |
|---|---|
| `CBAS` | Kern (immer an): Fenster, Layer, Einstellungen, Minimap (Tooltip listet die Module), `/crap`, Datensammlung |
| `CBAS_Cockpit` | Cockpit: Übersicht (Hinweise + Tracker), Erholtbonus (Twinks, ohne 60/Bankchars), Lorenhall Reals, Features, Gildenfenster erweitert. Hinweise melden die Module mit `ns.CockpitRow(fn)` an |
| `CBAS_GScout` | Gilden-Datenbank, Spieler/Gildenlose, Leistungskurve |
| `CBAS_Geierwacht` | Loot-Kontrolle, Can I have it |
| `CBAS_Chat` | Länderflaggen, Gruppensuche-Infos |
| `CBAS_Flipper` | Flipper, Sniper, Preiswache, Gewinn, Kisten |
| `CBAS_Mage` | Mage-Dienste |
| `CBAS_Klassen` | Klassen-Basis: Werte, Skillung, BiS-Mechanik (`TK.ROLES`, `TK.BIS_ROLE`, `TK.UpgradePlan`), Ausrüstungs-Ansicht (`TK.UI.NewGear`), Dashboard-Bausteine (`TK.Dash:BuildCommon`), Consumables, Verzauberungen |
| `CBAS_Warri` | Krieger: Tank, Fury, Kampftafel, Overlay, Pre-BiS-Listen, Fury-Coach mit Kampf-Analyse (braucht `CBAS_Klassen`) |
| `CBAS_Jaeger` | Jäger: Dashboard, Leveln, Tipps, Pre-BiS-Liste (braucht `CBAS_Klassen`) |
| `CBAS_PvP` | Rang, Ehre, Field of Honor |
| `CBAS_Titel` | Alle Titel in Forever nach Herkunft (Berufe, PvP, Ruf, Welt, Schlachtzüge, Vermächtnis), mit Stand je Char; Klick = tragen |
| `CBAS_Raid` | Beute-Verteilung als Grafik (Raids + Dungeons) · Buff-Erinnerung (fehlende Klassen-Buffs, per Klick in Raid-/Gruppenchat) · Softres.it-Liste (automatisch aus Gargul oder CSV einfügen), Würfe mit SR-Abgleich, Beute, Consumables aller Mitspieler – gespeichert je Raid · Onyxia: Deep Breath als Strich auf der Minimap (`/crap raid ony test`) |
| `CBAS_Mara` | Maraudon-Goldfarm für Krieger: Coach, Nächste Taste, Mob-Tooltip, Bereit-Check, Auswertung |
| `CBAS_Leistung` | Welche Addons bremsen (Profiler, Ruckler, Speicher) |

Neue Klasse/Spec: eigenes Addon mit `## Dependencies: CBAS, CBAS_Klassen`, Rolle in `TK.ROLES[rolle]`, Liste in `TK.BIS_ROLE[rolle]`, Skillung in `TK.CLASS_SPECS[KLASSE]`, Verzauberungen in `TK.ENCH_REC[rolle]` und Consumables in `TK.Cons.LIST[rolle]` anmelden (`TK = CBAS.Klassen`; `CBAS_Klassen` selbst kennt keine Klasse), Ausrüstung über `TK.UI.NewGear(rolle)` + `TK.UI.GEARS`, Dashboard über `TK.Dash:BuildCommon` (Vorbild: `CBAS_Jaeger`). Ein Hinweis im Cockpit: `ns.CockpitRow(fn)`, eine Karte unter Cockpit › Features: `ns.Feature({ id, group, name, icon, desc, get, set, more })`. Module holen sich den Kern über die globale Tabelle `CBAS` (`local ns = _G.CBAS`) und stehen mit `## Dependencies: CBAS` in ihrer toc. Befehle für ausgeschaltete Module sagen, welches Addon fehlt (`/crap module`).

## Download & Installation
1. **[⬇ CBAS.zip herunterladen](https://github.com/Gastpilot/CBAS/releases/latest/download/CBAS.zip)** (immer die neueste Version).
2. Entpacken nach `World of Warcraft\_forever_\Interface\AddOns\`.
   Danach gibt es dort `CBAS` und die Modul-Ordner `CBAS_Flipper`, `CBAS_GScout` usw.
3. WoW neu starten, im Spiel `/crap`.

> ⚠️ Nicht „Code → Download ZIP“ benutzen. Dabei hängt GitHub „-main“ an den Ordnernamen, und WoW lädt das Addon dann nicht.
> Wer es trotzdem so gemacht hat: aus `CBAS-main` nur den inneren Ordner `CBAS` nach `AddOns` kopieren.

Ausführliche Anleitung: [CBAS/LIESMICH.txt](CBAS/LIESMICH.txt) · Alle Versionen: [Releases](https://github.com/Gastpilot/CBAS/releases)

## Aufbau des Codes
| Ordner | Inhalt |
|---|---|
| `CBAS/Core/` | Datenbank, Parser, Leistungswert, Austausch, Inspizieren, Layer, Version |
| `CBAS/UI/` | Theme (Farben, Knöpfe, Schalter), Fenster je Modul (Reiter für Unteransichten, Modulliste am Minimap-Knopf), Einstellungen, Minimap-Knopf |
| `CBAS/Core/Slash.lua` | alle `/crap`-Befehle, prüft, ob das Modul an ist |
| `CBAS_*/` | die Module, je ein eigenes Addon mit eigener toc |
| `CBAS/Flags/`, `CBAS/Media/` | Bilder (erzeugt mit `tools/make_flags.py`, `tools/make_unicorn.py`) |

Tests: `pip install lupa --break-system-packages`, dann `bash tests/run.sh`. Die Ladereihenfolge aller tocs steht in `tests/toc.py`; `test67` prüft den Kern allein und jede Kombination „alles außer einem Modul“.

## Grundregeln
- **Leichtgewichtig:** Werte zwischenspeichern statt neu rechnen, Listen nur bei offenem Fenster und gedrosselt aufbauen, keine unbegrenzt wachsenden Tabellen, Aufräumen beim Einloggen.
- **Blizzard-konform:** Kaufen und Einstellen immer nur per Tastendruck, keine Klick-Programme, Nachnahme wird nie bezahlt.

## Claude-Tipps
`tools/gen_tips.py` liest `WTF/Account/<Account>/SavedVariables/Auctionator.lua` und schreibt `CBAS/ClaudeTips.lua`:

```
python3 tools/gen_tips.py <Pfad>/Auctionator.lua CBAS/ClaudeTips.lua [neueste-Version]
```

## Update-Hinweis im Spiel
Einstellungen > Allgemein zeigt die installierte Version und den Download-Link. Neue Versionen erfährt CBAS von anderen CBAS-Spielern in Gilde und Gruppe (unsichtbare Addon-Nachricht `CBASv`, höchstens alle 5 Min., nicht in Instanzen) und aus der Tipp-Datei.

**Release-Ablauf:**
1. `ns.VERSION` in `Core/Core.lua`, `## Version` in `CBAS.toc` und die Kopfzeile in `LIESMICH.txt` hochzählen.
2. Ein Release `vX.Y.Z` veröffentlichen. Die `CBAS.zip` baut GitHub dann selbst (`.github/workflows/release.yml`).

Benötigt `pip install lupa cbor2`. Die erzeugte Datei enthält deine Marktdaten. Im Repo liegt nur eine leere Vorlage.
