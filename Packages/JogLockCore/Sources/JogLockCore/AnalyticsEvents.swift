//
//  AnalyticsEvents.swift
//  JogLockCore
//
//  Usage data, for the person who says yes to sharing it (docs/analytics.md):
//  where the first run is left, whether runs end with the apps open, what
//  goes wrong, and how Plus is found. Each event is sent once, when the
//  thing happens. Every property is a yes or no, a count, or a value from a
//  fixed list, so free text can't be passed: never a route, a place, a
//  distance, a pace, a time, steps, an app's or website's name, a buddy, or
//  an error's text. Ported from Tilawah Key's A1 (D102, D103). Foundation
//  only, so `swift test` checks it anywhere.
//

import Foundation

public enum AnalyticsEvent: Equatable, Sendable {
    /// The first run's pages after the question about usage data: nothing is
    /// sent before a yes.
    public enum Step: String, CaseIterable, Sendable {
        case apps, distance, ready
        case screenTime = "screen_time"
    }

    /// Where something was chosen or asked.
    public enum Place: String, CaseIterable, Sendable {
        case firstRun = "first_run"
        case lockTab = "lock_tab"
    }

    public enum Permission: String, CaseIterable, Sendable { case allowed, refused }

    public enum Location: String, CaseIterable, Sendable { case allowed, refused, approximate }

    public enum Motion: String, CaseIterable, Sendable { case allowed, refused, unavailable }

    public enum Plan: String, CaseIterable, Sendable {
        case daily, weekly
        case fiveK = "five_k"
    }

    /// The daily target, in bands: a setting, never a run.
    public enum Goal: String, CaseIterable, Sendable {
        case underOne = "under_1_km"
        case oneToTwo = "1_to_2_km"
        case twoToFour = "2_to_4_km"
        case fourToSix = "4_to_6_km"
        case overSix = "over_6_km"

        public init(km: Double) {
            switch km {
            case ..<1: self = .underOne
            case ..<2: self = .oneToTwo
            case ..<4: self = .twoToFour
            case ..<6: self = .fourToSix
            default: self = .overSix
            }
        }
    }

    public enum RunMode: String, CaseIterable, Sendable { case outdoor, treadmill }

    /// How a run ended, as the lock saw it.
    public enum RunOutcome: String, CaseIterable, Sendable {
        /// The run met what it had to cover.
        case goalMet = "goal_met"
        case stoppedEarly = "stopped_early"
        /// Steps couldn't be checked, so its distance didn't count.
        case notCounted = "not_counted"
    }

    public enum RunProblem: String, CaseIterable, Sendable {
        case locationOff = "location_off"
        case approximateLocation = "approximate_location"
        case locationStopped = "location_stopped"
        case motionOff = "motion_off"
        case noStepCounter = "no_step_counter"
        /// Distance driven or cycled, not counted.
        case vehicle
        /// GPS distance the steps can't explain, not counted.
        case stepsDontMatch = "steps_dont_match"
        case logFailed = "log_failed"
    }

    public enum UnlockedBy: String, CaseIterable, Sendable { case run, buddy }

    public enum LockStop: String, CaseIterable, Sendable {
        case turnedOff = "turned_off"
        case accessLost = "access_lost"
    }

    /// The free plan's question when a pick goes past one app.
    public enum Limit: String, CaseIterable, Sendable {
        case choose, ended
        case onlyInPlus = "only_in_plus"
        case lockedAdd = "locked_add"
    }

    public enum LimitAnswer: String, CaseIterable, Sendable { case kept, plus, closed }

    /// What opened the paywall.
    public enum PaywallSource: String, CaseIterable, Sendable {
        case settings, limit, websites, ended, voices, splits, review, reels, shoes
        case runOnly = "run_only"
    }

    public enum PaywallResult: String, CaseIterable, Sendable { case dismissed, purchased, restored }

    public enum Shared: String, CaseIterable, Sendable { case card, reel }

    public enum ShareAction: String, CaseIterable, Sendable { case share, save }

    public enum Buddy: String, CaseIterable, Sendable { case created, joined, left }

