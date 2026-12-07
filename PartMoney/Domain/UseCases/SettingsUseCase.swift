//
//  SettingsUseCase.swift
//  PartMoney
//
//  Application logic for app-wide default settings. Depends only on SettingsRepository.
//

import Foundation

protocol SettingsUseCase {
    func fetchSettings() -> WorkSettings
    func save(_ settings: WorkSettings)
    func reset()
}

final class DefaultSettingsUseCase: SettingsUseCase {
    private let repository: SettingsRepository

    init(repository: SettingsRepository) {
        self.repository = repository
    }

    func fetchSettings() -> WorkSettings {
        repository.fetchSettings()
    }

    func save(_ settings: WorkSettings) {
        repository.save(settings)
    }

    func reset() {
        repository.reset()
    }
}
