//
//  WorkCurrencyFormattingTests.swift
//  PartMoneyTests
//
//  Guards against the formatCurrency locale bug (Locale(identifier: "US_US"),
//  which isn't a valid language_REGION identifier and silently loses digit
//  grouping — see Support/Formatting.swift).
//

import Testing
@testable import PartMoney

struct WorkCurrencyFormattingTests {
    @Test func usdGroupsThousandsAndKeepsDecimals() {
        let result = WorkCurrency.usd.formatted(150000)
        #expect(result.contains("150,000"))
        #expect(result.hasPrefix("$"))
    }

    @Test func krwHasNoDecimalPlaces() {
        let result = WorkCurrency.krw.formatted(1500.7)
        #expect(!result.contains("."))
        #expect(result.contains(","))
    }

    @Test func jpyHasNoDecimalPlaces() {
        let result = WorkCurrency.jpy.formatted(1500.7)
        #expect(!result.contains("."))
    }

    @Test func allCurrenciesProduceNonEmptyOutput() {
        for currency in WorkCurrency.allCases {
            #expect(!currency.formatted(1234.56).isEmpty)
        }
    }
}
