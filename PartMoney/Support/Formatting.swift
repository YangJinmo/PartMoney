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
    // "en_\(regionCode)" (e.g. "en_US"), not "\(regionCode)_\(regionCode)" (e.g. "US_US") —
    // the latter isn't a valid language_REGION identifier, so it silently falls back to a
    // locale with no digit grouping (hence "$ 150000" instead of "$150,000").
    formatter.locale = Locale(identifier: "en_\(regionCode)")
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
