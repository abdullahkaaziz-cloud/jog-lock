//
//  ChoiceLimit.swift
//  JogLockCore
//
//  How much may be chosen to lock, as a value the choosing screens are given
//  (nil: no limit), so the lock never knows why. The free plan locks one app
//  and no category or website; Plus locks as many as Screen Time allows.
//  It's held only where a choice is made: the app pickers and the websites
//  typed in. Nothing that reads or enforces a saved choice (LockCycle,
//  LockShield, the extensions) ever sees it, so Plus ending unlocks nothing
//  and locks nothing, and a choice saved before stands until it's changed.
//  Ported from Tilawah Key's F1 rules (D104, D105). Foundation only.
//

import Foundation

public struct ChoiceLimit: Equatable, Sendable {
    /// The most apps that may be locked.
    public var apps: Int

    /// What the free plan allows: one app.
    public static let free = ChoiceLimit(apps: 1)

    public init(apps: Int) {
        self.apps = apps
    }

    /// What's chosen to lock: apps by identity, the rest as counts.
    public struct Use<App: Hashable>: Equatable {
        public var apps: Set<App>
        public var categories: Int
        /// Websites picked in Screen Time's list and typed in by name.
        public var websites: Int

        public init(apps: Set<App> = [], categories: Int = 0, websites: Int = 0) {
            self.apps = apps
            self.categories = categories
            self.websites = websites
        }

        public var isEmpty: Bool { apps.isEmpty && categories == 0 && websites == 0 }
    }

    /// Within the limit: apps up to it, and no category or website.
    public func allows<App>(_ use: Use<App>) -> Bool {
        use.categories == 0 && use.websites == 0 && use.apps.count <= apps
    }

    /// What to do with a new choice.
    public enum Verdict<App: Hashable>: Equatable {
        /// Within the limit, or nothing changed: nothing to ask.
        case fits
        /// Over the limit: keep one of these apps, or get Plus.
        case choose(apps: Set<App>)
        /// Over it with no app to keep: only categories or websites.
        case onlyInPlus
        /// The apps are locked until today's run, so the choice can only be
        /// added to, and keeping one would remove the rest: keep what's
        /// saved, or get Plus.
        case lockedAdd
    }

    /// The verdict on `picked`, given what's saved and whether the apps are
    /// locked right now. A saved choice over the limit (from Plus, or from
    /// before the limit) stands: picking it again unchanged fits.
    public func verdict<App>(picked: Use<App>, saved: Use<App>, locked: Bool) -> Verdict<App> {
        if allows(picked) || picked == saved {
            return .fits
        }
        if locked {
            return .lockedAdd
        }
        return picked.apps.isEmpty ? .onlyInPlus : .choose(apps: picked.apps)
    }
}

extension PlusAccess {
    /// What the free plan holds back from choosing: nothing with Plus, in the
    /// free week, or while the store hasn't answered.
    public var choiceLimit: ChoiceLimit? { addsExtras ? nil : .free }
}
