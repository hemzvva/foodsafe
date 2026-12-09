import Foundation
import Testing
@testable import FoodSafeCore

@Suite("T-09 Content")
struct ContentTests {
    @Test("c1.json decodes and its lookups answer")
    func c1Decodes() throws {
        let content = try ContentBundle.decode(c1Data())
        #expect(content.ingredients.count == 21)
        #expect(content.recipes.count == 4)
        #expect(content.clusters.count == 1)
        #expect(content.factors.isEmpty)
        #expect(content.ingredient("tomato")?.name == "Tomatoes")
        #expect(content.recipe("tomato-pasta")?.title == "Tomato Pasta")
        #expect(content.clusterMembers(of: "chicken") == ["chicken", "lentil"])
        #expect(content.clusterMembers(of: "tomato") == nil)
        #expect(content.ingredient("unknown") == nil)
        #expect(content.recipe("unknown") == nil)
        #expect(content.factor(from: "chicken", unit: .g, to: "lentil") == nil)
    }

    @Test("I-01 a bad ingredient id throws badId")
    func i01BadId() throws {
        try expect(.badId("Tomato")) { object in
            try changeCatalog(&object, at: 0) { $0["id"] = "Tomato" }
        }
    }

    @Test("I-01 a duplicate recipe id throws badId")
    func i01DuplicateId() throws {
        try expect(.badId("tomato-pasta")) { object in
            var recipes = try array(object, "recipes")
            recipes[1]["id"] = recipes[0]["id"]
            object["recipes"] = recipes
        }
    }

    @Test("I-02 an empty ingredient name throws badIngredient")
    func i02EmptyName() throws {
        try expect(.badIngredient("tomato")) { object in
            try changeCatalog(&object, at: 0) { $0["name"] = " \t" }
        }
    }

    @Test("I-02 a zero default quantity throws badIngredient")
    func i02ZeroQuantity() throws {
        try expect(.badIngredient("tomato")) { object in
            try changeCatalog(&object, at: 0) { $0["defaultQuantity"] = "0" }
        }
    }

    @Test("I-02 three decimals throw badIngredient")
    func i02ThreeDecimals() throws {
        try expect(.badIngredient("tomato")) { object in
            try changeCatalog(&object, at: 0) { $0["defaultQuantity"] = "1.234" }
        }
    }

    @Test("I-02 an unknown cluster id throws badIngredient")
    func i02UnknownCluster() throws {
        try expect(.badIngredient("tomato")) { object in
            try changeCatalog(&object, at: 0) { $0["clusterId"] = "unknown" }
        }
    }

    @Test("I-03 a line of no catalog ingredient throws badLine")
    func i03UnknownIngredient() throws {
        try expect(.badLine("tomato-pasta/unknown")) { object in
            try changeRecipeLine(&object, recipe: 0, line: 0) { $0["ingredientId"] = "unknown" }
        }
    }

    @Test("I-03 a zero line amount throws badLine")
    func i03ZeroAmount() throws {
        try expect(.badLine("tomato-pasta/pasta")) { object in
            try changeRecipeLine(&object, recipe: 0, line: 0) { $0["amount"] = "0" }
        }
    }

    @Test("I-03 a second line for one ingredient throws badLine")
    func i03DuplicateLine() throws {
        try expect(.badLine("tomato-pasta/pasta")) { object in
            var recipes = try array(object, "recipes")
            var lines = try recipeArray(recipes[0], "ingredients")
            lines.append(lines[0])
            recipes[0]["ingredients"] = lines
            object["recipes"] = recipes
        }
    }

    @Test("I-04 zero base servings throw badRecipe")
    func i04ZeroServings() throws {
        try expect(.badRecipe("tomato-pasta")) { object in
            try changeRecipe(&object, at: 0) { $0["baseServings"] = 0 }
        }
    }

    @Test("I-04 no required line throws badRecipe")
    func i04NoRequiredLine() throws {
        try expect(.badRecipe("tomato-pasta")) { object in
            var recipes = try array(object, "recipes")
            var lines = try recipeArray(recipes[0], "ingredients")
            for index in lines.indices {
                lines[index]["isOptional"] = true
            }
            recipes[0]["ingredients"] = lines
            object["recipes"] = recipes
        }
    }

