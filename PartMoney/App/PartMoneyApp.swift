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
    private let container = AppDIContainer()

    var body: some Scene {
        WindowGroup {
            ContentView(container: container)
                .tint(WorkColor(rawValue: tintRaw)?.color ?? .green)
                .task { container.entitlementRepository.startObservingTransactions() }
        }
    }
}
