# MailApp – Multi-Account-Mail für iOS (Grundgerüst)

Anbieter: Gmail, Strato, GMX, Hotmail/Outlook.com. SwiftUI + SwiftData, iOS 17+.

## Einrichten
1. In Xcode: neues iOS-App-Projekt (SwiftUI, SwiftData), die Dateien aus `Sources/MailApp` hinein kopieren.
2. IMAP/SMTP-Bibliothek per Swift Package Manager hinzufügen (MailCore2 oder SwiftMail) und `StubMailClient` durch eine echte Implementierung des `MailClient`-Protokolls ersetzen.
3. OAuth-Apps registrieren und Client-IDs in `MailProvider.oauth` eintragen:
   - Google Cloud Console (iOS-Client, Scope `https://mail.google.com/` -> Google-Verifizierung nötig für Veröffentlichung)
   - Microsoft Entra / Azure (Mobile-App, `IMAP.AccessAsUser.All`, `SMTP.Send`, `offline_access`)
   - URL-Scheme der Redirect-URIs in Info.plist eintragen.

## Gmail-Anmeldung (wie bei Outlook), internes TestFlight
1. console.cloud.google.com: Projekt anlegen, **Gmail API** aktivieren.
2. OAuth-Zustimmungsbildschirm: Typ „Extern“, Status „Testing“, Scope `https://mail.google.com/`, Tester-Adressen als **Testnutzer** eintragen (max. 100).
3. Anmeldedaten > OAuth-Client-ID > Typ **iOS**, Bundle-ID der App angeben.
4. Client-ID in `GoogleOAuth.clientID` (MailProvider.swift) eintragen.
5. Xcode > Target > Info > URL Types: neues Schema = umgedrehte Client-ID (`com.googleusercontent.apps.DEINE_ID`).

Hinweis: Im Testmodus laufen die Tokens nach 7 Tagen ab. Die App merkt das (`SyncService.needsReauth`) und der Nutzer meldet sich erneut an.

## Serverdaten
| Anbieter | IMAP | SMTP | Login |
|---|---|---|---|
| Gmail | imap.gmail.com:993 SSL | smtp.gmail.com:465 SSL | OAuth2 (Google-Anmeldung) |
| Strato | imap.strato.de:993 SSL | smtp.strato.de:465 SSL | Passwort |
| GMX | imap.gmx.net:993 SSL | mail.gmx.net:465 SSL | Passwort (IMAP in GMX aktivieren) |
| Hotmail | outlook.office365.com:993 SSL | smtp-mail.outlook.com:587 STARTTLS | OAuth2 |

## Nächste Schritte
- Echten `MailClient` implementieren, Token-Refresh in `SyncService`
- HTML-Anzeige mit `WKWebView` (Remote-Inhalte blockieren)
- Push: eigener Server mit IMAP-IDLE + APNs; vorerst `BGAppRefreshTask` zum Abrufen
- Verfassen, Anhänge, Suche, Löschen/Verschieben
