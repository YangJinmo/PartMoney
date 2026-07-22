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

    init(settingsUseCase: SettingsUseCase) {
        self.settingsUseCase = settingsUseCase
        settings = settingsUseCase.fetchSettings()
        loadInputs()
    }

    func loadInputs() {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        rateInput = formatter.string(from: NSNumber(value: settings.defaultHourlyRate)) ?? String(format: "%g", settings.defaultHourlyRate)
        breakH = Int(settings.defaultBreakHours)
        breakM = Int((settings.defaultBreakHours - Double(Int(settings.defaultBreakHours))) * 60)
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

    func saveSettings() {
        settings.defaultHourlyRate = Double(rateInput.replacingOccurrences(of: ",", with: "")) ?? 0
        settings.defaultBreakHours = Double(breakH) + Double(breakM) / 60
        settings.overtimeMultiplier = Double(otMultiplierInput) ?? 1.5
        persist()
        withAnimation { savedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            withAnimation { self?.savedToast = false }
        }
    }

    func resetAll() {
        settingsUseCase.resetAll()
        settings = WorkSettings()
        loadInputs()
    }
}
