//
//  PresetPickerSheet.swift
//  PartMoney
//

import SwiftUI

struct PresetPickerSheet: View {
    let presets: [WorkPreset]
    let container: AppDIContainer
    let onSelect: (WorkPreset) -> Void
    let onCreate: (WorkPreset) -> Void
    @Environment(\.dismiss) private var dismiss
    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @State private var showAddPreset = false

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
                                        .frame(width: 40, height: 40)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(preset.name).font(.body).fontWeight(.semibold).foregroundColor(.primary)
                                        Text("\(timeFormatter.string(from: preset.startTime)) – \(timeFormatter.string(from: preset.endTime))")
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(12)
                            }
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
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
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAddPreset = true } label: {
                        Image(systemName: "plus")
                            .font(.body).fontWeight(.semibold)
                    }
                }
            }
            .sheet(isPresented: $showAddPreset) {
                WorkPresetEditView(container: container, preset: nil) { newPreset in
                    onCreate(newPreset)
                    dismiss()
                }
            }
        }
    }
}
