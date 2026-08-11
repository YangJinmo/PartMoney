//
//  TimeZonePickerSheet.swift
//  PartMoney
//

import SwiftUI

struct TimeZonePickerSheet: View {
    @Binding var selected: String
    var onSelect: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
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
