//
//  PartMoneyApp.swift
//  PartMoney
//
//  Created by Jmy on 7/17/26.
//

import SwiftUI

@main
struct PartMoneyApp: App {
    @AppStorage(UserDefaultsKey.tintColor) private var tintRaw: String = WorkColor.green.rawValue
    @AppStorage(UserDefaultsKey.appearance) private var appearanceRaw: String = AppAppearance.default.rawValue
    private let container = AppDIContainer()

    init() {
        // Korea-first: Korean is the default until the user picks a language in Settings.
        UserDefaults.standard.register(defaults: [UserDefaultsKey.language: AppLanguage.korean.rawValue])
    }

    var body: some Scene {
        WindowGroup {
            ContentView(container: container)
                .preferredColorScheme(AppAppearance(storedValue: appearanceRaw).colorScheme)
                .tint(WorkColor(rawValue: tintRaw)?.color ?? .green)
                .task { container.entitlementRepository.startObservingTransactions() }
        }
    }
}
