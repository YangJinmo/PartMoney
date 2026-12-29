//
//  WorkSettingsView.swift
//  PartMoney
//

import SwiftUI

struct WorkSettingsView: View {
    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @AppStorage(UserDefaultsKey.tintColor) private var tintRaw: String = WorkColor.green.rawValue
    @AppStorage(UserDefaultsKey.appearance) private var appearanceRaw: String = AppAppearance.default.rawValue
    @AppStorage(UserDefaultsKey.matchIconToTheme) private var matchIconToTheme = false
    @StateObject private var viewModel: WorkSettingsViewModel
    @StateObject private var purchaseViewModel: PaywallViewModel
    @FocusState private var isAnyFieldFocused: Bool
    private let container: AppDIContainer

    @State private var showResetSheet = false
    @State private var showCurrencyPicker = false
    @State private var showTimeZonePicker = false
    @State private var showBreakPicker = false
    @State private var showPaywall = false
    @State private var showIconPaywall = false
    @State private var iconRevision = 0

    init(container: AppDIContainer) {
        self.container = container
        _viewModel = StateObject(wrappedValue: container.makeWorkSettingsViewModel())
        _purchaseViewModel = StateObject(wrappedValue: container.makePaywallViewModel())
    }

    /// Standard UITabBar height (excluding the home-indicator safe area).
    private static let tabBarHeight: CGFloat = 49

