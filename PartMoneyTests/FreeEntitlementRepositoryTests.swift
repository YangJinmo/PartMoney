//
//  FreeEntitlementRepositoryTests.swift
//  PartMoneyTests
//
//  1.0 ships without In-App Purchase: every paid feature must be open.
//

import Foundation
import Testing
@testable import PartMoney

struct FreeEntitlementRepositoryTests {
    @Test func purchasesAreOffForThisRelease() {
        #expect(PurchaseAvailability.isEnabled == false)
    }

    @Test func everyPaidFeatureIsUnlocked() async throws {
        let repository = FreeEntitlementRepository()
        #expect(repository.hasUnlimitedPresets())
        #expect(await repository.unlimitedPresetsPrice() == nil)
        #expect(try await repository.restorePurchases())
    }

    @Test func presetsAreNotLimitedPastTheFreeCount() {
        let presets = FakeWorkPresetsRepository()
        let start = Date()
        presets.presets = (0..<5).map { index in
            WorkPreset(name: "Preset \(index)", startTime: start, endTime: start.addingTimeInterval(8 * 3600),
                       breakHours: 1, overtimeHours: 0, rate: 10_700, multiplier: 1.5,
                       currency: .krw, color: .green, notes: "")
        }
        let useCase = DefaultWorkPresetsUseCase(repository: presets, entitlementRepository: FreeEntitlementRepository())
        #expect(presets.presets.count > useCase.freePresetLimit)
        #expect(useCase.canAddPreset())
    }

    @Test func lockedThemeIconsDoNotAskForAPurchase() {
        let useCase = DefaultThemeIconUseCase(service: FakeAppIconService(), entitlementRepository: FreeEntitlementRepository())
        #expect(useCase.requiresUnlock(enabled: true, color: .purple) == false)
    }
}
