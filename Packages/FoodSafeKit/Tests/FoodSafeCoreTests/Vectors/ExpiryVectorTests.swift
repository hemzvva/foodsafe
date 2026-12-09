import Testing
@testable import FoodSafeCore

@Suite("T-09 vectors: expiry and badges")
struct ExpiryVectorTests {
    @Test("B-01 days left", arguments: try Fixtures.vectors(of: "B-01"))
    func b01(_ vector: Vector) throws {
        let expiry = try vector.day("expiry")
        let today = try vector.day("today")
        let want = try vector.expected.int()
        #expect(
            Expiry.daysLeft(expiry: expiry, today: today) == want,
            "\(vector.label)"
        )
    }

    @Test("B-02 policy sets and badges", arguments: try Fixtures.vectors(of: "B-02"))
    func b02(_ vector: Vector) throws {
        let days = try #require(vector.input["daysLeft"]).int()
        let actual = JSONValue.object([
            "alert": .bool(Expiry.isInAlert(daysLeft: days)),
            "badge": VectorText.json(Expiry.badge(daysLeft: days)),
            "expiringSoonCard": .bool(Expiry.isInExpiringCard(daysLeft: days))
        ])
        #expect(actual == vector.expected, "\(vector.label)")
    }

    @Test("B-03 expiry texts", arguments: try Fixtures.vectors(of: "B-03"))
    func b03(_ vector: Vector) throws {
        let days = try #require(vector.input["daysLeft"]).int()
        let estimate = try #require(vector.input["estimate"]).bool()
        let kind = try #require(vector.input["kind"]).string()
        let actual: String
        switch kind {
        case "expLine":
            actual = Expiry.expiryText(daysLeft: days, isEstimate: estimate)
        case "expiresIn":
            actual = Expiry.expiresInText(daysLeft: days, isEstimate: estimate)
        default:
            Issue.record("\(vector.label): unknown kind \(kind)")
            return
        }
        let want = try vector.expected.string()
        #expect(actual == want, "\(vector.label)")
    }
}
