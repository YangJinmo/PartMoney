//
//  WorkPresetsUseCaseTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct WorkPresetsUseCaseTests {
    private func makePreset(name: String = "Morning") -> WorkPreset {
        let start = Date()
        let end = start.addingTimeInterval(8 * 3600)
        return WorkPreset(name: name, startTime: start, endTime: end, breakHours: 1,
                           overtimeHours: 0, rate: 10000, multiplier: 1.5,
                           currency: .krw, color: .green, notes: "")
    }

    @Test func saveInsertsNewPreset() {
        let repo = FakeWorkPresetsRepository()
        let useCase = DefaultWorkPresetsUseCase(repository: repo)

        useCase.save(makePreset())

        #expect(repo.presets.count == 1)
    }

    @Test func saveUpsertsExistingPresetById() {
        let repo = FakeWorkPresetsRepository()
        let useCase = DefaultWorkPresetsUseCase(repository: repo)
        var preset = makePreset(name: "Original")
        useCase.save(preset)

        preset.name = "Renamed"
        useCase.save(preset)

        #expect(repo.presets.count == 1)
        #expect(repo.presets.first?.name == "Renamed")
    }

    @Test func deleteRemovesPresetById() {
        let repo = FakeWorkPresetsRepository()
        let useCase = DefaultWorkPresetsUseCase(repository: repo)
        let preset = makePreset()
        useCase.save(preset)

        useCase.delete(preset)

        #expect(repo.presets.isEmpty)
    }
}
