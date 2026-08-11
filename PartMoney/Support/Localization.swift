//
//  Localization.swift
//  PartMoney
//
//  Created by Jmy on 7/17/26.
//

import Foundation

// MARK: - App Language

enum AppLanguage: String {
    case english = "en"
    case korean = "ko"
}

// MARK: - Localization Helper

/// Returns English or Korean string based on current language setting
func ls(_ en: String, _ ko: String) -> String {
    let lang = UserDefaults.standard.string(forKey: UserDefaultsKey.language) ?? "en"
    return lang == "ko" ? ko : en
}
