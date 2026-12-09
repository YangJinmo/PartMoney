//
//  AppAppearance.swift
//  PartMoney
//
//  Domain entity — the user's light/dark choice. `.system` follows the phone's setting.
//

import SwiftUI

enum AppAppearance: String, CaseIterable {
    case system, light, dark

    static let `default`: AppAppearance = .system

    /// nil lets the system decide.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    init(storedValue: String) {
        self = AppAppearance(rawValue: storedValue) ?? .default
    }

    var label: String {
        switch self {
        case .system: return ls("System", "시스템 설정")
        case .light: return ls("Light", "라이트")
        case .dark: return ls("Dark", "다크")
        }
    }
}
