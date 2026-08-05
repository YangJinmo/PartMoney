//
//  WorksUseCaseTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct WorksUseCaseTests {
    private func makeWork(name: String = "Shift", rate: Double = 10000) -> Work {
        let start = Date()
        let end = start.addingTimeInterval(8 * 3600)
        return Work(date: start, name: name, startTime: start, endTime: end,
                    breakHours: 1, rate: rate, currency: .krw,
                    otHours: 0, otMultiplier: 1.5, memo: "")
    }

    @Test func saveInsertsNewWork() {
        let repo = FakeWorksRepository()
        let useCase = DefaultWorksUseCase(repository: repo)
        let work = makeWork()

        useCase.save(work)

        #expect(repo.works.count == 1)
        #expect(repo.works.first?.id == work.id)
    }

    @Test func saveUpsertsExistingWorkById() {
        let repo = FakeWorksRepository()
        let useCase = DefaultWorksUseCase(repository: repo)
        var work = makeWork(name: "Original")
        useCase.save(work)

        work.name = "Renamed"
        useCase.save(work)

        #expect(repo.works.count == 1)
        #expect(repo.works.first?.name == "Renamed")
    }

    @Test func deleteRemovesWorkById() {
        let repo = FakeWorksRepository()
        let useCase = DefaultWorksUseCase(repository: repo)
        let work = makeWork()
        useCase.save(work)

        useCase.delete(work)

        #expect(repo.works.isEmpty)
    }

    @Test func deleteLeavesOtherWorksUntouched() {
        let repo = FakeWorksRepository()
        let useCase = DefaultWorksUseCase(repository: repo)
        let keep = makeWork(name: "Keep")
        let remove = makeWork(name: "Remove")
        useCase.save(keep)
        useCase.save(remove)

        useCase.delete(remove)

        #expect(repo.works.map(\.id) == [keep.id])
    }
}
