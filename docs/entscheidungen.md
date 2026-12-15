# Entscheidungen (kurze ADRs)

Ausführlicher Produktumfang: `docs/decisions.md`. Hier nur knappe Einzelentscheidungen.

## 2026-12-15 Live-Activity-Token trotz unbekannter Fähigkeit registrieren
- Entscheidung: `receivedActivityToken` lädt die Server-Fähigkeit nach, wenn sie `.unknown` ist, bevor synchronisiert wird.
- Grund: Nach Hintergrundstart (Push-to-Start) oder fehlgeschlagenem Statusabruf übersprang `syncActivities` den Token bis zum nächsten Vordergrund; der Server konnte der Activity keine Updates senden (Feedback Build 65, Karte F2EF8B0C).
