//
//  SettingsUseCaseTests.swift
//  PartMoneyTests
//

import Testing
@testable import PartMoney

struct SettingsUseCaseTests {
    @Test func fetchReturnsRepositoryDefaultWhenEmpty() {
        let repo = FakeSettingsRepository()
        let useCase = DefaultSettingsUseCase(repository: repo)

        #expect(useCase.fetchSettings().currency == .krw)
    }

    @Test func saveUpdatesRepository() {
        let repo = FakeSettingsRepository()
        let useCase = DefaultSettingsUseCase(repository: repo)
        var settings = useCase.fetchSettings()
        settings.defaultHourlyRate = 12345

        useCase.save(settings)

        #expect(repo.settings.defaultHourlyRate == 12345)
    }

    @Test func resetAllDelegatesToRepository() {
        let repo = FakeSettingsRepository()
        let useCase = DefaultSettingsUseCase(repository: repo)

        useCase.resetAll()

        #expect(repo.resetCalled)
    }
}
