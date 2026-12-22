//
//  Onboarding.swift
//  JogLockTracker
//
//  The first launch: what Jog for It does, whether to share usage data (in a
//  build that can send it; nothing is sent before a yes), Screen Time (the
//  one permission asked for here), which apps to lock, how far to run for
//  them, and a summary before the apps lock. Nothing locks until LOCK MY
//  APPS. People who already use the app never see it.
//
//  The free plan locks one app: a pick past it asks which to keep, with no
//  Plus offer here (Plus is never offered in the first run, as Tilawah Key
//  learned under guideline 4.3).
//
//  App Review guideline 5.1.1(iv): the page before iOS's Screen Time request
//  has one button, Continue, which always opens the request; no skip, back
//  or close, and no word on what to answer. Refused, the app carries on and
//  says once what doesn't work. Location and Motion & Fitness are asked for
//  in context, when the first outdoor run starts (RunTracker).
//

import FamilyControls
import JogLockCore
import ManagedSettings
import SwiftUI

/// Whether the first-launch steps still need showing.
enum Onboarding {
    private static let key = "onboarding.done"

    /// True on a first launch. Someone who already uses Jog Lock (the lock
    /// on, runs saved, or a distance set) is marked done instead.
    @MainActor
    static func isNeeded() -> Bool {
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: key) {
            return false
        }
        if AppLock.shared.isEnabled || defaults.object(forKey: "targetKm") != nil
            || !RunStore.onDevice.allSummaries().isEmpty {
            defaults.set(true, forKey: key)
            return false
        }
        return true
    }

    static func finish() {
        UserDefaults.standard.set(true, forKey: key)
    }
}

struct OnboardingView: View {
    let onDone: () -> Void

    @EnvironmentObject private var lock: AppLock
    @EnvironmentObject private var tracker: RunTracker
    @ObservedObject private var plus = Plus.shared
    @ObservedObject private var analytics = Analytics.shared
    @State private var page = Page.welcome
    /// Screen Time was refused on its page: said once, on the next one.
    @State private var screenTimeRefused = false
    @State private var asking = false
    @State private var selection = FamilyActivitySelection()
    /// What Screen Time's picker shows: taken as the selection unless it
    /// goes past the free plan, which asks first.
    @State private var draft = FamilyActivitySelection()
    @State private var picking = false
    @State private var limitAsk: LimitAsk?
    @State private var km = 3.0
    @State private var restDays: Set<Int> = []
    @State private var fiveK = false
    /// The daily distance's rest days, kept while the 5K plan is picked.
    @State private var dailyRestDays: Set<Int> = []
    @State private var editingWebsites = false

    private enum Page: Int, CaseIterable {
        case welcome, usageData, screenTime, apps, distance, ready

