//
//  WorksCalendarView.swift
//  PartMoney
//
//  Created by Jmy on 7/17/26.
//

import SwiftUI

// MARK: - Model

enum WorkCurrency: String, Codable, CaseIterable {
    case usd = "Dollar"
    case eur = "Euro"
    case gbp = "British Pound"
    case jpy = "Japanese Yen"
    case inr = "Indian Rupee"
    case sek = "Swedish Krona"
    case ils = "Israeli Shekel"
    case brl = "Brazilian Real"
    case php = "Philippine Peso"
    case vnd = "Vietnamese Dong"
    case krw = "South Korean Won"

    var code: String {
        switch self {
        case .usd: return "USD"
        case .eur: return "EUR"
        case .gbp: return "GBP"
        case .jpy: return "JPY"
        case .inr: return "INR"
        case .sek: return "SEK"
        case .ils: return "ILS"
        case .brl: return "BRL"
        case .php: return "PHP"
        case .vnd: return "VND"
        case .krw: return "KRW"
        }
    }

    var symbol: String {
        switch self {
        case .usd: return "$"
        case .eur: return "€"
        case .gbp: return "£"
        case .jpy: return "¥"
        case .inr: return "₹"
        case .sek: return "kr"
        case .ils: return "₪"
        case .brl: return "R$"
        case .php: return "₱"
        case .vnd: return "₫"
        case .krw: return "₩"
        }
    }

    var label: String {
        switch self {
        case .usd: return "Dollar ($)"
        case .eur: return "Euro (€)"
        case .gbp: return "Pound (£)"
        case .jpy: return "Yen (¥)"
        case .inr: return "Rupee (₹)"
        case .sek: return "Krona (kr)"
        case .ils: return "Shekel (₪)"
        case .brl: return "Real (R$)"
        case .php: return "Peso (₱)"
        case .vnd: return "Dong (₫)"
        case .krw: return "Won (₩)"
        }
    }
}

enum WorkColor: String, Codable, CaseIterable {
    case red, orange, yellow, green, mint, teal, cyan, blue, indigo, purple, pink, brown

    var color: Color {
        switch self {
        case .red: return .red
        case .orange: return .orange
        case .yellow: return .yellow
        case .green: return .green
        case .mint: return .mint
        case .teal: return .teal
        case .cyan: return .cyan
        case .blue: return .blue
        case .indigo: return .indigo
        case .purple: return .purple
        case .pink: return .pink
        case .brown: return .brown
        }
    }
}

struct Work: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var name: String
    var startTime: Date
    var endTime: Date
    var breakHours: Double
    var rate: Double
    var currency: WorkCurrency
    var otHours: Double
    var otMultiplier: Double
    var memo: String
    var workColor: WorkColor = .green

    init(id: UUID = UUID(), date: Date, name: String, startTime: Date, endTime: Date,
         breakHours: Double, rate: Double, currency: WorkCurrency,
         otHours: Double, otMultiplier: Double, memo: String, workColor: WorkColor = .green) {
        self.id = id; self.date = date; self.name = name
        self.startTime = startTime; self.endTime = endTime
        self.breakHours = breakHours; self.rate = rate; self.currency = currency
        self.otHours = otHours; self.otMultiplier = otMultiplier
        self.memo = memo; self.workColor = workColor
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        date = try c.decode(Date.self, forKey: .date)
        name = try c.decode(String.self, forKey: .name)
        startTime = try c.decode(Date.self, forKey: .startTime)
        endTime = try c.decode(Date.self, forKey: .endTime)
        breakHours = (try? c.decode(Double.self, forKey: .breakHours)) ?? 0
        rate = (try? c.decode(Double.self, forKey: .rate)) ?? 0
        currency = (try? c.decode(WorkCurrency.self, forKey: .currency)) ?? .krw
        otHours = (try? c.decode(Double.self, forKey: .otHours)) ?? 0
        otMultiplier = (try? c.decode(Double.self, forKey: .otMultiplier)) ?? 1.5
        memo = (try? c.decode(String.self, forKey: .memo)) ?? ""
        workColor = (try? c.decode(WorkColor.self, forKey: .workColor)) ?? .green
    }

    var totalWorkHours: Double {
        let hours = endTime.timeIntervalSince(startTime) / 3600
        return max(0, hours - breakHours)
    }

    var regularHours: Double {
        max(0, totalWorkHours - otHours)
    }

    var estimatedEarnings: Double {
        regularHours * rate + otHours * rate * otMultiplier
    }

    func formattedEarnings() -> String {
        if currency == .krw {
            return "\(currency.symbol)\(Int(estimatedEarnings))"
        }
        return String(format: "\(currency.symbol)%.2f", estimatedEarnings)
    }

    func formattedRate() -> String {
        if currency == .krw {
            return "\(currency.symbol) \(Int(rate))"
        }
        return String(format: "\(currency.symbol)%.2f/hr", rate)
    }
}

// MARK: - Store

enum WorkStore {
    private static let key = "worksLog.works"

