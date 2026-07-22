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
    /// Clears both settings and logged works — used by "Reset All Data".
    func resetAll()
}