        /// The funnel's name for it; nil before an answer on usage data.
        var step: AnalyticsEvent.Step? {
            switch self {
            case .welcome, .usageData: nil
            case .screenTime: .screenTime
            case .apps: .apps
            case .distance: .distance
            case .ready: .ready
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if page != .welcome {
                header
            }
            Group {
                switch page {
                case .welcome: welcome
                case .usageData: UsageDataPage { go(afterUsageData) }
                case .screenTime: screenTime
                case .apps: apps
                case .distance: distance
                case .ready: ready
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .foregroundStyle(JL.ink)
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .background(JL.paper.ignoresSafeArea())
        .familyActivityPicker(isPresented: $picking, selection: $draft)
        .onChange(of: page) { _, now in
            if let step = now.step {
                Analytics.send(.onboardingStepViewed(step))
            }
        }
        .onChange(of: picking) { _, isOpen in
            if !isOpen {
                pickerClosed(with: draft)
            }
        }
        .sheet(item: $limitAsk) { ask in
            ChoiceLimitSheet(ask: ask, offersPlus: false, keep: { app in
                Analytics.send(.freeLimit(ask.kind.analytics, answer: .kept, place: .firstRun))
                selection = LimitAsk.only(app)
                limitAsk = nil
            }, getPlus: {}, close: {
                Analytics.send(.freeLimit(ask.kind.analytics, answer: .closed, place: .firstRun))
                limitAsk = nil
            })
        }
        .sheet(isPresented: $editingWebsites) {
            NavigationStack {
                WebsitesView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { editingWebsites = false }
                        }
                    }
            }
            .environmentObject(lock)
        }
    }

    private func go(_ next: Page) {
        withAnimation(.easeInOut(duration: 0.25)) {
            page = next
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 16) {
            if let back = previous {
                Button {
                    go(back)
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.jlRound)
            }
            HStack(spacing: 6) {
                ForEach(1..<Page.allCases.count, id: \.self) { step in
                    Capsule()
                        .fill(step <= page.rawValue ? JL.ink : Color(hex: 0xD6CEBF))
                        .frame(height: 4)
                }
            }
        }
        .frame(minHeight: 44)
        .padding(.top, 8)
        .padding(.bottom, 20)
    }

    /// After the question on usage data.
    private var afterUsageData: Page { lock.isAuthorized ? .apps : .screenTime }

    /// Where back goes: never onto the page that asks iOS for Screen Time,
    /// nor back to the question on usage data, which is answered once.
    private var previous: Page? {
        switch page {
        case .welcome, .usageData, .screenTime, .apps: nil
        case .distance: lock.isAuthorized ? .apps : nil
        case .ready: .distance
        }
    }

    // MARK: - Welcome

    // Each page's copy scrolls when it doesn't fit (an iPhone SE, or large
    // text), so nothing is cut short with "…"; its button stays at the bottom.

    /// The headline is always in view: the track shrinks to make room for the
    /// copy (an iPhone SE), then goes (large text), and only then does the
    /// copy scroll. Get started stays at the bottom, always in reach.
    private var welcome: some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .vertical) {
                welcomeCopy(track: 230)
                welcomeCopy(track: 200)
                welcomeCopy(track: 170)
                welcomeCopy(track: 140)
                welcomeCopy(track: nil)
                ScrollView {
                    welcomeCopy(track: nil)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            Button("Get started") {
                go(analytics.asks ? .usageData : afterUsageData)
            }
            .buttonStyle(.jlPrimary)
            .padding(.top, 16)
            Text("Built on Apple's Screen Time. Your runs stay on your phone.")
                .font(.footnote)
                .foregroundStyle(JL.ink2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
        }
    }

    /// The welcome copy under a track `track` points high, or without one.
    private func welcomeCopy(track: CGFloat?) -> some View {
        // Everything round the track keeps its proportions as it shrinks.
        let scale = (track ?? 140) / 230
        return VStack(alignment: .leading, spacing: 0) {
            Text("JOG FOR IT")
                .font(.jlHeading(16))
                .tracking(5)
                .frame(maxWidth: .infinity)
                .padding(.top, 30 * scale)
            if let track {
                welcomeTrack(height: track, scale: scale)
                    .padding(.top, 50 * scale)
            }
            welcomeHeadline
                .padding(.top, 50 * scale)
            Text("Pick the apps that eat your day. They stay locked until you've run your distance. Then they're yours.")
                .font(.title3)
                .foregroundStyle(JL.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 16)
        }
    }

    /// The biggest size that keeps the headline on its two lines.
    private var welcomeHeadline: some View {
        ViewThatFits(in: .horizontal) {
            welcomeHeadline(size: 64)
            welcomeHeadline(size: 56)
            welcomeHeadline(size: 48)
            welcomeHeadline(size: 40)
            welcomeHeadline(size: 32)
        }
    }

    private func welcomeHeadline(size: CGFloat) -> some View {
        Text("No run,\nno scroll.")
            .font(.jlDisplay(size))
            .tracking(-size * 0.04)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func welcomeTrack(height: CGFloat, scale: CGFloat) -> some View {
        TrackView(progress: 0.72) {
            Image(systemName: "figure.run")
                .font(.system(size: 30 * scale, weight: .bold))
                .foregroundStyle(JL.paper)
                .frame(width: 76 * scale, height: 76 * scale)
                .background(JL.ink, in: Circle())
        }
        .frame(height: height)
        .overlay(alignment: .top) {
            HStack(spacing: 10 * scale) {
                tile("play.fill", 0x2A2622, angle: -4, scale: scale)
                tile("camera", 0x3A2A30, angle: 2, scale: scale)
                tile("text.alignleft", 0x2A3032, angle: -3, scale: scale)
            }
            .offset(y: -18 * scale)
        }
    }

    /// A made-up app icon for the welcome picture.
    private func tile(_ symbol: String, _ color: UInt32, angle: Double, scale: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 22 * scale, weight: .semibold))
            .foregroundStyle(Color(hex: 0xD6CEBF))
            .frame(width: 64 * scale, height: 64 * scale)
            .background(Color(hex: color), in: RoundedRectangle(cornerRadius: 16 * scale, style: .continuous))
            .shadow(color: JL.ink.opacity(0.3), radius: 10 * scale, y: 8 * scale)
            .rotationEffect(.degrees(angle))
    }

