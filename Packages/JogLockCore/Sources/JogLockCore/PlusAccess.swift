//
//  PlusAccess.swift
//  JogLockCore
//
//  Jog for It Plus: what a person has bought, as the App Store says it, and
//  what the app makes of that. Foundation only, so `swift test` checks it on
//  any Mac or Linux machine. Only what Plus adds reads it (more than one app
//  chosen to lock, categories and websites, run-only apps, coach voices,
//  splits, the month in review, reels, shoes), and the free plan's limit is
//  held only where apps are chosen (ChoiceLimit): the lock, runs, distance
//  and unlocking never ask, so a store that is slow, offline or failing can
//  never keep an app locked or open one. Ported from Tilawah Key's F1 rules
//  (D104, D105).
//

import Foundation

public enum PlusPlan: String, CaseIterable, Sendable, Codable {
    case monthly, yearly
}

/// One Plus subscription, as StoreKit reports it for this Apple Account.
public struct PlusSubscription: Equatable, Sendable, Codable {
    public var plan: PlusPlan
    /// When it ends, or renews.
    public var expires: Date
    /// In its 7-day free trial (an App Store introductory offer).
    public var inTrial: Bool
    /// It renews unless cancelled.
    public var willRenew: Bool
    /// The App Store couldn't charge, and is trying again.
    public var billingIssue: Bool

    public init(plan: PlusPlan, expires: Date, inTrial: Bool, willRenew: Bool, billingIssue: Bool = false) {
        self.plan = plan
        self.expires = expires
        self.inTrial = inTrial
        self.willRenew = willRenew
        self.billingIssue = billingIssue
    }
}

/// What the app knows of Plus. Never more than the store said, and only ever
/// used for what Plus adds.
public enum PlusAccess: Equatable, Sendable {
    /// The store hasn't answered yet, or can't.
    case checking
    case free
    case trial(PlusSubscription)
    case subscribed(PlusSubscription)

    /// The store's answer: a subscription that hasn't ended, or none.
    public init(_ subscription: PlusSubscription?, now: Date) {
        guard let subscription, subscription.expires > now else {
            self = .free
            return
        }
        self = subscription.inTrial ? .trial(subscription) : .subscribed(subscription)
    }

    public var subscription: PlusSubscription? {
        switch self {
        case .trial(let subscription), .subscribed(let subscription): subscription
        case .checking, .free: nil
        }
    }

    public var hasPlus: Bool { subscription != nil }

    /// A little past its end, a subscription that renews is kept: the renewal
    /// may have happened without the iPhone hearing of it yet.
    public static let renewalGrace: TimeInterval = 3 * 24 * 60 * 60

    /// What the app makes of the store's answer, given the subscription it
    /// last saw. A subscription the store lists is Plus while it runs. Nothing
    /// current isn't, by itself, the end: an iPhone that's offline, or hasn't
    /// heard of a renewal yet, lists nothing current. So for an Apple Account
    /// that has bought Plus before, what was last seen stands to the end of its
    /// term, and three days past it if it renews. A refund ends it at once. An
    /// Apple Account that has never bought it is free, whatever this iPhone
    /// remembers of another one.
    public static func resolve(_ answer: PlusStoreAnswer, remembered: PlusSubscription?, now: Date) -> PlusAccess {
        switch answer {
        case .subscription(let subscription):
            return PlusAccess(subscription, now: now)
        case .ended, .none:
            return .free
        case .nothingCurrent:
            guard var kept = remembered else { return .free }
            let grace = kept.willRenew && !kept.billingIssue ? renewalGrace : 0
            guard kept.expires.addingTimeInterval(grace) > now else { return .free }
            // Past its end it's no longer the free week: that renews into the plan.
            if kept.expires <= now {
                kept.inTrial = false
            }
            return kept.inTrial ? .trial(kept) : .subscribed(kept)
        }
    }

    /// What Plus adds is on: with Plus, and while the store hasn't answered,
    /// so someone who has paid never sees a Plus badge flash at launch, and a
    /// store that can't answer never takes anything away.
    public var addsExtras: Bool { self == .checking || hasPlus }
}

/// What the App Store said when asked what a person has.
public enum PlusStoreAnswer: Equatable, Sendable {
    /// A subscription that hasn't ended.
    case subscription(PlusSubscription)
    /// Nothing current, from an Apple Account that has bought Plus before: it
    /// ended, or the iPhone is offline or yet to hear of a renewal.
    case nothingCurrent
    /// An Apple Account that has never bought it.
    case none
    /// A refund.
    case ended
}

