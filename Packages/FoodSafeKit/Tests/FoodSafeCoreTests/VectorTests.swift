import Foundation
import Testing
@testable import FoodSafeCore

/// The rule families of T-09: every vector of B-01, B-02, B-03, B-05, B-06, B-07, B-11, B-12, B-17, B-18, B-20, B-24 and B-27.
struct VectorTests {
    private static let suites: [RuleSuite] = [
        ExpirySuite(), AmountsSuite(), StockSuite(), AvailabilitySuite(), PickerSuite(),
        ReminderSuite(), OutcomesSuite(), StepperSuite(), StarterSuite(),
        MatchingSuite(), SubstitutionSuite(), CookingSuite(), HomeSuite(), ShareSuite(),
        TimerSuite(), FieldSuite(),
    ]

    private static let allVectors: [Vector] = Fixtures.vectors.values.flatMap { $0 }

    static let rulesHandled: Set<String> = Set(suites.flatMap(\.rules))

    @Test("every vector of T-09 passes, and every rule test says which it is")
    func runAll() throws {
        #expect(!Self.allVectors.isEmpty, "the vector file loaded")
        for vector in Self.allVectors.sorted(by: { ($0.rule, $0.name) < ($1.rule, $1.name) }) {
            try check(vector)
        }
    }

    /// The harness guards of `TESTING.md` §3.1: no rule of the handled families is silently skipped, and no vector
    /// shape is unknown.
    @Test("each handled rule has at least one vector, and every vector of a handled rule was understood")
    func coverage() throws {
        let rules = Set(Self.allVectors.map(\.rule))
        for rule in Self.rulesHandled {
            #expect(rules.contains(rule), "\(rule) has no vector")
        }
        var understood = 0
        for vector in Self.allVectors where Self.rulesHandled.contains(vector.rule) {
            if let suite = Self.suites.first(where: { $0.rules.contains(vector.rule) }), suite.handles(vector) {
                understood += 1
            }
        }
        let ofHandled = Self.allVectors.filter { Self.rulesHandled.contains($0.rule) }.count
        #expect(understood == ofHandled, "every vector of a handled rule reached a test that knows its kind")
    }

    private func check(_ vector: Vector) throws {
        guard Self.rulesHandled.contains(vector.rule) else { return }
        guard let suite = Self.suites.first(where: { $0.rules.contains(vector.rule) }) else {
            Issue.record("no test handles \(vector.rule)")
            return
        }
        try suite.check(vector)
    }
}

/// One family of rules and the vectors it answers.
protocol RuleSuite: Sendable {
    var rules: Set<String> { get }
    func handles(_ vector: Vector) -> Bool
    func check(_ vector: Vector) throws
}

/// The `kind` of a vector's input, `""` when it has none.
func vectorKind(_ vector: Vector) -> String {
    (try? vector.input.optionalString("kind")) ?? ""
}
