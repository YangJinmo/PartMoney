//
//  PaywallView.swift
//  PartMoney
//
//  Shown when a user hits the free work-preset limit. Purchase and restore go
//  through PaywallViewModel -> EntitlementRepository (StoreKit 2).
//

import SwiftUI

struct PaywallView: View {
    /// What the user ran into; selects the title, description and refund note.
    enum Reason {
        case presets(limit: Int)
        case report
        case icons
    }

    let reason: Reason
    @StateObject private var viewModel: PaywallViewModel

    init(reason: Reason, viewModel: PaywallViewModel) {
        self.reason = reason
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    private var title: String {
        switch reason {
        case .presets: return ls("Unlock Unlimited Presets", "무제한 프리셋 잠금 해제")
        case .report: return ls("Unlock Report Sharing", "리포트 공유 잠금 해제")
        case .icons: return ls("Unlock All App Icons", "모든 앱 아이콘 잠금 해제")
        }
    }

    private var summary: String {
        switch reason {
        case .presets(let limit):
            return ls(
                "The free plan includes up to \(limit) work presets. Upgrade to add as many as you need.",
                "무료 플랜은 근무 프리셋을 최대 \(limit)개까지 만들 수 있어요. 업그레이드하면 개수 제한 없이 추가할 수 있습니다.")
        case .icons:
            return ls(
                "Green and blue icons are free. Upgrade to use every theme color as your app icon, share pay reports as PDF, and add unlimited work presets.",
                "초록·파랑 아이콘은 무료예요. 업그레이드하면 모든 테마 색을 앱 아이콘으로 쓰고, 급여 리포트를 PDF로 공유하며, 근무 프리셋도 개수 제한 없이 추가할 수 있습니다.")
        case .report:
            return ls(
                "You can preview the pay report for free. Upgrade to share or save it as a PDF, and to add unlimited work presets.",
                "급여 리포트 미리보기는 무료예요. 업그레이드하면 PDF로 공유·저장할 수 있고, 근무 프리셋도 개수 제한 없이 추가할 수 있습니다.")
        }
    }

    private var refundNote: String {
        switch reason {
        case .presets(let limit):
            return ls(
                "If the purchase is refunded, presets you already made are not deleted. Only adding new ones beyond \(limit) is limited.",
                "환불하더라도 이미 만든 프리셋은 삭제되지 않아요. \(limit)개를 넘는 새 프리셋 추가만 제한됩니다.")
        case .icons:
            return ls(
                "If the purchase is refunded, your records and presets are not deleted. The icon on your Home Screen stays until you change it; only applying locked icons is locked again.",
                "환불하더라도 기록과 프리셋은 삭제되지 않아요. 홈 화면의 아이콘은 바꾸기 전까지 유지되고, 잠긴 아이콘을 새로 적용하는 것만 다시 잠깁니다.")
        case .report:
            return ls(
                "If the purchase is refunded, your records and presets are not deleted. Only sharing and saving reports is locked again.",
                "환불하더라도 기록과 프리셋은 삭제되지 않아요. 리포트 공유·저장만 다시 잠깁니다.")
        }
    }

    @AppStorage(UserDefaultsKey.language) private var appLanguage: String = "en"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                ScrollView {
                    VStack(spacing: 20) {
                        Image(systemName: "list.bullet.rectangle.portrait")
                            .font(.system(size: 48))
                            .foregroundColor(.accentColor)
                            .padding(.top, 40)

                        Text(title)
                            .font(.title2)
                            .fontWeight(.bold)

                        Text(summary)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)

                        VStack(alignment: .leading, spacing: 14) {
                            detailRow("creditcard", ls(
                                "One-time purchase. Not a subscription, so there's no auto-renewal and nothing to cancel.",
                                "한 번만 결제해요. 구독이 아니라서 자동 결제가 없고 해지할 것도 없어요."
                            ))
                            detailRow("tray.full", refundNote)
                            detailRow("arrow.clockwise", ls(
                                "Restore the purchase with the same Apple ID. Preset data stays on this device and isn't restored.",
                                "같은 Apple ID로 구매를 복원할 수 있어요. 프리셋 데이터는 기기에만 저장되어 복원되지 않아요."
                            ))
                        }
                        .padding(.top, 8)
                    }
                    .padding(.horizontal, 32)
                }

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

    private func detailRow(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var upgradeTitle: String {
        guard let price = viewModel.price else { return ls("Upgrade", "업그레이드") }
        return ls("Upgrade · \(price)", "업그레이드 · \(price)")
    }
}
