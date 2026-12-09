//
//  BreakTimeRule.swift
//  PartMoney
//
//  Automatic break time: a shift of 9 hours or more gets a 1 hour break, a shorter
//  shift gets none. AutoBreakTracker makes sure the rule only fires when the user
//  actually changes the start/end times — never on opening an existing entry or
//  when a preset fills in its own break.
//

import Foundation

enum BreakTimeRule {
    static let thresholdHours = 9.0
    static let longShiftBreakHours = 1.0

    static func hours(from start: Date, to end: Date) -> Double {
        end.timeIntervalSince(start) >= thresholdHours * 3600 ? longShiftBreakHours : 0
    }
}

struct AutoBreakTracker {
    private var start: Date
    private var end: Date

    init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }

    /// Break hours for the new times, or nil when they're the same as the last ones seen.
    mutating func breakHoursIfChanged(start newStart: Date, end newEnd: Date) -> Double? {
        guard newStart != start || newEnd != end else { return nil }
        start = newStart
        end = newEnd
        return BreakTimeRule.hours(from: newStart, to: newEnd)
    }

    /// Treat these times as already handled (e.g. a preset set them together with its own break).
    mutating func reset(start newStart: Date, end newEnd: Date) {
        start = newStart
        end = newEnd
    }
}
