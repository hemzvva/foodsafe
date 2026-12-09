import Testing
@testable import FoodSafeCore

@Suite("T-09 vectors: add picker and owned text")
struct AddPickerVectorTests {
    @Test("B-27 add picker and owned text", arguments: try Fixtures.vectors(of: "B-27"))
    func b27(_ vector: Vector) throws {
        let content = try vector.content()
        let kind = try #require(vector.input["kind"]).string()
        switch kind {
        case "search":
            let ids = AddPicker.search(try #require(vector.input["query"]).string(), in: content)
            let want = try VectorRead.ids(vector.expected)
            #expect(ids == want, "\(vector.label)")
        case "category":
            let ids = AddPicker.category(try VectorRead.category(vector.input["category"]), in: content)
            let want = try VectorRead.ids(vector.expected)
            #expect(ids == want, "\(vector.label)")
        case "custom":
            let name = AddPicker.customName(for: try #require(vector.input["query"]).string(), in: content)
            #expect(VectorText.optional(name) == vector.expected, "\(vector.label)")
        case "about":
            let text = AddPicker.aboutText(shelfDays: try #require(vector.input["shelfDays"]).int())
            #expect(.string(text) == vector.expected, "\(vector.label)")
        case "owned":
            let rows = try vector.rows("rows", content: content)
            let text = AddPicker.youHave(
                rows: rows,
                ingredientId: try #require(vector.input["ingredientId"]).string()
            )
            #expect(VectorText.optional(text) == vector.expected, "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }
}
