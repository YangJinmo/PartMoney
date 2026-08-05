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

// MARK: - Rate Input Formatting
//
// Shared by AddEditWorkViewModel and WorkPresetEditViewModel's editable hourly-wage
// fields — plain grouped decimal text (no currency symbol), since the symbol is
// shown as a separate fixed prefix beside the field.

func formatDecimalInput(_ value: Double) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.maximumFractionDigits = 2
    formatter.minimumFractionDigits = 0
    return formatter.string(from: NSNumber(value: value)) ?? String(value)
}

func parseDecimalInput(_ text: String) -> Double {
    Double(text.replacingOccurrences(of: ",", with: "")) ?? 0
}

// MARK: - Hours/Minutes Splitting & Clamping
//
// Shared by AddEditWorkViewModel and WorkPresetEditViewModel for their break-time
// and overtime-time wheel pickers.

func splitHoursMinutes(_ hours: Double) -> (h: Int, m: Int) {
    (Int(hours), Int((hours - Double(Int(hours))) * 60).clamped(to: 0 ... 59))
}

/// Break/overtime time can't exceed the shift's own duration (capped at 11h).
func computeMaxAllowedHours(start: Date, end: Date) -> Int {
    let duration = end.timeIntervalSince(start) / 3600
    return min(11, max(0, Int(duration)))
}

func clampedHM(h: Int, m: Int, toMaxHours maxHours: Int) -> (h: Int, m: Int) {
    let maxSec = maxHours * 3600
    let sec = min(h * 3600 + m * 60, maxSec)
    return (sec / 3600, (sec % 3600) / 60)
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
