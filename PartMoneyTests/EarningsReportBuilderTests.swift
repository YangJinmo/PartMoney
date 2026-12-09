//
//  EarningsReportBuilderTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct EarningsReportBuilderTests {
    private let cal = Calendar.current

    private func day(_ d: Int, hour: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }

    private func work(_ name: String, on date: Date, start: Int = 9, end: Int = 18,
                      rate: Double = 10000, currency: WorkCurrency = .krw,
                      otHours: Double = 0) -> Work {
        let s = cal.date(bySettingHour: start, minute: 0, second: 0, of: date)!
        let e = cal.date(bySettingHour: end, minute: 0, second: 0, of: date)!
        return Work(date: date, name: name, startTime: s, endTime: e, breakHours: 1,
                    rate: rate, currency: currency, otHours: otHours, otMultiplier: 1.5, memo: "")
    }

    private var start: Date { day(1) }
    private var end: Date { cal.date(from: DateComponents(year: 2027, month: 1, day: 1))! }

    @Test func workplacesAreTrimmedDedupedSortedAndLimitedToThePeriod() {
        let works = [
            work("카페 ", on: day(3)), work("카페", on: day(4)), work("편의점", on: day(5)),
            work("과거", on: cal.date(from: DateComponents(year: 2026, month: 11, day: 30))!),
        ]
        #expect(EarningsReportBuilder.workplaces(in: works, from: start, to: end) == ["카페", "편의점"])
    }

    @Test func buildKeepsOnlyTheChosenWorkplaceAndSortsRows() {
        let works = [work("카페", on: day(9)), work("편의점", on: day(2)), work("카페", on: day(3))]
        let report = EarningsReportBuilder.build(workplace: "카페", works: works, from: start, to: end)
        #expect(report.workplace == "카페")
        #expect(report.rows.map(\.date) == [day(3), day(9)])
    }

    @Test func workAtTheExactEndOfThePeriodIsExcluded() {
        let works = [work("카페", on: end), work("카페", on: day(31))]
        let report = EarningsReportBuilder.build(workplace: "카페", works: works, from: start, to: end)
        #expect(report.rows.count == 1)
    }

    @Test func totalsMatchTheSumOfEachWork() {
        let a = work("카페", on: day(3), otHours: 1)
        let b = work("카페", on: day(4))
        let report = EarningsReportBuilder.build(workplace: "카페", works: [a, b], from: start, to: end)
        let total = try! #require(report.totals.first)
        #expect(report.totals.count == 1)
        #expect(total.currency == .krw)
        #expect(total.workHours == a.totalWorkHours + b.totalWorkHours)
        #expect(total.otHours == 1)
        #expect(total.pay == a.estimatedEarnings + b.estimatedEarnings)
        #expect(total.rate == 10000)
        #expect(total.otMultiplier == 1.5)
    }

    @Test func differentCurrenciesAreNeverMerged() {
        let krw = work("카페", on: day(3), rate: 10000, currency: .krw)
        let usd = work("카페", on: day(4), rate: 15, currency: .usd)
        let report = EarningsReportBuilder.build(workplace: "카페", works: [krw, usd], from: start, to: end)
        #expect(report.totals.map(\.currency) == [.krw, .usd])
        #expect(report.totals[0].pay == krw.estimatedEarnings)
        #expect(report.totals[1].pay == usd.estimatedEarnings)
    }

    @Test func mixedRatesWithinOneCurrencyLeaveTheRateUnset() {
        let a = work("카페", on: day(3), rate: 10000)
        let b = work("카페", on: day(4), rate: 11000)
        let report = EarningsReportBuilder.build(workplace: "카페", works: [a, b], from: start, to: end)
        #expect(report.totals.first?.rate == nil)
    }

    @Test func emptyPeriodGivesAnEmptyReport() {
        let report = EarningsReportBuilder.build(workplace: "카페", works: [], from: start, to: end)
        #expect(report.rows.isEmpty)
        #expect(report.totals.isEmpty)
    }
}
