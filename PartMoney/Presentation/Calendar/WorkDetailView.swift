//
//  WorkDetailView.swift
//  PartMoney
//

import SwiftUI

struct WorkDetailView: View {
    let onResult: (WorkDetailResult) -> Void

    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: WorkDetailViewModel
    private let container: AppDIContainer

    init(container: AppDIContainer, work: Work, onResult: @escaping (WorkDetailResult) -> Void) {
        self.container = container
        self.onResult = onResult
        _viewModel = StateObject(wrappedValue: WorkDetailViewModel(work: work))
    }

    private var locale: Locale { Locale(identifier: appLanguage == "ko" ? "ko_KR" : "en_US") }

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = appLanguage == "ko" ? "EEEE, M월 d, yyyy" : "EEEE, MMMM d, yyyy"
        return f
    }

    private var timeFormatter: DateFormatter {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "h:mm a"
        return f
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Date card
                    HStack(spacing: 12) {
                        Circle()
                            .fill(viewModel.currentWork.workColor.color)
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(Color.black, lineWidth: 1))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(dateFormatter.string(from: viewModel.currentWork.date))
                                .font(.headline).fontWeight(.bold)
                            Text(viewModel.currentWork.name)
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal, 16).padding(.top, 16)

                    // Info rows
                    VStack(spacing: 16) {
                        detailRow(icon: "clock", label: ls("Time", "시간"),
                                  value: "\(timeFormatter.string(from: viewModel.currentWork.startTime)) ~ \(timeFormatter.string(from: viewModel.currentWork.endTime))")
                        detailRow(icon: "stopwatch", label: ls("Regular Time", "근무 시간"),
                                  value: String(format: "%.1f\(ls("h", "시간"))", viewModel.currentWork.totalWorkHours))
                        detailRow(icon: "cup.and.saucer", label: ls("Break Time", "휴식 시간"),
                                  value: String(format: "%.1f\(ls("h", "시간"))", viewModel.currentWork.breakHours))
                        if viewModel.currentWork.otHours > 0 {
                            detailRow(icon: "clock.badge.exclamationmark", label: ls("Overtime", "초과근무"),
                                      value: String(format: "%.1f\(ls("h", "시간")) (×%.1f)", viewModel.currentWork.otHours, viewModel.currentWork.otMultiplier))
                        }
                        detailRow(icon: "dollarsign.circle", label: ls("Hourly Wage", "기본 시급"),
                                  value: viewModel.currentWork.formattedRate())
                    }
                    .padding(16)

                    Divider().padding(.horizontal, 16)

                    // Earnings
                    VStack(alignment: .leading, spacing: 8) {
                        Text(ls("Estimated Earnings", "예상 수입")).font(.headline).fontWeight(.bold)
                        Text(viewModel.currentWork.formattedEarnings())
                            .font(.title).fontWeight(.bold).foregroundColor(.accentColor)
                    }
                    .padding(16)

                    Divider().padding(.horizontal, 16)

                    // Notes
                    VStack(alignment: .leading, spacing: 8) {
                        Text(ls("Notes", "메모")).font(.headline).fontWeight(.bold)
                        Text(viewModel.currentWork.memo.isEmpty ? "-" : viewModel.currentWork.memo)
                            .foregroundColor(viewModel.currentWork.memo.isEmpty ? .secondary : .primary)
                    }
                    .padding(16)

                    Spacer(minLength: 80)
                }
            }
            .navigationTitle(ls("Work Details", "근무 상세"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.body)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(width: 28, height: 28)
                            .clipShape(Circle())
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { viewModel.showEdit = true } label: {
                        Image(systemName: "pencil")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    onResult(.deleted)
                    dismiss()
                } label: {
                    HStack {
                        Image(systemName: "trash")
                        Text(ls("Remove Work", "근무 삭제")).fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color(.secondarySystemBackground))
                    .foregroundColor(Color(.label))
                    .cornerRadius(30)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }
                .background(Color(.systemBackground))
            }
        }
        .sheet(isPresented: $viewModel.showEdit) {
            AddEditWorkView(container: container, date: viewModel.currentWork.date, work: viewModel.currentWork) { updated in
                viewModel.applyUpdate(updated)
                onResult(.updated(updated))
            }
        }
    }

    @ViewBuilder
    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .center, spacing: 16) {
            Image(systemName: icon)
                .imageScale(.medium)
                .foregroundColor(.secondary)
                .frame(width: 24, alignment: .center)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption).foregroundColor(.secondary)
                Text(value).font(.body).fontWeight(.medium)
            }
            Spacer()
        }
    }
}
