import Foundation
import AuthenticationServices
import CryptoKit

/// OAuth2 mit PKCE über ASWebAuthenticationSession (Gmail, Hotmail).
@MainActor
final class OAuthService: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { ASPresentationAnchor() }

    struct Tokens: Codable { var access_token: String; var refresh_token: String?; var expires_in: Int }
    enum OAuthError: Error { case missingCode, tokenRequestFailed(String) }

    func signIn(config: OAuthConfig) async throws -> Tokens {
        let verifier = Data((0..<32).map { _ in UInt8.random(in: 0...255) }).base64URL
        let challenge = Data(SHA256.hash(data: Data(verifier.utf8))).base64URL

        var c = URLComponents(string: config.authorizeURL)!
        c.queryItems = [
            .init(name: "client_id", value: config.clientID),
            .init(name: "redirect_uri", value: config.redirectURI),
            .init(name: "response_type", value: "code"),
            .init(name: "scope", value: config.scopes.joined(separator: " ")),
            .init(name: "code_challenge", value: challenge),
            .init(name: "code_challenge_method", value: "S256"),
            .init(name: "access_type", value: "offline"),   // Google: Refresh-Token anfordern
            .init(name: "prompt", value: "consent")]
        let scheme = URL(string: config.redirectURI)!.scheme!

        let callback: URL = try await withCheckedThrowingContinuation { cont in
            let s = ASWebAuthenticationSession(url: c.url!, callbackURLScheme: scheme) { url, err in
                if let url { cont.resume(returning: url) } else { cont.resume(throwing: err ?? URLError(.cancelled)) }
            }
            s.presentationContextProvider = self
            s.prefersEphemeralWebBrowserSession = true  // erlaubt Anmeldung mit verschiedenen Google-Konten
            s.start()
        }
        guard let code = URLComponents(url: callback, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "code" })?.value else { throw OAuthError.missingCode }
        return try await token(config, ["grant_type": "authorization_code", "code": code,
                                        "code_verifier": verifier, "redirect_uri": config.redirectURI])
    }

    func refresh(config: OAuthConfig, refreshToken: String) async throws -> Tokens {
        try await token(config, ["grant_type": "refresh_token", "refresh_token": refreshToken])
    }

    private func token(_ config: OAuthConfig, _ params: [String: String]) async throws -> Tokens {
        var req = URLRequest(url: URL(string: config.tokenURL)!)
        req.httpMethod = "POST"
        var p = params; p["client_id"] = config.clientID
        req.httpBody = p.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryValueAllowed) ?? "")" }
            .joined(separator: "&").data(using: .utf8)
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw OAuthError.tokenRequestFailed(String(decoding: data, as: UTF8.self))
        }
        return try JSONDecoder().decode(Tokens.self, from: data)
    }
}

private extension CharacterSet {
    static let urlQueryValueAllowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
}

private extension Data {
    var base64URL: String {
        base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
}
