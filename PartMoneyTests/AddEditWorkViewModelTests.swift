//
//  AddEditWorkViewModelTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct AddEditWorkViewModelTests {
    private var cal: Calendar { Calendar.current }

    private func makeWork(rate: Double = 12000, breakHours: Double = 1.5, otHours: Double = 0.25,
                           workColor: WorkColor = .blue) -> Work {
        let start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: Date())!
        let end = cal.date(bySettingHour: 18, minute: 0, second: 0, of: Date())!
        return Work(date: start, name: "Original", startTime: start, endTime: end,
                    breakHours: breakHours, rate: rate, currency: .krw,
                    otHours: otHours, otMultiplier: 1.5, memo: "note", workColor: workColor)
    }

    private func makeViewModel(work: Work? = nil, date: Date = Date(),
                                settings: WorkSettings = WorkSettings()) -> AddEditWorkViewModel {
        let settingsRepo = FakeSettingsRepository()
        settingsRepo.settings = settings
        let settingsUseCase = DefaultSettingsUseCase(repository: settingsRepo)
        let presetsUseCase = DefaultWorkPresetsUseCase(
            repository: FakeWorkPresetsRepository(),
            entitlementRepository: FakeEntitlementRepository()
        )
        return AddEditWorkViewModel(date: date, work: work, defaultName: "", settingsUseCase: settingsUseCase, presetsUseCase: presetsUseCase)
    }

    @Test func existingWorkPrefillsFieldsFromWork() {
        let work = makeWork()
        let vm = makeViewModel(work: work)

        #expect(vm.workName == "Original")
        #expect(vm.breakH == 1 && vm.breakM == 30)
        #expect(vm.otH == 0 && vm.otM == 15)
        #expect(vm.rate == formatDecimalInput(12000))
        #expect(vm.workColor == .blue)
    }

    @Test func newWorkUsesSettingsDefaultsWhenPresent() {
        var settings = WorkSettings()
        settings.defaultHourlyRate = 15000
        settings.defaultBreakHours = 0.5
        settings.overtimeMultiplier = 2.0
        let vm = makeViewModel(settings: settings)

        #expect(vm.rate == formatDecimalInput(15000))
        #expect(vm.breakH == 0 && vm.breakM == 30)
        #expect(vm.otMultiplier == "2")
        #expect(vm.workColor == nil)
    }

    @Test func newWorkFallsBackToHardcodedDefaultsWhenSettingsAreZero() {
        var settings = WorkSettings()
        settings.defaultHourlyRate = 0
        settings.defaultBreakHours = 0
        let vm = makeViewModel(settings: settings)

        #expect(vm.rate == formatDecimalInput(MinimumWage.currentKoreaHourly))
        #expect(vm.breakH == 1 && vm.breakM == 0)
    }

    @Test func onStartTimeChangedPushesEndTimeForwardWhenNoLongerAfterStart() {
        let vm = makeViewModel()
        vm.startTime = vm.endTime
        vm.onStartTimeChanged()

        let expected = cal.date(byAdding: .hour, value: 1, to: vm.startTime)!
        #expect(cal.isDate(vm.endTime, equalTo: expected, toGranularity: .minute))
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
        vm.rate = "12000"
        vm.onRateChanged()

        #expect(vm.rate == formatDecimalInput(12000))
    }

    @Test func applyPresetCopiesTimeOfDayOntoExistingWorkDate() {
        let vm = makeViewModel()
        let workDay = cal.date(from: DateComponents(year: 2026, month: 3, day: 15))!
        vm.workDate = workDay
        let presetStart = cal.date(bySettingHour: 14, minute: 30, second: 0, of: Date())!
        let presetEnd = cal.date(bySettingHour: 20, minute: 0, second: 0, of: Date())!
        let preset = WorkPreset(name: "Evening", startTime: presetStart, endTime: presetEnd,
                                 breakHours: 0.5, overtimeHours: 0, rate: 11000, multiplier: 1.5,
                                 currency: .krw, color: .purple, notes: "")

        vm.applyPreset(preset)

        #expect(vm.workName == "Evening")
        #expect(vm.workColor == .purple)
        #expect(cal.isDate(vm.startTime, inSameDayAs: workDay))
        #expect(cal.component(.hour, from: vm.startTime) == 14)
        #expect(cal.component(.minute, from: vm.startTime) == 30)
    }

    @Test func buildWorkFailsAndShowsToastWhenNameIsBlank() {
        let vm = makeViewModel()
        vm.workName = "   "
        vm.workColor = .green

        #expect(vm.buildWork() == nil)
        #expect(vm.toastMessage != nil)
    }

    @Test func buildWorkFailsAndShowsToastWhenColorIsMissing() {
        let vm = makeViewModel()
        vm.workName = "Shift"
        vm.workColor = nil

        #expect(vm.buildWork() == nil)
        #expect(vm.toastMessage != nil)
    }

    @Test func buildWorkSucceedsAndPreservesIdWhenEditingExistingWork() {
        let original = makeWork()
        let vm = makeViewModel(work: original)
        vm.workName = "Renamed"

        let built = vm.buildWork()

        #expect(built?.id == original.id)
        #expect(built?.name == "Renamed")
    }

    // MARK: Automatic break time

    private func at(_ hour: Int, _ minute: Int = 0) -> Date {
        cal.date(bySettingHour: hour, minute: minute, second: 0, of: Date())!
    }

    @Test func shorterThanNineHoursSetsBreakToZeroAndNineOrMoreToOneHour() {
        let vm = makeViewModel()
        vm.endTime = at(17); vm.onEndTimeChanged()
        #expect(vm.breakH == 0 && vm.breakM == 0)
        vm.endTime = at(18); vm.onEndTimeChanged()
        #expect(vm.breakH == 1 && vm.breakM == 0)
        vm.startTime = at(10); vm.onStartTimeChanged()
        #expect(vm.breakH == 0 && vm.breakM == 0)
    }

    @Test func openingAnExistingWorkKeepsItsBreak() {
        let vm = makeViewModel(work: makeWork(breakHours: 1.5))
        vm.onStartTimeChanged()
        vm.onEndTimeChanged()
        #expect(vm.breakH == 1 && vm.breakM == 30)
    }

    @Test func applyingAPresetKeepsThePresetsOwnBreak() {
        let vm = makeViewModel()
        let preset = WorkPreset(name: "Long", startTime: at(8), endTime: at(20), breakHours: 0.5,
                                overtimeHours: 0, rate: 10000, multiplier: 1.5,
                                currency: .krw, color: .blue, notes: "")
        vm.applyPreset(preset)
        vm.onStartTimeChanged()
        vm.onEndTimeChanged()
        #expect(vm.breakH == 0 && vm.breakM == 30)
    }
}
