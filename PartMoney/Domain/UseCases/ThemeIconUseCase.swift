//
//  ThemeIconUseCase.swift
//  PartMoney
//
//  Keeps the app icon in step with the theme color. Green is the primary icon, so
//  it maps to nil; every other color has an alternate icon named AppIcon-<color>.
//

extension WorkColor {
    var alternateIconName: String? {
        self == .green ? nil : "AppIcon-\(rawValue)"
    }
}

protocol ThemeIconUseCase {
    var isSupported: Bool { get }
    func sync(enabled: Bool, color: WorkColor) async
}

final class DefaultThemeIconUseCase: ThemeIconUseCase {
    private let service: AppIconService

    init(service: AppIconService) {
        self.service = service
    }

    var isSupported: Bool { service.isSupported }

    func sync(enabled: Bool, color: WorkColor) async {
        guard service.isSupported else { return }
        let target = enabled ? color.alternateIconName : nil
        // iOS shows a system alert on every change, so skip no-op requests.
        guard target != service.currentIconName else { return }
        try? await service.setIcon(named: target)
    }
}
