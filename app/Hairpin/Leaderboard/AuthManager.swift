import AuthenticationServices
import Observation

@MainActor
@Observable
final class AuthManager {
    private(set) var userId: String?
    private(set) var displayName: String?
    private(set) var isSigningIn = false
    private(set) var lastError: String?

    private var sessionToken: String? {
        didSet { sessionToken.map { Keychain.set($0, forKey: "sessionToken") } }
    }

    var isSignedIn: Bool { userId != nil && sessionToken != nil }

    init() {
        sessionToken = Keychain.get(forKey: "sessionToken")
        userId = UserDefaults.standard.string(forKey: "hairpinUserId")
        displayName = UserDefaults.standard.string(forKey: "hairpinDisplayName")
    }

    func signOut() {
        userId = nil
        displayName = nil
        sessionToken = nil
        Keychain.remove(forKey: "sessionToken")
        UserDefaults.standard.removeObject(forKey: "hairpinUserId")
        UserDefaults.standard.removeObject(forKey: "hairpinDisplayName")
    }

    /// Best-effort background sync; silently does nothing if the user hasn't signed in.
    func syncDrive(driveId: String, distanceMeters: Double, drivenAt: Date, title: String) {
        guard let sessionToken else { return }
        Task {
            try? await KarvaAPI.syncDrive(
                driveId: driveId, distanceMeters: distanceMeters, drivenAt: drivenAt,
                title: title, sessionToken: sessionToken)
        }
    }

    /// Feed the result from SwiftUI's `SignInWithAppleButton(onCompletion:)` here.
    func handleAuthorization(_ result: Result<ASAuthorization, Error>) async {
        lastError = nil
        isSigningIn = true
        defer { isSigningIn = false }

        guard case .success(let authorization) = result,
              let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken,
              let identityToken = String(data: tokenData, encoding: .utf8)
        else {
            if case .failure(let error) = result,
               (error as? ASAuthorizationError)?.code == .canceled {
                return
            }
            lastError = "Sign in failed. Try again."
            return
        }

        let fullName = [credential.fullName?.givenName, credential.fullName?.familyName]
            .compactMap { $0 }
            .joined(separator: " ")
        let name = fullName.isEmpty ? nil : fullName

        do {
            let response = try await KarvaAPI.authenticate(identityToken: identityToken, displayName: name)
            userId = response.userId
            displayName = response.displayName
            sessionToken = response.sessionToken
            UserDefaults.standard.set(response.userId, forKey: "hairpinUserId")
            UserDefaults.standard.set(response.displayName, forKey: "hairpinDisplayName")
        } catch {
            lastError = "Couldn't reach the leaderboard. Try again."
        }
    }
}
