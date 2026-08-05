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

/// UserDefaults key for language preference
let kAppLanguageKey = "shiftAppLanguage"

/// UserDefaults key for the app's accent/tint color preference
let kAppTintColorKey = "appTintColor"

/// Returns English or Korean string based on current language setting
func ls(_ en: String, _ ko: String) -> String {
    let lang = UserDefaults.standard.string(forKey: kAppLanguageKey) ?? "en"
    return lang == "ko" ? ko : en
}
