//
//  WorkPresetsRepository.swift
//  PartMoney
//
//  Domain-layer contract for WorkPreset persistence. Implemented in Data/Repositories.
//

import Foundation

protocol WorkPresetsRepository {
    func fetchPresets() -> [WorkPreset]
    func save(_ presets: [WorkPreset])
}
