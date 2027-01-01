# Entscheidungen (kurze ADRs)

Ausführlicher Produktumfang: `docs/decisions.md`. Hier nur knappe Einzelentscheidungen.

## 2026-12-15 Live-Activity-Token trotz unbekannter Fähigkeit registrieren
- Entscheidung: `receivedActivityToken` lädt die Server-Fähigkeit nach, wenn sie `.unknown` ist, bevor synchronisiert wird.
- Grund: Nach Hintergrundstart (Push-to-Start) oder fehlgeschlagenem Statusabruf übersprang `syncActivities` den Token bis zum nächsten Vordergrund; der Server konnte der Activity keine Updates senden (Feedback Build 65, Karte F2EF8B0C).

## 2026-12-24 Eigene Farben statt System-Cyan, -Orange und -Grau (HIG F4, Karte CA405399)
- Entscheidung: `Weather/Views/AppColors.swift` legt Aktions-, Warn-, Kleintext- und Knopffarbe mit mindestens 4,5 : 1 fest (Test `AppColorContrastTests`).
- Grund: Die Systemfarben lagen im Hellmodus bei 2,0 bis 3,4 : 1 (Prüfung 536B7008).

## 2026-12-24 Große Schrift: oberer Kartenbereich scrollt (HIG F1, Karte CA405399)
- Entscheidung: Bei den Bedienungshilfen-Größen endet der Stapel aus Kopf, Prognose und Hinweisen über der Zeit-Kapsel und scrollt; der zweite Fehlerhinweis über der Kapsel entfällt, wenn derselbe schon oben steht.
- Grund: Die Elemente lagen übereinander und unter der Statusleiste.
- Ergänzung 25.12.: Der Rollbereich ist nur so hoch wie sein Inhalt, damit die Karte darunter bedienbar bleibt.
- Offen: F2 (Kernaussage bei großer Schrift) und F3 (Messung/Vorhersage beschriften) sind sichtbare Änderungen; Bau erst nach Linos Ja zum Bild.

## 2026-12-25 CI in vier Gruppen, Deutsch und Zeitzone Berlin (Karte CA405399)
- Entscheidung: `ci.yml` testet je Gruppe auf eigenem Simulator mit `-testLanguage de -testRegion DE` und Zeitzone Europe/Berlin.
- Grund: Im englischen UTC-Runner schlugen die Tests mit deutschen Texten und festen Uhrzeiten fehl.

**25.12.2026, HIG F2/F3 (Antwort auf Frage 47C73BD2: „Ja, beide bauen“).** Bei großer Schrift zeigt die Karte die Regen-Aussage selbst statt „Prognose-details“ (der frühere Test zum Umbruch dieses Worts entfällt). Neben der Uhrzeit der Zeitleiste steht das Wort der Ebene („Messung“, „Vorhersage“, „Modell“ …), damit der Unterschied nicht nur an der Farbe hängt. „Prognose-details“ bleibt nur, solange keine Prognose vorliegt.

## 2026-12-25 Eine Ortssuche, eine Wiederholregel (Karte F88C2005)
- Entscheidung: `PlaceSearch` (in `Weather/Views/PlacesSheet.swift`) ist die einzige Ortssuche für Orte-Blatt und Einrichtung; `DWDRetryPolicy` ist die einzige Wiederholregel (auch Radar und Push).
- Grund: Die Kopien waren auseinandergelaufen (Einrichtung ohne Ladeanzeige und ohne Schutz gegen veraltete Antworten).


## 2026-12-25 Ortssuche: Treffer oben, „nichts gefunden“ ist kein Ausfall (Karte 31CDDABE)
- Entscheidung: `PlaceSearchMessage` (in `PlacesSheet.swift`) liefert für beide Suchen den Text; `MKError.placemarkNotFound` heißt „Keine passenden Orte gefunden.“. Suchstatus und Treffer stehen im Orte-Blatt ganz oben.
- Grund: `MKLocalSearch` meldet „kein Treffer“ als Fehler; unter Orten und Regionen lagen Treffer außer Sicht. Die übrige Doppelung der Suche bleibt bei Karte F88C2005.

## 2026-12-25 CI: rote Tests bleiben verbindlich (Karte 31CDDABE)

Die auf dem GitHub-Runner roten Tests außerhalb der Ortssuche werden nicht übersprungen und nicht zur Warnung herabgestuft. Grund: Ob sie auch auf `main` rot sind, ist noch nicht belegt, und das Abschwächen der Prüfung braucht eine Freigabe. Unit-Tests laufen in der CI auf einem deutsch eingestellten Simulator ohne `-testLanguage`, weil die App das Argument als UI-Testlauf wertet.

