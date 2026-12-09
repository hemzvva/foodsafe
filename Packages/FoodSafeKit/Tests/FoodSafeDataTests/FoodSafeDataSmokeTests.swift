import Testing
@testable import FoodSafeCore
@testable import FoodSafeData

/// The smoke test of card T-00: the FoodSafeData target builds and loads.
@Suite("T-00 FoodSafeData")
struct FoodSafeDataSmokeTests {
    @Test("T-00 the FoodSafeData target loads")
    func targetLoads() {
        #expect(DataScaffold.layerName == "FoodSafeData")
        #expect(CoreScaffold.layerName == "FoodSafeCore")
    }
}
