import Testing
@testable import FoodSafeCore

@Suite("T-10 vectors: Home counts, cook next and share text")
struct HomeShareVectorTests {
    @Test("B-21 Home counts and cook next", arguments: try Fixtures.vectors(of: "B-21"))
    func b21(_ vector: Vector) throws {
        let content = try vector.content()
        let today = try vector.day("today")
        let kind = try #require(vector.input["kind"]).string()
        switch kind {
        case "counts":
            let counts = HomeRules.counts(rows: try vector.kitchenRows(content), today: today)
            let actual = JSONValue.object([
                "alertCount": .int(counts.alertCount),
                "alertRows": .array(counts.alertRows.map(JSONValue.string)),
                "expiringSoon": .int(counts.expiringSoon),
                "lowStock": .int(counts.lowStock),
                "almostEmpty": .int(counts.almostEmpty)
            ])
            #expect(actual == vector.expected, "\(vector.label)")
        case "cookNext", "cookNextRows":
            let rows = kind == "cookNext" ? try vector.kitchenRows(content) : try vector.rows("rows", content: content)
            let ordered = Matching.suggestions(content: content, rows: rows, today: today, servings: [:])
            let next = HomeRules.cookNext(ordered)
            if vector.expected.isNull {
                #expect(next == nil, "\(vector.label)")
                return
            }
            let expected = try vector.expected.object()
            let wantLine = try #require(expected["line"]).string()
            let wantRecipe = try #require(expected["recipeId"]).string()
            #expect(next?.recipe.id == wantRecipe, "\(vector.label)")
            if let next {
                #expect(HomeRules.cookNextLine(next, content: content) == wantLine, "\(vector.label)")
            }
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }

    @Test("B-23 share text of the missing lines", arguments: try Fixtures.vectors(of: "B-23"))
    func b23(_ vector: Vector) throws {
        let content = try vector.content()
        let recipeId = try #require(vector.input["recipeId"]).string()
        let recipe = try #require(content.recipe(recipeId), "\(vector.label): \(recipeId)")
        let servings = try #require(vector.input["servings"]).int()
        var shown: [ShownState] = []
        for value in try #require(vector.input["shown"]).array() {
            let text = try value.string()
            shown.append(try #require(ShownState(rawValue: text), "\(vector.label): \(text)"))
        }
        let actual = ShareText.text(recipe: recipe, servings: servings, shown: shown, content: content)
        #expect(VectorText.optional(actual) == vector.expected, "\(vector.label)")
    }
}
