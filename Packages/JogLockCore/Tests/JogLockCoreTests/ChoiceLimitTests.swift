import Foundation
import Testing
@testable import JogLockCore

@Suite("The free plan's one app")
struct ChoiceLimitTests {
    typealias Use = ChoiceLimit.Use<String>
    let limit = ChoiceLimit.free

    @Test func oneAppFits() {
        #expect(limit.allows(Use(apps: ["a"])))
        #expect(limit.allows(Use()))
        #expect(limit.verdict(picked: Use(apps: ["a"]), saved: Use(), locked: false) == .fits)
    }

    @Test func twoAppsAskWhichToKeep() {
        #expect(!limit.allows(Use(apps: ["a", "b"])))
        #expect(limit.verdict(picked: Use(apps: ["a", "b"]), saved: Use(), locked: false) == .choose(apps: ["a", "b"]))
    }

    @Test func categoriesAndWebsitesAreInPlus() {
        #expect(!limit.allows(Use(categories: 1)))
        #expect(!limit.allows(Use(websites: 1)))
        #expect(limit.verdict(picked: Use(categories: 2), saved: Use(), locked: false) == .onlyInPlus)
        #expect(limit.verdict(picked: Use(websites: 1), saved: Use(), locked: false) == .onlyInPlus)
        // An app with them: keep the app on its own.
        #expect(limit.verdict(picked: Use(apps: ["a"], categories: 1), saved: Use(), locked: false)
            == .choose(apps: ["a"]))
        #expect(limit.verdict(picked: Use(apps: ["a"], websites: 3), saved: Use(), locked: false)
            == .choose(apps: ["a"]))
    }

    @Test func aSavedChoiceOverTheLimitStandsUntilItChanges() {
        let saved = Use(apps: ["a", "b", "c"], categories: 1, websites: 2)
        #expect(limit.verdict(picked: saved, saved: saved, locked: false) == .fits)
        #expect(limit.verdict(picked: saved, saved: saved, locked: true) == .fits)
        // Changed, it's asked about.
        #expect(limit.verdict(picked: Use(apps: ["a", "b"]), saved: saved, locked: false) == .choose(apps: ["a", "b"]))
        // Brought down to one app, it fits.
        #expect(limit.verdict(picked: Use(apps: ["c"]), saved: saved, locked: false) == .fits)
    }

    @Test func whileLockedAnAdditionPastTheLimitKeepsWhatIsSaved() {
        let saved = Use(apps: ["a"])
        #expect(limit.verdict(picked: Use(apps: ["a", "b"]), saved: saved, locked: true) == .lockedAdd)
        #expect(limit.verdict(picked: Use(apps: ["a"], categories: 1), saved: saved, locked: true) == .lockedAdd)
        #expect(limit.verdict(picked: Use(apps: ["a"]), saved: saved, locked: true) == .fits)
    }

    @Test func plusHasNoLimit() {
        let sub = PlusSubscription(plan: .yearly, expires: Date().addingTimeInterval(86_400), inTrial: true,
                                   willRenew: true)
        #expect(PlusAccess.trial(sub).choiceLimit == nil)
        #expect(PlusAccess.subscribed(sub).choiceLimit == nil)
        #expect(PlusAccess.checking.choiceLimit == nil)
        #expect(PlusAccess.free.choiceLimit == .free)
    }
}
