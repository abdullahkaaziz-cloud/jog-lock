//
//  Purchases.swift
//  JogLockTracker
//
//  Jog for It Plus through the App Store, with RevenueCat recording
//  purchases. The only file that imports RevenueCat or StoreKit, in the app
//  only, never the extensions. Ported from Tilawah Key (F1, D104, D105).
//
//  What a person has is read from the App Store's own record on the iPhone
//  (StoreKit), which works offline and needs no RevenueCat. RevenueCat starts
//  only when someone starts Plus or restores, or when the App Store already
//  shows a Plus purchase (so it can record it): until then the app contacts
//  nobody. Once started, `PurchasesGate` lets through only a receipt, the
//  customer's information and their attributes, to RevenueCat's API host.
//  Nothing here decides the lock, runs or unlocking.
//

import Foundation
import JogLockCore
@preconcurrency import RevenueCat
import StoreKit
import Synchronization

final class AppStorePlusStore: PlusStoring {
    /// The two products, exactly as App Store Connect has them.
    static let productIDs: [PlusPlan: String] = [
        .monthly: "com.abdullahaziz.JogLockTracker.plus.monthly",
        .yearly: "com.abdullahaziz.JogLockTracker.plus.yearly",
    ]
    private let key: String
    private let configured = Mutex(false)

    /// nil without RevenueCat's public SDK key in the build: then there's no
    /// Plus at all, and nothing is limited. The key lives in
    /// `JogLockTracker/Secrets/revenuecat-public-key.txt`, which git ignores.
    init?() {
        guard let url = Bundle.main.url(forResource: "revenuecat-public-key", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let key = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // A public Apple key only: a secret key (sk_…) never belongs in an app.
        guard key.hasPrefix("appl_"), key.count >= 20 else { return nil }
        self.key = key
    }

    static func id(_ plan: PlusPlan) -> String { productIDs[plan] ?? "" }
    static func plan(of productID: String) -> PlusPlan? { productIDs.first { $0.value == productID }?.key }

    // MARK: What's offered

    func offer() async throws -> PlusOffer {
        let products = try await Product.products(for: Array(Self.productIDs.values))
        guard let monthly = products.first(where: { $0.id == Self.id(.monthly) }),
              let yearly = products.first(where: { $0.id == Self.id(.yearly) })
        else { throw PlusStoreError.productsUnavailable }
        func option(_ plan: PlusPlan, _ product: Product) -> PlusOffer.Option {
            PlusOffer.Option(plan: plan, price: product.displayPrice, amount: product.price,
                             perMonth: plan == .yearly ? (product.price / 12).formatted(product.priceFormatStyle) : nil)
        }
        // A free week on both plans that this Apple Account hasn't had: the store says so.
        var trial = Self.isFreeWeek(monthly.subscription?.introductoryOffer)
            && Self.isFreeWeek(yearly.subscription?.introductoryOffer)
        if trial, let info = yearly.subscription {
            trial = await info.isEligibleForIntroOffer
        }
        return PlusOffer(monthly: option(.monthly, monthly), yearly: option(.yearly, yearly), trial: trial)
    }

    private static func isFreeWeek(_ offer: Product.SubscriptionOffer?) -> Bool {
        guard let offer, offer.paymentMode == .freeTrial else { return false }
        return (offer.period.unit == .week && offer.period.value == 1)
            || (offer.period.unit == .day && offer.period.value == 7)
    }

    // MARK: What a person has

    func subscription() async throws -> PlusStoreAnswer {
        var best: (transaction: Transaction, plan: PlusPlan, expires: Date)?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  let plan = Self.plan(of: transaction.productID),
                  transaction.revocationDate == nil,
                  let expires = transaction.expirationDate, expires > Date() else { continue }
            if best.map({ expires > $0.expires }) ?? true {
                best = (transaction, plan, expires)
            }
        }
        guard let best else {
            // Nothing current: nothing bought, it ended, or an iPhone that's
            // offline (or yet to hear of a renewal) lists nothing. Those can't be
            // told apart, so `PlusAccess.resolve` keeps what was last seen. A
            // refund is the one end the iPhone records.
            var refunded = false
            var bought = false
            for id in Self.productIDs.values {
                guard let latest = await Transaction.latest(for: id) else { continue }
                bought = true
                if case .verified(let transaction) = latest, transaction.revocationDate != nil {
                    refunded = true
                }
            }
            if !bought {
                for await result in Transaction.all where Self.plan(of: result.unsafePayloadValue.productID) != nil {
                    bought = true
                    break
                }
            }
            return refunded ? .ended : (bought ? .nothingCurrent : PlusStoreAnswer.none)
        }
        var willRenew = true
        var billing = false
        if let product = try? await Product.products(for: [best.transaction.productID]).first,
           let statuses = try? await product.subscription?.status,
           let status = statuses.first(where: {
               $0.transaction.unsafePayloadValue.originalID == best.transaction.originalID
           }) ?? statuses.first,
           case .verified(let renewal) = status.renewalInfo {
            willRenew = renewal.willAutoRenew
            billing = renewal.isInBillingRetry
        }
        // Someone who has paid is recorded by RevenueCat, if they weren't yet.
        await configureSDK()
        let offer = best.transaction.offer
        return .subscription(PlusSubscription(
            plan: best.plan, expires: best.expires,
            inTrial: offer?.type == .introductory && offer?.paymentMode == .freeTrial,
            willRenew: willRenew, billingIssue: billing))
    }

