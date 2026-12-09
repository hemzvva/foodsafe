import Testing
@testable import FoodSafeCore

@Suite("T-09 vectors: availability, stock state, order and search")
struct StockVectorTests {
    @Test("B-07 availability", arguments: try Fixtures.vectors(of: "B-07"))
    func b07(_ vector: Vector) throws {
        let content = try vector.content()
        let today = try vector.day("today")
        let kind = try #require(vector.input["kind"]).string()
        let available: Bool
        switch kind {
        case "kitchen":
            let rows = try vector.kitchenRows(content)
            available = Availability.isAvailable(
                ingredientId: try #require(vector.input["ingredientId"]).string(),
                amount: try VectorRead.decimal(vector.input["amount"]),
                unit: try VectorRead.unit(vector.input["unit"]),
                rows: rows,
                today: today
            )
        case "rows":
            let rows = try vector.rows("rows", content: content)
            let line = try #require(vector.input["line"])
            let amount = Amounts.scaled(
                try VectorRead.decimal(line["amount"]),
                servings: try #require(vector.input["servings"]).int(),
                base: try #require(vector.input["baseServings"]).int()
            )
            available = Availability.isAvailable(
                ingredientId: try #require(line["ingredientId"]).string(),
                amount: amount,
                unit: try VectorRead.unit(line["unit"]),
                rows: rows,
                today: today
            )
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
            return
        }
        let want = try vector.expected.bool()
        #expect(available == want, "\(vector.label)")
    }

    @Test("B-11 stock state", arguments: try Fixtures.vectors(of: "B-11"))
    func b11(_ vector: Vector) throws {
        let state = StockRules.state(
            quantity: try VectorRead.decimal(vector.input["quantity"]),
            startingQuantity: try VectorRead.decimal(vector.input["startingQuantity"])
        )
        #expect(VectorText.json(state) == vector.expected, "\(vector.label)")
    }

    @Test("B-12 order and search", arguments: try Fixtures.vectors(of: "B-12"))
    func b12(_ vector: Vector) throws {
        let content = try vector.content()
        let today = try vector.day("today")
        let kind = try #require(vector.input["kind"]).string()
        let ids: [String]
        switch kind {
        case "order":
            ids = StockRules.sorted(try vector.kitchenRows(content), today: today).map(\.id)
        case "orderRows":
            ids = StockRules.sorted(try vector.rows("rows", content: content), today: today).map(\.id)
        case "search":
            ids = StockRules.search(
                try vector.kitchenRows(content),
                text: try #require(vector.input["text"]).string(),
                zone: try VectorRead.zone(vector.input["zone"])
            ).map(\.id)
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
            return
        }
        let want = try VectorRead.ids(vector.expected)
        #expect(ids == want, "\(vector.label)")
    }
}
