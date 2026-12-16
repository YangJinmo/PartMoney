//
//  WorkPresetEditViewModel.swift
//  PartMoney
//

import Combine
import Foundation

@MainActor
final class WorkPresetEditViewModel: ObservableObject {
    let existingPreset: WorkPreset?

    @Published var name: String
    @Published var color: WorkColor?
    @Published var startTime: Date
    @Published var endTime: Date
    @Published var breakH: Int
    @Published var breakM: Int
    @Published var otH: Int
    @Published var otM: Int
    @Published var rate: String
    @Published var multiplier: String
    @Published var currency: WorkCurrency
    @Published var notes: String
    @Published var toastMessage: String?

    private var autoBreak = AutoBreakTracker(start: .distantPast, end: .distantPast)

    init(preset: WorkPreset?, settingsUseCase: SettingsUseCase) {
        existingPreset = preset
        let cal = Calendar.current
        func makeTime(hour: Int) -> Date {
            cal.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        }

        if let s = preset {
            name = s.name
            color = s.color
            startTime = s.startTime
            endTime = s.endTime
            let bk = splitHoursMinutes(s.breakHours); breakH = bk.h; breakM = bk.m
            let ot = splitHoursMinutes(s.overtimeHours); otH = ot.h; otM = ot.m
            rate = s.rate > 0 ? formatDecimalInput(s.rate) : ""
            multiplier = String(format: "%g", s.multiplier)
            currency = s.currency
            notes = s.notes
        } else {
            let defaults = settingsUseCase.fetchSettings()
            name = ""
            color = nil
            startTime = makeTime(hour: 9)
            endTime = makeTime(hour: 18)
            let bk = splitHoursMinutes(defaults.defaultBreakHours); breakH = bk.h; breakM = bk.m
            otH = 0; otM = 0
            rate = formatDecimalInput(defaults.defaultHourlyRate > 0 ? defaults.defaultHourlyRate : MinimumWage.currentKoreaHourly)
            multiplier = String(format: "%g", defaults.overtimeMultiplier)
            currency = defaults.currency
            notes = ""
        }
        autoBreak.reset(start: startTime, end: endTime)
    }

    var maxAllowedHours: Int {
        computeMaxAllowedHours(start: startTime, end: endTime)
    }

    func clampTimeInputs() {
        let maxH = maxAllowedHours
        (breakH, breakM) = clampedHM(h: breakH, m: breakM, toMaxHours: maxH)
        (otH, otM) = clampedHM(h: otH, m: otM, toMaxHours: maxH)
    }

    /// Re-derives the break from the shift length, but only if the times really changed.
    private func updateBreakForNewTimes() {
        guard let hours = autoBreak.breakHoursIfChanged(start: startTime, end: endTime) else { return }
        let bk = splitHoursMinutes(hours)
        breakH = bk.h; breakM = bk.m
    }

    func onStartTimeChanged() {
        if startTime >= endTime {
            endTime = Calendar.current.date(byAdding: .hour, value: 1, to: startTime) ?? startTime
        }
        updateBreakForNewTimes()
        clampTimeInputs()
    }

    func onEndTimeChanged() {
        let minEnd = Calendar.current.date(byAdding: .minute, value: 1, to: startTime) ?? startTime
        if endTime <= startTime { endTime = minEnd }
        updateBreakForNewTimes()
        clampTimeInputs()
    }

    func onRateChanged() {
        let digits = rate.replacingOccurrences(of: ",", with: "")
        if let num = Double(digits) {
            let formatted = formatDecimalInput(num)
            if formatted != rate { rate = formatted }
        }
    }

    func showToast(_ msg: String) {
        toastMessage = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            self?.toastMessage = nil
        }
    }

    func buildPreset() -> WorkPreset? {
        if name.trimmingCharacters(in: .whitespaces).isEmpty {
            showToast(ls("Please enter a name", "이름을 입력해주세요"))
            return nil
        }
        guard let color else {
            showToast(ls("Please select a color", "색상을 선택해주세요"))
            return nil
        }
        var entry = WorkPreset(
            name: name,
            startTime: startTime,
            endTime: endTime,
            breakHours: Double(breakH) + Double(breakM) / 60,
            overtimeHours: Double(otH) + Double(otM) / 60,
            rate: parseDecimalInput(rate),
            multiplier: Double(multiplier) ?? 1.5,
            currency: currency,
            color: color,
            notes: notes
        )
        if let existing = existingPreset { entry.id = existing.id }
        return entry
    }
}