    // MARK: Starting and restoring

    func start(_ plan: PlusPlan) async throws -> PlusPurchase {
        await configureSDK()
        guard let product = await Purchases.shared.products([Self.id(plan)]).first else {
            throw PlusStoreError.productsUnavailable
        }
        do {
            let result = try await Purchases.shared.purchase(product: product)
            return result.userCancelled ? .cancelled : .purchased
        } catch {
            switch (error as NSError).code {
            case ErrorCode.purchaseCancelledError.rawValue: return .cancelled
            case ErrorCode.paymentPendingError.rawValue: return .pending
            default: throw error
            }
        }
    }

    func restore() async throws {
        await configureSDK()
        _ = try await Purchases.shared.restorePurchases()
    }

    /// A renewal, an expiry, a refund, a purchase made elsewhere, an offer
    /// code: the App Store tells the app.
    func changes() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let task = Task {
                for await _ in Transaction.updates {
                    continuation.yield()
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: RevenueCat

    /// Opens the gate, then starts the SDK: once per launch, and only from
    /// the three places above.
    @MainActor private func configureSDK() {
        let first = configured.withLock { started -> Bool in
            defer { started = true }
            return !started
        }
        guard first else { return }
        PurchasesGate.open(rule: PurchasesNetworkRule())
        LocalNetworkGate.protocolClasses = [PurchasesGate.self]
        LocalNetworkGate.sendsVendorIdentifier = false
        Purchases.logLevel = .error
        // Everything it can do beyond a purchase is off or never asked for
        // (Vendor/RevenueCat/VENDORED.md).
        Purchases.configure(
            with: Configuration.Builder(withAPIKey: key)
                .with(storeKitVersion: .storeKit2)
                .with(diagnosticsEnabled: false)
                .with(automaticDeviceIdentifierCollectionEnabled: false)
                .build())
    }
}

enum PlusStoreError: Error {
    case productsUnavailable
}

/// In front of every request RevenueCat's SDK makes. It takes the ones
/// `PurchasesNetworkRule` refuses and fails them on the iPhone; the ones it
/// allows go on as usual. Before Plus is started it refuses all.
/// @unchecked Sendable: URLProtocol isn't, and an instance is only used by
/// the loading system that made it.
final class PurchasesGate: URLProtocol, @unchecked Sendable {
    private static let started = Mutex(false)
    private static let rule = Mutex(PurchasesNetworkRule())

    fileprivate static func open(rule next: PurchasesNetworkRule) {
        rule.withLock { $0 = next }
        started.withLock { $0 = true }
    }

    override class func canInit(with request: URLRequest) -> Bool {
        let open = started.withLock { $0 }
        let allowed = rule.withLock { $0.allows(url: request.url, method: request.httpMethod, started: open) }
        return !allowed
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() { client?.urlProtocol(self, didFailWithError: URLError(.cancelled)) }
    override func stopLoading() {}
}
