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

    var body: some Scene {
        WindowGroup {
            ContentView(container: container)
                .preferredColorScheme(AppAppearance(storedValue: appearanceRaw).colorScheme)
                .tint(WorkColor(rawValue: tintRaw)?.color ?? .green)
                .task { container.entitlementRepository.startObservingTransactions() }
        }
    }
}
