//
//  WorkEarningsView.swift
//  PartMoney
//

import SwiftUI

struct WorkEarningsView: View {
    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @StateObject private var viewModel: WorkEarningsViewModel
    @State private var exportViewModel: ReportExportViewModel?
    private let container: AppDIContainer

    init(container: AppDIContainer) {
        self.container = container
        _viewModel = StateObject(wrappedValue: container.makeWorkEarningsViewModel())
    }

    private let cal = Calendar.current

    private var locale: Locale {
        Locale(identifier: appLanguage == "ko" ? "ko_KR" : "en_US")
    }

    private var rangeLabel: String {
        let (s, e) = viewModel.dateRange
        let f = DateFormatter()
        f.locale = locale
        switch viewModel.period {
        case .daily:
            f.dateFormat = appLanguage == "ko" ? "yyyy년 M월 d일" : "MMMM d, yyyy"
            return f.string(from: s)
        case .weekly:
            let end = cal.date(byAdding: .day, value: -1, to: e)!
            f.dateFormat = appLanguage == "ko" ? "M/d" : "MMM d"
            let ef = DateFormatter(); ef.locale = locale
            ef.dateFormat = appLanguage == "ko" ? "M/d" : "MMM d"
            return "\(f.string(from: s)) – \(ef.string(from: end))"
        case .monthly:
            f.dateFormat = appLanguage == "ko" ? "yyyy년 M월" : "MMMM yyyy"
            return f.string(from: s)
        case .yearly:
            f.dateFormat = "yyyy"
            return f.string(from: s)
        }
    }

    private func dayLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = appLanguage == "ko" ? "M/d (E)" : "EEE, MMM d"
        return f.string(from: date)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(ls("Hours & Pay", "시간 및 급여"))
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                Button {
                    let range = viewModel.dateRange
                    exportViewModel = container.makeReportExportViewModel(
                        works: viewModel.works, start: range.start, end: range.end)
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .disabled(!viewModel.hasRecordsInPeriod)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)

