//
//  PaywallView.swift
//  JogLockTracker
//
//  Jog for It Plus: what it adds (every app, category and website to lock,
//  where the free plan locks one app; run-only apps; and more for your
//  runs), the two plans as the App Store prices them
//  for this person, and the terms Apple asks for (guideline 3.1.2): the plan
//  and its length, the billed price as the biggest price on screen, the free
//  week and what follows it, how to cancel, Restore, Terms of Use and the
//  Privacy Policy. Opened only by a tap on a Plus feature or on Settings'
//  Plus card: never in onboarding, after an unlock or on the shield. The
//  close button is always there and nothing else depends on it.
//

import JogLockCore
import SwiftUI

struct PaywallView: View {
    let request: PaywallRequest

    @ObservedObject private var plus = Plus.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var plan: PlusPlan = .yearly
    /// How it closed, for usage data.
    @State private var result: AnalyticsEvent.PaywallResult = .dismissed

    /// Apple's standard licence agreement, which the App Store page uses.
    static let termsOfUse = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Lock every app. Run better.")
                            .font(.jlHeading(28, relativeTo: .largeTitle))
                            .tracking(-0.3)
                        Text("Free locks one app, and running and unlocking are always free. Plus locks as many as you like, and adds to every run.")
                            .font(.body)
                            .foregroundStyle(JL.ink2)
                    }
                    // The plans and their prices come before what Plus
                    // adds, so both are seen without scrolling.
                    plans
                    features
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            footer
        }
        .foregroundStyle(JL.ink)
        .background(JL.paper.ignoresSafeArea())
        .task {
            plus.notice = nil
            if plus.offer == nil {
                await plus.loadOffer()
            }
        }
        .onAppear {
            Analytics.send(.paywallViewed(source: request.source))
        }
        .onDisappear {
            Analytics.send(.paywallClosed(source: request.source, result: result))
        }
        .onChange(of: plus.hasPlus) { _, has in
            if has {
                dismiss()
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.bold))
            }
            .buttonStyle(.jlRound)
            .accessibilityLabel("Close")
            Spacer()
            Text("JOG FOR IT PLUS")
                .font(.jlHeading(13))
                .tracking(2)
                .foregroundStyle(JL.redText)
            Spacer()
            Button("Restore") {
                Task {
                    if await plus.restore() {
                        result = .restored
                    }
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(JL.ink2)
            .frame(minWidth: 44, minHeight: 44)
            .disabled(plus.busy)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    // MARK: - What Plus adds

    /// Every Plus feature, the one that opened this first.
    private var ordered: [PlusFeature] {
        guard let first = request.feature else { return PlusFeature.allCases }
        return [first] + PlusFeature.allCases.filter { $0 != first }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(ordered) { feature in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: feature.symbol)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(JL.redText)
                        .frame(width: 26)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(feature.title)
                            .font(.headline)
                        Text(feature.detail)
                            .font(.subheadline)
                            .foregroundStyle(JL.ink2)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(JL.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Plans

    @ViewBuilder
    private var plans: some View {
        if let offer = plus.offer {
            HStack(spacing: 10) {
                planCard(.yearly, offer: offer)
                planCard(.monthly, offer: offer)
            }
        } else if plus.offerFailed {
            VStack(alignment: .leading, spacing: 10) {
                Text("The App Store couldn't be reached, so the prices can't be shown.")
                    .font(.subheadline)
                    .foregroundStyle(JL.ink2)
                Button("Try again") {
                    Task { await plus.loadOffer() }
                }
                .buttonStyle(.jlSmall)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(JL.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 88)
        }
    }

    private func planCard(_ which: PlusPlan, offer: PlusOffer) -> some View {
        let option = offer.option(which)
        let chosen = plan == which
        return Button {
            plan = which
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(which == .yearly ? "Yearly" : "Monthly")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(JL.ink2)
                    if which == .yearly, let saving = offer.saving {
                        Text("SAVE \(saving)%")
                            .font(.jlHeading(10))
                            .tracking(0.8)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(JL.red, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                }
                Text(which == .yearly ? "\(option.price) a year" : "\(option.price) a month")
                    .font(.jlHeading(18))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(which == .yearly ? option.perMonth.map { "\($0) a month" } ?? " " : "Cancel any time")
                    .font(.caption)
                    .foregroundStyle(JL.ink2)
            }
            .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(JL.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(chosen ? JL.ink : Color(hex: 0xCFC6B6), lineWidth: 2.5))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    // MARK: - Starting, and the terms

    private var footer: some View {
        VStack(spacing: 8) {
            if let notice = plus.notice {
                Text(notice)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(JL.redText)
                    .multilineTextAlignment(.center)
            }
            Button {
                Task {
                    if await plus.start(plan) == .purchased {
                        result = .purchased
                    }
                }
            } label: {
                if plus.busy {
                    ProgressView()
                        .tint(JL.card)
                } else {
                    Text(plus.offer?.trial == true ? "Start 7-day free trial" : "Start Plus")
                }
            }
            .buttonStyle(JLPrimaryButtonStyle(height: 54))
            .disabled(plus.offer == nil || plus.busy)
            if let offer = plus.offer {
                let billed = plan == .yearly ? "\(offer.yearly.price) a year" : "\(offer.monthly.price) a month"
                Group {
                    if offer.trial {
                        Text("7 days free, then **\(billed)**")
                    } else {
                        Text("**\(billed)**")
                    }
                }
                .font(.subheadline)
            }
            Text("Renews automatically until you cancel. Cancel at least 24 hours before the free week or a period ends, in Settings → your name → Subscriptions.")
                .font(.caption)
                .foregroundStyle(JL.ink2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Button("Terms of Use") { openURL(Self.termsOfUse) }
                Text("·")
                Button("Privacy Policy") { openURL(AppLinks.privacy) }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(JL.redText)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(JL.paper)
    }
}
