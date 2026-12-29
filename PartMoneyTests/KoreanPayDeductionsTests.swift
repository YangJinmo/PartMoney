//
//  KoreanPayDeductionsTests.swift
//  PartMoneyTests
//
//  Expected values match the reference examples worked out for the 2027 tax table
//  (e.g. the NTS daily-worker example: 200,000 won × 5 days → 6,750 / local 670).
//

import Foundation
import Testing
@testable import PartMoney

struct KoreanPayDeductionsTests {
    private func day(_ y: Int, _ m: Int, _ d: Int) -> Date {
        Calendar.koreaGregorian.date(from: DateComponents(year: y, month: m, day: d))!
    }

    // MARK: Business income

    @Test func businessIncomeUsesThreePercentBefore2027() {
        let result = BusinessIncomeTax.withholding(gross: 1_000_000, paidOn: day(2026, 12, 31))
        #expect(result == WithholdingResult(incomeTax: 30_000, localTax: 3_000))
        #expect(result.total == 33_000)
    }

    @Test func businessIncomeUsesTwoPercentFrom2027ByPaymentDate() {
        #expect(BusinessIncomeTax.withholding(gross: 1_000_000, paidOn: day(2027, 1, 1)).total == 22_000)
        #expect(BusinessIncomeTax.withholding(gross: 1_000_000, paidOn: day(2027, 1, 5)).total == 22_000)
    }

    @Test func businessIncomeKeepsThreePercentForExcludedServices() {
        #expect(BusinessIncomeTax.withholding(gross: 1_000_000, paidOn: day(2027, 1, 5), keepsLegacyRate: true).total == 33_000)
    }

    @Test func businessIncomeHasNoSmallAmountWaiver() {
        let result = BusinessIncomeTax.withholding(gross: 40_000, paidOn: day(2027, 3, 1))
        #expect(result == WithholdingResult(incomeTax: 800, localTax: 80))
    }

    @Test func businessIncomeTruncatesUnderTenWon() {
        let result = BusinessIncomeTax.withholding(gross: 123_456, paidOn: day(2027, 3, 1))
        #expect(result == WithholdingResult(incomeTax: 2_460, localTax: 240))
    }

    // MARK: Daily workers

    @Test func dailyWorkerMatchesNTSExample() {
        #expect(DailyWorkerTax.taxPerDay(dailyWage: 200_000) == 1_350)
        let result = DailyWorkerTax.withholding(dailyWages: Array(repeating: 200_000, count: 5))
        #expect(result == WithholdingResult(incomeTax: 6_750, localTax: 670))
    }

    @Test func dailyWorkerSmallAmountIsWaivedPerPayment() {
        #expect(DailyWorkerTax.taxPerDay(dailyWage: 187_000) == 999)
        let one = DailyWorkerTax.withholding(dailyWages: [187_000])
        #expect(one.total == 0)
        #expect(one.exemptBySmallAmount)
        let two = DailyWorkerTax.withholding(dailyWages: [187_000, 187_000])
        #expect(two == WithholdingResult(incomeTax: 1_990, localTax: 190))
    }

    @Test func dailyWorkerAtMinimumWageOwesNothing() {
        // 2027 minimum wage 10,700 × 8 hours = 85,600, under the 150,000 daily deduction.
        let result = DailyWorkerTax.withholding(dailyWages: [85_600])
        #expect(result.total == 0)
        #expect(!result.exemptBySmallAmount)
    }

    @Test func dailyWorkerExcludesNonTaxablePay() {
        let result = DailyWorkerTax.withholding(dailyWages: [250_000], nonTaxablePerDay: 20_000)
        #expect(result == WithholdingResult(incomeTax: 2_160, localTax: 210))
    }

    // MARK: Regular wages

    nonisolated private struct FixedTable: SimplifiedTaxTable {
        func incomeTax(monthlyTaxablePay: Int, dependents: Int, childrenAged8to20: Int) -> Int { 20_000 }
    }

    @Test func regularWageAppliesTheChosenRatio() {
        #expect(RegularWageTax.withholding(table: FixedTable(), monthlyTaxablePay: 0, ratio: .p80)
                == WithholdingResult(incomeTax: 16_000, localTax: 1_600))
        #expect(RegularWageTax.withholding(table: FixedTable(), monthlyTaxablePay: 0, ratio: .p120)
                == WithholdingResult(incomeTax: 24_000, localTax: 2_400))
    }

    // MARK: Social insurance

    @Test func socialInsuranceForAPartTimer() {
        let result = SocialInsurance.workerShare(monthlyPay: 1_500_000, monthlyHours: 104)
        #expect(result == SocialInsuranceResult(nationalPension: 75_000, healthInsurance: 53_920,
                                                longTermCare: 7_490, employmentInsurance: 15_000))
        #expect(result.total == 151_410)
    }

    @Test func socialInsuranceAtTheMonthlyMinimumWage() {
        let result = SocialInsurance.workerShare(monthlyPay: 2_236_300, monthlyHours: 209)
        #expect(result == SocialInsuranceResult(nationalPension: 111_800, healthInsurance: 80_390,
                                                longTermCare: 11_170, employmentInsurance: 22_360))
        #expect(result.total == 225_720)
    }

    @Test func shortTimeWorkersAreExcludedUnlessCovered() {
        #expect(SocialInsurance.workerShare(monthlyPay: 300_000, monthlyHours: 40).total == 0)
        #expect(SocialInsurance.workerShare(monthlyPay: 300_000, monthlyHours: 40,
                                            eiStatus: .init(monthsContinuous: 3)).total == 3_000)
        #expect(SocialInsurance.workerShare(monthlyPay: 300_000, monthlyHours: 40,
                                            coveredByEmploymentInsurance: true).total == 3_000)
    }

    @Test func employmentInsuranceFollowsMonthlyPayNotHours() {
        let shortButPaid = SocialInsurance.workerShare(monthlyPay: 850_000, monthlyHours: 50)
        #expect(shortButPaid == SocialInsuranceResult(nationalPension: 0, healthInsurance: 0,
                                                      longTermCare: 0, employmentInsurance: 8_500))
        let longButUnderPay = SocialInsurance.workerShare(monthlyPay: 700_000, monthlyHours: 70)
        #expect(longButUnderPay == SocialInsuranceResult(nationalPension: 35_000, healthInsurance: 25_160,
                                                         longTermCare: 3_490, employmentInsurance: 0))
        #expect(longButUnderPay.total == 63_650)
    }

    @Test func employmentInsuranceThresholdAndExceptions() {
        #expect(!SocialInsurance.isCoveredByEmploymentInsurance(monthlyPay: 799_999))
        #expect(SocialInsurance.isCoveredByEmploymentInsurance(monthlyPay: 800_000))
        #expect(SocialInsurance.workerShare(monthlyPay: 500_000, monthlyHours: 40,
                                            eiStatus: .init(optedInByCombinedPay: true)).employmentInsurance == 5_000)
        #expect(SocialInsurance.workerShare(monthlyPay: 90_000, monthlyHours: 8,
                                            eiStatus: .init(isDailyWorker: true)).employmentInsurance == 900)
        #expect(SocialInsurance.workerShare(monthlyPay: 500_000, monthlyHours: 40,
                                            eiStatus: .init(alreadyInsured: true)).employmentInsurance == 5_000)
    }

    @Test func nationalPensionIsClampedToTheBaseRange() {
        #expect(SocialInsurance.nationalPension(300_000) == 20_500)
        #expect(SocialInsurance.nationalPension(8_000_000) == 329_500)
    }
}
