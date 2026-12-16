//
//  NightPremiumCalculatorTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct NightPremiumCalculatorTests {
    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return c
    }

    private func time(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func shift(from start: Date, to end: Date, breakHours: Double = 0, rate: Double = 10_000, currency: WorkCurrency = .krw) -> Work {
        Work(date: start, name: "Bar", startTime: start, endTime: end, breakHours: breakHours,
             rate: rate, currency: currency, otHours: 0, otMultiplier: 1.5, memo: "")
    }

    @Test func daytimeShiftHasNoNightHours() {
        let work = shift(from: time(7, 9), to: time(7, 18), breakHours: 1)
        #expect(NightPremiumCalculator.nightHours(of: work, calendar: cal) == 0)
    }

    @Test func eveningShiftCountsOnlyTheHoursAfterTenPM() {
        let work = shift(from: time(7, 18), to: time(7, 23))
        #expect(NightPremiumCalculator.nightHours(of: work, calendar: cal) == 1)
    }

    @Test func overnightShiftCountsTheWholeNightWindow() {
        let work = shift(from: time(7, 22), to: time(8, 6))
        #expect(NightPremiumCalculator.nightHours(of: work, calendar: cal) == 8)
    }

    @Test func nightHoursNeverExceedPaidHours() {
        // 20:00–02:00 overlaps the window for 4h, but the 2h break leaves only 4h paid.
        let work = shift(from: time(7, 20), to: time(8, 2), breakHours: 2)
        #expect(NightPremiumCalculator.nightHours(of: work, calendar: cal) == 4)
    }

    @Test func earlyMorningShiftCountsHoursBeforeSixAM() {
        let work = shift(from: time(8, 4), to: time(8, 9))
        #expect(NightPremiumCalculator.nightHours(of: work, calendar: cal) == 2)
    }

    @Test func premiumIsHalfOfTheHourlyRateForEachNightHour() {
        let work = shift(from: time(7, 22), to: time(8, 2), rate: 10_000) // 4 night hours
        #expect(NightPremiumCalculator.premium(of: work, calendar: cal) == 20_000)
    }

    @Test func nonKoreanWonShiftsGetNoPremium() {
        let work = shift(from: time(7, 22), to: time(8, 2), rate: 15, currency: .usd)
        #expect(NightPremiumCalculator.premium(of: work, calendar: cal) == 0)
    }

    @Test func totalSumsThePremiumOfEveryShift() {
        let works = [shift(from: time(7, 22), to: time(8, 2)), shift(from: time(9, 23), to: time(10, 1))]
        #expect(NightPremiumCalculator.total(of: works, calendar: cal) == 20_000 + 10_000)
    }

    @Test func settingsDefaultToNoNightPremium() {
        #expect(WorkSettings().nightPremiumEnabled == false)
    }
}
