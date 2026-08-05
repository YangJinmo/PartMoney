//
//  PartMoneyTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct WorkComputedPropertiesTests {
    private func makeWork(breakHours: Double = 1, rate: Double = 10000,
                           otHours: Double = 0, otMultiplier: Double = 1.5) -> Work {
        let cal = Calendar.current
        let start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: Date())!
        let end = cal.date(bySettingHour: 18, minute: 0, second: 0, of: Date())!
        return Work(date: start, name: "Test", startTime: start, endTime: end,
                    breakHours: breakHours, rate: rate, currency: .krw,
                    otHours: otHours, otMultiplier: otMultiplier, memo: "")
    }

    @Test func totalWorkHoursSubtractsBreak() {
        // 9am–6pm shift (9h) minus a 1h break.
        #expect(makeWork(breakHours: 1).totalWorkHours == 8)
    }

    @Test func regularHoursExcludesOvertime() {
        #expect(makeWork(breakHours: 1, otHours: 2).regularHours == 6)
    }

    @Test func estimatedEarningsCombinesRegularAndOvertimePay() {
        let work = makeWork(breakHours: 1, rate: 10000, otHours: 2, otMultiplier: 1.5)
        // regular 6h * 10000 + OT 2h * 10000 * 1.5 = 60000 + 30000
        #expect(work.estimatedEarnings == 90000)
    }

    @Test func formattedRateAppendsPerHourSuffixExceptForKRW() {
        var work = makeWork(rate: 25)
        work.currency = .usd
        #expect(work.formattedRate().hasSuffix("/hr"))

        work.currency = .krw
        #expect(!work.formattedRate().hasSuffix("/hr"))
    }
}
