//
//  WorkPresetsUseCase.swift
//  PartMoney
//
//  Application logic for reusable work presets. Depends only on WorkPresetsRepository.
//

import Foundation

protocol WorkPresetsUseCase {
    func fetchPresets() -> [WorkPreset]
    func save(_ preset: WorkPreset)
    func delete(_ preset: WorkPreset)
}

final class DefaultWorkPresetsUseCase: WorkPresetsUseCase {
    private let repository: WorkPresetsRepository

    init(repository: WorkPresetsRepository) {
        self.repository = repository
    }

    func fetchPresets() -> [WorkPreset] {
        repository.fetchPresets()
    }

    func save(_ preset: WorkPreset) {
        var presets = repository.fetchPresets()
        if let idx = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[idx] = preset
        } else {
            presets.append(preset)
        }
        repository.save(presets)
    }

    func delete(_ preset: WorkPreset) {
        var presets = repository.fetchPresets()
        presets.removeAll { $0.id == preset.id }
        repository.save(presets)
    }
}
