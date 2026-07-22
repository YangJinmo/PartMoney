//
//  ContentView.swift
//  PartMoney
//
//  Created by Jmy on 7/17/26.
//

import SwiftUI

struct ContentView: View {
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @State private var selectedTab: Int = 1

    var body: some View {
        TabView(selection: $selectedTab) {
            WorkHomeView()
                .tabItem {
                    Label(ls("Home", "홈"), systemImage: "house")
                }
                .tag(0)

            WorksCalendarView()
                .tabItem {
                    Label(ls("Calendar", "캘린더"), systemImage: "calendar")
                }
                .tag(1)

            MyWorksView()
                .tabItem {
                    Label(ls("Presets", "근무 프리셋"), systemImage: "list.bullet.rectangle")
                }
                .tag(2)

            WorkEarningsView()
                .tabItem {
                    Label(ls("Pay", "급여"), systemImage: "dollarsign.circle")
                }
                .tag(3)

            NavigationStack { WorkSettingsView() }
                .tabItem {
                    Label(ls("Settings", "설정"), systemImage: "gearshape")
                }
                .tag(4)
        }
    }
}

// MARK: - Overview (Home) View

struct WorkHomeView: View {
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @State private var works: [Work] = WorkStore.load()

    private let cal = Calendar.current

    private var locale: Locale {
        Locale(identifier: appLanguage == "ko" ? "ko_KR" : "en_US")
    }

    private var todayWorks: [Work] {
        let today = cal.startOfDay(for: Date())
        return works
            .filter { cal.isDate($0.date, inSameDayAs: today) }
            .sorted { $0.startTime < $1.startTime }
    }

    private var thisWeekWorks: [Work] {
        let today = Date()
        guard let weekStart = cal.dateInterval(of: .weekOfYear, for: today)?.start else { return [] }
        let weekEnd = cal.date(byAdding: .day, value: 7, to: weekStart)!
        return works.filter { $0.date >= weekStart && $0.date < weekEnd }
    }

