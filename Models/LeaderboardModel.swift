import Foundation
import Combine

struct ScoreEntry: Codable, Identifiable {
    let id: UUID
    let name: String
    let score: Int
    let date: Date
    let word: String
    let guesses: Int

    init(name: String, score: Int, word: String, guesses: Int) {
        self.id = UUID()
        self.name = name
        self.score = score
        self.date = Date()
        self.word = word
        self.guesses = guesses
    }

    var isValid: Bool {
        !name.isEmpty && name.utf8.count <= 160 && name.count <= 40 &&
        !name.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }) &&
        (0...105).contains(score) && (1...6).contains(guesses) &&
        word.utf8.count == 5 && word.utf8.allSatisfy { (65...90).contains($0) } &&
        date.timeIntervalSince1970.isFinite && date >= Date(timeIntervalSince1970: 0)
    }
}

class LeaderboardModel: ObservableObject {
    @Published private(set) var scores: [ScoreEntry] = []
    private let userDefaults: UserDefaults
    private let scoresKey = "HangmanScores"
    private let maximumStoredBytes = 32_768

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        loadScores()
    }

    func addScore(name: String, score: Int, word: String, guesses: Int) {
        // Reject oversized input before copying, filtering, or encoding it.
        guard name.utf8.count <= 160 else { return }
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let entry = ScoreEntry(name: cleanName, score: score, word: word, guesses: guesses)
        guard entry.isValid else { return }
        scores.append(entry)
        scores = Array(scores.sorted { $0.score > $1.score }.prefix(10))
        saveScores()
    }

    func getRanking(for score: Int) -> Int {
        (scores.firstIndex(where: { $0.score <= score }) ?? scores.count) + 1
    }

    private func saveScores() {
        if let encoded = try? JSONEncoder().encode(scores) {
            userDefaults.set(encoded, forKey: scoresKey)
        }
    }

    private func loadScores() {
        guard let data = userDefaults.data(forKey: scoresKey) else { return }
        guard data.count <= maximumStoredBytes,
              let decoded = try? JSONDecoder().decode([ScoreEntry].self, from: data) else {
            userDefaults.removeObject(forKey: scoresKey)
            return
        }
        scores = Array(decoded.filter(\.isValid).sorted { $0.score > $1.score }.prefix(10))
        saveScores()
    }

    func clearScores() {
        scores.removeAll()
        userDefaults.removeObject(forKey: scoresKey)
    }
}