    case appOpened
    case onboardingStepViewed(Step)
    case onboardingCompleted(plan: Plan, goal: Goal, lockSetUp: Bool, restDays: Int)
    case screenTimePermission(Permission, place: Place)
    case locationPermission(Location)
    case motionPermission(Motion)
    case appsChosen(apps: Int, categories: Int, websites: Int, place: Place)
    case freeLimit(Limit, answer: LimitAnswer, place: Place)
    case runStarted(mode: RunMode, locked: Bool)
    case runFinished(mode: RunMode, outcome: RunOutcome)
    case runProblem(RunProblem)
    case appsUnlocked(by: UnlockedBy)
    case borrowed
    case bankedMinutesUsed
    case lockStopped(LockStop)
    case planChanged(plan: Plan, goal: Goal)
    case runShared(Shared, action: ShareAction)
    case buddyTeam(Buddy)
    case paywallViewed(source: PaywallSource)
    case paywallClosed(source: PaywallSource, result: PaywallResult)
    case trialStarted(plan: PlusPlan)
    case subscriptionStarted(plan: PlusPlan, fromTrial: Bool)
    case subscriptionEnded(plan: PlusPlan, wasTrial: Bool)

    public var name: String {
        switch self {
        case .appOpened: "app_opened"
        case .onboardingStepViewed: "onboarding_step_viewed"
        case .onboardingCompleted: "onboarding_completed"
        case .screenTimePermission: "screen_time_permission"
        case .locationPermission: "location_permission"
        case .motionPermission: "motion_permission"
        case .appsChosen: "apps_chosen"
        case .freeLimit: "free_limit"
        case .runStarted: "run_started"
        case .runFinished: "run_finished"
        case .runProblem: "run_problem"
        case .appsUnlocked: "apps_unlocked"
        case .borrowed: "borrowed"
        case .bankedMinutesUsed: "banked_minutes_used"
        case .lockStopped: "lock_stopped"
        case .planChanged: "plan_changed"
        case .runShared: "run_shared"
        case .buddyTeam: "buddy_team"
        case .paywallViewed: "paywall_viewed"
        case .paywallClosed: "paywall_closed"
        case .trialStarted: "trial_started"
        case .subscriptionStarted: "subscription_started"
        case .subscriptionEnded: "subscription_ended"
        }
    }

    public var properties: [String: any Sendable] {
        switch self {
        case .appOpened, .borrowed, .bankedMinutesUsed:
            return [:]
        case .onboardingStepViewed(let step):
            return ["step": step.rawValue]
        case .onboardingCompleted(let plan, let goal, let lockSetUp, let restDays):
            return ["plan": plan.rawValue, "goal": goal.rawValue, "lock_set_up": lockSetUp, "rest_days": restDays]
        case .screenTimePermission(let result, let place):
            return ["result": result.rawValue, "place": place.rawValue]
        case .locationPermission(let result):
            return ["result": result.rawValue]
        case .motionPermission(let result):
            return ["result": result.rawValue]
        case .appsChosen(let apps, let categories, let websites, let place):
            return ["apps": apps, "categories": categories, "websites": websites, "place": place.rawValue]
        case .freeLimit(let kind, let answer, let place):
            return ["kind": kind.rawValue, "answer": answer.rawValue, "place": place.rawValue]
        case .runStarted(let mode, let locked):
            return ["mode": mode.rawValue, "locked": locked]
        case .runFinished(let mode, let outcome):
            return ["mode": mode.rawValue, "outcome": outcome.rawValue]
        case .runProblem(let kind):
            return ["kind": kind.rawValue]
        case .appsUnlocked(let by):
            return ["by": by.rawValue]
        case .lockStopped(let reason):
            return ["reason": reason.rawValue]
        case .planChanged(let plan, let goal):
            return ["plan": plan.rawValue, "goal": goal.rawValue]
        case .runShared(let kind, let action):
            return ["kind": kind.rawValue, "action": action.rawValue]
        case .buddyTeam(let change):
            return ["change": change.rawValue]
        case .paywallViewed(let source):
            return ["source": source.rawValue]
        case .paywallClosed(let source, let result):
            return ["source": source.rawValue, "result": result.rawValue]
        case .trialStarted(let plan):
            return ["plan": plan.rawValue]
        case .subscriptionStarted(let plan, let fromTrial):
            return ["plan": plan.rawValue, "from_trial": fromTrial]
        case .subscriptionEnded(let plan, let wasTrial):
            return ["plan": plan.rawValue, "was_trial": wasTrial]
        }
    }
}

