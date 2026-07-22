//
//  Formatting.swift
//  PartMoney
//
//  Small formatting helpers shared across features.
//

import Foundation

func fmtHours(_ h: Double) -> String {
    h.truncatingRemainder(dividingBy: 1) == 0
        ? "\(Int(h))h"
        : String(format: "%.1fh", h)
}

/// Formats `amount` as currency using that country's own conventions (digit
/// grouping, decimal places, symbol position) rather than a hardcoded symbol prefix.
func formatCurrency(amount: Double, currencyCode: String, regionCode: String) -> String? {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.locale = Locale(identifier: "\(regionCode)_\(regionCode)")
    formatter.currencyCode = currencyCode
    return formatter.string(from: NSNumber(value: amount))
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