            ScrollView {
                VStack(spacing: 16) {
                    // Period Selector
                    HStack(spacing: 0) {
                        ForEach(WorkEarningsViewModel.Period.allCases, id: \.self) { p in
                            Button { viewModel.period = p } label: {
                                Text(p.label(appLanguage))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(viewModel.period == p ? .white : .primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(viewModel.period == p ? Color.accentColor : Color.clear)
                                    .cornerRadius(7)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(Color(.tertiarySystemBackground))
                    .cornerRadius(10)
                    .padding(.horizontal, 16)

                    // Date Range Navigator
                    HStack {
                        Button { viewModel.stepAnchor(by: -1) } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.accentColor)
                                .frame(width: 36, height: 36)
                        }
                        Spacer()
                        Button { viewModel.showDatePicker = true } label: {
                            Text(rangeLabel)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.primary)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        Button { viewModel.stepAnchor(by: 1) } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.accentColor)
                                .frame(width: 36, height: 36)
                        }
                    }
                    .padding(.horizontal, 16)

                    // Summary Card
                    VStack(spacing: 16) {
                        // Hours row
                        HStack(spacing: 0) {
                            summaryStatItem(label: ls("Total Hours", "총 시간"), value: fmtHours(viewModel.totalHours))
                            Divider().frame(height: 36)
                            summaryStatItem(label: ls("Regular", "정규"), value: fmtHours(viewModel.regularHours))
                            Divider().frame(height: 36)
                            summaryStatItem(label: ls("Overtime", "초과"), value: fmtHours(viewModel.otHours))
                        }
                        Divider()
                        // Pay row
                        VStack(alignment: .leading, spacing: 8) {
                            Text(ls("Estimated Pay", "예상 급여"))
                                .font(.subheadline).fontWeight(.semibold).foregroundColor(.secondary)
                            HStack {
                                Text(viewModel.totalPayText)
                                    .font(.system(size: 24, weight: .bold))
                                Spacer()
                            }
                            HStack(spacing: 16) {
                                Label(
                                    title: { Text(ls("Regular", "정규") + ": " + viewModel.regularPayText).font(.caption).foregroundColor(.secondary) },
                                    icon: { Image(systemName: "circle.fill").font(.system(size: 7)).foregroundColor(.accentColor) }
                                )
                                Label(
                                    title: { Text(ls("Overtime", "초과") + ": " + viewModel.otPayText).font(.caption).foregroundColor(.secondary) },
                                    icon: { Image(systemName: "circle.fill").font(.system(size: 7)).foregroundColor(.orange) }
                                )
                            }
                            if viewModel.nightPremium > 0 {
                                VStack(alignment: .leading, spacing: 2) {
                                    Label(
                                        title: {
                                            Text(ls("Night premium (est.)", "야간수당(예상)") + ": " + viewModel.nightPremiumText)
                                                .font(.caption).fontWeight(.semibold)
                                        },
                                        icon: { Image(systemName: "circle.fill").font(.system(size: 7)).foregroundColor(.indigo) }
                                    )
                                    Text(ls("Extra 50% for 10 PM–6 AM, not included in the total above.",
                                            "오후 10시~오전 6시 근무의 가산 50%예요. 위 합계에는 포함되지 않아요."))
                                        .font(.caption2).foregroundColor(.secondary)
                                }
                            }
                            if viewModel.weeklyHolidayPay > 0 {
                                VStack(alignment: .leading, spacing: 2) {
                                    Label(
                                        title: {
                                            Text(ls("Weekly holiday pay (est.)", "주휴수당(예상)") + ": " + viewModel.weeklyHolidayPayText)
                                                .font(.caption).fontWeight(.semibold)
                                        },
                                        icon: { Image(systemName: "circle.fill").font(.system(size: 7)).foregroundColor(.purple) }
                                    )
                                    Text(ls("Not included in the total above. Estimated from logged hours, assuming full attendance, for weeks with 15+ hours.",
                                            "위 합계에는 포함되지 않아요. 기록한 시간 기준으로, 개근했다고 가정하고 주 15시간 이상인 주만 계산한 예상값이에요."))
                                        .font(.caption2).foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal, 16)

                    // Daily Breakdown
                    if !viewModel.dailyGroups.isEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(ls("Daily Breakdown", "일별 내역"))
                                .font(.subheadline).fontWeight(.semibold).foregroundColor(.secondary)
                                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 8)

                            ForEach(viewModel.dailyGroups) { group in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(dayLabel(group.id))
                                            .font(.subheadline).fontWeight(.medium)
                                        Text(ls("\(group.works.count) work\(group.works.count == 1 ? "" : "s")",
                                                "\(group.works.count)개 근무"))
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text(fmtHours(group.hours))
                                            .font(.subheadline).fontWeight(.medium)
                                        Text(viewModel.dayPayString(group))
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                }
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                Divider().padding(.leading, 16)
                            }
                            .padding(.bottom, 4)
                        }
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(12)
                        .padding(.horizontal, 16)
                    }

                    Spacer(minLength: 80)
                }
                .padding(.top, 8)
            }
        }
        .background(Color(.systemBackground))
        .onAppear { viewModel.refresh() }
        .sheet(isPresented: Binding(get: { exportViewModel != nil },
                                    set: { if !$0 { exportViewModel = nil } })) {
            if let exportViewModel {
                ReportWorkplacePickerSheet(viewModel: exportViewModel, container: container)
            }
        }
        .sheet(isPresented: $viewModel.showDatePicker) {
            MonthYearPickerSheet(
                anchorDate: $viewModel.anchorDate,
                period: viewModel.period,
                appLanguage: appLanguage,
                isPresented: $viewModel.showDatePicker
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationBackground(.clear)
        }
    }

    @ViewBuilder
    private func summaryStatItem(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 16, weight: .semibold))
            Text(label).font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
