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

    init(preset: WorkPreset?, settingsUseCase: SettingsUseCase) {
        existingPreset = preset
        let cal = Calendar.current
        func makeTime(hour: Int) -> Date {
            cal.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        }
        func splitHM(_ h: Double) -> (Int, Int) { (Int(h), Int((h - Double(Int(h))) * 60).clamped(to: 0 ... 59)) }

        if let s = preset {
            name = s.name
            color = s.color
            startTime = s.startTime
            endTime = s.endTime
            let bk = splitHM(s.breakHours); breakH = bk.0; breakM = bk.1
            let ot = splitHM(s.overtimeHours); otH = ot.0; otM = ot.1
            rate = s.rate > 0 ? Self.fmtRate(s.rate) : ""
            multiplier = String(format: "%g", s.multiplier)
            currency = s.currency
            notes = s.notes
        } else {
            let defaults = settingsUseCase.fetchSettings()
            name = ""
            color = nil
            startTime = makeTime(hour: 9)
            endTime = makeTime(hour: 18)
            let bk = splitHM(defaults.defaultBreakHours); breakH = bk.0; breakM = bk.1
            otH = 0; otM = 0
            rate = Self.fmtRate(defaults.defaultHourlyRate > 0 ? defaults.defaultHourlyRate : 10030)
            multiplier = String(format: "%g", defaults.overtimeMultiplier)
            currency = defaults.currency
            notes = ""
        }
    }

    func onRateChanged() {
        let digits = rate.replacingOccurrences(of: ",", with: "")
        if let num = Double(digits) {
            let formatted = Self.fmtRate(num)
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
            rate: Double(rate.replacingOccurrences(of: ",", with: "")) ?? 0,
            multiplier: Double(multiplier) ?? 1.5,
            currency: currency,
            color: color,
            notes: notes
        )
        if let existing = existingPreset { entry.id = existing.id }
        return entry
    }

    static func fmtRate(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
