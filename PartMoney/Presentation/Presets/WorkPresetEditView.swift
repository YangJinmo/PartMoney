//
//  WorkPresetEditView.swift
//  PartMoney
//

import SwiftUI

struct WorkPresetEditView: View {
    let onSave: (WorkPreset) -> Void
    var onDelete: (() -> Void)?

    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: WorkPresetEditViewModel

    @State private var showBreakPicker = false
    @State private var keyboardReady: Bool = false
    @State private var showOTPicker = false
    @State private var showCurrencySheet = false
    @FocusState private var isAnyFieldFocused: Bool

    init(container: AppDIContainer, preset: WorkPreset?, onSave: @escaping (WorkPreset) -> Void, onDelete: (() -> Void)? = nil) {
        self.onSave = onSave
        self.onDelete = onDelete
        _viewModel = StateObject(wrappedValue: container.makeWorkPresetEditViewModel(preset: preset))
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 16) {
                        // MARK: Work

                        VStack(alignment: .leading, spacing: 10) {
                            outlinedInputField(label: ls("Name", "이름")) {
                                TextField(ls("", ""), text: $viewModel.name)
                                    .focused($isAnyFieldFocused)
                            }
                            outlinedField(label: ls("Color", "색상")) {
                                let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 6)
                                LazyVGrid(columns: columns, spacing: 12) {
                                    ForEach(WorkColor.allCases, id: \.self) { c in
                                        let isSelected = viewModel.color == c
                                        Circle()
                                            .fill(c.color)
                                            .frame(height: 36)
                                            .overlay(isSelected ? Image(systemName: "paintbrush.pointed.fill").font(.system(size: 12, weight: .bold)).foregroundColor(Color(.systemBackground)) : nil)
                                            .onTapGesture { viewModel.color = c }
                                    }
                                }
                            }
                        }

                        // MARK: Time

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                outlinedInputField(label: ls("Start Time", "시작 시간")) {
                                    DatePicker("", selection: $viewModel.startTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden()
                                        .onChange(of: viewModel.startTime) { newVal in
                                            if newVal >= viewModel.endTime {
                                                viewModel.endTime = Calendar.current.date(byAdding: .hour, value: 1, to: newVal) ?? newVal
                                            }
                                            clampTimeInputs()
                                        }
                                }
                                outlinedInputField(label: ls("End Time", "종료 시간")) {
                                    DatePicker("", selection: $viewModel.endTime, displayedComponents: .hourAndMinute)
                                        .labelsHidden()
                                        .onChange(of: viewModel.endTime) { newVal in
                                            let minEnd = Calendar.current.date(byAdding: .minute, value: 1, to: viewModel.startTime) ?? viewModel.startTime
                                            if newVal <= viewModel.startTime { viewModel.endTime = minEnd }
                                            clampTimeInputs()
                                        }
                                }
                            }
                            HStack(spacing: 12) {
                                outlinedInputField(label: ls("Break Time", "휴식 시간")) {
                                    Button { showBreakPicker = true } label: {
                                        HStack {
                                            Text(hmLabel(viewModel.breakH, viewModel.breakM)).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                                outlinedInputField(label: ls("Overtime", "초과근무")) {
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

                        // MARK: Hourly Wage

                        let baseRate = Double(viewModel.rate.replacingOccurrences(of: ",", with: "")) ?? 0
                        let multiplierVal = Double(viewModel.multiplier) ?? 1.5
                        let overtimeWage = baseRate * multiplierVal
                        VStack(alignment: .leading, spacing: 10) {
                            // Row 1: currency picker + overtime multiplier
                            HStack(alignment: .top, spacing: 12) {
                                outlinedInputField(label: ls("Currency", "통화")) {
                                    Button { showCurrencySheet = true } label: {
                                        HStack {
                                            Text(viewModel.currency.label).foregroundColor(.primary)
                                            Spacer()
                                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                                outlinedInputField(label: ls("Overtime Multiplier", "초과 배율")) {
                                    TextField("1.5", text: $viewModel.multiplier)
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
                                        TextField("0", text: $viewModel.rate)
                                            .keyboardType(.decimalPad)
                                            .focused($isAnyFieldFocused)
                                            .onChange(of: viewModel.rate) { _ in viewModel.onRateChanged() }
                                    }
                                }
                                outlinedInputField(label: ls("Overtime Hourly Wage", "초과근무 시급")) {
                                    HStack(spacing: 4) {
                                        Text(viewModel.currency.symbol).foregroundColor(.secondary)
                                        Text(overtimeWage > 0 ? WorkPresetEditViewModel.fmtRate(overtimeWage) : "-")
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
                                TextEditor(text: $viewModel.notes)
                                    .frame(minHeight: 100)
                                    .padding(8)
                                    .scrollContentBackground(.hidden)
                                    .focused($isAnyFieldFocused)
                            }
                        }
                        // Delete button (edit only)
                        if viewModel.existingPreset != nil {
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
                if let msg = viewModel.toastMessage {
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
            .navigationTitle(viewModel.existingPreset == nil ? ls("Add Work Preset", "근무 프리셋 추가") : ls("Edit Work Preset", "근무 프리셋 편집"))
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showBreakPicker) {
                HMPickerSheet(title: ls("Break Time", "휴식 시간"), h: $viewModel.breakH, m: $viewModel.breakM, maxHours: maxAllowedHours)
            }
            .sheet(isPresented: $showOTPicker) {
                HMPickerSheet(title: ls("Overtime Hours", "초과근무 시간"), h: $viewModel.otH, m: $viewModel.otM, maxHours: maxAllowedHours)
            }
            .sheet(isPresented: $showCurrencySheet) {
                CurrencyPickerSheet(selected: $viewModel.currency)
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
                    Button {
                        if let preset = viewModel.buildPreset() {
                            onSave(preset)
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
        }
    }

    private var maxAllowedHours: Int {
        let duration = viewModel.endTime.timeIntervalSince(viewModel.startTime) / 3600
        return min(11, max(0, Int(duration)))
    }

    private func clampTimeInputs() {
        let maxH = maxAllowedHours
        let maxSec = maxH * 3600
        let breakSec = min(viewModel.breakH * 3600 + viewModel.breakM * 60, maxSec)
        viewModel.breakH = breakSec / 3600; viewModel.breakM = (breakSec % 3600) / 60
        let otSec = min(viewModel.otH * 3600 + viewModel.otM * 60, maxSec)
        viewModel.otH = otSec / 3600; viewModel.otM = (otSec % 3600) / 60
    }

    private func hmLabel(_ h: Int, _ m: Int) -> String {
        "\(h):\(String(format: "%02d", m))"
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