    private func totalHours(_ list: [Work]) -> Double { list.reduce(0) { $0 + $1.totalWorkHours } }
    private func totalOT(_ list: [Work]) -> Double { list.reduce(0) { $0 + $1.otHours } }
    private func totalPay(_ list: [Work]) -> Double { list.reduce(0) { $0 + $1.estimatedEarnings } }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = appLanguage == "ko" ? "a h:mm" : "h:mm a"
        return f.string(from: date)
    }

    private func hoursLabel(_ h: Double) -> String { fmtHours(h) }

    private func payLabel(_ list: [Work]) -> String {
        guard let first = list.first else { return "-" }
        let total = totalPay(list)
        if first.currency == .krw { return "₩\(Int(total))" }
        return String(format: "\(first.currency.symbol)%.2f", total)
    }

    private var todayHeader: String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = appLanguage == "ko" ? "M월 d일 EEEE" : "EEEE, MMMM d"
        return f.string(from: Date())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Today's Works
                    VStack(alignment: .leading, spacing: 0) {
                        Text(todayHeader)
                            .font(.subheadline).fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 8)

                        if todayWorks.isEmpty {
                            Text(ls("No works today", "오늘 근무 없음"))
                                .font(.subheadline).foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 20)
                        } else {
                            ForEach(todayWorks) { work in
                                HStack(spacing: 12) {
                                    Circle()
                                        .fill(work.workColor.color)
                                        .frame(width: 10, height: 10)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(timeString(work.startTime)) – \(timeString(work.endTime))")
                                            .font(.subheadline).fontWeight(.medium)
                                        Text(fmtHours(work.totalWorkHours) + " • " + work.name)
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption).foregroundColor(Color(.systemGray3))
                                }
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                Divider().padding(.leading, 38)
                            }
                        }
                    }
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal, 16)

                    // Today Stats
                    statsCard(
                        title: ls("Today", "오늘"),
                        hours: totalHours(todayWorks),
                        ot: totalOT(todayWorks),
                        pay: payLabel(todayWorks)
                    )

                    // This Week Stats
                    statsCard(
                        title: ls("This Week", "이번 주"),
                        hours: totalHours(thisWeekWorks),
                        ot: totalOT(thisWeekWorks),
                        pay: payLabel(thisWeekWorks)
                    )

                    Spacer(minLength: 80)
                }
                .padding(.top, 8)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(ls("Overview", "개요"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { works = WorkStore.load() } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func statsCard(title: String, hours: Double, ot: Double, pay: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.subheadline).fontWeight(.semibold).foregroundColor(.secondary)
            HStack(spacing: 0) {
                statItem(label: ls("Hours", "근무"), value: hoursLabel(hours))
                Divider().frame(height: 32)
                statItem(label: ls("Overtime", "초과"), value: hoursLabel(ot))
                Divider().frame(height: 32)
                statItem(label: ls("Est. Pay", "예상 급여"), value: pay)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func statItem(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 17, weight: .semibold))
            Text(label)
                .font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - My Works Model

struct MyWork: Identifiable, Codable {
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

enum MyWorkStore {
    private static let key = "myWorks.list"
    static func load() -> [MyWork] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([MyWork].self, from: data)
        else { return [] }
        return list
    }

    static func save(_ list: [MyWork]) {
        if let data = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

// MARK: - My Works View

struct MyWorksView: View {
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @State private var works: [MyWork] = MyWorkStore.load()
    @State private var addingWork = false
    @State private var editingWork: MyWork? = nil

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter(); f.timeStyle = .short; return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(ls("Work Presets", "근무 프리셋"))
                    .font(.title2).fontWeight(.bold)
                Spacer()
                Button { addingWork = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Color.accentColor)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)

            if works.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.system(size: 44)).foregroundColor(.secondary)
                    Text(ls("No work presets yet", "근무 프리셋이 없습니다"))
                        .font(.body).foregroundColor(.secondary)
                    Text(ls("Tap + to add your first work preset", "+ 버튼을 눌러 첫 근무 프리셋을 추가하세요"))
                        .font(.caption).foregroundColor(.secondary)
                }
                Spacer()
            } else {
                List {
                    ForEach(works) { work in
                        workRow(work)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .onTapGesture { editingWork = work }
                    }
                    .onDelete { offsets in
                        works.remove(atOffsets: offsets)
                        MyWorkStore.save(works)
                    }
                }
                .listStyle(.plain)
            }
        }
        .background(Color(.systemBackground))
        .sheet(isPresented: $addingWork) {
            MyWorkEditView(work: nil) { saved in
                works.append(saved)
                MyWorkStore.save(works)
            }
        }
        .sheet(item: $editingWork) { work in
            MyWorkEditView(work: work, onSave: { saved in
                if let idx = works.firstIndex(where: { $0.id == saved.id }) {
                    works[idx] = saved
                } else {
                    works.append(saved)
                }
                MyWorkStore.save(works)
            }, onDelete: {
                works.removeAll { $0.id == work.id }
                MyWorkStore.save(works)
            })
        }
    }

    @ViewBuilder
    private func workRow(_ work: MyWork) -> some View {
        let workHours = max(0, work.endTime.timeIntervalSince(work.startTime) / 3600 - work.breakHours)
        let earnings = workHours * work.rate + work.overtimeHours * work.rate * work.multiplier
        let hoursStr = fmtHours(workHours)
        let earningsStr: String = {
            guard work.rate > 0 else { return "" }
            let f = NumberFormatter()
            f.numberStyle = .decimal
            if work.currency == .krw {
                f.maximumFractionDigits = 0
                return work.currency.symbol + (f.string(from: NSNumber(value: Int(earnings))) ?? "\(Int(earnings))")
            }
            f.minimumFractionDigits = 2
            f.maximumFractionDigits = 2
            return work.currency.symbol + (f.string(from: NSNumber(value: earnings)) ?? String(format: "%.2f", earnings))
        }()

        return HStack(spacing: 14) {
            Circle()
                .fill(work.color.color)
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(work.name)
                    .font(.body).fontWeight(.semibold)
                Text("\(timeFormatter.string(from: work.startTime)) ~ \(timeFormatter.string(from: work.endTime))")
                    .font(.caption).foregroundColor(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(hoursStr)
                    .font(.subheadline).fontWeight(.semibold)
                if !earningsStr.isEmpty {
                    Text(earningsStr)
                        .font(.caption).foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }

    private func formatWorkRate(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(Int(value))"
    }
}

// MARK: - My Work Edit View

struct MyWorkEditView: View {
    let existingWork: MyWork?
    let onSave: (MyWork) -> Void
    var onDelete: (() -> Void)?

    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var color: WorkColor?
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var breakH: Int
    @State private var breakM: Int
    @State private var otH: Int
    @State private var otM: Int
    @State private var rate: String
    @State private var multiplier: String
    @State private var currency: WorkCurrency
    @State private var notes: String
    @State private var toastMessage: String? = nil
    @State private var showBreakPicker = false
    @State private var keyboardReady: Bool = false
    @State private var showOTPicker = false
    @State private var showCurrencySheet = false
    @FocusState private var isAnyFieldFocused: Bool

    init(work: MyWork?, onSave: @escaping (MyWork) -> Void, onDelete: (() -> Void)? = nil) {
        existingWork = work
        self.onSave = onSave
        self.onDelete = onDelete
        let cal = Calendar.current
        func makeTime(hour: Int) -> Date {
            cal.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        }
        func splitHM(_ h: Double) -> (Int, Int) { (Int(h), Int((h - Double(Int(h))) * 60).clamped(to: 0 ... 59)) }

        if let s = work {
            _name = State(initialValue: s.name)
            _color = State(initialValue: s.color as WorkColor?)
            _startTime = State(initialValue: s.startTime)
            _endTime = State(initialValue: s.endTime)
            let bk = splitHM(s.breakHours); _breakH = State(initialValue: bk.0); _breakM = State(initialValue: bk.1)
            let ot = splitHM(s.overtimeHours); _otH = State(initialValue: ot.0); _otM = State(initialValue: ot.1)
            _rate = State(initialValue: s.rate > 0 ? Self.fmtRate(s.rate) : "")
            _multiplier = State(initialValue: String(format: "%g", s.multiplier))
            _currency = State(initialValue: s.currency)
            _notes = State(initialValue: s.notes)
        } else {
            let defaults = WorkSettingsStore.load()
            _name = State(initialValue: "")
            _color = State(initialValue: nil)
            _startTime = State(initialValue: makeTime(hour: 9))
            _endTime = State(initialValue: makeTime(hour: 18))
            let bk = splitHM(defaults.defaultBreakHours); _breakH = State(initialValue: bk.0); _breakM = State(initialValue: bk.1)
            _otH = State(initialValue: 0); _otM = State(initialValue: 0)
            _rate = State(initialValue: Self.fmtRate(defaults.defaultHourlyRate > 0 ? defaults.defaultHourlyRate : 10030))
            _multiplier = State(initialValue: String(format: "%g", defaults.overtimeMultiplier))
            _currency = State(initialValue: defaults.currency)
            _notes = State(initialValue: "")
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 16) {
                        // MARK: Work

                        VStack(alignment: .leading, spacing: 10) {
                            outlinedInputField(label: ls("Name", "이름")) {
                                TextField(ls("", ""), text: $name)
                                    .focused($isAnyFieldFocused)
                            }
                            outlinedField(label: ls("Color", "색상")) {
                                let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 6)
                                LazyVGrid(columns: columns, spacing: 12) {
                                    ForEach(WorkColor.allCases, id: \.self) { c in
                                        let isSelected = color == c
                                        Circle()
                                            .fill(c.color)
                                            .frame(height: 36)
                                            .overlay(isSelected ? Image(systemName: "paintbrush.pointed.fill").font(.system(size: 12, weight: .bold)).foregroundColor(Color(.systemBackground)) : nil)
                                            .onTapGesture { color = c }
                                    }
                                }
                            }
                        }

                        // MARK: Time

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                outlinedInputField(label: ls("Start Time", "시작 시간")) {
                                    DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden()
                                        .onChange(of: startTime) { newVal in
                                            if newVal >= endTime {
                                                endTime = Calendar.current.date(byAdding: .hour, value: 1, to: newVal) ?? newVal
                                            }
                                            clampTimeInputs()
                                        }
                                }
                                outlinedInputField(label: ls("End Time", "종료 시간")) {
                                    DatePicker("", selection: $endTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden()
                                        .onChange(of: endTime) { newVal in
                                            let minEnd = Calendar.current.date(byAdding: .minute, value: 1, to: startTime) ?? startTime
                                            if newVal <= startTime { endTime = minEnd }
                                            clampTimeInputs()
                                        }
                                }
                            }
                            HStack(spacing: 12) {
                                outlinedInputField(label: ls("Break Time", "휴식 시간")) {
                                    Button { showBreakPicker = true } label: {
                                        HStack {
                                            Text(hmLabel(breakH, breakM)).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                                outlinedInputField(label: ls("Overtime", "초과근무")) {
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

                        // MARK: Hourly Wage

                        let baseRate = Self.fmtRateToDouble(rate)
                        let multiplierVal = Double(multiplier) ?? 1.5
                        let overtimeWage = baseRate * multiplierVal
                        let fmtWage: (Double) -> String = { val in
                            let sym = currency.symbol
                            if val == Double(Int(val)) { return "\(sym)\(Int(val))" }
                            return String(format: "\(sym)%.2f", val)
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            // Row 1: currency picker + overtime multiplier
                            HStack(alignment: .top, spacing: 12) {
                                outlinedInputField(label: ls("Currency", "통화")) {
                                    Button { showCurrencySheet = true } label: {
                                        HStack {
                                            Text(currency.label).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                                outlinedInputField(label: ls("Overtime Multiplier", "초과 배율")) {
                                    TextField("1.5", text: $multiplier)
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
                                        TextField("0", text: $rate)
                                            .keyboardType(.decimalPad)
                                            .focused($isAnyFieldFocused)
                                            .onChange(of: rate) { newVal in
                                                let digits = newVal.replacingOccurrences(of: ",", with: "")
                                                if let num = Double(digits) {
                                                    let formatted = Self.fmtRate(num)
                                                    if formatted != newVal { rate = formatted }
                                                }
                                            }
                                    }
                                }
                                outlinedInputField(label: ls("Overtime Hourly Wage", "초과근무 시급")) {
                                    HStack(spacing: 4) {
                                        Text(currency.symbol).foregroundColor(.secondary)
                                        Text(overtimeWage > 0 ? Self.fmtRate(overtimeWage) : "-")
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
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color(.systemGray4), lineWidth: 1)
                                TextEditor(text: $notes)
                                    .frame(minHeight: 100)
                                    .padding(8)
                                    .scrollContentBackground(.hidden)
                                    .focused($isAnyFieldFocused)
                            }
                        }
                        // Delete button (edit only)
                        if existingWork != nil {
                            Button {
                                onDelete?()
                                dismiss()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "trash")
                                    Text(ls("Delete Work Preset", "근무 프리셋 삭제"))
                                }
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(12)
                            }
                        }
                    }
                    .padding(.top, 16)
                    .padding(.bottom, 40)
                }
                .contentMargins(.horizontal, 16, for: .scrollContent)

                // Toast
                if let msg = toastMessage {
                    Text(msg)
                        .font(.subheadline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.black.opacity(0.75))
                        .cornerRadius(24)
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .animation(.easeInOut, value: msg)
                        .allowsHitTesting(false)
                }
            } // ZStack
            .navigationTitle(existingWork == nil ? ls("Add Work Preset", "근무 프리셋 추가") : ls("Edit Work Preset", "근무 프리셋 편집"))
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showBreakPicker) {
                HMPickerSheet(title: ls("Break Time", "휴식 시간"), h: $breakH, m: $breakM, maxHours: maxAllowedHours)
            }
            .sheet(isPresented: $showOTPicker) {
                HMPickerSheet(title: ls("Overtime Hours", "초과근무 시간"), h: $otH, m: $otM, maxHours: maxAllowedHours)
            }
            .sheet(isPresented: $showCurrencySheet) {
                CurrencyPickerSheet(selected: $currency)
            }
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
                    Button { save() } label: {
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

    private func save() {
        if name.trimmingCharacters(in: .whitespaces).isEmpty {
            showToast(ls("Please enter a name", "이름을 입력해주세요"))
            return
        }
        if color == nil {
            showToast(ls("Please select a color", "색상을 선택해주세요"))
            return
        }
        var entry = MyWork(
            name: name,
            startTime: startTime,
            endTime: endTime,
            breakHours: Double(breakH) + Double(breakM) / 60,
            overtimeHours: Double(otH) + Double(otM) / 60,
            rate: Double(rate.replacingOccurrences(of: ",", with: "")) ?? 0,
            multiplier: Double(multiplier) ?? 1.5,
            currency: currency,
            color: color ?? .green,
            notes: notes
        )
        if let existing = existingWork { entry.id = existing.id }
        onSave(entry)
        dismiss()
    }

    static func fmtRate(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private func formatRate(_ value: Double) -> String { Self.fmtRate(value) }
    static func fmtRateToDouble(_ text: String) -> Double {
        Double(text.replacingOccurrences(of: ",", with: "")) ?? 0
    }

    @ViewBuilder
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

    private func outlinedField<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundColor(.secondary)
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(.systemGray4), lineWidth: 1))
    }
}

struct WorkProtectionView: View {
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "shield.fill")
                .font(.system(size: 48)).foregroundColor(.accentColor)
            Text(ls("Leave", "휴가"))
                .font(.title2).fontWeight(.bold)
            Text(ls("Coming soon", "준비 중입니다"))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

// MARK: - Hours & Pay View

struct WorkEarningsView: View {
    enum Period: String, CaseIterable {
        case daily, weekly, monthly, yearly
        func label(_ lang: String) -> String {
            switch self {
            case .daily: return lang == "ko" ? "일간" : "Daily"
            case .weekly: return lang == "ko" ? "주간" : "Weekly"
            case .monthly: return lang == "ko" ? "월간" : "Monthly"
            case .yearly: return lang == "ko" ? "연간" : "Yearly"
            }
        }
    }

    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @State private var works: [Work] = WorkStore.load()
    @State private var period: Period = .monthly
    @State private var anchorDate: Date = Date()
    @State private var showDatePicker = false

    private let cal = Calendar.current

    private var locale: Locale {
        Locale(identifier: appLanguage == "ko" ? "ko_KR" : "en_US")
    }

    // MARK: Date Range

    private var dateRange: (start: Date, end: Date) {
        switch period {
        case .daily:
            let s = cal.startOfDay(for: anchorDate)
            let e = cal.date(byAdding: .day, value: 1, to: s)!
            return (s, e)
        case .weekly:
            let s = cal.dateInterval(of: .weekOfYear, for: anchorDate)?.start ?? anchorDate
            let e = cal.date(byAdding: .day, value: 7, to: s)!
            return (s, e)
        case .monthly:
            let comps = cal.dateComponents([.year, .month], from: anchorDate)
            let s = cal.date(from: comps)!
            let e = cal.date(byAdding: .month, value: 1, to: s)!
            return (s, e)
        case .yearly:
            let comps = cal.dateComponents([.year], from: anchorDate)
            let s = cal.date(from: comps)!
            let e = cal.date(byAdding: .year, value: 1, to: s)!
            return (s, e)
        }
    }

    private var rangeLabel: String {
        let (s, e) = dateRange
        let f = DateFormatter()
        f.locale = locale
        switch period {
        case .daily:
            f.dateFormat = appLanguage == "ko" ? "yyyy년 M월 d일" : "MMMM d, yyyy"
            return f.string(from: s)
        case .weekly:
            let end = cal.date(byAdding: .day, value: -1, to: e)!
            f.dateFormat = appLanguage == "ko" ? "M/d" : "MMM d"
            let ef = DateFormatter(); ef.locale = locale
            ef.dateFormat = appLanguage == "ko" ? "M/d" : "MMM d"
            return "\(f.string(from: s)) – \(ef.string(from: end))"
        case .monthly:
            f.dateFormat = appLanguage == "ko" ? "yyyy년 M월" : "MMMM yyyy"
            return f.string(from: s)
        case .yearly:
            f.dateFormat = "yyyy"
            return f.string(from: s)
        }
    }

    private func stepAnchor(by delta: Int) {
        switch period {
        case .daily: anchorDate = cal.date(byAdding: .day, value: delta, to: anchorDate)!
        case .weekly: anchorDate = cal.date(byAdding: .day, value: delta * 7, to: anchorDate)!
        case .monthly: anchorDate = cal.date(byAdding: .month, value: delta, to: anchorDate)!
        case .yearly: anchorDate = cal.date(byAdding: .year, value: delta, to: anchorDate)!
        }
    }

    // MARK: Data

    private var periodShifts: [Work] {
        let (s, e) = dateRange
        return works.filter { $0.date >= s && $0.date < e }
    }

    private var totalHours: Double { periodShifts.reduce(0) { $0 + $1.totalWorkHours } }
    private var regularHours: Double { periodShifts.reduce(0) { $0 + $1.regularHours } }
    private var otHours: Double { periodShifts.reduce(0) { $0 + $1.otHours } }
    private var totalPay: Double { periodShifts.reduce(0) { $0 + $1.estimatedEarnings } }
    private var regularPay: Double { periodShifts.reduce(0) { $0 + $1.regularHours * $1.rate } }
    private var otPay: Double { periodShifts.reduce(0) { $0 + $1.otHours * $1.rate * $1.otMultiplier } }

    private func payString(_ value: Double) -> String {
        guard let first = periodShifts.first else { return "-" }
        if first.currency == .krw { return "₩\(Int(value))" }
        return String(format: "\(first.currency.symbol)%.2f", value)
    }

    // MARK: Daily Breakdown

    private struct DayGroup: Identifiable {
        let id: Date
        let works: [Work]
        var hours: Double { works.reduce(0) { $0 + $1.totalWorkHours } }
        var pay: Double { works.reduce(0) { $0 + $1.estimatedEarnings } }
    }

    private var dailyGroups: [DayGroup] {
        let (s, e) = dateRange
        var map: [Date: [Work]] = [:]
        for sh in periodShifts {
            let day = cal.startOfDay(for: sh.date)
            map[day, default: []].append(sh)
        }
        return map.keys.sorted().map { DayGroup(id: $0, works: map[$0]!) }
            .filter { $0.id >= s && $0.id < e }
    }

    private func dayLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = appLanguage == "ko" ? "M/d (E)" : "EEE, MMM d"
        return f.string(from: date)
    }

    private func dayPayString(_ group: DayGroup) -> String {
        guard let first = group.works.first else { return "-" }
        if first.currency == .krw { return "₩\(Int(group.pay))" }
        return String(format: "\(first.currency.symbol)%.2f", group.pay)
    }

    // MARK: Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Period Selector
                    HStack(spacing: 0) {
                        ForEach(Period.allCases, id: \.self) { p in
                            Button { period = p } label: {
                                Text(p.label(appLanguage))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(period == p ? .white : .primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(period == p ? Color.accentColor : Color.clear)
                                    .cornerRadius(7)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(Color(.tertiarySystemBackground))
                    .cornerRadius(10)
                    .padding(.horizontal, 16)

                    // Date Range Navigator
                    HStack {
                        Button { stepAnchor(by: -1) } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.accentColor)
                                .frame(width: 36, height: 36)
                        }
                        Spacer()
                        Button { showDatePicker = true } label: {
                            VStack(spacing: 2) {
                                Text(rangeLabel)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.primary)
                                Text(ls("Tap to change", "날짜 변경"))
                                    .font(.caption2).foregroundColor(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        Button { stepAnchor(by: 1) } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.accentColor)
                                .frame(width: 36, height: 36)
                        }
                    }
                    .padding(.horizontal, 16)

                    // Summary Card
                    VStack(spacing: 16) {
                        // Hours row
                        HStack(spacing: 0) {
                            summaryStatItem(label: ls("Total Hours", "총 시간"), value: fmtHours(totalHours))
                            Divider().frame(height: 36)
                            summaryStatItem(label: ls("Regular", "정규"), value: fmtHours(regularHours))
                            Divider().frame(height: 36)
                            summaryStatItem(label: ls("Overtime", "초과"), value: fmtHours(otHours))
                        }
                        Divider()
                        // Pay row
                        VStack(alignment: .leading, spacing: 8) {
                            Text(ls("Estimated Pay", "예상 급여"))
                                .font(.subheadline).fontWeight(.semibold).foregroundColor(.secondary)
                            HStack {
                                Text(payString(totalPay))
                                    .font(.system(size: 24, weight: .bold))
                                Spacer()
                            }
                            HStack(spacing: 16) {
                                Label(
                                    title: { Text(ls("Regular", "정규") + ": " + payString(regularPay)).font(.caption).foregroundColor(.secondary) },
                                    icon: { Image(systemName: "circle.fill").font(.system(size: 7)).foregroundColor(.accentColor) }
                                )
                                Label(
                                    title: { Text(ls("Overtime", "초과") + ": " + payString(otPay)).font(.caption).foregroundColor(.secondary) },
                                    icon: { Image(systemName: "circle.fill").font(.system(size: 7)).foregroundColor(.orange) }
                                )
                            }
                        }
                    }
                    .padding(16)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal, 16)

                    // Daily Breakdown
                    if !dailyGroups.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(ls("Daily Breakdown", "일별 내역"))
                                .font(.subheadline).fontWeight(.semibold).foregroundColor(.secondary)
                                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 8)

                            ForEach(dailyGroups) { group in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(dayLabel(group.id))
                                            .font(.subheadline).fontWeight(.medium)
                                        Text(ls("\(group.works.count) work\(group.works.count == 1 ? "" : "s")",
                                                "\(group.works.count)개 근무"))
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text(fmtHours(group.hours))
                                            .font(.subheadline).fontWeight(.medium)
                                        Text(dayPayString(group))
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                }
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                Divider().padding(.leading, 16)
                            }
                            .padding(.bottom, 4)
                        }
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(12)
                        .padding(.horizontal, 16)
                    }

                    Spacer(minLength: 80)
                }
                .padding(.top, 8)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(ls("Hours & Pay", "시간 및 급여"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
            .onAppear { works = WorkStore.load() }
            .sheet(isPresented: $showDatePicker) {
                MonthYearPickerSheet(
                    anchorDate: $anchorDate,
                    period: period,
                    appLanguage: appLanguage,
                    isPresented: $showDatePicker
                )
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
        }
    }

    @ViewBuilder
    private func summaryStatItem(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 16, weight: .semibold))
            Text(label).font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Month Year Picker Sheet

