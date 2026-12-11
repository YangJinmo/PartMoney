//
//  ThemeIconUseCaseTests.swift
//  PartMoneyTests
//

import Testing
import UIKit
@testable import PartMoney

struct ThemeIconUseCaseTests {
    private func unlockedEntitlements() -> FakeEntitlementRepository {
        let e = FakeEntitlementRepository(); e.unlimitedPresetsUnlocked = true; return e
    }

    @Test func everyThemeColorHasItsOwnIconName() {
        let names = WorkColor.allCases.compactMap(\.alternateIconName)
        #expect(names.count == WorkColor.allCases.count)
        #expect(Set(names).count == names.count)
        #expect(WorkColor.green.alternateIconName == "AppIcon-green")
        #expect(WorkColor.red.alternateIconName == "AppIcon-red")
    }

    @Test func enabledSwitchesIconToThemeColor() async {
        let service = FakeAppIconService()
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements())
        await useCase.sync(enabled: true, color: .purple, appearance: .system)
        #expect(service.currentIconName == "AppIcon-purple")
    }

    @Test func enabledWithGreenUsesTheGreenIcon() async {
        let service = FakeAppIconService(currentIconName: "AppIcon-red")
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements())
        await useCase.sync(enabled: true, color: .green, appearance: .system)
        #expect(service.currentIconName == "AppIcon-green")
    }

    @Test func disabledRestoresPrimaryIcon() async {
        let service = FakeAppIconService(currentIconName: "AppIcon-blue")
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements())
        await useCase.sync(enabled: false, color: .blue, appearance: .system)
        #expect(service.currentIconName == nil)
    }

    @Test func doesNotCallServiceWhenIconAlreadyMatches() async {
        let service = FakeAppIconService(currentIconName: "AppIcon-pink")
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements())
        await useCase.sync(enabled: true, color: .pink, appearance: .system)
        await useCase.sync(enabled: false, color: .pink, appearance: .system)
        await useCase.sync(enabled: false, color: .pink, appearance: .system)
        #expect(service.setCalls == [nil])
    }

    @Test func unsupportedDeviceIsLeftAlone() async {
        let service = FakeAppIconService(isSupported: false)
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements())
        await useCase.sync(enabled: true, color: .red, appearance: .system)
        #expect(service.setCalls.isEmpty)
        #expect(useCase.isSupported == false)
    }

    @Test func failureIsSwallowedAndKeepsCurrentIcon() async {
        let service = FakeAppIconService(shouldFail: true)
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements())
        await useCase.sync(enabled: true, color: .red, appearance: .system)
        #expect(service.currentIconName == nil)
    }

    @Test func everyThemeColorHasAPreviewImageInTheAppBundle() {
        let bundle = Bundle(for: AppDIContainer.self)
        for color in WorkColor.allCases {
            #expect(UIImage(named: color.iconPreviewName, in: bundle, with: nil) != nil,
                    "missing preview for \(color.rawValue)")
        }
    }

    @Test func previewShowsTheThemeIconOnlyWhileMatchingIsOn() {
        #expect(AppIconPreview.imageName(matchTheme: true, color: .purple) == "IconPreview-purple")
        #expect(AppIconPreview.imageName(matchTheme: false, color: .purple) == AppIconPreview.defaultImageName)
    }

    @Test func defaultPreviewImageExistsInLightAndDark() {
        let bundle = Bundle(for: AppDIContainer.self)
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            #expect(UIImage(named: AppIconPreview.defaultImageName, in: bundle, compatibleWith: traits) != nil)
        }
    }

    @Test func needsUpdateWhenTheTargetIconDiffersFromTheCurrentOne() {
        let service = FakeAppIconService(currentIconName: nil)
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements())
        #expect(useCase.needsUpdate(enabled: true, color: .red, appearance: .system))
        #expect(useCase.needsUpdate(enabled: false, color: .red, appearance: .system) == false)
    }

    @Test func noUpdateNeededOnceTheMatchingIconIsApplied() async {
        let service = FakeAppIconService()
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements())
        await useCase.sync(enabled: true, color: .blue, appearance: .system)
        #expect(useCase.needsUpdate(enabled: true, color: .blue, appearance: .system) == false)
        #expect(useCase.needsUpdate(enabled: true, color: .pink, appearance: .system))
    }

    @Test func unsupportedDevicesNeverNeedAnUpdate() {
        let service = FakeAppIconService(isSupported: false)
        #expect(DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements()).needsUpdate(enabled: true, color: .red, appearance: .system) == false)
    }

    @Test func withMatchingOffTheIconFollowsTheScreenMode() {
        #expect(AppIconSelection.iconName(matchTheme: false, color: .red, appearance: .system) == nil)
        #expect(AppIconSelection.iconName(matchTheme: false, color: .red, appearance: .light) == "AppIcon-light")
        #expect(AppIconSelection.iconName(matchTheme: false, color: .red, appearance: .dark) == "AppIcon-dark")
        #expect(AppIconSelection.iconName(matchTheme: true, color: .red, appearance: .dark) == "AppIcon-red")
    }

    @Test func switchingFromLightToDarkNeedsAnUpdateEvenWithMatchingOff() async {
        let service = FakeAppIconService()
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements())
        await useCase.sync(enabled: false, color: .green, appearance: .light)
        #expect(service.currentIconName == "AppIcon-light")
        #expect(useCase.needsUpdate(enabled: false, color: .green, appearance: .dark))
        await useCase.sync(enabled: false, color: .green, appearance: .dark)
        #expect(service.currentIconName == "AppIcon-dark")
        await useCase.sync(enabled: false, color: .green, appearance: .system)
        #expect(service.currentIconName == nil)
    }

    @Test func systemModeIsAppliedWhenTheCurrentIconIsAFixedOne() {
        let service = FakeAppIconService(currentIconName: "AppIcon-dark")
        #expect(DefaultThemeIconUseCase(service: service, entitlementRepository: unlockedEntitlements()).needsUpdate(enabled: false, color: .green, appearance: .system))
    }

    @Test func onlyGreenAndBlueIconsAreFree() {
        let free = WorkColor.allCases.filter(\.isFreeIcon)
        #expect(Set(free) == [.green, .blue])
    }

    @Test func lockedColorNeedsUnlockWhileMatchingIsOn() {
        let useCase = DefaultThemeIconUseCase(service: FakeAppIconService(), entitlementRepository: FakeEntitlementRepository())
        #expect(useCase.requiresUnlock(enabled: true, color: .red))
        #expect(useCase.requiresUnlock(enabled: true, color: .green) == false)
        #expect(useCase.requiresUnlock(enabled: false, color: .red) == false)
    }

    @Test func purchaseUnlocksEveryColor() {
        let useCase = DefaultThemeIconUseCase(service: FakeAppIconService(), entitlementRepository: unlockedEntitlements())
        #expect(useCase.requiresUnlock(enabled: true, color: .red) == false)
    }

    @Test func syncDoesNotApplyALockedIcon() async {
        let service = FakeAppIconService()
        let useCase = DefaultThemeIconUseCase(service: service, entitlementRepository: FakeEntitlementRepository())
        await useCase.sync(enabled: true, color: .red, appearance: .system)
        #expect(service.setCalls.isEmpty)
        await useCase.sync(enabled: true, color: .blue, appearance: .system)
        #expect(service.setCalls == ["AppIcon-blue"])
    }
}
