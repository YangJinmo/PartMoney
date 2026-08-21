//
//  WorkDetailViewModelTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct WorkDetailViewModelTests {
    private func makeWork(name: String = "Shift") -> Work {
        let start = Date()
        let end = start.addingTimeInterval(8 * 3600)
        return Work(date: start, name: name, startTime: start, endTime: end,
                    breakHours: 1, rate: 10000, currency: .krw,
                    otHours: 0, otMultiplier: 1.5, memo: "")
    }

    @Test func initSetsCurrentWorkAndDefaultsShowEditToFalse() {
        let work = makeWork()
        let vm = WorkDetailViewModel(work: work)

        #expect(vm.currentWork.id == work.id)
        #expect(vm.showEdit == false)
    }

    @Test func applyUpdateReplacesCurrentWork() {
        let vm = WorkDetailViewModel(work: makeWork(name: "Original"))
        let updated = makeWork(name: "Updated")

        vm.applyUpdate(updated)

        #expect(vm.currentWork.id == updated.id)
        #expect(vm.currentWork.name == "Updated")
    }
}
