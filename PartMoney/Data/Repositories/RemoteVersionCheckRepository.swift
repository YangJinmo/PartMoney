//
//  RemoteVersionCheckRepository.swift
//  PartMoney
//
//  Fetches version.json straight from this repo's GitHub raw content — no
//  backend server needed. To change force/optional-update behavior, edit
//  version.json and push; no App Store review required.
//

import Foundation

final class RemoteVersionCheckRepository: VersionCheckRepository {
    private let url: URL
    private let session: URLSession

    init(
        url: URL = URL(string: "https://raw.githubusercontent.com/YangJinmo/PartMoney/main/version.json")!,
        session: URLSession = .shared
    ) {
        self.url = url
        self.session = session
    }

    func fetchVersionInfo() async throws -> AppVersionInfo {
        let (data, _) = try await session.data(from: url)
        return try JSONDecoder().decode(AppVersionInfo.self, from: data)
    }
}
