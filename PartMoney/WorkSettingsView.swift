//
//  WorkSettingsView.swift
//  PartMoney
//
//  Created by Jmy on 7/17/26.
//

import SwiftUI

// MARK: - Settings Model

enum PayCycle: String, Codable, CaseIterable {
    case weekly = "Weekly"
    case fortnightly = "Fortnightly"
    case monthly = "Monthly"

    var localizedKo: String {
        switch self {
        case .weekly: return "주간"
        case .fortnightly: return "격주"
        case .monthly: return "월간"
        }
    }
}

struct WorkSettings: Codable {
    var defaultHourlyRate: Double = 10030
    var defaultBreakHours: Double = 1.0
    var overtimeMultiplier: Double = 1.5
    var currency: WorkCurrency = .krw
    var country: String = "Korea"
    var enableNotifications: Bool = false
    var reminderMinutes: Int = 60
    var enablePaydayTracking: Bool = false
    var payCycle: PayCycle = .monthly
    var paydayDayOfWeek: Int = 4 // 0=월 … 6=일, default 금(4)
    var paydayReminder: Bool = false
    var weekStartsOnSunday: Bool = true
    var timeZoneIdentifier: String = TimeZone.current.identifier
}

enum WorkSettingsStore {
    private static let key = "worksLog.settings"

    static func load() -> WorkSettings {
        guard let data = UserDefaults.standard.data(forKey: key),
              let s = try? JSONDecoder().decode(WorkSettings.self, from: data)
        else { return WorkSettings() }
        return s
    }

    static func save(_ s: WorkSettings) {
        if let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func reset() {
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: "worksLog.works")
    }
}

// MARK: - Country List

private let allCountries = [
    "Australia", "United States", "United Kingdom", "Canada",
    "New Zealand", "Germany", "France", "Japan", "India",
    "Singapore", "Korea", "Brazil", "Philippines", "Turkey",
    "Vietnam", "Sweden", "Israel",
]

// MARK: - Settings View

struct WorkSettingsView: View {
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @AppStorage("appTintColor") private var tintRaw: String = WorkColor.green.rawValue
    @State private var settings: WorkSettings = WorkSettingsStore.load()
    @FocusState private var isAnyFieldFocused: Bool

    @State private var rateInput: String = ""
    @State private var breakH: Int = 0
    @State private var breakM: Int = 0
    @State private var otMultiplierInput: String = ""
    @State private var showResetConfirm = false
    @State private var savedToast = false
    @State private var showCurrencyPicker = false
    @State private var showCountryPicker = false
    @State private var showTimeZonePicker = false
    @State private var showBreakPicker = false

