# Entscheidungen (kurze ADRs)

Ausführliche Fassung und ältere Beschlüsse: [decisions.md](decisions.md). Hier je Eintrag Datum, Entscheidung, Grund.

- **8.11.2026, Messwert nur mit nativer Skala:** Wertabfrage auf Temperatur/Taupunkt/Feuchte nur bei `source == icon_d2` mit passender Skala, sonst kein erratenes Raster (fail-closed). Grund: kein Messwert aus unbekannten Farben.
- **7.12.2026, Wert am Fokuspunkt weiter nur aus dem Bild, keine DWD-Punktabfrage (Karte 953FF375, Frage F5666161):** Die Abfrage beim DWD ist wieder ausgebaut. Grund: Lino: „Das Feature gab es doch schon in den letzten Builds“; der alte Weg (Skala und Bild, `98ab1ae`) lebt, seit der Server wieder ICON-D2 liefert. Im Ersatzfall (`wms` ohne Skala) setzt Tippen den Punkt und sagt „Gerade kein Wert“; damit gilt „kein Netz, kein Standort“ unverändert.
