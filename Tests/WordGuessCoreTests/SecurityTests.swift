import Foundation
import Testing
@testable import WordGuessCore

struct SecurityTests {
    @Test func testSupportedRoutes() throws {
        let routes: [(String, URLRouter.AppRoute)] = [
            ("wordguess://game", .game), ("wordguess://game/", .game),
            ("wordguess://game/new", .newGame), ("wordguess://leaderboard", .leaderboard)
        ]
        for (raw, route) in routes {
            #expect(URLRouter.route(for: try #require(URL(string: raw))) == route)
        }
    }

    @Test func testRejectsUntrustedURLComponentsWithoutReflectingPayload() throws {
        let router = URLRouter()
        for raw in [
            "https://game/new", "wordguess://game?word=SWIFT", "wordguess://game?amplitude=token",
            "wordguess://user:password@game", "wordguess://game:443", "wordguess://game#token",
            "wordguess://game/other", "wordguess://leaderboard/new", "wordguess://evil/game",
            "wordguess://game/%6Eew", "wordguess://game?", "wordguess://game/" + String(repeating: "x", count: 3_000)
        ] {
            #expect(router.handle(try #require(URL(string: "wordguess://game"))))
            #expect(!(router.handle(try #require(URL(string: raw)))))
            #expect(router.activeRoute == nil)
            #expect(router.alertMessage == "This link is not supported.")
        }
    }

    @Test func testPreviewUsesExactConfiguredSchemeAndHost() throws {
        let schemes = ["amp-project123"]
        #expect(URLRouter.isAllowedPreviewURL(try #require(URL(string: "amp-project123://preview?token=example")), schemes: schemes))
        for raw in [
            "amp-attacker://preview", "wordguess://preview?amplitude=1",
            "amp-project123://evil", "amp-project123://preview/other",
            "amp-project123://user@preview", "amp-project123://preview:443",
            "amp-project123://preview#fragment", "https://amplitude.com/preview"
        ] {
            #expect(!(URLRouter.isAllowedPreviewURL(try #require(URL(string: raw)), schemes: schemes)))
        }
    }

    @Test func testGameRejectsGuessesOutsideActiveGame() {
        let game = GameModel()
        #expect(!(game.guessWord("SWIFT").isValid))
        game.startNewGame()
        let solution = game.currentWord
        #expect(game.guessWord(solution).isValid)
        let finalScore = game.score
        for _ in 0..<100 { #expect(!(game.guessWord(solution).isValid)) }
        #expect(game.score == finalScore)
        #expect(game.guessCount == 1)
    }

    @Test func testLossStopsFurtherGuessesAtSixAttempts() {
        let game = GameModel()
        game.startNewGame()
        game.currentWord = "SWIFT"
        for _ in 0..<6 { #expect(game.guessWord("SHIRT").isValid) }
        #expect(game.gameState == .lost)
        let finalScore = game.score
        #expect(!game.guessWord("SWIFT").isValid)
        #expect(game.guessCount == 6)
        #expect(game.score == finalScore)
    }

    @Test func testInvalidInputDoesNotConsumeGuesses() {
        let game = GameModel()
        game.startNewGame()
        for input in ["", "A", "SWIFT!", "ſwift", "💥💥💥💥💥", String(repeating: "A", count: 100_000), "AB\nCD"] {
            #expect(!(game.guessWord(input).isValid))
        }
        #expect(game.guessCount == 0)
        #expect(game.wordGuesses.isEmpty)
    }

    @Test func testLeaderboardBoundsAndSanitizesPersistedData() throws {
        let suite = "WordGuessSecurityTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let board = LeaderboardModel(userDefaults: defaults)
        for score in 0..<20 { board.addScore(name: " Player ", score: score, word: "SWIFT", guesses: 1) }
        #expect(board.scores.count == 10)
        #expect(board.scores.first?.score == 19)
        #expect(board.scores.first?.name == "Player")
        for name in ["", "\n", "Name\u{0000}", String(repeating: "A", count: 1_000)] {
            board.addScore(name: name, score: 100, word: "SWIFT", guesses: 1)
        }
        board.addScore(name: "Invalid", score: Int.max, word: "SWIFT", guesses: 1)
        board.addScore(name: "Invalid", score: 100, word: "SWIFT", guesses: 7)
        #expect(board.scores.first?.score == 19)
        let reloaded = LeaderboardModel(userDefaults: defaults)
        #expect(reloaded.scores.count == 10)
        defaults.set(Data(repeating: 65, count: 40_000), forKey: "HangmanScores")
        #expect(LeaderboardModel(userDefaults: defaults).scores.isEmpty)
        #expect(defaults.object(forKey: "HangmanScores") == nil)
    }

    @Test func testLeaderboardDiscardsInvalidLegacyEntries() throws {
        let suite = "WordGuessSecurityTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let entries = [
            ScoreEntry(name: "Valid", score: 10, word: "SWIFT", guesses: 2),
            ScoreEntry(name: "Invalid\nName", score: 20, word: "SWIFT", guesses: 2)
        ]
        defaults.set(try JSONEncoder().encode(entries), forKey: "HangmanScores")
        #expect(LeaderboardModel(userDefaults: defaults).scores.map(\.name) == ["Valid"])
    }
}
