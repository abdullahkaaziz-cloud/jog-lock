//
//  ChoiceLimitSheet.swift
//  JogLockTracker
//
//  What the free plan says when a choice goes past one app: which one to
//  keep, or get Plus. Asked only where apps are chosen (the Lock tab's
//  picker, the first run's, and once Plus has ended); the screen that holds
//  the choice does what's picked here. The first run never offers Plus.
//  From Tilawah Key's free plan (D104, D105).
//

import FamilyControls
import JogLockCore
import ManagedSettings
import SwiftUI

extension ChoiceLimit.Use where App == ApplicationToken {
    init(_ selection: FamilyActivitySelection, typed: Int) {
        self.init(apps: selection.applicationTokens, categories: selection.categoryTokens.count,
                  websites: selection.webDomainTokens.count + typed)
    }
}

/// A choice past the free plan, as the question about it is shown.
struct LimitAsk: Identifiable {
    enum Kind: Equatable {
        /// Keep one of the picked apps. `picked`: how many apps; `extras`:
        /// categories or websites were picked too.
        case choose(picked: Int, extras: Bool)
        /// Only categories or websites were picked.
        case onlyInPlus
        /// The apps are locked until today's run, so they can only be added
        /// to, and the free plan's one app is taken.
        case lockedAdd
        /// Plus has ended with more locked than the free plan holds.
        case ended
    }

    let id = UUID()
    let kind: Kind
    /// The apps to keep one of, in the order the rest of the app shows them.
    let candidates: [ApplicationToken]

    /// What to ask about a pick and the websites typed in; nil when it fits
    /// or there's no limit. `saved`: what's locked now, which stands as it is.
    static func check(_ picked: FamilyActivitySelection, typed: [String], saved: FamilyActivitySelection,
                      savedTyped: [String], locked: Bool, limit: ChoiceLimit?) -> LimitAsk? {
        guard let limit else { return nil }
        let use = ChoiceLimit.Use<ApplicationToken>(picked, typed: typed.count)
        let before = ChoiceLimit.Use<ApplicationToken>(saved, typed: savedTyped.count)
        switch limit.verdict(picked: use, saved: before, locked: locked) {
        case .fits:
            return nil
        case .choose(let apps):
            return LimitAsk(kind: .choose(picked: apps.count, extras: use.categories + use.websites > 0),
                            candidates: steady(apps, in: picked))
        case .onlyInPlus:
            return LimitAsk(kind: .onlyInPlus, candidates: [])
        case .lockedAdd:
            return LimitAsk(kind: .lockedAdd, candidates: [])
        }
    }

    /// More locked than the free plan holds (only asked once Plus has ended).
    static func isOver(_ saved: FamilyActivitySelection, typed: [String]) -> Bool {
        !ChoiceLimit.free.allows(ChoiceLimit.Use<ApplicationToken>(saved, typed: typed.count))
    }

    /// Plus has ended: which of the locked apps to keep.
    static func ended(_ saved: FamilyActivitySelection) -> LimitAsk {
        LimitAsk(kind: .ended, candidates: steady(saved.applicationTokens, in: saved))
    }

    /// A choice of just the app kept.
    static func only(_ app: ApplicationToken) -> FamilyActivitySelection {
        var selection = FamilyActivitySelection()
        selection.applicationTokens = [app]
        return selection
    }

    private static func steady(_ apps: Set<ApplicationToken>, in selection: FamilyActivitySelection) -> [ApplicationToken] {
        ChosenToken.all(selection).compactMap { token in
            if case let .app(app) = token, apps.contains(app) {
                return app
            }
            return nil
        }
    }
}

extension LimitAsk.Kind {
    /// The question's name in usage data.
    var analytics: AnalyticsEvent.Limit {
        switch self {
        case .choose: .choose
        case .onlyInPlus: .onlyInPlus
        case .lockedAdd: .lockedAdd
        case .ended: .ended
        }
    }
}

