//
//  AppDIContainer.swift
//  PartMoney
//
//  Central place that wires Repository -> UseCase -> ViewModel. Created once in
//  PartMoneyApp and threaded down through view inits — no singletons/statics.
//

import Foundation

final class AppDIContainer {
    let dataIntegrityReporter = DataIntegrityReporter()
    let worksUseCase: WorksUseCase
    let presetsUseCase: WorkPresetsUseCase
    let settingsUseCase: SettingsUseCase
    let notificationScheduler: NotificationScheduling
    let entitlementRepository: EntitlementRepository
    let versionCheckUseCase: VersionCheckUseCase
    let themeIconUseCase: ThemeIconUseCase
    let reviewPromptUseCase: ReviewPromptUseCase
    /// Whether the In-App Purchase is offered. When false, every paid feature is
    /// unlocked and Settings hides the purchase section.
    let purchasesEnabled: Bool

    init(purchasesEnabled: Bool = PurchaseAvailability.isEnabled) {
        self.purchasesEnabled = purchasesEnabled
        let storage = UserDefaultsStorage(reporter: dataIntegrityReporter)
        let worksRepository = DefaultWorksRepository(storage: storage)
        worksUseCase = DefaultWorksUseCase(repository: worksRepository)
        reviewPromptUseCase = DefaultReviewPromptUseCase(
            worksRepository: worksRepository,
            repository: DefaultReviewPromptRepository(storage: storage)
        )
        entitlementRepository = purchasesEnabled
            ? StoreKitEntitlementRepository(storage: storage)
            : FreeEntitlementRepository()
        presetsUseCase = DefaultWorkPresetsUseCase(
            repository: DefaultWorkPresetsRepository(storage: storage),
            entitlementRepository: entitlementRepository
        )
        settingsUseCase = DefaultSettingsUseCase(repository: DefaultSettingsRepository(storage: storage))
        notificationScheduler = LocalNotificationScheduler()
        versionCheckUseCase = DefaultVersionCheckUseCase(repository: RemoteVersionCheckRepository())
        themeIconUseCase = DefaultThemeIconUseCase(service: UIKitAppIconService(), entitlementRepository: entitlementRepository)
    }

    // MARK: - ViewModel Factories

    func makeWorkHomeViewModel() -> WorkHomeViewModel {
        WorkHomeViewModel(worksUseCase: worksUseCase)
    }

    func makeWorksCalendarViewModel() -> WorksCalendarViewModel {
        WorksCalendarViewModel(worksUseCase: worksUseCase, settingsUseCase: settingsUseCase,
                                notificationScheduler: notificationScheduler)
    }

    func makeAddEditWorkViewModel(date: Date, work: Work?, defaultName: String) -> AddEditWorkViewModel {
        AddEditWorkViewModel(date: date, work: work, defaultName: defaultName,
                              settingsUseCase: settingsUseCase, presetsUseCase: presetsUseCase)
    }

    func makeWorkDetailViewModel(work: Work) -> WorkDetailViewModel {
        WorkDetailViewModel(work: work)
    }

    func makeWorkPresetsViewModel() -> WorkPresetsViewModel {
        WorkPresetsViewModel(presetsUseCase: presetsUseCase)
    }

    func makeWorkPresetEditViewModel(preset: WorkPreset?) -> WorkPresetEditViewModel {
        WorkPresetEditViewModel(preset: preset, settingsUseCase: settingsUseCase)
    }

    func makeWorkEarningsViewModel() -> WorkEarningsViewModel {
        WorkEarningsViewModel(worksUseCase: worksUseCase, settingsUseCase: settingsUseCase)
    }

    func makeWorkSettingsViewModel() -> WorkSettingsViewModel {
        WorkSettingsViewModel(settingsUseCase: settingsUseCase, worksUseCase: worksUseCase,
                               presetsUseCase: presetsUseCase, notificationScheduler: notificationScheduler)
    }

    func makePaywallViewModel() -> PaywallViewModel {
        PaywallViewModel(entitlementRepository: entitlementRepository)
    }

    func makeReportExportViewModel(works: [Work], start: Date, end: Date) -> ReportExportViewModel {
        ReportExportViewModel(works: works, start: start, end: end, entitlementRepository: entitlementRepository)
    }

    func makeAppUpdateViewModel() -> AppUpdateViewModel {
        AppUpdateViewModel(useCase: versionCheckUseCase)
    }
}
