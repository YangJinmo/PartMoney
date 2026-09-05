//
//  AppUpdateViewModel.swift
//  PartMoney
//

import Combine
import Foundation

@MainActor
final class AppUpdateViewModel: ObservableObject {
    @Published private(set) var result: VersionCheckResult = .upToDate

    private let useCase: VersionCheckUseCase

    init(useCase: VersionCheckUseCase) {
        self.useCase = useCase
    }

    func checkVersion() async {
        result = await useCase.checkVersion()
    }
}
