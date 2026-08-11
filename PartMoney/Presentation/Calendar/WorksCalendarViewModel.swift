//
//  WorksCalendarViewModel.swift
//  PartMoney
//

import Combine
import Foundation

enum CalendarMode {
    case day, week, month
}

enum WorkDetailResult {
    case deleted
    case updated(Work)
}

@MainActor
final class WorksCalendarViewModel: ObservableObject {
    @Published var mode: CalendarMode = .month {
        didSet {
            if mode == .week { weekAnchor = selectedDate }
        }
    }

    @Published var selectedDate: Date = Date()
    @Published var weekAnchor: Date = Date() // week navigation anchor, separate from selectedDate
    @Published private(set) var works: [Work] = []
    @Published private(set) var settings: WorkSettings = WorkSettings()
    @Published var addingWork: Bool = false
    @Published var detailWork: Work? = nil
    @Published var showMonthYearPicker: Bool = false

    let cal = Calendar.current

    private let worksUseCase: WorksUseCase
    private let settingsUseCase: SettingsUseCase
    private let notificationScheduler: NotificationScheduling

    init(worksUseCase: WorksUseCase, settingsUseCase: SettingsUseCase, notificationScheduler: NotificationScheduling) {
        self.worksUseCase = worksUseCase
        self.settingsUseCase = settingsUseCase
        self.notificationScheduler = notificationScheduler
        refresh()
    }

    var weekStartsOnSunday: Bool {
        settings.weekStartsOnSunday
    }

    func isPayday(_ date: Date) -> Bool {
        PaydayCalculator.isPayday(date, settings: settings, calendar: cal)
    }

    func refresh() {
        works = worksUseCase.fetchWorks()
        settings = settingsUseCase.fetchSettings()
    }

    func worksForDate(_ date: Date) -> [Work] {
        works.filter { cal.isDate($0.date, inSameDayAs: date) }
            .sorted { $0.startTime < $1.startTime }
    }

    func nextWorkName(for date: Date) -> String {
        let existing = worksForDate(date).map { $0.name }
        var n = 1
        while existing.contains("Work \(n)") { n += 1 }
        return "Work \(n)"
    }

    /// Upserts by id — used for both new and edited works.
    func saveWork(_ work: Work) {
        worksUseCase.save(work)
        refresh()
        rescheduleReminder(for: work)
    }

    func deleteWork(_ work: Work) {
        worksUseCase.delete(work)
        refresh()
        notificationScheduler.cancelWorkReminder(for: work.id)
    }

    private func rescheduleReminder(for work: Work) {
        guard settings.enableNotifications else {
            notificationScheduler.cancelWorkReminder(for: work.id)
            return
        }
        notificationScheduler.scheduleWorkReminder(for: work, minutesBefore: settings.reminderMinutes)
    }

    func handleDetailResult(_ result: WorkDetailResult, for work: Work) {
        switch result {
        case .deleted:
            deleteWork(work)
        case let .updated(updated):
            saveWork(updated)
        }
    }

    // MARK: Navigation

    func navigatePrev() {
        switch mode {
        case .day: selectedDate = cal.date(byAdding: .day, value: -1, to: selectedDate)!
        case .week: weekAnchor = cal.date(byAdding: .weekOfYear, value: -1, to: weekAnchor)!
        case .month: selectedDate = cal.date(byAdding: .month, value: -1, to: selectedDate)!
        }
    }

    func navigateNext() {
        switch mode {
        case .day: selectedDate = cal.date(byAdding: .day, value: 1, to: selectedDate)!
        case .week: weekAnchor = cal.date(byAdding: .weekOfYear, value: 1, to: weekAnchor)!
        case .month: selectedDate = cal.date(byAdding: .month, value: 1, to: selectedDate)!
        }
    }

    func goToToday() {
        selectedDate = Date()
        weekAnchor = Date()
    }

    // MARK: Calendar Math

    func weekStart(for date: Date) -> Date {
        // weekday: 1=Sun, 2=Mon ... 7=Sat
        let weekday = cal.component(.weekday, from: date)
        let firstDay = weekStartsOnSunday ? 1 : 2 // Sun=1, Mon=2
        var offset = weekday - firstDay
        if offset < 0 { offset += 7 }
        return cal.date(byAdding: .day, value: -offset, to: cal.startOfDay(for: date))!
    }

    func generateMonthDays(for date: Date) -> [Date?] {
        let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: date))!
        let range = cal.range(of: .day, in: .month, for: monthStart)!
        let weekday = cal.component(.weekday, from: monthStart)
        let firstDay = weekStartsOnSunday ? 1 : 2
        var offset = weekday - firstDay
        if offset < 0 { offset += 7 }

        // Fill leading cells with previous month's dates
        var days: [Date?] = (0 ..< offset).map { i in
            cal.date(byAdding: .day, value: -(offset - i), to: monthStart)
        }
        for day in range {
            days.append(cal.date(byAdding: .day, value: day - 1, to: monthStart))
        }
        // Fill trailing cells with next month's dates
        var nextDay = 1
        while days.count % 7 != 0 {
            days.append(cal.date(byAdding: .day, value: range.count + nextDay - 1, to: monthStart))
            nextDay += 1
        }
        return days
    }

    static let dayNumFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d"; return f
    }()
}
