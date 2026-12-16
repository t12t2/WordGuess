import Foundation
import Combine
import AmplitudeSwift
import AmplitudeSwiftSessionReplayPlugin
import AmplitudeEngagementSwift

/// No SDK is initialized until the player opts in. Names and typed input stay local.
class AnalyticsManager: ObservableObject {
    @Published private(set) var analyticsEnabled: Bool
    @Published private(set) var replayEnabled: Bool
    @Published private(set) var totalGuesses = 0

    private var amplitude: Amplitude?
    private var sessionReplayPlugin: AmplitudeSwiftSessionReplayPlugin?
    private var amplitudeEngagement: AmplitudeEngagement?
    private var sensitiveScreenVisible = true
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        analyticsEnabled = defaults.bool(forKey: "analyticsConsent")
        replayEnabled = analyticsEnabled && defaults.bool(forKey: "replayConsent")
        if analyticsEnabled { initializeSDKs() }
    }

    private func initializeSDKs() {
        guard amplitude == nil,
              let key = Bundle.main.object(forInfoDictionaryKey: "AmplitudeAPIKey") as? String,
              key.count == 32, key.utf8.allSatisfy({
                  (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0)
              }) else { return }
        // Explicit events only: no automatic text, screen, or interaction capture.
        let trackingOptions = TrackingOptions().disableTrackIpAddress().disableTrackIDFV()
            .disableTrackCity().disableTrackDMA().disableTrackRegion()
        let configuration = Configuration(
            apiKey: key, instanceName: "WordGuessConsentV1", logLevel: .off,
            trackingOptions: trackingOptions, autocapture: [], migrateLegacyData: false,
            offline: nil, enableAutoCaptureRemoteConfig: false, enableDiagnostics: false
        )
        amplitude = Amplitude(configuration: configuration)
        amplitude?.setUserId(userId: nil)
        amplitudeEngagement = AmplitudeEngagement(key)
        if let engagement = amplitudeEngagement {
            amplitude?.add(plugin: engagement.getPlugin())
            engagement.setThemeMode(themeMode: .auto)
            bootEngagement()
        }
        updateReplay()
    }

    private func bootEngagement() {
        amplitudeEngagement?.boot(options: AmplitudeBootOptions(
            user_id: nil, device_id: amplitude?.getDeviceId(), user_properties: [:]
        ))
    }

    func setAnalyticsEnabled(_ enabled: Bool) {
        analyticsEnabled = enabled
        defaults.set(enabled, forKey: "analyticsConsent")
        if enabled {
            let wasInitialized = amplitude != nil
            initializeSDKs()
            amplitude?.configuration.offline = false
            amplitude?.optOut = false
            if wasInitialized { bootEngagement() }
        } else {
            setReplayEnabled(false)
            // Stop future collection and SDK uploads.
            amplitude?.optOut = true
            amplitude?.configuration.offline = true
            amplitudeEngagement?.shutdown()
            totalGuesses = 0
        }
    }

    func setReplayEnabled(_ enabled: Bool) {
        replayEnabled = analyticsEnabled && enabled
        defaults.set(replayEnabled, forKey: "replayConsent")
        updateReplay()
    }

    func setSensitiveScreenVisible(_ visible: Bool) {
        sensitiveScreenVisible = visible
        updateReplay()
    }

    private func updateReplay() {
        if analyticsEnabled && replayEnabled && !sensitiveScreenVisible {
            guard sessionReplayPlugin == nil, let amplitude else { return }
            let plugin = AmplitudeSwiftSessionReplayPlugin(
                sampleRate: 1.0, maskLevel: .conservative, enableRemoteConfig: false
            )
            sessionReplayPlugin = plugin
            amplitude.add(plugin: plugin)
        } else if let plugin = sessionReplayPlugin {
            plugin.stop()
            amplitude?.remove(plugin: plugin)
            sessionReplayPlugin = nil
        }
    }

    @discardableResult
    func handlePreviewURL(_ url: URL) -> Bool {
        #if DEBUG
        guard analyticsEnabled,
              let schemes = Bundle.main.object(forInfoDictionaryKey: "AmplitudePreviewSchemes") as? [String],
              URLRouter.isAllowedPreviewURL(url, schemes: schemes) else { return false }
        return amplitudeEngagement?.handleUrl(url) ?? false
        #else
        return false
        #endif
    }

    private func track(_ event: String, properties: [String: Any] = [:]) {
        guard analyticsEnabled else { return }
        amplitude?.track(eventType: event, eventProperties: properties)
    }

    func trackScreen(_ screen: String) {
        guard analyticsEnabled, ["GameScreen", "LeaderboardScreen"].contains(screen) else { return }
        amplitudeEngagement?.screen(screen)
    }

    func trackGameStarted() {
        totalGuesses = 0
        setSensitiveScreenVisible(false)
        trackScreen("GameScreen")
        track("game started")
    }

    func trackWordGuessed(lettersInSecretWordCount: Int, correctPositionLettersCount: Int, incorrectPositionLettersCount: Int) {
        guard analyticsEnabled else { return }
        totalGuesses = min(totalGuesses + 1, 6)
        track("word guessed", properties: [
            "letters in secret word count": lettersInSecretWordCount,
            "correct position letters count": correctPositionLettersCount,
            "incorrect position letters count": incorrectPositionLettersCount
        ])
    }

    func trackGameRestarted() {
        totalGuesses = 0
        track("game restarted")
    }

    func trackGameEnded(didWin: Bool, didGameComplete: Bool) {
        track("game ended", properties: ["win game": didWin, "game complete": didGameComplete])
        totalGuesses = 0
    }

    func trackHintRequested(hintCount: Int, pointPenalty: Int) {
        track("hint requested", properties: ["hint count": hintCount, "point penalty": pointPenalty])
    }

    func trackErrorEncountered() {
        // Do not transmit raw input or dynamic error messages.
        track("error encountered")
    }
}
