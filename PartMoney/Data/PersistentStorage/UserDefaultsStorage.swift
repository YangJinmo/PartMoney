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

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load<T: Decodable>(_ type: T.Type, forKey key: String, default defaultValue: T) -> T {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(T.self, from: data)
        else { return defaultValue }
        return decoded
    }

    func save(_ value: some Encodable, forKey key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }

    func remove(forKey key: String) {
        defaults.removeObject(forKey: key)
    }
}