private struct MonthYearPickerSheet: View {
    @Binding var anchorDate: Date
    let period: WorkEarningsView.Period
    let appLanguage: String
    @Binding var isPresented: Bool

    @State private var pickerYear: Int
    private let cal = Calendar.current
    private let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    private let monthsKo = ["1월", "2월", "3월", "4월", "5월", "6월", "7월", "8월", "9월", "10월", "11월", "12월"]

    init(anchorDate: Binding<Date>, period: WorkEarningsView.Period, appLanguage: String, isPresented: Binding<Bool>) {
        _anchorDate = anchorDate
        self.period = period
        self.appLanguage = appLanguage
        _isPresented = isPresented
        _pickerYear = State(initialValue: Calendar.current.component(.year, from: anchorDate.wrappedValue))
    }

    private var currentMonth: Int { cal.component(.month, from: anchorDate) }

    var body: some View {
        VStack(spacing: 24) {
            Text(period == .yearly
                ? (appLanguage == "ko" ? "연도 선택" : "Select Year")
                : (appLanguage == "ko" ? "월 및 연도 선택" : "Select Month & Year"))
                .font(.title2).fontWeight(.bold)
                .padding(.top, 24)

            // Year navigator
            HStack(spacing: 32) {
                Button { pickerYear -= 1 } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                }
                Text("\(pickerYear)")
                    .font(.system(size: 28, weight: .bold))
                    .frame(minWidth: 80, alignment: .center)
                Button { pickerYear += 1 } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                }
            }

