//
//  WorkHomeViewModel.swift
//  PartMoney
//

import Combine
import Foundation

@MainActor
final class WorkHomeViewModel: ObservableObject {
    @Published private(set) var works: [Work] = []

    private let worksUseCase: WorksUseCase
    private let cal = Calendar.current

    init(worksUseCase: WorksUseCase) {
        self.worksUseCase = worksUseCase
        refresh()
    }

    func refresh() {
        works = worksUseCase.fetchWorks()
    }

    var todayWorks: [Work] {
        let today = cal.startOfDay(for: Date())
        return works
            .filter { cal.isDate($0.date, inSameDayAs: today) }
            .sorted { $0.startTime < $1.startTime }
    }

    var thisWeekWorks: [Work] {
        let today = Date()
        guard let weekStart = cal.dateInterval(of: .weekOfYear, for: today)?.start else { return [] }
        let weekEnd = cal.date(byAdding: .day, value: 7, to: weekStart)!
        return works.filter { $0.date >= weekStart && $0.date < weekEnd }
    }

    var thisMonthWorks: [Work] {
        guard let month = cal.dateInterval(of: .month, for: Date()) else { return [] }
        return works.filter { $0.date >= month.start && $0.date < month.end }
    }

    func totalHours(_ list: [Work]) -> Double { list.reduce(0) { $0 + $1.totalWorkHours } }
    func totalOT(_ list: [Work]) -> Double { list.reduce(0) { $0 + $1.otHours } }
    func totalPay(_ list: [Work]) -> Double { list.reduce(0) { $0 + $1.estimatedEarnings } }

    func payLabel(_ list: [Work]) -> String {
        guard let first = list.first else { return "-" }
        return first.currency.formatted(totalPay(list))
    }
}
