//
//  RootView.swift
//  JogLockTracker
//
//  The four tabs: Today, Runs, Lock and Settings. Things that belong to the
//  whole app, like the unlock moment and waking up, live here so they work
//  whichever tab is open.
//

import JogLockCore
import SwiftUI

enum AppTab: Hashable {
    case today, runs, lock, settings
}

struct RootView: View {
    @EnvironmentObject private var tracker: RunTracker
    @EnvironmentObject private var lock: AppLock
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab: AppTab = ScreenshotDemo.tab ?? .today
    /// The finished run whose summary or unlock moment has been closed.
    @State private var seenRunID: String?
    /// The first-launch steps, until they're done.
    @State private var onboarding = Onboarding.isNeeded()

    var body: some View {
        TabView(selection: $tab) {
            Tab("Today", systemImage: "capsule", value: AppTab.today) {
                TodayView { tab = .lock }
            }
            Tab("Runs", systemImage: "chart.bar", value: AppTab.runs) {
                NavigationStack {
                    RunListView()
                }
            }
            Tab("Lock", systemImage: "lock", value: AppTab.lock) {
                LockTab()
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                SettingsView()
            }
        }
        .fullScreenCover(item: cover) { cover in
            Group {
                switch cover {
                case .onboarding:
                    OnboardingView { onboarding = false }
                        .environmentObject(lock)
                        .environmentObject(tracker)
                case .run:
                    LiveRunView()
                        .environmentObject(tracker)
                        .environmentObject(lock)
                case .unlocked:
                    UnlockCelebrationView(selection: lock.selection, websites: lock.websites,
                                          app: AppSettings.shared.nemesis, run: finishedRun,
                                          until: dayEnd, onClose: closeFinishedRun)
                case .summary:
                    if let run = finishedRun {
                        RunSummaryView(run: run, onClose: closeFinishedRun)
                            .environmentObject(lock)
                    }
                }
            }
            // On whatever is in front: an alert raised behind a cover would
            // take the cover down (first run, a run in progress), and the
            // cover's binding wouldn't change to bring it back.
            .modifier(LockProblemAlert(lock: lock, shown: true))
        }
        .modifier(LockProblemAlert(lock: lock, shown: cover.wrappedValue == nil))
        .onChange(of: scenePhase, initial: true) { _, phase in
            lock.setActive(phase == .active)
            if phase == .active && !ScreenshotDemo.isOn {
                Task { await LockBuddies.shared.sync(reason: "open") }
            }
        }
    }

    /// What covers the tabs: the first-launch steps, a run in progress
    /// until it's saved, then the unlock moment if it unlocked the apps, or
    /// else its summary. The unlock moment also comes up on its own, when a
    /// lock buddy's running opens the apps.
    private enum Cover: String, Identifiable {
        case onboarding, run, unlocked, summary
        var id: String { rawValue }
    }

    private var cover: Binding<Cover?> {
        Binding(get: {
            if onboarding {
                return .onboarding
            }
            if tracker.isActive {
                return .run
            }
            if lock.celebrating {
                return .unlocked
            }
            return finishedRun == nil ? nil : .summary
        }, set: { cover in
            if cover == nil {
                closeFinishedRun()
            }
        })
    }

    /// The run just saved, until its summary or unlock moment is closed.
    private var finishedRun: RunSummary? {
        guard let run = tracker.lastFinishedRun, run.id != seenRunID else { return nil }
        return run
    }

    private func closeFinishedRun() {
        seenRunID = tracker.lastFinishedRun?.id
        lock.celebrating = false
    }

    /// When the apps lock again: "04:00", or "midnight".
    private var dayEnd: String {
        let end = lock.rules.dayEnd(after: lock.ledger.unlockedAt ?? Date())
        let parts = Calendar.current.dateComponents([.hour, .minute], from: end)
        return parts.hour == 0 && parts.minute == 0 ? "midnight" : end.formatted(date: .omitted, time: .shortened)
    }

    /// A lock action that failed, from any tab.
}

/// The app lock's problems, as an alert on the view in front.
private struct LockProblemAlert: ViewModifier {
    @ObservedObject var lock: AppLock
    let shown: Bool

    func body(content: Content) -> some View {
        content.alert("App lock", isPresented: Binding(get: { shown && lock.problem != nil },
                                                       set: { if !$0 { lock.problem = nil } })) {
            Button("OK") { lock.problem = nil }
        } message: {
            Text(lock.problem ?? "")
        }
    }
}

#Preview {
    RootView()
        .environmentObject(RunTracker.shared)
        .environmentObject(AppLock.shared)
}
