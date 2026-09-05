//
//  AppVersionComparison.swift
//  PartMoney
//
//  Dot-separated version string comparison (e.g. "1.2.0" vs "1.10.0" compares
//  numerically per component, not lexicographically — Foundation has no
//  built-in semver comparator).
//

import Foundation

func isVersion(_ lhs: String, olderThan rhs: String) -> Bool {
    let lhsParts = lhs.split(separator: ".").map { Int($0) ?? 0 }
    let rhsParts = rhs.split(separator: ".").map { Int($0) ?? 0 }
    let count = max(lhsParts.count, rhsParts.count)
    for i in 0..<count {
        let l = i < lhsParts.count ? lhsParts[i] : 0
        let r = i < rhsParts.count ? rhsParts[i] : 0
        if l != r { return l < r }
    }
    return false
}
