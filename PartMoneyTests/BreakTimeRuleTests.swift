//
//  BreakTimeRuleTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct BreakTimeRuleTests {
    private let cal = Calendar.current
    private func time(_ h: Int, _ m: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: 10, hour: h, minute: m))!
    }

    @Test func nineHoursOrMoreGetsAOneHourBreak() {
        #expect(BreakTimeRule.hours(from: time(9), to: time(18)) == 1)
        #expect(BreakTimeRule.hours(from: time(9), to: time(21)) == 1)
    }

    @Test func lessThanNineHoursGetsNoBreak() {
        #expect(BreakTimeRule.hours(from: time(9), to: time(17, 59)) == 0)
        #expect(BreakTimeRule.hours(from: time(9), to: time(10)) == 0)
    }

    @Test func trackerOnlyReportsWhenTheTimesActuallyChange() {
        var tracker = AutoBreakTracker(start: time(9), end: time(18))
        #expect(tracker.breakHoursIfChanged(start: time(9), end: time(18)) == nil)
        #expect(tracker.breakHoursIfChanged(start: time(9), end: time(17)) == 0)
        #expect(tracker.breakHoursIfChanged(start: time(9), end: time(17)) == nil)
        #expect(tracker.breakHoursIfChanged(start: time(9), end: time(18)) == 1)
    }

    @Test func resettingTheBaselineSuppressesTheNextReport() {
        var tracker = AutoBreakTracker(start: time(9), end: time(18))
        tracker.reset(start: time(10), end: time(22))
        #expect(tracker.breakHoursIfChanged(start: time(10), end: time(22)) == nil)
    }
}
