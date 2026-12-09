import Foundation
import Testing
@testable import FoodSafeCore

/// T-00: the kit's fixture files are in the test bundle, not copied by hand.
@Suite("T-00 fixtures")
struct FoodSafeCoreSmokeTests {
    @Test("T-00 the kit fixtures are in the test bundle")
    func fixturesAreCopied() throws {
        for name in ["c1", "kitchens", "rules-vectors", "session-ss1"] {
            let url = try #require(
                Bundle.module.url(forResource: name, withExtension: "json")
            )
            #expect(try Data(contentsOf: url).isEmpty == false, "\(name).json is empty")
        }
    }
}
