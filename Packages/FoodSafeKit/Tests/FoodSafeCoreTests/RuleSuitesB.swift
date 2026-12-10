import Foundation
import Testing
@testable import FoodSafeCore

// MARK: - B-27

struct PickerSuite: RuleSuite {
    let rules: Set<String> = ["B-27"]

    func handles(_ vector: Vector) -> Bool {
        ["search", "category", "custom", "about", "owned"].contains(vectorKind(vector))
    }

    func check(_ vector: Vector) throws {
        let content = try vector.content()
        switch vectorKind(vector) {
        case "search":
            let query = try vector.input.required("query").string()
            #expect(AddPicker.search(query, in: content) == (try vector.expected.stringList()), "\(vector.label)")
        case "category":
            let category = try vector.input.required("category").string()
            guard let value = IngredientCategory(rawValue: category) else {
                Issue.record("\(vector.label): unknown category \(category)")
                return
            }
            #expect(AddPicker.category(value, in: content) == (try vector.expected.stringList()), "\(vector.label)")
        case "custom":
            let query = try vector.input.required("query").string()
            let expected: String? = vector.expected.isNull ? nil : (try vector.expected.string())
            #expect(AddPicker.customName(for: query, in: content) == expected, "\(vector.label)")
        case "about":
            let days = try vector.input.required("shelfDays").int()
            #expect(AddPicker.aboutText(shelfDays: days) == (try vector.expected.string()), "\(vector.label)")
        case "owned":
            let ingredientId = try vector.input.required("ingredientId").string()
            let expected: String? = vector.expected.isNull ? nil : (try vector.expected.string())
            #expect(AddPicker.youHave(rows: try vector.rows(), ingredientId: ingredientId) == expected, "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(vectorKind(vector))")
        }
    }
}

// MARK: - B-17

struct ReminderSuite: RuleSuite {
    let rules: Set<String> = ["B-17"]

    func handles(_ vector: Vector) -> Bool {
        ["kitchen", "rows", "defaults"].contains(vectorKind(vector))
    }

    func check(_ vector: Vector) throws {
        if vectorKind(vector) == "defaults" {
            let expected = try vector.expected.required("reminderMinuteOfDay").int()
            #expect(Policy.defaultReminderMinute == expected, "\(vector.label)")
            return
        }
        let nowMinute = try vector.input.required("nowMinuteOfDay").int()
        let reminder = try vector.input.required("reminderMinuteOfDay").int()
        let requests = DailyReminder.requests(
            rows: try vector.rows(), today: try vector.today, nowMinute: nowMinute, reminderMinute: reminder
        )
        let written = requests.map { request in
            JSONValue.object([
                "identifier": .string(request.identifier),
                "title": .string(request.title),
                "body": .string(request.body),
            ])
        }
        #expect(.array(written) == vector.expected, "\(vector.label)")
    }
}

// MARK: - B-18

struct OutcomesSuite: RuleSuite {
    let rules: Set<String> = ["B-18"]

    func handles(_ vector: Vector) -> Bool { true }

    func check(_ vector: Vector) throws {
        let nowText = try vector.input.required("now").string()
        guard let today = CalendarDay(iso: String(nowText.prefix(10))) else {
            Issue.record("\(vector.label): no day in \(nowText)")
            return
        }
        var events = [Outcomes.TallyEvent]()
        for entry in try vector.input.required("events").array() {
            let outcomeText = try entry.required("outcome").string()
            guard let outcome = Outcome(rawValue: outcomeText) else {
                Issue.record("\(vector.label): unknown outcome \(outcomeText)")
                return
            }
            let at = try entry.required("at").string()
            guard let day = CalendarDay(iso: String(at.prefix(10))) else {
                Issue.record("\(vector.label): no day in \(at)")
                return
            }
            events.append(
                Outcomes.TallyEvent(outcome: outcome, daysLeftAtEvent: try entry.required("daysLeftAtEvent").int(), day: day)
            )
        }
        let tally = Outcomes.tally(events, today: today)
        let expected = try vector.expected.object()
        #expect(tally.usedInTime == (try expected["usedInTime"]?.int()), "\(vector.label) used")
        #expect(tally.thrownAway == (try expected["thrownAway"]?.int()), "\(vector.label) thrown away")
    }
}

// MARK: - B-24

struct StepperSuite: RuleSuite {
    let rules: Set<String> = ["B-24"]

    func handles(_ vector: Vector) -> Bool { true }

    func check(_ vector: Vector) throws {
        let value = try decimal(vector.input.required("value").string())
        let measure = try unit(vector.input.required("unit").string())
        let expected = try vector.expected.object()
        let up = try decimal(try expected["up"]?.string() ?? "")
        #expect(StepperRules.up(value, unit: measure) == up, "\(vector.label) up")
        let downValue = try expected["down"]
        let down: Decimal? = downValue == nil || downValue?.isNull == true ? nil : (try downValue.map { try decimal(try $0.string()) })
        #expect(StepperRules.down(value, unit: measure) == down, "\(vector.label) down")
    }
}

// MARK: - B-20

struct StarterSuite: RuleSuite {
    let rules: Set<String> = ["B-20"]

    func handles(_ vector: Vector) -> Bool { true }

    func check(_ vector: Vector) throws {
        let content = try vector.content()
        let ingredientId = try vector.input.required("ingredientId").string()
        guard let ingredient = content.ingredient(ingredientId) else {
            Issue.record("\(vector.label): no ingredient \(ingredientId)")
            return
        }
        let row = StarterList.row(for: ingredient, today: try vector.today, id: "x", addedAt: 0)
        let expected = try vector.expected.object()
        #expect(DecimalSupport.shortText(row.quantity) == (try expected["quantity"]?.string()), "\(vector.label) quantity")
        #expect(DecimalSupport.shortText(row.startingQuantity) == (try expected["startingQuantity"]?.string()), "\(vector.label) starting")
        #expect(row.unit.rawValue == (try expected["unit"]?.string()), "\(vector.label) unit")
        #expect(row.zone.rawValue == (try expected["zone"]?.string()), "\(vector.label) zone")
        #expect(row.expiry.iso == (try expected["expiryDate"]?.string()), "\(vector.label) expiry")
        #expect(row.isEstimate == (try expected["expiryIsEstimate"]?.bool()), "\(vector.label) estimate")
    }
}
