import Foundation

enum Security { case ssl, startTLS }
enum AuthMethod { case password, oauth2 }

struct ServerConfig {
    let host: String
    let port: Int
    let security: Security
}

/// Voreinstellungen für die vier Anbieter.
enum MailProvider: String, CaseIterable, Identifiable, Codable {
    case gmail, strato, gmx, hotmail
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .gmail: "Gmail"
        case .strato: "Strato"
        case .gmx: "GMX"
        case .hotmail: "Hotmail / Outlook.com"
        }
    }

    var imap: ServerConfig {
        switch self {
        case .gmail:   ServerConfig(host: "imap.gmail.com", port: 993, security: .ssl)
        case .strato:  ServerConfig(host: "imap.strato.de", port: 993, security: .ssl)
        case .gmx:     ServerConfig(host: "imap.gmx.net", port: 993, security: .ssl)
        case .hotmail: ServerConfig(host: "outlook.office365.com", port: 993, security: .ssl)
        }
    }

    var smtp: ServerConfig {
        switch self {
        case .gmail:   ServerConfig(host: "smtp.gmail.com", port: 465, security: .ssl)
        case .strato:  ServerConfig(host: "smtp.strato.de", port: 465, security: .ssl)
        case .gmx:     ServerConfig(host: "mail.gmx.net", port: 465, security: .ssl)
        case .hotmail: ServerConfig(host: "smtp-mail.outlook.com", port: 587, security: .startTLS)
        }
    }

    /// Gmail und Hotmail verlangen OAuth2; Strato und GMX funktionieren mit Passwort.
    var auth: AuthMethod {
        switch self {
        case .gmail, .hotmail: .oauth2
        case .strato, .gmx: .password
        }
    }

    var setupHint: String {
        switch self {
        case .gmail: "Anmeldung über Google. Im Testmodus muss die Adresse als Testnutzer eingetragen sein; nach 7 Tagen ist eine neue Anmeldung nötig."
        case .strato: "Mailadresse und Passwort. Bei eigener Domain: Postfach-Passwort aus dem Strato-Kundenservice."
        case .gmx: "In GMX unter Einstellungen > POP3/IMAP Abruf per IMAP erlauben. Evtl. App-Passwort nötig."
        case .hotmail: "Anmeldung über Microsoft (OAuth). Passwort-Login ist bei Microsoft abgeschaltet."
        }
    }

    /// OAuth-Parameter (Client-ID selbst bei Google/Microsoft registrieren!).
    var oauth: OAuthConfig? {
        switch self {
        case .gmail:
            OAuthConfig(
                authorizeURL: "https://accounts.google.com/o/oauth2/v2/auth",
                tokenURL: "https://oauth2.googleapis.com/token",
                // iOS-Client aus der Google Cloud Console, z. B. "123-abc.apps.googleusercontent.com"
                clientID: GoogleOAuth.clientID,
                // Umgedrehte Client-ID als URL-Schema (auch in Info.plist > URL Types eintragen)
                redirectURI: GoogleOAuth.redirectURI,
                scopes: ["https://mail.google.com/"])
        case .hotmail:
            OAuthConfig(
                authorizeURL: "https://login.microsoftonline.com/common/oauth2/v2.0/authorize",
                tokenURL: "https://login.microsoftonline.com/common/oauth2/v2.0/token",
                clientID: "DEINE_AZURE_APP_CLIENT_ID",
                redirectURI: "msauth.com.example.mailapp://auth",
                scopes: ["https://outlook.office.com/IMAP.AccessAsUser.All",
                         "https://outlook.office.com/SMTP.Send", "offline_access"])
        default: nil
        }
    }
}

struct OAuthConfig {
    let authorizeURL: String
    let tokenURL: String
    let clientID: String
    let redirectURI: String
    let scopes: [String]
}

/// Hier die Google-Client-ID eintragen. Der Rest wird daraus abgeleitet.
enum GoogleOAuth {
    static let clientID = "DEINE_ID.apps.googleusercontent.com"
    static var reversedClientID: String {
        clientID.split(separator: ".").reversed().joined(separator: ".")
    }
    static var redirectURI: String { "\(reversedClientID):/oauth2redirect" }
}
