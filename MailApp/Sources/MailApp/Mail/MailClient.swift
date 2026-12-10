import Foundation

struct RemoteHeader {
    let uid: Int
    let subject: String
    let from: String
    let date: Date
    let isRead: Bool
}

struct OutgoingMail {
    let to: [String]
    let subject: String
    let body: String
}

enum Credential {
    case password(String)
    case oauthAccessToken(String)   // wird per XOAUTH2 gesendet
}

/// Abstraktion über IMAP/SMTP. Konkrete Implementierung mit MailCore2 oder SwiftMail.
protocol MailClient {
    func connect(imap: ServerConfig, user: String, credential: Credential) async throws
    func listFolders() async throws -> [String]
    func fetchHeaders(folder: String, sinceUID: Int) async throws -> [RemoteHeader]
    func fetchBodyHTML(folder: String, uid: Int) async throws -> String
    func setRead(folder: String, uid: Int, read: Bool) async throws
    func delete(folder: String, uid: Int) async throws
    func send(_ mail: OutgoingMail, smtp: ServerConfig, user: String, credential: Credential) async throws
}

/// TODO: Mit MailCore2 (MCOIMAPSession / MCOSMTPSession) füllen.
/// XOAUTH2: session.authType = .xoAuth2, session.oAuth2Token = accessToken
final class StubMailClient: MailClient {
    func connect(imap: ServerConfig, user: String, credential: Credential) async throws {}
    func listFolders() async throws -> [String] { ["INBOX", "Sent", "Trash"] }
    func fetchHeaders(folder: String, sinceUID: Int) async throws -> [RemoteHeader] {
        [RemoteHeader(uid: sinceUID + 1, subject: "Testmail", from: "test@example.com",
                      date: .now, isRead: false)]
    }
    func fetchBodyHTML(folder: String, uid: Int) async throws -> String { "<p>Hallo Welt</p>" }
    func setRead(folder: String, uid: Int, read: Bool) async throws {}
    func delete(folder: String, uid: Int) async throws {}
    func send(_ mail: OutgoingMail, smtp: ServerConfig, user: String, credential: Credential) async throws {}
}
