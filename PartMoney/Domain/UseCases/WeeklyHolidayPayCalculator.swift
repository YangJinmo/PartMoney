//
//  WeeklyHolidayPayCalculator.swift
//  PartMoney
//
//  Estimates 주휴수당 (weekly paid holiday pay) for Korean won shifts.
//
//  Rules used (Labor Standards Act art. 18(3) and 55, and the 개근 condition of the
//  Enforcement Decree art. 30, as summarised in public explainers):
//  - A week with 15 or more scheduled hours earns holiday pay; fewer earns none.
//  - Holiday hours = scheduled hours ÷ 40 × 8, with scheduled hours capped at 40.
//  - Pay = holiday hours × hourly rate.
//
//  The app only knows the hours the user logged, so it treats a week's logged regular
//  hours (overtime excluded) as the scheduled hours and assumes every scheduled day was
//  attended. The result is an estimate, not payroll advice.
//

import Foundation

nonisolated enum WeeklyHolidayPayCalculator {
    static let minimumWeeklyHours = 15.0
    static let weeklyCapHours = 40.0
    static let holidayHoursAtCap = 8.0

    /// Holiday pay for the shifts of one week. Only KRW shifts count.
    static func pay(forWeek works: [Work]) -> Double {
        let krw = works.filter { $0.currency == .krw }
        let hours = krw.reduce(0) { $0 + $1.regularHours }
        guard hours >= minimumWeeklyHours else { return 0 }
        let weightedRate = krw.reduce(0) { $0 + $1.rate * $1.regularHours } / hours
        let holidayHours = min(hours, weeklyCapHours) / weeklyCapHours * holidayHoursAtCap
        return holidayHours * weightedRate
    }

    /// Holiday pay attributed to [start, end): each week counts in the period that
    /// contains its last day, using all of that week's shifts even if some fall outside.
    static func total(works: [Work], from start: Date, to end: Date, calendar: Calendar) -> Double {
        var weeks: [Date: [Work]] = [:]
        for work in works {
            guard let interval = calendar.dateInterval(of: .weekOfYear, for: work.date) else { continue }
            weeks[interval.start, default: []].append(work)
        }
        var sum = 0.0
        for (weekStart, weekWorks) in weeks {
            guard let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart) else { continue }
            if weekEnd >= start && weekEnd < end { sum += pay(forWeek: weekWorks) }
        }
        return sum
    }
}
