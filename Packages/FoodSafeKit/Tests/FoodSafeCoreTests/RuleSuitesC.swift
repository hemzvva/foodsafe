import Foundation
import Testing
@testable import FoodSafeCore

// MARK: - B-08, B-09

struct MatchingSuite: RuleSuite {
    let rules: Set<String> = ["B-08", "B-09"]

    func handles(_ vector: Vector) -> Bool {
        ["kitchen", "inline", "tierTitles", "tierTab"].contains(vectorKind(vector))
    }

    func check(_ vector: Vector) throws {
        let content = try vector.content()
        let kind = vectorKind(vector)
        if kind == "tierTitles" {
            let written = MatchTier.allCases.map { tier in
                JSONValue.object(["tier": .string(tier.rawValue), "title": .string(Matching.tierTitle(tier))])
            }
            #expect(.array(written) == vector.expected, "\(vector.label)")
            return
        }
        if kind == "tierTab" {
            let tierText = try vector.input.required("tier").string()
            guard let tier = MatchTier(rawValue: tierText) else {
                Issue.record("\(vector.label): unknown tier \(tierText)")
                return
            }
            let count = try vector.input.required("count").int()
            #expect(Matching.tierTabText(tier, count: count) == (try vector.expected.string()), "\(vector.label)")
            return
        }
        if vector.rule == "B-09" {
            let suggestions = Matching.suggestions(
                content: content, rows: try vector.rows(), today: try vector.today, servings: [:]
            )
            #expect(suggestions.map(\.recipe.id) == (try vector.expected.stringList()), "\(vector.label)")
            return
        }
        let match = Matching.match(
            try vector.recipe(in: content),
            servings: try vector.input.required("servings").int(),
            rows: try vector.rows(),
            content: content,
            today: try vector.today
        )
        let expected = try vector.expected.object()
        let lines = try expected["lines"]?.stringList() ?? []
        #expect(match.statuses.map(VectorText.status) == lines, "\(vector.label) lines")
        var tierText: String?
        if let tierValue = expected["tier"], !tierValue.isNull { tierText = try tierValue.string() }
        #expect(match.tier?.rawValue == tierText, "\(vector.label) tier")
        #expect(match.rescued.count == (try expected["rescueCount"]?.int()), "\(vector.label) rescued")
        #expect(Matching.statusLine(match, content: content) == (try expected["statusLine"]?.string()), "\(vector.label) status line")
    }
}

// MARK: - B-10

struct SubstitutionSuite: RuleSuite {
    let rules: Set<String> = ["B-10"]

    func handles(_ vector: Vector) -> Bool { true }

    func check(_ vector: Vector) throws {
        let content = try vector.parsedContent()
        let line = RecipeLine(
            ingredientId: try vector.input.required("fromIngredientId").string(),
            amount: try decimal(vector.input.required("amount").string()),
            unit: try unit(vector.input.required("fromUnit").string()),
            isOptional: false
        )
        let quantity = Substitution.amount(
            of: line, servings: 1, base: 1,
            substituteId: try vector.input.required("substituteId").string(),
            content: content
        )
        if vector.expected.isNull {
            #expect(quantity == nil, "\(vector.label)")
            return
        }
        let expected = try vector.expected.object()
        #expect(quantity?.amount == (try decimal(try expected["amount"]?.string() ?? "")), "\(vector.label) amount")
        #expect(quantity?.unit.rawValue == (try expected["unit"]?.string()), "\(vector.label) unit")
    }
}

// MARK: - B-16

struct CookingSuite: RuleSuite {
    let rules: Set<String> = ["B-16"]

    func handles(_ vector: Vector) -> Bool { true }

