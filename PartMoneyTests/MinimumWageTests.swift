//
//  MinimumWageTests.swift
//  PartMoneyTests
//

import Testing
@testable import PartMoney

struct MinimumWageTests {
    @Test func returnsTheOfficial2026Rate() {
        #expect(MinimumWage.koreaHourly(year: 2026) == 10_320)
    }

    @Test func laterYearsFallBackToTheLatestKnownRate() {
        #expect(MinimumWage.koreaHourly(year: 2031) == 10_320)
    }

    @Test func yearsBeforeTheTableUseTheEarliestKnownRate() {
        #expect(MinimumWage.koreaHourly(year: 2020) == 10_320)
    }

    @Test func newSettingsDefaultToTheCurrentMinimumWage() {
        #expect(WorkSettings().defaultHourlyRate == MinimumWage.currentKoreaHourly)
    }
}
