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
    var price: String? = "$2.99"
    var purchaseResult: Result<PurchaseOutcome, Error> = .success(.purchased)
    var restoreResult: Result<Bool, Error> = .success(false)
    private(set) var observingStarted = false

    func hasUnlimitedPresets() -> Bool { unlimitedPresetsUnlocked }
    func unlimitedPresetsPrice() async -> String? { price }
    func purchaseUnlimitedPresets() async throws -> PurchaseOutcome {
        let outcome = try purchaseResult.get()
        if outcome == .purchased { unlimitedPresetsUnlocked = true }
        return outcome
    }
    func restorePurchases() async throws -> Bool {
        let restored = try restoreResult.get()
        if restored { unlimitedPresetsUnlocked = true }
        return restored
    }
    func startObservingTransactions() { observingStarted = true }
}

final class FakeSettingsRepository: SettingsRepository {
    var settings = WorkSettings()
    private(set) var resetCalled = false

    func fetchSettings() -> WorkSettings { settings }
    func save(_ settings: WorkSettings) { self.settings = settings }
    func reset() {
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

final class FakeAppIconService: AppIconService {
    let isSupported: Bool
    private let shouldFail: Bool
    private(set) var currentIconName: String?
    private(set) var setCalls: [String?] = []

    init(currentIconName: String? = nil, isSupported: Bool = true, shouldFail: Bool = false) {
        self.currentIconName = currentIconName
        self.isSupported = isSupported
        self.shouldFail = shouldFail
    }

    func setIcon(named name: String?) async throws {
        setCalls.append(name)
        if shouldFail { throw CocoaError(.fileWriteUnknown) }
        currentIconName = name
    }
}

final class FakeReviewPromptRepository: ReviewPromptRepository {
    var state = ReviewPromptState()
    func fetchState() -> ReviewPromptState { state }
    func save(_ state: ReviewPromptState) { self.state = state }
}
