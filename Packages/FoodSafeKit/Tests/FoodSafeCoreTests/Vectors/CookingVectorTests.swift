import Foundation
import Testing
@testable import FoodSafeCore

@Suite("T-10 vectors: cook and deduct")
struct CookingVectorTests {
    @Test("B-16 propose, apply and the stock lines", arguments: try Fixtures.vectors(of: "B-16"))
    func b16(_ vector: Vector) throws {
        let content = try vector.content()
        let today = try vector.day("today")
        var lines: [RecipeLine] = []
        for value in try #require(vector.input["lines"]).array() {
            lines.append(
                RecipeLine(
                    ingredientId: try #require(value["ingredientId"]).string(),
                    amount: try VectorRead.decimal(value["amount"]),
                    unit: try VectorRead.unit(value["unit"]),
                    isOptional: try #require(value["isOptional"]).bool()
                )
            )
        }
        let recipe = Recipe(
            id: "vector",
            title: "Vector",
            heroArtId: "",
            totalMinutes: 1,
            baseServings: try #require(vector.input["baseServings"]).int(),
            lines: lines,
            steps: [
                RecipeStep(title: "Step", instruction: "Step", pictureId: "step.vector", ingredientIds: [], timerSeconds: nil)
            ]
        )
        var swaps: [String: String] = [:]
        if let list = vector.input["swaps"] {
            for pair in try list.array() {
                swaps[try #require(pair["ingredientId"]).string()] = try #require(pair["substituteId"]).string()
            }
        }
        let rows = try vector.rows("rows", content: content)
        let servings = try #require(vector.input["servings"]).int()
        let proposals = Cooking.propose(
            recipe: recipe, servings: servings, swaps: swaps, rows: rows, content: content, today: today
        )
        let expected = try vector.expected.object()

        let wantProposals = try #require(expected["proposals"]).array()
        #expect(proposals.count == wantProposals.count, "\(vector.label) proposals")
        for (proposal, want) in zip(proposals, wantProposals) {
            let wantLine = try #require(want["line"]).int()
            let wantKind = try #require(want["kind"]).string()
            let wantUnit = try #require(want["unit"]).string()
            let wantYouHave = try #require(want["youHave"]).string()
            #expect(proposal.lineIndex == wantLine, "\(vector.label) line")
            #expect(proposal.kind.rawValue == wantKind, "\(vector.label) kind")
            #expect(proposal.unit.rawValue == wantUnit, "\(vector.label) unit")
            if let amount = want["amount"], amount.isNull {
                #expect(proposal.kind == .presence, "\(vector.label) presence kind")
                #expect(proposal.amount == 0, "\(vector.label) presence amount")
            } else {
                let wantAmount = try VectorRead.decimal(want["amount"])
                #expect(proposal.amount == wantAmount, "\(vector.label) amount")
            }
            #expect(
                Cooking.stockLine(for: proposal, rows: rows, today: today) == wantYouHave,
                "\(vector.label) youHave"
            )
        }

        var presenceOn = Set<String>()
        if let list = vector.input["presenceOn"] {
            for value in try list.array() {
                presenceOn.insert(try value.string())
            }
        }
        let result = Cooking.apply(proposals, presenceOn: presenceOn, to: rows, today: today)

        let wantAfter = try #require(expected["after"]).array()
        // The oracle emits `after` sorted by id (rules_reference.py emit); `apply` itself keeps the given order.
        let afterRows = result.rows.sorted { $0.id < $1.id }
        #expect(afterRows.count == wantAfter.count, "\(vector.label) after count")
        for (row, want) in zip(afterRows, wantAfter) {
            let wantId = try #require(want["id"]).string()
            let wantQuantity = try VectorRead.decimal(want["quantity"])
            let wantStarting = try VectorRead.decimal(want["startingQuantity"])
            let wantUnit = try #require(want["unit"]).string()
            #expect(row.id == wantId, "\(vector.label) after id")
            #expect(row.quantity == wantQuantity, "\(vector.label) after quantity")
            #expect(row.startingQuantity == wantStarting, "\(vector.label) after startingQuantity")
            #expect(row.unit.rawValue == wantUnit, "\(vector.label) after unit")
        }

