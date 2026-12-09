import Foundation
import Testing
@testable import FoodSafeCore

/// The smoke test of card T-00: the FoodSafeCore target builds and loads.
@Suite("T-00 FoodSafeCore")
struct FoodSafeCoreSmokeTests {
    @Test("T-00 the FoodSafeCore target loads")
    func targetLoads() {
        #expect(CoreScaffold.layerName == "FoodSafeCore")
    }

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
