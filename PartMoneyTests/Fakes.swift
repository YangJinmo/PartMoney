//
//  Fakes.swift
//  PartMoneyTests
//
//  In-memory fakes for the Domain repository/service protocols, so UseCases and
//  ViewModels can be tested without touching real UserDefaults or UNUserNotificationCenter.
//

import Foundation
@testable import PartMoney

final class FakeWorksRepository: WorksRepository {
    var works: [Work] = []
    func fetchWorks() -> [Work] { works }
    func save(_ works: [Work]) { self.works = works }
}

final class FakeWorkPresetsRepository: WorkPresetsRepository {
    var presets: [WorkPreset] = []
    func fetchPresets() -> [WorkPreset] { presets }
    func save(_ presets: [WorkPreset]) { self.presets = presets }
}

final class FakeEntitlementRepository: EntitlementRepository {
    var unlimitedPresetsUnlocked = false
    func hasUnlimitedPresets() -> Bool { unlimitedPresetsUnlocked }
    func unlockUnlimitedPresets() { unlimitedPresetsUnlocked = true }
}

final class FakeSettingsRepository: SettingsRepository {
    var settings = WorkSettings()
    private(set) var resetCalled = false

    func fetchSettings() -> WorkSettings { settings }
    func save(_ settings: WorkSettings) { self.settings = settings }
    func resetAll() {
        resetCalled = true
        settings = WorkSettings()
    }
}

struct FakeNetworkError: Error {}

final class FakeVersionCheckRepository: VersionCheckRepository {
    var result: Result<AppVersionInfo, Error> = .success(
        AppVersionInfo(latestVersion: "1.0", minimumSupportedVersion: "1.0", message: "", storeUrl: "")
    )

    func fetchVersionInfo() async throws -> AppVersionInfo {
        try result.get()
    }
}

final class FakeNotificationScheduler: NotificationScheduling {
    private(set) var authorizationRequested = false
    private(set) var scheduledWorkReminders: [UUID: Int] = [:]
    private(set) var cancelledWorkReminderIDs: Set<UUID> = []
    private(set) var allWorkRemindersCancelled = false
    private(set) var scheduledPaydayDate: Date?
    private(set) var paydayRemindersCancelled = false

    func requestAuthorizationIfNeeded() { authorizationRequested = true }
    func scheduleWorkReminder(for work: Work, minutesBefore: Int) { scheduledWorkReminders[work.id] = minutesBefore }
    func cancelWorkReminder(for workID: UUID) { cancelledWorkReminderIDs.insert(workID) }
    func cancelAllWorkReminders() { allWorkRemindersCancelled = true }
    func schedulePaydayReminder(on date: Date) { scheduledPaydayDate = date }
    func cancelPaydayReminders() { paydayRemindersCancelled = true }
}
