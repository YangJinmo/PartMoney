//
//  DefaultWorksRepository.swift
//  PartMoney
//

import Foundation

final class DefaultWorksRepository: WorksRepository {
    private let storage: UserDefaultsStorage

    init(storage: UserDefaultsStorage = UserDefaultsStorage()) {
        self.storage = storage
    }

    func fetchWorks() -> [Work] {
        storage.load([Work].self, forKey: UserDefaultsKey.works, default: [])
    }

    func save(_ works: [Work]) {
        storage.save(works, forKey: UserDefaultsKey.works)
    }
}
