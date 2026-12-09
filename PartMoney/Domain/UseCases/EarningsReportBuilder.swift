//
//  EarningsReportBuilder.swift
//  PartMoney
//
//  Pure logic: filters logged works to one workplace and a [start, end) period.
//  Workplaces are matched by trimmed name.
//

import Foundation

enum EarningsReportBuilder {
    static func workplaces(in works: [Work], from start: Date, to end: Date) -> [String] {
        let names = works
            .filter { $0.date >= start && $0.date < end }
            .map { $0.name.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return Array(Set(names)).sorted()
    }

    static func build(workplace: String, works: [Work], from start: Date, to end: Date) -> EarningsReport {
        let name = workplace.trimmingCharacters(in: .whitespacesAndNewlines)
        let matching = works
            .filter { $0.date >= start && $0.date < end }
            .filter { $0.name.trimmingCharacters(in: .whitespacesAndNewlines) == name }
            .sorted { ($0.date, $0.startTime) < ($1.date, $1.startTime) }

        let rows = matching.map {
            EarningsReport.Row(date: $0.date, startTime: $0.startTime, endTime: $0.endTime,
                               breakHours: $0.breakHours, workHours: $0.totalWorkHours,
                               otHours: $0.otHours, pay: $0.estimatedEarnings, currency: $0.currency)
        }

        var order: [WorkCurrency] = []
        for work in matching where !order.contains(work.currency) { order.append(work.currency) }
        let totals = order.map { currency -> EarningsReport.CurrencyTotal in
            let group = matching.filter { $0.currency == currency }
            return EarningsReport.CurrencyTotal(
                currency: currency,
                workHours: group.reduce(0) { $0 + $1.totalWorkHours },
                otHours: group.reduce(0) { $0 + $1.otHours },
                pay: group.reduce(0) { $0 + $1.estimatedEarnings },
                rate: commonValue(group.map(\.rate)),
                otMultiplier: commonValue(group.map(\.otMultiplier))
            )
        }
        return EarningsReport(workplace: name, start: start, end: end, rows: rows, totals: totals)
    }

    private static func commonValue(_ values: [Double]) -> Double? {
        guard let first = values.first, values.allSatisfy({ $0 == first }) else { return nil }
        return first
    }
}
