//
//  AppVersionInfo.swift
//  PartMoney
//
//  Domain entity for the remote version-check config (see version.json at the
//  repo root, fetched via raw.githubusercontent.com — no backend needed).
//

import Foundation

struct AppVersionInfo: Codable, Equatable {
    let latestVersion: String
    let minimumSupportedVersion: String
    let message: String
    let storeUrl: String
}
