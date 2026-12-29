//
//  FreeEntitlementRepository.swift
//  PartMoney
//
//  EntitlementRepository for builds that ship without In-App Purchase (1.0 is free).
//  Every paid feature is unlocked and StoreKit is never called, so no product lookup,
//  purchase sheet or transaction listener runs. Switch back with
//  PurchaseAvailability.isEnabled when the purchase returns in an update.
//

import Foundation

nonisolated enum PurchaseAvailability {
    /// false for 1.0: the app is free and the In-App Purchase product is not offered.
    static let isEnabled = false
}

final class FreeEntitlementRepository: EntitlementRepository {
    func hasUnlimitedPresets() -> Bool { true }
    func unlimitedPresetsPrice() async -> String? { nil }
    func purchaseUnlimitedPresets() async throws -> PurchaseOutcome { .purchased }
    func restorePurchases() async throws -> Bool { true }
    func startObservingTransactions() {}
}
