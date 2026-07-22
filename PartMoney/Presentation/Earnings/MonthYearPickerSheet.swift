//
//  MonthYearPickerSheet.swift
//  PartMoney
//

import SwiftUI

struct MonthYearPickerSheet: View {
    @Binding var anchorDate: Date
    let period: WorkEarningsViewModel.Period
    let appLanguage: String
    @Binding var isPresented: Bool

    @State private var pickerYear: Int
    private let cal = Calendar.current
    private let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    private let monthsKo = ["1월", "2월", "3월", "4월", "5월", "6월", "7월", "8월", "9월", "10월", "11월", "12월"]

    init(anchorDate: Binding<Date>, period: WorkEarningsViewModel.Period, appLanguage: String, isPresented: Binding<Bool>) {
        _anchorDate = anchorDate
        self.period = period
        self.appLanguage = appLanguage
        _isPresented = isPresented
        _pickerYear = State(initialValue: Calendar.current.component(.year, from: anchorDate.wrappedValue))
    }

    private var currentMonth: Int { cal.component(.month, from: anchorDate) }

    var body: some View {
        VStack(spacing: 24) {
            Text(period == .yearly
                ? (appLanguage == "ko" ? "연도 선택" : "Select Year")
                : (appLanguage == "ko" ? "월 및 연도 선택" : "Select Month & Year"))
                .font(.title2).fontWeight(.bold)
                .padding(.top, 24)

            // Year navigator
            HStack(spacing: 32) {
                Button { pickerYear -= 1 } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                }
                Text("\(pickerYear)")
                    .font(.system(size: 28, weight: .bold))
                    .frame(minWidth: 80, alignment: .center)
                Button { pickerYear += 1 } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                }
            }

            if period != .yearly {
                // 4x3 month grid
                let cols = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
                LazyVGrid(columns: cols, spacing: 10) {
                    ForEach(1 ... 12, id: \.self) { m in
                        let isSelected = (m == currentMonth && pickerYear == cal.component(.year, from: anchorDate))
                        Button {
                            var comps = DateComponents()
                            comps.year = pickerYear
                            comps.month = m
                            comps.day = 1
                            if let date = cal.date(from: comps) { anchorDate = date }
                            isPresented = false
                        } label: {
                            Text(appLanguage == "ko" ? monthsKo[m - 1] : months[m - 1])
                                .font(.system(size: 15, weight: isSelected ? .semibold : .regular))
                                .foregroundColor(isSelected ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(isSelected ? Color.accentColor : Color(.tertiarySystemBackground))
                                .cornerRadius(10)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)
            }

            if period == .yearly {
                Button {
                    var comps = DateComponents()
                    comps.year = pickerYear; comps.month = 1; comps.day = 1
                    if let date = cal.date(from: comps) { anchorDate = date }
                    isPresented = false
                } label: {
                    Text(appLanguage == "ko" ? "확인" : "Done")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.accentColor).cornerRadius(12)
                }
                .padding(.horizontal, 24)
            }

            Button {
                isPresented = false
            } label: {
                Text(appLanguage == "ko" ? "취소" : "Cancel")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.accentColor)
            }
            .padding(.bottom, 16)
        }
        .background(Color(.systemBackground))
    }
}
