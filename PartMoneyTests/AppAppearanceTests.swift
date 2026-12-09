//
//  AppAppearanceTests.swift
//  PartMoneyTests
//

import SwiftUI
import Testing
@testable import PartMoney

struct AppAppearanceTests {
    @Test func systemFollowsThePhoneSetting() {
        #expect(AppAppearance.system.colorScheme == nil)
    }

    @Test func lightAndDarkForceTheirScheme() {
        #expect(AppAppearance.light.colorScheme == .light)
        #expect(AppAppearance.dark.colorScheme == .dark)
    }

    @Test func missingOrUnknownStoredValueFallsBackToSystem() {
        #expect(AppAppearance(storedValue: "") == .system)
        #expect(AppAppearance(storedValue: "sepia") == .system)
        #expect(AppAppearance(storedValue: "dark") == .dark)
    }

    @Test func systemIsTheDefault() {
        #expect(AppAppearance.default == .system)
    }
}
