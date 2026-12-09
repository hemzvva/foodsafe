import Testing
@testable import FoodSafeCore
@testable import FoodSafeData
@testable import FoodSafeServices

/// The smoke test of card T-00: the FoodSafeServices target builds and loads.
@Suite("T-00 FoodSafeServices")
struct FoodSafeServicesSmokeTests {
    @Test("T-00 the FoodSafeServices target loads")
    func targetLoads() {
        #expect(ServicesScaffold.layerName == "FoodSafeServices")
        #expect(DataScaffold.layerName == "FoodSafeData")
        #expect(CoreScaffold.layerName == "FoodSafeCore")
    }
}
