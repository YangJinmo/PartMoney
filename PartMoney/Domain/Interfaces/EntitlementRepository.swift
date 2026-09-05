//
//  EntitlementRepository.swift
//  PartMoney
//
//  Domain-layer contract for paid-feature unlocks. The Data-layer implementation
//  is UserDefaults-backed for now; a StoreKit-backed implementation will replace
//  it behind this same protocol once in-app purchases are wired up.
//

import Foundation

protocol EntitlementRepository {
    func hasUnlimitedPresets() -> Bool
    func unlockUnlimitedPresets()
}
