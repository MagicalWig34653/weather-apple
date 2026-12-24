# Pflege-Runde 24.12.2026 (Auftrag f-fb2428ff)

Nur gelesen und geplant, kein Produktcode geändert. Stand `e38b56b`.

## Vorgehen und Grenzen

- Skript über alle Swift-Dateien: Deklarationen ohne Aufrufer, wortgleiche Blöcke; danach je Treffer `git grep`.
- Abläufe im eigenen Simulator (iPhone 18 Pro, iOS 27.3) mit einem Wegwerf-UI-Test und Teststubs: Einrichtung, Karte, Prognosedetails, Ebenenmenü, Warnungen, Orte, Suche, Regenhinweis-Seite, Info; hell und dunkel, Deutsch und Englisch in Teilen.
- Nicht geprüft: Gerät, Watch, Widgets, iPad, große Schrift, VoiceOver, eingeschalteter Regenhinweis (Schalter ließ sich im Wegwerf-Test nicht umlegen). Kein vollständiger Testlauf. Kein Abhängigkeitsgraph.
- `regelwerk_pruefen.py --artefakte .`: in Ordnung, nichts zu beheben.

## Lösungen und Befunde

### Aufräumen

1. **Ortssuche und Wiederholregel nur einmal** (Karte F88C2005, Vorrang 3; Risiko klein)
   - `PlacesSheet.swift:170` und `SetupWizardView.swift:321`: dieselbe Suche zweimal, im Assistenten ohne Schutz gegen veraltete Antworten.
   - `RadarBackend.swift:196` `RadarRetryPolicy` = Kopie von `Shared/Data/DWDRetryPolicy.swift`.
2. **Toten Code entfernen** (Karte 7385C3F6, Vorrang 2; Risiko klein)
   - `RadarScreen.swift:1193` `PressFeedbackButtonStyle`, `WeatherStore.swift:265` `isForecastFrame`, `RainBarChart.swift:7` `accentable`, `ScreenGlow.swift:26` `breathPeriod`, `RadarPrefetch.swift:159` `activeCount`.
   - `PushManager.swift:639` `startLiveActivityFallback` (nur ein Test ruft es).
3. **Veraltete Berichte und README-Stand** (Karte 3B3BE74E, Vorrang 1; Risiko klein)
   - `BERICHT-FIXES.md`, `P1-/P3-/P8-Handoff.md`; `P3-Handoff.md` steckt als Ressource im Testbundle; `README.md` nennt Build 12.

### Aus Nutzersicht

4. **Suche ohne Treffer meldet „nicht verfügbar“** (Karte 31CDDABE, Vorrang 3)
   - `MKLocalSearch` wirft ohne Treffer `MKErrorDomain 4` (auf dem Mac nachgestellt); beide Suchen behandeln das als Ausfall.
5. **Diagramm bei altem Datenstand unbrauchbar** (Karte E9BB2008, Vorrang 2)
   - `RadarScreen.swift:1067`: „Jetzt“-Linie mit `Date()` dehnt die Achse. Gesehen mit fester Testuhr (Wochen Abstand); bei echtem altem Cache entsprechend schwächer.
6. **Zwei falsche Hinweistexte** (Karte BC79B06F, Vorrang 1)
   - `PlacePushSettingsView.swift:88` („Zeitkritisch (oben …)“ ohne Schalter darüber), `docs-site/content/funktionen.md:8` (Standard 2 statt 6 Stunden).

## Später (ohne Karte)

- Getter, die nur Tests nutzen (z. B. `RadarLayer.backendLayers`, `offeredLayers`, `nominalStepMinutes`, `WarningPresentation.levelShort`): Entfernen hieße Tests ändern, Nutzen gering.
- `WeatherWidgetViews.swift:54/71`: kleine Wiederholung zwischen zwei Widgetgrößen.

## Große Funktion

Kein neuer Vorschlag in dieser Runde: Aus den geprüften Abläufen ergab sich keiner, und offene Funktionskarten (Warn-Push W2 bis W6, Widgets, iPad/Mac) liegen schon auf dem Board.
