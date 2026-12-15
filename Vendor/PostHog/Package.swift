// swift-tools-version:5.3
// PostHog's iOS SDK, vendored at release 3.93.0 for A1 (D102, D103; docs/SECURITY.md 8). The sources are upstream's, unchanged;
// VENDORED.md says what was copied and why this manifest differs: nothing is fetched while building.
import PackageDescription

let package = Package(
    name: "PostHog",
    platforms: [.iOS(.v13)],
    products: [
        .library(name: "PostHog", targets: ["PostHog"]),
    ],
    targets: [
        .target(
            name: "PostHog",
            dependencies: ["PostHogObjCExceptionSupport", "phlibwebp", "PHPLCrashReporter"],
            path: "PostHog",
            exclude: ["ObjCExceptionSupport"],
            resources: [.copy("Resources/PrivacyInfo.xcprivacy")]
        ),
        .target(
            name: "PostHogObjCExceptionSupport",
            path: "PostHog/ObjCExceptionSupport",
            publicHeadersPath: "."
        ),
        .target(
            name: "phlibwebp",
            path: "vendor/libwebp",
            publicHeadersPath: ".",
            cSettings: [
                .define("PLCR_PRIVATE"),
                .headerSearchPath("."),
                // libwebp's ASSERT would put each file's full path, and so this Mac's folders, in the app.
                .define("__FILE__", to: "__FILE_NAME__"),
            ]
        ),
        .target(
            name: "PHPLCrashReporter",
            path: "vendor/PHPLCrashReporter",
            exclude: [
                "Source/dwarf_opstream.hpp",
                "Source/dwarf_stack.hpp",
                "Source/PLCrashAsyncDwarfCFAState.hpp",
                "Source/PLCrashAsyncDwarfCIE.hpp",
                "Source/PLCrashAsyncDwarfEncoding.hpp",
                "Source/PLCrashAsyncDwarfExpression.hpp",
                "Source/PLCrashAsyncDwarfFDE.hpp",
                "Source/PLCrashAsyncDwarfPrimitives.hpp",
                "Source/PLCrashAsyncLinkedList.hpp",
                "Source/PLCrashReport.proto",
                "Dependencies/protobuf-c/generate-pb-c.sh",
                "LICENSE",
                "Resources/PrivacyInfo.xcprivacy",
            ],
            sources: ["Source"],
            publicHeadersPath: "include",
            cSettings: [
                .define("PLCR_PRIVATE"),
                .define("PLCF_RELEASE_BUILD"),
                .define("PLCRASHREPORTER_PREFIX", to: "PH"),
                .define("SWIFT_PACKAGE"),
                .headerSearchPath("Source"),
            ],
            linkerSettings: [.linkedFramework("Foundation")]
        ),
    ]
)
