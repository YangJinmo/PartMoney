//
//  AppDIContainer.swift
//  PartMoney
//
//  Central place that wires Repository -> UseCase -> ViewModel. Created once in
//  PartMoneyApp and threaded down through view inits — no singletons/statics.
//

import Foundation

final class AppDIContainer {
    let worksUseCase: WorksUseCase
    let presetsUseCase: WorkPresetsUseCase
    let settingsUseCase: SettingsUseCase

    init() {
        worksUseCase = DefaultWorksUseCase(repository: DefaultWorksRepository())
        presetsUseCase = DefaultWorkPresetsUseCase(repository: DefaultWorkPresetsRepository())
        settingsUseCase = DefaultSettingsUseCase(repository: DefaultSettingsRepository())
    }

    // MARK: - ViewModel Factories

    func makeWorkHomeViewModel() -> WorkHomeViewModel {
        WorkHomeViewModel(worksUseCase: worksUseCase)
    }

    func makeWorksCalendarViewModel() -> WorksCalendarViewModel {
        WorksCalendarViewModel(worksUseCase: worksUseCase, settingsUseCase: settingsUseCase)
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
        WorkEarningsViewModel(worksUseCase: worksUseCase)
    }

    func makeWorkSettingsViewModel() -> WorkSettingsViewModel {
        WorkSettingsViewModel(settingsUseCase: settingsUseCase)
    }
}
