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
}

/// Which preview image Settings shows: the theme color's icon while matching is on,
/// otherwise the default icon (its light/dark variant follows the app's appearance).
enum AppIconPreview {
    static let defaultImageName = "IconPreview-default"

    static func imageName(matchTheme: Bool, color: WorkColor) -> String {
        matchTheme ? color.iconPreviewName : defaultImageName
    }
}

protocol ThemeIconUseCase {
    var isSupported: Bool { get }
    /// True when applying would actually change the Home Screen icon.
    func needsUpdate(enabled: Bool, color: WorkColor) -> Bool
    func sync(enabled: Bool, color: WorkColor) async
}

final class DefaultThemeIconUseCase: ThemeIconUseCase {
    private let service: AppIconService

    init(service: AppIconService) {
        self.service = service
    }

    var isSupported: Bool { service.isSupported }

    func needsUpdate(enabled: Bool, color: WorkColor) -> Bool {
        service.isSupported && (enabled ? color.alternateIconName : nil) != service.currentIconName
    }

    func sync(enabled: Bool, color: WorkColor) async {
        guard service.isSupported else { return }
        let target = enabled ? color.alternateIconName : nil
        // iOS shows a system alert on every change, so skip no-op requests.
        guard target != service.currentIconName else { return }
        try? await service.setIcon(named: target)
    }
}
