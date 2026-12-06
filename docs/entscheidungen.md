# Entscheidungen (kurze ADRs)

Ausführliche Fassung und ältere Beschlüsse: [decisions.md](decisions.md). Hier je Eintrag Datum, Entscheidung, Grund.

- **8.11.2026, Messwert nur mit nativer Skala:** Wertabfrage auf Temperatur/Taupunkt/Feuchte nur bei `source == icon_d2` mit passender Skala, sonst kein erratenes Raster (fail-closed). Grund: kein Messwert aus unbekannten Farben.
- **6.12.2026, Fokuspunkt auch ohne Skala (Karte 953FF375):** Der Server liefert Temperatur seit dem Wechsel von ICON-D2 (20.11.) als `wms` ohne `scale`; Tippen auf der Karte tat danach nichts. Der Punkt wird jetzt trotzdem gesetzt (Fadenkreuz, Kapsel „Für diese Quelle kein Wert“, Knopf „Wert in Kartenmitte“ sichtbar). Es wird kein Wert geraten, der ADR vom 8.11. bleibt unberührt. Offen bei Lino: Server wieder auf ICON-D2? (Server nicht Teil dieses Auftrags.)