    private let reminderOptions: [(label: String, minutes: Int)] = [
        ("15m", 15), ("30m", 30), ("1h", 60), ("2h", 120),
    ]
    private var weekdays: [String] {
        appLanguage == "ko"
            ? ["월", "화", "수", "목", "금", "토", "일"]
            : ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // MARK: Appearance

                settingsSection(icon: "paintpalette", title: ls("Appearance", "외관")) {
                    settingsCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(ls("Theme Color", "테마 색상"))
                                .font(.subheadline).foregroundColor(.secondary)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 10) {
                                ForEach(WorkColor.allCases, id: \.self) { tc in
                                    let isSelected = tintRaw == tc.rawValue
                                    Button {
                                        tintRaw = tc.rawValue
                                    } label: {
                                        Circle()
                                            .fill(tc.color)
                                            .frame(width: 44, height: 44)
                                            .overlay(isSelected ? Image(systemName: "paintbrush.pointed.fill").font(.system(size: 12, weight: .bold)).foregroundColor(Color(.systemBackground)) : nil)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }

                // MARK: Language

                settingsSection(icon: "globe", title: ls("Language", "언어")) {
                    settingsCard {
                        HStack(spacing: 12) {
                            chipButton(label: "English", isSelected: appLanguage == "en") {
                                appLanguage = "en"
                            }
                            chipButton(label: "한국어", isSelected: appLanguage == "ko") {
                                appLanguage = "ko"
                            }
                        }
                    }
                }

                // MARK: Calendar

                settingsSection(icon: "calendar", title: ls("Calendar", "캘린더")) {
                    settingsCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(ls("Week Starts On", "주 시작 요일"))
                                .font(.subheadline).foregroundColor(.secondary)
                            HStack(spacing: 12) {
                                chipButton(
                                    label: ls("Sun – Sat", "일 – 토"),
                                    isSelected: settings.weekStartsOnSunday
                                ) { settings.weekStartsOnSunday = true; WorkSettingsStore.save(settings) }
                                chipButton(
                                    label: ls("Mon – Sun", "월 – 일"),
                                    isSelected: !settings.weekStartsOnSunday
                                ) { settings.weekStartsOnSunday = false; WorkSettingsStore.save(settings) }
                            }
                        }
                    }
                }

                // MARK: Pay Settings

                settingsSection(icon: "dollarsign", title: ls("Wage", "급여")) {
                    VStack(spacing: 12) {
                        outlinedInputField(label: ls("Default Hourly Wage", "기본 시급")) {
                            HStack(spacing: 4) {
                                Text(settings.currency.symbol).foregroundColor(.secondary)
                                TextField("0", text: $rateInput)
                                    .keyboardType(.decimalPad)
                                    .focused($isAnyFieldFocused)
                                    .onChange(of: rateInput) { newVal in
                                        let digits = newVal.replacingOccurrences(of: ",", with: "")
                                        if let num = Double(digits) {
                                            let formatter = NumberFormatter()
                                            formatter.numberStyle = .decimal
                                            rateInput = formatter.string(from: NSNumber(value: num)) ?? digits
                                        } else {
                                            rateInput = digits
                                        }
                                    }
                            }
                        }
                        outlinedInputField(label: ls("Default Break Time", "기본 휴식 시간")) {
                            Button { showBreakPicker = true } label: {
                                HStack {
                                    Text(hmLabel(breakH, breakM)).foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                }
                            }
                        }
                        outlinedInputField(label: ls("Default Overtime Multiplier", "기본 초과근무 배율")) {
                            TextField("1.5", text: $otMultiplierInput).keyboardType(.decimalPad).focused($isAnyFieldFocused)
                        }

                        // Currency
                        settingsCard {
                            Button { showCurrencyPicker = true } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ls("Currency", "통화"))
                                            .font(.subheadline).foregroundColor(.secondary)
                                        Text(settings.currency.label)
                                            .font(.body).fontWeight(.semibold)
                                            .foregroundColor(.primary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption).foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }

                // MARK: Notifications

                settingsSection(icon: "bell", title: ls("Notifications", "알림")) {
                    VStack(spacing: 12) {
                        settingsCard {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ls("Enable Notifications", "알림 활성화")).font(.body)
                                    Text(ls("Receive work reminders and alerts", "근무 리마인더 및 알림 수신"))
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Toggle("", isOn: $settings.enableNotifications).labelsHidden()
                            }
                        }

                        settingsCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(ls("Reminder Before Work", "근무 전 리마인더")).font(.body)
                                HStack(spacing: 10) {
                                    ForEach(reminderOptions, id: \.minutes) { opt in
                                        chipButton(label: opt.label,
                                                   isSelected: settings.reminderMinutes == opt.minutes) {
                                            settings.reminderMinutes = opt.minutes
                                        }
                                    }
                                }
                            }
                        }
                        .opacity(settings.enableNotifications ? 1 : 0.4)
                        .disabled(!settings.enableNotifications)
                    }
                }

                // MARK: Holidays

                settingsSection(icon: "calendar.badge.exclamationmark", title: ls("Holidays", "공휴일")) {
                    settingsCard {
                        Button { showCountryPicker = true } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ls("Country", "국가"))
                                        .font(.subheadline).foregroundColor(.secondary)
                                    Text(settings.country)
                                        .font(.body).fontWeight(.semibold)
                                        .foregroundColor(.primary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                }

                // MARK: Timezone

                settingsSection(icon: "globe.badge.clock", title: ls("Timezone", "시간대")) {
                    settingsCard {
                        Button { showTimeZonePicker = true } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ls("Time Zone", "시간대"))
                                        .font(.subheadline).foregroundColor(.secondary)
                                    Text(settings.timeZoneIdentifier)
                                        .font(.body).fontWeight(.semibold)
                                        .foregroundColor(.primary)
                                    if let tz = TimeZone(identifier: settings.timeZoneIdentifier) {
                                        let offset = tz.secondsFromGMT() / 3600
                                        let sign = offset >= 0 ? "+" : ""
                                        Text("UTC\(sign)\(offset)")
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                }

                // MARK: Payday Schedule

                settingsSection(icon: "dollarsign", title: ls("Payday Schedule", "급여일 일정")) {
                    VStack(spacing: 12) {
                        // Enable toggle
                        settingsCard {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ls("Enable Payday Tracking", "급여일 추적 활성화")).font(.body)
                                    Text(ls("Show 💰 markers on your calendar", "캘린더에 💰 표시"))
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Toggle("", isOn: $settings.enablePaydayTracking).labelsHidden()
                            }
                        }

                        VStack(spacing: 12) {
                            // Pay Cycle
                            settingsCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text(ls("Pay Cycle", "급여 주기")).font(.body)
                                    HStack(spacing: 10) {
                                        ForEach(PayCycle.allCases, id: \.self) { cycle in
                                            chipButton(label: ls(cycle.rawValue, cycle.localizedKo),
                                                       isSelected: settings.payCycle == cycle) {
                                                settings.payCycle = cycle
                                            }
                                        }
                                    }
                                }
                            }

                            // Day of Week (only for weekly/fortnightly)
                            if settings.payCycle != .monthly {
                                settingsCard {
                                    VStack(alignment: .leading, spacing: 12) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(ls("Day of Week", "요일")).font(.body)
                                            Text(ls("Payday falls every \(fullWeekdayEn(settings.paydayDayOfWeek))",
                                                    "급여일: 매주 \(fullWeekdayKo(settings.paydayDayOfWeek))"))
                                                .font(.caption).foregroundColor(.secondary)
                                        }
                                        HStack(spacing: 8) {
                                            ForEach(0 ..< 7) { idx in
                                                chipButton(label: weekdays[idx],
                                                           isSelected: settings.paydayDayOfWeek == idx) {
                                                    settings.paydayDayOfWeek = idx
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Payday Reminder
                            settingsCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ls("Payday Reminder", "급여일 알림")).font(.body)
                                        Text(ls("Notify me at 8:00 AM on payday", "급여일 오전 8시에 알림"))
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Toggle("", isOn: $settings.paydayReminder).labelsHidden()
                                }
                            }
                        }
                        .opacity(settings.enablePaydayTracking ? 1 : 0.4)
                        .disabled(!settings.enablePaydayTracking)
                    }
                }

                // Save Button
                Button { saveSettings() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.down")
                        Text(ls("Save Settings", "설정 저장")).fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.accentColor.opacity(0.2))
                    .foregroundColor(.accentColor)
                    .cornerRadius(30)
                }
                .overlay(
                    savedToast ?
                        AnyView(
                            Text(ls("Saved ✓", "저장됨 ✓"))
                                .font(.caption).fontWeight(.semibold)
                                .foregroundColor(.white)
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .background(Color.black.opacity(0.7))
                                .cornerRadius(20)
                                .transition(.opacity)
                        ) : AnyView(EmptyView()),
                    alignment: .center
                )

                // MARK: Data Management

                settingsSection(icon: "trash", title: ls("Data Management", "데이터 관리")) {
                    Button { showResetConfirm = true } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.counterclockwise")
                            Text(ls("Reset All Data (Clean Slate)", "모든 데이터 초기화")).fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .foregroundColor(.red)
                        .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.red, lineWidth: 1))
                        .cornerRadius(30)
                    }
                }

                // Version info
                VStack(spacing: 4) {
                    Text("WorksLog").font(.body).fontWeight(.bold)
                    Text("Version \(appVersion)").font(.caption).foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            }
            .padding(16)
            .padding(.bottom, 100)
        }
        .navigationTitle(ls("Settings", "설정"))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button {
                    isAnyFieldFocused = false
                } label: {
                    Text(ls("Done", "완료"))
                        .font(.subheadline).fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(Color.accentColor)
                        .clipShape(Capsule())
                }
            }
        }
        .onAppear { loadInputs() }
        .alert(ls("Delete all data?", "모든 데이터를 삭제하시겠습니까?"),
               isPresented: $showResetConfirm) {
            Button(ls("Delete All", "모두 삭제"), role: .destructive) {
                WorkSettingsStore.reset()
                settings = WorkSettings()
                loadInputs()
            }
            Button(ls("Cancel", "취소"), role: .cancel) {}
        } message: {
            Text(ls("This action cannot be undone.", "이 작업은 되돌릴 수 없습니다."))
        }
        .sheet(isPresented: $showCurrencyPicker) {
            CurrencyPickerSheet(selected: $settings.currency)
        }
        .sheet(isPresented: $showCountryPicker) {
            CountryPickerSheet(selected: $settings.country)
        }
        .sheet(isPresented: $showTimeZonePicker) {
            TimeZonePickerSheet(selected: $settings.timeZoneIdentifier) {
                WorkSettingsStore.save(settings)
            }
        }
        .sheet(isPresented: $showBreakPicker) {
            HMPickerSheet(title: ls("Default Break Time", "기본 휴식 시간"), h: $breakH, m: $breakM)
        }
    }

    // MARK: Helpers

    private func hmLabel(_ h: Int, _ m: Int) -> String {
        "\(h):\(String(format: "%02d", m))"
    }

    private func loadInputs() {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        rateInput = formatter.string(from: NSNumber(value: settings.defaultHourlyRate)) ?? String(format: "%g", settings.defaultHourlyRate)
        breakH = Int(settings.defaultBreakHours)
        breakM = Int((settings.defaultBreakHours - Double(Int(settings.defaultBreakHours))) * 60)
        otMultiplierInput = String(format: "%g", settings.overtimeMultiplier)
    }

    private func saveSettings() {
        settings.defaultHourlyRate = Double(rateInput.replacingOccurrences(of: ",", with: "")) ?? 0
        settings.defaultBreakHours = Double(breakH) + Double(breakM) / 60
        settings.overtimeMultiplier = Double(otMultiplierInput) ?? 1.5
        WorkSettingsStore.save(settings)
        withAnimation { savedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation { savedToast = false }
        }
    }

    private func fullWeekdayEn(_ idx: Int) -> String {
        let names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        return names[safe: idx] ?? "Friday"
    }

    private func fullWeekdayKo(_ idx: Int) -> String {
        let names = ["월요일", "화요일", "수요일", "목요일", "금요일", "토요일", "일요일"]
        return names[safe: idx] ?? "금요일"
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    // MARK: UI Components

    @ViewBuilder
    private func settingsSection<Content: View>(
        icon: String, title: String, @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon).imageScale(.small).foregroundColor(.accentColor)
                Text(title).font(.headline).fontWeight(.bold).foregroundColor(.accentColor)
            }
            content()
        }
    }

    @ViewBuilder
    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground))
            .cornerRadius(12)
    }

    @ViewBuilder
    private func outlinedInputField<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundColor(.secondary)
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(.systemGray4), lineWidth: 1))
    }

    @ViewBuilder
    private func chipButton(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Text(label)
            .font(.subheadline)
            .fontWeight(.bold)
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(isSelected ? Color.clear : Color.secondary)
                    )
            )
            .foregroundColor(Color(.systemBackground))
            .onTapGesture { action() }
    }
}