    @Test("I-05 an empty step title throws badStep")
    func i05EmptyTitle() throws {
        try expect(.badStep("tomato-pasta/0")) { object in
            try changeStep(&object, recipe: 0, step: 0) { $0["title"] = " " }
        }
    }

    @Test("I-05 a step ingredient outside the recipe throws badStep")
    func i05UnknownStepIngredient() throws {
        try expect(.badStep("tomato-pasta/0")) { object in
            try changeStep(&object, recipe: 0, step: 0) { $0["ingredientIds"] = ["unknown"] }
        }
    }

    @Test("I-05 a zero timer throws badStep")
    func i05ZeroTimer() throws {
        try expect(.badStep("tomato-pasta/0")) { object in
            try changeStep(&object, recipe: 0, step: 0) { $0["timerSeconds"] = 0 }
        }
    }

    @Test("I-06 an art id without the group.name shape throws badArtId")
    func i06BadArtId() throws {
        try expect(.badArtId("tomato/artId")) { object in
            try changeCatalog(&object, at: 0) { $0["artId"] = "Tomato" }
        }
    }

    @Test("I-07 one reason throws badCluster")
    func i07OneReason() throws {
        try expect(.badCluster("protein")) { object in
            var clusters = try array(object, "swapClusters")
            clusters[0]["reasons"] = ["Only one."]
            object["swapClusters"] = clusters
        }
    }

    @Test("I-07 one member throws badCluster")
    func i07OneMember() throws {
        try expect(.badCluster("protein")) { object in
            var clusters = try array(object, "swapClusters")
            clusters[0]["memberIds"] = ["chicken"]
            object["swapClusters"] = clusters
        }
    }

    @Test("I-08 a cluster id that the cluster does not list throws badCluster")
    func i08Membership() throws {
        try expect(.badCluster("tomato")) { object in
            try changeCatalog(&object, at: 0) { $0["clusterId"] = "protein" }
        }
    }

    @Test("I-09 a factor target of the wrong kind throws badFactor")
    func i09WrongKind() throws {
        try expect(.badFactor("chicken/g/lentil")) { object in
            var factors = try array(object, "swapFactors")
            factors.append(factorObject(from: "chicken", fromUnit: "g", to: "lentil", toUnit: "ml", amount: "1"))
            object["swapFactors"] = factors
        }
    }

    @Test("I-09 a duplicate factor triple throws badFactor")
    func i09Duplicate() throws {
        try expect(.badFactor("chicken/g/lentil")) { object in
            var factors = try array(object, "swapFactors")
            let factor = factorObject(from: "chicken", fromUnit: "g", to: "lentil", toUnit: "g", amount: "1")
            factors.append(factor)
            factors.append(factor)
            object["swapFactors"] = factors
        }
    }

