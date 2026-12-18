import Foundation
import AmplitudeSwift
import AmplitudeSwiftSessionReplayPlugin
import AmplitudeEngagementSwift

class AnalyticsManager: ObservableObject {
    private let amplitude: Amplitude?
    private let sessionReplayPlugin: AmplitudeSwiftSessionReplayPlugin?
    private let amplitudeEngagement: AmplitudeEngagement?
    @Published var totalGuesses: Int = 0
    
    private static func loadAPIKey() -> String? {
        guard let rawKey = Bundle.main.object(forInfoDictionaryKey: "AmplitudeAPIKey") as? String else {
            return nil
        }
        let key = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty,
              !key.hasPrefix("$("),
              key != "API_Key",
              key != "your_actual_api_key_here" else {
            return nil
        }
        return key
    }
    
    init() {
        guard let apiKey = Self.loadAPIKey() else {
            self.amplitude = nil
            self.sessionReplayPlugin = nil
            self.amplitudeEngagement = nil
            #if DEBUG
            print("ℹ️ Amplitude API key not configured; analytics disabled.")
            #endif
            return
        }
        
        let configuration = Configuration(
            apiKey: apiKey,
            autocapture: .all
        )
        
        let amplitudeInstance = Amplitude(configuration: configuration)
        self.amplitude = amplitudeInstance
        
        // Initialize Session Replay Plugin
        let replayPlugin = AmplitudeSwiftSessionReplayPlugin(sampleRate: 1.0)
        self.sessionReplayPlugin = replayPlugin
        amplitudeInstance.add(plugin: replayPlugin)
        
        // Initialize Guides and Surveys SDK
        let engagement = AmplitudeEngagement(apiKey)
        self.amplitudeEngagement = engagement
        amplitudeInstance.add(plugin: engagement.getPlugin())
        engagement.setThemeMode(themeMode: .auto)
        
        // Boot the SDK immediately with an ephemeral device ID
        let deviceId = UUID().uuidString
        let bootOptions = AmplitudeBootOptions(
            user_id: nil,
            device_id: deviceId,
            user_properties: [:]
        )
        engagement.boot(options: bootOptions)
        
        #if DEBUG
        print("✅ Amplitude SDK initialized")
        #endif
    }
    
    // MARK: - Session Replay Controls
    
    /// Disable session replay (useful for sensitive screens)
    func disableSessionReplay() {
        guard let sessionReplayPlugin else { return }
        amplitude?.remove(plugin: sessionReplayPlugin)
    }
    
    /// Re-enable session replay after disabling
    func enableSessionReplay() {
        guard let sessionReplayPlugin else { return }
        amplitude?.add(plugin: sessionReplayPlugin)
    }
    
    // MARK: - Guides and Surveys Controls
    
    /// Boot the Guides and Surveys SDK with user ID
    func bootGuidesAndSurveys(userId: String?, deviceId: String? = nil) {
        guard let amplitudeEngagement else { return }
        if let userId = userId {
            // Boot with user ID and optional device ID
            let bootOptions = AmplitudeBootOptions(
                user_id: userId,
                device_id: deviceId,
                user_properties: [:]
            )
            amplitudeEngagement.boot(options: bootOptions)
        } else {
            // Boot with device ID only
            let bootOptions = AmplitudeBootOptions(
                user_id: nil,
                device_id: deviceId ?? UUID().uuidString,
                user_properties: [:]
            )
            amplitudeEngagement.boot(options: bootOptions)
        }
    }
    
    /// Track screen views for guide targeting
    func trackScreen(_ screenName: String) {
        amplitudeEngagement?.screen(screenName)
    }
    
    /// Show a specific guide or survey by key
    func showGuide(key: String) {
        amplitudeEngagement?.show(key: key)
    }
    
    /// Close all active guides and surveys
    func closeAllGuides() {
        amplitudeEngagement?.closeAll()
    }
    
    /// Reset a guide to a specific step
    func resetGuide(key: String, stepIndex: Int = 0) {
        amplitudeEngagement?.reset(key: key, stepIndex: stepIndex)
    }
    
    /// Get list of all live guides and surveys
    func getGuidesAndSurveys() -> [Any] {
        return amplitudeEngagement?.list() ?? []
    }
    
