//
//  WorkHomeViewModelTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct WorkHomeViewModelTests {
    private let cal = Calendar.current

    private func work(on date: Date) -> Work {
        Work(date: date, name: "Shift", startTime: date, endTime: date.addingTimeInterval(8 * 3600),
             breakHours: 0, rate: 10000, currency: .krw, otHours: 0, otMultiplier: 1.5, memo: "")
    }

    private func makeViewModel(_ works: [Work]) -> WorkHomeViewModel {
        let repo = FakeWorksRepository()
        repo.works = works
        return WorkHomeViewModel(worksUseCase: DefaultWorksUseCase(repository: repo))
    }

    @Test func thisMonthWorksCoverOnlyTheCurrentMonth() {
        let now = Date()
        let startOfMonth = cal.dateInterval(of: .month, for: now)!.start
        let lastMonthEnd = cal.date(byAdding: .second, value: -1, to: startOfMonth)!
        let nextMonthStart = cal.dateInterval(of: .month, for: now)!.end
        let inMonth = work(on: startOfMonth)
        let vm = makeViewModel([inMonth, work(on: lastMonthEnd), work(on: nextMonthStart)])
        #expect(vm.thisMonthWorks.map(\.id) == [inMonth.id])
    }
}