    func check(_ vector: Vector) throws {
        let content = try vector.parsedContent()
        let today = try vector.today
        let recipe = try recipe(from: vector)
        var swaps = [String: String]()
        if let list = vector.input["swaps"] {
            for entry in try list.array() {
                swaps[try entry.required("ingredientId").string()] = try entry.required("substituteId").string()
            }
        }
        let rows = try vector.rows()
        let proposals = Cooking.propose(
            recipe: recipe, servings: try vector.input.required("servings").int(),
            swaps: swaps, rows: rows, content: content, today: today
        )
        let expected = try vector.expected.object()
        let proposed = proposals.map { proposal in
            JSONValue.object([
                "line": .int(proposal.lineIndex),
                "kind": .string(proposal.kind.rawValue),
                "amount": proposal.kind == .amount ? .string(DecimalSupport.shortText(proposal.amount) ?? "") : .null,
                "unit": .string(proposal.unit.rawValue),
                "youHave": .string(Cooking.stockLine(for: proposal, rows: rows, today: today)),
            ])
        }
        #expect(.array(proposed) == expected["proposals"], "\(vector.label) proposals")

        var presenceOn = Set<String>()
        if let list = vector.input["presenceOn"] {
            for entry in try list.array() { presenceOn.insert(try entry.string()) }
        }
        let result = Cooking.apply(proposals, presenceOn: presenceOn, to: rows, today: today)
        let after = result.rows
            .map { row in
                JSONValue.object([
                    "id": .string(row.id),
                    "quantity": .string(DecimalSupport.shortText(row.quantity) ?? ""),
                    "startingQuantity": .string(DecimalSupport.shortText(row.startingQuantity) ?? ""),
                    "unit": .string(row.unit.rawValue),
                ])
            }
            .sorted { left, right in
                (left["id"]?.debugText ?? "") < (right["id"]?.debugText ?? "")
            }
        #expect(.array(after) == expected["after"], "\(vector.label) after")
        let events = result.events.map { event in
            JSONValue.object([
                "outcome": .string(event.outcome.rawValue),
                "source": .string(event.source.rawValue),
                "ingredientId": event.ingredientId.map { .string($0) } ?? .null,
                "quantity": .string(DecimalSupport.shortText(event.quantity) ?? ""),
                "unit": .string(event.unit.rawValue),
                "daysLeftAtEvent": .int(event.daysLeftAtEvent),
            ])
        }
        #expect(.array(events) == expected["events"], "\(vector.label) events")
    }

    /// The recipe of a vector: its lines and base, with the title and one step that B-16 never reads.
    private func recipe(from vector: Vector) throws -> Recipe {
        var lines = [RecipeLine]()
        for entry in try vector.input.required("lines").array() {
            lines.append(
                RecipeLine(
                    ingredientId: try entry.required("ingredientId").string(),
                    amount: try decimal(entry.required("amount").string()),
                    unit: try unit(entry.required("unit").string()),
                    isOptional: (try? entry.required("isOptional").bool()) ?? false
                )
            )
        }
        return Recipe(
            id: "vector", title: "Vector", heroArtId: "recipe.vector", totalMinutes: 1,
            baseServings: try vector.input.required("baseServings").int(),
            lines: lines,
            steps: [RecipeStep(title: "Step", instruction: "Step", pictureId: "step.vector", ingredientIds: [], timerSeconds: nil)]
        )
    }
}

// MARK: - B-21

struct HomeSuite: RuleSuite {
    let rules: Set<String> = ["B-21"]

    func handles(_ vector: Vector) -> Bool {
        ["cookNext", "cookNextRows", "counts"].contains(vectorKind(vector))
    }

    func check(_ vector: Vector) throws {
        let content = try vector.content()
        let today = try vector.today
        switch vectorKind(vector) {
        case "counts":
            let counts = HomeRules.counts(rows: try vector.rows(), today: today)
            let expected = try vector.expected.object()
            #expect(counts.alertCount == (try expected["alertCount"]?.int()), "\(vector.label) alert")
            #expect(counts.alertRows == (try expected["alertRows"]?.stringList()), "\(vector.label) names")
            #expect(counts.expiringSoon == (try expected["expiringSoon"]?.int()), "\(vector.label) expiring")
            #expect(counts.lowStock == (try expected["lowStock"]?.int()), "\(vector.label) low")
            #expect(counts.almostEmpty == (try expected["almostEmpty"]?.int()), "\(vector.label) almost empty")
        case "cookNext", "cookNextRows":
            let suggestions = Matching.suggestions(content: content, rows: try vector.rows(), today: today, servings: [:])
            let next = HomeRules.cookNext(suggestions)
            if vector.expected.isNull {
                #expect(next == nil, "\(vector.label)")
                return
            }
            let expected = try vector.expected.object()
            #expect(next?.recipe.id == (try expected["recipeId"]?.string()), "\(vector.label) recipe")
            if let next {
                #expect(HomeRules.cookNextLine(next, content: content) == (try expected["line"]?.string()), "\(vector.label) line")
            }
        default:
            Issue.record("\(vector.label): unknown kind \(vectorKind(vector))")
        }
    }
}

// MARK: - B-23

struct ShareSuite: RuleSuite {
    let rules: Set<String> = ["B-23"]

    func handles(_ vector: Vector) -> Bool { true }

    func check(_ vector: Vector) throws {
        let content = try vector.content()
        let shown = try vector.input.required("shown").stringList().compactMap { ShownState(rawValue: $0) }
        let text = ShareText.text(
            recipe: try vector.recipe(in: content),
            servings: try vector.input.required("servings").int(),
            shown: shown,
            content: content
        )
        let expected: String? = vector.expected.isNull ? nil : (try vector.expected.string())
        #expect(text == expected, "\(vector.label)")
    }
}
