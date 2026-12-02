// swift-tools-version:5.9
// RevenueCat's iOS SDK, vendored at release 5.100.0 for F1 (D104, D105; docs/SECURITY.md 8). The sources are upstream's apart
// from the local change VENDORED.md lists. This manifest differs from upstream's so that nothing is fetched while building:
// upstream's fetches two test libraries even to build the SDK.
import PackageDescription

let package = Package(
    name: "RevenueCat",
    defaultLocalization: "en",
    platforms: [.iOS(.v13)],
    products: [
        .library(name: "RevenueCat", targets: ["RevenueCat"]),
    ],
    targets: [
        .target(
            name: "RevenueCat",
            path: "Sources",
            resources: [.copy("PrivacyInfo.xcprivacy")]
        ),
    ]
)
