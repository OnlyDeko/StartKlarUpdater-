import Foundation
import SwiftData

@Model
final class Account {
    @Attribute(.unique) var id: UUID
    var email: String
    var displayName: String
    var providerRaw: String
    @Relationship(deleteRule: .cascade) var folders: [Folder] = []

    var provider: MailProvider { MailProvider(rawValue: providerRaw) ?? .gmail }

    init(email: String, displayName: String, provider: MailProvider) {
        self.id = UUID()
        self.email = email
        self.displayName = displayName
        self.providerRaw = provider.rawValue
    }
}

@Model
final class Folder {
    var name: String          // z. B. "INBOX"
    var uidValidity: Int = 0  // ändert sich -> lokalen Cache verwerfen
    var lastSyncedUID: Int = 0
    var account: Account?
    @Relationship(deleteRule: .cascade) var messages: [Message] = []
    init(name: String) { self.name = name }
}

@Model
final class Message {
    var uid: Int
    var subject: String
    var from: String
    var date: Date
    var preview: String
    var bodyHTML: String?
    var isRead: Bool
    var folder: Folder?
    init(uid: Int, subject: String, from: String, date: Date, preview: String, isRead: Bool) {
        self.uid = uid; self.subject = subject; self.from = from
        self.date = date; self.preview = preview; self.isRead = isRead
    }
}
