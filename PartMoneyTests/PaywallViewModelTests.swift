//
//  PaywallViewModelTests.swift
//  PartMoneyTests
//

import Foundation
import Testing
@testable import PartMoney

@MainActor
struct PaywallViewModelTests {
    private struct Boom: Error {}

    private func makeSUT(_ fake: FakeEntitlementRepository = FakeEntitlementRepository()) -> (PaywallViewModel, FakeEntitlementRepository) {
        (PaywallViewModel(entitlementRepository: fake), fake)
    }

    @Test func loadPriceExposesLocalizedPrice() async {
        let (sut, fake) = makeSUT()
        fake.price = "₩3,300"
        await sut.loadPrice()
        #expect(sut.price == "₩3,300")
    }

    @Test func successfulPurchaseUnlocks() async {
        let (sut, fake) = makeSUT()
        await sut.purchase()
        #expect(sut.isUnlocked)
        #expect(fake.hasUnlimitedPresets())
        #expect(sut.message == nil)
    }

    @Test func cancelledPurchaseStaysLockedWithoutMessage() async {
        let (sut, fake) = makeSUT()
        fake.purchaseResult = .success(.cancelled)
        await sut.purchase()
        #expect(!sut.isUnlocked)
        #expect(sut.message == nil)
    }

    @Test func pendingPurchaseShowsMessageAndStaysLocked() async {
        let (sut, fake) = makeSUT()
        fake.purchaseResult = .success(.pending)
        await sut.purchase()
        #expect(!sut.isUnlocked)
        #expect(sut.message != nil)
    }

    @Test func failedPurchaseShowsMessage() async {
        let (sut, fake) = makeSUT()
        fake.purchaseResult = .failure(Boom())
        await sut.purchase()
        #expect(!sut.isUnlocked)
        #expect(sut.message != nil)
    }

    @Test func restoreWithPriorPurchaseUnlocks() async {
        let (sut, fake) = makeSUT()
        fake.restoreResult = .success(true)
        await sut.restore()
        #expect(sut.isUnlocked)
        #expect(fake.hasUnlimitedPresets())
    }

    @Test func restoreWithoutPurchaseExplainsNothingFound() async {
        let (sut, _) = makeSUT()
        await sut.restore()
        #expect(!sut.isUnlocked)
        #expect(sut.message != nil)
    }

    @Test func restoreFailureShowsMessage() async {
        let (sut, fake) = makeSUT()
        fake.restoreResult = .failure(Boom())
        await sut.restore()
        #expect(!sut.isUnlocked)
        #expect(sut.message != nil)
    }

    @Test func refreshStatusReflectsExistingPurchase() {
        let (sut, fake) = makeSUT()
        fake.unlimitedPresetsUnlocked = true
        sut.refreshStatus()
        #expect(sut.isUnlocked)
    }

    @Test func refreshStatusReflectsRevokedPurchase() async {
        let (sut, fake) = makeSUT()
        await sut.purchase()
        fake.unlimitedPresetsUnlocked = false
        sut.refreshStatus()
        #expect(!sut.isUnlocked)
    }
}
