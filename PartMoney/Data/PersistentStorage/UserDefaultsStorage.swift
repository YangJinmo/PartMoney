//
//  UserDefaultsStorage.swift
//  PartMoney
//
//  Generic Codable read/write helper shared by all repositories, replacing the
//  ad hoc WorkStore/MyWorkStore/WorkSettingsStore enums.
//

import Foundation

struct UserDefaultsStorage {
    private let defaults: UserDefaults
    private let reporter: DataIntegrityReporter?

    init(defaults: UserDefaults = .standard, reporter: DataIntegrityReporter? = nil) {
        self.defaults = defaults
        self.reporter = reporter
    }

    func load<T: Decodable>(_ type: T.Type, forKey key: String, default defaultValue: T) -> T {
        guard let data = defaults.data(forKey: key) else { return defaultValue }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            reporter?.reportLoadFailure(key: key)
            return defaultValue
        }
    }

    func save(_ value: some Encodable, forKey key: String) {
        do {
            let data = try JSONEncoder().encode(value)
            defaults.set(data, forKey: key)
        } catch {
            reporter?.reportSaveFailure(key: key)
        }
    }

    func remove(forKey key: String) {
        defaults.removeObject(forKey: key)
    }
}
