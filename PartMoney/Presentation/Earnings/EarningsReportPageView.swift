//
//  EarningsReportPageView.swift
//  PartMoney
//
//  One A4 page (595x842pt) of the earnings report. Rendered to PDF by
//  EarningsReportPDFRenderer, so it uses a fixed size and light colors only.
//

import SwiftUI

struct EarningsReportPageView: View {
    static let pageSize = CGSize(width: 595, height: 842)

    let report: EarningsReport
    let rows: [EarningsReport.Row]
    let pageNumber: Int
    let pageCount: Int
    let language: String

    private var isKo: Bool { language == "ko" }
    private var isLastPage: Bool { pageNumber == pageCount }

    private func text(_ en: String, _ ko: String) -> String { isKo ? ko : en }

    private func format(_ date: Date, _ pattern: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: isKo ? "ko_KR" : "en_US")
        f.dateFormat = pattern
        return f.string(from: date)
    }

    private func hours(_ value: Double) -> String { Self.formatHours(value) }

    /// Rounds to whole minutes first so float error can't print "Xh 60m".
    static func formatHours(_ value: Double) -> String {
        let minutes = Int((value * 60).rounded())
        let h = minutes / 60, m = minutes % 60
        return m == 0 ? "\(h)h" : "\(h)h \(m)m"
    }

    private var periodLabel: String {
        let last = Calendar.current.date(byAdding: .day, value: -1, to: report.end) ?? report.end
        let pattern = isKo ? "yyyy.M.d" : "MMM d, yyyy"
        return "\(format(report.start, pattern)) – \(format(last, pattern))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(text("Work Record & Pay Statement", "근무 기록 및 급여 산출 내역"))
                    .font(.system(size: 20, weight: .bold))
                Text(report.workplace).font(.system(size: 15, weight: .semibold))
                Text(periodLabel).font(.system(size: 12)).foregroundColor(.gray)
            }
            .padding(.bottom, 16)

            tableHeader
            Divider()
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                tableRow(row)
                Divider().opacity(0.4)
            }

            Spacer(minLength: 0)

            if isLastPage { totalsSection }

            HStack {
                Text(text("Based on values recorded in the app", "앱에서 기록한 값 기준"))
                Spacer()
                Text("\(pageNumber) / \(pageCount)")
            }
            .font(.system(size: 10))
            .foregroundColor(.gray)
            .padding(.top, 12)
        }
        .padding(36)
        .frame(width: Self.pageSize.width, height: Self.pageSize.height, alignment: .topLeading)
        .background(Color.white)
        .foregroundColor(.black)
        .environment(\.colorScheme, .light)
    }

    private var tableHeader: some View {
        HStack(spacing: 0) {
            cell(text("Date", "날짜"), width: 86, bold: true)
            cell(text("In", "출근"), width: 48, bold: true)
            cell(text("Out", "퇴근"), width: 48, bold: true)
            cell(text("Break", "휴게"), width: 44, bold: true)
            cell(text("Hours", "근무"), width: 58, bold: true)
            cell(text("OT", "초과"), width: 48, bold: true)
            cell(text("Amount", "금액"), width: 100, bold: true, alignment: .trailing)
        }
        .padding(.bottom, 4)
    }

    private func tableRow(_ row: EarningsReport.Row) -> some View {
        HStack(spacing: 0) {
            cell(format(row.date, isKo ? "M/d (E)" : "EEE, MMM d"), width: 86)
            cell(format(row.startTime, "HH:mm"), width: 48)
            cell(format(row.endTime, "HH:mm"), width: 48)
            cell(hours(row.breakHours), width: 44)
            cell(hours(row.workHours), width: 58)
            cell(row.otHours > 0 ? hours(row.otHours) : "-", width: 48)
            cell(row.currency.formatted(row.pay), width: 100, alignment: .trailing)
        }
        .frame(height: 24)
    }

    private func cell(_ value: String, width: CGFloat, bold: Bool = false,
                      alignment: Alignment = .leading) -> some View {
        Text(value)
            .font(.system(size: 11, weight: bold ? .semibold : .regular))
            .frame(width: width, alignment: alignment)
    }

    private var totalsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()
            ForEach(Array(report.totals.enumerated()), id: \.offset) { _, total in
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(text("Total", "합계") + " · " + total.currency.code)
                            .font(.system(size: 12, weight: .semibold))
                        Text(basisLine(total)).font(.system(size: 10)).foregroundColor(.gray)
                    }
                    Spacer()
                    Text(total.currency.formatted(total.pay)).font(.system(size: 16, weight: .bold))
                }
            }
        }
    }

    private func basisLine(_ total: EarningsReport.CurrencyTotal) -> String {
        var parts = [text("\(hours(total.workHours)) worked", "총 \(hours(total.workHours))")]
        if total.otHours > 0 { parts.append(text("OT \(hours(total.otHours))", "초과 \(hours(total.otHours))")) }
        if let rate = total.rate { parts.append(text("Rate", "시급") + " " + total.currency.formatted(rate)) }
        if let multiplier = total.otMultiplier, total.otHours > 0 {
            parts.append(text("OT ×\(multiplier)", "초과 ×\(multiplier)"))
        }
        return parts.joined(separator: " · ")
    }
}
