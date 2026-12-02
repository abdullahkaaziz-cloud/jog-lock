//
//  LocalNetworkGate.swift
//
//  Qur'an Focus's change to the vendored SDK (F1, D105; Vendor/RevenueCat/VENDORED.md), not upstream's.
//

import Foundation

/// A place for the app to stand in front of every request the SDK makes. The app sets `protocolClasses` once, before it
/// configures the SDK, and each URL session the SDK builds puts them before the system's. Left empty, nothing changes.
public enum LocalNetworkGate {

    /// `URLProtocol` subclasses consulted first, by every session the SDK makes.
    public nonisolated(unsafe) static var protocolClasses: [AnyClass] = []

    /// Whether the SDK adds the iPhone's vendor identifier to the headers of every request, as upstream's does. The app turns
    /// it off: a receipt and the SDK's random ID are all RevenueCat needs.
    public nonisolated(unsafe) static var sendsVendorIdentifier = true

    static func apply(to configuration: URLSessionConfiguration) {
        configuration.protocolClasses = Self.protocolClasses + (configuration.protocolClasses ?? [])
    }

    /// In place of `URLSession.shared` for what the SDK fetches without building a session of its own.
    static let sharedSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        Self.apply(to: configuration)
        return URLSession(configuration: configuration)
    }()

}
