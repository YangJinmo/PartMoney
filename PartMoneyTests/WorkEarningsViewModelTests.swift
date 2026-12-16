//
//  WorkEarningsViewModelTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct WorkEarningsViewModelTests {
    private var cal: Calendar { Calendar.current }

    private func makeWork(date: Date, rate: Double = 10000, otHours: Double = 0) -> Work {
        let start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: date)!
        let end = cal.date(bySettingHour: 18, minute: 0, second: 0, of: date)!
        return Work(date: start, name: "Shift", startTime: start, endTime: end,
                    breakHours: 1, rate: rate, currency: .krw,
                    otHours: otHours, otMultiplier: 1.5, memo: "")
    }

    private func makeViewModel(works: [Work] = []) -> WorkEarningsViewModel {
        let repo = FakeWorksRepository()
        repo.works = works
        return WorkEarningsViewModel(worksUseCase: DefaultWorksUseCase(repository: repo))
    }

    @Test func initRefreshesWorksFromUseCase() {
        let vm = makeViewModel(works: [makeWork(date: Date())])
        #expect(vm.works.count == 1)
    }

    @Test func periodShiftsExcludesWorkOutsideCurrentMonth() {
        let inMonth = makeWork(date: Date())
        let twoMonthsAgo = makeWork(date: cal.date(byAdding: .month, value: -2, to: Date())!)
        let vm = makeViewModel(works: [inMonth, twoMonthsAgo])
        vm.period = .monthly
        vm.anchorDate = Date()

        #expect(vm.periodShifts.map(\.id) == [inMonth.id])
    }

    @Test func totalsSumHoursAndPayAcrossPeriodShifts() {
        let a = makeWork(date: Date(), rate: 10000, otHours: 1)
        let b = makeWork(date: Date(), rate: 8000, otHours: 0)
        let vm = makeViewModel(works: [a, b])
        vm.period = .monthly
        vm.anchorDate = Date()

        let expectedHours = a.totalWorkHours + b.totalWorkHours
        let expectedPay = a.estimatedEarnings + b.estimatedEarnings
        #expect(vm.totalHours == expectedHours)
        #expect(vm.totalPay == expectedPay)
    }

    @Test func stepAnchorMonthlyAdvancesOneCalendarMonth() {
        let vm = makeViewModel()
        vm.period = .monthly
        let start = cal.date(from: DateComponents(year: 2026, month: 3, day: 15))!
        vm.anchorDate = start

        vm.stepAnchor(by: 1)

        let expected = cal.date(byAdding: .month, value: 1, to: start)!
        #expect(cal.isDate(vm.anchorDate, inSameDayAs: expected))
    }

    @Test func totalPayTextReturnsDashWhenNoShiftsInPeriod() {
        let vm = makeViewModel()
        #expect(vm.totalPayText == "-")
    }

    @Test func dailyGroupsGroupsWorksBySameCalendarDay() {
        let today = Date()
        let sameDayA = makeWork(date: today)
        let sameDayB = makeWork(date: today)
        let vm = makeViewModel(works: [sameDayA, sameDayB])
        vm.period = .monthly
        vm.anchorDate = today

        let groups = vm.dailyGroups
        #expect(groups.count == 1)
        #expect(groups.first?.works.count == 2)
    }

    @Test func hasRecordsInPeriodReflectsTheVisibleRange() {
        let empty = makeViewModel()
        #expect(empty.hasRecordsInPeriod == false)

        let vm = makeViewModel(works: [makeWork(date: Date())])
        #expect(vm.hasRecordsInPeriod)
        vm.stepAnchor(by: -2)
        #expect(vm.hasRecordsInPeriod == false)
    }
}

@MainActor
struct WorkEarningsHolidayPayTests {
    private var cal: Calendar { Calendar.current }

    /// Five 8-hour shifts (no break) in the week containing `anchor`: 40 regular hours.
    private func fullWeek(containing anchor: Date, rate: Double = 10_000) -> [Work] {
        let weekStart = cal.dateInterval(of: .weekOfYear, for: anchor)!.start
        return (0..<5).map { offset in
            let day = cal.date(byAdding: .day, value: offset, to: weekStart)!
            let start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: day)!
            return Work(date: start, name: "Shift", startTime: start, endTime: start.addingTimeInterval(8 * 3600),
                        breakHours: 0, rate: rate, currency: .krw, otHours: 0, otMultiplier: 1.5, memo: "")
        }
    }

    private func makeViewModel(works: [Work]) -> WorkEarningsViewModel {
        let repo = FakeWorksRepository()
        repo.works = works
        return WorkEarningsViewModel(worksUseCase: DefaultWorksUseCase(repository: repo))
    }

    @Test func weeklyPeriodShowsHolidayPayForTheWeek() {
        let vm = makeViewModel(works: fullWeek(containing: Date()))
        vm.period = .weekly
        #expect(vm.weeklyHolidayPay == 80_000) // 8 holiday hours × 10,000
    }

    @Test func dailyPeriodHasNoHolidayPay() {
        let vm = makeViewModel(works: fullWeek(containing: Date()))
        vm.period = .daily
        #expect(vm.weeklyHolidayPay == 0)
        #expect(vm.showsWeeklyHolidayPay == false)
    }
}

@MainActor
struct WorkEarningsNightPremiumTests {
    private func nightShift(on day: Date) -> Work {
        let cal = Calendar.current
        let start = cal.date(bySettingHour: 22, minute: 0, second: 0, of: day)!
        return Work(date: start, name: "Bar", startTime: start, endTime: start.addingTimeInterval(4 * 3600),
                    breakHours: 0, rate: 10_000, currency: .krw, otHours: 0, otMultiplier: 1.5, memo: "")
    }

    private func makeViewModel(nightPremiumEnabled: Bool) -> WorkEarningsViewModel {
        let worksRepo = FakeWorksRepository()
        worksRepo.works = [nightShift(on: Date())]
        let settingsRepo = FakeSettingsRepository()
        settingsRepo.settings.nightPremiumEnabled = nightPremiumEnabled
        return WorkEarningsViewModel(worksUseCase: DefaultWorksUseCase(repository: worksRepo),
                                     settingsUseCase: DefaultSettingsUseCase(repository: settingsRepo))
    }

    @Test func nightPremiumIsZeroWhenTheSettingIsOff() {
        let vm = makeViewModel(nightPremiumEnabled: false)
        vm.period = .daily
        #expect(vm.nightPremium == 0)
    }

    @Test func nightPremiumIsSummedWhenTheSettingIsOn() {
        let vm = makeViewModel(nightPremiumEnabled: true)
        vm.period = .daily
        #expect(vm.nightPremium == 20_000) // 4 night hours × 10,000 × 0.5
    }

    @Test func viewModelWithoutSettingsHasNoNightPremium() {
        let repo = FakeWorksRepository()
        repo.works = [nightShift(on: Date())]
        let vm = WorkEarningsViewModel(worksUseCase: DefaultWorksUseCase(repository: repo))
        vm.period = .daily
        #expect(vm.nightPremium == 0)
    }
}
