# RevenueCat's iOS SDK in Jog for It

Copied unchanged on 2 Dec 2026 from Tilawah Key's reviewed copy (the `quranfirst` repository, `Vendor/RevenueCat`), so both
apps ship the same reviewed SDK with the same local change. In this repository the app's side of it is
`JogLockTracker/Purchases.swift` (the only file that imports RevenueCat or StoreKit, linked into the app only, never the
extensions), and `PurchasesNetworkRule` is in `Packages/JogLockCore/Sources/JogLockCore/PlusAccess.swift`, tested by
`PlusAccessTests`. Where the notes below say `Sources/App/Purchases.swift` or `Tools/purchases_proof.py`, they mean Tilawah Key's.

# RevenueCat's iOS SDK, vendored for F1 (D104, D105)

- **Upstream:** https://github.com/RevenueCat/purchases-ios, release **5.100.0** (30 Oct 2026), tag object
  `515e98a1fcc04f4bdf4738c822bc1dd3aaebdf5d`, commit `14a93c5a1b35710fd16bb42ac1a4cdc12b172a70`.
- **Fetched:** 31 Oct 2026, GitHub's tarball of the tag (SHA-256
  `cd30e963a89764d286af6380082aae734fe142f97e4d44c79ec786e3fc6ddd48`).
- **Licence:** MIT (`LICENSE`).

## What was copied
`Sources/` as upstream ships it, without `DocCDocumentation/` (documentation and its images), `Info.plist` (for upstream's own
Xcode project) and `LocalReceiptParsing/ReceiptParser-only-files` (files of a separate library, which upstream's manifest also
excludes). Not copied: RevenueCatUI, the Custom Entitlement Computation flavour, the receipt parser library, the tests, the
examples and the build tools.

## What differs from upstream
1. **`Package.swift`**, so that nothing is fetched while building (`docs/SECURITY.md` 8): upstream's fetches two test libraries
   (`nimble`, `swift-snapshot-testing`) even to build the SDK. This one has the one library and no test targets.
2. **One local change**, the place where the app stands in front of every request the SDK makes (D105, SECURITY 1):
   `Sources/Misc/LocalNetworkGate.swift` is new, and one line in each of the places the SDK builds a network session or uses
   `URLSession.shared`: `HTTPClient`, `SourceHealthChecker`, `RemoteConfigBlobDownloader`, `PaywallCacheWarming`,
   `FileRepository` (twice) and `PaywallFontManagerType`; and a switch, `LocalNetworkGate.sendsVendorIdentifier`, for the one
   header upstream adds to every request whatever the builder says: the iPhone's vendor identifier (`X-Apple-Device-Identifier`,
   `HTTPClient.swift`). `local-changes.patch` holds all of it. The app sets `LocalNetworkGate.protocolClasses` (`PurchasesGate`,
   in `Sources/App/Purchases.swift`) and turns the vendor identifier off before it configures the SDK; left as they are the SDK
   behaves as upstream's.

## What the review of 5.100.0 found (31 Oct 2026, from the source; checked with `Tools/purchases_proof.py`)
- **Nothing is sent until the SDK is configured**, and the app configures it only when a person starts Plus or restores, or
  when the App Store already shows a Plus purchase (`Sources/App/Purchases.swift`).
- **Once configured**, on launch and each time the app comes to the front it asks for the customer's information, the offerings,
  the product-to-entitlement map and a remote configuration (`Purchases.updateAllCachesIfNeeded`), and it posts a receipt after a
  purchase or a restore. Its hosts are `api.revenuecat.com` and, when that fails, `api-production.8-lives-cat.io`; diagnostics
  (`api-diagnostics.revenuecat.com`) and paywall events (`api-paywalls.revenuecat.com`) have their own, and remote configuration can
  name other hosts for files. The gate lets through only a receipt, the customer's information and the customer's attributes, to
  `api.revenuecat.com`.
- **Off unless the app turns them on, and it does not:** diagnostics (`diagnosticsEnabled`, default false), AdServices
  attribution (`enableAdServicesAttributionTokenCollection`), device identifiers as customer attributes
  (`collectDeviceIdentifiers`; the builder's `automaticDeviceIdentifierCollectionEnabled` is set false as well) and the
  advertising ID.
- **Not off by that setting, found when `Tools/purchases_proof.py` listed the headers of a request:** the vendor identifier is
  sent in the `X-Apple-Device-Identifier` header of every request. The local change above removes it, and the proof fails if a
  request carries it. What a request still carries: the app's bundle ID and version, the SDK's version, the iPhone model, iOS
  version, locale and the store's country, the random app user ID, and the connection's own address.
- **No** pasteboard, location, contacts, photos, web view or UIKit/WebKit use by the SDK's code, and no private API found.
- **Its own privacy manifest** (`Sources/PrivacyInfo.xcprivacy`): purchase history, not linked, not tracking, for app functionality;
  UserDefaults (`CA92.1`). It keeps a random app user ID, and what it caches, in UserDefaults and its own caches.

## To update
Replace the files from the new release's tarball with the same exclusions, apply `local-changes.patch`
(`patch -p1 -d Vendor/RevenueCat < Vendor/RevenueCat/local-changes.patch` from the repository root), keep this manifest, and read
again: `Configuration.swift`'s defaults, `HTTPRequestPath.swift`'s endpoints against `PurchasesNetworkRule`, every
`URLSession` in the sources, and what `Purchases.updateAllCachesIfNeeded` does. A new network call or a new default that is on
is a DECISIONS entry before it ships.
