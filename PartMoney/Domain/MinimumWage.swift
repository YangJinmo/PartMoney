//
//  MinimumWage.swift
//  PartMoney
//
//  Korean statutory minimum hourly wage by year. Add the next year's rate here when the
//  Ministry of Employment and Labor announces it; years without an entry use the
//  latest known rate. Source for 2026: easylaw.go.kr (2026 minimum wage notice).
//

import Foundation

nonisolated enum MinimumWage {
    private static let koreaHourlyByYear: [Int: Double] = [
        2026: 10_320
    ]

    static func koreaHourly(year: Int) -> Double {
        let known = koreaHourlyByYear.keys.sorted()
        if let match = known.last(where: { $0 <= year }) { return koreaHourlyByYear[match]! }
        return koreaHourlyByYear[known.first!]!
    }

    static var currentKoreaHourly: Double {
        koreaHourly(year: Calendar.current.component(.year, from: Date()))
    }
}
