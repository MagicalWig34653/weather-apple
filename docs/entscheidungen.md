# Entscheidungen (kurze ADRs)

Ausführlicher Produktumfang: `docs/decisions.md`. Hier nur knappe Einzelentscheidungen.

## 2026-12-15 Live-Activity-Token trotz unbekannter Fähigkeit registrieren
- Entscheidung: `receivedActivityToken` lädt die Server-Fähigkeit nach, wenn sie `.unknown` ist, bevor synchronisiert wird.
- Grund: Nach Hintergrundstart (Push-to-Start) oder fehlgeschlagenem Statusabruf übersprang `syncActivities` den Token bis zum nächsten Vordergrund; der Server konnte der Activity keine Updates senden (Feedback Build 65, Karte F2EF8B0C).

## 2026-12-25 Ortssuche: Treffer oben, „nichts gefunden“ ist kein Ausfall (Karte 31CDDABE)
- Entscheidung: `PlaceSearchMessage` (in `PlacesSheet.swift`) liefert für beide Suchen den Text; `MKError.placemarkNotFound` heißt „Keine passenden Orte gefunden.“. Suchstatus und Treffer stehen im Orte-Blatt ganz oben.
- Grund: `MKLocalSearch` meldet „kein Treffer“ als Fehler; unter Orten und Regionen lagen Treffer außer Sicht. Die übrige Doppelung der Suche bleibt bei Karte F88C2005.

## 2026-12-25 CI: rote Tests bleiben verbindlich (Karte 31CDDABE)

Die auf dem GitHub-Runner roten Tests außerhalb der Ortssuche werden nicht übersprungen und nicht zur Warnung herabgestuft. Grund: Ob sie auch auf `main` rot sind, ist noch nicht belegt, und das Abschwächen der Prüfung braucht eine Freigabe. Unit-Tests laufen in der CI auf einem deutsch eingestellten Simulator ohne `-testLanguage`, weil die App das Argument als UI-Testlauf wertet.

## 2026-12-27 Macs gebündelt
- Entscheidung: Macs only in started runs: push and pull request run the Linux check (`linux-check (…)`), Mac jobs run on `bundle/**` (started by the shared start queue, five Macs for all repos), at night, before a release or by hand.
- Grund: Waits of up to 16 h at GitHub; nothing is merged without a green bundle run.

## 2026-12-28 Sehr große Schrift: Warnkästen weichen der offenen Legende (Karte 52D21084)

- Bei den Bedienungshilfen-Schriftgrößen stehen die Warnkästen unter dem Kopf nicht da, solange die Legende offen ist; nach dem Schließen sind sie wieder da.
- Grund: Ein Kasten ("Das Bild der Ebene ... fehlt") ließ der Legende weniger als ihre Mindesthöhe, sie ragte 36 pt über die Uhrzeit (Mac-Lauf 52285443155, iOS 27.2).
