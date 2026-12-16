# Security

## Reporting

Report sensitive findings privately to the repository owner through an established private contact channel. Do not post credentials, player data, or token-bearing preview URLs in public issues. Public issues can be used for non-sensitive hardening suggestions.

## Review performed on 2026-12-16

The review covered all tracked application source and project configuration on main at `3b68bba`, dependency resolution, public advisory queries, and available GitHub scanning status.

Changes address:

- Broad, unvalidated dispatch of URLs to the Engagement preview SDK, including release builds. Preview dispatch now requires an exact configured scheme, the preview host, bounded input, and a Debug build.
- Arbitrary URL content reflected into logs and alerts. Application routing now accepts only three documented routes and rejects additional URL components without reflecting them.
- Automatic session recording and broad autocapture without a player choice. SDK initialization now requires analytics opt-in, with a separate opt-in for recording. Conservative masking and sensitive-screen stops protect local player details.
- Player names and typed guesses sent to analytics. Explicit telemetry now contains aggregate gameplay metrics and uses no name-derived identity.
- Post-game guesses that could repeatedly award points. The model now rejects guesses outside an active game or beyond six attempts.
- Unbounded player input and unchecked persisted leaderboard data. Input and stored data are bounded, validated, sorted, and limited to ten entries. Leaderboard data remains local app preferences, not a trusted competitive score service.
- Mutable branch dependencies and absent lockfile. All direct SDK versions and nine resolved packages are pinned. AmplitudeSwift 1.20.4 includes the upstream sensitive-log-data fix: https://github.com/amplitude/Amplitude-Swift/releases/tag/v1.20.4.
- Missing automated coverage. The repository now has security regression tests, scheduled dependency queries, Dependabot update configuration, and a ready-to-install Swift CodeQL/build workflow template with SHA-pinned actions and minimal permissions. The CI template must be installed before it will run.

## Validation and limits

The locked dependencies were queried against OSV by SwiftURL/version and git revision. No matching advisory was returned on 2026-12-16. Advisory scans are limited to published data and do not establish the absence of vulnerabilities. The Engagement SDK bundles QuickJS and other prebuilt code; the internal versions of opaque binaries are not independently audited by the lockfile scan.

Eight model regression cases passed locally using the actual model sources and a standalone assertion harness derived from the committed test cases. Swift source parsing, plist/project validation, and whitespace checks also passed. Full Xcode builds and the normal Swift Testing runner require an Xcode installation; the review machine has only Command Line Tools and lacks the test modules. The workflow template in `ci/security.yml` runs the full test suite and Debug/Release simulator builds after installation at `.github/workflows/security.yml`. Publishing it to the active workflow path was rejected because the available OAuth token lacks the `workflow` scope. It is not active. Install it and review its results before merging.

At the start of this review, GitHub reported Dependabot alerts disabled, no CodeQL analysis, and no open secret-scanning alerts. Dependabot alerts and automated security-fix pull requests were enabled during remediation. The committed Dependabot configuration supplies ongoing update checks after merge; it does not prove that historical secrets are absent.

For release validation, use a dedicated analytics test project and confirm: fresh installs send no telemetry before opt-in; opting out blocks further collection/upload dispatch; recordings mask text and exclude name entry/leaderboard; Release ignores preview links; Debug only accepts the exact configured preview scheme. Existing uploaded data and requests already in flight are outside the scope of local consent revocation.
