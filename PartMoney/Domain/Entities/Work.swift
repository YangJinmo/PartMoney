//
//  Work.swift
//  PartMoney
//
//  Domain entity — a single logged work shift.
//

import Foundation
import SwiftUI

// MARK: - Shared Value Types

enum WorkCurrency: String, Codable, CaseIterable {
    case usd = "Dollar"
    case eur = "Euro"
    case gbp = "British Pound"
    case jpy = "Japanese Yen"
    case inr = "Indian Rupee"
    case sek = "Swedish Krona"
    case ils = "Israeli Shekel"
    case brl = "Brazilian Real"
    case php = "Philippine Peso"
    case vnd = "Vietnamese Dong"
    case krw = "South Korean Won"

    var code: String {
        switch self {
        case .usd: return "USD"
        case .eur: return "EUR"
        case .gbp: return "GBP"
        case .jpy: return "JPY"
        case .inr: return "INR"
        case .sek: return "SEK"
        case .ils: return "ILS"
        case .brl: return "BRL"
        case .php: return "PHP"
        case .vnd: return "VND"
        case .krw: return "KRW"
        }
    }

    var symbol: String {
        switch self {
        case .usd: return "$"
        case .eur: return "€"
        case .gbp: return "£"
        case .jpy: return "¥"
        case .inr: return "₹"
        case .sek: return "kr"
        case .ils: return "₪"
        case .brl: return "R$"
        case .php: return "₱"
        case .vnd: return "₫"
        case .krw: return "₩"
        }
    }

    var label: String {
        switch self {
        case .usd: return "Dollar ($)"
        case .eur: return "Euro (€)"
        case .gbp: return "Pound (£)"
        case .jpy: return "Yen (¥)"
        case .inr: return "Rupee (₹)"
        case .sek: return "Krona (kr)"
        case .ils: return "Shekel (₪)"
        case .brl: return "Real (R$)"
        case .php: return "Peso (₱)"
        case .vnd: return "Dong (₫)"
        case .krw: return "Won (₩)"
        }
    }

    /// ISO region backing this currency's formatting conventions (digit grouping,
    /// decimal places, symbol placement).
    var regionCode: String {
        switch self {
        case .usd: return "US"
        case .eur: return "DE"
        case .gbp: return "GB"
        case .jpy: return "JP"
        case .inr: return "IN"
        case .sek: return "SE"
        case .ils: return "IL"
        case .brl: return "BR"
        case .php: return "PH"
        case .vnd: return "VN"
        case .krw: return "KR"
        }
    }

    /// Formats `amount` following this currency's own country conventions
    /// (e.g. "$1,500.50" for USD, "₩1,500" for KRW — no decimals).
    func formatted(_ amount: Double) -> String {
        formatCurrency(amount: amount, currencyCode: code, regionCode: regionCode) ?? "\(symbol)\(amount)"
    }
}

enum WorkColor: String, Codable, CaseIterable {
    case red, orange, yellow, green, mint, teal, cyan, blue, indigo, purple, pink, brown

    var color: Color {
        switch self {
        case .red: return .red
        case .orange: return .orange
        case .yellow: return .yellow
        case .green: return .green
        case .mint: return .mint
        case .teal: return .teal
        case .cyan: return .cyan
        case .blue: return .blue
        case .indigo: return .indigo
        case .purple: return .purple
        case .pink: return .pink
        case .brown: return .brown
        }
    }
}

// MARK: - Work Entity

struct Work: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date
    var name: String
    var startTime: Date
    var endTime: Date
    var breakHours: Double
    var rate: Double
    var currency: WorkCurrency
    var otHours: Double
    var otMultiplier: Double
    var memo: String
    var workColor: WorkColor = .green

    init(id: UUID = UUID(), date: Date, name: String, startTime: Date, endTime: Date,
         breakHours: Double, rate: Double, currency: WorkCurrency,
         otHours: Double, otMultiplier: Double, memo: String, workColor: WorkColor = .green) {
        self.id = id; self.date = date; self.name = name
        self.startTime = startTime; self.endTime = endTime
        self.breakHours = breakHours; self.rate = rate; self.currency = currency
        self.otHours = otHours; self.otMultiplier = otMultiplier
        self.memo = memo; self.workColor = workColor
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // decodeIfPresent (not try?) so a *missing* key defaults gracefully but a
        // *present-but-malformed* value still throws, surfacing real corruption.
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try c.decode(Date.self, forKey: .date)
        name = try c.decode(String.self, forKey: .name)
        startTime = try c.decode(Date.self, forKey: .startTime)
        endTime = try c.decode(Date.self, forKey: .endTime)
        breakHours = try c.decodeIfPresent(Double.self, forKey: .breakHours) ?? 0
        rate = try c.decodeIfPresent(Double.self, forKey: .rate) ?? 0
        currency = try c.decodeIfPresent(WorkCurrency.self, forKey: .currency) ?? .krw
        otHours = try c.decodeIfPresent(Double.self, forKey: .otHours) ?? 0
        otMultiplier = try c.decodeIfPresent(Double.self, forKey: .otMultiplier) ?? 1.5
        memo = try c.decodeIfPresent(String.self, forKey: .memo) ?? ""
        workColor = try c.decodeIfPresent(WorkColor.self, forKey: .workColor) ?? .green
    }

    var totalWorkHours: Double {
        let hours = endTime.timeIntervalSince(startTime) / 3600
        return max(0, hours - breakHours)
    }

    var regularHours: Double {
        max(0, totalWorkHours - otHours)
    }

    var estimatedEarnings: Double {
        regularHours * rate + otHours * rate * otMultiplier
    }

    func formattedEarnings() -> String {
        currency.formatted(estimatedEarnings)
    }

    func formattedRate() -> String {
        let formatted = currency.formatted(rate)
        return currency == .krw ? formatted : "\(formatted)/hr"
    }
}
