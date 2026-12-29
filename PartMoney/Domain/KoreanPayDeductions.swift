//
//  KoreanPayDeductions.swift
//  PartMoney
//
//  Korean withholding tax and social insurance (4대보험) worker shares, as pure
//  calculation with no persistence or UI dependencies. Amounts are whole won (Int);
//  rates are kept as integer numerators so there is no floating-point drift.
//
//  Rules are as of 2027. The business-income (인적용역) rate drops from 3% to 2% for
//  payments made on or after 2027-01-01, so withholding depends on the payment date.
//  Sources and open questions are listed in the PR that added this file.
//

import Foundation

// MARK: - Common

nonisolated enum KRRounding {
    /// Drops anything under 10 won (끝수 처리 for withheld income tax and local tax).
    static func truncate10(_ won: Int) -> Int { max(0, won) / 10 * 10 }

    /// Local income tax = income tax × 10%, then under-10-won truncated.
    static func localTax(_ incomeTax: Int) -> Int { truncate10(incomeTax / 10) }
}

nonisolated struct WithholdingResult: Equatable {
    let incomeTax: Int
    let localTax: Int
    var total: Int { incomeTax + localTax }
    /// True when the amount was waived because it came to under 1,000 won (소액부징수).
    var exemptBySmallAmount: Bool = false
}

// MARK: - Business income (사업소득 인적용역, the "3.3%")

nonisolated enum BusinessIncomeTax {
    /// Payments made on or after this date use the 2% rate (2.2% with local tax).
    static let rateChangeDate: Date = Calendar.koreaGregorian.date(from: DateComponents(year: 2027, month: 1, day: 1))!
    static let legacyRateBP = 300   // 3%
    static let newRateBP = 200      // 2%

    /// - Parameters:
    ///   - paidOn: The payment date, not the work date.
    ///   - keepsLegacyRate: Pass true for services that stay at 3% (medical/health services,
    ///     insurance agents, door-to-door sellers, beverage delivery and similar).
    /// - Note: Small-amount waiver (소액부징수) does not apply to business income.
    static func withholding(gross: Int, paidOn: Date, keepsLegacyRate: Bool = false) -> WithholdingResult {
        let bp = (paidOn < rateChangeDate || keepsLegacyRate) ? legacyRateBP : newRateBP
        let incomeTax = KRRounding.truncate10(gross * bp / 10_000)
        return WithholdingResult(incomeTax: incomeTax, localTax: KRRounding.localTax(incomeTax))
    }
}

// MARK: - Daily worker income (일용근로소득)

nonisolated enum DailyWorkerTax {
    static let dailyDeduction = 150_000      // 일 근로소득공제
    static let ratePercent = 6
    static let creditPercent = 55            // 근로소득세액공제: 55% of the calculated tax
    static let smallAmountThreshold = 1_000  // 소액부징수

    static func taxPerDay(dailyWage: Int, nonTaxable: Int = 0) -> Int {
        let taxable = max(0, dailyWage - nonTaxable - dailyDeduction)
        let calculated = taxable * ratePercent / 100
        let credit = calculated * creditPercent / 100
        return calculated - credit
    }

    /// Day wages paid together by one workplace. The small-amount waiver is judged on
    /// the total of the payment, not per day.
    static func withholding(dailyWages: [Int], nonTaxablePerDay: Int = 0) -> WithholdingResult {
        let raw = dailyWages.reduce(0) { $0 + taxPerDay(dailyWage: $1, nonTaxable: nonTaxablePerDay) }
        if raw < smallAmountThreshold {
            return WithholdingResult(incomeTax: 0, localTax: 0, exemptBySmallAmount: raw > 0)
        }
        let incomeTax = KRRounding.truncate10(raw)
        return WithholdingResult(incomeTax: incomeTax, localTax: KRRounding.localTax(incomeTax))
    }
}

// MARK: - Regular wage income (근로소득 간이세액표)

/// The NTS simplified tax table (monthly pay band × dependents). The table data itself
/// is not bundled yet; an implementation is injected.
nonisolated protocol SimplifiedTaxTable {
    /// - Parameters:
    ///   - monthlyTaxablePay: Monthly pay minus non-taxable pay (meal allowance etc.).
    ///   - dependents: Number of dependents including the worker.
    ///   - childrenAged8to20: Children aged 8 to 20.
    func incomeTax(monthlyTaxablePay: Int, dependents: Int, childrenAged8to20: Int) -> Int
}

nonisolated enum RegularWageTax {
    /// The withholding ratio the worker chose (80%, 100% or 120% of the table amount).
    enum Ratio: Int, CaseIterable { case p80 = 80, p100 = 100, p120 = 120 }

    static func withholding(table: SimplifiedTaxTable, monthlyTaxablePay: Int, dependents: Int = 1,
                            childrenAged8to20: Int = 0, ratio: Ratio = .p100) -> WithholdingResult {
        let base = table.incomeTax(monthlyTaxablePay: monthlyTaxablePay, dependents: dependents,
                                   childrenAged8to20: childrenAged8to20)
        let incomeTax = KRRounding.truncate10(base * ratio.rawValue / 100)
        return WithholdingResult(incomeTax: incomeTax, localTax: KRRounding.localTax(incomeTax))
    }
}

