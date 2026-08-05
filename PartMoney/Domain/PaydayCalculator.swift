//
//  PaydayCalculator.swift
//  PartMoney
//
//  Pure date logic for "is this day a payday" / "when's the next payday",
//  driven entirely by WorkSettings — no persistence or UI dependencies.
//

import Foundation

enum PaydayCalculator {
    /// `paydayDayOfWeek` is Monday-indexed (0=Mon…6=Sun), matching the Settings UI's
    /// weekday chips. `Calendar.component(.weekday:)` is Sunday-indexed (1=Sun…7=Sat).
    private static func calendarWeekday(fromMondayIndexed idx: Int) -> Int {
        ((idx + 1) % 7) + 1
    }

    static func isPayday(_ date: Date, settings: WorkSettings, calendar: Calendar = .current) -> Bool {
        guard settings.enablePaydayTracking else { return false }
        switch settings.payCycle {
        case .monthly:
            let lastDayOfMonth = calendar.range(of: .day, in: .month, for: date)?.count ?? 28
            let target = min(settings.paydayDayOfMonth, lastDayOfMonth)
            return calendar.component(.day, from: date) == target

        case .weekly:
            return calendar.component(.weekday, from: date) == calendarWeekday(fromMondayIndexed: settings.paydayDayOfWeek)

        case .fortnightly:
            guard calendar.component(.weekday, from: date) == calendarWeekday(fromMondayIndexed: settings.paydayDayOfWeek)
            else { return false }
            // No stored anchor date for "which week is on" — use ISO week-of-year parity
            // as a deterministic, reasonable every-other-week pattern.
            return calendar.component(.weekOfYear, from: date) % 2 == 0
        }
    }

    /// Scans forward (inclusive of `date`) for the next payday, bounded to ~13 months.
    static func nextPayday(onOrAfter date: Date, settings: WorkSettings, calendar: Calendar = .current) -> Date? {
        guard settings.enablePaydayTracking else { return nil }
        var current = calendar.startOfDay(for: date)
        for _ in 0 ..< 400 {
            if isPayday(current, settings: settings, calendar: calendar) { return current }
            guard let next = calendar.date(byAdding: .day, value: 1, to: current) else { return nil }
            current = next
        }
        return nil
    }
}