    static func load() -> [Work] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let works = try? JSONDecoder().decode([Work].self, from: data)
        else { return [] }
        return works
    }

    static func save(_ works: [Work]) {
        if let data = try? JSONEncoder().encode(works) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

func fmtHours(_ h: Double) -> String {
    h.truncatingRemainder(dividingBy: 1) == 0
        ? "\(Int(h))h"
        : String(format: "%.1fh", h)
}

// MARK: - Main View

struct WorksCalendarView: View {
    enum CalendarMode { case day, week, month }

    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @AppStorage("worksLog.settings") private var settingsData: Data = Data()
    @State private var mode: CalendarMode = .month
    @State private var selectedDate: Date = Date()
    @State private var weekAnchor: Date = Date() // week navigation anchor, separate from selectedDate
    @State private var works: [Work] = WorkStore.load()
    @State private var addingWork: Bool = false
    @State private var detailWork: Work? = nil
    @State private var showMonthYearPicker: Bool = false

    private let cal = Calendar.current

    private var weekStartsOnSunday: Bool {
        (try? JSONDecoder().decode(WorkSettings.self, from: settingsData))?.weekStartsOnSunday ?? false
    }

    private var locale: Locale {
        Locale(identifier: appLanguage == "ko" ? "ko_KR" : "en_US")
    }

    private func worksForDate(_ date: Date) -> [Work] {
        works.filter { cal.isDate($0.date, inSameDayAs: date) }
            .sorted { $0.startTime < $1.startTime }
    }

    private func nextWorkName(for date: Date) -> String {
        let existing = worksForDate(date).map { $0.name }
        var n = 1
        while existing.contains("Work \(n)") { n += 1 }
        return "Work \(n)"
    }

    var body: some View {
        VStack(spacing: 0) {
            headerView
            navigationBar

            switch mode {
            case .day: dayView
            case .week: weekView
            case .month: monthView
            }
        }
        .sheet(isPresented: $addingWork) {
            AddEditWorkView(date: selectedDate, work: nil, defaultName: nextWorkName(for: selectedDate)) { newWork in
                works.append(newWork)
                WorkStore.save(works)
            }
        }
        .sheet(item: $detailWork) { work in
            WorkDetailView(work: work) { result in
                switch result {
                case .deleted:
                    works.removeAll { $0.id == work.id }
                case let .updated(s):
                    if let idx = works.firstIndex(where: { $0.id == s.id }) {
                        works[idx] = s
                    }
                }
                WorkStore.save(works)
            }
        }
        .onAppear { works = WorkStore.load() }
        .onChange(of: mode) { newMode in
            if newMode == .week { weekAnchor = selectedDate }
        }
    }

    // MARK: Header

    private var headerView: some View {
        HStack {
            Text(ls("Calendar", "캘린더"))
                .font(.title2)
                .fontWeight(.bold)
            Spacer()
            Picker("", selection: $mode) {
                Text(ls("Day", "일")).tag(CalendarMode.day)
                Text(ls("Week", "주")).tag(CalendarMode.week)
                Text(ls("Month", "월")).tag(CalendarMode.month)
            }
            .pickerStyle(.segmented)
            .frame(width: 210)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: Navigation Bar

    private var navigationBar: some View {
        HStack(alignment: .center) {
            // Left: "Month Year >" — taps to open wheel picker
            Button { showMonthYearPicker = true } label: {
                HStack(spacing: 4) {
                    Text(navigationTitle)
                        .font(.headline).fontWeight(.bold)
                        .foregroundColor(.primary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Color.accentColor)
                }
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $showMonthYearPicker) {
                NavigationStack {
                    VStack {
                        DatePicker(
                            "",
                            selection: Binding(
                                get: { selectedDate },
                                set: { newDate in
                                    selectedDate = newDate
                                    weekAnchor = newDate
                                }
                            ),
                            displayedComponents: [.date]
                        )
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .environment(\.locale, locale)
                    }
                    .navigationTitle(ls("Select Date", "날짜 선택"))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button(ls("Done", "완료")) { showMonthYearPicker = false }
                                .fontWeight(.semibold)
                        }
                    }
                }
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
            }

            Spacer()

            // Right: "< Today >" pill
            HStack(spacing: 0) {
                Button { navigatePrev() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 34)
                }
                Button {
                    selectedDate = Date()
                    weekAnchor = Date()
                } label: {
                    Text(ls("Today", "오늘"))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(cal.isDateInToday(selectedDate) ? Color.secondary : .primary)
                        .padding(.horizontal, 8)
                        .frame(height: 34)
                }
                Button { navigateNext() } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 34)
                }
            }
            .background(Color(.secondarySystemBackground))
            .clipShape(Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var navigationTitle: String {
        let dayNav = makeDateFormatter(appLanguage == "ko" ? "M월 d, yyyy" : "MMM d, yyyy")
        let weekNav = makeDateFormatter(appLanguage == "ko" ? "M월 d" : "MMM d")
        let monthNav = makeDateFormatter("MMMM yyyy")
        switch mode {
        case .day:
            return dayNav.string(from: selectedDate)
        case .week:
            let start = weekStart(for: weekAnchor)
            let end = cal.date(byAdding: .day, value: 6, to: start)!
            let sm = cal.component(.month, from: start)
            let em = cal.component(.month, from: end)
            if sm == em {
                return "\(weekNav.string(from: start)) ~ \(Self.dayNumFormatter.string(from: end)), \(cal.component(.year, from: end))"
            } else {
                return "\(weekNav.string(from: start)) ~ \(weekNav.string(from: end)), \(cal.component(.year, from: end))"
            }
        case .month:
            return monthNav.string(from: selectedDate)
        }
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }

    private func makeDateFormatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = format
        return f
    }

    private func navigatePrev() {
        switch mode {
        case .day: selectedDate = cal.date(byAdding: .day, value: -1, to: selectedDate)!
        case .week: weekAnchor = cal.date(byAdding: .weekOfYear, value: -1, to: weekAnchor)!
        case .month: selectedDate = cal.date(byAdding: .month, value: -1, to: selectedDate)!
        }
    }

    private func navigateNext() {
        switch mode {
        case .day: selectedDate = cal.date(byAdding: .day, value: 1, to: selectedDate)!
        case .week: weekAnchor = cal.date(byAdding: .weekOfYear, value: 1, to: weekAnchor)!
        case .month: selectedDate = cal.date(byAdding: .month, value: 1, to: selectedDate)!
        }
    }

    // MARK: Day View

    private var dayView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(dayHeaderString(selectedDate))
                    .font(.title3).fontWeight(.bold)
                    .padding(.horizontal, 16).padding(.top, 8)

                workList(for: selectedDate)
            }
            .padding(.bottom, 80)
        }
    }

    private func dayHeaderString(_ date: Date) -> String {
        makeDateFormatter(appLanguage == "ko" ? "EEEE, M월 d, yyyy" : "EEEE, MMMM d, yyyy").string(from: date)
    }

    private func weekDayHeaderString(_ date: Date) -> String {
        makeDateFormatter(appLanguage == "ko" ? "EEEE, M월 d" : "EEEE, MMMM d").string(from: date)
    }

    // MARK: Week View

    private var weekView: some View {
        let start = weekStart(for: weekAnchor)
        let days = (0 ..< 7).map { cal.date(byAdding: .day, value: $0, to: start)! }

        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(days, id: \.self) { day in
                    let isSelected = cal.isDate(day, inSameDayAs: selectedDate)
                    let dayWorks = worksForDate(day)
                    let uniqueWeekColors: [Color] = {
                        var seen: [WorkColor] = []
                        for s in dayWorks { if !seen.contains(s.workColor) { seen.append(s.workColor) } }
                        return seen.map { $0.color }
                    }()
                    let maxWeekDots = 3
                    let weekday = cal.component(.weekday, from: day) // 1=Sun, 7=Sat
                    let isSat = weekday == 7
                    let isSun = weekday == 1
                    let isCurrentMonth = cal.isDate(day, equalTo: weekAnchor, toGranularity: .month)

                    VStack(spacing: 3) {
                        Text(makeDateFormatter("E").string(from: day))
                            .font(.caption.weight(.bold))
                            .foregroundColor(isSat ? .blue : isSun ? .red : .secondary)

                        Button {
                            if cal.isDate(selectedDate, inSameDayAs: day) { addingWork = true }
                            else { selectedDate = day }
                        } label: {
                            Text(Self.dayNumFormatter.string(from: day))
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundColor(
                                    isSelected ? .white :
                                        !isCurrentMonth ? Color(.systemGray3) :
                                        isSat ? .blue : isSun ? .red : .primary
                                )
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(isSelected ? Color.accentColor : Color.clear))
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        // .background(Color.orange)

                        if !dayWorks.isEmpty {
                            HStack(spacing: 3) {
                                ForEach(0 ..< min(uniqueWeekColors.count, maxWeekDots), id: \.self) { idx in
                                    Circle()
                                        .fill(uniqueWeekColors[idx])
                                        .frame(width: 5, height: 5)
                                }
                            }
                        } else {
                            Color.clear.frame(height: 5)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            }
            .padding(.horizontal, 8)

            Divider().padding(.top, 4)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(weekDayHeaderString(selectedDate))
                        .font(.title3).fontWeight(.bold)
                        .padding(.horizontal, 16).padding(.top, 8)

                    workList(for: selectedDate)
                }
                .padding(.bottom, 80)
            }
        }
    }

    // MARK: Month View

    private var monthView: some View {
        let days = generateMonthDays(for: selectedDate)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

        let headerDays: [Date] = {
            let start = weekStartsOnSunday
                ? cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate))!
                : {
                    let d = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate))!
                    return cal.date(byAdding: .day, value: 1, to: d)!
                }()
            return (0 ..< 7).map { cal.date(byAdding: .day, value: $0, to: start)! }
        }()

        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(headerDays, id: \.self) { day in
                    let weekday = cal.component(.weekday, from: day)
                    let isSat = weekday == 7
                    let isSun = weekday == 1
                    Text(makeDateFormatter("E").string(from: day))
                        .font(.caption.weight(.bold))
                        .foregroundColor(isSat ? .blue : isSun ? .red : .secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .padding(.bottom, 3)

            LazyVGrid(columns: columns, spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day = day {
                        monthDayCell(day)
                    } else {
                        Color.clear.frame(height: 50)
                    }
                }
            }
            .padding(.horizontal, 8)

            Divider().padding(.top, 4)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(weekDayHeaderString(selectedDate))
                        .font(.title3).fontWeight(.bold)
                        .padding(.horizontal, 16).padding(.top, 8)

                    workList(for: selectedDate)
                }
                .padding(.bottom, 80)
            }
        }
    }

    @ViewBuilder
    private func monthDayCell(_ day: Date) -> some View {
        let isSelected = cal.isDate(day, inSameDayAs: selectedDate)
        let isCurrentMonth = cal.isDate(day, equalTo: selectedDate, toGranularity: .month)
        let dayWorks = worksForDate(day)
        let uniqueColors: [Color] = {
            var seen: [WorkColor] = []
            for s in dayWorks {
                if !seen.contains(s.workColor) { seen.append(s.workColor) }
            }
            return seen.map { $0.color }
        }()
        let maxDots = 3
        let weekday = cal.component(.weekday, from: day)
        let isSat = weekday == 7
        let isSun = weekday == 1
        let baseColor: Color = isSat ? .blue : isSun ? .red : .primary

        VStack(spacing: 3) {
            Button {
                if cal.isDate(selectedDate, inSameDayAs: day) { addingWork = true }
                else { selectedDate = day }
            } label: {
                Text(Self.dayNumFormatter.string(from: day))
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(
                        isSelected ? .white :
                            !isCurrentMonth ? Color(.systemGray3) :
                            baseColor
                    )
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(isSelected ? Color.accentColor : Color.clear))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            // .background(Color.orange)

            if !dayWorks.isEmpty {
                HStack(spacing: 3) {
                    ForEach(0 ..< min(uniqueColors.count, maxDots), id: \.self) { idx in
                        Circle()
                            .fill(uniqueColors[idx])
                            .frame(width: 5, height: 5)
                    }
                }
            } else {
                Color.clear.frame(height: 5)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 3)
    }

    // MARK: Work List

    @ViewBuilder
    private func workList(for date: Date) -> some View {
        let list = worksForDate(date)
        if list.isEmpty {
            addWorkButton
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
        } else {
            ForEach(list) { work in
                workCard(work)
                    .onTapGesture { detailWork = work }
            }
            addWorkButton
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .padding(.bottom, 20)
        }
    }

    private var addWorkButton: some View {
        Button { addingWork = true } label: {
            Image(systemName: "plus")
                .font(.title2).fontWeight(.semibold)
                .foregroundColor(.primary)
                .frame(width: 56, height: 56)
                .background(Color(.secondarySystemBackground))
                .clipShape(Circle())
        }
    }

    @ViewBuilder
    private func workCard(_ work: Work) -> some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(work.workColor.color)
                .frame(width: 4)
                .cornerRadius(2)

            VStack(alignment: .leading, spacing: 3) {
                Text("\(timeString(work.startTime)) ~ \(timeString(work.endTime))")
                    .font(.subheadline).fontWeight(.semibold)
                Text("\(work.name) • \(fmtHours(work.totalWorkHours))")
                    .font(.caption).foregroundColor(.secondary)
                if !work.memo.isEmpty {
                    Text(work.memo).font(.caption).foregroundColor(.secondary)
                }
            }

            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
        .padding(.horizontal, 16)
    }

    // MARK: Helpers

    private func weekStart(for date: Date) -> Date {
        // weekday: 1=Sun, 2=Mon ... 7=Sat
        let weekday = cal.component(.weekday, from: date)
        let firstDay = weekStartsOnSunday ? 1 : 2 // Sun=1, Mon=2
        var offset = weekday - firstDay
        if offset < 0 { offset += 7 }
        return cal.date(byAdding: .day, value: -offset, to: cal.startOfDay(for: date))!
    }

    private func generateMonthDays(for date: Date) -> [Date?] {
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

    // MARK: Static Formatters

    static let dayNavFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d, yyyy"; return f
    }()

    static let weekNavFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d"; return f
    }()

    static let monthNavFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "MMMM yyyy"; return f
    }()

    static let dayHeaderFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "EEEE, M월 d, yyyy"; return f
    }()

    static let weekDayHeaderFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "EEEE, M월 d"; return f
    }()

    static let weekdayFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "E"; return f
    }()

    static let dayNumFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d"; return f
    }()

    static let timeFormatter: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "h:mm a"; return f
    }()
}

