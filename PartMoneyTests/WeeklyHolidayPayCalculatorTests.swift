//
//  WeeklyHolidayPayCalculatorTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct WeeklyHolidayPayCalculatorTests {
    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2 // Monday
        c.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return c
    }

    private func day(_ d: Int) -> Date {
        // December 2026: the 7th is a Monday.
        cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: 9))!
    }

    /// A shift of `hours` worked hours (no break) starting at 09:00 on December `d`, 2026.
    private func shift(_ d: Int, hours: Double, rate: Double = 10_320, ot: Double = 0, currency: WorkCurrency = .krw) -> Work {
        let start = day(d)
        return Work(date: start, name: "Cafe", startTime: start, endTime: start.addingTimeInterval(hours * 3600),
                    breakHours: 0, rate: rate, currency: currency, otHours: ot, otMultiplier: 1.5, memo: "")
    }

    @Test func fifteenHoursAWeekEarnsThreeHoursOfHolidayPay() {
        let works = [shift(7, hours: 5), shift(8, hours: 5), shift(9, hours: 5)]
        #expect(WeeklyHolidayPayCalculator.pay(forWeek: works) == 30_960)
    }

    @Test func fortyHoursAWeekEarnsEightHoursOfHolidayPay() {
        let works = (7...11).map { shift($0, hours: 8) }
        #expect(WeeklyHolidayPayCalculator.pay(forWeek: works) == 82_560)
    }

    @Test func underFifteenHoursEarnsNothing() {
        let works = [shift(7, hours: 7), shift(8, hours: 7)]
        #expect(WeeklyHolidayPayCalculator.pay(forWeek: works) == 0)
    }

    @Test func overFortyHoursIsCappedAtEightHoursOfHolidayPay() {
        let works = (7...12).map { shift($0, hours: 9) }
        #expect(WeeklyHolidayPayCalculator.pay(forWeek: works) == 82_560)
    }

    @Test func overtimeHoursDoNotCountTowardTheWeeklyScheduledHours() {
        // 12 regular + 6 overtime: scheduled hours are 12, below the 15-hour threshold.
        let works = [shift(7, hours: 9, ot: 3), shift(8, hours: 9, ot: 3)]
        #expect(WeeklyHolidayPayCalculator.pay(forWeek: works) == 0)
    }

    @Test func nonKoreanWonShiftsAreIgnored() {
        let works = [shift(7, hours: 20, rate: 15, currency: .usd)]
        #expect(WeeklyHolidayPayCalculator.pay(forWeek: works) == 0)
    }

    @Test func usesTheHoursWeightedAverageRate() {
        // 10h at 10,000 + 10h at 12,000 = 20h, average 11,000; holiday hours = 4.
        let works = [shift(7, hours: 10, rate: 10_000), shift(8, hours: 10, rate: 12_000)]
        #expect(WeeklyHolidayPayCalculator.pay(forWeek: works) == 44_000)
    }

    @Test func aWeekCountsInThePeriodContainingItsLastDay() {
        // Week Mon Nov 30 – Sun Dec 6: all shifts in November/December boundary.
        let nov30 = cal.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 9))!
        let dec1 = cal.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 9))!
        func w(_ d: Date) -> Work {
            Work(date: d, name: "Cafe", startTime: d, endTime: d.addingTimeInterval(8 * 3600),
                 breakHours: 0, rate: 10_320, currency: .krw, otHours: 0, otMultiplier: 1.5, memo: "")
        }
        let works = [w(nov30), w(dec1)] // 16h in that one week
        let nov = (cal.date(from: DateComponents(year: 2026, month: 11, day: 1))!,
                   cal.date(from: DateComponents(year: 2026, month: 12, day: 1))!)
        let dec = (cal.date(from: DateComponents(year: 2026, month: 12, day: 1))!,
                   cal.date(from: DateComponents(year: 2027, month: 1, day: 1))!)
        // 16h ÷ 40 × 8 = 3.2 holiday hours × 10,320. Kept as a typed constant: a literal
        // arithmetic chain inside #expect makes the type checker time out.
        let expectedDecember: Double = 33_024
        #expect(WeeklyHolidayPayCalculator.total(works: works, from: nov.0, to: nov.1, calendar: cal) == 0)
        #expect(WeeklyHolidayPayCalculator.total(works: works, from: dec.0, to: dec.1, calendar: cal) == expectedDecember)
    }
}
