//
//  AppLinks.swift
//  PartMoney
//
//  Public web pages the app links to from Settings. App Review guideline 5.1.1(i) asks
//  for the privacy policy to be reachable inside the app, and 1.5 for a way to contact
//  the developer. Fill both URLs in before submitting to App Store review; a link whose
//  URL is nil is not shown.
//

import Foundation

nonisolated struct AppLinkItem: Equatable, Identifiable {
    enum Kind: Equatable { case privacyPolicy, support }

    let kind: Kind
    let url: URL

    var id: Kind { kind }
}

nonisolated enum AppLinks {
    // TODO: set before App Store submission (the page hosting the privacy policy draft).
    static let privacyPolicy: URL? = nil
    // TODO: set before App Store submission (the support page with a contact address).
    static let support: URL? = nil

    static var items: [AppLinkItem] { items(privacyPolicy: privacyPolicy, support: support) }

    /// Rows for Settings, privacy policy first. Only https URLs are kept, so a typo such
    /// as a plain-http or relative address never ships as a broken link.
    static func items(privacyPolicy: URL?, support: URL?) -> [AppLinkItem] {
        [
            privacyPolicy.map { AppLinkItem(kind: .privacyPolicy, url: $0) },
            support.map { AppLinkItem(kind: .support, url: $0) },
        ]
        .compactMap { $0 }
        .filter { $0.url.scheme?.lowercased() == "https" && $0.url.host != nil }
    }
}
