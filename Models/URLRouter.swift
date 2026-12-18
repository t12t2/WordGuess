import Foundation
import SwiftUI

/// URLRouter handles custom URL schemes for the Word Guess app
class URLRouter: ObservableObject {
    @Published var activeRoute: AppRoute? = nil
    @Published var showAlert = false
    @Published var alertMessage = ""
    
    /// Available routes in the app
    enum AppRoute: Equatable {
        case game
        case leaderboard
        case newGame
        case gameWithWord(String)
        case unknown(String)
    }
    
    /// Handle incoming URLs and route to appropriate screens
    func handle(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "wordguess" else {
            return false
        }
        
        let host = (url.host ?? "").lowercased()
        let path = url.path.lowercased()
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let queryItems = components?.queryItems
        
        #if DEBUG
        print("🔗 URLRouter handling host: \(host), path: \(path)")
        #endif
        
        // Route based on strictly validated host, path, and query parameters
        switch host {
        case "game":
            if path == "/new" {
                activeRoute = .newGame
                return true
            } else if path.isEmpty || path == "/" {
                if let wordParam = queryItems?.first(where: { $0.name == "word" })?.value {
                    guard let validatedWord = Self.validatedWordParameter(wordParam) else {
                        rejectInvalidURL()
                        return false
                    }
                    activeRoute = .gameWithWord(validatedWord)
                    return true
                }
                activeRoute = .game
                return true
            } else {
                rejectInvalidURL()
                return false
            }
            
        case "leaderboard":
            if path.isEmpty || path == "/" {
                activeRoute = .leaderboard
                return true
            } else {
                rejectInvalidURL()
                return false
            }
            
        default:
            rejectInvalidURL()
            return false
        }
    }
    
    /// Validates that a deep-link word parameter is exactly 5 ASCII letters
    static func validatedWordParameter(_ rawWord: String) -> String? {
        let trimmed = rawWord.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count == 5,
              trimmed.unicodeScalars.allSatisfy({ ($0.value >= 65 && $0.value <= 90) || ($0.value >= 97 && $0.value <= 122) }) else {
            return nil
        }
        return trimmed.uppercased()
    }
    
    private func rejectInvalidURL() {
        activeRoute = .unknown("invalid")
        alertMessage = "The requested link is not supported."
        showAlert = true
    }
    
    /// Clear the current route
    func clearRoute() {
        activeRoute = nil
    }
    
    /// Generate example URLs for testing
    static let exampleURLs: [String: String] = [
        "Open Game": "wordguess://game",
        "New Game": "wordguess://game/new", 
        "Game with Word": "wordguess://game?word=SWIFT",
        "Leaderboard": "wordguess://leaderboard"
    ]
}

/// Extension to provide URL examples for testing
extension URLRouter {
    /// Print testing instructions to console
    static func printTestingInstructions() {
        print("🔗 === URL SCHEME TESTING INSTRUCTIONS ===")
        print("📱 Test these URLs in Safari or Notes app:")
        
        for (description, url) in exampleURLs {
            print("   \(description): \(url)")
        }
        
        print("")
        print("💡 How to test:")
        print("   1. Open Safari on your device/simulator")
        print("   2. Type one of the URLs above in the address bar")
        print("   3. Tap 'Go' - iOS will prompt to open your app")
        print("   4. Check console for routing messages")
        print("")
        print("📋 Or copy URLs to Notes and tap them")
        print("🔗 =====================================")
    }
}

