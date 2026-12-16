//
//  WorkEarningsViewModel.swift
//  PartMoney
//

import Combine
import Foundation

@MainActor
final class WorkEarningsViewModel: ObservableObject {
    enum Period: String, CaseIterable {
        case daily, weekly, monthly, yearly
        func label(_ lang: String) -> String {
            switch self {
            case .daily: return lang == "ko" ? "일간" : "Daily"
            case .weekly: return lang == "ko" ? "주간" : "Weekly"
            case .monthly: return lang == "ko" ? "월간" : "Monthly"
            case .yearly: return lang == "ko" ? "연간" : "Yearly"
            }
        }
    }

    struct DayGroup: Identifiable {
        let id: Date
        let works: [Work]
        var hours: Double { works.reduce(0) { $0 + $1.totalWorkHours } }
    }

    @Published private(set) var works: [Work] = []
    @Published var period: Period = .monthly
    @Published var anchorDate: Date = Date()
    @Published var showDatePicker = false

    private let worksUseCase: WorksUseCase
    private let settingsUseCase: SettingsUseCase?
    private let cal = Calendar.current

    init(worksUseCase: WorksUseCase, settingsUseCase: SettingsUseCase? = nil) {
        self.worksUseCase = worksUseCase
        self.settingsUseCase = settingsUseCase
        refresh()
    }

    func refresh() {
        works = worksUseCase.fetchWorks()
    }

    var dateRange: (start: Date, end: Date) {
        switch period {
        case .daily:
            let s = cal.startOfDay(for: anchorDate)
            let e = cal.date(byAdding: .day, value: 1, to: s)!
            return (s, e)
        case .weekly:
            let s = cal.dateInterval(of: .weekOfYear, for: anchorDate)?.start ?? anchorDate
            let e = cal.date(byAdding: .day, value: 7, to: s)!
            return (s, e)
        case .monthly:
            let comps = cal.dateComponents([.year, .month], from: anchorDate)
            let s = cal.date(from: comps)!
            let e = cal.date(byAdding: .month, value: 1, to: s)!
            return (s, e)
        case .yearly:
            let comps = cal.dateComponents([.year], from: anchorDate)
            let s = cal.date(from: comps)!
            let e = cal.date(byAdding: .year, value: 1, to: s)!
            return (s, e)
        }
    }

    func stepAnchor(by delta: Int) {
        switch period {
        case .daily: anchorDate = cal.date(byAdding: .day, value: delta, to: anchorDate)!
        case .weekly: anchorDate = cal.date(byAdding: .day, value: delta * 7, to: anchorDate)!
        case .monthly: anchorDate = cal.date(byAdding: .month, value: delta, to: anchorDate)!
        case .yearly: anchorDate = cal.date(byAdding: .year, value: delta, to: anchorDate)!
        }
    }

    var periodShifts: [Work] {
        let (s, e) = dateRange
        return works.filter { $0.date >= s && $0.date < e }
    }

    var hasRecordsInPeriod: Bool { !periodShifts.isEmpty }

    var totalHours: Double { periodShifts.reduce(0) { $0 + $1.totalWorkHours } }
    var regularHours: Double { periodShifts.reduce(0) { $0 + $1.regularHours } }
    var otHours: Double { periodShifts.reduce(0) { $0 + $1.otHours } }
    var totalPay: Double { periodShifts.reduce(0) { $0 + $1.estimatedEarnings } }

    var totalPayText: String { PayText.make(periodShifts) { $0.estimatedEarnings } }
    var regularPayText: String { PayText.make(periodShifts) { $0.regularHours * $0.rate } }
    var otPayText: String { PayText.make(periodShifts) { $0.otHours * $0.rate * $0.otMultiplier } }

    /// Holiday pay (주휴수당) is a weekly concept, so it is not shown for a single day.
    var showsWeeklyHolidayPay: Bool { period != .daily }

    /// Estimated 주휴수당 for KRW shifts whose week ends in the visible period.
    var weeklyHolidayPay: Double {
        guard showsWeeklyHolidayPay else { return 0 }
        let (s, e) = dateRange
        return WeeklyHolidayPayCalculator.total(works: works, from: s, to: e, calendar: cal)
    }

    var weeklyHolidayPayText: String { WorkCurrency.krw.formatted(weeklyHolidayPay) }

    /// Estimated 야간 premium (22:00–06:00, +50%) for the visible period. Zero unless the
    /// user said their workplace has 5+ employees in Settings.
    var nightPremium: Double {
        guard settingsUseCase?.fetchSettings().nightPremiumEnabled == true else { return 0 }
        return NightPremiumCalculator.total(of: periodShifts, calendar: cal)
    }

    var nightPremiumText: String { WorkCurrency.krw.formatted(nightPremium) }

    var dailyGroups: [DayGroup] {
        let (s, e) = dateRange
        var map: [Date: [Work]] = [:]
        for sh in periodShifts {
            let day = cal.startOfDay(for: sh.date)
            map[day, default: []].append(sh)
        }
        return map.keys.sorted().map { DayGroup(id: $0, works: map[$0]!) }
            .filter { $0.id >= s && $0.id < e }
    }

    func dayPayString(_ group: DayGroup) -> String {
        PayText.make(group.works) { $0.estimatedEarnings }
    }
}
