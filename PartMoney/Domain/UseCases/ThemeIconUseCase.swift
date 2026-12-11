//
//  ThemeIconUseCase.swift
//  PartMoney
//
//  Keeps the app icon in step with the theme color, but only while the user has
//  turned that on. Every color has an alternate icon named AppIcon-<color>; with the
//  switch off, the primary AppIcon (its light and dark variants) is shown.
//

extension WorkColor {
    var alternateIconName: String? {
        "AppIcon-\(rawValue)"
    }

    /// Small copy of the icon in a regular image set (app icon sets can't be loaded
    /// by name), used for the preview in Settings.
    var iconPreviewName: String { "IconPreview-\(rawValue)" }

    /// Theme-colored home screen icons other than these are part of the paid upgrade.
    var isFreeIcon: Bool { self == .green || self == .blue }
}

/// Which preview image Settings shows: the theme color's icon while matching is on,
/// otherwise the default icon (its light/dark variant follows the app's appearance).
enum AppIconPreview {
    static let defaultImageName = "IconPreview-default"

    static func imageName(matchTheme: Bool, color: WorkColor) -> String {
        matchTheme ? color.iconPreviewName : defaultImageName
    }
}

/// The Home Screen icon the current settings call for. With matching on it is the theme
/// color's icon; with it off it follows the screen mode: System uses the primary AppIcon
/// (iOS picks light/dark itself), Light and Dark pin the matching artwork.
enum AppIconSelection {
    static func iconName(matchTheme: Bool, color: WorkColor, appearance: AppAppearance) -> String? {
        if matchTheme { return color.alternateIconName }
        switch appearance {
        case .system: return nil
        case .light: return "AppIcon-light"
        case .dark: return "AppIcon-dark"
        }
    }
}

protocol ThemeIconUseCase {
    var isSupported: Bool { get }
    /// True when the chosen theme icon is a paid one the user hasn't unlocked.
    func requiresUnlock(enabled: Bool, color: WorkColor) -> Bool
    /// True when applying would actually change the Home Screen icon.
    func needsUpdate(enabled: Bool, color: WorkColor, appearance: AppAppearance) -> Bool
    func sync(enabled: Bool, color: WorkColor, appearance: AppAppearance) async
}

final class DefaultThemeIconUseCase: ThemeIconUseCase {
    private let service: AppIconService
    private let entitlementRepository: EntitlementRepository

    init(service: AppIconService, entitlementRepository: EntitlementRepository) {
        self.service = service
        self.entitlementRepository = entitlementRepository
    }

    func requiresUnlock(enabled: Bool, color: WorkColor) -> Bool {
        enabled && !color.isFreeIcon && !entitlementRepository.hasUnlimitedPresets()
    }

    var isSupported: Bool { service.isSupported }

    func needsUpdate(enabled: Bool, color: WorkColor, appearance: AppAppearance) -> Bool {
        service.isSupported
            && AppIconSelection.iconName(matchTheme: enabled, color: color, appearance: appearance) != service.currentIconName
    }

    func sync(enabled: Bool, color: WorkColor, appearance: AppAppearance) async {
        guard service.isSupported, !requiresUnlock(enabled: enabled, color: color) else { return }
        let target = AppIconSelection.iconName(matchTheme: enabled, color: color, appearance: appearance)
        // iOS shows a system alert on every change, so skip no-op requests.
        guard target != service.currentIconName else { return }
        try? await service.setIcon(named: target)
    }
}
