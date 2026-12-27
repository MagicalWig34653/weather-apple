# Showers

A native rain radar app for Germany, built with SwiftUI and MapKit for iPhone, iPad and Apple Watch. No account, no ads, no tracking.

[Deutsche Fassung](README.de.md)

## Try the beta

**[Join the Showers beta on TestFlight](https://testflight.apple.com/join/qHfX4wT6)**

Install Apple's TestFlight app, then open the link on your iPhone or iPad. Places are limited to 15 testers; once they are taken, the link no longer accepts new ones.

Requires iOS 26.0 or iPadOS 26.0 or later; the watch app requires watchOS 26.0 or later.

| Rain radar | Temperature | Official warnings |
| :---: | :---: | :---: |
| <img src="design/appstore-screenshots/iphone/1206x2622/en/01-regenradar.png" width="240" alt="Rain radar map around Munich with a timeline"> | <img src="design/appstore-screenshots/iphone/1206x2622/en/03-temperatur.png" width="240" alt="Temperature map around Hamburg"> | <img src="design/appstore-screenshots/iphone/1206x2622/en/04-warnungen.png" width="240" alt="List of official weather warnings for Berlin"> |

## What it does

- Rain radar for Germany on a map, with a timeline of measurements and short-term forecast. Europe (OPERA) and world radar (estimated from NOAA satellite data) are available too.
- Map layers for air pressure, lightning, clouds, sun, temperature, dew point and humidity, plus forest areas.
- Rain forecast for saved places, place search, and optionally your current location.
- Official warnings from the German weather service (DWD), shown in their original German wording.
- Optional rain alerts for places and regions, including Live Activities. Off by default.
- Home Screen and Lock Screen widgets, an Apple Watch app and complications.
- English and German.

Showers is a beta and does not replace official warning channels.

## Where your data goes

| What | Where it comes from or goes to |
| --- | --- |
| Radar images and other map layers, active warnings | Our own server (`showers.linolaske.de`). These requests carry no location, cookies or identifier. |
| Rain forecast for a place (app, widgets, watch) | Directly from the DWD. The DWD sees the requested point. Our server does not. |
| Radar images when our server does not answer or its data is older than 20 minutes | Directly from the DWD, which sees the map area requested. |
| Some map legends | Directly from the DWD or EUMETSAT. |
| Base map and place search | Apple MapKit. |
| Rain and warning alerts, only if you switch them on | Our server stores a random installation ID, the Apple push token, your alert settings and the area concerned (a radar grid cell of about 0.7 km, a region center rounded to about 2 km, or warning district IDs). No place names. |

Like any web server, each of these sees your IP address. Our radar service keeps no access logs, but the reverse proxy in front of it logs IP addresses for a limited time. Saved places and their names stay on your device. There is also an operator diagnostics pairing, off by default, described in the full [privacy policy](https://showers.linolaske.de/datenschutz) (German).

The server code lives in [weather-backend](https://github.com/MagicalWig34653/weather-backend).

## Build it yourself

You need Xcode 27.1 with an iOS Simulator and [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.46.0.

```sh
xcodegen generate
xcodebuild -project Weather.xcodeproj -scheme Weather \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/weather-derived CODE_SIGNING_ALLOWED=NO build
```

The project and Swift modules are still called `Weather`. Tests, localization checks and project documents (in German) are described in [README.de.md](README.de.md).

## Data sources

Deutscher Wetterdienst (DWD), EUMETSAT, EUMETNET OPERA, NOAA and ESA WorldCover 2021. The data keeps the licenses of its providers; the app lists them under its info button.

## License

[GNU Affero General Public License v3.0](LICENSE).
