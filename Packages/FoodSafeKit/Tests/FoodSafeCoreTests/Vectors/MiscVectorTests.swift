import Testing
@testable import FoodSafeCore

@Suite("T-09 vectors: reminder, outcomes, starter and stepper")
struct MiscVectorTests {
    @Test("B-17 daily reminder", arguments: try Fixtures.vectors(of: "B-17"))
    func b17(_ vector: Vector) throws {
        let kind = try #require(vector.input["kind"]).string()
        switch kind {
        case "defaults":
            let actual = JSONValue.object(["reminderMinuteOfDay": .int(Policy.defaultReminderMinute)])
            #expect(actual == vector.expected, "\(vector.label)")
        case "kitchen", "rows":
            let content = try vector.content()
            let rows = kind == "kitchen"
                ? try vector.kitchenRows(content)
                : try vector.rows("rows", content: content)
            let requests = DailyReminder.requests(
                rows: rows,
                today: try vector.day("today"),
                nowMinute: try #require(vector.input["nowMinuteOfDay"]).int(),
                reminderMinute: try #require(vector.input["reminderMinuteOfDay"]).int()
            )
            let actual = requests.map { request in
                JSONValue.object([
                    "identifier": .string(request.identifier),
                    "title": .string(request.title),
                    "body": .string(request.body)
                ])
            }
            #expect(.array(actual) == vector.expected, "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }

    @Test("B-18 month tally", arguments: try Fixtures.vectors(of: "B-18"))
    func b18(_ vector: Vector) throws {
        let events = try #require(vector.input["events"]).array().map { event -> TallyEvent in
            TallyEvent(
                outcome: try VectorRead.outcome(event["outcome"]),
                daysLeftAtEvent: try #require(event["daysLeftAtEvent"]).int(),
                day: try VectorRead.day(prefixOf: try #require(event["at"]).string())
            )
        }
        let today = try VectorRead.day(prefixOf: try #require(vector.input["now"]).string())
        let tally = Outcomes.tally(events, today: today)
        let actual = JSONValue.object([
            "usedInTime": .int(tally.usedInTime),
            "thrownAway": .int(tally.thrownAway)
        ])
        #expect(actual == vector.expected, "\(vector.label)")
    }

    @Test("B-20 starter row", arguments: try Fixtures.vectors(of: "B-20"))
    func b20(_ vector: Vector) throws {
        let content = try vector.content()
        let ingredientId = try #require(vector.input["ingredientId"]).string()
        let ingredient = try #require(content.ingredient(ingredientId), "\(vector.label): \(ingredientId)")
        let row = StarterList.row(
            for: ingredient,
            today: try vector.day("today"),
            id: "vector",
            addedAt: 0
        )
        let expected = try vector.expected.object()
        let quantity = try VectorRead.decimal(expected["quantity"])
        let starting = try VectorRead.decimal(expected["startingQuantity"])
        let unit = try #require(expected["unit"]).string()
        let zone = try #require(expected["zone"]).string()
        let expiry = try #require(expected["expiryDate"]).string()
        let estimate = try #require(expected["expiryIsEstimate"]).bool()
        #expect(row.quantity == quantity, "\(vector.label)")
        #expect(row.startingQuantity == starting, "\(vector.label)")
        #expect(row.unit.rawValue == unit, "\(vector.label)")
        #expect(row.zone.rawValue == zone, "\(vector.label)")
        #expect(row.expiry.iso == expiry, "\(vector.label)")
        #expect(row.isEstimate == estimate, "\(vector.label)")
    }

    @Test("B-24 stepper", arguments: try Fixtures.vectors(of: "B-24"))
    func b24(_ vector: Vector) throws {
        let value = try VectorRead.decimal(vector.input["value"])
        let unit = try VectorRead.unit(vector.input["unit"])
        let expected = try vector.expected.object()
        let wantUp = try VectorRead.decimal(expected["up"])
        #expect(
            StepperRules.up(value, unit: unit) == wantUp,
            "\(vector.label)"
        )
        let down = StepperRules.down(value, unit: unit)
        if let written = expected["down"], !written.isNull {
            let wantDown = try VectorRead.decimal(written)
            #expect(down == wantDown, "\(vector.label)")
        } else {
            #expect(down == nil, "\(vector.label)")
        }
    }
}
