//
//  VersionCheckUseCaseTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

struct VersionCheckUseCaseTests {
    private func makeUseCase(current: String, info: AppVersionInfo) -> DefaultVersionCheckUseCase {
        let repo = FakeVersionCheckRepository()
        repo.result = .success(info)
        return DefaultVersionCheckUseCase(repository: repo, currentVersionProvider: { current })
    }

    @Test func upToDateWhenCurrentMatchesLatest() async {
        let info = AppVersionInfo(latestVersion: "1.2.0", minimumSupportedVersion: "1.0.0", message: "", storeUrl: "")
        let useCase = makeUseCase(current: "1.2.0", info: info)

        #expect(await useCase.checkVersion() == .upToDate)
    }

    @Test func updateAvailableWhenBehindLatestButAboveMinimum() async {
        let info = AppVersionInfo(latestVersion: "1.2.0", minimumSupportedVersion: "1.0.0", message: "msg", storeUrl: "url")
        let useCase = makeUseCase(current: "1.1.0", info: info)

        #expect(await useCase.checkVersion() == .updateAvailable(info))
    }

    @Test func updateRequiredWhenBelowMinimumSupportedVersion() async {
        let info = AppVersionInfo(latestVersion: "1.2.0", minimumSupportedVersion: "1.1.0", message: "msg", storeUrl: "url")
        let useCase = makeUseCase(current: "1.0.0", info: info)

        #expect(await useCase.checkVersion() == .updateRequired(info))
    }

    @Test func failedWhenRepositoryFetchThrows() async {
        let repo = FakeVersionCheckRepository()
        repo.result = .failure(FakeNetworkError())
        let useCase = DefaultVersionCheckUseCase(repository: repo, currentVersionProvider: { "1.0.0" })

        #expect(await useCase.checkVersion() == .failed)
    }
}

struct AppVersionComparisonTests {
    @Test func detectsOlderPatchVersion() {
        #expect(isVersion("1.0.0", olderThan: "1.0.1"))
        #expect(!isVersion("1.0.1", olderThan: "1.0.0"))
    }

    @Test func treatsMissingComponentsAsZero() {
        #expect(isVersion("1.0", olderThan: "1.0.1"))
        #expect(!isVersion("1.0.1", olderThan: "1.0"))
    }

    @Test func equalVersionsAreNeitherOlder() {
        #expect(!isVersion("1.0.0", olderThan: "1.0.0"))
    }

    @Test func comparesComponentsNumericallyNotLexicographically() {
        #expect(isVersion("1.9.0", olderThan: "1.10.0"))
    }
}