// MARK: - Detail Result

enum WorkDetailResult {
    case deleted
    case updated(Work)
}

// MARK: - Work Detail View

struct WorkDetailView: View {
    let work: Work
    let onResult: (WorkDetailResult) -> Void

    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss
    @State private var currentWork: Work
    @State private var showEdit = false

    init(work: Work, onResult: @escaping (WorkDetailResult) -> Void) {
        self.work = work
        self.onResult = onResult
        _currentWork = State(initialValue: work)
    }

    private var locale: Locale { Locale(identifier: appLanguage == "ko" ? "ko_KR" : "en_US") }

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = appLanguage == "ko" ? "EEEE, M월 d, yyyy" : "EEEE, MMMM d, yyyy"
        return f
    }

    private var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "h:mm a"
        return f
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Date card
                    HStack(spacing: 12) {
                        Circle()
                            .fill(currentWork.workColor.color)
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(Color.black, lineWidth: 1))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(dateFormatter.string(from: currentWork.date))
                                .font(.headline).fontWeight(.bold)
                            Text(currentWork.name)
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal, 16).padding(.top, 16)

                    // Info rows
                    VStack(spacing: 16) {
                        detailRow(icon: "clock", label: ls("Time", "시간"),
                                  value: "\(timeFormatter.string(from: currentWork.startTime)) ~ \(timeFormatter.string(from: currentWork.endTime))")
                        detailRow(icon: "stopwatch", label: ls("Regular Time", "근무 시간"),
                                  value: String(format: "%.1f\(ls("h", "시간"))", currentWork.totalWorkHours))
                        detailRow(icon: "cup.and.saucer", label: ls("Break Time", "휴식 시간"),
                                  value: String(format: "%.1f\(ls("h", "시간"))", currentWork.breakHours))
                        if currentWork.otHours > 0 {
                            detailRow(icon: "clock.badge.exclamationmark", label: ls("Overtime", "초과근무"),
                                      value: String(format: "%.1f\(ls("h", "시간")) (×%.1f)", currentWork.otHours, currentWork.otMultiplier))
                        }
                        detailRow(icon: "dollarsign.circle", label: ls("Hourly Wage", "기본 시급"),
                                  value: currentWork.formattedRate())
                    }
                    .padding(16)

                    Divider().padding(.horizontal, 16)

                    // Earnings
                    VStack(alignment: .leading, spacing: 8) {
                        Text(ls("Estimated Earnings", "예상 수입")).font(.headline).fontWeight(.bold)
                        Text(currentWork.formattedEarnings())
                            .font(.title).fontWeight(.bold).foregroundColor(.accentColor)
                    }
                    .padding(16)

                    Divider().padding(.horizontal, 16)

                    // Notes
                    VStack(alignment: .leading, spacing: 8) {
                        Text(ls("Notes", "메모")).font(.headline).fontWeight(.bold)
                        Text(currentWork.memo.isEmpty ? "-" : currentWork.memo)
                            .foregroundColor(currentWork.memo.isEmpty ? .secondary : .primary)
                    }
                    .padding(16)

                    Spacer(minLength: 80)
                }
            }
            .navigationTitle(ls("Work Details", "근무 상세"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.body)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 28, height: 28)
                            .clipShape(Circle())
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showEdit = true } label: {
                        Image(systemName: "pencil")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    onResult(.deleted)
                    dismiss()
                } label: {
                    HStack {
                        Image(systemName: "trash")
                        Text(ls("Remove Work", "근무 삭제")).fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color(.secondarySystemBackground))
                    .foregroundColor(Color(.label))
                    .cornerRadius(30)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }
                .background(Color(.systemBackground))
            }
        }
        .sheet(isPresented: $showEdit) {
            AddEditWorkView(date: currentWork.date, work: currentWork) { updated in
                currentWork = updated
                onResult(.updated(updated))
            }
        }
    }

    @ViewBuilder
    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .center, spacing: 16) {
            Image(systemName: icon)
                .imageScale(.medium)
                .foregroundColor(.secondary)
                .frame(width: 24, alignment: .center)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption).foregroundColor(.secondary)
                Text(value).font(.body).fontWeight(.medium)
            }
            Spacer()
        }
    }
}