/// What the paywall offers: the two plans as the store writes them for this
/// person, and whether the free week is theirs.
public struct PlusOffer: Equatable, Sendable {
    public struct Option: Equatable, Sendable {
        public var plan: PlusPlan
        /// As the store writes it: "£3.99".
        public var price: String
        public var amount: Decimal
        /// What a month comes to, written the same way; nil for the monthly plan.
        public var perMonth: String?

        public init(plan: PlusPlan, price: String, amount: Decimal, perMonth: String? = nil) {
            self.plan = plan
            self.price = price
            self.amount = amount
            self.perMonth = perMonth
        }
    }

    public var monthly: Option
    public var yearly: Option
    /// The 7-day free trial is offered to this Apple Account: the store says
    /// so, and says no once they've had one.
    public var trial: Bool

    public init(monthly: Option, yearly: Option, trial: Bool) {
        self.monthly = monthly
        self.yearly = yearly
        self.trial = trial
    }

    public func option(_ plan: PlusPlan) -> Option {
        plan == .monthly ? monthly : yearly
    }

    /// What the yearly plan saves against twelve months of the monthly one, in
    /// whole percent, rounded down so it's never overstated; nil unless it saves.
    public var saving: Int? {
        let year = monthly.amount * 12
        guard year > 0, yearly.amount > 0, yearly.amount < year else { return nil }
        let share = (year - yearly.amount) / year * 100
        let percent = Int(NSDecimalNumber(decimal: share).doubleValue.rounded(.down))
        return percent > 0 ? percent : nil
    }
}

/// What a tap on Start leads to.
public enum PlusPurchase: Equatable, Sendable {
    case purchased, cancelled
    /// Ask to Buy, or a payment the App Store is still taking.
    case pending
}

/// The one reminder before a free week turns into a paid plan: a day before
/// it ends, and only for a free week that will renew.
public enum PlusReminder {
    public static let identifier = "plus-trial-ending"
    public static let lead: TimeInterval = 24 * 60 * 60

    public static func fireDate(for access: PlusAccess, now: Date) -> Date? {
        guard case .trial(let subscription) = access, subscription.willRenew else { return nil }
        let date = subscription.expires.addingTimeInterval(-lead)
        return date > now ? date : nil
    }
}

/// What's remembered about Plus on this iPhone. Nothing in it decides the
/// lock, runs or unlocking.
public struct PlusMemory: Codable, Equatable, Sendable {
    /// Plus was seen on this iPhone.
    public var hadPlus = false
    /// The subscription last seen running, so Plus isn't lost while the App
    /// Store can't be reached (`PlusAccess.resolve`).
    public var remembered: PlusSubscription?

    public init(hadPlus: Bool = false, remembered: PlusSubscription? = nil) {
        self.hadPlus = hadPlus
        self.remembered = remembered
    }

    /// What the store said just now.
    public mutating func note(_ access: PlusAccess) {
        switch access {
        case .checking:
            break
        case .trial(let subscription), .subscribed(let subscription):
            hadPlus = true
            remembered = subscription
        case .free:
            remembered = nil
        }
    }
}

/// The only requests RevenueCat's SDK may make, once someone has started Plus
/// or restored, and only to its API host: a purchase's receipt, the customer's
/// information and the customer's attributes. Its offerings, remote
/// configuration, diagnostics, paywall events and every other host are refused
/// on the iPhone (`PurchasesGate` in the app).
public struct PurchasesNetworkRule: Equatable, Sendable {
    public var scheme = "https"
    public var host = "api.revenuecat.com"
    public var port: Int?

    public init(scheme: String = "https", host: String = "api.revenuecat.com", port: Int? = nil) {
        self.scheme = scheme
        self.host = host
        self.port = port
    }

    public func allows(url: URL?, method: String?, started: Bool) -> Bool {
        guard started, let url, url.scheme == scheme, url.host == host, url.port == port else { return false }
        let parts = url.path.split(separator: "/").map(String.init)
        guard parts.first == "v1" else { return false }
        switch (method, Array(parts.dropFirst())) {
        case ("POST", let rest) where rest == ["receipts"]:
            return true
        case ("GET", let rest) where rest.count == 2 && rest[0] == "subscribers":
            return true
        case ("POST", let rest) where rest.count == 3 && rest[0] == "subscribers" && rest[2] == "attributes":
            return true
        default:
            return false
        }
    }
}
