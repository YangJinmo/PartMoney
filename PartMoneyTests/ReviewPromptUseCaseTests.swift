//
//  ReviewPromptUseCaseTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct ReviewPromptUseCaseTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func makeWork() -> Work {
        let start = Date()
        return Work(date: start, name: "Shift", startTime: start, endTime: start.addingTimeInterval(8 * 3600),
                    breakHours: 1, rate: 10000, currency: .krw,
                    otHours: 0, otMultiplier: 1.5, memo: "")
    }

    private func makeUseCase(workCount: Int, state: ReviewPromptState = ReviewPromptState()) -> (DefaultReviewPromptUseCase, FakeReviewPromptRepository) {
        let worksRepo = FakeWorksRepository()
        worksRepo.works = (0..<workCount).map { _ in makeWork() }
        let promptRepo = FakeReviewPromptRepository()
        promptRepo.state = state
        return (DefaultReviewPromptUseCase(worksRepository: worksRepo, repository: promptRepo), promptRepo)
    }

    @Test func doesNotAskBeforeEnoughShiftsAreLogged() {
        let (useCase, _) = makeUseCase(workCount: DefaultReviewPromptUseCase.minimumWorks - 1)
        #expect(useCase.shouldRequestReview(now: now, appVersion: "1.0") == false)
    }

    @Test func asksOnceEnoughShiftsAreLogged() {
        let (useCase, _) = makeUseCase(workCount: DefaultReviewPromptUseCase.minimumWorks)
        #expect(useCase.shouldRequestReview(now: now, appVersion: "1.0") == true)
    }

    @Test func doesNotAskTwiceForTheSameVersion() {
        let (useCase, repo) = makeUseCase(workCount: 10)
        useCase.markRequested(now: now, appVersion: "1.0")
        #expect(repo.state.lastPromptVersion == "1.0")
        let later = now.addingTimeInterval(400 * 86_400)
        #expect(useCase.shouldRequestReview(now: later, appVersion: "1.0") == false)
    }

    @Test func doesNotAskAgainWithinTheCooldownEvenForANewVersion() {
        let state = ReviewPromptState(lastPromptDate: now, lastPromptVersion: "1.0")
        let (useCase, _) = makeUseCase(workCount: 10, state: state)
        let soon = now.addingTimeInterval(Double(DefaultReviewPromptUseCase.cooldownDays - 1) * 86_400)
        #expect(useCase.shouldRequestReview(now: soon, appVersion: "1.1") == false)
    }

    @Test func asksAgainForANewVersionAfterTheCooldown() {
        let state = ReviewPromptState(lastPromptDate: now, lastPromptVersion: "1.0")
        let (useCase, _) = makeUseCase(workCount: 10, state: state)
        let later = now.addingTimeInterval(Double(DefaultReviewPromptUseCase.cooldownDays) * 86_400)
        #expect(useCase.shouldRequestReview(now: later, appVersion: "1.1") == true)
    }
}
