//
//  EarningsReport.swift
//  PartMoney
//
//  Domain entity — one workplace's shifts for a period, ready to be rendered.
//

import Foundation

struct EarningsReport {
    struct Row {
        let date: Date
        let startTime: Date
        let endTime: Date
        let breakHours: Double
        let workHours: Double
        let otHours: Double
        let pay: Double
        let currency: WorkCurrency
    }

    /// Per-currency totals; currencies are never merged. `rate` / `otMultiplier`
    /// are set only when every shift in that currency used the same value.
    struct CurrencyTotal {
        let currency: WorkCurrency
        let workHours: Double
        let otHours: Double
        let pay: Double
        let rate: Double?
        let otMultiplier: Double?
    }

    let workplace: String
    let start: Date
    let end: Date
    let rows: [Row]
    let totals: [CurrencyTotal]
}
