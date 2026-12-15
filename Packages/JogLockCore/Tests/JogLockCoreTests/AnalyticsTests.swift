import Foundation
import Testing
@testable import JogLockCore

@Suite("Usage data: what may leave the iPhone")
struct AnalyticsTests {
    @Test func everyEventPassesTheFilterWhole() {
        let events: [AnalyticsEvent] = [
            .appOpened,
            .onboardingStepViewed(.screenTime),
            .onboardingCompleted(plan: .fiveK, goal: .init(km: 0.2), lockSetUp: true, restDays: 2),
            .screenTimePermission(.refused, place: .firstRun),
            .locationPermission(.approximate),
            .motionPermission(.unavailable),
            .appsChosen(apps: 1, categories: 0, websites: 0, place: .lockTab),
            .freeLimit(.onlyInPlus, answer: .plus, place: .firstRun),
            .runStarted(mode: .treadmill, locked: true),
            .runFinished(mode: .outdoor, outcome: .goalMet),
            .runProblem(.stepsDontMatch),
            .appsUnlocked(by: .buddy),
            .borrowed,
            .bankedMinutesUsed,
            .lockStopped(.accessLost),
            .planChanged(plan: .weekly, goal: .fourToSix),
            .runShared(.reel, action: .share),
            .buddyTeam(.joined),
            .paywallViewed(source: .runOnly),
            .paywallClosed(source: .limit, result: .purchased),
            .trialStarted(plan: .yearly),
            .subscriptionStarted(plan: .monthly, fromTrial: true),
            .subscriptionEnded(plan: .yearly, wasTrial: false),
        ]
        for event in events {
            let properties = event.properties.mapValues { $0 as Any }
            let kept = AnalyticsFilter.allowed(name: event.name, properties: properties)
            #expect(kept != nil, "\(event.name) was dropped")
            let keys = Set(kept.map { Array($0.keys) } ?? [])
            #expect(keys == Set(properties.keys).union(AnalyticsFilter.instructions.keys),
                    "\(event.name) lost a property")
        }
    }

    @Test func anEventNotListedIsDroppedWhole() {
        #expect(AnalyticsFilter.allowed(name: "$screen", properties: ["$screen_name": "Today"]) == nil)
        #expect(AnalyticsFilter.allowed(name: "$app_opened", properties: [:]) == nil)
        #expect(AnalyticsFilter.allowed(name: "run_finished_with_route", properties: [:]) == nil)
    }

    @Test func whatAnSDKAddsIsDropped() throws {
        let kept = try #require(AnalyticsFilter.allowed(name: "run_finished", properties: [
            "mode": "outdoor", "outcome": "goal_met",
            "distance_m": 5_012, "route": "51.5,-0.1", "$ip": "203.0.113.4", "$set": ["name": "x"],
            "$app_version": "1.0 (4)", "$device_model": "iPhone17,1", "$os_version": "26.2", "variant": "release",
            "$locale": "en-GB", "$timezone": "Europe/London", "$screen_width": 402,
        ]))
        #expect(kept["distance_m"] == nil)
        #expect(kept["route"] == nil)
        #expect(kept["$ip"] == nil)
        #expect(kept["$set"] == nil)
        #expect(kept["$locale"] == nil)
        #expect(kept["$timezone"] == nil)
        #expect(kept["$screen_width"] == nil)
        #expect(kept["$app_version"] as? String == "1.0 (4)")
        #expect(kept["variant"] as? String == "release")
        #expect(kept["$process_person_profile"] as? Bool == false)
        #expect(kept["$geoip_disable"] as? Bool == true)
    }

    @Test func freeTextNeverPassesAsAWord() throws {
        let kept = try #require(AnalyticsFilter.allowed(name: "run_problem", properties: ["kind": "GPS lost near 12 High St"]))
        #expect(kept["kind"] == nil)
        let opened = try #require(AnalyticsFilter.allowed(name: "app_opened", properties: [
            "$device_model": "Abdullah's iPhone", "variant": "debug",
        ]))
        #expect(opened["$device_model"] == nil)
        #expect(opened["variant"] == nil)
    }

    @Test func countsStayCountsAndFlagsStayFlags() throws {
        let kept = try #require(AnalyticsFilter.allowed(name: "apps_chosen", properties: [
            "apps": 3, "categories": true, "websites": 5_000, "place": "lock_tab",
        ]))
        #expect(kept["apps"] as? Int == 3)
        #expect(kept["categories"] == nil)
        #expect(kept["websites"] == nil)
        let flags = try #require(AnalyticsFilter.allowed(name: "run_started", properties: ["mode": "outdoor", "locked": 1]))
        #expect(flags["locked"] == nil)
    }

    @Test func goalBands() {
        #expect(AnalyticsEvent.Goal(km: 0.2) == .underOne)
        #expect(AnalyticsEvent.Goal(km: 1) == .oneToTwo)
        #expect(AnalyticsEvent.Goal(km: 3.5) == .twoToFour)
        #expect(AnalyticsEvent.Goal(km: 5) == .fourToSix)
        #expect(AnalyticsEvent.Goal(km: 10) == .overSix)
    }

    @Test func onlyEventBatchesToTheEUHostWithAYes() {
        let rule = AnalyticsNetworkRule()
        let batch = URL(string: "https://eu.i.posthog.com/batch")
        #expect(rule.allows(url: batch, method: "POST", consented: true))
        #expect(rule.allows(url: URL(string: "https://eu.i.posthog.com/batch/"), method: "POST", consented: true))
        #expect(!rule.allows(url: batch, method: "POST", consented: false))
        #expect(!rule.allows(url: batch, method: "GET", consented: true))
        #expect(!rule.allows(url: URL(string: "https://eu.i.posthog.com/flags/?v=2"), method: "POST", consented: true))
        #expect(!rule.allows(url: URL(string: "https://eu.i.posthog.com/s/"), method: "POST", consented: true))
        #expect(!rule.allows(url: URL(string: "https://us.i.posthog.com/batch"), method: "POST", consented: true))
        #expect(!rule.allows(url: URL(string: "http://eu.i.posthog.com/batch"), method: "POST", consented: true))
        #expect(!rule.allows(url: URL(string: "https://eu.i.posthog.com:8443/batch"), method: "POST", consented: true))
        #expect(!rule.allows(url: nil, method: "POST", consented: true))
    }

    @Test func theAnswerIsKeptAndAnUnreadableOneFailsClosed() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = AnalyticsConsentStore(url: folder.appendingPathComponent("analytics-consent.json"))
        #expect(AnalyticsAnswer(Result { try store.load() }) == .notAsked)
        try store.save(AnalyticsConsent(shares: true, at: Date(timeIntervalSince1970: 1_800_000_000), build: "4"))
        #expect(AnalyticsAnswer(Result { try store.load() }) == .yes)
        try store.save(AnalyticsConsent(shares: false, at: Date(timeIntervalSince1970: 1_800_000_100), build: "4"))
        #expect(AnalyticsAnswer(Result { try store.load() }) == .no)
        try Data("not json".utf8).write(to: store.url)
        #expect(AnalyticsAnswer(Result { try store.load() }) == .unreadable)
        // Left as it is: the file isn't overwritten to clear the error.
        #expect(try Data(contentsOf: store.url) == Data("not json".utf8))
    }
}
