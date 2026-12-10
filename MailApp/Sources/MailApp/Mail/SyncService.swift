import Foundation
import SwiftData

/// Holt neue Header je Konto/Ordner und schreibt sie in SwiftData.
@MainActor
final class SyncService {
    let context: ModelContext
    let makeClient: () -> MailClient
    init(context: ModelContext, makeClient: @escaping () -> MailClient = { StubMailClient() }) {
        self.context = context; self.makeClient = makeClient
    }

    /// Konten, bei denen sich der Nutzer neu anmelden muss (z. B. Google-Token nach 7 Tagen abgelaufen).
    private(set) var needsReauth: Set<UUID> = []

    func credential(for account: Account) async throws -> Credential? {
        switch account.provider.auth {
        case .password:
            return Keychain.load("pw.\(account.id)").map(Credential.password)
        case .oauth2:
            return .oauthAccessToken(try await TokenStore.validAccessToken(for: account))
        }
    }

    func sync(_ account: Account) async throws {
        let cred: Credential
        do {
            guard let c = try await credential(for: account) else { return }
            cred = c
            needsReauth.remove(account.id)
        } catch TokenStore.TokenError.needsReauth {
            needsReauth.insert(account.id)
            return
        }
        let client = makeClient()
        try await client.connect(imap: account.provider.imap, user: account.email, credential: cred)
        for name in try await client.listFolders() {
            let folder = account.folders.first { $0.name == name } ?? {
                let f = Folder(name: name); f.account = account; context.insert(f); return f }()
            let headers = try await client.fetchHeaders(folder: name, sinceUID: folder.lastSyncedUID)
            for h in headers {
                let m = Message(uid: h.uid, subject: h.subject, from: h.from, date: h.date, preview: "", isRead: h.isRead)
                m.folder = folder; context.insert(m)
                folder.lastSyncedUID = max(folder.lastSyncedUID, h.uid)
            }
        }
        try context.save()
    }

    /// Alle Konten parallel abrufen.
    func syncAll() async {
        let accounts = (try? context.fetch(FetchDescriptor<Account>())) ?? []
        for a in accounts { try? await sync(a) }
    }
}
