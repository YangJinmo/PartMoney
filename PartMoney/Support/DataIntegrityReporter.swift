//
//  DataIntegrityReporter.swift
//  PartMoney
//
//  Cross-cutting channel for surfacing silent persistence failures to the UI.
//  UserDefaultsStorage reports into it; ContentView observes it and shows an
//  alert — previously a corrupt/unencodable payload just silently fell back
//  to an empty default with no visible sign anything went wrong.
//

import Combine
import Foundation

@MainActor
final class DataIntegrityReporter: ObservableObject {
    @Published var message: String?

    nonisolated func reportLoadFailure(key: String) {
        let label = Self.displayName(forKey: key)
        Task { @MainActor in
            self.message = ls(
                "Some saved data (\(label)) couldn't be read and was reset to default.",
                "저장된 데이터(\(label))를 불러오지 못해 기본값으로 초기화되었습니다."
            )
        }
    }

    nonisolated func reportSaveFailure(key: String) {
        let label = Self.displayName(forKey: key)
        Task { @MainActor in
            self.message = ls(
                "Failed to save changes (\(label)). Please try again.",
                "변경사항(\(label))을 저장하지 못했습니다. 다시 시도해주세요."
            )
        }
    }

    /// Maps an internal storage key to a label a user can actually make sense of —
    /// the raw key string (e.g. "worksLog.settings") is an implementation detail.
    /// Reads the language preference directly (rather than via `ls()`) since `ls()`
    /// is implicitly main-actor-isolated under this project's default actor isolation,
    /// and this needs to run from a nonisolated context.
    private nonisolated static func displayName(forKey key: String) -> String {
        let isKorean = UserDefaults.standard.string(forKey: UserDefaultsKey.language) == "ko"
        switch key {
        case UserDefaultsKey.works: return isKorean ? "근무 기록" : "your logged shifts"
        case UserDefaultsKey.presets: return isKorean ? "근무 프리셋" : "your work presets"
        case UserDefaultsKey.settings: return isKorean ? "설정" : "your settings"
        default: return isKorean ? "일부 데이터" : "some data"
        }
    }
}
