//
//  ReportExportViewModelTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct ReportExportViewModelTests {
    private let cal = Calendar.current
    private var start: Date { cal.date(from: DateComponents(year: 2026, month: 12, day: 1))! }
    private var end: Date { cal.date(from: DateComponents(year: 2027, month: 1, day: 1))! }

    private func work(_ name: String, day: Int) -> Work {
        let date = cal.date(from: DateComponents(year: 2026, month: 12, day: day))!
        let s = cal.date(bySettingHour: 9, minute: 0, second: 0, of: date)!
        let e = cal.date(bySettingHour: 18, minute: 0, second: 0, of: date)!
        return Work(date: date, name: name, startTime: s, endTime: e, breakHours: 1,
                    rate: 10000, currency: .krw, otHours: 0, otMultiplier: 1.5, memo: "")
    }

    private func makeViewModel(works: [Work], entitlement: FakeEntitlementRepository = FakeEntitlementRepository())
        -> ReportExportViewModel {
        ReportExportViewModel(works: works, start: start, end: end, entitlementRepository: entitlement)
    }

    @Test func listsEachWorkplaceOnce() {
        let vm = makeViewModel(works: [work("카페", day: 2), work("편의점", day: 3), work("카페", day: 4)])
        #expect(vm.workplaces == ["카페", "편의점"])
        #expect(vm.canExport)
    }

    @Test func noRecordsMeansNothingToExport() {
        let vm = makeViewModel(works: [])
        #expect(vm.workplaces.isEmpty)
        #expect(vm.canExport == false)
    }

    @Test func reportContainsOnlyTheChosenWorkplace() {
        let vm = makeViewModel(works: [work("카페", day: 2), work("편의점", day: 3)])
        let report = vm.report(for: "편의점")
        #expect(report.workplace == "편의점")
        #expect(report.rows.count == 1)
    }

    @Test func unlockedFollowsThePurchaseAfterRefresh() {
        let entitlement = FakeEntitlementRepository()
        let vm = makeViewModel(works: [work("카페", day: 2)], entitlement: entitlement)
        #expect(vm.isUnlocked == false)
        entitlement.unlimitedPresetsUnlocked = true
        vm.refreshStatus()
        #expect(vm.isUnlocked)
    }
}
