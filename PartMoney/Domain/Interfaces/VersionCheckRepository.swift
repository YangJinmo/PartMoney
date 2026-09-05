//
//  VersionCheckRepository.swift
//  PartMoney
//
//  Domain-layer contract for fetching the remote version config. Implemented in
//  Data/Repositories against the static version.json hosted in this repo.
//

import Foundation

protocol VersionCheckRepository {
    func fetchVersionInfo() async throws -> AppVersionInfo
}
