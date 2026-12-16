//
//  UserDefaultsKeys.swift
//  PartMoney
//
//  Single source of truth for UserDefaults keys, so code referencing the same
//  storage slot can't drift apart.
//

// Plain constants, safe from any thread/actor — explicitly nonisolated since this
// project's default actor isolation setting would otherwise infer these as
// main-actor-isolated, which breaks reading them from background contexts
// (e.g. DataIntegrityReporter's nonisolated reporting methods).
nonisolated enum UserDefaultsKey {
    static let works = "worksLog.works"
    static let presets = "myWorks.list"
    static let settings = "worksLog.settings"
    static let language = "shiftAppLanguage"
    static let tintColor = "appTintColor"
    static let appearance = "appAppearance"
    static let matchIconToTheme = "matchIconToTheme"
    static let unlimitedPresetsUnlocked = "purchase.unlimitedPresets"
    static let reviewPrompt = "reviewPrompt.state"
}
