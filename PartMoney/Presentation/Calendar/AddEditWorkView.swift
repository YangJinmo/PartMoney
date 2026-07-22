//
//  AddEditWorkView.swift
//  PartMoney
//

import SwiftUI

struct AddEditWorkView: View {
    let onSave: (Work) -> Void

    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: AddEditWorkViewModel
    private let container: AppDIContainer

    @State private var showPresetPicker = false
    @State private var showAddPreset = false
    @State private var showBreakPicker = false
    @State private var showOTPicker = false
    @State private var showCurrencySheet = false
    @State private var keyboardReady: Bool = false
    @FocusState private var isAnyFieldFocused: Bool

    init(container: AppDIContainer, date: Date, work: Work?, defaultName: String = "", onSave: @escaping (Work) -> Void) {
        self.onSave = onSave
        self.container = container
        _viewModel = StateObject(wrappedValue: container.makeAddEditWorkViewModel(date: date, work: work, defaultName: defaultName))
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 16) {
                        // MARK: Work Section

                        VStack(alignment: .leading, spacing: 10) {
                            // Load from Preset button
                            Button {
                                if viewModel.hasPresets { showPresetPicker = true }
                                else { showAddPreset = true }
                            } label: {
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
                                TextField(ls("", ""), text: $viewModel.workName)
                                    .focused($isAnyFieldFocused)
                            }

                            // Color
                            outlinedField(label: ls("Color", "색상")) {
                                let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 6)
                                LazyVGrid(columns: columns, spacing: 12) {
                                    ForEach(WorkColor.allCases, id: \.self) { c in
                                        let isSelected = viewModel.workColor == c
                                        Circle()
                                            .fill(c.color)
                                            .frame(height: 36)
                                            .overlay(isSelected ? Image(systemName: "paintbrush.pointed.fill").font(.system(size: 12, weight: .bold)).foregroundColor(Color(.systemBackground)) : nil)
                                            .onTapGesture { viewModel.workColor = c }
                                    }
                                }
                            }
                        }

                        // MARK: Time Section

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                outlinedField(label: ls("Start Time", "시작 시간")) {
                                    DatePicker("", selection: $viewModel.startTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden()
                                        .onChange(of: viewModel.startTime) { _ in viewModel.onStartTimeChanged() }
                                }
                                outlinedField(label: ls("End Time", "종료 시간")) {
                                    DatePicker("", selection: $viewModel.endTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden()
                                        .onChange(of: viewModel.endTime) { _ in viewModel.onEndTimeChanged() }
                                }
                            }
                        }

                        // MARK: Hours Section

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .top, spacing: 12) {
                                outlinedField(label: ls("Break Time", "휴식 시간")) {
                                    Button { showBreakPicker = true } label: {
                                        HStack {
                                            Text(hmLabel(viewModel.breakH, viewModel.breakM)).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                                outlinedField(label: ls("Overtime", "초과근무 시간")) {
                                    Button { showOTPicker = true } label: {
                                        HStack {
                                            Text(hmLabel(viewModel.otH, viewModel.otM)).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                            }
                        }

                        // MARK: Hourly Wage Section

                        let baseRate = AddEditWorkViewModel.parseRate(viewModel.rate)
                        let multiplierVal = Double(viewModel.otMultiplier) ?? 1.5
                        let overtimeWage = baseRate * multiplierVal
                        VStack(alignment: .leading, spacing: 10) {
                            // Row 1: currency picker + overtime multiplier
                            HStack(alignment: .top, spacing: 12) {
                                outlinedField(label: ls("Currency", "통화")) {
                                    Button { showCurrencySheet = true } label: {
                                        HStack {
                                            Text(viewModel.currency.label).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                                outlinedField(label: ls("Overtime Multiplier", "초과 배율")) {
                                    TextField("1.5", text: $viewModel.otMultiplier)
                                        .keyboardType(.decimalPad)
                                        .focused($isAnyFieldFocused)
                                }
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            // Row 2: hourly wage input + overtime wage display
                            HStack(alignment: .top, spacing: 12) {
                                outlinedInputField(label: ls("Hourly Wage", "시급")) {
                                    HStack(spacing: 4) {
                                        Text(viewModel.currency.symbol).foregroundColor(.secondary)
                                        TextField("", text: $viewModel.rate)
                                            .keyboardType(.decimalPad)
                                            .focused($isAnyFieldFocused)
                                            .onChange(of: viewModel.rate) { _ in viewModel.onRateChanged() }
                                    }
                                }
                                outlinedInputField(label: ls("Overtime Hourly Wage", "초과근무 시급")) {
                                    HStack(spacing: 4) {
                                        Text(viewModel.currency.symbol).foregroundColor(.secondary)
                                        Text(overtimeWage > 0 ? AddEditWorkViewModel.formatRate(overtimeWage) : "-")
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
                                TextEditor(text: $viewModel.memo)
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
                if let msg = viewModel.toastMessage {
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
            .navigationTitle(viewModel.existingWork == nil ? ls("Add Work", "근무 추가") : ls("Edit Work", "근무 편집"))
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
                    Button {
                        if let work = viewModel.buildWork() {
                            onSave(work)
                            dismiss()
                        }
                    } label: {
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
                PresetPickerSheet(presets: viewModel.presets, container: container, onSelect: { preset in
                    viewModel.applyPreset(preset)
                }, onCreate: { newPreset in
                    viewModel.addPreset(newPreset)
                })
            }
            .sheet(isPresented: $showAddPreset) {
                WorkPresetEditView(container: container, preset: nil) { newPreset in
                    viewModel.addPreset(newPreset)
                }
            }
            .sheet(isPresented: $showBreakPicker) {
                HMPickerSheet(title: ls("Break Time", "휴식 시간"), h: $viewModel.breakH, m: $viewModel.breakM, maxHours: viewModel.maxAllowedHours)
            }
            .sheet(isPresented: $showOTPicker) {
                HMPickerSheet(title: ls("Overtime Hours", "초과근무 시간"), h: $viewModel.otH, m: $viewModel.otM, maxHours: viewModel.maxAllowedHours)
            }
            .sheet(isPresented: $showCurrencySheet) {
                CurrencyPickerSheet(selected: $viewModel.currency)
            }
        }
    }

    private func hmLabel(_ h: Int, _ m: Int) -> String {
        "\(h):\(String(format: "%02d", m))"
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
}
