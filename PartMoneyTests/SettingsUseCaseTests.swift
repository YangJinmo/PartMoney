//
//  SettingsUseCaseTests.swift
//  PartMoneyTests
//

import Foundation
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

    @Test func resetDelegatesToRepository() {
        let repo = FakeSettingsRepository()
        let useCase = DefaultSettingsUseCase(repository: repo)

        useCase.reset()

        #expect(repo.resetCalled)
    }

    @Test func resettingSettingsLeavesLoggedWorksInStorage() throws {
        let suite = "SettingsUseCaseTests.reset"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Data("works".utf8), forKey: UserDefaultsKey.works)
        defaults.set(Data("settings".utf8), forKey: UserDefaultsKey.settings)

        DefaultSettingsRepository(storage: UserDefaultsStorage(defaults: defaults)).reset()

        #expect(defaults.data(forKey: UserDefaultsKey.settings) == nil)
        #expect(defaults.data(forKey: UserDefaultsKey.works) != nil)
    }
}
