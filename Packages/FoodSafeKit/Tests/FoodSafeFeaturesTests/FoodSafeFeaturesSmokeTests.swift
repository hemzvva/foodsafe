import Testing
@testable import FoodSafeCore
@testable import FoodSafeData
@testable import FoodSafeFakes
@testable import FoodSafeFeatures
@testable import FoodSafeServices

/// The smoke test of card T-00: the FoodSafeFeatures target builds and loads.
@Suite("T-00 FoodSafeFeatures")
struct FoodSafeFeaturesSmokeTests {
    @Test("T-00 the FoodSafeFeatures target loads")
    func targetLoads() {
        #expect(FeaturesScaffold.layerName == "FoodSafeFeatures")
        #expect(FakesScaffold.layerName == "FoodSafeFakes")
        #expect(ServicesScaffold.layerName == "FoodSafeServices")
    }
}