// MARK: - Currency Picker Sheet

struct CurrencyPickerSheet: View {
    @Binding var selected: WorkCurrency
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(WorkCurrency.allCases, id: \.self) { c in
                    Button {
                        selected = c
                        dismiss()
                    } label: {
                        HStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .stroke(selected == c ? Color.accentColor : Color(.systemGray4), lineWidth: 2)
                                    .frame(width: 22, height: 22)
                                if selected == c {
                                    Circle().fill(Color.accentColor).frame(width: 12, height: 12)
                                }
                            }
                            Text(c.label).foregroundColor(.primary)
                        }
                    }
                    .listRowBackground(Color(.systemBackground))
                }
            }
            .listStyle(.plain)
            .navigationTitle(ls("Select Currency", "통화 선택"))
            .navigationBarTitleDisplayMode(.large)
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

// MARK: - Country Picker Sheet

struct CountryPickerSheet: View {
    @Binding var selected: String
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(allCountries, id: \.self) { country in
                    Button {
                        selected = country
                        dismiss()
                    } label: {
                        HStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .stroke(selected == country ? Color.accentColor : Color(.systemGray4), lineWidth: 2)
                                    .frame(width: 22, height: 22)
                                if selected == country {
                                    Circle().fill(Color.accentColor).frame(width: 12, height: 12)
                                }
                            }
                            Text(country).foregroundColor(.primary)
                        }
                    }
                    .listRowBackground(Color(.systemBackground))
                }
            }
            .listStyle(.plain)
            .navigationTitle(ls("Select Country", "국가 선택"))
            .navigationBarTitleDisplayMode(.large)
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

