//
//  LocalNotificationScheduler.swift
//  PartMoney
//

import Foundation
import UserNotifications

final class LocalNotificationScheduler: NotificationScheduling {
    private let center = UNUserNotificationCenter.current()
    private static func workIdentifier(_ workID: UUID) -> String { "work-\(workID.uuidString)" }
    private static let paydayIdentifierPrefix = "payday-"

    func requestAuthorizationIfNeeded() {
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }
            self.center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        }
    }

    func scheduleWorkReminder(for work: Work, minutesBefore: Int) {
        cancelWorkReminder(for: work.id)
        let fireDate = work.startTime.addingTimeInterval(-Double(minutesBefore * 60))
        guard fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = ls("Upcoming Work", "다가오는 근무")
        content.body = work.name.isEmpty
            ? ls("Your shift starts in \(minutesBefore) min", "\(minutesBefore)분 후 근무가 시작됩니다")
            : "\(work.name) · \(ls("starts in \(minutesBefore) min", "\(minutesBefore)분 후 시작"))"
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: Self.workIdentifier(work.id), content: content, trigger: trigger)
        center.add(request)
    }

    func cancelWorkReminder(for workID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.workIdentifier(workID)])
    }

    func cancelAllWorkReminders() {
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix("work-") }
            self.center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    func schedulePaydayReminder(on date: Date) {
        cancelPaydayReminders()

        let content = UNMutableNotificationContent()
        content.title = ls("Payday", "급여일")
        content.body = ls("Today is payday! 💰", "오늘은 급여일입니다! 💰")
        content.sound = .default

        var comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        comps.hour = 8
        comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let identifier = "\(Self.paydayIdentifierPrefix)\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)"
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelPaydayReminders() {
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix(Self.paydayIdentifierPrefix) }
            self.center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }
}
