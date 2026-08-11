//
//  PaydayCalculatorTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct PaydayCalculatorTests {
    private let cal = Calendar(identifier: .gregorian)

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        cal.date(from: DateComponents(year: year, month: month, day: day))!
    }

    /// Walks forward from `start` to the first date matching `weekday` (Sunday-indexed, 1=Sun...7=Sat).
    private func firstMatchingWeekday(from start: Date, weekday: Int) -> Date {
        var d = start
        while cal.component(.weekday, from: d) != weekday {
            d = cal.date(byAdding: .day, value: 1, to: d)!
        }
        return d
    }

    @Test func monthlyMatchesConfiguredDay() {
        var settings = WorkSettings()
        settings.enablePaydayTracking = true
        settings.payCycle = .monthly
        settings.paydayDayOfMonth = 25

        #expect(PaydayCalculator.isPayday(date(2026, 3, 25), settings: settings, calendar: cal))
        #expect(!PaydayCalculator.isPayday(date(2026, 3, 24), settings: settings, calendar: cal))
    }

    @Test func monthlyClampsToShorterMonths() {
        var settings = WorkSettings()
        settings.enablePaydayTracking = true
        settings.payCycle = .monthly
        settings.paydayDayOfMonth = 31

        // February 2026 has 28 days — day 31 should clamp to the last day of the month.
        #expect(PaydayCalculator.isPayday(date(2026, 2, 28), settings: settings, calendar: cal))
    }

    @Test func disabledTrackingNeverMatchesPayday() {
        var settings = WorkSettings()
        settings.enablePaydayTracking = false
        settings.payCycle = .monthly
        settings.paydayDayOfMonth = 25

        #expect(!PaydayCalculator.isPayday(date(2026, 3, 25), settings: settings, calendar: cal))
    }

    @Test func nextPaydayFindsUpcomingMonthlyDate() {
        var settings = WorkSettings()
        settings.enablePaydayTracking = true
        settings.payCycle = .monthly
        settings.paydayDayOfMonth = 25

        let next = PaydayCalculator.nextPayday(onOrAfter: date(2026, 3, 1), settings: settings, calendar: cal)
        #expect(next.map { cal.isDate($0, inSameDayAs: date(2026, 3, 25)) } == true)
    }

    @Test func nextPaydayReturnsNilWhenTrackingDisabled() {
        var settings = WorkSettings()
        settings.enablePaydayTracking = false

        #expect(PaydayCalculator.nextPayday(onOrAfter: date(2026, 3, 1), settings: settings, calendar: cal) == nil)
    }

    @Test func fortnightlyAlternatesEveryOtherAnchorWeek() {
        var settings = WorkSettings()
        settings.enablePaydayTracking = true
        settings.payCycle = .fortnightly
        settings.paydayDayOfWeek = 4 // Friday (Monday-indexed)
        let anchor = firstMatchingWeekday(from: date(2025, 12, 1), weekday: 6) // Friday (Sunday-indexed)
        settings.paydayAnchorDate = anchor

        #expect(PaydayCalculator.isPayday(anchor, settings: settings, calendar: cal))
        let plus7 = cal.date(byAdding: .day, value: 7, to: anchor)!
        #expect(!PaydayCalculator.isPayday(plus7, settings: settings, calendar: cal))
        let plus14 = cal.date(byAdding: .day, value: 14, to: anchor)!
        #expect(PaydayCalculator.isPayday(plus14, settings: settings, calendar: cal))
    }

    @Test func fortnightlyStaysConsistentAcrossYearBoundary() {
        // Regression: parity used to be derived from Calendar's ISO weekOfYear, which
        // resets to 1 at each year boundary and misfired the every-other-week pattern
        // right around New Year's. Parity is now a continuous day-count from the anchor.
        var settings = WorkSettings()
        settings.enablePaydayTracking = true
        settings.payCycle = .fortnightly
        settings.paydayDayOfWeek = 4
        let anchor = firstMatchingWeekday(from: date(2025, 12, 1), weekday: 6)
        settings.paydayAnchorDate = anchor

        for weeksOffset in 0...8 {
            let candidate = cal.date(byAdding: .day, value: weeksOffset * 7, to: anchor)!
            let expected = weeksOffset % 2 == 0
            #expect(
                PaydayCalculator.isPayday(candidate, settings: settings, calendar: cal) == expected,
                "week offset \(weeksOffset) from anchor should be payday=\(expected)"
            )
        }
    }

    @Test func nextPaydayFindsUpcomingFortnightlyDate() {
        var settings = WorkSettings()
        settings.enablePaydayTracking = true
        settings.payCycle = .fortnightly
        settings.paydayDayOfWeek = 4
        let anchor = firstMatchingWeekday(from: date(2025, 12, 1), weekday: 6)
        settings.paydayAnchorDate = anchor

        let searchStart = cal.date(byAdding: .day, value: 8, to: anchor)! // mid-way into the "off" week
        let next = PaydayCalculator.nextPayday(onOrAfter: searchStart, settings: settings, calendar: cal)
        let expected = cal.date(byAdding: .day, value: 14, to: anchor)!
        #expect(next.map { cal.isDate($0, inSameDayAs: expected) } == true)
    }
}
