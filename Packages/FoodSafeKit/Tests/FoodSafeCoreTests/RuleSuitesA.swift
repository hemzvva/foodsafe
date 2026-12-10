import Foundation
import Testing
@testable import FoodSafeCore

// MARK: - B-01, B-02, B-03

struct ExpirySuite: RuleSuite {
    let rules: Set<String> = ["B-01", "B-02", "B-03"]

    func handles(_ vector: Vector) -> Bool {
        ["", "expLine", "expiresIn"].contains(vectorKind(vector))
    }

    func check(_ vector: Vector) throws {
        let kind = vectorKind(vector)
        if vector.rule == "B-01" {
            let expiry = try vector.day("expiry")
            #expect(Expiry.daysLeft(expiry: expiry, today: try vector.today) == (try vector.expected.int()), "\(vector.label)")
            return
        }
        if vector.rule == "B-02", kind.isEmpty {
            let daysLeft = try vector.input.required("daysLeft").int()
            let expected = try vector.expected.object()
            #expect(Expiry.isInAlert(daysLeft: daysLeft) == (try expected["alert"]?.bool()), "\(vector.label)")
            #expect(Expiry.isInExpiringCard(daysLeft: daysLeft) == (try expected["expiringSoonCard"]?.bool()), "\(vector.label)")
            let badgeValue = try expected["badge"]
            let badge: String? = badgeValue == nil || badgeValue?.isNull == true ? nil : (try badgeValue?.string())
            #expect(Expiry.badge(daysLeft: daysLeft)?.rawValue == badge, "\(vector.label)")
            return
        }
        let daysLeft = try vector.input.required("daysLeft").int()
        let estimate = try vector.input.required("estimate").bool()
        switch kind {
        case "expLine":
            #expect(Expiry.expiryText(daysLeft: daysLeft, isEstimate: estimate) == (try vector.expected.string()), "\(vector.label)")
        case "expiresIn":
            #expect(Expiry.expiresInText(daysLeft: daysLeft, isEstimate: estimate) == (try vector.expected.string()), "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }
}

// MARK: - B-05, B-06

struct AmountsSuite: RuleSuite {
    let rules: Set<String> = ["B-05", "B-06"]

    func handles(_ vector: Vector) -> Bool {
        ["text", "displayed", "comparable", "convert"].contains(vectorKind(vector))
    }

    func check(_ vector: Vector) throws {
        switch vectorKind(vector) {
        case "text", "displayed":
            let amount = try decimal(vector.input.required("amount").string())
            let unit = try unit(vector.input.required("unit").string())
            let base = try vector.input.required("baseServings").int()
            let servings = try vector.input.required("servings").int()
            let scaled = Amounts.scaled(amount, servings: servings, base: base)
            if vectorKind(vector) == "text" {
                let text = Amounts.amountText(scaled, unit: unit)
                #expect(text == (try vector.expected.string()), "\(vector.label)")
                #expect(text.hasPrefix(Amounts.numberText(scaled, unit: unit) + " "), "\(vector.label) number text")
            } else {
                let shown = Amounts.displayed(scaled, unit: unit)
                #expect(shown == (try decimal(vector.expected.string())), "\(vector.label)")
            }
        case "comparable":
            let first = try unit(vector.input.required("a").string())
            let second = try unit(vector.input.required("b").string())
            #expect(Amounts.isComparable(first, second) == (try vector.expected.bool()), "\(vector.label)")
        case "convert":
            let quantity = try decimal(vector.input.required("quantity").string())
            let from = try unit(vector.input.required("from").string())
            let to = try unit(vector.input.required("to").string())
            let converted = Amounts.convert(quantity, from: from, to: to)
            #expect(converted == (try decimal(vector.expected.string())), "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(vectorKind(vector))")
        }
    }
}

// MARK: - B-11, B-12

struct StockSuite: RuleSuite {
    let rules: Set<String> = ["B-11", "B-12"]

    func handles(_ vector: Vector) -> Bool {
        ["", "order", "orderRows", "search"].contains(vectorKind(vector))
    }

    func check(_ vector: Vector) throws {
        switch vectorKind(vector) {
        case "":
            let quantity = try decimal(vector.input.required("quantity").string())
            let starting = try decimal(vector.input.required("startingQuantity").string())
            #expect(StockRules.state(quantity: quantity, startingQuantity: starting)?.rawValue == (try vector.expected.string()), "\(vector.label)")
        case "order":
            let rows = try vector.rows()
            #expect(StockRules.sorted(rows, today: try vector.today).map(\.id) == (try vector.expected.stringList()), "\(vector.label)")
        case "orderRows":
            let rows = try vector.rows()
            #expect(StockRules.sorted(rows, today: try vector.today).map(\.id) == (try vector.expected.stringList()), "\(vector.label)")
        case "search":
            let zoneText = try vector.input.optionalString("zone")
            let zone = zoneText.flatMap { StorageZone(rawValue: $0) }
            let text = try vector.input.optionalString("text") ?? ""
            let rows = try StockRules.search(try vector.rows(), text: text, zone: zone)
            #expect(rows.map(\.id) == (try vector.expected.stringList()), "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(vectorKind(vector))")
        }
    }
}

// MARK: - B-07

struct AvailabilitySuite: RuleSuite {
    let rules: Set<String> = ["B-07"]

    func handles(_ vector: Vector) -> Bool {
        ["kitchen", "rows"].contains(vectorKind(vector))
    }

    func check(_ vector: Vector) throws {
        let today = try vector.today
        switch vectorKind(vector) {
        case "kitchen":
            let ingredientId = try vector.input.required("ingredientId").string()
            let amount = try decimal(vector.input.required("amount").string())
            let unit = try unit(vector.input.required("unit").string())
            let available = Availability.isAvailable(
                ingredientId: ingredientId, amount: amount, unit: unit, rows: try vector.rows(), today: today
            )
            #expect(available == (try vector.expected.bool()), "\(vector.label)")
        case "rows":
            let line = try vector.input.required("line")
            let ingredientId = try line.required("ingredientId").string()
            let amount = Amounts.scaled(
                try decimal(line.required("amount").string()),
                servings: try vector.input.required("servings").int(),
                base: try vector.input.required("baseServings").int()
            )
            let unit = try unit(line.required("unit").string())
            let available = Availability.isAvailable(
                ingredientId: ingredientId, amount: amount, unit: unit, rows: try vector.rows(), today: today
            )
            #expect(available == (try vector.expected.bool()), "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(vectorKind(vector))")
        }
    }
}

// MARK: - helpers

func decimal(_ text: String) throws -> Decimal {
    guard let value = DecimalSupport.parseDecimal(text) else { throw VectorError.missingKey("decimal \(text)") }
    return value
}

func unit(_ text: String) throws -> MeasureUnit {
    guard let value = MeasureUnit(rawValue: text) else { throw VectorError.missingKey("unit \(text)") }
    return value
}
