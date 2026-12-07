//
//  DataResetItem.swift
//  PartMoney
//
//  Domain entity — a category of user data that can be reset on its own.
//  Purchases are deliberately not listed: they belong to the Apple ID.
//

import Foundation

enum DataResetItem: CaseIterable {
    case works, presets, settings
}
