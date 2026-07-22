//
//  WorkPreset.swift
//  PartMoney
//
//  Domain entity — a reusable work template (formerly "MyWork").
//

import Foundation

struct WorkPreset: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var startTime: Date
    var endTime: Date
    var breakHours: Double
    var overtimeHours: Double
    var rate: Double
    var multiplier: Double
    var currency: WorkCurrency
    var color: WorkColor
    var notes: String
}
