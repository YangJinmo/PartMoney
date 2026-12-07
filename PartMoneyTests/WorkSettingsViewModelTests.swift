//
//  WorkSettingsViewModelTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct WorkSettingsViewModelTests {
    private func makeWork(startTime: Date) -> Work {
        Work(date: startTime, name: "Shift", startTime: startTime,
             endTime: startTime.addingTimeInterval(3600), breakHours: 0, rate: 10000,
             currency: .krw, otHours: 0, otMultiplier: 1.5, memo: "")
    }

    private func makeViewModel(settingsRepo: FakeSettingsRepository = FakeSettingsRepository(),
                                worksRepo: FakeWorksRepository = FakeWorksRepository(),
                                scheduler: FakeNotificationScheduler = FakeNotificationScheduler(),
                                presetsRepo: FakeWorkPresetsRepository = FakeWorkPresetsRepository())
        -> (WorkSettingsViewModel, FakeSettingsRepository, FakeWorksRepository, FakeNotificationScheduler) {
        let vm = WorkSettingsViewModel(
            settingsUseCase: DefaultSettingsUseCase(repository: settingsRepo),
            worksUseCase: DefaultWorksUseCase(repository: worksRepo),
            presetsUseCase: DefaultWorkPresetsUseCase(repository: presetsRepo,
                                                      entitlementRepository: FakeEntitlementRepository()),
            notificationScheduler: scheduler
        )
        return (vm, settingsRepo, worksRepo, scheduler)
    }

    @Test func initLoadsSettingsAndDerivedInputFields() {
        let repo = FakeSettingsRepository()
        repo.settings.defaultHourlyRate = 12000
        repo.settings.defaultBreakHours = 1.5
        repo.settings.overtimeMultiplier = 2.0
        let (vm, _, _, _) = makeViewModel(settingsRepo: repo)

        #expect(vm.rateInput == formatDecimalInput(12000))
        #expect(vm.breakH == 1 && vm.breakM == 30)
        #expect(vm.otMultiplierInput == "2")
    }

    @Test func setWeekStartsOnSundayUpdatesSettingsAndPersists() {
        let (vm, repo, _, _) = makeViewModel()

        vm.setWeekStartsOnSunday(false)

        #expect(vm.settings.weekStartsOnSunday == false)
        #expect(repo.settings.weekStartsOnSunday == false)
    }

    @Test func enablingNotificationsRequestsAuthorizationAndSchedulesOnlyFutureWork() {
        let now = Date()
        let future = makeWork(startTime: now.addingTimeInterval(3600))
        let past = makeWork(startTime: now.addingTimeInterval(-3600))
        let worksRepo = FakeWorksRepository()
        worksRepo.works = [future, past]
        let (vm, _, _, scheduler) = makeViewModel(worksRepo: worksRepo)

        vm.setEnableNotifications(true)

        #expect(scheduler.authorizationRequested)
        #expect(scheduler.scheduledWorkReminders[future.id] != nil)
        #expect(scheduler.scheduledWorkReminders[past.id] == nil)
    }

    @Test func disablingNotificationsCancelsAllWorkReminders() {
        let (vm, _, _, scheduler) = makeViewModel()

        vm.setEnableNotifications(false)

        #expect(scheduler.allWorkRemindersCancelled)
        #expect(vm.settings.enableNotifications == false)
    }

    @Test func saveSettingsParsesInputsAndPersistsThemAndShowsToast() {
        let (vm, repo, _, _) = makeViewModel()
        vm.rateInput = "12,345"
        vm.breakH = 1
        vm.breakM = 30
        vm.otMultiplierInput = "2.5"

        vm.saveSettings()

        #expect(repo.settings.defaultHourlyRate == 12345)
        #expect(repo.settings.defaultBreakHours == 1.5)
        #expect(repo.settings.overtimeMultiplier == 2.5)
        #expect(vm.savedToast == true)
    }

    private struct ResetFixture {
        let vm: WorkSettingsViewModel
        let settings: FakeSettingsRepository
        let works: FakeWorksRepository
        let presets: FakeWorkPresetsRepository
        let scheduler: FakeNotificationScheduler
    }

    private func makeResetFixture() -> ResetFixture {
        let settingsRepo = FakeSettingsRepository()
        settingsRepo.settings.defaultHourlyRate = 99999
        let worksRepo = FakeWorksRepository()
        worksRepo.works = [makeWork(startTime: Date())]
        let presetsRepo = FakeWorkPresetsRepository()
        presetsRepo.presets = [WorkPreset(name: "P", startTime: Date(), endTime: Date(), breakHours: 0,
                                          overtimeHours: 0, rate: 10000, multiplier: 1.5,
                                          currency: .krw, color: .green, notes: "")]
        let (vm, _, _, scheduler) = makeViewModel(settingsRepo: settingsRepo, worksRepo: worksRepo,
                                                  presetsRepo: presetsRepo)
        return ResetFixture(vm: vm, settings: settingsRepo, works: worksRepo,
                            presets: presetsRepo, scheduler: scheduler)
    }

    @Test func countReportsStoredWorksAndPresetsButNotSettings() {
        let f = makeResetFixture()

        #expect(f.vm.count(of: .works) == 1)
        #expect(f.vm.count(of: .presets) == 1)
        #expect(f.vm.count(of: .settings) == nil)
    }

    @Test func resettingWorksDeletesOnlyWorksAndTheirReminders() {
        let f = makeResetFixture()

        f.vm.reset([.works])

        #expect(f.works.works.isEmpty)
        #expect(f.presets.presets.count == 1)
        #expect(!f.settings.resetCalled)
        #expect(f.scheduler.allWorkRemindersCancelled)
        #expect(!f.scheduler.paydayRemindersCancelled)
    }

    @Test func resettingPresetsDeletesOnlyPresets() {
        let f = makeResetFixture()

        f.vm.reset([.presets])

        #expect(f.presets.presets.isEmpty)
        #expect(f.works.works.count == 1)
        #expect(!f.settings.resetCalled)
        #expect(!f.scheduler.allWorkRemindersCancelled)
        #expect(!f.scheduler.paydayRemindersCancelled)
    }

    @Test func resettingSettingsRestoresDefaultsAndCancelsRemindersButKeepsData() {
        let f = makeResetFixture()

        f.vm.reset([.settings])

        #expect(f.settings.resetCalled)
        #expect(f.vm.settings.defaultHourlyRate == WorkSettings().defaultHourlyRate)
        #expect(f.vm.rateInput == formatDecimalInput(WorkSettings().defaultHourlyRate))
        #expect(f.scheduler.allWorkRemindersCancelled)
        #expect(f.scheduler.paydayRemindersCancelled)
        #expect(f.works.works.count == 1)
        #expect(f.presets.presets.count == 1)
    }

    @Test func resettingEverythingClearsAllThreeCategories() {
        let f = makeResetFixture()

        f.vm.reset(Set(DataResetItem.allCases))

        #expect(f.works.works.isEmpty)
        #expect(f.presets.presets.isEmpty)
        #expect(f.settings.resetCalled)
    }
}
