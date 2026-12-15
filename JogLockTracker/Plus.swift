//
//  Plus.swift
//  JogLockTracker
//
//  Jog for It Plus on this iPhone: what the App Store says a person has, the
//  paywall's offer, purchases and restores. The free plan locks one app at a
//  time; Plus lets more be chosen (apps, categories and websites), and adds
//  run-only apps, coach voices, splits, the month in review, reels and shoe
//  mileage. The limit is held only where apps are chosen (`choiceLimit`):
//  the lock, runs, distance and unlocking never ask Plus anything, so a store
//  that's slow, offline or failing can never keep an app locked or open one.
//  Without the store in the build there's no Plus, and nothing is limited.
//

import Foundation
import JogLockCore
import SwiftUI
import UserNotifications

/// What the app asks of the App Store and RevenueCat (`AppStorePlusStore`),
/// so it can also run with a stand-in.
protocol PlusStoring: Sendable {
    func offer() async throws -> PlusOffer
    func subscription() async throws -> PlusStoreAnswer
    func start(_ plan: PlusPlan) async throws -> PlusPurchase
    func restore() async throws
    func changes() -> AsyncStream<Void>
}

/// What Plus adds, and where a paywall was opened from: that one goes first
/// in its list.
enum PlusFeature: String, CaseIterable, Identifiable {
    case apps, runOnly, voices, splits, review, reels, shoes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .apps: "Every app, category and website"
        case .runOnly: "Run-only apps"
        case .voices: "Coach voices"
        case .splits: "Kilometre splits"
        case .review: "Your month in review"
        case .reels: "Run reels"
        case .shoes: "Shoe mileage"
        }
    }

    var detail: String {
        switch self {
        case .apps: "Lock as many as you like. Free locks one app."
        case .runOnly: "A podcast or music app that opens only while you run."
        case .voices: "Chipmunk, Robot and Movie trailer."
        case .splits: "See how every kilometre went."
        case .review: "Your kilometres, longest run and streak."
        case .reels: "A short video of any run, ready to post."
        case .shoes: "Know when a pair is worn out."
        }
    }

    var symbol: String {
        switch self {
        case .apps: "square.grid.2x2.fill"
        case .runOnly: "headphones"
        case .voices: "speaker.wave.2.fill"
        case .splits: "chart.bar.fill"
        case .review: "calendar"
        case .reels: "play.rectangle.fill"
        case .shoes: "shoeprints.fill"
        }
    }
}

/// A paywall to show, and what opened it (nil: Settings).
struct PaywallRequest: Identifiable, Equatable {
    typealias Source = AnalyticsEvent.PaywallSource

    let id = UUID()
    let feature: PlusFeature?
    /// What opened it, for usage data.
    let source: Source

    init(feature: PlusFeature?, source: Source? = nil) {
        self.feature = feature
        self.source = source ?? feature.map(Self.source(for:)) ?? .settings
    }

    private static func source(for feature: PlusFeature) -> Source {
        switch feature {
        case .apps: .limit
        case .runOnly: .runOnly
        case .voices: .voices
        case .splits: .splits
        case .review: .review
        case .reels: .reels
        case .shoes: .shoes
        }
    }
}

@MainActor
final class Plus: ObservableObject {
    static let shared = Plus()

    @Published private(set) var access: PlusAccess = .checking
    @Published private(set) var offer: PlusOffer?
    /// The App Store couldn't be reached for the offer, or has no such products.
    @Published private(set) var offerFailed = false
    @Published private(set) var busy = false
    /// What a start or a restore left to say; cleared by the next.
    @Published var notice: String?

    let available: Bool
    private let store: PlusStoring?
    private var memory: PlusMemory
    private var loadingOffer = false
    private var watching: Task<Void, Never>?
    private static let memoryKey = "plus.memory"

    private init() {
        let store: PlusStoring?
        #if DEBUG
        if ScreenshotDemo.isOn {
            store = DemoPlusStore()
        } else {
            store = AppStorePlusStore()
        }
        #else
        store = AppStorePlusStore()
        #endif
        self.store = store
        available = store != nil
        memory = UserDefaults.standard.data(forKey: Self.memoryKey)
            .flatMap { try? JSONDecoder().decode(PlusMemory.self, from: $0) } ?? PlusMemory()
    }

    /// What Plus adds is on: with Plus, while the store hasn't answered, and
    /// always in a build without the store.
    var addsExtras: Bool { !available || access.addsExtras }

    var hasPlus: Bool { access.hasPlus }

    /// Plus was had on this iPhone and has ended, for this Apple Account.
    var lapsed: Bool { access == .free && memory.hadPlus && offer?.trial != true }

    /// How much may be chosen to lock (nil: as much as Screen Time allows).
    /// Given only to the screens where apps are chosen; nothing that reads or
    /// enforces the lock ever sees it.
    var choiceLimit: ChoiceLimit? { addsExtras ? nil : .free }

    /// Once, as the app starts: asks the store, then listens for changes.
    func begin() {
        guard let store, watching == nil else { return }
        watching = Task { [weak self] in
            await self?.refresh()
            for await _ in store.changes() {
                await self?.refresh()
            }
        }
    }

    /// At launch, and each time the app comes to the front.
    func refresh() async {
        guard let store else { return }
        do {
            let answer = try await store.subscription()
            apply(PlusAccess.resolve(answer, remembered: memory.remembered, now: Date()))
        } catch {
            // The store couldn't answer at all: what was known stays.
        }
        if access == .free, offer == nil, !loadingOffer {
            Task { await loadOffer() }
        }
    }

