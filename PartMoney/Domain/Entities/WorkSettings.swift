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
    var paydayDayOfWeek: Int = 4 // 0=월 … 6=일, default 금(4)
    var paydayReminder: Bool = false
    var weekStartsOnSunday: Bool = true
    var timeZoneIdentifier: String = TimeZone.current.identifier
}