            if period != .yearly {
                // 4x3 month grid
                let cols = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
                LazyVGrid(columns: cols, spacing: 10) {
                    ForEach(1 ... 12, id: \.self) { m in
                        let isSelected = (m == currentMonth && pickerYear == cal.component(.year, from: anchorDate))
                        Button {
                            var comps = DateComponents()
                            comps.year = pickerYear
                            comps.month = m
                            comps.day = 1
                            if let date = cal.date(from: comps) { anchorDate = date }
                            isPresented = false
                        } label: {
                            Text(appLanguage == "ko" ? monthsKo[m - 1] : months[m - 1])
                                .font(.system(size: 15, weight: isSelected ? .semibold : .regular))
                                .foregroundColor(isSelected ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(isSelected ? Color.accentColor : Color(.tertiarySystemBackground))
                                .cornerRadius(10)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)
            }

            if period == .yearly {
                Button {
                    var comps = DateComponents()
                    comps.year = pickerYear; comps.month = 1; comps.day = 1
                    if let date = cal.date(from: comps) { anchorDate = date }
                    isPresented = false
                } label: {
                    Text(appLanguage == "ko" ? "확인" : "Done")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.accentColor).cornerRadius(12)
                }
                .padding(.horizontal, 24)
            }

            Button {
                isPresented = false
            } label: {
                Text(appLanguage == "ko" ? "취소" : "Cancel")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.accentColor)
            }
            .padding(.bottom, 16)
        }
        .background(Color(.systemBackground))
    }
}

#Preview {
    ContentView()
}
