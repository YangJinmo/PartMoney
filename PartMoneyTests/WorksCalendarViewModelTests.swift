//
//  WorksCalendarViewModelTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct WorksCalendarViewModelTests {
    private func makeViewModel(weekStartsOnSunday: Bool = true) -> WorksCalendarViewModel {
        let settingsRepo = FakeSettingsRepository()
        settingsRepo.settings.weekStartsOnSunday = weekStartsOnSunday
        let worksUseCase = DefaultWorksUseCase(repository: FakeWorksRepository())
        let settingsUseCase = DefaultSettingsUseCase(repository: settingsRepo)
        return WorksCalendarViewModel(worksUseCase: worksUseCase, settingsUseCase: settingsUseCase,
                                       notificationScheduler: FakeNotificationScheduler())
    }

    private var cal: Calendar { Calendar(identifier: .gregorian) }

    @Test func navigateNextInMonthModeAdvancesOneCalendarMonth() {
        let vm = makeViewModel()
        vm.mode = .month
        let start = cal.date(from: DateComponents(year: 2026, month: 3, day: 15))!
        vm.selectedDate = start

        vm.navigateNext()

        let expected = cal.date(byAdding: .month, value: 1, to: start)!
        #expect(cal.isDate(vm.selectedDate, inSameDayAs: expected))
    }

    @Test func navigatePrevInDayModeGoesBackOneDay() {
        let vm = makeViewModel()
        vm.mode = .day
        let start = cal.date(from: DateComponents(year: 2026, month: 3, day: 15))!
        vm.selectedDate = start

        vm.navigatePrev()

        let expected = cal.date(byAdding: .day, value: -1, to: start)!
        #expect(cal.isDate(vm.selectedDate, inSameDayAs: expected))
    }

    @Test func weekStartRespectsSundayVsMondaySetting() {
        let anyWednesday = cal.date(from: DateComponents(year: 2026, month: 3, day: 18))!

        let sundayFirst = makeViewModel(weekStartsOnSunday: true).weekStart(for: anyWednesday)
        #expect(cal.component(.weekday, from: sundayFirst) == 1) // Sunday

        let mondayFirst = makeViewModel(weekStartsOnSunday: false).weekStart(for: anyWednesday)
        #expect(cal.component(.weekday, from: mondayFirst) == 2) // Monday
    }

    @Test func generateMonthDaysIsAlwaysAMultipleOfSeven() {
        let vm = makeViewModel()
        let days = vm.generateMonthDays(for: cal.date(from: DateComponents(year: 2026, month: 3, day: 1))!)
        #expect(days.count % 7 == 0)
    }
}
