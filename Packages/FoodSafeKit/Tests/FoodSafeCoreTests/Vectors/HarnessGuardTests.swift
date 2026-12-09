import Testing
@testable import FoodSafeCore

@Suite("T-09 harness guard")
struct HarnessGuardTests {
    /// The rules whose parameterized test this card added.
    private static let handled: Set<String> = [
        "B-01", "B-02", "B-03", "B-05", "B-06", "B-07", "B-08", "B-09", "B-10", "B-11", "B-12",
        "B-16", "B-17", "B-18", "B-20", "B-21", "B-22", "B-23", "B-24", "B-25", "B-26", "B-27"
    ]

    /// The rules that later cards add; a rule outside both sets is a vector that
    /// no test reads, and this guard fails. Empty since T-10c: every rule of the file is handled.
    private static let deferred: Set<String> = []

    @Test("the vectors file has schema 1")
    func schema() throws {
        let schema = try Fixtures.schema()
        #expect(schema == 1)
    }

    @Test("every rule of the file is handled now or listed for a later card")
    func coverage() throws {
        let file = try Fixtures.ruleIds()
        let unhandled = file.subtracting(Self.handled).subtracting(Self.deferred)
        #expect(unhandled.isEmpty, "a vector that no test reads: \(unhandled.sorted())")
        let absent = Self.handled.subtracting(file)
        #expect(absent.isEmpty, "a handled rule with no vectors: \(absent.sorted())")
    }

    @Test("every handled rule has at least one vector")
    func handledRulesHaveVectors() throws {
        for rule in Self.handled {
            let hasVectors = try !Fixtures.vectors(of: rule).isEmpty
            #expect(hasVectors, "\(rule)")
        }
    }
}
