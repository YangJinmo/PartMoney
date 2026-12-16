//
//  WorkSettings.swift
//  PartMoney
//
//  Domain entity — app-wide default wage/calendar/notification settings.
//

import Foundation

enum PayCycle: String, Codable, CaseIterable {
    case weekly = "Weekly"
    case fortnightly = "Fortnightly"
    case monthly = "Monthly"

    var localizedKo: String {
        switch self {
        case .weekly: return "주간"
        case .fortnightly: return "격주"
        case .monthly: return "월간"
        }
    }
}

struct WorkSettings: Codable {
    var defaultHourlyRate: Double = MinimumWage.currentKoreaHourly
    var defaultBreakHours: Double = 1.0
    var overtimeMultiplier: Double = 1.5
    var currency: WorkCurrency = .krw
    var country: String = "Korea"
    var enableNotifications: Bool = false
    var reminderMinutes: Int = 60
    var enablePaydayTracking: Bool = false
    var payCycle: PayCycle = .monthly
    var paydayDayOfWeek: Int = 4 // 0=월 … 6=일, default 금(4) — used for weekly/fortnightly
    var paydayDayOfMonth: Int = 25 // used for monthly
    /// A known payday date used to anchor "every other week" parity for .fortnightly —
    /// a day-count from this date, not the calendar's ISO week number (which resets
    /// at each year boundary and would otherwise misfire the pattern near New Year's).
    var paydayAnchorDate: Date = Date()
    var paydayReminder: Bool = false
    var weekStartsOnSunday: Bool = true
    var timeZoneIdentifier: String = TimeZone.current.identifier
    /// Workplace has 5+ employees, so the 50% night (22:00–06:00) premium applies.
    var nightPremiumEnabled: Bool = false

    init() {}

    /// Field-by-field fallback decoding (mirrors Work's): a *missing* key (e.g. a field
    /// added in a later app version) falls back to its default via decodeIfPresent, but
    /// a *present-but-malformed* value still throws — surfacing real corruption instead
    /// of silently resetting to defaults with no sign anything went wrong.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        defaultHourlyRate = try c.decodeIfPresent(Double.self, forKey: .defaultHourlyRate) ?? MinimumWage.currentKoreaHourly
        defaultBreakHours = try c.decodeIfPresent(Double.self, forKey: .defaultBreakHours) ?? 1.0
        overtimeMultiplier = try c.decodeIfPresent(Double.self, forKey: .overtimeMultiplier) ?? 1.5
        currency = try c.decodeIfPresent(WorkCurrency.self, forKey: .currency) ?? .krw
        country = try c.decodeIfPresent(String.self, forKey: .country) ?? "Korea"
        enableNotifications = try c.decodeIfPresent(Bool.self, forKey: .enableNotifications) ?? false
        reminderMinutes = try c.decodeIfPresent(Int.self, forKey: .reminderMinutes) ?? 60
        enablePaydayTracking = try c.decodeIfPresent(Bool.self, forKey: .enablePaydayTracking) ?? false
        payCycle = try c.decodeIfPresent(PayCycle.self, forKey: .payCycle) ?? .monthly
        paydayDayOfWeek = try c.decodeIfPresent(Int.self, forKey: .paydayDayOfWeek) ?? 4
        paydayDayOfMonth = try c.decodeIfPresent(Int.self, forKey: .paydayDayOfMonth) ?? 25
        paydayAnchorDate = try c.decodeIfPresent(Date.self, forKey: .paydayAnchorDate) ?? Date()
        paydayReminder = try c.decodeIfPresent(Bool.self, forKey: .paydayReminder) ?? false
        weekStartsOnSunday = try c.decodeIfPresent(Bool.self, forKey: .weekStartsOnSunday) ?? true
        timeZoneIdentifier = try c.decodeIfPresent(String.self, forKey: .timeZoneIdentifier) ?? TimeZone.current.identifier
        nightPremiumEnabled = try c.decodeIfPresent(Bool.self, forKey: .nightPremiumEnabled) ?? false
    }
}