    // MARK: - Apps

    // MARK: - Screen Time

    /// Before iOS's Screen Time request: what it's for and that iOS asks
    /// next, and one button that always asks.
    private var screenTime: some View {
        VStack(spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Locked by Apple's Screen Time")
                        .font(.jlHeading(30, relativeTo: .largeTitle))
                    VStack(alignment: .leading, spacing: 14) {
                        point("lock.fill", "Jog for It uses Screen Time to lock the apps you pick and open them again when you've run. Only iOS knows which apps they are.")
                        point("bell.fill", "Notifications tell you when your apps open, and let a locked app's Run now button bring you here.")
                    }
                    Text("iOS asks for Screen Time access next, then for notifications.")
                        .font(.subheadline)
                        .foregroundStyle(JL.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            Button("Continue") {
                guard !asking else { return }
                asking = true
                Task {
                    let allowed = await lock.authorize(reportingRefusal: false)
                    Analytics.send(.screenTimePermission(allowed ? .allowed : .refused, place: .firstRun))
                    asking = false
                    if allowed {
                        go(.apps)
                    } else {
                        screenTimeRefused = true
                        go(.distance)
                    }
                }
            }
            .buttonStyle(.jlPrimary)
        }
    }

    private var picked: Int {
        selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
    }

    private var apps: some View {
        VStack(spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Which apps steal your time?")
                            .font(.jlHeading(30, relativeTo: .largeTitle))
                        Text("You pick them from Apple's Screen Time list. Only iOS knows which apps they are.")
                            .font(.body)
                            .foregroundStyle(JL.ink2)
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        if picked > 0 {
                            HStack {
                                Text("\(picked) \(picked == 1 ? "app" : "apps") to lock")
                                    .font(.headline)
                                Spacer()
                                Button("Change", action: choose)
                                    .buttonStyle(.jlSmall)
                            }
                            FlowNames(selection: selection)
                        } else {
                            Button(action: choose) {
                                Label(plus.choiceLimit == nil ? "Choose apps" : "Choose an app", systemImage: "apps.iphone")
                            }
                            .buttonStyle(.jlInk)
                        }
                        if plus.choiceLimit == nil {
                            Rectangle()
                                .fill(Color(hex: 0xEDE7DB))
                                .frame(height: 1)
                            websitesRow
                        }
                    }
                    .padding(16)
                    .background(JL.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    if plus.choiceLimit != nil {
                        Label {
                            Text("The free plan locks one app at a time. You can lock more with Plus later, from the Lock tab.")
                        } icon: {
                            Image(systemName: "1.circle.fill")
                                .foregroundStyle(JL.redText)
                        }
                        .font(.subheadline)
                        .foregroundStyle(JL.ink2)
                    }
                    Label {
                        Text(plus.choiceLimit == nil
                             ? "You can add apps any time. Removing them, or turning the lock off, waits until you've run."
                             : "Once it's locked, changing it or turning the lock off waits until you've run.")
                    } icon: {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(JL.redText)
                    }
                    .font(.subheadline)
                    .foregroundStyle(JL.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            Button("Continue") {
                go(.distance)
            }
            .buttonStyle(.jlPrimary)
        }
    }

    private var websitesRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "globe")
                .frame(width: 28, height: 28)
                .background(JL.sand, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("Websites")
                    .font(.headline)
                Text(lock.websites.isEmpty ? "The ones the list doesn't have" : lock.websites.joined(separator: ", "))
                    .font(.subheadline)
                    .foregroundStyle(JL.ink2)
                    .lineLimit(1)
            }
            Spacer()
            Button("Add") {
                editingWebsites = true
            }
            .buttonStyle(.jlSmall)
        }
    }

