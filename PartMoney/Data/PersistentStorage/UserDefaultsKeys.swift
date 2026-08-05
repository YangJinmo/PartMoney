//
//  UserDefaultsKeys.swift
//  PartMoney
//
//  Single source of truth for UserDefaults keys, so repositories referencing
//  the same storage slot (e.g. resetAll() clearing works) can't drift apart.
//

enum UserDefaultsKey {
    static let works = "worksLog.works"
    static let presets = "myWorks.list"
    static let settings = "worksLog.settings"
}
