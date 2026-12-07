//
//  WorkSettingsViewModel.swift
//  PartMoney
//

import Combine
import Foundation
import SwiftUI

@MainActor
final class WorkSettingsViewModel: ObservableObject {
    @Published var settings: WorkSettings
    @Published var rateInput: String = ""
    @Published var breakH: Int = 0
    @Published var breakM: Int = 0
    @Published var otMultiplierInput: String = ""
    @Published var savedToast = false

    private let settingsUseCase: SettingsUseCase
    private let worksUseCase: WorksUseCase
    private let presetsUseCase: WorkPresetsUseCase
    private let notificationScheduler: NotificationScheduling

    init(settingsUseCase: SettingsUseCase, worksUseCase: WorksUseCase, presetsUseCase: WorkPresetsUseCase,
         notificationScheduler: NotificationScheduling) {
        self.settingsUseCase = settingsUseCase
        self.worksUseCase = worksUseCase
        self.presetsUseCase = presetsUseCase
        self.notificationScheduler = notificationScheduler
        settings = settingsUseCase.fetchSettings()
        loadInputs()
    }

    func loadInputs() {
        rateInput = formatDecimalInput(settings.defaultHourlyRate)
        let bk = splitHoursMinutes(settings.defaultBreakHours); breakH = bk.h; breakM = bk.m
        otMultiplierInput = String(format: "%g", settings.overtimeMultiplier)
    }

    /// Persists the in-memory settings immediately — used by controls that should
    /// take effect right away (week start, timezone), matching the legacy behavior.
    func persist() {
        settingsUseCase.save(settings)
    }

    func setWeekStartsOnSunday(_ value: Bool) {
        settings.weekStartsOnSunday = value
        persist()
    }

    func setEnableNotifications(_ value: Bool) {
        settings.enableNotifications = value
        if value {
            notificationScheduler.requestAuthorizationIfNeeded()
        } else {
            notificationScheduler.cancelAllWorkReminders()
        }
        persist()
        rescheduleWorkReminders()
    }

    func saveSettings() {
        settings.defaultHourlyRate = parseDecimalInput(rateInput)
        settings.defaultBreakHours = Double(breakH) + Double(breakM) / 60
        settings.overtimeMultiplier = Double(otMultiplierInput) ?? 1.5
        persist()
        rescheduleWorkReminders()
        reschedulePaydayReminder()
        withAnimation { savedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            withAnimation { self?.savedToast = false }
        }
    }

    /// Number of stored entries for `item`, or nil where a count has no meaning.
    func count(of item: DataResetItem) -> Int? {
        switch item {
        case .works: return worksUseCase.fetchWorks().count
        case .presets: return presetsUseCase.fetchPresets().count
        case .settings: return nil
        }
    }

    func reset(_ items: Set<DataResetItem>) {
        if items.contains(.works) {
            worksUseCase.deleteAll()
            notificationScheduler.cancelAllWorkReminders()
        }
        if items.contains(.presets) {
            presetsUseCase.deleteAll()
        }
        if items.contains(.settings) {
            settingsUseCase.reset()
            settings = WorkSettings()
            loadInputs()
            // Default settings have notifications off, so nothing may stay scheduled.
            notificationScheduler.cancelAllWorkReminders()
            notificationScheduler.cancelPaydayReminders()
        }
    }

    /// Re-derives every future work's reminder from the current notification settings —
    /// so toggling notifications on/off or changing the lead time takes effect immediately
    /// for shifts that were already logged, not just newly-saved ones.
    private func rescheduleWorkReminders() {
        guard settings.enableNotifications else {
            notificationScheduler.cancelAllWorkReminders()
            return
        }
        let now = Date()
        for work in worksUseCase.fetchWorks() where work.startTime > now {
            notificationScheduler.scheduleWorkReminder(for: work, minutesBefore: settings.reminderMinutes)
        }
    }

    private func reschedulePaydayReminder() {
        guard settings.enablePaydayTracking, settings.paydayReminder,
              var next = PaydayCalculator.nextPayday(onOrAfter: Date(), settings: settings)
        else {
            notificationScheduler.cancelPaydayReminders()
            return
        }
        // nextPayday() only compares whole days, so it can return "today" even after
        // this morning's 8am reminder time has already passed — roll forward to the
        // following occurrence so we don't hand the scheduler an already-elapsed trigger.
        let cal = Calendar.current
        if cal.isDateInToday(next),
           let eightAM = cal.date(bySettingHour: 8, minute: 0, second: 0, of: next), eightAM <= Date() {
            let tomorrow = cal.date(byAdding: .day, value: 1, to: next) ?? next
            next = PaydayCalculator.nextPayday(onOrAfter: tomorrow, settings: settings) ?? next
        }
        notificationScheduler.schedulePaydayReminder(on: next)
    }
}
