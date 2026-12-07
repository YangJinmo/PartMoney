//
//  PaywallViewModel.swift
//  PartMoney
//

import Combine
import Foundation

@MainActor
final class PaywallViewModel: ObservableObject {
    @Published private(set) var price: String?
    @Published private(set) var isWorking = false
    @Published private(set) var isUnlocked = false
    @Published var message: String?

    private let entitlementRepository: EntitlementRepository

    init(entitlementRepository: EntitlementRepository) {
        self.entitlementRepository = entitlementRepository
    }

    func refreshStatus() {
        isUnlocked = entitlementRepository.hasUnlimitedPresets()
    }

    func loadPrice() async {
        price = await entitlementRepository.unlimitedPresetsPrice()
    }

    func purchase() async {
        isWorking = true
        defer { isWorking = false }
        do {
            switch try await entitlementRepository.purchaseUnlimitedPresets() {
            case .purchased:
                isUnlocked = true
            case .pending:
                message = ls("Your purchase is awaiting approval. It will unlock automatically once approved.",
                             "구매 승인을 기다리는 중입니다. 승인되면 자동으로 잠금이 해제됩니다.")
            case .cancelled:
                break
            }
        } catch {
            message = ls("The purchase couldn't be completed. Please try again.",
                         "구매를 완료하지 못했어요. 다시 시도해 주세요.")
        }
    }

    func restore() async {
        isWorking = true
        defer { isWorking = false }
        do {
            if try await entitlementRepository.restorePurchases() {
                isUnlocked = true
            } else {
                message = ls("No previous purchase was found for this Apple ID.",
                             "이 Apple ID로 구매한 내역을 찾지 못했어요.")
            }
        } catch {
            message = ls("Couldn't restore purchases. Please try again.",
                         "구매 복원에 실패했어요. 다시 시도해 주세요.")
        }
    }
}
