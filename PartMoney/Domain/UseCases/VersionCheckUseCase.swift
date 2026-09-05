//
//  VersionCheckUseCase.swift
//  PartMoney
//
//  Compares the running app's version against the remote config to decide
//  whether an update is required (below minimumSupportedVersion — blocks the
//  app), merely available (below latestVersion — dismissible), or up to date.
//  A fetch failure fails open: .failed never blocks the app.
//

import Foundation

enum VersionCheckResult: Equatable {
    case upToDate
    case updateAvailable(AppVersionInfo)
    case updateRequired(AppVersionInfo)
    case failed
}

protocol VersionCheckUseCase {
    func checkVersion() async -> VersionCheckResult
}

final class DefaultVersionCheckUseCase: VersionCheckUseCase {
    private let repository: VersionCheckRepository
    private let currentVersionProvider: () -> String

    init(
        repository: VersionCheckRepository,
        currentVersionProvider: @escaping () -> String = DefaultVersionCheckUseCase.bundleShortVersion
    ) {
        self.repository = repository
        self.currentVersionProvider = currentVersionProvider
    }

    static func bundleShortVersion() -> String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    func checkVersion() async -> VersionCheckResult {
        let current = currentVersionProvider()
        guard let info = try? await repository.fetchVersionInfo() else {
            return .failed
        }
        if isVersion(current, olderThan: info.minimumSupportedVersion) {
            return .updateRequired(info)
        }
        if isVersion(current, olderThan: info.latestVersion) {
            return .updateAvailable(info)
        }
        return .upToDate
    }
}
