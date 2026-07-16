import Foundation

/// Client for the Karva leaderboard backend (Cloudflare Worker + D1).
/// Only ever called after the user explicitly signs in — no network activity
/// happens for anyone who hasn't opted into the leaderboard.
enum KarvaAPI {
    static let baseURL = URL(string: "https://hairpin-api.s0533495227.workers.dev")!

    struct AppleAuthResponse: Decodable {
        let userId: String
        let displayName: String
        let sessionToken: String
    }

    struct LeaderboardEntry: Decodable, Identifiable {
        let userId: String
        let displayName: String
        let totalDistanceMeters: Double
        let driveCount: Int
        var id: String { userId }
    }

    private struct LeaderboardResponse: Decodable {
        let leaderboard: [LeaderboardEntry]
    }

    struct FeedItem: Decodable, Identifiable {
        let id: String
        let userId: String
        let displayName: String
        let title: String?
        let distanceMeters: Double
        let drivenAt: Double
    }

    private struct FeedResponse: Decodable {
        let feed: [FeedItem]
    }

    struct Profile: Decodable {
        let userId: String
        let displayName: String
        let memberSince: Double
        let totalDistanceMeters: Double
        let driveCount: Int
    }

    enum APIError: Error {
        case server(String)
        case invalidResponse
    }

    static func authenticate(identityToken: String, displayName: String?) async throws -> AppleAuthResponse {
        var request = URLRequest(url: baseURL.appendingPathComponent("auth/apple"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode([
            "identityToken": identityToken,
            "displayName": displayName,
        ].compactMapValues { $0 })
        return try await send(request, as: AppleAuthResponse.self)
    }

    static func syncDrive(driveId: String, distanceMeters: Double, drivenAt: Date, title: String, sessionToken: String) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("drives/sync"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(sessionToken)", forHTTPHeaderField: "Authorization")
        let body: [String: Any] = [
            "driveId": driveId,
            "distanceMeters": distanceMeters,
            "drivenAt": Int(drivenAt.timeIntervalSince1970 * 1000),
            "title": title,
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        _ = try await send(request, as: [String: Bool].self)
    }

    static func leaderboard(limit: Int = 50) async throws -> [LeaderboardEntry] {
        var components = URLComponents(url: baseURL.appendingPathComponent("leaderboard"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "limit", value: String(limit))]
        let request = URLRequest(url: components.url!)
        return try await send(request, as: LeaderboardResponse.self).leaderboard
    }

    static func feed(limit: Int = 20) async throws -> [FeedItem] {
        var components = URLComponents(url: baseURL.appendingPathComponent("feed"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "limit", value: String(limit))]
        let request = URLRequest(url: components.url!)
        return try await send(request, as: FeedResponse.self).feed
    }

    static func profile(userId: String) async throws -> Profile {
        let request = URLRequest(url: baseURL.appendingPathComponent("users/\(userId)"))
        return try await send(request, as: Profile.self)
    }

    private static func send<T: Decodable>(_ request: URLRequest, as type: T.Type) async throws -> T {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        guard (200...299).contains(http.statusCode) else {
            let message = (try? JSONDecoder().decode([String: String].self, from: data))?["error"] ?? "Request failed"
            throw APIError.server(message)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
