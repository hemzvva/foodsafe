import Testing
@testable import FoodSafeCore

@Suite("T-09 vectors: amounts and units")
struct AmountVectorTests {
    @Test("B-05 writing a scaled amount", arguments: try Fixtures.vectors(of: "B-05"))
    func b05(_ vector: Vector) throws {
        let amount = try VectorRead.decimal(vector.input["amount"])
        let unit = try VectorRead.unit(vector.input["unit"])
        let servings = try #require(vector.input["servings"]).int()
        let base = try #require(vector.input["baseServings"]).int()
        let scaled = Amounts.scaled(amount, servings: servings, base: base)
        let kind = try #require(vector.input["kind"]).string()
        switch kind {
        case "text":
            let want = try vector.expected.string()
            #expect(
                Amounts.amountText(scaled, unit: unit) == want,
                "\(vector.label)"
            )
        case "displayed":
            let want = try VectorRead.decimal(vector.expected)
            #expect(
                Amounts.displayed(scaled, unit: unit) == want,
                "\(vector.label)"
            )
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }

    @Test("B-05 every amount text starts with its number text")
    func b05NumberText() throws {
        for vector in try Fixtures.vectors(of: "B-05") {
            guard try vector.input["kind"]?.string() == "text" else {
                continue
            }
            let amount = try VectorRead.decimal(vector.input["amount"])
            let unit = try VectorRead.unit(vector.input["unit"])
            let servings = try #require(vector.input["servings"]).int()
            let base = try #require(vector.input["baseServings"]).int()
            let scaled = Amounts.scaled(amount, servings: servings, base: base)
            let number = Amounts.numberText(scaled, unit: unit)
            #expect(
                Amounts.amountText(scaled, unit: unit) == "\(number) \(unit == .cloves && number == "1" ? "clove" : unit.rawValue)",
                "\(vector.label)"
            )
        }
    }

    @Test("B-06 comparable and convert", arguments: try Fixtures.vectors(of: "B-06"))
    func b06(_ vector: Vector) throws {
        let kind = try #require(vector.input["kind"]).string()
        switch kind {
        case "comparable":
            let first = try VectorRead.unit(vector.input["a"])
            let second = try VectorRead.unit(vector.input["b"])
            let want = try vector.expected.bool()
            #expect(Amounts.isComparable(first, second) == want, "\(vector.label)")
        case "convert":
            let quantity = try VectorRead.decimal(vector.input["quantity"])
            let from = try VectorRead.unit(vector.input["from"])
            let to = try VectorRead.unit(vector.input["to"])
            let expected = vector.expected.isNull ? nil : try VectorRead.decimal(vector.expected)
            #expect(Amounts.convert(quantity, from: from, to: to) == expected, "\(vector.label)")
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
        }
    }
}
