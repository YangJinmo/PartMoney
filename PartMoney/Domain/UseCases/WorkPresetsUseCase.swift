//
//  WorkPresetsUseCase.swift
//  PartMoney
//
//  Application logic for reusable work presets. Depends only on WorkPresetsRepository
//  and EntitlementRepository.
//

import Foundation

protocol WorkPresetsUseCase {
    /// Number of presets a non-paying user may keep.
    var freePresetLimit: Int { get }
    func fetchPresets() -> [WorkPreset]
    /// Whether a *new* preset can be created right now (existing presets can
    /// always be edited regardless of this).
    func canAddPreset() -> Bool
    /// Inserts or updates `preset`. Returns false only when this would insert
    /// a preset beyond `freePresetLimit` without the unlimited entitlement —
    /// updating an existing preset always succeeds.
    @discardableResult
    func save(_ preset: WorkPreset) -> Bool
    func delete(_ preset: WorkPreset)
    func deleteAll()
}

final class DefaultWorkPresetsUseCase: WorkPresetsUseCase {
    let freePresetLimit = 2

    private let repository: WorkPresetsRepository
    private let entitlementRepository: EntitlementRepository

    init(repository: WorkPresetsRepository, entitlementRepository: EntitlementRepository) {
        self.repository = repository
        self.entitlementRepository = entitlementRepository
    }

    func fetchPresets() -> [WorkPreset] {
        repository.fetchPresets()
    }

    func canAddPreset() -> Bool {
        entitlementRepository.hasUnlimitedPresets() || repository.fetchPresets().count < freePresetLimit
    }

    @discardableResult
    func save(_ preset: WorkPreset) -> Bool {
        var presets = repository.fetchPresets()
        if let idx = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[idx] = preset
            repository.save(presets)
            return true
        }
        guard canAddPreset() else { return false }
        presets.append(preset)
        repository.save(presets)
        return true
    }

    func delete(_ preset: WorkPreset) {
        var presets = repository.fetchPresets()
        presets.removeAll { $0.id == preset.id }
        repository.save(presets)
    }

    func deleteAll() {
        repository.save([])
    }
}
