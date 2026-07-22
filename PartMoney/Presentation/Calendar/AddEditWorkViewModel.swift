//
//  AddEditWorkViewModel.swift
//  PartMoney
//

import Combine
import Foundation

@MainActor
final class AddEditWorkViewModel: ObservableObject {
    let existingWork: Work?

    @Published var workName: String
    @Published var workDate: Date
    @Published var startTime: Date
    @Published var endTime: Date
    @Published var breakH: Int
    @Published var breakM: Int
    @Published var rate: String
    @Published var currency: WorkCurrency
    @Published var otH: Int
    @Published var otM: Int
    @Published var otMultiplier: String
    @Published var memo: String
    @Published var workColor: WorkColor?
    @Published var toastMessage: String?

    private let settingsUseCase: SettingsUseCase
    private let presetsUseCase: WorkPresetsUseCase

    init(date: Date, work: Work?, defaultName: String, settingsUseCase: SettingsUseCase, presetsUseCase: WorkPresetsUseCase) {
        existingWork = work
        self.settingsUseCase = settingsUseCase
        self.presetsUseCase = presetsUseCase

        func splitHM(_ h: Double) -> (Int, Int) { (Int(h), Int((h - Double(Int(h))) * 60).clamped(to: 0 ... 59)) }

        if let s = work {
            workName = s.name
            workDate = s.date
            startTime = s.startTime
            endTime = s.endTime
            let bk = splitHM(s.breakHours); breakH = bk.0; breakM = bk.1
            rate = s.rate > 0 ? Self.formatRate(s.rate) : ""
            currency = s.currency
            let ot = splitHM(s.otHours); otH = ot.0; otM = ot.1
            otMultiplier = String(format: "%g", s.otMultiplier)
            memo = s.memo
            workColor = s.workColor
        } else {
            let cal = Calendar.current
            func makeTime(hour: Int) -> Date {
                var c = cal.dateComponents([.year, .month, .day], from: date)
                c.hour = hour; c.minute = 0
                return cal.date(from: c) ?? date
            }
            let defaults = settingsUseCase.fetchSettings()
            workName = ""
            workDate = date
            startTime = makeTime(hour: 9)
            endTime = makeTime(hour: 18)
            let bkHours = defaults.defaultBreakHours > 0 ? defaults.defaultBreakHours : 1.0
            let bk = splitHM(bkHours); breakH = bk.0; breakM = bk.1
            let effectiveRate = defaults.defaultHourlyRate > 0 ? defaults.defaultHourlyRate : 10030
            rate = Self.formatRate(effectiveRate)
            currency = defaults.currency
            otH = 0; otM = 0
            otMultiplier = String(format: "%g", defaults.overtimeMultiplier)
            memo = ""
            workColor = nil
        }
    }

    var presets: [WorkPreset] { presetsUseCase.fetchPresets() }

    var hasPresets: Bool { !presets.isEmpty }

    /// Saves a newly created preset (from the "no presets yet" flow) and applies it to this form.
    func addPreset(_ preset: WorkPreset) {
        presetsUseCase.save(preset)
        applyPreset(preset)
    }

    var maxAllowedHours: Int {
        let duration = endTime.timeIntervalSince(startTime) / 3600
        return min(11, max(0, Int(duration)))
    }

    func clampTimeInputs() {
        let maxH = maxAllowedHours
        let maxSec = maxH * 3600
        let breakSec = min(breakH * 3600 + breakM * 60, maxSec)
        breakH = breakSec / 3600; breakM = (breakSec % 3600) / 60
        let otSec = min(otH * 3600 + otM * 60, maxSec)
        otH = otSec / 3600; otM = (otSec % 3600) / 60
    }

    func onStartTimeChanged() {
        if startTime >= endTime {
            endTime = Calendar.current.date(byAdding: .hour, value: 1, to: startTime) ?? startTime
        }
        clampTimeInputs()
    }

    func onEndTimeChanged() {
        let minEnd = Calendar.current.date(byAdding: .minute, value: 1, to: startTime) ?? startTime
        if endTime <= startTime { endTime = minEnd }
        clampTimeInputs()
    }

    func onRateChanged() {
        let digits = rate.replacingOccurrences(of: ",", with: "")
        if let num = Double(digits) {
            let formatted = Self.formatRate(num)
            if formatted != rate { rate = formatted }
        }
    }

    func applyPreset(_ preset: WorkPreset) {
        workName = preset.name
        workColor = preset.color
        let cal = Calendar.current
        func adjustTime(_ t: Date) -> Date {
            var c = cal.dateComponents([.hour, .minute], from: t)
            var d = cal.dateComponents([.year, .month, .day], from: workDate)
            d.hour = c.hour; d.minute = c.minute
            return cal.date(from: d) ?? t
        }
        startTime = adjustTime(preset.startTime)
        endTime = adjustTime(preset.endTime)
        breakH = Int(preset.breakHours); breakM = Int((preset.breakHours - Double(Int(preset.breakHours))) * 60)
        otH = Int(preset.overtimeHours); otM = Int((preset.overtimeHours - Double(Int(preset.overtimeHours))) * 60)
        rate = preset.rate > 0 ? Self.formatRate(preset.rate) : rate
        otMultiplier = String(format: "%g", preset.multiplier)
        currency = preset.currency
    }

    func showToast(_ msg: String) {
        toastMessage = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            self?.toastMessage = nil
        }
    }

    /// Validates the form and returns the finished Work, or nil (after surfacing a toast) if invalid.
    func buildWork() -> Work? {
        if workName.trimmingCharacters(in: .whitespaces).isEmpty {
            showToast(ls("Please enter a name", "이름을 입력해주세요"))
            return nil
        }
        guard let workColor else {
            showToast(ls("Please select a color", "색상을 선택해주세요"))
            return nil
        }
        var entry = Work(
            date: workDate,
            name: workName,
            startTime: startTime,
            endTime: endTime,
            breakHours: Double(breakH) + Double(breakM) / 60,
            rate: Self.parseRate(rate),
            currency: currency,
            otHours: Double(otH) + Double(otM) / 60,
            otMultiplier: Double(otMultiplier) ?? 1.5,
            memo: memo,
            workColor: workColor
        )
        if let existing = existingWork { entry.id = existing.id }
        return entry
    }

    static func formatRate(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func parseRate(_ text: String) -> Double {
        Double(text.replacingOccurrences(of: ",", with: "")) ?? 0
    }
}
