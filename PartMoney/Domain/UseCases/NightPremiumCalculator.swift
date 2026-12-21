//
//  NightPremiumCalculator.swift
//  PartMoney
//
//  Estimates the 야간근로 premium: work between 22:00 and 06:00 earns an extra 50% of
//  the hourly rate (Labor Standards Act art. 56). The law applies to workplaces with 5
//  or more employees, so the earnings screen only uses this when the user turns that
//  on in Settings.
//
//  The premium is the extra half only; the base hourly pay is already in the shift's
//  estimated earnings. Break time is not placed on the clock, so night hours are capped
//  at the shift's paid hours. Stacking with overtime or holiday premiums is not modeled.
//

import Foundation

nonisolated enum NightPremiumCalculator {
    static let nightStartHour = 22
    static let nightEndHour = 6
    static let premiumRate = 0.5

    static func nightHours(of work: Work, calendar: Calendar = .current) -> Double {
        guard work.endTime > work.startTime else { return 0 }
        let firstDay = calendar.startOfDay(for: work.startTime)
        var overlap: TimeInterval = 0
        // A window starts on the evening before the shift's first day at the earliest
        // (a 01:00 shift is inside the window that began at 22:00 the previous day).
        for offset in -1...1 + dayCount(of: work, calendar: calendar) {
            guard let day = calendar.date(byAdding: .day, value: offset, to: firstDay),
                  let from = calendar.date(bySettingHour: nightStartHour, minute: 0, second: 0, of: day),
                  let nextDay = calendar.date(byAdding: .day, value: 1, to: day),
                  let to = calendar.date(bySettingHour: nightEndHour, minute: 0, second: 0, of: nextDay)
            else { continue }
            let lo = max(work.startTime, from)
            let hi = min(work.endTime, to)
            if hi > lo { overlap += hi.timeIntervalSince(lo) }
        }
        return min(overlap / 3600, work.totalWorkHours)
    }

    static func premium(of work: Work, calendar: Calendar = .current) -> Double {
        guard work.currency == .krw else { return 0 }
        return nightHours(of: work, calendar: calendar) * work.rate * premiumRate
    }

    static func total(of works: [Work], calendar: Calendar = .current) -> Double {
        works.reduce(0) { $0 + premium(of: $1, calendar: calendar) }
    }

    private static func dayCount(of work: Work, calendar: Calendar) -> Int {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: work.startTime),
                                           to: calendar.startOfDay(for: work.endTime)).day ?? 0
        return max(0, days)
    }
}