    @Test("I-10 a needed factor that is missing throws missingFactor; parse loads it")
    func i10MissingFactor() throws {
        var object = try c1Object()
        var recipes = try array(object, "recipes")
        var lines = try recipeArray(recipes[0], "ingredients")
        lines.append(["ingredientId": "chicken", "amount": "100", "unit": "ml", "isOptional": false])
        recipes[0]["ingredients"] = lines
        object["recipes"] = recipes
        let data = try encode(object)

        #expect(throws: ContentError.missingFactor("chicken/ml/lentil")) {
            try ContentBundle.decode(data)
        }
        let parsed = try ContentBundle.parse(data)
        #expect(parsed.recipe("tomato-pasta")?.lines.count == 8)
    }

    @Test("I-19 a timer of 3601 seconds throws badTimer")
    func i19BadTimer() throws {
        try expect(.badTimer("tomato-pasta/1")) { object in
            try changeStep(&object, recipe: 0, step: 1) { $0["timerSeconds"] = 3601 }
        }
    }

    @Test("I-19 a timer of 3660 seconds is a whole number of minutes")
    func i19WholeMinutes() throws {
        var object = try c1Object()
        try changeStep(&object, recipe: 0, step: 1) { $0["timerSeconds"] = 3660 }
        let content = try ContentBundle.decode(encode(object))
        #expect(content.recipes[0].steps[1].timerSeconds == 3660)
    }

    @Test("A text that is not JSON throws unreadable")
    func unreadableNotJSON() {
        #expect(throws: ContentError.unreadable("content")) {
            try ContentBundle.decode(Data("not json".utf8))
        }
    }

    @Test("A missing field throws unreadable")
    func unreadableMissingField() throws {
        var object = try c1Object()
        try changeCatalog(&object, at: 0) { $0.removeValue(forKey: "name") }
        let data = try encode(object)
        #expect(throws: ContentError.unreadable("content")) {
            try ContentBundle.decode(data)
        }
    }

    @Test("A decimal such as 1e3 throws unreadable")
    func unreadableDecimal() throws {
        var object = try c1Object()
        try changeCatalog(&object, at: 0) { $0["defaultQuantity"] = "1e3" }
        let data = try encode(object)
        #expect(throws: ContentError.unreadable("content")) {
            try ContentBundle.decode(data)
        }
    }

    @Test("A unit outside the closed list throws unreadable")
    func unreadableUnit() throws {
        var object = try c1Object()
        try changeCatalog(&object, at: 0) { $0["defaultUnit"] = "kg" }
        let data = try encode(object)
        #expect(throws: ContentError.unreadable("content")) {
            try ContentBundle.decode(data)
        }
    }
}

private func c1Data() throws -> Data {
    let url = try #require(Bundle.module.url(forResource: "c1", withExtension: "json"))
    return try Data(contentsOf: url)
}

private func c1Object() throws -> [String: Any] {
    let raw = try JSONSerialization.jsonObject(with: c1Data())
    return try #require(raw as? [String: Any])
}

private func encode(_ object: [String: Any]) throws -> Data {
    try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
}

private func array(_ object: [String: Any], _ key: String) throws -> [[String: Any]] {
    try #require(object[key] as? [[String: Any]])
}

private func recipeArray(_ recipe: [String: Any], _ key: String) throws -> [[String: Any]] {
    try #require(recipe[key] as? [[String: Any]])
}

private func changeCatalog(
    _ object: inout [String: Any],
    at index: Int,
    _ change: (inout [String: Any]) -> Void
) throws {
    var catalog = try array(object, "catalog")
    change(&catalog[index])
    object["catalog"] = catalog
}

private func changeRecipe(
    _ object: inout [String: Any],
    at index: Int,
    _ change: (inout [String: Any]) -> Void
) throws {
    var recipes = try array(object, "recipes")
    change(&recipes[index])
    object["recipes"] = recipes
}

private func changeRecipeLine(
    _ object: inout [String: Any],
    recipe: Int,
    line: Int,
    _ change: (inout [String: Any]) -> Void
) throws {
    var recipes = try array(object, "recipes")
    var lines = try recipeArray(recipes[recipe], "ingredients")
    change(&lines[line])
    recipes[recipe]["ingredients"] = lines
    object["recipes"] = recipes
}

private func changeStep(
    _ object: inout [String: Any],
    recipe: Int,
    step: Int,
    _ change: (inout [String: Any]) -> Void
) throws {
    var recipes = try array(object, "recipes")
    var steps = try recipeArray(recipes[recipe], "steps")
    change(&steps[step])
    recipes[recipe]["steps"] = steps
    object["recipes"] = recipes
}

private func factorObject(
    from: String,
    fromUnit: String,
    to: String,
    toUnit: String,
    amount: String
) -> [String: Any] {
    [
        "fromId": from,
        "fromUnit": fromUnit,
        "toId": to,
        "toUnit": toUnit,
        "toAmountPerFromUnit": amount
    ]
}

private func expect(
    _ error: ContentError,
    _ mutate: (inout [String: Any]) throws -> Void
) throws {
    var object = try c1Object()
    try mutate(&object)
    let data = try encode(object)
    #expect(throws: error) {
        try ContentBundle.decode(data)
    }
}