    private let reminderOptions: [(label: String, minutes: Int)] = [
        ("15m", 15), ("30m", 30), ("1h", 60), ("2h", 120),
    ]
    private var weekdays: [String] {
        appLanguage == "ko"
            ? ["월", "화", "수", "목", "금", "토", "일"]
            : ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(ls("Settings", "설정"))
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                // MARK: Appearance

                settingsSection(icon: "paintpalette", title: ls("Appearance", "외관")) {
                    settingsCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(ls("Screen Mode", "화면 모드"))
                                .font(.subheadline).foregroundColor(.secondary)
                            HStack(spacing: 8) {
                                ForEach(AppAppearance.allCases, id: \.self) { mode in
                                    chipButton(label: mode.label,
                                               isSelected: AppAppearance(storedValue: appearanceRaw) == mode) {
                                        appearanceRaw = mode.rawValue
                                    }
                                }
                            }
                            Divider().padding(.vertical, 4)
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
                            if container.themeIconUseCase.isSupported {
                                Divider()
                                Toggle(isOn: $matchIconToTheme) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ls("Match App Icon to Theme", "앱 아이콘도 테마 색에 맞추기"))
                                            .font(.subheadline)
                                        Text(ls("The icon changes only when you tap Apply.",
                                                "적용 버튼을 눌러야 아이콘이 바뀝니다."))
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                }
                                iconPreview
                                applyIconButton
                            }
                        }
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: matchIconToTheme)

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
                                    isSelected: viewModel.settings.weekStartsOnSunday
                                ) { viewModel.setWeekStartsOnSunday(true) }
                                chipButton(
                                    label: ls("Mon – Sun", "월 – 일"),
                                    isSelected: !viewModel.settings.weekStartsOnSunday
                                ) { viewModel.setWeekStartsOnSunday(false) }
                            }
                        }
                    }
                }

                // MARK: Pay Settings

                settingsSection(icon: "dollarsign", title: ls("Wage", "급여")) {
                    VStack(spacing: 12) {
                        outlinedInputField(label: ls("Default Hourly Wage", "기본 시급")) {
                            HStack(spacing: 4) {
                                Text(viewModel.settings.currency.symbol).foregroundColor(.secondary)
                                TextField("0", text: $viewModel.rateInput)
                                    .keyboardType(.decimalPad)
                                    .focused($isAnyFieldFocused)
                                    .onChange(of: viewModel.rateInput) { newVal in
                                        let digits = newVal.replacingOccurrences(of: ",", with: "")
                                        if let num = Double(digits) {
                                            viewModel.rateInput = formatDecimalInput(num)
                                        } else {
                                            viewModel.rateInput = digits
                                        }
                                    }
                            }
                        }
                        outlinedInputField(label: ls("Default Break Time", "기본 휴식 시간")) {
                            Button { showBreakPicker = true } label: {
                                HStack {
                                    Text(hmLabel(viewModel.breakH, viewModel.breakM)).foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                }
                            }
                        }
                        outlinedInputField(label: ls("Default Overtime Multiplier", "기본 초과근무 배율")) {
                            TextField("1.5", text: $viewModel.otMultiplierInput).keyboardType(.decimalPad).focused($isAnyFieldFocused)
                        }

                        // Currency
                        settingsCard {
                            Button { showCurrencyPicker = true } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ls("Currency", "통화"))
                                            .font(.subheadline).foregroundColor(.secondary)
                                        Text(viewModel.settings.currency.label)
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
                                Toggle("", isOn: Binding(
                                    get: { viewModel.settings.enableNotifications },
                                    set: { viewModel.setEnableNotifications($0) }
                                )).labelsHidden()
                            }
                        }

                        settingsCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(ls("Reminder Before Work", "근무 전 리마인더")).font(.body)
                                HStack(spacing: 10) {
                                    ForEach(reminderOptions, id: \.minutes) { opt in
                                        chipButton(label: opt.label,
                                                   isSelected: viewModel.settings.reminderMinutes == opt.minutes) {
                                            viewModel.settings.reminderMinutes = opt.minutes
                                        }
                                    }
                                }
                            }
                        }
                        .opacity(viewModel.settings.enableNotifications ? 1 : 0.4)
                        .disabled(!viewModel.settings.enableNotifications)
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
                                    Text(viewModel.settings.timeZoneIdentifier)
                                        .font(.body).fontWeight(.semibold)
                                        .foregroundColor(.primary)
                                    if let tz = TimeZone(identifier: viewModel.settings.timeZoneIdentifier) {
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

                // MARK: Pay Rules

                settingsSection(icon: "moon.stars", title: ls("Pay Rules", "수당 규칙")) {
                    settingsCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ls("Workplace has 5+ employees", "5인 이상 사업장")).font(.body)
                                Text(ls("Adds the 50% night premium (10 PM–6 AM) to your earnings estimate",
                                        "오후 10시~오전 6시 근무에 붙는 야간 가산 50%를 예상 급여에 보여줘요"))
                                    .font(.caption).foregroundColor(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: $viewModel.settings.nightPremiumEnabled).labelsHidden()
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
                                Toggle("", isOn: $viewModel.settings.enablePaydayTracking).labelsHidden()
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
                                                       isSelected: viewModel.settings.payCycle == cycle) {
                                                viewModel.settings.payCycle = cycle
                                            }
                                        }
                                    }
                                }
                            }

                            // Day of Week (only for weekly/fortnightly)
                            if viewModel.settings.payCycle != .monthly {
                                settingsCard {
                                    VStack(alignment: .leading, spacing: 12) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(ls("Day of Week", "요일")).font(.body)
                                            Text(ls("Payday falls every \(fullWeekdayEn(viewModel.settings.paydayDayOfWeek))",
                                                    "급여일: 매주 \(fullWeekdayKo(viewModel.settings.paydayDayOfWeek))"))
                                                .font(.caption).foregroundColor(.secondary)
                                        }
                                        HStack(spacing: 8) {
                                            ForEach(0 ..< 7) { idx in
                                                chipButton(label: weekdays[idx],
                                                           isSelected: viewModel.settings.paydayDayOfWeek == idx) {
                                                    viewModel.settings.paydayDayOfWeek = idx
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Day of Month (monthly only)
                            if viewModel.settings.payCycle == .monthly {
                                settingsCard {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(ls("Day of Month", "매월 급여일")).font(.body)
                                            Text(ls("Payday falls on day \(viewModel.settings.paydayDayOfMonth) of each month",
                                                    "매월 \(viewModel.settings.paydayDayOfMonth)일"))
                                                .font(.caption).foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        Stepper(
                                            "",
                                            value: $viewModel.settings.paydayDayOfMonth,
                                            in: 1 ... 28
                                        )
                                        .labelsHidden()
                                        .fixedSize()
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
                                    Toggle("", isOn: $viewModel.settings.paydayReminder).labelsHidden()
                                }
                            }
                        }
                        .opacity(viewModel.settings.enablePaydayTracking ? 1 : 0.4)
                        .disabled(!viewModel.settings.enablePaydayTracking)
                    }
                }

                // Save Button
                Button { viewModel.saveSettings() } label: {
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
                    viewModel.savedToast ?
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

                // MARK: Purchase

                if container.purchasesEnabled {
                    settingsSection(icon: "star", title: ls("Purchase", "구매")) {
                        purchaseCard
                    }
                }

                // MARK: Data Management

                settingsSection(icon: "trash", title: ls("Data Management", "데이터 관리")) {
                    Button { showResetSheet = true } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.counterclockwise")
                            Text(ls("Reset Data", "데이터 초기화")).fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .foregroundColor(.red)
                        .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.red, lineWidth: 1))
                        .cornerRadius(30)
                    }
                }

                // MARK: About

                if !AppLinks.items.isEmpty {
                    settingsSection(icon: "info.circle", title: ls("About", "정보")) {
                        settingsCard {
                            VStack(spacing: 0) {
                                ForEach(Array(AppLinks.items.enumerated()), id: \.element.id) { index, item in
                                    if index > 0 { Divider().padding(.vertical, 12) }
                                    linkRow(item)
                                }
                            }
                        }
                    }
                }

                // Version info
                VStack(spacing: 4) {
                    Text("PartMoney").font(.body).fontWeight(.bold)
                    Text("Version \(appVersion)").font(.caption).foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
            }
                .padding(16)
                .padding(.bottom, Self.tabBarHeight)
            }
        }
        .background(Color(.systemBackground))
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
        .onAppear {
            viewModel.loadInputs()
            purchaseViewModel.refreshStatus()
        }
        .sheet(isPresented: $showPaywall, onDismiss: { purchaseViewModel.refreshStatus() }) {
            PaywallView(reason: .presets(limit: container.presetsUseCase.freePresetLimit),
                        viewModel: container.makePaywallViewModel())
        }
        .sheet(isPresented: $showIconPaywall, onDismiss: {
            purchaseViewModel.refreshStatus()
            iconRevision += 1
        }) {
            PaywallView(reason: .icons, viewModel: container.makePaywallViewModel())
        }
        .sheet(isPresented: $showResetSheet) {
            DataResetSheet(count: viewModel.count(of:)) { viewModel.reset($0) }
        }
        .sheet(isPresented: $showCurrencyPicker) {
            CurrencyPickerSheet(selected: $viewModel.settings.currency)
        }
        .sheet(isPresented: $showTimeZonePicker) {
            TimeZonePickerSheet(selected: $viewModel.settings.timeZoneIdentifier) {
                viewModel.persist()
            }
        }
        .sheet(isPresented: $showBreakPicker) {
            HMPickerSheet(title: ls("Default Break Time", "기본 휴식 시간"), h: $viewModel.breakH, m: $viewModel.breakM)
        }
    }

    // MARK: Purchase

    private var purchaseCard: some View {
        let limit = container.presetsUseCase.freePresetLimit
        return settingsCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(purchaseViewModel.isUnlocked
                    ? ls("Unlimited presets unlocked", "무제한 프리셋 이용 중")
                    : ls("Free plan · up to \(limit) presets", "무료 플랜 · 프리셋 최대 \(limit)개"))
                    .font(.body).fontWeight(.semibold)

                Text(ls(
                    "This is a one-time purchase, not a subscription, so there's nothing to cancel. Presets you've made are not deleted even if the purchase is refunded.",
                    "구독이 아닌 1회 구매라 해지할 것이 없어요. 환불하더라도 이미 만든 프리셋은 삭제되지 않아요."
                ))
                .font(.caption)
                .foregroundColor(.secondary)

                // Restore only recovers a purchase made earlier (new device, reinstall),
                // so it's only useful — and only shown — while the app is still locked.
                if !purchaseViewModel.isUnlocked {
                    VStack(spacing: 10) {
                        purchaseButton(ls("Upgrade", "업그레이드"), icon: "star.fill", tinted: true) {
                            showPaywall = true
                        }
                        purchaseButton(ls("Restore Purchases", "구매 복원"), icon: "arrow.clockwise", tinted: false) {
                            Task { await purchaseViewModel.restore() }
                        }
                        .disabled(purchaseViewModel.isWorking)
                    }
                }
            }
        }
        .alert(ls("Notice", "알림"),
               isPresented: Binding(get: { purchaseViewModel.message != nil },
                                    set: { if !$0 { purchaseViewModel.message = nil } })) {
            Button(ls("OK", "확인"), role: .cancel) {}
        } message: {
            Text(purchaseViewModel.message ?? "")
        }
    }

    private func purchaseButton(_ title: String, icon: String, tinted: Bool,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title).fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(tinted ? Color.accentColor.opacity(0.2) : Color(.tertiarySystemFill))
            .foregroundColor(tinted ? .accentColor : .primary)
            .cornerRadius(30)
        }
    }

    // MARK: Helpers

    private func hmLabel(_ h: Int, _ m: Int) -> String {
        "\(h):\(String(format: "%02d", m))"
    }

    private func fullWeekdayEn(_ idx: Int) -> String {
        let names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        return names[safe: idx] ?? "Friday"
    }

    private func fullWeekdayKo(_ idx: Int) -> String {
        let names = ["월요일", "화요일", "수요일", "목요일", "금요일", "토요일", "일요일"]
        return names[safe: idx] ?? "금요일"
    }

    @ViewBuilder
    private func linkRow(_ item: AppLinkItem) -> some View {
        Link(destination: item.url) {
            HStack(spacing: 12) {
                Image(systemName: item.kind == .privacyPolicy ? "hand.raised" : "questionmark.circle")
                    .foregroundColor(.accentColor)
                Text(item.kind == .privacyPolicy
                     ? ls("Privacy Policy", "개인정보 처리방침")
                     : ls("Support & Contact", "고객 지원·문의"))
                    .font(.body)
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .imageScale(.small)
                    .foregroundColor(.secondary)
            }
        }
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

    private var iconPreview: some View {
        let color = WorkColor(rawValue: tintRaw) ?? .green
        return HStack(spacing: 14) {
            Image(AppIconPreview.imageName(matchTheme: matchIconToTheme, color: color))
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color(.separator), lineWidth: 0.5))
            VStack(alignment: .leading, spacing: 2) {
                Text(ls("App icon preview", "앱 아이콘 미리보기"))
                    .font(.subheadline).fontWeight(.semibold)
                Text(matchIconToTheme
                    ? ls("This icon is applied to your Home Screen.", "홈 화면에 이 아이콘이 적용돼요.")
                    : ls("The default icon follows the screen mode above.",
                         "기본 아이콘은 위의 화면 모드를 따라요."))
                    .font(.caption).foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.top, 4)
    }

    private var applyIconButton: some View {
        let color = WorkColor(rawValue: tintRaw) ?? .green
        let appearance = AppAppearance(storedValue: appearanceRaw)
        let locked = container.themeIconUseCase.requiresUnlock(enabled: matchIconToTheme, color: color)
        let needsUpdate = container.themeIconUseCase.needsUpdate(enabled: matchIconToTheme, color: color, appearance: appearance)
        let active = locked || needsUpdate
        _ = iconRevision // re-evaluate after an apply or a purchase
        return Button {
            if locked {
                showIconPaywall = true
                return
            }
            let enabled = matchIconToTheme
            Task {
                await container.themeIconUseCase.sync(enabled: enabled, color: color, appearance: appearance)
                iconRevision += 1
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: locked ? "lock.fill" : (needsUpdate ? "checkmark.circle" : "checkmark.circle.fill"))
                Text(locked ? ls("Unlock to Apply", "잠금 해제하고 적용")
                     : (needsUpdate ? ls("Apply Icon", "아이콘 적용") : ls("Applied", "적용됨")))
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.accentColor.opacity(active ? 0.2 : 0.08))
            .foregroundColor(active ? .accentColor : .secondary)
            .cornerRadius(30)
        }
        .disabled(!active)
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
