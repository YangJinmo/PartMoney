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
    @StateObject private var updateViewModel: AppUpdateViewModel
    @State private var showForceUpdate = false
    @State private var showOptionalUpdate = false
    @State private var pendingUpdateInfo: AppVersionInfo?
    @Environment(\.openURL) private var openURL

    init(container: AppDIContainer) {
        self.container = container
        _dataIntegrityReporter = ObservedObject(wrappedValue: container.dataIntegrityReporter)
        _updateViewModel = StateObject(wrappedValue: container.makeAppUpdateViewModel())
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
        .task {
            await updateViewModel.checkVersion()
            switch updateViewModel.result {
            case .updateRequired(let info):
                pendingUpdateInfo = info
                showForceUpdate = true
            case .updateAvailable(let info):
                pendingUpdateInfo = info
                showOptionalUpdate = true
            case .upToDate, .failed:
                break
            }
        }
        .fullScreenCover(isPresented: $showForceUpdate) {
            if let info = pendingUpdateInfo {
                ForceUpdateView(info: info)
                    .interactiveDismissDisabled(true)
            }
        }
        .alert(
            ls("Update Available", "업데이트가 있습니다"),
            isPresented: $showOptionalUpdate,
            presenting: pendingUpdateInfo
        ) { info in
            Button(ls("Update", "업데이트")) {
                if let url = URL(string: info.storeUrl) { openURL(url) }
            }
            Button(ls("Later", "나중에"), role: .cancel) {}
        } message: { info in
            Text(info.message.isEmpty ? ls("A new version is available.", "새로운 버전이 있습니다.") : info.message)
        }
    }
}
