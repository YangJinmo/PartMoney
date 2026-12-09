//
//  ThemeIconUseCaseTests.swift
//  PartMoneyTests
//

import Testing
import UIKit
@testable import PartMoney

struct ThemeIconUseCaseTests {
    @Test func everyThemeColorHasItsOwnIconName() {
        let names = WorkColor.allCases.compactMap(\.alternateIconName)
        #expect(names.count == WorkColor.allCases.count)
        #expect(Set(names).count == names.count)
        #expect(WorkColor.green.alternateIconName == "AppIcon-green")
        #expect(WorkColor.red.alternateIconName == "AppIcon-red")
    }

    @Test func enabledSwitchesIconToThemeColor() async {
        let service = FakeAppIconService()
        let useCase = DefaultThemeIconUseCase(service: service)
        await useCase.sync(enabled: true, color: .purple)
        #expect(service.currentIconName == "AppIcon-purple")
    }

    @Test func enabledWithGreenUsesTheGreenIcon() async {
        let service = FakeAppIconService(currentIconName: "AppIcon-red")
        let useCase = DefaultThemeIconUseCase(service: service)
        await useCase.sync(enabled: true, color: .green)
        #expect(service.currentIconName == "AppIcon-green")
    }

    @Test func disabledRestoresPrimaryIcon() async {
        let service = FakeAppIconService(currentIconName: "AppIcon-blue")
        let useCase = DefaultThemeIconUseCase(service: service)
        await useCase.sync(enabled: false, color: .blue)
        #expect(service.currentIconName == nil)
    }

    @Test func doesNotCallServiceWhenIconAlreadyMatches() async {
        let service = FakeAppIconService(currentIconName: "AppIcon-pink")
        let useCase = DefaultThemeIconUseCase(service: service)
        await useCase.sync(enabled: true, color: .pink)
        await useCase.sync(enabled: false, color: .pink)
        await useCase.sync(enabled: false, color: .pink)
        #expect(service.setCalls == [nil])
    }

    @Test func unsupportedDeviceIsLeftAlone() async {
        let service = FakeAppIconService(isSupported: false)
        let useCase = DefaultThemeIconUseCase(service: service)
        await useCase.sync(enabled: true, color: .red)
        #expect(service.setCalls.isEmpty)
        #expect(useCase.isSupported == false)
    }

    @Test func failureIsSwallowedAndKeepsCurrentIcon() async {
        let service = FakeAppIconService(shouldFail: true)
        let useCase = DefaultThemeIconUseCase(service: service)
        await useCase.sync(enabled: true, color: .red)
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
        let useCase = DefaultThemeIconUseCase(service: service)
        #expect(useCase.needsUpdate(enabled: true, color: .red))
        #expect(useCase.needsUpdate(enabled: false, color: .red) == false)
    }

    @Test func noUpdateNeededOnceTheMatchingIconIsApplied() async {
        let service = FakeAppIconService()
        let useCase = DefaultThemeIconUseCase(service: service)
        await useCase.sync(enabled: true, color: .blue)
        #expect(useCase.needsUpdate(enabled: true, color: .blue) == false)
        #expect(useCase.needsUpdate(enabled: true, color: .pink))
    }

    @Test func unsupportedDevicesNeverNeedAnUpdate() {
        let service = FakeAppIconService(isSupported: false)
        #expect(DefaultThemeIconUseCase(service: service).needsUpdate(enabled: true, color: .red) == false)
    }
}
