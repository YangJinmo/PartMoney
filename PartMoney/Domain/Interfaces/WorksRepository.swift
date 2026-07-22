//
//  WorksRepository.swift
//  PartMoney
//
//  Domain-layer contract for Work persistence. Implemented in Data/Repositories.
//

import Foundation

protocol WorksRepository {
    func fetchWorks() -> [Work]
    func save(_ works: [Work])
}
