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

    private func makeUseCase(
        repository: FakeWorkPresetsRepository = FakeWorkPresetsRepository(),
        entitlements: FakeEntitlementRepository = FakeEntitlementRepository()
    ) -> DefaultWorkPresetsUseCase {
        DefaultWorkPresetsUseCase(repository: repository, entitlementRepository: entitlements)
    }

    @Test func saveInsertsNewPreset() {
        let repo = FakeWorkPresetsRepository()
        let useCase = makeUseCase(repository: repo)

        useCase.save(makePreset())

        #expect(repo.presets.count == 1)
    }

    @Test func saveUpsertsExistingPresetById() {
        let repo = FakeWorkPresetsRepository()
        let useCase = makeUseCase(repository: repo)
        var preset = makePreset(name: "Original")
        useCase.save(preset)

        preset.name = "Renamed"
        useCase.save(preset)

        #expect(repo.presets.count == 1)
        #expect(repo.presets.first?.name == "Renamed")
    }

    @Test func deleteRemovesPresetById() {
        let repo = FakeWorkPresetsRepository()
        let useCase = makeUseCase(repository: repo)
        let preset = makePreset()
        useCase.save(preset)

        useCase.delete(preset)

        #expect(repo.presets.isEmpty)
    }

    @Test func canAddPresetIsTrueWithinFreeLimit() {
        let useCase = makeUseCase()

        #expect(useCase.canAddPreset())
    }

    @Test func saveRejectsNewPresetBeyondFreeLimit() {
        let repo = FakeWorkPresetsRepository()
        let useCase = makeUseCase(repository: repo)

        for _ in 0..<useCase.freePresetLimit {
            #expect(useCase.save(makePreset()))
        }

        #expect(!useCase.canAddPreset())
        #expect(!useCase.save(makePreset()))
        #expect(repo.presets.count == useCase.freePresetLimit)
    }

    @Test func saveAllowsUpdatingExistingPresetPastFreeLimit() {
        let repo = FakeWorkPresetsRepository()
        let useCase = makeUseCase(repository: repo)
        var saved: [WorkPreset] = []
        for _ in 0..<useCase.freePresetLimit {
            let preset = makePreset()
            useCase.save(preset)
            saved.append(preset)
        }

        var toUpdate = saved[0]
        toUpdate.name = "Updated"

        #expect(useCase.save(toUpdate))
        #expect(repo.presets.first(where: { $0.id == toUpdate.id })?.name == "Updated")
    }

    @Test func unlimitedEntitlementBypassesFreeLimit() {
        let repo = FakeWorkPresetsRepository()
        let entitlements = FakeEntitlementRepository()
        entitlements.unlimitedPresetsUnlocked = true
        let useCase = makeUseCase(repository: repo, entitlements: entitlements)

        for _ in 0..<(useCase.freePresetLimit + 3) {
            #expect(useCase.save(makePreset()))
        }

        #expect(useCase.canAddPreset())
        #expect(repo.presets.count == useCase.freePresetLimit + 3)
    }

    @Test func losingEntitlementKeepsExistingPresetsAndOnlyBlocksNewOnes() {
        let repo = FakeWorkPresetsRepository()
        let entitlements = FakeEntitlementRepository()
        entitlements.unlimitedPresetsUnlocked = true
        let useCase = makeUseCase(repository: repo, entitlements: entitlements)
        for _ in 0..<(useCase.freePresetLimit + 2) {
            useCase.save(makePreset())
        }

        entitlements.unlimitedPresetsUnlocked = false

        #expect(useCase.fetchPresets().count == useCase.freePresetLimit + 2)
        #expect(useCase.save(useCase.fetchPresets()[0]))
        #expect(!useCase.save(makePreset()))
    }
}
