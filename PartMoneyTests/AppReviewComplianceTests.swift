//
//  AppReviewComplianceTests.swift
//  PartMoneyTests
//
//  Checks the built app bundle (the test host) for what App Store Connect expects:
//  a privacy manifest that declares the UserDefaults reason, and the export compliance
//  key. Also covers the Settings link rows.
//

import Foundation
import Testing
@testable import PartMoney

struct AppReviewComplianceTests {
    // MARK: Privacy manifest

    private func privacyManifest() throws -> [String: Any] {
        let url = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let data = try Data(contentsOf: url)
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        return try #require(plist as? [String: Any])
    }

    @Test func appBundleContainsThePrivacyManifest() throws {
        _ = try privacyManifest()
    }

    @Test func privacyManifestDeclaresNoTrackingAndNoCollectedData() throws {
        let manifest = try privacyManifest()
        #expect(manifest["NSPrivacyTracking"] as? Bool == false)
        #expect((manifest["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
    }

    @Test func privacyManifestDeclaresTheUserDefaultsReason() throws {
        let manifest = try privacyManifest()
        let types = try #require(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        let userDefaults = types.first {
            $0["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategoryUserDefaults"
        }
        #expect(userDefaults?["NSPrivacyAccessedAPITypeReasons"] as? [String] == ["CA92.1"])
    }

    // MARK: Export compliance

    @Test func infoPlistDeclaresNoNonExemptEncryption() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "ITSAppUsesNonExemptEncryption") as? Bool == false)
    }

    // MARK: Settings links

    @Test func noLinksWhenNoURLsAreSet() {
        #expect(AppLinks.items(privacyPolicy: nil, support: nil).isEmpty)
    }

    @Test func privacyPolicyComesBeforeSupport() {
        let privacy = URL(string: "https://example.com/privacy")!
        let support = URL(string: "https://example.com/support")!
        let items = AppLinks.items(privacyPolicy: privacy, support: support)
        #expect(items.map(\.kind) == [.privacyPolicy, .support])
        #expect(items.map(\.url) == [privacy, support])
    }

    @Test func nonHTTPSLinksAreDropped() {
        let items = AppLinks.items(
            privacyPolicy: URL(string: "http://example.com/privacy"),
            support: URL(string: "support")
        )
        #expect(items.isEmpty)
    }
}
