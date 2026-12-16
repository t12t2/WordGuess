# WordGuess iOS App

A SwiftUI word guessing game with cat illustrations, hints, local high scores, and optional Amplitude analytics.

## Build and run

Requires Xcode 26 or newer with Swift 6.2 or newer and an iOS 16+ simulator or device. The pinned SDK releases require Swift 6.2.

```sh
git clone https://github.com/t12t2/WordGuess.git
cd WordGuess
open WordGuess.xcodeproj
```

Select the WordGuess scheme and run. Analytics configuration is optional: the game runs without an API key and without network access.

## Gameplay

Guess a five-letter English word within six attempts. Green letters are in the correct position; red letters occur elsewhere in the word. Keep revealed letters in their positions. Up to three hints reveal letters with increasing score deductions. Completing the word earns a bonus. Save a player name locally to appear in the top-ten leaderboard.

## Optional analytics

Both analytics and session recordings are **off by default**. Players can independently opt in from **Privacy Settings** and revoke their choices there. Recording requires analytics consent. The app does not send player names, raw guesses, or invalid input in analytics events. Recording uses conservative masking, disables remote changes to recording configuration, and stops on sensitive screens, including name entry and the leaderboard.

To configure a development or production analytics project, add an `AmplitudeAPIKey` string to your build's Info.plist, using your project's 32-character hexadecimal ingestion key. Missing, placeholder, or malformed values leave the SDKs disabled. Do not put Amplitude management credentials, personal access tokens, or other server secrets in the app. An ingestion key bundled in a mobile app is visible to anyone who can inspect the app; it is not an authentication secret.

Autocapture, remote autocapture configuration, SDK diagnostics, SDK logs, IP enrichment, and IDFV collection are disabled. Only explicit game counts, outcomes, and hint metrics are sent after consent. Guides and Surveys use a pseudonymous device ID, with no player name. Existing telemetry from older app versions is not migrated into the new SDK instance. Revoking consent blocks new analytics events and queued upload dispatch, shuts down engagement, and stops recording. Requests already in flight may finish; revoking consent does not delete data already received by Amplitude.

### Development previews

SDK preview handling is compiled out of Release builds. For a Debug build, configure the **exact** scheme from your Amplitude project (for example, `amp-your-project-id`) in both:

- A `CFBundleURLTypes` / `CFBundleURLSchemes` entry in Info.plist.
- An `AmplitudePreviewSchemes` array of strings in Info.plist.

Opt in to analytics, then open a preview link from that project. Only explicitly listed schemes with the `preview` host are accepted. The shipping configuration includes no Amplitude preview schemes. Never log preview URLs: their query strings can contain tokens.

## Deep links

Supported links are:

```sh
xcrun simctl openurl booted 'wordguess://game'
xcrun simctl openurl booted 'wordguess://game/new'
xcrun simctl openurl booted 'wordguess://leaderboard'
```

Links containing custom words, query parameters, credentials, ports, fragments, unknown paths, or oversized payloads are rejected. Other apps can invoke custom URL schemes; deep links do not establish a trusted identity.

## Dependencies and security checks

The app pins AmplitudeSwift 1.20.4, Session Replay 0.20.2, and Engagement 4.5.0 to exact releases. The Xcode workspace's committed `Package.resolved` also locks their transitive dependencies. AmplitudeSwift 1.20.4 includes the upstream fix for sensitive data appearing in SDK logs and diagnostics.

Run the model regression tests and public dependency advisory check:

```sh
swift test
python3 Scripts/audit-dependencies.py
```

Build both configurations using the committed dependency versions:

```sh
for configuration in Debug Release; do
  xcodebuild -project WordGuess.xcodeproj -scheme WordGuess \
    -configuration "$configuration" -destination 'generic/platform=iOS Simulator' \
    -onlyUsePackageVersionsFromResolvedFile CODE_SIGNING_ALLOWED=NO build
done
```

A ready-to-install GitHub Actions workflow is provided in [`ci/security.yml`](ci/security.yml). It runs these checks plus Swift CodeQL analysis once installed at `.github/workflows/security.yml` using credentials with the `workflow` permission. It is a template and is not active yet: the credentials available during remediation could not write workflow files. Weekly Dependabot updates cover Swift and GitHub Actions dependencies. See [SECURITY.md](SECURITY.md) for review scope, limitations, and reporting.

## Project structure

- `Models/`: game state, bounded local leaderboard persistence, URL validation.
- `Views/`: game, leaderboard, privacy controls, and cat illustrations.
- `Analytics/AnalyticsManager.swift`: consent and SDK integration.
- `Tests/WordGuessCoreTests/`: security regression tests.
- `Scripts/audit-dependencies.py`: OSV scan of locked versions and commits.

Word lists originate from [slushman's Wordle list](https://gist.github.com/slushman/34e60d6bc479ac8fc698df8c226e4264) and [darkermango's five-letter words](https://darkermango.github.io/5-Letter-words/words.json).
