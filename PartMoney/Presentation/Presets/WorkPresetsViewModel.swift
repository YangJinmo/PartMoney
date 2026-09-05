//
//  WorkPresetsViewModel.swift
//  PartMoney
//

import Combine
import Foundation

@MainActor
final class WorkPresetsViewModel: ObservableObject {
    @Published private(set) var presets: [WorkPreset] = []
    @Published var addingPreset = false
    @Published var editingPreset: WorkPreset? = nil
    @Published var showPaywall = false

    private let presetsUseCase: WorkPresetsUseCase

    var freePresetLimit: Int { presetsUseCase.freePresetLimit }

    init(presetsUseCase: WorkPresetsUseCase) {
        self.presetsUseCase = presetsUseCase
        refresh()
    }

    func refresh() {
        presets = presetsUseCase.fetchPresets()
    }

    /// Entry point for the "+" button: routes to the add sheet or the paywall
    /// depending on whether the free limit has been reached.
    func onAddTapped() {
        if presetsUseCase.canAddPreset() {
            addingPreset = true
        } else {
            showPaywall = true
        }
    }

    func save(_ preset: WorkPreset) {
        presetsUseCase.save(preset)
        refresh()
    }

    func delete(_ preset: WorkPreset) {
        presetsUseCase.delete(preset)
        refresh()
    }

    func delete(at offsets: IndexSet) {
        for preset in offsets.map({ presets[$0] }) {
            presetsUseCase.delete(preset)
        }
        refresh()
    }
}
