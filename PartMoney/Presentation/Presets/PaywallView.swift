//
//  PaywallView.swift
//  PartMoney
//
//  Shown when a user hits the free work-preset limit. Purchase and restore go
//  through PaywallViewModel -> EntitlementRepository (StoreKit 2).
//

import SwiftUI

struct PaywallView: View {
    let freeLimit: Int
    @StateObject private var viewModel: PaywallViewModel

    init(freeLimit: Int, viewModel: PaywallViewModel) {
        self.freeLimit = freeLimit
        _viewModel = StateObject(wrappedValue: viewModel)
    }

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

                VStack(spacing: 12) {
                    Button {
                        Task { await viewModel.purchase() }
                    } label: {
                        Group {
                            if viewModel.isWorking {
                                ProgressView().tint(.white)
                            } else {
                                Text(upgradeTitle)
                            }
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.accentColor)
                        .cornerRadius(12)
                    }
                    .disabled(viewModel.isWorking || viewModel.price == nil)

                    Button {
                        Task { await viewModel.restore() }
                    } label: {
                        Text(ls("Restore Purchases", "구매 복원"))
                            .font(.subheadline)
                    }
                    .disabled(viewModel.isWorking)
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
            .task { await viewModel.loadPrice() }
            .onChange(of: viewModel.isUnlocked) { _, unlocked in
                if unlocked { dismiss() }
            }
            .alert(ls("Notice", "알림"),
                   isPresented: Binding(get: { viewModel.message != nil },
                                        set: { if !$0 { viewModel.message = nil } })) {
                Button(ls("OK", "확인"), role: .cancel) {}
            } message: {
                Text(viewModel.message ?? "")
            }
        }
    }

    private var upgradeTitle: String {
        guard let price = viewModel.price else { return ls("Upgrade", "업그레이드") }
        return ls("Upgrade · \(price)", "업그레이드 · \(price)")
    }
}
