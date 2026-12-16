//
//  WorksCalendarView.swift
//  PartMoney
//

import StoreKit
import SwiftUI

struct WorksCalendarView: View {
    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @StateObject private var viewModel: WorksCalendarViewModel
    @Environment(\.requestReview) private var requestReview
    private let container: AppDIContainer

    init(container: AppDIContainer) {
        self.container = container
        _viewModel = StateObject(wrappedValue: container.makeWorksCalendarViewModel())
    }

    private var locale: Locale {
        Locale(identifier: appLanguage == "ko" ? "ko_KR" : "en_US")
    }

    var body: some View {
        VStack(spacing: 0) {
            headerView
            navigationBar

            switch viewModel.mode {
            case .day: dayView
            case .week: weekView
            case .month: monthView
            }
        }
        .background(Color(.systemBackground))
        .sheet(isPresented: $viewModel.addingWork) {
            AddEditWorkView(
                container: container,
                date: viewModel.selectedDate,
                work: nil,
                defaultName: viewModel.nextWorkName(for: viewModel.selectedDate)
            ) { newWork in
                viewModel.saveWork(newWork)
                askForReviewIfAppropriate()
            }
        }
        .sheet(item: $viewModel.detailWork) { work in
            WorkDetailView(container: container, work: work) { result in
                viewModel.handleDetailResult(result, for: work)
            }
        }
        .onAppear { viewModel.refresh() }
    }

