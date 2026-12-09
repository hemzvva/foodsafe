import Foundation
import Testing
import UIKit
@testable import FoodSafe

/// The smoke tests of card T-00: the app bundle builds, loads and holds the
/// kit resources and fonts that `project.yml` copies.
@Suite("T-00 app bundle")
struct FoodSafeAppSmokeTests {
    @Test("T-00 the app bundle loads")
    func appBundleLoads() throws {
        let name = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
        #expect(name == "FoodSafe")
    }

    @Test("T-00 the kit resources are in the bundle")
    func kitResourcesAreBundled() {
        #expect(Bundle.main.url(forResource: "content", withExtension: "json") != nil)
        #expect(Bundle.main.url(forResource: "art-manifest", withExtension: "json", subdirectory: "art") != nil)
        #expect(Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: "fonts")?.count == 5)
    }

    @Test("T-00 the five fonts are registered")
    func fontsAreRegistered() {
        let names = [
            "CaveatBrush-Regular",
            "Kalam-Bold",
            "Kalam-Light",
            "Kalam-Regular",
            "PatrickHand-Regular",
        ]
        for name in names {
            #expect(UIFont(name: name, size: 12) != nil, "\(name)")
        }
    }
}
