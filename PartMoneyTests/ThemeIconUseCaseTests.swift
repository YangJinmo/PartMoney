//
//  ThemeIconUseCaseTests.swift
//  PartMoneyTests
//

import Testing
@testable import PartMoney

struct ThemeIconUseCaseTests {
    @Test func greenUsesThePrimaryIcon() {
        #expect(WorkColor.green.alternateIconName == nil)
    }

    @Test func everyOtherColorHasItsOwnIconName() {
        let names = WorkColor.allCases.compactMap(\.alternateIconName)
        #expect(names.count == WorkColor.allCases.count - 1)
        #expect(Set(names).count == names.count)
        #expect(WorkColor.red.alternateIconName == "AppIcon-red")
    }

    @Test func enabledSwitchesIconToThemeColor() async {
        let service = FakeAppIconService()
        let useCase = DefaultThemeIconUseCase(service: service)
        await useCase.sync(enabled: true, color: .purple)
        #expect(service.currentIconName == "AppIcon-purple")
    }

    @Test func enabledWithGreenRestoresPrimaryIcon() async {
        let service = FakeAppIconService(currentIconName: "AppIcon-red")
        let useCase = DefaultThemeIconUseCase(service: service)
        await useCase.sync(enabled: true, color: .green)
        #expect(service.currentIconName == nil)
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
}
