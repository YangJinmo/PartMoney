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
}
