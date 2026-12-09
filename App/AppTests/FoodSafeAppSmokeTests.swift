import Foundation
import Testing
@testable import FoodSafe

/// The smoke test of card T-00: the app bundle builds and loads.
@Suite("T-00 app bundle")
struct FoodSafeAppSmokeTests {
    @Test("T-00 the app bundle loads")
    func appBundleLoads() throws {
        let name = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
        #expect(name == "FoodSafe")
    }
}
