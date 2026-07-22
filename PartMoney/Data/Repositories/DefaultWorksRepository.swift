//
//  DefaultWorksRepository.swift
//  PartMoney
//

import Foundation

final class DefaultWorksRepository: WorksRepository {
    private static let key = "worksLog.works"
    private let storage: UserDefaultsStorage

    init(storage: UserDefaultsStorage = UserDefaultsStorage()) {
        self.storage = storage
    }

    func fetchWorks() -> [Work] {
        storage.load([Work].self, forKey: Self.key, default: [])
    }

    func save(_ works: [Work]) {
        storage.save(works, forKey: Self.key)
    }
}
