//
//  CurrencyPickerSheet.swift
//  PartMoney
//
//  Shared currency picker, used by Calendar, Presets, and Settings.
//

import SwiftUI

struct CurrencyPickerSheet: View {
    @Binding var selected: WorkCurrency
    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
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
