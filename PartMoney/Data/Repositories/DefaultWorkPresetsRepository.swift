//
//  DefaultWorkPresetsRepository.swift
//  PartMoney
//

import Foundation

final class DefaultWorkPresetsRepository: WorkPresetsRepository {
    private static let key = "myWorks.list"
    private let storage: UserDefaultsStorage

    init(storage: UserDefaultsStorage = UserDefaultsStorage()) {
        self.storage = storage
    }

    func fetchPresets() -> [WorkPreset] {
        storage.load([WorkPreset].self, forKey: Self.key, default: [])
    }

    func save(_ presets: [WorkPreset]) {
        storage.save(presets, forKey: Self.key)
    }
}