// MARK: - TimeZone Picker Sheet

struct TimeZonePickerSheet: View {
    @Binding var selected: String
    var onSelect: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @State private var searchText: String = ""

    private var allIdentifiers: [String] { TimeZone.knownTimeZoneIdentifiers.sorted() }

    private var filtered: [String] {
        searchText.isEmpty ? allIdentifiers
            : allIdentifiers.filter { $0.localizedCaseInsensitiveContains(searchText) }
    }

    private func utcOffset(for id: String) -> String {
        guard let tz = TimeZone(identifier: id) else { return "" }
        let seconds = tz.secondsFromGMT()
        let h = abs(seconds) / 3600
        let m = (abs(seconds) % 3600) / 60
        let sign = seconds >= 0 ? "+" : "-"
        return m == 0 ? "UTC\(sign)\(h)" : String(format: "UTC\(sign)%d:%02d", h, m)
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered, id: \.self) { id in
                    Button {
                        selected = id
                        onSelect?()
                        dismiss()
                    } label: {
                        HStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .stroke(selected == id ? Color.accentColor : Color(.systemGray4), lineWidth: 2)
                                    .frame(width: 22, height: 22)
                                if selected == id {
                                    Circle().fill(Color.accentColor).frame(width: 12, height: 12)
                                }
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(id).foregroundColor(.primary)
                                Text(utcOffset(for: id))
                                    .font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                    .listRowBackground(Color(.systemBackground))
                }
            }
            .listStyle(.plain)
            .searchable(text: $searchText, prompt: ls("Search timezone", "시간대 검색"))
            .navigationTitle(ls("Select Timezone", "시간대 선택"))
            .navigationBarTitleDisplayMode(.large)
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

// MARK: - Array safe subscript

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

#Preview {
    NavigationStack { WorkSettingsView() }
}
