//
//  ContentView.swift
//  PartMoney
//
//  Created by Jmy on 7/17/26.
//

import SwiftUI

struct ContentView: View {
    let container: AppDIContainer
    @AppStorage(kAppLanguageKey) private var appLanguage: String = "en"
    @State private var selectedTab: Int = 1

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

            NavigationStack { WorkSettingsView(container: container) }
                .tabItem {
                    Label(ls("Settings", "설정"), systemImage: "gearshape")
                }
                .tag(4)
        }
    }
}
