//
//  PayTextTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct PayTextTests {
    private let cal = Calendar.current

    private func work(_ currency: WorkCurrency, rate: Double, date: Date = Date()) -> Work {
        let start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: date)!
        let end = cal.date(bySettingHour: 17, minute: 0, second: 0, of: date)!
        return Work(date: start, name: "Shift", startTime: start, endTime: end, breakHours: 0,
                    rate: rate, currency: currency, otHours: 0, otMultiplier: 1.5, memo: "")
    }

    @Test func singleCurrencyIsFormattedAsBefore() {
        let works = [work(.krw, rate: 10000), work(.krw, rate: 10000)]
        #expect(PayText.make(works) { $0.estimatedEarnings } == WorkCurrency.krw.formatted(160000))
    }

    @Test func mixedCurrenciesAreNeverMerged() {
        let works = [work(.krw, rate: 10000), work(.usd, rate: 20), work(.krw, rate: 10000)]
        let text = PayText.make(works) { $0.estimatedEarnings }
        #expect(text == WorkCurrency.krw.formatted(160000) + " + " + WorkCurrency.usd.formatted(160))
    }

    @Test func emptyListIsADash() {
        #expect(PayText.make([]) { $0.estimatedEarnings } == "-")
    }

    @Test func homeLabelListsEachCurrency() {
        let repo = FakeWorksRepository()
        let vm = WorkHomeViewModel(worksUseCase: DefaultWorksUseCase(repository: repo))
        let list = [work(.usd, rate: 20), work(.krw, rate: 10000)]
        #expect(vm.payLabel(list) == WorkCurrency.usd.formatted(160) + " + " + WorkCurrency.krw.formatted(80000))
    }

    @Test func earningsTotalsListEachCurrency() {
        let repo = FakeWorksRepository()
        let today = Date()
        repo.works = [work(.usd, rate: 20, date: today), work(.krw, rate: 10000, date: today)]
        let vm = WorkEarningsViewModel(worksUseCase: DefaultWorksUseCase(repository: repo))
        vm.period = .monthly
        vm.anchorDate = today
        #expect(vm.totalPayText == WorkCurrency.usd.formatted(160) + " + " + WorkCurrency.krw.formatted(80000))
        #expect(vm.regularPayText == vm.totalPayText)
    }
}
