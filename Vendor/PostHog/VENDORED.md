# PostHog's iOS SDK in Jog for It

Copied unchanged on 15 Dec 2026 from Tilawah Key's reviewed copy (the `quranfirst` repository, `Vendor/PostHog`, last changed in
commit `c37f922`), so both apps ship the same reviewed SDK with the same manifest changes. In this repository the app's side of
it is `JogLockTracker/Analytics.swift` (the only file that imports PostHog, linked into the app only, never the extensions),
and the events, the filter and `AnalyticsNetworkRule` are in `Packages/JogLockCore/Sources/JogLockCore/AnalyticsEvents.swift`,
tested by `AnalyticsTests`. Where the notes below say `Sources/App/Analytics.swift`, `docs/SECURITY.md` or
`check_release_bundle.py`, they mean Tilawah Key's.

# PostHog iOS SDK, vendored for A1 (D102, D103)

- **Upstream:** https://github.com/PostHog/posthog-ios, release **3.93.0**, tag object
  `b2542f4fd23a218af50b3a54ecac8fb5be6ac61c`, commit `ce2f0f74b4593cd29c98c0a79a324ef2eb7dc7f2`.
- **Fetched:** 30 Oct 2026, GitHub's tarball of the tag (SHA-256
  `7b65be559ab0ada9c40d87791153607a99613d6c6071a23ca90701e4fb17df73`).
- **Licence:** MIT (`LICENSE`). Inside it, as upstream ships them: PLCrashReporter (`vendor/PHPLCrashReporter/LICENSE`,
  its versions in `vendor/UPSTREAM.md`) and libwebp (`vendor/libwebp/COPYING`).

## What was copied
`PostHog/`, `vendor/libwebp/`, `vendor/PHPLCrashReporter/`, `vendor/UPSTREAM.md` and `LICENSE`, byte for byte. Not copied:
the example apps, tests, build tools and `Package@swift-5.9.swift`.

## What differs from upstream
Only `Package.swift`, so that nothing is fetched while building (`docs/SECURITY.md` 8) and nothing false is declared:
- Removed the `OHHTTPStubs` dependency and the test targets: upstream's manifest fetches it even to build the SDK.
- iOS only.
- libwebp is built with `__FILE__` as the file's bare name: upstream's `ASSERT` otherwise compiles this Mac's folder names into
  the app, which `check_release_bundle.py` refuses (S4). Clang warns once per file that the macro is redefined; that is expected.
- PLCrashReporter's privacy manifest is not packaged. It declares crash data that this app never collects: error tracking
  stays off (`errorTrackingConfig.autoCapture` false, the default), so the reporter is never started.

The app uses none of the SDK's replay, surveys, flags, autocapture or error tracking: `Sources/App/Analytics.swift` turns
them off, and its network gate lets only event batches out. To update: replace these files from a new release's tarball,
keep this manifest's changes, and read `PostHogConfig.swift`'s defaults again: a new option may default to on.
