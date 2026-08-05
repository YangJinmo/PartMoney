//
//  DefaultWorkPresetsRepository.swift
//  PartMoney
//

import Foundation

final class DefaultWorkPresetsRepository: WorkPresetsRepository {
    private let storage: UserDefaultsStorage

    init(storage: UserDefaultsStorage = UserDefaultsStorage()) {
        self.storage = storage
    }

    func fetchPresets() -> [WorkPreset] {
        storage.load([WorkPreset].self, forKey: UserDefaultsKey.presets, default: [])
    }

    func save(_ presets: [WorkPreset]) {
        storage.save(presets, forKey: UserDefaultsKey.presets)
    }
}
