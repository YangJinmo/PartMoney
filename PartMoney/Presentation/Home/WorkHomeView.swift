//
//  WorkHomeView.swift
//  PartMoney
//

import SwiftUI

struct WorkHomeView: View {
    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @StateObject private var viewModel: WorkHomeViewModel

    init(container: AppDIContainer) {
        _viewModel = StateObject(wrappedValue: container.makeWorkHomeViewModel())
    }

    private var locale: Locale {
        Locale(identifier: appLanguage == "ko" ? "ko_KR" : "en_US")
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = appLanguage == "ko" ? "a h:mm" : "h:mm a"
        return f.string(from: date)
    }

    private func hoursLabel(_ h: Double) -> String { fmtHours(h) }

    private var todayHeader: String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = appLanguage == "ko" ? "M월 d일 EEEE" : "EEEE, MMMM d"
        return f.string(from: Date())
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(ls("Overview", "개요"))
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                Button { viewModel.refresh() } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)

            ScrollView {
                VStack(spacing: 16) {
                    // Today's Works
                    VStack(alignment: .leading, spacing: 0) {
                        Text(todayHeader)
                            .font(.subheadline).fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 8)

                        if viewModel.todayWorks.isEmpty {
                            Text(ls("No works today", "오늘 근무 없음"))
                                .font(.subheadline).foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 20)
                        } else {
                            ForEach(viewModel.todayWorks) { work in
                                HStack(spacing: 12) {
                                    Circle()
                                        .fill(work.workColor.color)
                                        .frame(width: 10, height: 10)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(timeString(work.startTime)) – \(timeString(work.endTime))")
                                            .font(.subheadline).fontWeight(.medium)
                                        Text(fmtHours(work.totalWorkHours) + " • " + work.name)
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption).foregroundColor(Color(.systemGray3))
                                }
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                Divider().padding(.leading, 38)
                            }
                        }
                    }
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal, 16)

                    // Today Stats
                    statsCard(
                        title: ls("Today", "오늘"),
                        hours: viewModel.totalHours(viewModel.todayWorks),
                        ot: viewModel.totalOT(viewModel.todayWorks),
                        pay: viewModel.payLabel(viewModel.todayWorks)
                    )

                    // This Week Stats
                    statsCard(
                        title: ls("This Week", "이번 주"),
                        hours: viewModel.totalHours(viewModel.thisWeekWorks),
                        ot: viewModel.totalOT(viewModel.thisWeekWorks),
                        pay: viewModel.payLabel(viewModel.thisWeekWorks)
                    )

                    // This Month Stats
                    statsCard(
                        title: ls("This Month", "이번 달"),
                        hours: viewModel.totalHours(viewModel.thisMonthWorks),
                        ot: viewModel.totalOT(viewModel.thisMonthWorks),
                        pay: viewModel.payLabel(viewModel.thisMonthWorks)
                    )

                    Spacer(minLength: 80)
                }
                .padding(.top, 8)
            }
        }
        .background(Color(.systemBackground))
    }

    @ViewBuilder
    private func statsCard(title: String, hours: Double, ot: Double, pay: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.subheadline).fontWeight(.semibold).foregroundColor(.secondary)
            HStack(spacing: 0) {
                statItem(label: ls("Hours", "근무"), value: hoursLabel(hours))
                Divider().frame(height: 32)
                statItem(label: ls("Overtime", "초과"), value: hoursLabel(ot))
                Divider().frame(height: 32)
                statItem(label: ls("Est. Pay", "예상 급여"), value: pay)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func statItem(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 17, weight: .semibold))
            Text(label)
                .font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
