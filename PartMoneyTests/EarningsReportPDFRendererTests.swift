//
//  EarningsReportPDFRendererTests.swift
//  PartMoneyTests
//

import Foundation
import PDFKit
import Testing
@testable import PartMoney

@MainActor
struct EarningsReportPDFRendererTests {
    private let cal = Calendar.current

    private func row(_ day: Int) -> EarningsReport.Row {
        let date = cal.date(from: DateComponents(year: 2026, month: 12, day: day))!
        return EarningsReport.Row(date: date, startTime: date, endTime: date, breakHours: 1,
                                  workHours: 8, otHours: 0, pay: 80000, currency: .krw)
    }

    private func report(rows: Int, workplace: String = "카페") -> EarningsReport {
        let start = cal.date(from: DateComponents(year: 2026, month: 12, day: 1))!
        let end = cal.date(from: DateComponents(year: 2027, month: 1, day: 1))!
        let list = (0..<rows).map { row($0 % 28 + 1) }
        let totals = rows == 0 ? [] : [EarningsReport.CurrencyTotal(
            currency: .krw, workHours: Double(rows) * 8, otHours: 0, pay: Double(rows) * 80000,
            rate: 10000, otMultiplier: 1.5)]
        return EarningsReport(workplace: workplace, start: start, end: end, rows: list, totals: totals)
    }

    @Test func noRowsStillGivesOnePage() {
        #expect(EarningsReportPDFRenderer.pageRows(for: report(rows: 0)).count == 1)
    }

    @Test func rowsSplitAtThePageSizeWithoutEmptyPages() {
        let per = EarningsReportPDFRenderer.rowsPerPage
        #expect(EarningsReportPDFRenderer.pageRows(for: report(rows: per)).count == 1)
        #expect(EarningsReportPDFRenderer.pageRows(for: report(rows: per + 1)).count == 2)
        #expect(EarningsReportPDFRenderer.pageRows(for: report(rows: per * 2 + 1)).count == 3)
    }

    @Test func writesAPDFWithOnePagePerChunk() throws {
        let r = report(rows: EarningsReportPDFRenderer.rowsPerPage + 3)
        let url = try EarningsReportPDFRenderer.writePDF(for: r, language: "ko")
        #expect(url.pathExtension == "pdf")
        let doc = try #require(PDFDocument(url: url))
        #expect(doc.pageCount == 2)
    }

    @Test func fileNameHasNoPathSeparators() throws {
        let url = try EarningsReportPDFRenderer.writePDF(for: report(rows: 1, workplace: "A/B:C"), language: "en")
        #expect(!url.lastPathComponent.contains("/"))
        #expect(!url.lastPathComponent.contains(":"))
        #expect(FileManager.default.fileExists(atPath: url.path))
    }

    @Test func hoursNeverPrintSixtyMinutes() {
        #expect(EarningsReportPageView.formatHours(24.999999999999996) == "25h")
        #expect(EarningsReportPageView.formatHours(8.5) == "8h 30m")
        #expect(EarningsReportPageView.formatHours(8) == "8h")
    }

    @Test func fullLastPageLeavesRoomForTotalsAndFooter() {
        #expect(EarningsReportPDFRenderer.rowsPerPage <= 20)
    }
}
