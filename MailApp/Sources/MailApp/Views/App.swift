import SwiftUI
import SwiftData

@main
struct MailApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
            .modelContainer(for: [Account.self, Folder.self, Message.self])
    }
}

struct RootView: View {
    @Query private var accounts: [Account]
    @State private var adding = false

    var body: some View {
        NavigationSplitView {
            List {
                Section("Konten") {
                    ForEach(accounts) { a in
                        NavigationLink(a.email) { InboxView(account: a) }
                    }
                }
            }
            .toolbar { Button("Konto hinzufügen", systemImage: "plus") { adding = true } }
        } detail: { Text("Konto wählen") }
        .sheet(isPresented: $adding) { AddAccountView() }
    }
}

struct InboxView: View {
    let account: Account
    var body: some View {
        let inbox = account.folders.first { $0.name == "INBOX" }
        List((inbox?.messages ?? []).sorted { $0.date > $1.date }) { m in
            VStack(alignment: .leading) {
                Text(m.from).font(m.isRead ? .body : .headline)
                Text(m.subject)
            }
        }
        .navigationTitle(account.email)
    }
}

struct AddAccountView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var provider: MailProvider = .gmail
    @State private var email = ""
    @State private var password = ""
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Picker("Anbieter", selection: $provider) {
                    ForEach(MailProvider.allCases) { Text($0.displayName).tag($0) }
                }
                TextField("E-Mail", text: $email)
                    .textInputAutocapitalization(.never).keyboardType(.emailAddress)
                if provider.auth == .password {
                    SecureField("Passwort", text: $password)
                }
                Text(provider.setupHint).font(.footnote).foregroundStyle(.secondary)
                if let error { Text(error).foregroundStyle(.red).font(.footnote) }
            }
            .navigationTitle("Konto hinzufügen")
            .disabled(busy)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(provider.auth == .oauth2 ? "Bei \(provider.displayName) anmelden" : "Speichern") {
                        Task { await save() }
                    }
                    .disabled(email.isEmpty || (provider.auth == .password && password.isEmpty))
                }
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
            }
        }
    }

    private func save() async {
        busy = true; defer { busy = false }
        let account = Account(email: email, displayName: email, provider: provider)
        switch provider.auth {
        case .password:
            Keychain.save(password, for: "pw.\(account.id)")
        case .oauth2:
            guard let config = provider.oauth else { return }
            do {
                // Öffnet die Google/Microsoft-Anmeldeseite wie bei Outlook
                let tokens = try await OAuthService().signIn(config: config)
                TokenStore.store(tokens, for: account.id)
            } catch {
                self.error = "Anmeldung fehlgeschlagen: \(error.localizedDescription)"
                return
            }
        }
        context.insert(account)
        try? context.save()
        dismiss()
    }
}
