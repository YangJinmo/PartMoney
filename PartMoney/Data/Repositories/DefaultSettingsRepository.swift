//
//  DefaultSettingsRepository.swift
//  PartMoney
//

import Foundation

final class DefaultSettingsRepository: SettingsRepository {
    private static let key = "worksLog.settings"
    /// Mirrors DefaultWorksRepository's key. Reset-all clears both, matching
    /// the legacy WorkSettingsStore.reset() behavior.
    private static let worksKey = "worksLog.works"
    private let storage: UserDefaultsStorage

    init(storage: UserDefaultsStorage = UserDefaultsStorage()) {
        self.storage = storage
    }

    func fetchSettings() -> WorkSettings {
        storage.load(WorkSettings.self, forKey: Self.key, default: WorkSettings())
    }

    func save(_ settings: WorkSettings) {
        storage.save(settings, forKey: Self.key)
    }

    func resetAll() {
        storage.remove(forKey: Self.key)
        storage.remove(forKey: Self.worksKey)
    }
}
