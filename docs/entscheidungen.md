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