    /// Returns true only for explicitly configured Amplitude preview URL schemes in DEBUG builds
    func canHandlePreviewURL(_ url: URL) -> Bool {
        #if DEBUG
        guard let scheme = url.scheme?.lowercased(),
              let urlTypes = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] else {
            return false
        }
        let configuredSchemes = urlTypes
            .compactMap { $0["CFBundleURLSchemes"] as? [String] }
            .flatMap { $0 }
            .map { $0.lowercased() }
        return scheme.hasPrefix("amp-")
            && scheme != "amp-project_id"
            && configuredSchemes.contains(scheme)
        #else
        return false
        #endif
    }
    
    /// Handle URL for preview mode (DEBUG builds only, strictly validated scheme)
    func handlePreviewURL(_ url: URL) -> Bool {
        #if DEBUG
        guard canHandlePreviewURL(url), let amplitudeEngagement else {
            return false
        }
        return amplitudeEngagement.handleUrl(url)
        #else
        return false
        #endif
    }
    
    // MARK: - User Properties
    
    func setUserId(_ userId: String?) {
        amplitude?.setUserId(userId: userId)
        bootGuidesAndSurveys(userId: userId)
    }
    
    /// Formats a name into a valid userId: removes spaces, keeps only alphanumeric characters,
    /// and ensures minimum 5 characters by adding random numbers if needed.
    func formatAsUserId(_ name: String) -> String {
        // Remove spaces and keep only alphanumeric characters, capped to prevent unbounded IDs
        let alphanumericOnly = String(name.filter { $0.isLetter || $0.isNumber }.prefix(32))
        
        var userId = alphanumericOnly
        
        // Add random numbers if less than 5 characters
        while userId.count < 5 {
            let randomDigit = Int.random(in: 0...9)
            userId.append(String(randomDigit))
        }
        
        return userId
    }
    
    /// Sets userId from a name, automatically formatting it to be valid
    func setUserIdFromName(_ name: String) {
        let formattedUserId = formatAsUserId(name)
        setUserId(formattedUserId)
    }
    
    func resetDeviceId() {
        let newDeviceId = UUID().uuidString
        amplitude?.setDeviceId(deviceId: newDeviceId)
    }
    
    func incrementTotalGuesses() {
        totalGuesses += 1
        
        let identify = Identify()
        identify.set(property: "total guesses", value: totalGuesses)
        amplitude?.identify(identify: identify)
    }
    
    func resetTotalGuesses() {
        totalGuesses = 0
        
        let identify = Identify()
        identify.unset(property: "total guesses")
        amplitude?.identify(identify: identify)
    }
    
    // MARK: - Event Tracking
    
    func trackGameStarted() {
        resetDeviceId() // Reset device ID each time user starts a game
        resetTotalGuesses() // Reset total guesses at start of new game
        
        bootGuidesAndSurveys(userId: nil)
        trackScreen("GameScreen")
        
        amplitude?.track(eventType: "game started")
    }
    
    func trackWordGuessed(word: String, lettersInSecretWordCount: Int, correctPositionLettersCount: Int, incorrectPositionLettersCount: Int) {
        incrementTotalGuesses() // Increment before tracking the event
        
        amplitude?.track(
            eventType: "word guessed",
            eventProperties: [
                "word": word,
                "letters in secret word count": lettersInSecretWordCount,
                "correct position letters count": correctPositionLettersCount,
                "incorrect position letters count": incorrectPositionLettersCount
            ]
        )
    }
    
    func trackGameRestarted() {
        resetTotalGuesses() // Reset total guesses on restart
        
        amplitude?.track(eventType: "game restarted")
    }
    
    func trackGameEnded(didWin: Bool, didGameComplete: Bool) {
        amplitude?.track(
            eventType: "game ended",
            eventProperties: [
                "win game": didWin,
                "game complete": didGameComplete
            ]
        )
        
        trackScreen("LeaderboardScreen")
        
        resetTotalGuesses() // Reset total guesses after game ends
    }
    
    func trackHintRequested(hintCount: Int, pointPenalty: Int) {
        amplitude?.track(
            eventType: "hint requested",
            eventProperties: [
                "hint count": hintCount,
                "point penalty": pointPenalty
            ]
        )
    }
    
    func trackErrorEncountered(invalidWord: String, errorMessage: String) {
        amplitude?.track(
            eventType: "error encountered",
            eventProperties: [
                "invalid word": invalidWord,
                "error message": errorMessage
            ]
        )
    }
    
}
