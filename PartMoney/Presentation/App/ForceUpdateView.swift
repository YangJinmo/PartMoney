//
//  ForceUpdateView.swift
//  PartMoney
//
//  Full-screen, non-dismissible block shown when the running version is below
//  version.json's minimumSupportedVersion. There is deliberately no way out of
//  this screen except tapping through to the App Store — see ContentView's
//  `.interactiveDismissDisabled(true)` on the cover that presents it.
//

import SwiftUI

struct ForceUpdateView: View {
    let info: AppVersionInfo

    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 56))
                .foregroundColor(.accentColor)

            Text(ls("Update Required", "필수 업데이트"))
                .font(.title2)
                .fontWeight(.bold)

            Text(info.message.isEmpty
                 ? ls("Please update PartMoney to keep using it.", "계속 사용하려면 PartMoney를 업데이트해주세요.")
                 : info.message)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()

            Button {
                if let url = URL(string: info.storeUrl) { openURL(url) }
            } label: {
                Text(ls("Update Now", "지금 업데이트"))
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.accentColor)
                    .cornerRadius(12)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
