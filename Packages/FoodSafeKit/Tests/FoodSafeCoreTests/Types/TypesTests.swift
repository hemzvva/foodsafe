import Testing
@testable import FoodSafeCore

@Suite("T-09 enums and Row")
struct TypesTests {
    @Test("Every raw value is the text that the content and the vectors use")
    func rawValues() {
        #expect(MeasureUnit.allCases.map(\.rawValue) == ["g", "ml", "L", "pcs", "cloves"])
        #expect(UnitKind.allCases.map(\.rawValue) == ["mass", "volume", "piece", "clove"])
        #expect(StorageZone.allCases.map(\.rawValue) == ["pantry", "fridge", "freezer"])
        #expect(IngredientCategory.allCases.map(\.rawValue) == ["vegetables", "fruits", "dairy", "grains", "proteins", "others"])
        #expect(Badge.allCases.map(\.rawValue) == ["Expired", "Soon"])
        #expect(StockState.allCases.map(\.rawValue) == ["Almost Empty", "Low Stock"])
        #expect(MatchTier.allCases.map(\.rawValue) == ["readyNow", "almostReady", "smartSwap"])
        #expect(ShownState.allCases.map(\.rawValue) == ["have", "swap", "missing", "missingOptional"])
        #expect(Outcome.allCases.map(\.rawValue) == ["used", "thrownAway"])
        #expect(OutcomeSource.allCases.map(\.rawValue) == ["cook", "manual"])
        #expect(PermissionState.allCases.map(\.rawValue) == ["authorized", "denied", "notDetermined"])
        #expect(ProposalKind.allCases.map(\.rawValue) == ["amount", "presence"])
    }

    @Test("MeasureUnit kinds and factors follow B-06")
    func measureUnitKinds() {
        #expect(MeasureUnit.g.kind == .mass)
        #expect(MeasureUnit.ml.kind == .volume)
        #expect(MeasureUnit.l.kind == .volume)
        #expect(MeasureUnit.pcs.kind == .piece)
        #expect(MeasureUnit.cloves.kind == .clove)
        #expect(MeasureUnit.l.toBase == 1000)
        #expect(MeasureUnit.ml.toBase == 1)
    }

    @Test("Row keeps the fields the rules read")
    func row() throws {
        let expiry = try #require(CalendarDay(iso: "2026-04-20"))
        let row = Row(
            id: "00000000-0000-4000-8000-000000000001",
            ingredientId: "tomato",
            name: "Tomatoes",
            quantity: 500,
            startingQuantity: 500,
            unit: .g,
            zone: .fridge,
            expiry: expiry,
            addedAt: 1_776_000_000,
            isEstimate: false
        )
        #expect(row.id == "00000000-0000-4000-8000-000000000001")
        #expect(row.ingredientId == "tomato")
        #expect(row.name == "Tomatoes")
        #expect(row.quantity == 500)
        #expect(row.startingQuantity == 500)
        #expect(row.unit == .g)
        #expect(row.zone == .fridge)
        #expect(row.expiry == expiry)
        #expect(row.addedAt == 1_776_000_000)
        #expect(row.isEstimate == false)
    }
}