    private func apply(_ next: PlusAccess) {
        report(next, before: memory.remembered)
        access = next
        scheduleReminder()
        var updated = memory
        updated.note(next)
        guard updated != memory else { return }
        memory = updated
        if let data = try? JSONEncoder().encode(updated) {
            UserDefaults.standard.set(data, forKey: Self.memoryKey)
        }
    }

    /// Usage data, for someone who said yes: a free week turning into the
    /// plan, and Plus ending. Starting it is sent by `start`.
    private func report(_ next: PlusAccess, before: PlusSubscription?) {
        switch next {
        case .free:
            if let before {
                Analytics.send(.subscriptionEnded(plan: before.plan, wasTrial: before.inTrial))
            }
        case .subscribed(let subscription) where before?.inTrial == true:
            Analytics.send(.subscriptionStarted(plan: subscription.plan, fromTrial: true))
        default:
            break
        }
    }

    // MARK: - The free week's reminder

    /// One local notification, a day before a free week that will renew turns
    /// into the plan, and none otherwise. Sent only if notifications are
    /// already allowed: it never asks for them. Replaces the one before it.
    private func scheduleReminder() {
        let date = PlusReminder.fireDate(for: access, now: Date())
        let plan = access.subscription?.plan
        Task {
            if date != nil, offer == nil {
                await loadOffer()
            }
            let price = plan.flatMap { offer?.option($0).price }
            await Self.apply(reminder: date, plan: plan, price: price)
        }
    }

    private static func apply(reminder date: Date?, plan: PlusPlan?, price: String?) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [PlusReminder.identifier])
        guard let date, let plan else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }
        let content = UNMutableNotificationContent()
        content.title = "Your free week of Plus ends tomorrow"
        let billed = price.map { plan == .yearly ? "\($0) a year" : "\($0) a month" }
        content.body = (billed.map { "Then it's \($0)" } ?? "Then your plan starts")
            + " unless you cancel in Settings → your name → Subscriptions."
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let request = UNNotificationRequest(
            identifier: PlusReminder.identifier, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
        try? await center.add(request)
    }

    func loadOffer() async {
        guard let store, !loadingOffer else { return }
        loadingOffer = true
        defer { loadingOffer = false }
        offerFailed = false
        do {
            offer = try await store.offer()
        } catch {
            offerFailed = true
        }
    }

    /// A purchase. `.purchased` once the store has it; nil when it went
    /// wrong, with a notice saying so.
    func start(_ plan: PlusPlan) async -> PlusPurchase? {
        guard let store, !busy else { return nil }
        busy = true
        notice = nil
        defer { busy = false }
        do {
            let result = try await store.start(plan)
            if result == .pending {
                notice = "Waiting for approval. Plus starts as soon as it's approved."
            }
            await refresh()
            if result == .purchased {
                reportStart(plan)
            }
            return result
        } catch {
            // The App Store may have taken it though RevenueCat couldn't record
            // it: the App Store's own record decides, so ask it.
            await refresh()
            if access.hasPlus {
                reportStart(plan)
                return .purchased
            }
            notice = "That didn't go through. If you were charged, Restore brings it back."
            return nil
        }
    }

    private func reportStart(_ plan: PlusPlan) {
        if case .trial = access {
            Analytics.send(.trialStarted(plan: plan))
        } else {
            Analytics.send(.subscriptionStarted(plan: plan, fromTrial: false))
        }
    }

    /// Restore: true when Plus is there afterwards.
    func restore() async -> Bool {
        guard let store, !busy else { return false }
        busy = true
        notice = nil
        defer { busy = false }
        do {
            try await store.restore()
            await refresh()
            if !access.hasPlus {
                notice = "No Plus purchase was found for this Apple Account."
            }
            return access.hasPlus
        } catch {
            await refresh()
            if access.hasPlus {
                return true
            }
            notice = "Purchases couldn't be restored just now. Try again in a moment."
            return false
        }
    }
}

/// Asks the store as the app opens and each time it comes to the front. The
/// lock and runs don't wait for it.
struct PlusLifecycle: ViewModifier {
    @ObservedObject var plus: Plus
    @Environment(\.scenePhase) private var scene

    func body(content: Content) -> some View {
        content
            .task { plus.begin() }
            .onChange(of: scene) { _, phase in
                if phase == .active {
                    Task { await plus.refresh() }
                }
            }
    }
}

#if DEBUG
/// The App Store as the screenshots show it: the two plans at their prices,
/// the free week on offer, and nothing bought. Debug builds only.
struct DemoPlusStore: PlusStoring {
    func offer() async throws -> PlusOffer {
        PlusOffer(monthly: .init(plan: .monthly, price: "£3.99", amount: Decimal(string: "3.99") ?? 3.99),
                  yearly: .init(plan: .yearly, price: "£24.99", amount: Decimal(string: "24.99") ?? 24.99,
                                perMonth: "£2.08"),
                  trial: true)
    }
    func subscription() async throws -> PlusStoreAnswer { PlusStoreAnswer.none }
    func start(_ plan: PlusPlan) async throws -> PlusPurchase { .cancelled }
    func restore() async throws {}
    func changes() -> AsyncStream<Void> { AsyncStream { _ in } }
}
#endif
