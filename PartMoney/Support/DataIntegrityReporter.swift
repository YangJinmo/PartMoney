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
        Task { @MainActor in
            self.message = ls(
                "Some saved data (\(key)) couldn't be read and was reset to default.",
                "저장된 데이터(\(key))를 불러오지 못해 기본값으로 초기화되었습니다."
            )
        }
    }

    nonisolated func reportSaveFailure(key: String) {
        Task { @MainActor in
            self.message = ls(
                "Failed to save changes (\(key)). Please try again.",
                "변경사항(\(key))을 저장하지 못했습니다. 다시 시도해주세요."
            )
        }
    }
}