// MARK: - Add / Edit Work View

struct AddEditWorkView: View {
    let existingWork: Work?
    let onSave: (Work) -> Void

    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss

    static func formatRate(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func parseRate(_ text: String) -> Double {
        Double(text.replacingOccurrences(of: ",", with: "")) ?? 0
    }

    @State private var workName: String
    @State private var workDate: Date
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var breakH: Int
    @State private var breakM: Int
    @State private var rate: String
    @State private var currency: WorkCurrency
    @State private var otH: Int
    @State private var otM: Int
    @State private var otMultiplier: String
    @State private var memo: String
    @State private var workColor: WorkColor?
    @State private var toastMessage: String? = nil
    @State private var showPresetPicker = false
    @State private var showBreakPicker = false
    @State private var showOTPicker = false
    @State private var showCurrencySheet = false
    @State private var keyboardReady: Bool = false
    private let timeZoneIdentifier: String = WorkSettingsStore.load().timeZoneIdentifier
    @FocusState private var isAnyFieldFocused: Bool

    init(date: Date, work: Work?, defaultName: String = "", onSave: @escaping (Work) -> Void) {
        existingWork = work
        self.onSave = onSave

        let cal = Calendar.current
        func makeTime(hour: Int) -> Date {
            var c = cal.dateComponents([.year, .month, .day], from: date)
            c.hour = hour; c.minute = 0
            return cal.date(from: c) ?? date
        }

        func splitHM(_ h: Double) -> (Int, Int) { (Int(h), Int((h - Double(Int(h))) * 60).clamped(to: 0 ... 59)) }

        if let s = work {
            _workName = State(initialValue: s.name)
            _workDate = State(initialValue: s.date)
            _startTime = State(initialValue: s.startTime)
            _endTime = State(initialValue: s.endTime)
            let bk = splitHM(s.breakHours); _breakH = State(initialValue: bk.0); _breakM = State(initialValue: bk.1)
            _rate = State(initialValue: s.rate > 0 ? Self.formatRate(s.rate) : "")
            _currency = State(initialValue: s.currency)
            let ot = splitHM(s.otHours); _otH = State(initialValue: ot.0); _otM = State(initialValue: ot.1)
            _otMultiplier = State(initialValue: String(format: "%g", s.otMultiplier))
            _memo = State(initialValue: s.memo)
            _workColor = State(initialValue: s.workColor as WorkColor?)
        } else {
            let defaults = WorkSettingsStore.load()
            _workName = State(initialValue: "")
            _workDate = State(initialValue: date)
            _startTime = State(initialValue: makeTime(hour: 9))
            _endTime = State(initialValue: makeTime(hour: 18))
            let bkHours = defaults.defaultBreakHours > 0 ? defaults.defaultBreakHours : 1.0
            let bk = splitHM(bkHours); _breakH = State(initialValue: bk.0); _breakM = State(initialValue: bk.1)
            let effectiveRate = defaults.defaultHourlyRate > 0 ? defaults.defaultHourlyRate : 10030
            _rate = State(initialValue: Self.formatRate(effectiveRate))
            _currency = State(initialValue: defaults.currency)
            _otH = State(initialValue: 0); _otM = State(initialValue: 0)
            _otMultiplier = State(initialValue: String(format: "%g", defaults.overtimeMultiplier))
            _memo = State(initialValue: "")
            _workColor = State(initialValue: nil)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 16) {
                        // MARK: Work Section

                        VStack(alignment: .leading, spacing: 10) {
                            // Load from Preset button
                            Button { showPresetPicker = true } label: {
                                HStack {
                                    Image(systemName: "square.and.arrow.down")
                                    Text(ls("Load from Work Preset", "근무 프리셋 불러오기"))
                                }
                                .font(.subheadline)
                                .foregroundColor(Color(.label))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(8)
                            }

                            // Name
                            outlinedField(label: ls("Name", "이름")) {
                                TextField(ls("", ""), text: $workName)
                                    .focused($isAnyFieldFocused)
                            }

                            // Color
                            outlinedField(label: ls("Color", "색상")) {
                                let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 6)
                                LazyVGrid(columns: columns, spacing: 12) {
                                    ForEach(WorkColor.allCases, id: \.self) { c in
                                        let isSelected = workColor == c
                                        Circle()
                                            .fill(c.color)
                                            .frame(height: 36)
                                            .overlay(isSelected ? Image(systemName: "paintbrush.pointed.fill").font(.system(size: 12, weight: .bold)).foregroundColor(Color(.systemBackground)) : nil)
                                            .onTapGesture { workColor = c }
                                    }
                                }
                            }
                        }

                        // MARK: Time Section

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                outlinedField(label: ls("Start Time", "시작 시간")) {
                                    DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden()
                                        .onChange(of: startTime) { newStart in
                                            if newStart >= endTime {
                                                endTime = Calendar.current.date(byAdding: .hour, value: 1, to: newStart) ?? newStart
                                            }
                                            clampTimeInputs()
                                        }
                                }
                                outlinedField(label: ls("End Time", "종료 시간")) {
                                    DatePicker("", selection: $endTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden()
                                        .onChange(of: endTime) { newVal in
                                            let minEnd = Calendar.current.date(byAdding: .minute, value: 1, to: startTime) ?? startTime
                                            if newVal <= startTime { endTime = minEnd }
                                            clampTimeInputs()
                                        }
                                }
                            }
                        }

                        // MARK: Hours Section

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .top, spacing: 12) {
                                outlinedField(label: ls("Break Time", "휴식 시간")) {
                                    Button { showBreakPicker = true } label: {
                                        HStack {
                                            Text(hmLabel(breakH, breakM)).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                                outlinedField(label: ls("Overtime", "초과근무 시간")) {
                                    Button { showOTPicker = true } label: {
                                        HStack {
                                            Text(hmLabel(otH, otM)).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                            }
                        }

                        // MARK: Hourly Wage Section

                        let baseRate = Self.parseRate(rate)
                        let multiplierVal = Double(otMultiplier) ?? 1.5
                        let overtimeWage = baseRate * multiplierVal
                        let fmtWage: (Double) -> String = { val in
                            let sym = currency.symbol
                            if val == Double(Int(val)) { return "\(sym)\(Int(val))" }
                            return String(format: "\(sym)%.2f", val)
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            // Row 1: currency picker + overtime multiplier
                            HStack(alignment: .top, spacing: 12) {
                                outlinedField(label: ls("Currency", "통화")) {
                                    Button { showCurrencySheet = true } label: {
                                        HStack {
                                            Text(currency.label).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                                outlinedField(label: ls("Overtime Multiplier", "초과 배율")) {
                                    TextField("1.5", text: $otMultiplier)
                                        .keyboardType(.decimalPad)
                                        .focused($isAnyFieldFocused)
                                }
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            // Row 2: hourly wage input + overtime wage display
                            HStack(alignment: .top, spacing: 12) {
                                outlinedInputField(label: ls("Hourly Wage", "시급")) {
                                    HStack(spacing: 4) {
                                        Text(currency.symbol).foregroundColor(.secondary)
                                        TextField("", text: $rate)
                                            .keyboardType(.decimalPad)
                                            .focused($isAnyFieldFocused)
                                            .onChange(of: rate) { newVal in
                                                let digits = newVal.replacingOccurrences(of: ",", with: "")
                                                if let num = Double(digits) {
                                                    let formatted = Self.formatRate(num)
                                                    if formatted != newVal { rate = formatted }
                                                }
                                            }
                                    }
                                }
                                outlinedInputField(label: ls("Overtime Hourly Wage", "초과근무 시급")) {
                                    HStack(spacing: 4) {
                                        Text(currency.symbol).foregroundColor(.secondary)
                                        Text(overtimeWage > 0 ? Self.formatRate(overtimeWage) : "-")
                                            .foregroundColor(overtimeWage > 0 ? .primary : .secondary)
                                    }
                                }
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }

                        // MARK: Notes

                        VStack(alignment: .leading, spacing: 10) {
                            Text(ls("Notes", "메모"))
                                .font(.subheadline).fontWeight(.semibold)
                            ZStack(alignment: .topLeading) {
                                RoundedRectangle(cornerRadius: 8).stroke(Color(.systemGray4), lineWidth: 1)
                                TextEditor(text: $memo)
                                    .frame(minHeight: 100).padding(8).scrollContentBackground(.hidden)
                                    .focused($isAnyFieldFocused)
                            }
                        }
                    }
                    .padding(.top, 16)
                    .padding(.bottom, 56)
                }
                .contentMargins(.horizontal, 16, for: .scrollContent)
                .scrollIndicators(.visible, axes: .vertical)

                // Toast
                if let msg = toastMessage {
                    Text(msg)
                        .font(.subheadline).foregroundColor(.white)
                        .padding(.horizontal, 20).padding(.vertical, 12)
                        .background(Color.black.opacity(0.75))
                        .cornerRadius(24)
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .animation(.easeInOut, value: msg)
                        .allowsHitTesting(false)
                }
            } // ZStack
            .navigationTitle(existingWork == nil ? ls("Add Work", "근무 추가") : ls("Edit Work", "근무 편집"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.body).fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 28, height: 28)
                            .clipShape(Circle())
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { saveWork() } label: {
                        Image(systemName: "checkmark")
                            .font(.body).fontWeight(.semibold)
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if isAnyFieldFocused {
                    VStack(spacing: 0) {
                        Divider()
                        HStack {
                            Spacer()
                            Button { isAnyFieldFocused = false } label: {
                                Text(ls("Done", "완료"))
                                    .font(.subheadline).fontWeight(.semibold)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background(Color.accentColor)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color(.systemBackground))
                    }
                    .overlay {
                        if !keyboardReady {
                            ProgressView()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(Color(.systemBackground).opacity(0.85))
                        }
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                keyboardReady = true
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                keyboardReady = false
            }
            .sheet(isPresented: $showPresetPicker) {
                PresetPickerSheet { preset in
                    applyPreset(preset)
                }
            }
            .sheet(isPresented: $showBreakPicker) {
                HMPickerSheet(title: ls("Break Time", "휴식 시간"), h: $breakH, m: $breakM, maxHours: maxAllowedHours)
            }
            .sheet(isPresented: $showOTPicker) {
                HMPickerSheet(title: ls("Overtime Hours", "초과근무 시간"), h: $otH, m: $otM, maxHours: maxAllowedHours)
            }
            .sheet(isPresented: $showCurrencySheet) {
                CurrencyPickerSheet(selected: $currency)
            }
        }
    }

    private var maxAllowedHours: Int {
        let duration = endTime.timeIntervalSince(startTime) / 3600
        return min(11, max(0, Int(duration)))
    }

    private func clampTimeInputs() {
        let maxH = maxAllowedHours
        let maxSec = maxH * 3600
        let breakSec = min(breakH * 3600 + breakM * 60, maxSec)
        breakH = breakSec / 3600; breakM = (breakSec % 3600) / 60
        let otSec = min(otH * 3600 + otM * 60, maxSec)
        otH = otSec / 3600; otM = (otSec % 3600) / 60
    }

    private func hmLabel(_ h: Int, _ m: Int) -> String {
        "\(h):\(String(format: "%02d", m))"
    }

    private func showToast(_ msg: String) {
        withAnimation { toastMessage = msg }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation { toastMessage = nil }
        }
    }

    private func applyPreset(_ preset: MyWork) {
        workName = preset.name
        workColor = preset.color
        let cal = Calendar.current
        func adjustTime(_ t: Date) -> Date {
            var c = cal.dateComponents([.hour, .minute], from: t)
            var d = cal.dateComponents([.year, .month, .day], from: workDate)
            d.hour = c.hour; d.minute = c.minute
            return cal.date(from: d) ?? t
        }
        startTime = adjustTime(preset.startTime)
        endTime = adjustTime(preset.endTime)
        breakH = Int(preset.breakHours); breakM = Int((preset.breakHours - Double(Int(preset.breakHours))) * 60)
        otH = Int(preset.overtimeHours); otM = Int((preset.overtimeHours - Double(Int(preset.overtimeHours))) * 60)
        rate = preset.rate > 0 ? Self.formatRate(preset.rate) : rate
        otMultiplier = String(format: "%g", preset.multiplier)
        currency = preset.currency
    }

    @ViewBuilder
    private func outlinedField<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundColor(.secondary)
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(.systemGray4), lineWidth: 1))
    }

    private func outlinedInputField<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 8).stroke(Color(.systemGray4), lineWidth: 1)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption).foregroundColor(.secondary)
                    .padding(.horizontal, 12).padding(.top, 8)
                content()
                    .padding(.horizontal, 12).padding(.bottom, 10)
            }
        }
    }

    private func saveWork() {
        if workName.trimmingCharacters(in: .whitespaces).isEmpty {
            showToast(ls("Please enter a name", "이름을 입력해주세요"))
            return
        }
        if workColor == nil {
            showToast(ls("Please select a color", "색상을 선택해주세요"))
            return
        }
        var entry = Work(
            date: workDate,
            name: workName,
            startTime: startTime,
            endTime: endTime,
            breakHours: Double(breakH) + Double(breakM) / 60,
            rate: Self.parseRate(rate),
            currency: currency,
            otHours: Double(otH) + Double(otM) / 60,
            otMultiplier: Double(otMultiplier) ?? 1.5,
            memo: memo,
            workColor: workColor ?? .green
        )
        if let existing = existingWork { entry.id = existing.id }
        onSave(entry)
        dismiss()
    }
}

