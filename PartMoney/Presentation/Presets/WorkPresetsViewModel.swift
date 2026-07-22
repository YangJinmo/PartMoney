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

    private let presetsUseCase: WorkPresetsUseCase

    init(presetsUseCase: WorkPresetsUseCase) {
        self.presetsUseCase = presetsUseCase
        refresh()
    }

    func refresh() {
        presets = presetsUseCase.fetchPresets()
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