// MARK: - Social insurance worker share (4대보험 근로자 부담, 2027)

nonisolated struct SocialInsuranceRates2027 {
    // National pension 10% (worker 5%). The base min/max are the 2026-07…2027-06 values;
    // replace them when the 2027-07 values are announced.
    var npsWorkerBP = 500
    var npsBaseMin = 410_000
    var npsBaseMax = 6_590_000
    // Health insurance 7.19% (worker 3.595%), as parts per million.
    var nhiWorkerPPM = 35_950
    // Long-term care = health premium × (0.9994 / 7.19).
    var ltcRateX10000 = 9_994
    var nhiRateX10000 = 71_900
    // Employment insurance worker 1.0% from 2027-01-01 (unemployment benefit rate 1.8% → 2.0%,
    // split evenly; approved by the cabinet on 2026-12-29). 2026 was 0.9%.
    var eiWorkerPPM = 10_000
    // Employment insurance covers a job paying 800,000 won or more a month, whatever the
    // hours (from 2027-01-01; replaces the 60-hours-a-month rule).
    var eiMinMonthlyPay = 800_000
    // Below that pay, a job held 3 or more months in a row is still covered.
    var eiContinuousMonths = 3
    // National pension and health insurance skip short-time workers: under 60 hours a
    // month (15 hours a week). This rule did not change in 2027.
    var shortTimeMonthlyHours: Double = 60
}

nonisolated struct SocialInsuranceResult: Equatable {
    let nationalPension: Int
    let healthInsurance: Int
    let longTermCare: Int
    let employmentInsurance: Int
    var total: Int { nationalPension + healthInsurance + longTermCare + employmentInsurance }
}

nonisolated enum SocialInsurance {
    static func nationalPension(_ pay: Int, _ r: SocialInsuranceRates2027 = .init()) -> Int {
        let base = min(max(pay / 1000 * 1000, r.npsBaseMin), r.npsBaseMax)
        return KRRounding.truncate10(base * r.npsWorkerBP / 10_000)
    }

    static func health(_ pay: Int, _ r: SocialInsuranceRates2027 = .init()) -> Int {
        KRRounding.truncate10(pay * r.nhiWorkerPPM / 1_000_000)
    }

    static func longTermCare(healthPremium: Int, _ r: SocialInsuranceRates2027 = .init()) -> Int {
        KRRounding.truncate10(healthPremium * r.ltcRateX10000 / r.nhiRateX10000)
    }

    static func employment(_ pay: Int, _ r: SocialInsuranceRates2027 = .init()) -> Int {
        KRRounding.truncate10(pay * r.eiWorkerPPM / 1_000_000)
    }

    /// What the app knows about a job beyond its pay, for the 2027 employment insurance rule.
    nonisolated struct EmploymentInsuranceStatus: Equatable {
        var isDailyWorker = false
        var monthsContinuous = 0
        /// The worker applied to join because pay from several jobs adds up to 800,000 won or more.
        var optedInByCombinedPay = false
        /// Already insured at this job; cover stays even if pay later drops below 800,000 won.
        var alreadyInsured = false
    }

    static func isCoveredByEmploymentInsurance(monthlyPay: Int, status: EmploymentInsuranceStatus = .init(),
                                               rates r: SocialInsuranceRates2027 = .init()) -> Bool {
        monthlyPay >= r.eiMinMonthlyPay || status.isDailyWorker
            || status.monthsContinuous >= r.eiContinuousMonths
            || status.optedInByCombinedPay || status.alreadyInsured
    }

    /// - Parameters:
    ///   - eiStatus: Used to decide employment insurance cover when no override is passed.
    ///   - coveredByEmploymentInsurance: Overrides the cover decision when not nil.
    static func workerShare(monthlyPay: Int, monthlyHours: Double,
                            eiStatus: EmploymentInsuranceStatus = .init(),
                            coveredByEmploymentInsurance: Bool? = nil,
                            rates r: SocialInsuranceRates2027 = .init()) -> SocialInsuranceResult {
        let short = monthlyHours < r.shortTimeMonthlyHours
        let ei = coveredByEmploymentInsurance
            ?? isCoveredByEmploymentInsurance(monthlyPay: monthlyPay, status: eiStatus, rates: r)
        let nps = short ? 0 : nationalPension(monthlyPay, r)
        let nhi = short ? 0 : health(monthlyPay, r)
        let ltc = short ? 0 : longTermCare(healthPremium: nhi, r)
        return SocialInsuranceResult(nationalPension: nps, healthInsurance: nhi, longTermCare: ltc,
                                     employmentInsurance: ei ? employment(monthlyPay, r) : 0)
    }
}

extension Calendar {
    /// Gregorian calendar in Asia/Seoul, for deciding which day a payment falls on.
    nonisolated static let koreaGregorian: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return calendar
    }()
}
