import Foundation
import Testing
@testable import JogLockCore

@Suite("Plus")
struct PlusAccessTests {
    static let now = Date(timeIntervalSince1970: 1_796_000_000)
    static let day: TimeInterval = 24 * 60 * 60

    static func sub(_ plan: PlusPlan = .yearly, in days: Double, trial: Bool = false, renews: Bool = true,
                    billing: Bool = false) -> PlusSubscription {
        PlusSubscription(plan: plan, expires: now.addingTimeInterval(days * day), inTrial: trial, willRenew: renews,
                         billingIssue: billing)
    }

    @Test func aRunningSubscriptionIsPlus() {
        #expect(PlusAccess.resolve(.subscription(Self.sub(in: 30)), remembered: nil, now: Self.now).hasPlus)
        #expect(PlusAccess.resolve(.subscription(Self.sub(in: 5, trial: true)), remembered: nil, now: Self.now)
            == .trial(Self.sub(in: 5, trial: true)))
    }

    @Test func aSubscriptionPastItsEndIsFree() {
        #expect(PlusAccess.resolve(.subscription(Self.sub(in: -1)), remembered: nil, now: Self.now) == .free)
    }

    @Test func offlineKeepsWhatWasLastSeenToTheEndOfItsTerm() {
        let kept = Self.sub(in: 10)
        #expect(PlusAccess.resolve(.nothingCurrent, remembered: kept, now: Self.now) == .subscribed(kept))
    }

    @Test func aRenewingSubscriptionGetsThreeDaysGrace() {
        let kept = Self.sub(in: -2)
        let access = PlusAccess.resolve(.nothingCurrent, remembered: kept, now: Self.now)
        #expect(access.hasPlus)
        #expect(PlusAccess.resolve(.nothingCurrent, remembered: Self.sub(in: -4), now: Self.now) == .free)
    }

    @Test func noGraceWithoutRenewalOrWithABillingProblem() {
        #expect(PlusAccess.resolve(.nothingCurrent, remembered: Self.sub(in: -1, renews: false), now: Self.now) == .free)
        #expect(PlusAccess.resolve(.nothingCurrent, remembered: Self.sub(in: -1, billing: true), now: Self.now) == .free)
    }

    @Test func aTrialPastItsEndBecomesThePlan() {
        let access = PlusAccess.resolve(.nothingCurrent, remembered: Self.sub(in: -1, trial: true), now: Self.now)
        guard case .subscribed(let subscription) = access else {
            Issue.record("expected the plan, got \(access)")
            return
        }
        #expect(!subscription.inTrial)
    }

    @Test func aRefundOrAnotherAppleAccountIsFreeAtOnce() {
        #expect(PlusAccess.resolve(.ended, remembered: Self.sub(in: 30), now: Self.now) == .free)
        #expect(PlusAccess.resolve(.none, remembered: Self.sub(in: 30), now: Self.now) == .free)
    }

    @Test func extrasStayOnWhileTheStoreHasNotAnswered() {
        #expect(PlusAccess.checking.addsExtras)
        #expect(!PlusAccess.free.addsExtras)
        #expect(PlusAccess.subscribed(Self.sub(in: 1)).addsExtras)
    }

    @Test func memoryForgetsTheSubscriptionWhenFreeButKeepsThatPlusWasHad() {
        var memory = PlusMemory()
        memory.note(.subscribed(Self.sub(in: 30)))
        #expect(memory.hadPlus && memory.remembered != nil)
        memory.note(.checking)
        #expect(memory.remembered != nil)
        memory.note(.free)
        #expect(memory.hadPlus && memory.remembered == nil)
    }

    @Test func theYearlySavingIsRoundedDown() {
        let offer = PlusOffer(monthly: .init(plan: .monthly, price: "£3.99", amount: Decimal(string: "3.99")!),
                              yearly: .init(plan: .yearly, price: "£24.99", amount: Decimal(string: "24.99")!),
                              trial: true)
        // 1 - 24.99 / 47.88 = 47.8%
        #expect(offer.saving == 47)
        let none = PlusOffer(monthly: offer.monthly,
                             yearly: .init(plan: .yearly, price: "£60", amount: 60), trial: false)
        #expect(none.saving == nil)
    }

    @Test func revenueCatMayOnlySendReceiptsAndCustomerInformation() {
        let rule = PurchasesNetworkRule()
        func url(_ path: String) -> URL? { URL(string: "https://api.revenuecat.com" + path) }
        #expect(!rule.allows(url: url("/v1/receipts"), method: "POST", started: false))
        #expect(rule.allows(url: url("/v1/receipts"), method: "POST", started: true))
        #expect(rule.allows(url: url("/v1/subscribers/abc"), method: "GET", started: true))
        #expect(rule.allows(url: url("/v1/subscribers/abc/attributes"), method: "POST", started: true))
        #expect(!rule.allows(url: url("/v1/subscribers/abc/offerings"), method: "GET", started: true))
        #expect(!rule.allows(url: url("/v1/diagnostics"), method: "POST", started: true))
        #expect(!rule.allows(url: URL(string: "https://api-diagnostics.revenuecat.com/v1/receipts"), method: "POST",
                             started: true))
        #expect(!rule.allows(url: URL(string: "http://api.revenuecat.com/v1/receipts"), method: "POST", started: true))
    }

    @Test func theFreeWeekReminderComesADayBeforeItTurnsPaid() {
        let trial = Self.sub(in: 5, trial: true)
        #expect(PlusReminder.fireDate(for: .trial(trial), now: Self.now)
            == trial.expires.addingTimeInterval(-Self.day))
        // Cancelled, there's nothing to warn about; nor for a paid plan, or once the day before has passed.
        #expect(PlusReminder.fireDate(for: .trial(Self.sub(in: 5, trial: true, renews: false)), now: Self.now) == nil)
        #expect(PlusReminder.fireDate(for: .subscribed(Self.sub(in: 5)), now: Self.now) == nil)
        #expect(PlusReminder.fireDate(for: .trial(Self.sub(in: 0.5, trial: true)), now: Self.now) == nil)
        #expect(PlusReminder.fireDate(for: .free, now: Self.now) == nil)
    }
}