        let wantEvents = try #require(expected["events"]).array()
        #expect(result.events.count == wantEvents.count, "\(vector.label) events count")
        for (event, want) in zip(result.events, wantEvents) {
            let wantOutcome = try #require(want["outcome"]).string()
            let wantSource = try #require(want["source"]).string()
            let wantQuantity = try VectorRead.decimal(want["quantity"])
            let wantUnit = try #require(want["unit"]).string()
            let wantDays = try #require(want["daysLeftAtEvent"]).int()
            #expect(event.outcome.rawValue == wantOutcome, "\(vector.label) event outcome")
            #expect(event.source.rawValue == wantSource, "\(vector.label) event source")
            #expect(event.quantity == wantQuantity, "\(vector.label) event quantity")
            #expect(event.unit.rawValue == wantUnit, "\(vector.label) event unit")
            #expect(event.daysLeftAtEvent == wantDays, "\(vector.label) event daysLeftAtEvent")
            if let ingredient = want["ingredientId"], !ingredient.isNull {
                let wantIngredient = try ingredient.string()
                #expect(event.ingredientId == wantIngredient, "\(vector.label) event ingredientId")
            } else {
                #expect(event.ingredientId == nil, "\(vector.label) event ingredientId")
            }
        }
    }

    @Test("B-16 each event has the name and zone of the row that was removed")
    func eventNameAndZone() throws {
        let content = try ContentBundle.decode(try Fixtures.data("c1"))
        let today = try #require(CalendarDay(iso: "2026-04-18"))
        let expiry = try #require(CalendarDay(iso: "2026-05-18"))
        let row = Row(
            id: "row-1", ingredientId: "garlic", name: "My Garlic", quantity: 2, startingQuantity: 2,
            unit: .cloves, zone: .freezer, expiry: expiry, addedAt: 1, isEstimate: false
        )
        let recipe = Recipe(
            id: "vector", title: "Vector", heroArtId: "", totalMinutes: 1, baseServings: 1,
            lines: [RecipeLine(ingredientId: "garlic", amount: 2, unit: .cloves, isOptional: false)],
            steps: [RecipeStep(title: "Step", instruction: "Step", pictureId: "step.vector", ingredientIds: [], timerSeconds: nil)]
        )
        let proposals = Cooking.propose(recipe: recipe, servings: 1, swaps: [:], rows: [row], content: content, today: today)
        let result = Cooking.apply(proposals, presenceOn: [], to: [row], today: today)
        #expect(result.rows.isEmpty)
        #expect(result.events.count == 1)
        #expect(result.events.first?.name == "My Garlic")
        #expect(result.events.first?.zone == .freezer)
        #expect(result.events.first?.ingredientId == "garlic")
    }

    @Test("B-16 a presence proposal has amount and stock 0 and the first row; an amount proposal has no rowId")
    func presenceShape() throws {
        let content = try ContentBundle.decode(try Fixtures.data("c1"))
        let today = try #require(CalendarDay(iso: "2026-04-18"))
        let later = try #require(CalendarDay(iso: "2026-05-18"))
        let sooner = try #require(CalendarDay(iso: "2026-04-25"))
        let garlicLater = Row(
            id: "garlic-late", ingredientId: "garlic", name: "Garlic", quantity: 1, startingQuantity: 1,
            unit: .pcs, zone: .pantry, expiry: later, addedAt: 1, isEstimate: false
        )
        let garlicSooner = Row(
            id: "garlic-soon", ingredientId: "garlic", name: "Garlic", quantity: 3, startingQuantity: 3,
            unit: .pcs, zone: .pantry, expiry: sooner, addedAt: 2, isEstimate: false
        )
        let tomato = Row(
            id: "tomato-1", ingredientId: "tomato", name: "Tomatoes", quantity: 500, startingQuantity: 500,
            unit: .g, zone: .fridge, expiry: later, addedAt: 3, isEstimate: false
        )
        let recipe = Recipe(
            id: "vector", title: "Vector", heroArtId: "", totalMinutes: 1, baseServings: 1,
            lines: [
                RecipeLine(ingredientId: "garlic", amount: 2, unit: .cloves, isOptional: false),
                RecipeLine(ingredientId: "tomato", amount: 100, unit: .g, isOptional: false)
            ],
            steps: [RecipeStep(title: "Step", instruction: "Step", pictureId: "step.vector", ingredientIds: [], timerSeconds: nil)]
        )
        let proposals = Cooking.propose(
            recipe: recipe, servings: 1, swaps: [:], rows: [garlicLater, tomato, garlicSooner],
            content: content, today: today
        )
        #expect(proposals.count == 2)
        #expect(proposals.first?.kind == .presence)
        #expect(proposals.first?.amount == 0)
        #expect(proposals.first?.stock == 0)
        #expect(proposals.first?.rowId == "garlic-soon")
        #expect(proposals.last?.kind == .amount)
        #expect(proposals.last?.amount == 100)
        #expect(proposals.last?.rowId == nil)
    }
}
