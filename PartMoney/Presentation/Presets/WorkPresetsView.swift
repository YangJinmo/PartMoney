//
//  WorkPresetsView.swift
//  PartMoney
//

import SwiftUI

struct WorkPresetsView: View {
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @StateObject private var viewModel: WorkPresetsViewModel
    private let container: AppDIContainer

    init(container: AppDIContainer) {
        self.container = container
        _viewModel = StateObject(wrappedValue: container.makeWorkPresetsViewModel())
    }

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
                Button { viewModel.addingPreset = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Color.accentColor)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)

            if viewModel.presets.isEmpty {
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
                    ForEach(viewModel.presets) { preset in
                        presetRow(preset)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .onTapGesture { viewModel.editingPreset = preset }
                    }
                    .onDelete { viewModel.delete(at: $0) }
                }
                .listStyle(.plain)
            }
        }
        .background(Color(.systemBackground))
        .onAppear { viewModel.refresh() }
        .sheet(isPresented: $viewModel.addingPreset) {
            WorkPresetEditView(container: container, preset: nil) { saved in
                viewModel.save(saved)
            }
        }
        .sheet(item: $viewModel.editingPreset) { preset in
            WorkPresetEditView(container: container, preset: preset, onSave: { saved in
                viewModel.save(saved)
            }, onDelete: {
                viewModel.delete(preset)
            })
        }
    }

    @ViewBuilder
    private func presetRow(_ preset: WorkPreset) -> some View {
        let workHours = max(0, preset.endTime.timeIntervalSince(preset.startTime) / 3600 - preset.breakHours)
        let earnings = workHours * preset.rate + preset.overtimeHours * preset.rate * preset.multiplier
        let hoursStr = fmtHours(workHours)
        let earningsStr: String = {
            guard preset.rate > 0 else { return "" }
            let f = NumberFormatter()
            f.numberStyle = .decimal
            if preset.currency == .krw {
                f.maximumFractionDigits = 0
                return preset.currency.symbol + (f.string(from: NSNumber(value: Int(earnings))) ?? "\(Int(earnings))")
            }
            f.minimumFractionDigits = 2
            f.maximumFractionDigits = 2
            return preset.currency.symbol + (f.string(from: NSNumber(value: earnings)) ?? String(format: "%.2f", earnings))
        }()

        return HStack(spacing: 14) {
            Circle()
                .fill(preset.color.color)
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(preset.name)
                    .font(.body).fontWeight(.semibold)
                Text("\(timeFormatter.string(from: preset.startTime)) ~ \(timeFormatter.string(from: preset.endTime))")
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
}
