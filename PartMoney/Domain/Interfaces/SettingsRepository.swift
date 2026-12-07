//
//  SettingsRepository.swift
//  PartMoney
//
//  Domain-layer contract for WorkSettings persistence. Implemented in Data/Repositories.
//

import Foundation

protocol SettingsRepository {
    func fetchSettings() -> WorkSettings
    func save(_ settings: WorkSettings)
    /// Restores default settings. Works and presets are untouched.
    func reset()
}
