//
//  Analytics.swift
//  JogLockTracker
//
//  Usage data, only for someone who says yes (docs/analytics.md), from
//  Tilawah Key's A1 (D102, D103): the person's answer, and the one way an
//  event leaves the app. Main app only, never the extensions, and the only
//  file that imports PostHog. It can never affect a run or the lock: `send`
//  returns nothing, throws nothing and waits for nothing; the SDK's work runs
//  off the main thread; and with no token in the build, or no yes, it does
//  nothing at all. Events only: no screens, taps, replays, flags, surveys or
//  crash reports, no person profile, no location, and the IP address is
//  dropped by PostHog's project setting.
//

import Foundation
import JogLockCore
@preconcurrency import PostHog
import Synchronization

@MainActor
final class Analytics: ObservableObject {
    static let shared = Analytics()

    @Published private(set) var answer: AnalyticsAnswer
    /// A choice that couldn't be saved, in words.
    @Published private(set) var problem: String?
    /// A token in this build: without one nothing is offered, as nothing
    /// could be sent.
    let available: Bool
    private let store: AnalyticsConsentStore

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let store = AnalyticsConsentStore(url: support.appendingPathComponent("analytics-consent-v1.json"))
        let saved = Result { try store.load() }
        self.store = store
        answer = AnalyticsAnswer(saved)
        if case let .failure(error) = saved {
            problem = error.localizedDescription
        }
        available = AnalyticsSink.shared.token != nil
        // Without a yes the SDK isn't even started: it calls PostHog as it
        // starts, opted out or not.
        AnalyticsSink.shared.apply(shares: available && answer == .yes)
    }

    /// The first run still has its question to ask.
    var asks: Bool { available && answer == .notAsked }

    /// Saved first, then applied. A no stops sending even if it couldn't be
    /// saved.
    func choose(shares: Bool) {
        do {
            try store.save(AnalyticsConsent(shares: shares, at: Date(), build: Self.build))
            answer = shares ? .yes : .no
            problem = nil
        } catch {
            answer = .unreadable
            problem = "Your choice couldn't be saved, so nothing is sent: \(error.localizedDescription)"
        }
        AnalyticsSink.shared.apply(shares: available && answer == .yes)
    }

    /// One event, from anywhere. Nothing happens without a yes.
    nonisolated static func send(_ event: AnalyticsEvent) {
        AnalyticsSink.shared.send(event)
    }

    /// Builds run from Xcode are Abdullah's own: filtered out by this.
    nonisolated fileprivate static let variant: String = {
        #if DEBUG
        return "xcode"
        #else
        return "release"
        #endif
    }()

    private static var build: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
    }
}

/// Off the main thread, one at a time and in order, so the SDK's file writes
/// never reach a run or the lock.
private final class AnalyticsSink: Sendable {
    static let shared = AnalyticsSink()

    /// PostHog's project token: public and write-only, but still kept out of
    /// the repository. It's read from `Secrets/posthog-project-token.txt`,
    /// which git ignores and Xcode bundles; a build without it has no usage
    /// data at all.
    let token: String?

    private enum Command: Sendable {
        case start, stop
        case event(AnalyticsEvent)
    }

    private let commands: AsyncStream<Command>.Continuation
    private let host = "https://eu.i.posthog.com"
    /// Whether events are taken at all; checked first, so a no costs nothing.
    private let open = Mutex(false)

    private init() {
        let text = Bundle.main.url(forResource: "posthog-project-token", withExtension: "txt")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        token = text.flatMap { $0.hasPrefix("phc_") && $0.count >= 20 && !$0.contains(" ") ? $0 : nil }
        let (stream, commands) = AsyncStream.makeStream(of: Command.self, bufferingPolicy: .bufferingOldest(1000))
        self.commands = commands
        Task.detached(priority: .utility) { [weak self] in
            var started = false
            for await command in stream {
                self?.run(command, started: &started)
            }
        }
    }

