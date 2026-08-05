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
    var defaultHourlyRate: Double = 10030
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
    var paydayReminder: Bool = false
    var weekStartsOnSunday: Bool = true
    var timeZoneIdentifier: String = TimeZone.current.identifier

    init() {}

    /// Field-by-field fallback decoding (mirrors Work's) so adding a new setting
    /// field later doesn't break decoding of settings saved by an older app version.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        defaultHourlyRate = (try? c.decode(Double.self, forKey: .defaultHourlyRate)) ?? 10030
        defaultBreakHours = (try? c.decode(Double.self, forKey: .defaultBreakHours)) ?? 1.0
        overtimeMultiplier = (try? c.decode(Double.self, forKey: .overtimeMultiplier)) ?? 1.5
        currency = (try? c.decode(WorkCurrency.self, forKey: .currency)) ?? .krw
        country = (try? c.decode(String.self, forKey: .country)) ?? "Korea"
        enableNotifications = (try? c.decode(Bool.self, forKey: .enableNotifications)) ?? false
        reminderMinutes = (try? c.decode(Int.self, forKey: .reminderMinutes)) ?? 60
        enablePaydayTracking = (try? c.decode(Bool.self, forKey: .enablePaydayTracking)) ?? false
        payCycle = (try? c.decode(PayCycle.self, forKey: .payCycle)) ?? .monthly
        paydayDayOfWeek = (try? c.decode(Int.self, forKey: .paydayDayOfWeek)) ?? 4
        paydayDayOfMonth = (try? c.decode(Int.self, forKey: .paydayDayOfMonth)) ?? 25
        paydayReminder = (try? c.decode(Bool.self, forKey: .paydayReminder)) ?? false
        weekStartsOnSunday = (try? c.decode(Bool.self, forKey: .weekStartsOnSunday)) ?? true
        timeZoneIdentifier = (try? c.decode(String.self, forKey: .timeZoneIdentifier)) ?? TimeZone.current.identifier
    }
}