/// "Free locks 1 app": keep one of these, or get Plus. Closing it keeps
/// what was saved before.
struct ChoiceLimitSheet: View {
    let ask: LimitAsk
    /// Plus is offered: everywhere but the first run.
    var offersPlus = true
    let keep: (ApplicationToken) -> Void
    let getPlus: () -> Void
    let close: () -> Void

    @State private var kept: ApplicationToken?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.body.weight(.bold))
                }
                .buttonStyle(.jlRound)
                .accessibilityLabel("Close")
            }
            Text(ask.kind == .ended ? "Plus has ended" : "Free locks 1 app")
                .font(.jlHeading(30, relativeTo: .largeTitle))
            Text(lead)
                .font(.body)
                .foregroundStyle(JL.ink2)
                .fixedSize(horizontal: false, vertical: true)
            if !ask.candidates.isEmpty {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(ask.candidates.enumerated()), id: \.offset) { index, app in
                            if index > 0 {
                                Rectangle()
                                    .fill(Color(hex: 0xEDE7DB))
                                    .frame(height: 1)
                            }
                            candidate(app)
                        }
                    }
                    .padding(.horizontal, 16)
                    .background(JL.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .frame(maxHeight: 300)
                .fixedSize(horizontal: false, vertical: true)
            }
            Label("Running, unlocking, borrowing and banked minutes stay free.", systemImage: "checkmark.seal")
                .font(.subheadline)
                .foregroundStyle(JL.ink2)
            Spacer(minLength: 0)
            actions
        }
        .foregroundStyle(JL.ink)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(JL.paper.ignoresSafeArea())
    }

    @ViewBuilder
    private var actions: some View {
        let selected = kept ?? ask.candidates.first
        switch ask.kind {
        case .choose, .ended:
            if let selected {
                Button("Keep this app") { keep(selected) }
                    .buttonStyle(.jlPrimary)
            }
            if offersPlus {
                Button("Get Plus instead", action: getPlus)
                    .buttonStyle(.jlOutlineWide)
            }
        case .onlyInPlus:
            if offersPlus {
                Button("Get Plus", action: getPlus)
                    .buttonStyle(.jlPrimary)
                Button("Choose an app instead", action: close)
                    .buttonStyle(.jlOutlineWide)
            } else {
                Button("Choose an app instead", action: close)
                    .buttonStyle(.jlPrimary)
            }
        case .lockedAdd:
            Button("Get Plus", action: getPlus)
                .buttonStyle(.jlPrimary)
            Button("Keep them as they are", action: close)
                .buttonStyle(.jlOutlineWide)
        }
    }

    private var lead: String {
        let more = offersPlus ? "or get Plus to lock them all" : "and lock more with Plus later, from the Lock tab"
        switch ask.kind {
        case let .choose(picked, extras) where picked >= 2:
            return extras
                ? "You chose \(picked) apps, and categories or websites. Keep one app, \(more)."
                : "You chose \(picked) apps. Keep one, \(more)."
        case .choose:
            return "Categories and websites are in Plus. Keep this app on its own, \(more)."
        case .onlyInPlus:
            return offersPlus
                ? "Categories and websites are in Plus. Choose an app instead, or get Plus."
                : "Categories and websites are in Plus. Choose an app instead."
        case .lockedAdd:
            return "Your apps stay locked until today's run, so you can only add to them, and the free plan locks one app. Get Plus to add more."
        case .ended:
            return "Your apps stay locked as you chose them until you pick the one to keep. The others open once you do. Or get Plus again to keep them all."
        }
    }

    private func candidate(_ app: ApplicationToken) -> some View {
        let selected = (kept ?? ask.candidates.first) == app
        return Button {
            kept = app
        } label: {
            HStack(spacing: 12) {
                ChosenToken.app(app).icon
                    .frame(width: 32, height: 32)
                ChosenToken.app(app).name
                    .font(.body.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? JL.red : JL.ink2)
            }
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
