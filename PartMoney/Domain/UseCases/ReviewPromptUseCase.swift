//
//  ReviewPromptUseCase.swift
//  PartMoney
//
//  Decides when it is reasonable to ask for an App Store rating: only after the user
//  has logged several shifts (they have seen the app work), at most once per app
//  version, and not again within a cooldown. The system additionally caps the prompt
//  at three appearances per 365 days; this policy is the app's own, stricter limit.
//

import Foundation

protocol ReviewPromptUseCase {
    func shouldRequestReview(now: Date, appVersion: String) -> Bool
    func markRequested(now: Date, appVersion: String)
}

final class DefaultReviewPromptUseCase: ReviewPromptUseCase {
    static let minimumWorks = 5
    static let cooldownDays = 90

    private let worksRepository: WorksRepository
    private let repository: ReviewPromptRepository

    init(worksRepository: WorksRepository, repository: ReviewPromptRepository) {
        self.worksRepository = worksRepository
        self.repository = repository
    }

    func shouldRequestReview(now: Date, appVersion: String) -> Bool {
        guard worksRepository.fetchWorks().count >= Self.minimumWorks else { return false }
        let state = repository.fetchState()
        if state.lastPromptVersion == appVersion { return false }
        if let last = state.lastPromptDate {
            let days = Calendar.current.dateComponents([.day], from: last, to: now).day ?? 0
            if days < Self.cooldownDays { return false }
        }
        return true
    }

    func markRequested(now: Date, appVersion: String) {
        repository.save(ReviewPromptState(lastPromptDate: now, lastPromptVersion: appVersion))
    }
}
