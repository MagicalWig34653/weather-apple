# Entscheidungen (kurze ADRs)

Ausführlicher Produktumfang: `docs/decisions.md`. Hier nur knappe Einzelentscheidungen.

## 2026-12-15 Live-Activity-Token trotz unbekannter Fähigkeit registrieren
- Entscheidung: `receivedActivityToken` lädt die Server-Fähigkeit nach, wenn sie `.unknown` ist, bevor synchronisiert wird.
- Grund: Nach Hintergrundstart (Push-to-Start) oder fehlgeschlagenem Statusabruf übersprang `syncActivities` den Token bis zum nächsten Vordergrund; der Server konnte der Activity keine Updates senden (Feedback Build 65, Karte F2EF8B0C).

## 2026-12-25 Eine Ortssuche, eine Wiederholregel (Karte F88C2005)
- Entscheidung: `PlaceSearch` (in `Weather/Views/PlacesSheet.swift`) ist die einzige Ortssuche für Orte-Blatt und Einrichtung; `DWDRetryPolicy` ist die einzige Wiederholregel (auch Radar und Push).
- Grund: Die Kopien waren auseinandergelaufen (Einrichtung ohne Ladeanzeige und ohne Schutz gegen veraltete Antworten).


## 2026-12-25 Ortssuche: Treffer oben, „nichts gefunden“ ist kein Ausfall (Karte 31CDDABE)
- Entscheidung: `PlaceSearchMessage` (in `PlacesSheet.swift`) liefert für beide Suchen den Text; `MKError.placemarkNotFound` heißt „Keine passenden Orte gefunden.“. Suchstatus und Treffer stehen im Orte-Blatt ganz oben.
- Grund: `MKLocalSearch` meldet „kein Treffer“ als Fehler; unter Orten und Regionen lagen Treffer außer Sicht. Die übrige Doppelung der Suche bleibt bei Karte F88C2005.

## 2026-12-25 CI: rote Tests bleiben verbindlich (Karte 31CDDABE)

Die auf dem GitHub-Runner roten Tests außerhalb der Ortssuche werden nicht übersprungen und nicht zur Warnung herabgestuft. Grund: Ob sie auch auf `main` rot sind, ist noch nicht belegt, und das Abschwächen der Prüfung braucht eine Freigabe. Unit-Tests laufen in der CI auf einem deutsch eingestellten Simulator ohne `-testLanguage`, weil die App das Argument als UI-Testlauf wertet.
