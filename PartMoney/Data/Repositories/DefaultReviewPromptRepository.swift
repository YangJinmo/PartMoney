//
//  DefaultReviewPromptRepository.swift
//  PartMoney
//

import Foundation

final class DefaultReviewPromptRepository: ReviewPromptRepository {
    private let storage: UserDefaultsStorage

    init(storage: UserDefaultsStorage = UserDefaultsStorage()) {
        self.storage = storage
    }

    func fetchState() -> ReviewPromptState {
        storage.load(ReviewPromptState.self, forKey: UserDefaultsKey.reviewPrompt, default: ReviewPromptState())
    }

    func save(_ state: ReviewPromptState) {
        storage.save(state, forKey: UserDefaultsKey.reviewPrompt)
    }
}
