//
//  ReportExportViewModel.swift
//  PartMoney
//
//  Drives the report export flow: which workplaces can be exported for the
//  visible period, the report for one of them, and whether sharing is unlocked.
//

import Combine
import Foundation

@MainActor
final class ReportExportViewModel: ObservableObject {
    @Published private(set) var isUnlocked: Bool

    let workplaces: [String]
    private let works: [Work]
    private let start: Date
    private let end: Date
    private let entitlementRepository: EntitlementRepository

    init(works: [Work], start: Date, end: Date, entitlementRepository: EntitlementRepository) {
        self.works = works
        self.start = start
        self.end = end
        self.entitlementRepository = entitlementRepository
        self.workplaces = EarningsReportBuilder.workplaces(in: works, from: start, to: end)
        self.isUnlocked = entitlementRepository.hasUnlimitedPresets()
    }

    var canExport: Bool { !workplaces.isEmpty }

    func report(for workplace: String) -> EarningsReport {
        EarningsReportBuilder.build(workplace: workplace, works: works, from: start, to: end)
    }

    func refreshStatus() {
        isUnlocked = entitlementRepository.hasUnlimitedPresets()
    }
}
