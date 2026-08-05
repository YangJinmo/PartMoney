//
//  NotificationScheduling.swift
//  PartMoney
//
//  Domain-layer contract for local notification scheduling. Implemented with
//  UNUserNotificationCenter in Data/Services.
//

import Foundation

protocol NotificationScheduling {
    /// Requests notification permission if not already determined. Safe to call repeatedly.
    func requestAuthorizationIfNeeded()

    /// Schedules a one-time reminder `minutesBefore` a work's start time. Replaces any
    /// existing reminder for the same work. No-ops if the fire time is already in the past.
    func scheduleWorkReminder(for work: Work, minutesBefore: Int)

    /// Cancels a previously scheduled reminder for the given work, if any.
    func cancelWorkReminder(for workID: UUID)

    /// Cancels all pending work-shift reminders (e.g. when notifications are turned off).
    func cancelAllWorkReminders()

    /// Schedules a one-time 8am reminder on the given payday.
    func schedulePaydayReminder(on date: Date)

    /// Cancels all pending payday reminders.
    func cancelPaydayReminders()
}
