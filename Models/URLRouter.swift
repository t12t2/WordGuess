import Foundation
import Combine

/// Custom-scheme URLs may come from any installed app or website.
class URLRouter: ObservableObject {
    @Published var activeRoute: AppRoute?
    @Published var showAlert = false
    @Published var alertMessage = ""

    enum AppRoute: Equatable {
        case game
        case leaderboard
        case newGame
    }

    static func route(for url: URL) -> AppRoute? {
        guard url.absoluteString.utf8.count <= 2_048,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == "wordguess",
              components.user == nil, components.password == nil,
              components.port == nil, components.fragment == nil,
              components.query == nil else { return nil }

        switch (components.host?.lowercased(), components.percentEncodedPath) {
        case ("game", ""), ("game", "/"): return .game
        case ("game", "/new"): return .newGame
        case ("leaderboard", ""), ("leaderboard", "/"): return .leaderboard
        default: return nil
        }
    }

    @discardableResult
    func handle(_ url: URL) -> Bool {
        guard let route = Self.route(for: url) else {
            activeRoute = nil
            // Never reflect arbitrary URL payloads into UI or logs.
            alertMessage = "This link is not supported."
            showAlert = true
            return false
        }
        showAlert = false
        alertMessage = ""
        activeRoute = route
        return true
    }

    func clearRoute() { activeRoute = nil }

    /// Preview support is compiled out of release builds at the SDK entry point.
    static func isAllowedPreviewURL(_ url: URL, schemes: [String]) -> Bool {
        guard url.absoluteString.utf8.count <= 8_192,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let scheme = components.scheme?.lowercased(),
              schemes.map({ $0.lowercased() }).contains(scheme),
              scheme.hasPrefix("amp-") || scheme.hasPrefix("amplitude-"),
              components.host == "preview",
              components.user == nil, components.password == nil,
              components.port == nil, components.fragment == nil,
              components.percentEncodedPath.isEmpty else { return false }
        return true
    }
}