    /// Screen Time's picker. This page only follows Screen Time allowed.
    private func choose() {
        guard lock.isAuthorized else { return }
        draft = selection
        picking = true
    }

    /// What the picker closed with: taken, unless it's past the free plan,
    /// which asks which app to keep once the picker has gone.
    private func pickerClosed(with new: FamilyActivitySelection) {
        guard let ask = LimitAsk.check(new, typed: [], saved: FamilyActivitySelection(), savedTyped: [],
                                       locked: false, limit: plus.choiceLimit) else {
            selection = new
            return
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            limitAsk = ask
        }
    }

    // MARK: - Distance

    private var distance: some View {
        VStack(spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if screenTimeRefused && !lock.isAuthorized {
                        Label {
                            Text("Without Screen Time, Jog for It can track your runs but can't lock apps. You can turn it on later from the Lock tab.")
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                        .font(.subheadline)
                        .padding(12)
                        .background(JL.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    Text("How far for your apps back?")
                        .font(.jlHeading(30, relativeTo: .largeTitle))
                    if fiveK {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("The 5K plan")
                                .font(.headline)
                            Text("Week 1: \(FiveKWeek.all[0].intervalsText.lowercased()), \(Format.shortDistance(FiveKWeek.all[0].meters)) a run, three runs a week. Nine weeks to 5 km.")
                                .font(.subheadline)
                                .foregroundStyle(JL.ink2)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(JL.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    } else {
                        VStack(spacing: 6) {
                            HStack {
                                Button {
                                    km = km > 0.5 ? km - 0.5 : 0.2
                                } label: {
                                    Image(systemName: "minus")
                                }
                                .buttonStyle(JLRoundButtonStyle(size: 52))
                                Spacer()
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text(String(format: "%.1f", km))
                                        .jlNumber(72)
                                    Text("KM")
                                        .font(.jlHeading(22))
                                }
                                Spacer()
                                Button {
                                    km = km < 0.5 ? 0.5 : min(20, km + 0.5)
                                } label: {
                                    Image(systemName: "plus")
                                }
                                .buttonStyle(JLRoundButtonStyle(size: 52))
                            }
                            Text(km < 1 ? "a day · a few minutes, walking is fine"
                                 : "a day · about \(Int((km * 6.5 / 5).rounded()) * 5) minutes at an easy pace")
                                .font(.subheadline)
                                .foregroundStyle(JL.ink2)
                        }
                        HStack(spacing: 8) {
                            ForEach([1.0, 2.0, 3.0, 5.0], id: \.self) { preset in
                                Button("\(Int(preset)) km") {
                                    km = preset
                                }
                                .buttonStyle(JLSmallButtonStyle(fill: km == preset ? JL.ink : JL.sand, text: km == preset ? JL.paper : JL.ink))
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 4) {
                            Text("Rest days")
                                .font(.subheadline.weight(.bold))
                            Text("· apps open all day")
                                .font(.subheadline)
                                .foregroundStyle(JL.ink2)
                        }
                        WeekdayPicker(selected: Binding(get: { restDays }, set: { days in
                            if days.count <= RunPlan.mostRestDays {
                                restDays = days
                            }
                        }), firstWeekday: Calendar.current.firstWeekday)
                    }
                    Button {
                        fiveK.toggle()
                        if fiveK {
                            dailyRestDays = restDays
                            restDays = RunPlan.fiveKRestDays
                        } else {
                            restDays = dailyRestDays
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Text("5K")
                                .font(.jlHeading(17))
                                .foregroundStyle(JL.card)
                                .frame(width: 48, height: 48)
                                .background(fiveK ? JL.red : JL.ink, in: Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(fiveK ? "Back to a daily distance" : "New to running?")
                                    .font(.headline)
                                Text(fiveK ? "The same distance each run day instead." : "The 5K plan: nine weeks from walk–run to 5 km, three runs a week.")
                                    .font(.subheadline)
                                    .foregroundStyle(JL.ink2)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .background(JL.sand, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            Button("Continue") {
                go(.ready)
            }
            .buttonStyle(.jlPrimary)
        }
    }

    // MARK: - Ready

    private var targetMeters: Double {
        fiveK ? FiveKWeek.all[0].meters : km * 1_000
    }

    private var ready: some View {
        VStack(spacing: 12) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    TrackView(progress: 0) {
                        VStack(spacing: 4) {
                            let big = Format.bigDistance(targetMeters)
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text(big.value)
                                    .jlNumber(56)
                                Text(big.unit)
                                    .font(.jlHeading(18))
                                    .textCase(.uppercase)
                            }
                            Text("To unlock today")
                                .font(.footnote.weight(.heavy))
                                .tracking(1.3)
                                .textCase(.uppercase)
                            if picked > 0 {
                                AppTiles(selection: selection, size: 26, border: JL.infield)
                            }
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    }
                    .frame(height: 210)
                    Text("You're set.")
                        .font(.jlDisplay(44))
                        .tracking(-1.8)
                    VStack(alignment: .leading, spacing: 14) {
                        point("calendar", "**\(fiveK ? "The 5K plan" : "\(Format.shortDistance(targetMeters)) a day")** unlocks your apps until the day ends.\(restText)")
                        point("plus.circle", "**Run further, bank time.** Each extra km saves \(Int(lock.rules.minutesPerExtraKm)) minutes for a day you can't run.")
                        point("arrow.uturn.backward.circle", "**Really need it now?** Borrow \(Int(lock.rules.borrowMinutes)) minutes. Tomorrow's run goes up by \(Format.shortDistance(lock.rules.borrowMeters)).")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            Button(action: finish) {
                if picked > 0 || !lock.websites.isEmpty {
                    Label("Lock my apps", systemImage: "lock.fill")
                } else {
                    Text("Start")
                }
            }
            .buttonStyle(.jlPrimary)
        }
    }

    private var restText: String {
        guard !restDays.isEmpty else { return "" }
        let names = PlanText.weekOrder(firstWeekday: Calendar.current.firstWeekday)
            .filter(restDays.contains)
            .map { Calendar.current.weekdaySymbols[$0 - 1] + "s" }
        return " \(ListFormatter.localizedString(byJoining: names)) are rest days."
    }

    private func point(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(JL.redText)
                .frame(width: 24)
            Text(LocalizedStringKey(text))
                .font(.body)
        }
    }

    /// Saves the plan, then locks the apps. Nothing locked before this.
    private func finish() {
        if fiveK {
            lock.startFiveK(restDays: restDays)
        } else {
            tracker.targetKm = km
            var plan = lock.plan
            plan.kind = .daily
            plan.restDays = restDays
            plan.firstWeekday = Calendar.current.firstWeekday
            lock.setPlan(plan)
        }
        if picked > 0 || !lock.websites.isEmpty {
            lock.choose(selection)
            Analytics.send(.appsChosen(apps: selection.applicationTokens.count,
                                       categories: selection.categoryTokens.count,
                                       websites: selection.webDomainTokens.count + lock.websites.count,
                                       place: .firstRun))
        }
        Analytics.send(.onboardingCompleted(plan: fiveK ? .fiveK : .daily, goal: .init(km: fiveK ? 1 : km),
                                            lockSetUp: picked > 0 || !lock.websites.isEmpty,
                                            restDays: restDays.count))
        Onboarding.finish()
        onDone()
    }
}

/// The picked apps' names as iOS draws them, in rows that wrap.
private struct FlowNames: View {
    let selection: FamilyActivitySelection

    var body: some View {
        let tokens = ChosenToken.all(selection)
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8, alignment: .leading)], alignment: .leading, spacing: 8) {
            ForEach(Array(tokens.enumerated()), id: \.offset) { _, token in
                HStack(spacing: 6) {
                    token.icon
                        .frame(width: 22, height: 22)
                    token.name
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .frame(height: 36)
                .background(JL.sand, in: Capsule())
            }
        }
    }
}
