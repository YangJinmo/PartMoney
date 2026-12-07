//
//  StoreKitEntitlementRepository.swift
//  PartMoney
//
//  StoreKit 2 implementation of EntitlementRepository. The entitlement is cached in
//  UserDefaults so hasUnlimitedPresets() stays synchronous and works offline; the
//  cache is overwritten from Transaction.currentEntitlements, so refunds/revocations
//  are picked up on the next launch or transaction update.
//

import Foundation
import StoreKit

final class StoreKitEntitlementRepository: EntitlementRepository {
    static let unlimitedPresetsProductID = "com.zzimss.PartMoney.unlimitedPresets"

    private let storage: UserDefaultsStorage
    private var updatesTask: Task<Void, Never>?

    init(storage: UserDefaultsStorage = UserDefaultsStorage()) {
        self.storage = storage
    }

    deinit { updatesTask?.cancel() }

    func hasUnlimitedPresets() -> Bool {
        storage.load(Bool.self, forKey: UserDefaultsKey.unlimitedPresetsUnlocked, default: false)
    }

    func unlimitedPresetsPrice() async -> String? {
        try? await loadProduct().displayPrice
    }

    func purchaseUnlimitedPresets() async throws -> PurchaseOutcome {
        let product = try await loadProduct()
        switch try await product.purchase() {
        case .success(let verification):
            guard case .verified(let transaction) = verification else { throw PurchaseError.unverified }
            await transaction.finish()
            setUnlocked(true)
            return .purchased
        case .userCancelled:
            return .cancelled
        case .pending:
            return .pending
        @unknown default:
            return .cancelled
        }
    }

    func restorePurchases() async throws -> Bool {
        try await AppStore.sync()
        await refreshEntitlements()
        return hasUnlimitedPresets()
    }

    func startObservingTransactions() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            await self?.refreshEntitlements()
            for await update in Transaction.updates {
                guard let self, case .verified(let transaction) = update else { continue }
                await transaction.finish()
                await self.refreshEntitlements()
            }
        }
    }

    // MARK: - Private

    private func loadProduct() async throws -> Product {
        let products = try await Product.products(for: [Self.unlimitedPresetsProductID])
        guard let product = products.first else { throw PurchaseError.productUnavailable }
        return product
    }

    private func refreshEntitlements() async {
        var entitled = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.unlimitedPresetsProductID,
               transaction.revocationDate == nil {
                entitled = true
            }
        }
        setUnlocked(entitled)
    }

    private func setUnlocked(_ value: Bool) {
        storage.save(value, forKey: UserDefaultsKey.unlimitedPresetsUnlocked)
    }
}
