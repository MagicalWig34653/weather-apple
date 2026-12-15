# Live Activity aktualisiert nicht (Build 65, Karte F2EF8B0C) – Zwischenstand 15.12.2026

**Status 15.12. (Nachtrag):** Ursache im App-Update-Pfad belegt und behoben: `syncActivities` übersprang die Token-Registrierung, solange `liveActivitySupport == .unknown` (Hintergrundstart / Statusabruf fehlgeschlagen); Test `testActivityTokenIsRegisteredEvenWhenCapabilityIsStillUnknown` war rot, nach `refreshLiveActivitySupport()` in `receivedActivityToken` grün (912 Unit-Tests grün). Hypothese 1 (Server-Stale) bleibt offen, Server nicht angefasst. Gerätetest steht aus.

**Alter Status:** Ursache NICHT belegt, kein Fix, kein Build. Der Wortlaut des Feedbacks war nicht lesbar (Todolino-Login fehlt im Headless-Lauf); Rückfrage ans Brain erzeugt, aber nicht versendbar.

Gelesen: App `Weather/Push/RainActivityManager.swift`, `PushManager.swift` (`receivedActivityToken`, `syncActivities`), Backend `radar-rv` `PushActivity.swift` / `PushService.swift` (nur lesen).

Hypothesen (nicht per Log/Test belegt):
1. **Server-Stale:** Fernupdates tragen `stale-date` = Referenz+20 min statt Ereigniszeit; die App zeigt dann nur die Uhrzeit und ändert sie bis zum nächsten Push nicht (siehe `docs/live-activity-a.md`, Option D, Server-Änderung, nicht Teil dieses Auftrags).
2. **Token-Registrierung:** schlägt `putActivityToken` fehl (z. B. App nach Push-to-Start im Hintergrund), wird erst beim nächsten Sync/Vordergrund erneut versucht; ohne Token sendet der Server keine Updates.

Nächster Schritt: Feedback-Wortlaut klären, dann roter Test für den belegten Pfad, Fix, CI.
