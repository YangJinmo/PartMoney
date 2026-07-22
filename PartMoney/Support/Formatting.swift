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