// MARK: - HMPicker

struct HMPicker: View {
    @Binding var h: Int
    @Binding var m: Int
    var maxHours: Int = 11

    private let minuteSteps = Array(stride(from: 0, through: 30, by: 30))

    var body: some View {
        HStack(spacing: 0) {
            Picker("", selection: $h) {
                ForEach(0 ... max(0, maxHours), id: \.self) { hour in
                    Text("\(hour)").tag(hour)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)

            Text(":")
                .font(.title2).fontWeight(.semibold)

            Picker("", selection: Binding(
                get: { (m / 30) * 30 },
                set: { m = $0 }
            )) {
                ForEach(minuteSteps, id: \.self) { min in
                    Text(String(format: "%02d", min)).tag(min)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)
        }
        .onChange(of: h) { newH in
            if newH == maxHours { m = 0 }
        }
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

// MARK: - Preset Picker Sheet

struct PresetPickerSheet: View {
    let onSelect: (MyWork) -> Void
    @Environment(\.dismiss) private var dismiss
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    private let presets: [MyWork] = MyWorkStore.load()

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter(); f.timeStyle = .short; return f
    }()

    var body: some View {
        NavigationStack {
            Group {
                if presets.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "square.and.arrow.down")
                            .font(.system(size: 44)).foregroundColor(.secondary)
                        Text(ls("No presets saved", "저장된 프리셋이 없습니다"))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(presets) { preset in
                            Button {
                                onSelect(preset)
                                dismiss()
                            } label: {
                                HStack(spacing: 14) {
                                    Circle()
                                        .fill(preset.color.color)
                                        .frame(width: 32, height: 32)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(preset.name).font(.body).fontWeight(.semibold).foregroundColor(.primary)
                                        Text("\(timeFormatter.string(from: preset.startTime)) – \(timeFormatter.string(from: preset.endTime))")
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle(ls("Load Preset", "프리셋 불러오기"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.body).fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 28, height: 28)
                            .clipShape(Circle())
                    }
                }
            }
        }
    }
}

// MARK: - HMPickerSheet

struct HMPickerSheet: View {
    let title: String
    @Binding var h: Int
    @Binding var m: Int
    var maxHours: Int = 11
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack {
                HMPicker(h: $h, m: $m, maxHours: maxHours)
                    .frame(height: 200)
                    .padding()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.body).fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 28, height: 28)
                            .clipShape(Circle())
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "checkmark")
                            .font(.body).fontWeight(.semibold)
                    }
                }
            }
        }
        .presentationDetents([.medium])
        .interactiveDismissDisabled(true)
    }
}

#Preview {
    WorksCalendarView()
}
