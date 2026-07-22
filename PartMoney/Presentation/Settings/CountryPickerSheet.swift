//
//  CountryPickerSheet.swift
//  PartMoney
//

import SwiftUI

private let allCountries = [
    "Australia", "United States", "United Kingdom", "Canada",
    "New Zealand", "Germany", "France", "Japan", "India",
    "Singapore", "Korea", "Brazil", "Philippines", "Turkey",
    "Vietnam", "Sweden", "Israel",
]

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
