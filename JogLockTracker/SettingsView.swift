//
//  SettingsView.swift
//  JogLockTracker
//
//  The Settings tab: Jog for It Plus, you, the voice coach, running (shoes
//  and how runs start), the lock (making it unbreakable, notifications), and
//  help (diagnostics, privacy, testing against Strava).
//

import JogLockCore
import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var tracker: RunTracker
    @ObservedObject private var settings = AppSettings.shared
    @ObservedObject private var lock = AppLock.shared
    @ObservedObject private var buddies = LockBuddies.shared
    @ObservedObject private var shoes = ShoeStore.shared
    @ObservedObject private var plus = Plus.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var paywall: PaywallRequest?
    @State private var diagnostics: URL?
    @State private var speaker = VoiceSpeaker()
    @State private var sample = 0
    @State private var notificationsOn: Bool?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Settings")
                        .font(.jlHeading(34, relativeTo: .largeTitle))
                        .tracking(-0.7)
                        .padding(.top, 12)
                    if plus.available {
                        PlusCard()
                    }
                    group("You") {
                        line("First name", isLast: false) {
                            TextField("Your name", text: $buddies.name)
                                .textContentType(.givenName)
                                .multilineTextAlignment(.trailing)
                                .foregroundStyle(JL.ink2)
                        }
                        line("I'm running for", note: "Used by the voice coach and share cards", isLast: true) {
                            Picker("I'm running for", selection: $settings.nemesis) {
                                ForEach(AppSettings.nemesisChoices, id: \.self) { name in
                                    Text(name).tag(name)
                                }
                            }
                        }
                    }
                    group("Voice coach") {
                        line("Talk to me while I run", isLast: false) {
                            Toggle("Talk to me while I run", isOn: $settings.voiceOn)
                                .labelsHidden()
                                .tint(JL.red)
                        }
                        line("Voice", note: plus.addsExtras ? nil : "Chipmunk, Robot and Movie trailer come with Plus",
                             isLast: false) {
                            Picker("Voice", selection: voice) {
                                ForEach(VoiceStyle.allCases) { style in
                                    Text(style.needsPlus && !plus.addsExtras ? "\(style.title) · Plus" : style.title)
                                        .tag(style)
                                }
                            }
                        }
                        Button {
                            let line = VoiceLines.text(for: .progress(meters: 500), app: settings.nemesis,
                                                       remainingMeters: 1_800, variant: sample)
                            speaker.speak(line, style: settings.coachVoice)
                            sample += 1
                        } label: {
                            Label("Play a sample", systemImage: "play.fill")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(JL.redText)
                                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                                .padding(.horizontal, 16)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    group("Running") {
                        if plus.addsExtras {
                            NavigationLink {
                                ShoesView()
                            } label: {
                                JLListRow(title: "Shoes", detail: shoeText, chevron: true)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Button {
                                paywall = PaywallRequest(feature: .shoes)
                            } label: {
                                plusRow("Shoes")
                            }
                            .buttonStyle(.plain)
                        }
                        line("Start runs as", isLast: true) {
                            Picker("Start runs as", selection: $tracker.mode) {
                                Text("Outdoor").tag(RunMode.outdoor)
                                Text("Treadmill").tag(RunMode.treadmill)
                            }
                        }
                    }
                    group("Lock") {
                        NavigationLink {
                            UnbreakableView()
                        } label: {
                            JLListRow(title: "Make it unbreakable", detail: "How to", chevron: true)
                        }
                        .buttonStyle(.plain)
                        Button {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            JLListRow(title: "Notifications", detail: notificationsOn.map { $0 ? "On" : "Off" }, chevron: true,
                                      isLast: true)
                        }
                        .buttonStyle(.plain)
                    }
                    group("Help") {
                        if let diagnostics {
                            ShareLink(item: diagnostics) {
                                JLListRow(title: "Share lock diagnostics", chevron: true)
                            }
                            .buttonStyle(.plain)
                        }
                        Link(destination: AppLinks.support) {
                            JLListRow(title: "Help and support", detail: "Website", chevron: true)
                        }
                        .buttonStyle(.plain)
                        NavigationLink {
                            PrivacyView()
                        } label: {
                            JLListRow(title: "Privacy", detail: "Runs stay on this phone", chevron: true,
                                      isLast: !TestingTools.isOn)
                        }
                        .buttonStyle(.plain)
                        if TestingTools.isOn {
                            NavigationLink {
                                StravaTestView()
                            } label: {
                                JLListRow(title: "Test a run against Strava", chevron: true, isLast: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text("Diagnostics show what the lock did and when, never which apps you chose or where you ran.")
                        .font(.footnote)
                        .foregroundStyle(JL.ink2)
                    Text("Jog for It \(RunTracker.appVersion)")
                        .font(.footnote)
                        .foregroundStyle(JL.ink2)
                        .frame(maxWidth: .infinity)
                }
                .foregroundStyle(JL.ink)
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .jlScreen()
            .jlCoversStatusBar()
            .toolbar(.hidden, for: .navigationBar)
            .paywall($paywall)
            .task {
                diagnostics = lock.diagnosticsFile()
            }
            .task(id: scenePhase) {
                let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
                notificationsOn = status == .authorized || status == .provisional || status == .ephemeral
            }
        }
    }

    /// The coach's voice: a Plus voice opens the paywall for someone without Plus.
    private var voice: Binding<VoiceStyle> {
        Binding {
            settings.coachVoice
        } set: { style in
            if style.needsPlus && !plus.addsExtras {
                paywall = PaywallRequest(feature: .voices)
            } else {
                settings.voiceStyle = style
            }
        }
    }

    /// A row for something Plus adds, while it isn't on.
    private func plusRow(_ title: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text(title)
                    .foregroundStyle(JL.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                PlusBadge()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color(hex: 0x9A9284))
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            Rectangle()
                .fill(Color(hex: 0xEDE7DB))
                .frame(height: 1)
                .padding(.leading, 16)
        }
        .contentShape(Rectangle())
    }

    private var shoeText: String {
        guard let shoe = shoes.rack.active else { return "Add a pair" }
        return "\(shoe.name) · \(Int(shoe.meters / 1_000)) km"
    }

    /// A labelled group of rows in one white card.
    private func group<Content: View>(_ title: String, @ViewBuilder content: @escaping () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title)
            JLList(content: content)
        }
    }

    /// A row with a title, an optional note under it, and a control on the right.
    private func line<Control: View>(_ title: String, note: String? = nil, isLast: Bool,
                                     @ViewBuilder control: () -> Control) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    if let note {
                        Text(note)
                            .font(.footnote)
                            .foregroundStyle(JL.ink2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                control()
                    .tint(JL.ink2)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 52)
            if !isLast {
                Rectangle()
                    .fill(Color(hex: 0xEDE7DB))
                    .frame(height: 1)
                    .padding(.leading, 16)
            }
        }
    }
}

