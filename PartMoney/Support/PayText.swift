//
//  PayText.swift
//  PartMoney
//
//  Formats an amount summed over shifts. Currencies are never added together: shifts in
//  different currencies give one amount per currency, in order of first appearance.
//

enum PayText {
    static func make(_ works: [Work], amount: (Work) -> Double) -> String {
        var order: [WorkCurrency] = []
        var sums: [WorkCurrency: Double] = [:]
        for work in works {
            if sums[work.currency] == nil { order.append(work.currency) }
            sums[work.currency, default: 0] += amount(work)
        }
        guard !order.isEmpty else { return "-" }
        return order.map { $0.formatted(sums[$0] ?? 0) }.joined(separator: " + ")
    }
}
