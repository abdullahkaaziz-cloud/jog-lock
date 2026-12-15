//
//  UsageDataViews.swift
//  JogLockTracker
//
//  The question about usage data, asked once in the first run right after
//  the welcome, and the switch in Settings → Privacy. Two answers, one tap
//  each; nothing is sent before a yes, and a no is never asked again. What
//  these say is what AnalyticsFilter lets through (docs/analytics.md).
//

import JogLockCore
import SwiftUI

/// What's shared with a yes, and what never is, in the words the privacy
/// policy uses.
enum UsageDataText {
    static let shared = "How far people get through the first run, which permissions they allow, whether a run ends with the apps open, what goes wrong on a run (like location being off), and how Plus is used. With the app's version, the iPhone's model and the iOS version."
    static let never = "Never your runs, routes, location, distances, times, steps or health data, which apps or websites you lock, your name, your buddies, or your IP address."
    static let destination = "It goes to PostHog, in the EU, with a random ID that isn't linked to you."
}

/// The first run's page: "Help improve Jog for It?"
struct UsageDataPage: View {
    let answered: () -> Void
    @ObservedObject private var analytics = Analytics.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(JL.paper)
                .frame(width: 64, height: 64)
                .background(JL.ink, in: Circle())
            Text("Help improve\nJog for It?")
                .font(.jlDisplay(40))
                .tracking(-1.4)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 12) {
                Text(UsageDataText.shared)
                Text(UsageDataText.never)
                    .fontWeight(.semibold)
                Text("\(UsageDataText.destination) You can change your answer any time in Settings → Privacy.")
            }
            .font(.subheadline)
            .foregroundStyle(JL.ink2)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("Share usage data") {
                analytics.choose(shares: true)
                answered()
            }
            .buttonStyle(.jlPrimary)
            Button("Don't share") {
                analytics.choose(shares: false)
                answered()
            }
            .buttonStyle(.jlOutlineWide)
        }
    }
}

/// Settings → Privacy: the switch, and what it means.
struct UsageDataSection: View {
    @ObservedObject private var analytics = Analytics.shared

    var body: some View {
        if analytics.available {
            VStack(alignment: .leading, spacing: 10) {
                Toggle(isOn: Binding(get: { analytics.answer == .yes },
                                     set: { analytics.choose(shares: $0) })) {
                    Text("Share usage data")
                        .font(.body.weight(.semibold))
                }
                .tint(JL.red)
                Text(UsageDataText.shared)
                Text(UsageDataText.never)
                Text(UsageDataText.destination)
                if let problem = analytics.problem {
                    Text(problem)
                        .foregroundStyle(JL.redText)
                }
            }
            .font(.subheadline)
            .foregroundStyle(JL.ink2)
            .padding(16)
            .background(JL.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}
