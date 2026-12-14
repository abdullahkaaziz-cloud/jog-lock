//
//  PlusViews.swift
//  JogLockTracker
//
//  The small pieces Plus shows around the app: the PLUS badge on what it
//  adds, the card at the top of Settings, and the paywall as a sheet. Each
//  place that offers Plus presents its own sheet, so it works inside other
//  sheets too.
//

import JogLockCore
import SwiftUI

/// "PLUS", on something Plus adds, while it isn't on.
struct PlusBadge: View {
    var body: some View {
        Text("PLUS")
            .font(.jlHeading(10))
            .tracking(1)
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(JL.red, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .accessibilityLabel("Needs Plus")
    }
}

extension View {
    /// Shows the paywall while `request` is set.
    func paywall(_ request: Binding<PaywallRequest?>) -> some View {
        sheet(item: request) { request in
            PaywallView(request: request)
        }
    }
}

/// Settings' first card: what Plus adds for someone without it, and the plan
/// and its renewal for someone with it.
struct PlusCard: View {
    @ObservedObject private var plus = Plus.shared
    @Environment(\.openURL) private var openURL
    @State private var paywall: PaywallRequest?

    /// Apple's page for managing subscriptions.
    private static let manage = URL(string: "https://apps.apple.com/account/subscriptions")!

    var body: some View {
        Group {
            if let subscription = plus.access.subscription {
                Button {
                    openURL(Self.manage)
                } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("JOG FOR IT PLUS · ON")
                                .font(.jlHeading(12))
                                .tracking(2)
                                .foregroundStyle(JL.redText)
                            Text(subscription.inTrial ? "Free week" : (subscription.plan == .yearly ? "Yearly plan" : "Monthly plan"))
                                .font(.headline)
                            Text(renewal(subscription))
                                .font(.subheadline)
                                .foregroundStyle(JL.ink2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text("Manage")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(JL.redText)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(JL.ink2)
                    }
                    .padding(16)
                    .background(JL.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(JL.ink, lineWidth: 2))
                    .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    paywall = PaywallRequest(feature: nil)
                } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("JOG FOR IT PLUS")
                                .font(.jlHeading(12))
                                .tracking(2)
                                .foregroundStyle(Color(hex: 0xFF8A73))
                            Text(plus.lapsed ? "Plus has ended" : "Lock every app you want")
                                .font(.headline)
                            Text(plus.offer?.trial == true
                                 ? "And coach voices, splits and reels. Try it free for 7 days."
                                 : "And coach voices, splits and reels. Free locks one app.")
                                .font(.subheadline)
                                .foregroundStyle(Color(hex: 0xCFC6B6))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.bold))
                    }
                    .foregroundStyle(JL.paper)
                    .padding(16)
                    .background(JL.ink, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .paywall($paywall)
    }

    private func renewal(_ subscription: PlusSubscription) -> String {
        let date = subscription.expires.formatted(date: .long, time: .omitted)
        if subscription.billingIssue {
            return "The App Store couldn't take payment. Check Manage."
        }
        if !subscription.willRenew {
            return "Ends on \(date)"
        }
        return subscription.inTrial ? "Free until \(date), then your plan starts" : "Renews on \(date)"
    }
}

/// A run's splits behind a blur, for someone without Plus: the card opens the
/// paywall.
struct LockedSplits: View {
    @State private var paywall: PaywallRequest?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionLabel("Splits")
                Spacer()
                PlusBadge()
            }
            VStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { index in
                    HStack {
                        Text("\(index + 1) km")
                        Spacer()
                        Text(["5:38", "5:29", "5:26"][index] + " /km")
                    }
                    .font(.subheadline)
                }
            }
            .blur(radius: 5)
            .accessibilityHidden(true)
            Button("See your splits with Plus") {
                paywall = PaywallRequest(feature: .splits)
            }
            .buttonStyle(JLSmallButtonStyle(fill: JL.sand, text: JL.ink))
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .background(JL.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .paywall($paywall)
    }
}
