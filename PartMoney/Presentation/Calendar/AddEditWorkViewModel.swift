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

    private var autoBreak = AutoBreakTracker(start: .distantPast, end: .distantPast)

    private let settingsUseCase: SettingsUseCase
    private let presetsUseCase: WorkPresetsUseCase

    init(date: Date, work: Work?, defaultName: String, settingsUseCase: SettingsUseCase, presetsUseCase: WorkPresetsUseCase) {
        existingWork = work
        self.settingsUseCase = settingsUseCase
        self.presetsUseCase = presetsUseCase

        if let s = work {
            workName = s.name
            workDate = s.date
            startTime = s.startTime
            endTime = s.endTime
            let bk = splitHoursMinutes(s.breakHours); breakH = bk.h; breakM = bk.m
            rate = s.rate > 0 ? formatDecimalInput(s.rate) : ""
            currency = s.currency
            let ot = splitHoursMinutes(s.otHours); otH = ot.h; otM = ot.m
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
            let bk = splitHoursMinutes(bkHours); breakH = bk.h; breakM = bk.m
            let effectiveRate = defaults.defaultHourlyRate > 0 ? defaults.defaultHourlyRate : MinimumWage.currentKoreaHourly
            rate = formatDecimalInput(effectiveRate)
            currency = defaults.currency
            otH = 0; otM = 0
            otMultiplier = String(format: "%g", defaults.overtimeMultiplier)
            memo = ""
            workColor = nil
        }
        autoBreak.reset(start: startTime, end: endTime)
    }

    var presets: [WorkPreset] { presetsUseCase.fetchPresets() }

    var hasPresets: Bool { !presets.isEmpty }

    /// Saves a newly created preset (from the "no presets yet" flow) and applies it to this form.
    /// If the free preset limit has been reached, the values are still applied to today's
    /// entry, but the preset isn't kept for reuse — the user is told why.
    func addPreset(_ preset: WorkPreset) {
        applyPreset(preset)
        if !presetsUseCase.save(preset) {
            showToast(ls(
                "Free preset limit reached — upgrade in Presets to save this as reusable",
                "무료 프리셋 한도에 도달했습니다 — 프리셋 화면에서 업그레이드하면 저장할 수 있어요"
            ))
        }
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
        let bk = splitHoursMinutes(preset.breakHours); breakH = bk.h; breakM = bk.m
        autoBreak.reset(start: startTime, end: endTime)
        let ot = splitHoursMinutes(preset.overtimeHours); otH = ot.h; otM = ot.m
        rate = preset.rate > 0 ? formatDecimalInput(preset.rate) : rate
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
            rate: parseDecimalInput(rate),
            currency: currency,
            otHours: Double(otH) + Double(otM) / 60,
            otMultiplier: Double(otMultiplier) ?? 1.5,
            memo: memo,
            workColor: workColor
        )
        if let existing = existingWork { entry.id = existing.id }
        return entry
    }
}
