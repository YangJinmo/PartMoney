//
//  ReviewPromptRepository.swift
//  PartMoney
//
//  Domain-layer contract for remembering when the App Store rating prompt was last
//  requested. Implemented in Data/Repositories.
//

import Foundation

struct ReviewPromptState: Codable, Equatable {
    var lastPromptDate: Date?
    var lastPromptVersion: String?
}

protocol ReviewPromptRepository {
    func fetchState() -> ReviewPromptState
    func save(_ state: ReviewPromptState)
}
