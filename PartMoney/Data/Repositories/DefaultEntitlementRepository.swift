//
//  DefaultEntitlementRepository.swift
//  PartMoney
//
//  UserDefaults-backed entitlement flag. NOTE: unlockUnlimitedPresets() is not
//  wired to any payment yet — it exists so the paywall flow can be built and
//  tested end-to-end before StoreKit lands. Do not ship to the App Store until
//  it's replaced by a real purchase-verified implementation.
//

import Foundation

final class DefaultEntitlementRepository: EntitlementRepository {
    private let storage: UserDefaultsStorage

    init(storage: UserDefaultsStorage = UserDefaultsStorage()) {
        self.storage = storage
    }

    func hasUnlimitedPresets() -> Bool {
        storage.load(Bool.self, forKey: UserDefaultsKey.unlimitedPresetsUnlocked, default: false)
    }

    func unlockUnlimitedPresets() {
        storage.save(true, forKey: UserDefaultsKey.unlimitedPresetsUnlocked)
    }
}
