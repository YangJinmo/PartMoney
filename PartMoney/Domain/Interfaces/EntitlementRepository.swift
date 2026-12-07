//
//  EntitlementRepository.swift
//  PartMoney
//
//  Domain-layer contract for paid-feature unlocks. The Data-layer implementation
//  is backed by StoreKit 2; Domain stays free of any StoreKit types.
//

import Foundation

enum PurchaseOutcome: Equatable {
    case purchased
    case cancelled
    /// Awaiting external approval (e.g. Ask to Buy); the entitlement arrives later
    /// through the transaction listener.
    case pending
}

enum PurchaseError: Error {
    case productUnavailable
    case unverified
}

protocol EntitlementRepository {
    /// Synchronous, cache-backed so the UI can gate features without awaiting
    /// StoreKit (works offline).
    func hasUnlimitedPresets() -> Bool
    /// Localized price of the unlimited-presets product (e.g. "₩3,300"), or nil if
    /// the product can't be loaded.
    func unlimitedPresetsPrice() async -> String?
    func purchaseUnlimitedPresets() async throws -> PurchaseOutcome
    /// Re-syncs with the App Store. Returns whether the entitlement is active afterwards.
    func restorePurchases() async throws -> Bool
    /// Re-checks current entitlements and starts listening for transactions that
    /// complete outside the purchase flow (renewals, refunds, Ask to Buy approvals).
    func startObservingTransactions()
}
