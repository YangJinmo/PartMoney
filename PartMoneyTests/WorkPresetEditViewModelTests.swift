//
//  WorkPresetEditViewModelTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct WorkPresetEditViewModelTests {
    private var cal: Calendar { Calendar.current }

    private func makePreset(rate: Double = 12000, breakHours: Double = 1.5, overtimeHours: Double = 0.25) -> WorkPreset {
        let start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: Date())!
        let end = cal.date(bySettingHour: 18, minute: 0, second: 0, of: Date())!
        return WorkPreset(name: "Original", startTime: start, endTime: end, breakHours: breakHours,
                           overtimeHours: overtimeHours, rate: rate, multiplier: 1.5,
                           currency: .krw, color: .blue, notes: "note")
    }

    private func makeViewModel(preset: WorkPreset? = nil, settings: WorkSettings = WorkSettings()) -> WorkPresetEditViewModel {
        let settingsRepo = FakeSettingsRepository()
        settingsRepo.settings = settings
        let settingsUseCase = DefaultSettingsUseCase(repository: settingsRepo)
        return WorkPresetEditViewModel(preset: preset, settingsUseCase: settingsUseCase)
    }

    @Test func existingPresetPrefillsFieldsFromPreset() {
        let preset = makePreset()
        let vm = makeViewModel(preset: preset)

        #expect(vm.name == "Original")
        #expect(vm.breakH == 1 && vm.breakM == 30)
        #expect(vm.otH == 0 && vm.otM == 15)
        #expect(vm.rate == formatDecimalInput(12000))
        #expect(vm.color == .blue)
        #expect(vm.notes == "note")
    }

    @Test func newPresetUsesSettingsDefaultsWhenPresent() {
        var settings = WorkSettings()
        settings.defaultHourlyRate = 15000
        settings.defaultBreakHours = 0.5
        settings.overtimeMultiplier = 2.0
        let vm = makeViewModel(settings: settings)

        #expect(vm.rate == formatDecimalInput(15000))
        #expect(vm.breakH == 0 && vm.breakM == 30)
        #expect(vm.multiplier == "2")
        #expect(vm.color == nil)
    }

    @Test func newPresetFallsBackToHardcodedRateWhenSettingsRateIsZero() {
        var settings = WorkSettings()
        settings.defaultHourlyRate = 0
        let vm = makeViewModel(settings: settings)

        #expect(vm.rate == formatDecimalInput(MinimumWage.currentKoreaHourly))
    }

    @Test func onEndTimeChangedSnapsToOneMinuteAfterStartWhenNotAfter() {
        let vm = makeViewModel()
        vm.endTime = vm.startTime.addingTimeInterval(-3600)
        vm.onEndTimeChanged()

        let expected = cal.date(byAdding: .minute, value: 1, to: vm.startTime)!
        #expect(cal.isDate(vm.endTime, equalTo: expected, toGranularity: .minute))
    }

    @Test func onRateChangedReformatsPlainDigitsWithGrouping() {
        let vm = makeViewModel()
        vm.rate = "9500"
        vm.onRateChanged()

        #expect(vm.rate == formatDecimalInput(9500))
    }

    @Test func buildPresetFailsAndShowsToastWhenNameIsBlank() {
        let vm = makeViewModel()
        vm.name = ""
        vm.color = .green

        #expect(vm.buildPreset() == nil)
        #expect(vm.toastMessage != nil)
    }

    @Test func buildPresetFailsAndShowsToastWhenColorIsMissing() {
        let vm = makeViewModel()
        vm.name = "Evening"
        vm.color = nil

        #expect(vm.buildPreset() == nil)
        #expect(vm.toastMessage != nil)
    }

    @Test func buildPresetSucceedsAndPreservesIdWhenEditingExistingPreset() {
        let original = makePreset()
        let vm = makeViewModel(preset: original)
        vm.name = "Renamed"

        let built = vm.buildPreset()

        #expect(built?.id == original.id)
        #expect(built?.name == "Renamed")
    }

    @Test func changingTheTimesSetsTheBreakByShiftLength() {
        let vm = makeViewModel()
        vm.endTime = cal.date(bySettingHour: 17, minute: 0, second: 0, of: Date())!
        vm.onEndTimeChanged()
        #expect(vm.breakH == 0 && vm.breakM == 0)
        vm.endTime = cal.date(bySettingHour: 18, minute: 0, second: 0, of: Date())!
        vm.onEndTimeChanged()
        #expect(vm.breakH == 1 && vm.breakM == 0)
    }

    @Test func openingAnExistingPresetKeepsItsBreak() {
        let vm = makeViewModel(preset: makePreset(breakHours: 1.5))
        vm.onStartTimeChanged()
        vm.onEndTimeChanged()
        #expect(vm.breakH == 1 && vm.breakM == 30)
    }
}