## 2026-12-27 Macs gebündelt
- Entscheidung: Macs only in started runs: push and pull request run the Linux check (`linux-check (…)`), Mac jobs run on `bundle/**` (started by the shared start queue, five Macs for all repos), at night, before a release or by hand.
- Grund: Waits of up to 16 h at GitHub; nothing is merged without a green bundle run.

## 2026-12-26 Große Schrift: nur der Text scrollt, Knöpfe als Reihe (Karte CA405399)
- Entscheidung: Bei den Bedienungshilfen-Größen scrollen nur Kopf, Prognose und Hinweise. Die runden Knöpfe stehen als Reihe darunter, die Legende darunter; darunter bleibt ein freier Kartenstreifen (`topTextMaxHeight`). Normale Schrift unverändert.
- Grund: Der Rollbereich über die ganze Karte schluckte Verschieben, Zoomen und langes Drücken; Info- und Warnungs-Knopf waren abgeschnitten (Abnahme f-04a62b03).

## 2026-12-26 Zeitstempel-Leser einmal anlegen (Karte CA405399)
- Entscheidung: `DWDRequest.date` nutzt zwei wiederverwendete `ISO8601DateFormatter`; die Grenze im Test bleibt.
- Grund: Ein Formatter je Zeitstempel machte das Lesen der Kartenliste auf dem CI-Rechner 580 bis 790 ms langsam (Grenze 500 ms, auch ohne PR #8 rot).

## 2026-12-29 Sehr große Schrift: eine Lösung für die offene Legende (Karte F88C2005)
- Entscheidung: Die obere Textspalte scrollt (PR #8, HIG F1) und lässt der offenen Legende Platz. Das Ausblenden der Warnkästen aus PR #13 (Karte 52D21084) entfällt.
- Grund: Beide lösen dasselbe Problem; beim Scrollen bleiben die Warnungen lesbar. `testScaleLegendStaysWithinPanelAboveTimePill` prüft Legende und Textspalte gegen die Zeit-Pille.

## 2026-12-26 Rote Fremd-Tests in PR #9: beheben, was Produktcode ist; sonst fragen (Karte F88C2005)
- Entscheidung: Die Zeitgrenze beim Radar-Manifest wird im Parser behoben (`DWDRequest.date` nutzt feste Formatierer), nicht durch eine höhere Grenze. Die zwei Mitteilungsdialog-Tests und die Legenden-Prüfung werden nicht abgeschwächt und der Legenden-Fix aus PR #8 wird nicht nachgebaut.
- Grund: Abschwächen braucht Freigabe (25.12.), und ein zweiter Legenden-Fix wäre eine zweite Lösung neben PR #8.

## 2026-12-29 Assistent: Ausfallmeldung der Suche ohne Karte (Karte F88C2005)
- Entscheidung: `PlaceSearch` nimmt die Ausfallmeldung entgegen; der Assistent sagt „Versuch es gleich noch einmal oder mach ohne Ort weiter.“, das Orte-Blatt verweist weiter auf die Karte.
- Grund: Im Assistenten gibt es keine Karte (Abnahme f-741228ab, Befund 3).

## 2026-12-31 Mac-Lauf: Ruhezeit nach dem Löschen und ein Aufwärmlauf (Karte F88C2005)
- Entscheidung: In `ci.yml` wartet jeder Systemdialog-Test nach `simctl erase` und Start 300 s; vor den UI-Tests der Gruppe `app` läuft `testLayoutStandard` einmal ohne Wertung. Kein Test wird übersprungen oder abgeschwächt.
- Grund: Lauf 52973132116 (`e7c059c`): direkt nach dem Löschen antwortet der Mitteilungsdienst nicht (mit 300 s lokal grün, Stand `docs/status.md`); die ersten App-Starts der ersten UI-Sitzung scheitern mit „does not have a process ID“, alle späteren laufen.

## 2027-01-01 Mac-Lauf: Systemdialog-Tests ohne Löschen des Simulators (Karte F88C2005)
- Entscheidung: Ersetzt die 300 s Ruhezeit vom 31.12. Die Systemdialog-Tests laufen auf dem eingelaufenen Simulator; vor jedem Versuch wird nur die App deinstalliert.
- Grund: Lauf 53056970265 (`909f838`): auch 5 min nach `erase` kam auf dem GitHub-Rechner kein Mitteilungsdialog. Lokal belegt: nach dem Deinstallieren erscheinen die Dialoge wieder (Erlauben und Nicht erlauben grün). Der Aufwärmlauf der Gruppe `app` bleibt (dort grün).
