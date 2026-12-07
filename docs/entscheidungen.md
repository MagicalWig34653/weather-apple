# Entscheidungen (kurze ADRs)

Ausführliche Fassung und ältere Beschlüsse: [decisions.md](decisions.md). Hier je Eintrag Datum, Entscheidung, Grund.

- **8.11.2026, Messwert nur mit nativer Skala:** Wertabfrage auf Temperatur/Taupunkt/Feuchte nur bei `source == icon_d2` mit passender Skala, sonst kein erratenes Raster (fail-closed). Grund: kein Messwert aus unbekannten Farben.
- **7.12.2026, Wert am Fokuspunkt vom DWD (Karte 953FF375):** Liefert der Server die Temperatur als `wms` ohne Skala, holt die App beim Tippen den Modellwert per `GetFeatureInfo` beim DWD (Ebene aus der Legende, Zeit und Modelllauf des gezeigten Bildes). Grund: Linos Fokuspunkt muss wieder einen Wert nennen; aus Farben wird weiterhin nichts geraten (ADR 8.11.). Abweichung vom Zusatz der P5-Entscheidung „kein Netz, kein Standort“ nur für diesen Fall: der angetippte Punkt geht an den DWD, wie schon bei der Ortsprognose (Datenschutztext in der App ergänzt). Von Lino noch nicht bestätigt.
