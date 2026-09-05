//
//  PaywallView.swift
//  PartMoney
//
//  Shown when a user hits the free work-preset limit. `onUpgrade` currently
//  unlocks the entitlement directly (see DefaultEntitlementRepository) — it
//  will be replaced by a real StoreKit purchase call once IAP is wired up.
//

import SwiftUI

struct PaywallView: View {
    let freeLimit: Int
    let onUpgrade: () -> Void

    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()

                Image(systemName: "list.bullet.rectangle.portrait")
                    .font(.system(size: 48))
                    .foregroundColor(.accentColor)

                Text(ls("Unlock Unlimited Presets", "무제한 프리셋 잠금 해제"))
                    .font(.title2)
                    .fontWeight(.bold)

                Text(ls(
                    "The free plan includes up to \(freeLimit) work presets. Upgrade to add as many as you need.",
                    "무료 플랜은 근무 프리셋을 최대 \(freeLimit)개까지 만들 수 있어요. 업그레이드하면 개수 제한 없이 추가할 수 있습니다."
                ))
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

                Spacer()

                Button {
                    onUpgrade()
                    dismiss()
                } label: {
                    Text(ls("Upgrade", "업그레이드"))
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.accentColor)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .navigationTitle(ls("Go Unlimited", "무제한으로"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(ls("Close", "닫기")) { dismiss() }
                }
            }
        }
    }
}
