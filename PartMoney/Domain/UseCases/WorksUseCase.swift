//
//  WorksUseCase.swift
//  PartMoney
//
//  Application logic for logged work shifts. Depends only on WorksRepository.
//

import Foundation

protocol WorksUseCase {
    func fetchWorks() -> [Work]
    func save(_ work: Work)
    func delete(_ work: Work)
    func deleteAll()
}

final class DefaultWorksUseCase: WorksUseCase {
    private let repository: WorksRepository

    init(repository: WorksRepository) {
        self.repository = repository
    }

    func fetchWorks() -> [Work] {
        repository.fetchWorks()
    }

    func save(_ work: Work) {
        var works = repository.fetchWorks()
        if let idx = works.firstIndex(where: { $0.id == work.id }) {
            works[idx] = work
        } else {
            works.append(work)
        }
        repository.save(works)
    }

    func delete(_ work: Work) {
        var works = repository.fetchWorks()
        works.removeAll { $0.id == work.id }
        repository.save(works)
    }

    func deleteAll() {
        repository.save([])
    }
}
