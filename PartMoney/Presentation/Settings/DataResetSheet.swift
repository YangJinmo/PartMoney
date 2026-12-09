//
//  DataResetSheet.swift
//  PartMoney
//
//  Lets the user pick which categories of data to reset, then confirms the choice.
//

import SwiftUI

struct DataResetSheet: View {
    let count: (DataResetItem) -> Int?
    let onReset: (Set<DataResetItem>) -> Void

    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss
    @State private var selection: Set<DataResetItem> = []
    @State private var showConfirm = false

    private var isAllSelected: Bool { selection.count == DataResetItem.allCases.count }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(DataResetItem.allCases, id: \.self) { item in
                        row(item)
                    }
                } header: {
                    HStack {
                        Text(ls("Choose what to reset", "초기화할 항목 선택"))
                        Spacer()
                        Button(isAllSelected ? ls("Deselect All", "전체 해제") : ls("Select All", "전체 선택")) {
                            selection = isAllSelected ? [] : Set(DataResetItem.allCases)
                        }
                        .font(.footnote)
                        .textCase(nil)
                    }
                } footer: {
                    Text(ls("Your purchase, screen mode, theme color and language are kept.",
                            "구매 내역, 화면 모드, 테마 색상, 언어는 유지돼요."))
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    showConfirm = true
                } label: {
                    Text(ls("Reset Selected", "선택 항목 초기화"))
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(selection.isEmpty ? Color.gray : Color.red)
                        .cornerRadius(12)
                }
                .disabled(selection.isEmpty)
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
            .navigationTitle(ls("Reset Data", "데이터 초기화"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(ls("Close", "닫기")) { dismiss() }
                }
            }
            .alert(ls("Reset the selected data?", "선택한 데이터를 초기화할까요?"), isPresented: $showConfirm) {
                Button(ls("Reset", "초기화"), role: .destructive) {
                    onReset(selection)
                    dismiss()
                }
                Button(ls("Cancel", "취소"), role: .cancel) {}
            } message: {
                Text(ls("\(selectedTitles) will be reset. This can't be undone.",
                        "초기화 항목: \(selectedTitles)\n이 작업은 되돌릴 수 없어요."))
            }
        }
    }

    private var selectedTitles: String {
        DataResetItem.allCases.filter(selection.contains).map(title).joined(separator: ", ")
    }

    private func row(_ item: DataResetItem) -> some View {
        let isSelected = selection.contains(item)
        return Button {
            if isSelected { selection.remove(item) } else { selection.insert(item) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .imageScale(.large)
                    .foregroundColor(isSelected ? .accentColor : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title(item)).foregroundColor(.primary)
                    Text(detail(item)).font(.caption).foregroundColor(.secondary)
                }
                Spacer()
                if let number = count(item) {
                    Text("\(number)").foregroundColor(.secondary)
                }
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func title(_ item: DataResetItem) -> String {
        switch item {
        case .works: return ls("Work Records", "근무 기록")
        case .presets: return ls("Work Presets", "근무 프리셋")
        case .settings: return ls("Settings", "설정")
        }
    }

    private func detail(_ item: DataResetItem) -> String {
        switch item {
        case .works: return ls("Deletes calendar records and shift reminders",
                               "캘린더 기록과 근무 알림 삭제")
        case .presets: return ls("Deletes saved shift templates", "저장한 근무 템플릿 삭제")
        case .settings: return ls("Restores wage, payday and notification defaults",
                                  "시급·급여일·알림 등을 기본값으로")
        }
    }
}
