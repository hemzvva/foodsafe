import Testing
@testable import FoodSafeCore

/// The smoke test of card T-00: the FoodSafeCore target builds and loads.
@Suite("T-00 FoodSafeCore")
struct FoodSafeCoreSmokeTests {
    @Test("T-00 the FoodSafeCore target loads")
    func targetLoads() {
        #expect(CoreScaffold.layerName == "FoodSafeCore")
    }
}