/// The steps that make the lock hard to switch off in a weak moment.
struct UnbreakableSteps: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("1. Ask someone you trust to set a Screen Time passcode: Settings → Screen Time → Lock Screen Time Settings. Only they should know it.")
            Text("2. Check it: Settings → Screen Time → Apps with Screen Time Access → turn off Jog for It. It should ask for their code. Tap Cancel.")
            Text("If your own Face ID, Touch ID or passcode works instead, it isn't locked down.")
        }
    }
}

/// "Make it unbreakable", on its own screen.
struct UnbreakableView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Otherwise anyone with your Face ID, Touch ID or passcode can turn off Jog for It's Screen Time access in Settings, and the lock with it.")
                    .font(.subheadline)
                    .foregroundStyle(JL.ink2)
                UnbreakableSteps()
                    .font(.body)
                    .padding(16)
                    .background(JL.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .foregroundStyle(JL.ink)
            .padding(20)
        }
        .jlScreen()
        .navigationTitle("Make it unbreakable")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// What stays on the phone, and what doesn't.
struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Your runs, routes and steps stay on this iPhone. There's no Jog for It server to send them to.")
                Text("Screen Time locks the apps you pick. iOS draws their names and icons; Jog for It never learns which apps they are.")
                Text("A lock buddy sees your first name and today's distance, through your iCloud. Nothing else.")
                Text("If you start Jog for It Plus or restore it, the App Store handles the payment and RevenueCat, the service that records subscriptions for us, gets the purchase receipt and a random ID. Never your runs, your location or your apps.")
                Text("Diagnostics, when you share them, say what the lock did and when, never which apps or where you ran.")
                UsageDataSection()
                Link("Read the full privacy policy", destination: AppLinks.privacy)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(JL.redText)
            }
            .font(.body)
            .foregroundStyle(JL.ink)
            .padding(20)
        }
        .jlScreen()
        .navigationTitle("Privacy")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// How to check Jog Lock's distance against Strava on the same run.
struct StravaTestView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("1. Tap Start run at your start point and wait for the GPS to be ready.")
                Text("2. Start Strava too, then run. Lock the phone as usual.")
                Text("3. Stop both at the same spot, then open the run in Runs and add Strava's distance.")
                Text("On a 400 m track, 2.5 laps of lane 1 is exactly 1 km.")
                    .foregroundStyle(JL.ink2)
            }
            .font(.body)
            .foregroundStyle(JL.ink)
            .padding(20)
        }
        .jlScreen()
        .navigationTitle("Test a run")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The app's web pages (GitHub Pages, the gh-pages branch): the privacy
/// policy and support, also given to App Store Connect.
enum AppLinks {
    static let privacy = URL(string: "https://abdullahkaaziz-cloud.github.io/jog-lock/privacy/")!
    static let support = URL(string: "https://abdullahkaaziz-cloud.github.io/jog-lock/support/")!
}
