import Testing
@testable import FoodSafeCore

@Suite("T-10 vectors: matching, order and substitution")
struct MatchingVectorTests {
    @Test("B-08 match a recipe against the kitchen", arguments: try Fixtures.vectors(of: "B-08"))
    func b08(_ vector: Vector) throws {
        let content = try vector.content()
        let today = try vector.day("today")
        let kind = try #require(vector.input["kind"]).string()
        let rows: [Row]
        switch kind {
        case "kitchen":
            rows = try vector.kitchenRows(content)
        case "inline":
            rows = try vector.rows("rows", content: content)
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
            return
        }
        let recipeId = try #require(vector.input["recipeId"]).string()
        let recipe = try #require(content.recipe(recipeId), "\(vector.label): \(recipeId)")
        let servings = try #require(vector.input["servings"]).int()
        let match = Matching.match(recipe, servings: servings, rows: rows, content: content, today: today)
        let actual = VectorText.matchText(match, content: content)
        #expect(actual == vector.expected, "\(vector.label)")
    }

    @Test("B-09 suggestions in order, tier titles and tab texts", arguments: try Fixtures.vectors(of: "B-09"))
    func b09(_ vector: Vector) throws {
        let kind = try #require(vector.input["kind"]).string()
        switch kind {
        case "kitchen", "inline":
            let content = try vector.content()
            let today = try vector.day("today")
            let rows = kind == "kitchen" ? try vector.kitchenRows(content) : try vector.rows("rows", content: content)
            let ids = Matching.suggestions(content: content, rows: rows, today: today, servings: [:]).map(\.recipe.id)
            let want = try VectorRead.ids(vector.expected)
            #expect(ids == want, "\(vector.label)")
        case "tierTitles":
            let actual = MatchTier.allCases.map { tier in
                JSONValue.object([
                    "tier": .string(tier.rawValue),
                    "title": .string(Matching.tierTitle(tier))
                ])
            }
            #expect(.array(actual) == vector.expected, "\(vector.label)")
        case "tierTab":
            let tierText = try #require(vector.input["tier"]).string()
            let tier = try #require(MatchTier(rawValue: tierText), "\(vector.label): \(tierText)")
            let count = try #require(vector.input["count"]).int()
            let want = try vector.expected.string()
            #expect(Matching.tierTabText(tier, count: count) == want, "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }

    @Test("B-10 substitute amount at one serving", arguments: try Fixtures.vectors(of: "B-10"))
    func b10(_ vector: Vector) throws {
        let content = try vector.content()
        let line = RecipeLine(
            ingredientId: try #require(vector.input["fromIngredientId"]).string(),
            amount: try VectorRead.decimal(vector.input["amount"]),
            unit: try VectorRead.unit(vector.input["fromUnit"]),
            isOptional: false
        )
        let substituteId = try #require(vector.input["substituteId"]).string()
        let quantity = Substitution.amount(
            of: line, servings: 1, base: 1, substituteId: substituteId, content: content
        )
        if vector.expected.isNull {
            #expect(quantity == nil, "\(vector.label)")
            return
        }
        let expected = try vector.expected.object()
        let wantAmount = try VectorRead.decimal(expected["amount"])
        let wantUnit = try #require(expected["unit"]).string()
        #expect(quantity?.amount == wantAmount, "\(vector.label)")
        #expect(quantity?.unit.rawValue == wantUnit, "\(vector.label)")
    }
}
