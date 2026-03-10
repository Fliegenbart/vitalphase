# VitalPhase Launch TODO

## Must
- Echte Supabase-Anbindung in [AppServices.swift](/Users/davidwegener/Desktop/neue-apps/Vitalphase/VitalPhase/VitalPhase/Services/AppServices.swift) umsetzen, inklusive produktivem Session-Restore, Magic Link und Apple Sign-In.
- Produktionswerte fuer `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `MONTHLY_PRODUCT_ID` und `YEARLY_PRODUCT_ID` in [Info.plist](/Users/davidwegener/Desktop/neue-apps/Vitalphase/VitalPhase/VitalPhase/Info.plist) eintragen.
- Supabase-Tabellen, Row-Level-Security und Sync fuer `UserProfile`, `DailyLog`, `MealEntry`, `SymptomEntry`, `SupplementEntry`, `ReminderPreference` und `SubscriptionEntitlement` produktiv aufsetzen.
- In-App-Purchase Produkte in App Store Connect anlegen und Kauf, Restore und Ablauf mit echten Sandbox-Accounts testen.
- Account-Loeschung in der App einbauen, inklusive Server-Loeschung oder sauberem Anonymisieren der Nutzerdaten.
- Datenschutzseite und Support-Seite veroeffentlichen und die URLs in App Store Connect eintragen.
- App Privacy / Nutrition Label in App Store Connect korrekt ausfuellen.
- Produkttexte auf Wellness/Lifestyle pruefen: keine Diagnose-, Therapie- oder Heilungsversprechen.
- App-Icon, Accent/Brand-Assets und finalen App-Namen sauber in ein Asset Catalog ueberfuehren.
- Auf echten iPhones testen: Login, Reminder, Kauf, Restore, Logout, Offline-Erfassung, spaeterer Sync.
- TestFlight Build hochladen und vor App-Review mindestens eine interne Testrunde abschliessen.

## Should
- In [VitalPhaseStore.swift](/Users/davidwegener/Desktop/neue-apps/Vitalphase/VitalPhase/VitalPhase/App/VitalPhaseStore.swift) die lokalen Dev-Fallbacks fuer Auth und Premium deutlich von produktiver Logik trennen.
- Einen echten Paywall-Flow mit finalen Preisen, Abo-Vorteilen und Restore-Button textlich finalisieren.
- Einen Verlauf-/Insights-Screen fuer Premium fertigbauen, damit das Abo im Review klar nachvollziehbar ist.
- Fehlerbilder fuer Netzwerk, leere Suche, Sync-Konflikte und abgelaufene Sessions UX-seitig ausarbeiten.
- Reminder-Einstellungen robuster machen: aktueller Permission-Status, Re-Enable-Hinweise, Deeplink in iOS-Einstellungen.
- Review Notes fuer Apple vorbereiten, inklusive Demo-Hinweisen fuer Login und Premium-Test.
- Export-Compliance Angaben in App Store Connect pruefen und dokumentieren.
- App-Store-Metadaten vorbereiten: Subtitle, Description, Keywords, Kategorie, Altersfreigabe.
- Screenshots fuer die iPhone-Groessen erstellen, die du im Store nutzen willst.

## Nice
- Onboarding fuer Phase, Ziele und App-Nutzen ergaenzen.
- Analytics und Crash-Reporting einfuehren, sofern datenschutzseitig sauber aufgesetzt.
- Ein kleines Admin-/Ops-Dokument fuer Support-Faelle, Subscription-Probleme und Account-Loeschungen schreiben.
- Lokalisierung fuer Englisch vorbereiten, falls du spaeter ausserhalb des DACH-Raums launchen willst.
- App Preview Video fuer App Store Connect produzieren.
- HealthKit oder tiefere Insights erst nach stabilem V1-Launch evaluieren.

## Release Gate
- `xcodebuild` fuer Simulator laeuft lokal sauber.
- Ein Archive fuer Device/Release baut erfolgreich.
- TestFlight Build ist verteilt und gegen die Must-Punkte geprueft.
- App Store Connect Eintrag ist vollstaendig: Privacy Policy, Support URL, App Privacy, Screenshots, Subscription-Metadaten.
- Review Notes sind geschrieben und aktuell.