    func apply(shares: Bool) {
        // The gate shuts here, before anything else, and opens only once the
        // start below has been asked for.
        open.withLock { $0 = shares }
        AnalyticsGate.consented.withLock { $0 = shares }
        commands.yield(shares ? .start : .stop)
    }

    func send(_ event: AnalyticsEvent) {
        guard open.withLock({ $0 }) else { return }
        commands.yield(.event(event))
    }

    private func run(_ command: Command, started: inout Bool) {
        switch command {
        case .start:
            guard let token, !started else { return }
            started = true
            PostHogSDK.shared.setup(Self.configuration(token: token, host: host))
        case .stop:
            // Queued events and the random ID go with the SDK's own folder;
            // its close tries one flush, which the gate has already shut. On a
            // launch without a yes, this clears what a stop cut short.
            if started {
                PostHogSDK.shared.close()
            }
            started = false
            Self.deleteStorage()
        case let .event(event):
            guard started else { return }
            var properties = event.properties.mapValues { $0 as Any }
            properties["variant"] = Analytics.variant
            properties["$app_version"] = Self.appVersion
            PostHogSDK.shared.capture(event.name, properties: properties)
        }
    }

    /// "1.0 (4)", as App Store Connect shows it.
    private static let appVersion: String = {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        return build.isEmpty ? short : "\(short) (\(build))"
    }()

    /// Events only: everything else the SDK can do, off. Each option named as
    /// `PostHogConfig.swift` 3.93.0 has it.
    private static func configuration(token: String, host: String) -> PostHogConfig {
        let config = PostHogConfig(projectToken: token, host: host)
        config.captureApplicationLifecycleEvents = false
        config.captureScreenViews = false
        config.enableSwizzling = false
        config.capturePushNotificationSubscriptions = false
        config.capturePushNotificationOpened = false
        config.captureElementInteractions = false
        config.captureSwiftUIElementInteractions = false
        config.rageClickConfig.enabled = false
        config.sessionReplay = false
        config.surveys = false
        config.errorTrackingConfig.autoCapture = false
        config.preloadFeatureFlags = false
        config.sendFeatureFlagEvent = false
        config.featureFlagRequestMaxRetries = 0
        config.setDefaultPersonProperties = false
        config.personProfiles = .never
        config.disableGeoIp = true
        config.setBeforeSend([
            { event in
                guard let allowed = AnalyticsFilter.allowed(name: event.event, properties: event.properties) else {
                    return nil
                }
                event.properties = allowed
                return event
            },
        ])
        let session = URLSessionConfiguration.default
        session.protocolClasses = [AnalyticsGate.self] + (session.protocolClasses ?? [])
        session.httpCookieStorage = nil
        session.urlCache = nil
        config.urlSessionConfiguration = session
        return config
    }

    /// `Application Support/<bundle ID>`, where the SDK keeps its queue and
    /// random ID (`PostHogStorage.swift`).
    private static func deleteStorage() {
        guard let bundle = Bundle.main.bundleIdentifier else { return }
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(bundle)
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        // Not saved state: a queue and an ID. If it can't go now, the next
        // launch without a yes tries again.
        try? FileManager.default.removeItem(at: folder)
    }
}

/// In front of every request the SDK makes: it takes those
/// `AnalyticsNetworkRule` refuses and fails them here, on the iPhone; those
/// it allows go on as usual. @unchecked Sendable: URLProtocol isn't, and an
/// instance is only used by the loading system that made it.
final class AnalyticsGate: URLProtocol, @unchecked Sendable {
    fileprivate static let consented = Mutex(false)
    private static let rule = AnalyticsNetworkRule()

    override class func canInit(with request: URLRequest) -> Bool {
        let consented = consented.withLock { $0 }
        return !rule.allows(url: request.url, method: request.httpMethod, consented: consented)
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
    }

    override func stopLoading() {}
}
