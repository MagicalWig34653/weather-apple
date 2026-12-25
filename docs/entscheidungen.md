# Entscheidungen (kurze ADRs)

Ausführlicher Produktumfang: `docs/decisions.md`. Hier nur knappe Einzelentscheidungen.

## 2026-12-15 Live-Activity-Token trotz unbekannter Fähigkeit registrieren
- Entscheidung: `receivedActivityToken` lädt die Server-Fähigkeit nach, wenn sie `.unknown` ist, bevor synchronisiert wird.
- Grund: Nach Hintergrundstart (Push-to-Start) oder fehlgeschlagenem Statusabruf übersprang `syncActivities` den Token bis zum nächsten Vordergrund; der Server konnte der Activity keine Updates senden (Feedback Build 65, Karte F2EF8B0C).

## Ältere Einträge

- **8.11.2026, Messwert nur mit nativer Skala:** Wertabfrage auf Temperatur/Taupunkt/Feuchte nur bei `source == icon_d2` mit passender Skala, sonst kein erratenes Raster (fail-closed). Grund: kein Messwert aus unbekannten Farben.
- **7.12.2026, Wert am Fokuspunkt weiter nur aus dem Bild, keine DWD-Punktabfrage (Karte 953FF375, Frage F5666161):** Die Abfrage beim DWD ist wieder ausgebaut. Grund: Lino: „Das Feature gab es doch schon in den letzten Builds“; der alte Weg (Skala und Bild, `98ab1ae`) lebt, seit der Server wieder ICON-D2 liefert. Im Ersatzfall (`wms` ohne Skala) setzt Tippen den Punkt und sagt „Gerade kein Wert“; damit gilt „kein Netz, kein Standort“ unverändert.
- **25.12.2026, Fadenkreuz-Knopf auch im Ersatzfall (Karte 953FF375):** Der Knopf steht auf jeder 2-m-Ebene, auch ohne Skala; er setzt den Punkt in der Kartenmitte und zeigt dieselbe Meldung wie das Tippen. Grund: Abnahmekriterium der Karte; vorher sah es so aus, als sei die Funktion verschwunden. Ersetzt den Testpunkt „kein Knopf, der nichts liefert“ aus PR #4.