/// What may leave the iPhone. PostHog's `beforeSend` passes every event
/// through this, after the SDK has added what it knows, so whatever a later
/// SDK adds is dropped too. An event not listed is dropped whole; on a listed
/// event, a property not listed, or a value it doesn't allow, is dropped.
public enum AnalyticsFilter {
    public enum Allowed: Sendable {
        case number(ClosedRange<Int>)
        case flag
        case word(Set<String>)
        /// The app's version, the iPhone's model, the iOS version: as the system or the build writes them.
        case shape(String)
    }

    private static let count = Allowed.number(0...1_000)

    private static func word<Value: CaseIterable & RawRepresentable>(_: Value.Type) -> Allowed
    where Value.RawValue == String {
        .word(Set(Value.allCases.map(\.rawValue)))
    }

    public static let events: [String: [String: Allowed]] = {
        typealias Event = AnalyticsEvent
        let plan = word(PlusPlan.self)
        return [
            "app_opened": [:],
            "onboarding_step_viewed": ["step": word(Event.Step.self)],
            "onboarding_completed": [
                "plan": word(Event.Plan.self), "goal": word(Event.Goal.self), "lock_set_up": .flag,
                "rest_days": .number(0...7),
            ],
            "screen_time_permission": ["result": word(Event.Permission.self), "place": word(Event.Place.self)],
            "location_permission": ["result": word(Event.Location.self)],
            "motion_permission": ["result": word(Event.Motion.self)],
            "apps_chosen": [
                "apps": count, "categories": count, "websites": count, "place": word(Event.Place.self),
            ],
            "free_limit": [
                "kind": word(Event.Limit.self), "answer": word(Event.LimitAnswer.self), "place": word(Event.Place.self),
            ],
            "run_started": ["mode": word(Event.RunMode.self), "locked": .flag],
            "run_finished": ["mode": word(Event.RunMode.self), "outcome": word(Event.RunOutcome.self)],
            "run_problem": ["kind": word(Event.RunProblem.self)],
            "apps_unlocked": ["by": word(Event.UnlockedBy.self)],
            "borrowed": [:],
            "banked_minutes_used": [:],
            "lock_stopped": ["reason": word(Event.LockStop.self)],
            "plan_changed": ["plan": word(Event.Plan.self), "goal": word(Event.Goal.self)],
            "run_shared": ["kind": word(Event.Shared.self), "action": word(Event.ShareAction.self)],
            "buddy_team": ["change": word(Event.Buddy.self)],
            "paywall_viewed": ["source": word(Event.PaywallSource.self)],
            "paywall_closed": ["source": word(Event.PaywallSource.self), "result": word(Event.PaywallResult.self)],
            "trial_started": ["plan": plan],
            "subscription_started": ["plan": plan, "from_trial": .flag],
            "subscription_ended": ["plan": plan, "was_trial": .flag],
        ]
    }()

