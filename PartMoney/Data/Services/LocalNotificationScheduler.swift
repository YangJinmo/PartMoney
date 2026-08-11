//
//  LocalNotificationScheduler.swift
//  PartMoney
//

import Foundation
import UserNotifications

final class LocalNotificationScheduler: NotificationScheduling {
    private let center = UNUserNotificationCenter.current()
    private static func workIdentifier(_ workID: UUID) -> String { "work-\(workID.uuidString)" }
    /// A single fixed identifier — UNUserNotificationCenter.add(_:) replaces any pending
    /// request with the same identifier atomically, so there's only ever one payday
    /// reminder pending and no cancel-then-add race to get out of order.
    private static let paydayIdentifier = "payday-next"

    func requestAuthorizationIfNeeded() {
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }
            self.center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        }
    }

    func scheduleWorkReminder(for work: Work, minutesBefore: Int) {
        let fireDate = work.startTime.addingTimeInterval(-Double(minutesBefore * 60))
        // If the new lead time can no longer be honored (shift is too soon), leave any
        // existing reminder for this work as-is rather than cancelling it with nothing
        // to replace it — e.g. increasing the default lead time shouldn't silently wipe
        // a reminder that was already correctly scheduled for an imminent shift.
        guard fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = ls("Upcoming Work", "다가오는 근무")
        content.body = work.name.isEmpty
            ? ls("Your shift starts in \(minutesBefore) min", "\(minutesBefore)분 후 근무가 시작됩니다")
            : "\(work.name) · \(ls("starts in \(minutesBefore) min", "\(minutesBefore)분 후 시작"))"
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        // Same identifier as any prior reminder for this work — add() replaces it.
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
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        comps.hour = 8
        comps.minute = 0
        guard let fireDate = Calendar.current.date(from: comps), fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = ls("Payday", "급여일")
        content.body = ls("Today is payday! 💰", "오늘은 급여일입니다! 💰")
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: Self.paydayIdentifier, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelPaydayReminders() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.paydayIdentifier])
    }
}
