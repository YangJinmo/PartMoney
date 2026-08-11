//
//  ContentView.swift
//  PartMoney
//
//  Created by Jmy on 7/17/26.
//

import SwiftUI

struct ContentView: View {
    let container: AppDIContainer
    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @State private var selectedTab: Int = 1
    @ObservedObject private var dataIntegrityReporter: DataIntegrityReporter

    init(container: AppDIContainer) {
        self.container = container
        _dataIntegrityReporter = ObservedObject(wrappedValue: container.dataIntegrityReporter)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            WorkHomeView(container: container)
                .tabItem {
                    Label(ls("Home", "홈"), systemImage: "house")
                }
                .tag(0)

            WorksCalendarView(container: container)
                .tabItem {
                    Label(ls("Calendar", "캘린더"), systemImage: "calendar")
                }
                .tag(1)

            WorkPresetsView(container: container)
                .tabItem {
                    Label(ls("Presets", "근무 프리셋"), systemImage: "list.bullet.rectangle")
                }
                .tag(2)

            WorkEarningsView(container: container)
                .tabItem {
                    Label(ls("Pay", "급여"), systemImage: "dollarsign.circle")
                }
                .tag(3)

            WorkSettingsView(container: container)
                .tabItem {
                    Label(ls("Settings", "설정"), systemImage: "gearshape")
                }
                .tag(4)
        }
        .alert(
            ls("Data Issue", "데이터 문제"),
            isPresented: Binding(
                get: { dataIntegrityReporter.message != nil },
                set: { if !$0 { dataIntegrityReporter.message = nil } }
            )
        ) {
            Button(ls("OK", "확인")) { dataIntegrityReporter.message = nil }
        } message: {
            Text(dataIntegrityReporter.message ?? "")
        }
    }
}
