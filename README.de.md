# Showers

Eine native Regenradar-App für Deutschland, gebaut mit SwiftUI und MapKit für iPhone, iPad und Apple Watch. Kein Konto, keine Werbung, kein Tracking.

[English version](README.md)

## Beta ausprobieren

**[Bei der Showers-Beta in TestFlight mitmachen](https://testflight.apple.com/join/qHfX4wT6)**

Apples App TestFlight installieren, dann den Link auf iPhone oder iPad öffnen. Die Plätze sind auf 15 Tester begrenzt; sind sie vergeben, nimmt der Link niemanden mehr an.

Voraussetzung ist iOS 26.0 bzw. iPadOS 26.0 oder neuer, für die Watch-App watchOS 26.0 oder neuer.

| Regenradar | Temperatur | Amtliche Warnungen |
| :---: | :---: | :---: |
| <img src="design/appstore-screenshots/iphone/1206x2622/de/01-regenradar.png" width="240" alt="Regenradar-Karte um München mit Zeitleiste"> | <img src="design/appstore-screenshots/iphone/1206x2622/de/03-temperatur.png" width="240" alt="Temperaturkarte um Hamburg"> | <img src="design/appstore-screenshots/iphone/1206x2622/de/04-warnungen.png" width="240" alt="Liste amtlicher Wetterwarnungen für Berlin"> |

## Was die App kann

- Regenradar für Deutschland auf der Karte, mit Zeitleiste aus Messung und Kurzfristvorhersage. Dazu Radar für Europa (OPERA) und die Welt (aus NOAA-Satellitendaten geschätzt).
- Kartenebenen für Luftdruck, Blitze, Wolken, Sonne, Temperatur, Taupunkt und relative Feuchte, dazu Waldflächen.
- Regenprognose für gespeicherte Orte, Ortssuche und auf Wunsch der eigene Standort.
- Amtliche Warnungen des Deutschen Wetterdienstes (DWD) im Originaltext.
- Auf Wunsch Regenhinweise für Orte und Gebiete, auch als Live Activity. Standardmäßig aus.
- Widgets für Home-Bildschirm und Sperrbildschirm, Apple-Watch-App und Komplikationen.
- Deutsch und Englisch.

Showers ist eine Beta und ersetzt keine amtlichen Warnkanäle.

## Wohin die Daten gehen

| Was | Woher bzw. wohin |
| --- | --- |
| Radarbilder und weitere Kartenebenen, aktive Warnungen | Eigener Server (`showers.linolaske.de`). Diese Anfragen enthalten keinen Ort, keine Cookies und keine Kennung. |
| Regenprognose für einen Ort (App, Widgets, Watch) | Direkt vom DWD. Der DWD sieht den abgefragten Punkt, der eigene Server nicht. |
| Radarbilder, wenn der eigene Server nicht antwortet oder seine Daten älter als 20 Minuten sind | Direkt vom DWD, der den abgefragten Kartenausschnitt sieht. |
| Legendenbilder einiger Karten | Direkt vom DWD bzw. von EUMETSAT. |
| Hintergrundkarte und Ortssuche | Apple MapKit. |
| Regenhinweise und Warnmeldungen, nur wenn eingeschaltet | Der eigene Server speichert eine zufällige Installationskennung, das Apple-Push-Token, die Einstellungen der Hinweise und das betroffene Gebiet (Rasterzelle des Radars von etwa 0,7 km, auf etwa 2 km gerundeter Gebietsmittelpunkt oder Kennungen der Warnkreise). Keine Ortsnamen. |

Wie jeder Webserver sieht jede dieser Stellen die IP-Adresse. Der Radar-Dienst führt keine Zugriffsprotokolle, der vorgeschaltete Reverse Proxy protokolliert IP-Adressen aber befristet. Gespeicherte Orte und ihre Namen bleiben auf dem Gerät. Zusätzlich gibt es eine standardmäßig ausgeschaltete Kopplung zur Betreiber-Diagnose, beschrieben in der vollständigen [Datenschutzerklärung](https://showers.linolaske.de/datenschutz).

Der Servercode liegt in [weather-backend](https://github.com/MagicalWig34653/weather-backend).

## Projekt öffnen und prüfen

Voraussetzungen: Xcode 27.1 mit iOS-Simulator und [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.46.0. Die folgenden Befehle werden im Repository-Verzeichnis ausgeführt:

```sh
xcodegen generate
open Weather.xcodeproj
```

Das generierte Xcode-Projekt ist eingecheckt; nach Änderungen an `project.yml` erneut generieren. Projekt und Swift-Module heißen weiterhin `Weather`. Simulator-Build ohne Signing:

```sh
xcodebuild -project Weather.xcodeproj -scheme Weather \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/weather-derived CODE_SIGNING_ALLOWED=NO build
```

Unit- und UI-Tests auf einem installierten iPhone-18-Pro-Simulator (bei anderem Simulator dessen Namen einsetzen):

```sh
xcodebuild -project Weather.xcodeproj -scheme Weather \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -derivedDataPath /tmp/weather-derived CODE_SIGNING_ALLOWED=NO test
```

Keine Signing-Dateien oder lokalen Pfade committen; Signierung siehe [Signing-Status](docs/signing.md). Lokalisierung: `tools/check_l10n.sh` muss vor jedem Commit mit Text- oder Oberflächenänderung Exit 0 liefern (Ausnahmen in `tools/l10n_allow.txt`). Screenshots: [docs/appstore-screenshots.md](docs/appstore-screenshots.md).

## Dokumentation

- [Arbeitsstand und nächste Schritte](docs/status.md)
- [Entwicklungsplan](docs/plan.md) und [Entscheidungen](docs/decisions.md)
- [DWD-Datenvertrag und Grenzen](docs/data-contract.md)
- [Ursprüngliches Konzept](docs/concept-v2.md)
- [GitHub-Pages-Dokumentation](docs/pages.md)
- [Anweisungen für Agents](AGENTS.md), [Claude Code](CLAUDE.md)

## Datenquellen

Deutscher Wetterdienst (DWD), EUMETSAT, EUMETNET OPERA, NOAA und ESA WorldCover 2021. Für die Daten gelten die Lizenzen der Anbieter; die App nennt sie hinter dem Info-Knopf.

## Lizenz

[GNU Affero General Public License v3.0](LICENSE).
