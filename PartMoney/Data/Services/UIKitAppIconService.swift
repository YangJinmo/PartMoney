//
//  UIKitAppIconService.swift
//  PartMoney
//

import UIKit

final class UIKitAppIconService: AppIconService {
    var isSupported: Bool { UIApplication.shared.supportsAlternateIcons }
    var currentIconName: String? { UIApplication.shared.alternateIconName }

    func setIcon(named name: String?) async throws {
        try await UIApplication.shared.setAlternateIconName(name)
    }
}
