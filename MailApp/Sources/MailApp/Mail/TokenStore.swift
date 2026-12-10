import Foundation

/// Verwaltet OAuth-Tokens pro Konto im Keychain und erneuert sie automatisch.
@MainActor
enum TokenStore {
    private static func key(_ kind: String, _ id: UUID) -> String { "\(kind).\(id)" }

    static func store(_ t: OAuthService.Tokens, for id: UUID) {
        Keychain.save(t.access_token, for: key("access", id))
        if let r = t.refresh_token { Keychain.save(r, for: key("refresh", id)) }
        // 60 s Puffer, damit der Token nicht mitten im Abruf abläuft
        let expiry = Date().addingTimeInterval(TimeInterval(t.expires_in - 60))
        Keychain.save(String(expiry.timeIntervalSince1970), for: key("expiry", id))
    }

    /// Gültiger Access-Token; erneuert ihn bei Bedarf mit dem Refresh-Token.
    /// Wirft `needsReauth`, wenn der Refresh-Token abgelaufen ist (Google-Testmodus: nach 7 Tagen).
    static func validAccessToken(for account: Account) async throws -> String {
        let id = account.id
        if let token = Keychain.load(key("access", id)),
           let exp = Keychain.load(key("expiry", id)).flatMap(Double.init),
           Date().timeIntervalSince1970 < exp {
            return token
        }
        guard let config = account.provider.oauth,
              let refresh = Keychain.load(key("refresh", id)) else { throw TokenError.needsReauth }
        do {
            var t = try await OAuthService().refresh(config: config, refreshToken: refresh)
            if t.refresh_token == nil { t.refresh_token = refresh }   // Google schickt keinen neuen mit
            store(t, for: id)
            return t.access_token
        } catch {
            throw TokenError.needsReauth
        }
    }

    static func remove(for id: UUID) {
        for k in ["access", "refresh", "expiry"] { Keychain.delete(key(k, id)) }
    }

    enum TokenError: Error { case needsReauth }
}
