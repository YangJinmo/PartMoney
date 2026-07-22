//
//  PartMoneyApp.swift
//  PartMoney
//
//  Created by Jmy on 7/17/26.
//

import SwiftUI

@main
struct PartMoneyApp: App {
    @AppStorage("appTintColor") private var tintRaw: String = WorkColor.green.rawValue

    var body: some Scene {
        WindowGroup {
            ContentView()
                .tint(WorkColor(rawValue: tintRaw)?.color ?? .green)
        }
    }
}
