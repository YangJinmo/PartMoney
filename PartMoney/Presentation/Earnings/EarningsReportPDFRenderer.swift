//
//  EarningsReportPDFRenderer.swift
//  PartMoney
//
//  Splits a report into pages and renders each EarningsReportPageView into one
//  multi-page PDF in the temporary directory.
//

import SwiftUI

enum EarningsReportPDFRenderer {
    /// 20 rows leave room on a full last page for the title, up to three currency totals and the footer.
    static let rowsPerPage = 20

    enum RenderError: Error { case cannotCreateFile }

    /// Always at least one page, so an empty report still renders its header.
    static func pageRows(for report: EarningsReport) -> [[EarningsReport.Row]] {
        guard !report.rows.isEmpty else { return [[]] }
        return stride(from: 0, to: report.rows.count, by: rowsPerPage).map {
            Array(report.rows[$0..<min($0 + rowsPerPage, report.rows.count)])
        }
    }

    @MainActor
    static func writePDF(for report: EarningsReport, language: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName(for: report))
        try? FileManager.default.removeItem(at: url)

        var mediaBox = CGRect(origin: .zero, size: EarningsReportPageView.pageSize)
        guard let consumer = CGDataConsumer(url: url as CFURL),
              let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil)
        else { throw RenderError.cannotCreateFile }

        let pages = pageRows(for: report)
        for (index, rows) in pages.enumerated() {
            let page = EarningsReportPageView(report: report, rows: rows, pageNumber: index + 1,
                                              pageCount: pages.count, language: language)
            let renderer = ImageRenderer(content: page)
            renderer.render { _, draw in
                context.beginPDFPage(nil)
                draw(context)
                context.endPDFPage()
            }
        }
        context.closePDF()
        return url
    }

    private static func fileName(for report: EarningsReport) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        let last = Calendar.current.date(byAdding: .day, value: -1, to: report.end) ?? report.end
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let safeName = report.workplace.components(separatedBy: invalid).joined(separator: "_")
        return "\(safeName)_\(f.string(from: report.start))~\(f.string(from: last)).pdf"
    }
}