    /// Asks for an App Store rating right after a shift is saved (a moment the user has
    /// just got value), if the review policy allows it. Waits for the sheet to dismiss.
    private func askForReviewIfAppropriate() {
        let useCase = container.reviewPromptUseCase
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        guard useCase.shouldRequestReview(now: Date(), appVersion: version) else { return }
        useCase.markRequested(now: Date(), appVersion: version)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            requestReview()
        }
    }

    // MARK: Header

    private var headerView: some View {
        HStack {
            Text(ls("Calendar", "캘린더"))
                .font(.title2)
                .fontWeight(.bold)
            Spacer()
            Picker("", selection: $viewModel.mode) {
                Text(ls("Day", "일")).tag(CalendarMode.day)
                Text(ls("Week", "주")).tag(CalendarMode.week)
                Text(ls("Month", "월")).tag(CalendarMode.month)
            }
            .pickerStyle(.segmented)
            .frame(width: 210)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: Navigation Bar

    private var navigationBar: some View {
        HStack(alignment: .center) {
            // Left: "Month Year >" — taps to open wheel picker
            Button { viewModel.showMonthYearPicker = true } label: {
                HStack(spacing: 4) {
                    Text(navigationTitle)
                        .font(.headline).fontWeight(.bold)
                        .foregroundColor(.primary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Color.accentColor)
                }
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $viewModel.showMonthYearPicker) {
                NavigationStack {
                    VStack {
                        DatePicker(
                            "",
                            selection: Binding(
                                get: { viewModel.selectedDate },
                                set: { newDate in
                                    viewModel.selectedDate = newDate
                                    viewModel.weekAnchor = newDate
                                }
                            ),
                            displayedComponents: [.date]
                        )
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .environment(\.locale, locale)
                    }
                    .navigationTitle(ls("Select Date", "날짜 선택"))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button(ls("Done", "완료")) { viewModel.showMonthYearPicker = false }
                                .fontWeight(.semibold)
                        }
                    }
                }
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
            }

            Spacer()

            // Right: "< Today >" pill
            HStack(spacing: 0) {
                Button { viewModel.navigatePrev() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 34)
                }
                Button { viewModel.goToToday() } label: {
                    Text(ls("Today", "오늘"))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(viewModel.cal.isDateInToday(viewModel.selectedDate) ? Color.secondary : .primary)
                        .padding(.horizontal, 8)
                        .frame(height: 34)
                }
                Button { viewModel.navigateNext() } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 34)
                }
            }
            .background(Color(.secondarySystemBackground))
            .clipShape(Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var navigationTitle: String {
        let dayNav = makeDateFormatter(appLanguage == "ko" ? "M월 d, yyyy" : "MMM d, yyyy")
        let weekNav = makeDateFormatter(appLanguage == "ko" ? "M월 d" : "MMM d")
        let monthNav = makeDateFormatter("MMMM yyyy")
        switch viewModel.mode {
        case .day:
            return dayNav.string(from: viewModel.selectedDate)
        case .week:
            let start = viewModel.weekStart(for: viewModel.weekAnchor)
            let end = viewModel.cal.date(byAdding: .day, value: 6, to: start)!
            let sm = viewModel.cal.component(.month, from: start)
            let em = viewModel.cal.component(.month, from: end)
            if sm == em {
                return "\(weekNav.string(from: start)) ~ \(WorksCalendarViewModel.dayNumFormatter.string(from: end)), \(viewModel.cal.component(.year, from: end))"
            } else {
                return "\(weekNav.string(from: start)) ~ \(weekNav.string(from: end)), \(viewModel.cal.component(.year, from: end))"
            }
        case .month:
            return monthNav.string(from: viewModel.selectedDate)
        }
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }

    private func makeDateFormatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = format
        return f
    }

    // MARK: Day View

    private var dayView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(dayHeaderString(viewModel.selectedDate))
                    .font(.title3).fontWeight(.bold)
                    .padding(.horizontal, 16).padding(.top, 8)

                workList(for: viewModel.selectedDate)
            }
            .padding(.bottom, 80)
        }
    }

    private func dayHeaderString(_ date: Date) -> String {
        makeDateFormatter(appLanguage == "ko" ? "EEEE, M월 d, yyyy" : "EEEE, MMMM d, yyyy").string(from: date)
    }

    private func weekDayHeaderString(_ date: Date) -> String {
        makeDateFormatter(appLanguage == "ko" ? "EEEE, M월 d" : "EEEE, MMMM d").string(from: date)
    }

    // MARK: Week View

    private var weekView: some View {
        let start = viewModel.weekStart(for: viewModel.weekAnchor)
        let days = (0 ..< 7).map { viewModel.cal.date(byAdding: .day, value: $0, to: start)! }

        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(days, id: \.self) { day in
                    let isSelected = viewModel.cal.isDate(day, inSameDayAs: viewModel.selectedDate)
                    let isToday = viewModel.cal.isDateInToday(day)
                    let isPayday = viewModel.isPayday(day)
                    let dayWorks = viewModel.worksForDate(day)
                    let uniqueWeekColors: [Color] = {
                        var seen: [WorkColor] = []
                        for s in dayWorks { if !seen.contains(s.workColor) { seen.append(s.workColor) } }
                        return seen.map { $0.color }
                    }()
                    let maxWeekDots = 3
                    let weekday = viewModel.cal.component(.weekday, from: day) // 1=Sun, 7=Sat
                    let isSat = weekday == 7
                    let isSun = weekday == 1
                    let isCurrentMonth = viewModel.cal.isDate(day, equalTo: viewModel.weekAnchor, toGranularity: .month)

                    VStack(spacing: 3) {
                        Text(makeDateFormatter("E").string(from: day))
                            .font(.caption.weight(.bold))
                            .foregroundColor(isSat ? .blue : isSun ? .red : .secondary)

                        Button {
                            if viewModel.cal.isDate(viewModel.selectedDate, inSameDayAs: day) { viewModel.addingWork = true }
                            else { viewModel.selectedDate = day }
                        } label: {
                            Text(WorksCalendarViewModel.dayNumFormatter.string(from: day))
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundColor(
                                    isSelected ? .white :
                                        !isCurrentMonth ? Color(.systemGray3) :
                                        isSat ? .blue : isSun ? .red : .primary
                                )
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(isSelected ? Color.accentColor : Color.clear))
                                .overlay(isToday ? Circle().stroke(Color.accentColor, lineWidth: 1.5) : nil)
                                .overlay(alignment: .topTrailing) {
                                    if isPayday { Text("💰").font(.system(size: 11)).offset(x: 4, y: -4) }
                                }
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)

                        if !dayWorks.isEmpty {
                            HStack(spacing: 3) {
                                ForEach(0 ..< min(uniqueWeekColors.count, maxWeekDots), id: \.self) { idx in
                                    Circle()
                                        .fill(uniqueWeekColors[idx])
                                        .frame(width: 5, height: 5)
                                }
                            }
                        } else {
                            Color.clear.frame(height: 5)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            }
            .padding(.horizontal, 8)

            Divider().padding(.top, 4)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(weekDayHeaderString(viewModel.selectedDate))
                        .font(.title3).fontWeight(.bold)
                        .padding(.horizontal, 16).padding(.top, 8)

                    workList(for: viewModel.selectedDate)
                }
                .padding(.bottom, 80)
            }
        }
    }

    // MARK: Month View

    private var monthView: some View {
        let days = viewModel.generateMonthDays(for: viewModel.selectedDate)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

        let headerDays: [Date] = {
            let cal = viewModel.cal
            let start = viewModel.weekStartsOnSunday
                ? cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: viewModel.selectedDate))!
                : {
                    let d = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: viewModel.selectedDate))!
                    return cal.date(byAdding: .day, value: 1, to: d)!
                }()
            return (0 ..< 7).map { cal.date(byAdding: .day, value: $0, to: start)! }
        }()

        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(headerDays, id: \.self) { day in
                    let weekday = viewModel.cal.component(.weekday, from: day)
                    let isSat = weekday == 7
                    let isSun = weekday == 1
                    Text(makeDateFormatter("E").string(from: day))
                        .font(.caption.weight(.bold))
                        .foregroundColor(isSat ? .blue : isSun ? .red : .secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .padding(.bottom, 3)

            LazyVGrid(columns: columns, spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day {
                        monthDayCell(day)
                    } else {
                        Color.clear.frame(height: 50)
                    }
                }
            }
            .padding(.horizontal, 8)

            Divider().padding(.top, 4)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(weekDayHeaderString(viewModel.selectedDate))
                        .font(.title3).fontWeight(.bold)
                        .padding(.horizontal, 16).padding(.top, 8)

                    workList(for: viewModel.selectedDate)
                }
                .padding(.bottom, 80)
            }
        }
    }

    @ViewBuilder
    private func monthDayCell(_ day: Date) -> some View {
        let isSelected = viewModel.cal.isDate(day, inSameDayAs: viewModel.selectedDate)
        let isToday = viewModel.cal.isDateInToday(day)
        let isPayday = viewModel.isPayday(day)
        let isCurrentMonth = viewModel.cal.isDate(day, equalTo: viewModel.selectedDate, toGranularity: .month)
        let dayWorks = viewModel.worksForDate(day)
        let uniqueColors: [Color] = {
            var seen: [WorkColor] = []
            for s in dayWorks {
                if !seen.contains(s.workColor) { seen.append(s.workColor) }
            }
            return seen.map { $0.color }
        }()
        let maxDots = 3
        let weekday = viewModel.cal.component(.weekday, from: day)
        let isSat = weekday == 7
        let isSun = weekday == 1
        let baseColor: Color = isSat ? .blue : isSun ? .red : .primary

        VStack(spacing: 3) {
            Button {
                if viewModel.cal.isDate(viewModel.selectedDate, inSameDayAs: day) { viewModel.addingWork = true }
                else { viewModel.selectedDate = day }
            } label: {
                Text(WorksCalendarViewModel.dayNumFormatter.string(from: day))
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(
                        isSelected ? .white :
                            !isCurrentMonth ? Color(.systemGray3) :
                            baseColor
                    )
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(isSelected ? Color.accentColor : Color.clear))
                    .overlay(isToday ? Circle().stroke(Color.accentColor, lineWidth: 1.5) : nil)
                    .overlay(alignment: .topTrailing) {
                        if isPayday { Text("💰").font(.system(size: 11)).offset(x: 4, y: -4) }
                    }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)

            if !dayWorks.isEmpty {
                HStack(spacing: 3) {
                    ForEach(0 ..< min(uniqueColors.count, maxDots), id: \.self) { idx in
                        Circle()
                            .fill(uniqueColors[idx])
                            .frame(width: 5, height: 5)
                    }
                }
            } else {
                Color.clear.frame(height: 5)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 3)
    }

    // MARK: Work List

    @ViewBuilder
    private func workList(for date: Date) -> some View {
        let list = viewModel.worksForDate(date)
        if list.isEmpty {
            addWorkButton
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
        } else {
            ForEach(list) { work in
                workCard(work)
                    .onTapGesture { viewModel.detailWork = work }
            }
            addWorkButton
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .padding(.bottom, 20)
        }
    }

    private var addWorkButton: some View {
        Button { viewModel.addingWork = true } label: {
            Image(systemName: "plus")
                .font(.title2).fontWeight(.semibold)
                .foregroundColor(.primary)
                .frame(width: 56, height: 56)
                .background(Color(.secondarySystemBackground))
                .clipShape(Circle())
        }
    }

    @ViewBuilder
    private func workCard(_ work: Work) -> some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(work.workColor.color)
                .frame(width: 4)
                .cornerRadius(2)

            VStack(alignment: .leading, spacing: 3) {
                Text("\(timeString(work.startTime)) ~ \(timeString(work.endTime))")
                    .font(.subheadline).fontWeight(.semibold)
                Text("\(work.name) • \(fmtHours(work.totalWorkHours))")
                    .font(.caption).foregroundColor(.secondary)
                if !work.memo.isEmpty {
                    Text(work.memo).font(.caption).foregroundColor(.secondary)
                }
            }

            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
        .padding(.horizontal, 16)
    }
}