    /// On every event, and nothing else: the app's version, the iPhone's
    /// model, the iOS version and `variant` (xcode or release, so Abdullah's
    /// own builds from Xcode can be filtered out).
    public static let context: [String: Allowed] = [
        "$app_version": .shape(#"^[0-9]+\.[0-9]+(\.[0-9]+)?( \([0-9]+\))?$"#),
        "$device_model": .shape(#"^[A-Za-z0-9,._-]{1,32}$"#),
        "$os_version": .shape(#"^[0-9]+(\.[0-9]+){0,2}$"#),
        "variant": .word(["xcode", "release"]),
    ]

    /// Not data: what tells PostHog to keep no person profile and look up no
    /// location. Set here, whatever came in.
    public static let instructions: [String: Bool] = ["$process_person_profile": false, "$geoip_disable": true]

    /// What may be sent of an event; nil drops it whole.
    public static func allowed(name: String, properties: [String: Any]) -> [String: Any]? {
        guard let listed = events[name] else { return nil }
        var kept: [String: Any] = instructions
        for (key, value) in properties {
            guard let rule = listed[key] ?? context[key], passes(value, rule) else { continue }
            kept[key] = value
        }
        return kept
    }

    private static func passes(_ value: Any, _ rule: Allowed) -> Bool {
        switch rule {
        case .flag: return isFlag(value)
        case .number(let range): return !isFlag(value) && (value as? Int).map(range.contains) ?? false
        case .word(let words): return (value as? String).map(words.contains) ?? false
        case .shape(let pattern): return (value as? String)?.range(of: pattern, options: .regularExpression) != nil
        }
    }

    /// A Foundation number can read as both a number and a yes or no: only a
    /// real yes or no counts as one.
    private static func isFlag(_ value: Any) -> Bool {
        #if canImport(Darwin)
        guard let number = value as? NSNumber else { return false }
        return CFGetTypeID(number) == CFBooleanGetTypeID()
        #else
        return value is Bool
        #endif
    }
}

/// The only way out of the iPhone for usage data: PostHog's SDK asks its
/// server for configuration as it starts and flushes its queue as it closes,
/// so every request it makes passes this rule. Only with a yes, only event
/// batches, only to the EU host. No configuration, flags, replay or anything
/// else.
public struct AnalyticsNetworkRule: Equatable, Sendable {
    public var scheme = "https"
    public var host = "eu.i.posthog.com"
    public var port: Int?

    public init(scheme: String = "https", host: String = "eu.i.posthog.com", port: Int? = nil) {
        self.scheme = scheme
        self.host = host
        self.port = port
    }

    public func allows(url: URL?, method: String?, consented: Bool) -> Bool {
        guard consented, let url, method == "POST" else { return false }
        return url.scheme == scheme && url.host == host && url.port == port
            && (url.path == "/batch" || url.path == "/batch/")
    }
}

/// A person's answer on sharing usage data, in its own file in Application
/// Support (never shown in Files). No file: not asked yet. An answer that
/// can't be read fails closed: nothing is sent, and the file is left as it is.
public struct AnalyticsConsent: Codable, Equatable, Sendable {
    public var schema = 1
    public var shares: Bool
    public var at: Date
    /// The build that saved it.
    public var build: String

    public init(shares: Bool, at: Date, build: String) {
        self.shares = shares
        self.at = at
        self.build = build
    }

    public var valid: Bool { schema == 1 && !build.isEmpty }
}

public struct AnalyticsConsentStore: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load() throws -> AnalyticsConsent? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let consent = try decoder.decode(AnalyticsConsent.self, from: Data(contentsOf: url))
            guard consent.valid else { throw AnalyticsConsentError.unreadable }
            return consent
        } catch {
            throw AnalyticsConsentError.unreadable
        }
    }

    public func save(_ consent: AnalyticsConsent) throws {
        guard consent.valid else { throw AnalyticsConsentError.unreadable }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(consent).write(to: url, options: .atomic)
    }
}

public enum AnalyticsConsentError: LocalizedError, Sendable {
    case unreadable

    public var errorDescription: String? {
        "Your choice couldn't be read, so nothing is sent."
    }
}

/// Where a person's answer leaves the app.
public enum AnalyticsAnswer: Equatable, Sendable {
    case notAsked, yes, no
    /// The saved answer couldn't be read: nothing is sent, nothing is asked,
    /// and the file stays as it is.
    case unreadable

    public init(_ saved: Result<AnalyticsConsent?, Error>) {
        switch saved {
        case .failure: self = .unreadable
        case .success(nil): self = .notAsked
        case .success(let consent?): self = consent.shares ? .yes : .no
        }
    }
}
