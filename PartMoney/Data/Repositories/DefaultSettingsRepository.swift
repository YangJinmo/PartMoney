//
//  DefaultSettingsRepository.swift
//  PartMoney
//

import Foundation

final class DefaultSettingsRepository: SettingsRepository {
    private let storage: UserDefaultsStorage

    init(storage: UserDefaultsStorage = UserDefaultsStorage()) {
        self.storage = storage
    }

    func fetchSettings() -> WorkSettings {
        storage.load(WorkSettings.self, forKey: UserDefaultsKey.settings, default: WorkSettings())
    }

    func save(_ settings: WorkSettings) {
        storage.save(settings, forKey: UserDefaultsKey.settings)
    }

    func reset() {
        storage.remove(forKey: UserDefaultsKey.settings)
    }
}
