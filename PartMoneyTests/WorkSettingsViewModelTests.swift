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
                                scheduler: FakeNotificationScheduler = FakeNotificationScheduler())
        -> (WorkSettingsViewModel, FakeSettingsRepository, FakeWorksRepository, FakeNotificationScheduler) {
        let vm = WorkSettingsViewModel(
            settingsUseCase: DefaultSettingsUseCase(repository: settingsRepo),
            worksUseCase: DefaultWorksUseCase(repository: worksRepo),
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

    @Test func resetAllRestoresDefaultsAndCancelsAllReminders() {
        let repo = FakeSettingsRepository()
        repo.settings.defaultHourlyRate = 99999
        let (vm, _, _, scheduler) = makeViewModel(settingsRepo: repo)

        vm.resetAll()

        #expect(repo.resetCalled)
        #expect(vm.settings.defaultHourlyRate == WorkSettings().defaultHourlyRate)
        #expect(vm.rateInput == formatDecimalInput(WorkSettings().defaultHourlyRate))
        #expect(scheduler.allWorkRemindersCancelled)
        #expect(scheduler.paydayRemindersCancelled)
    }
}
