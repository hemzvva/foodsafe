import Foundation
import Testing

@Suite("T-09 harness support")
struct JSONValueTests {
    private func decode(_ text: String) throws -> JSONValue {
        try JSONDecoder().decode(JSONValue.self, from: Data(text.utf8))
    }

    @Test("a JSON value keeps the type it was written with")
    func types() throws {
        #expect(try decode("true") == .bool(true))
        #expect(try decode("false") == .bool(false))
        #expect(try decode("1") == .int(1))
        #expect(try decode("1.5") == .double(1.5))
        #expect(try decode("\"1\"") == .string("1"))
        #expect(try decode("null") == .null)
        #expect(try decode("[1, 2]") == .array([.int(1), .int(2)]))
        #expect(try decode("{\"a\": 1}") == .object(["a": .int(1)]))
    }

    @Test("an accessor of another case throws instead of coercing")
    func strictAccessors() throws {
        #expect(throws: VectorError.self) { try decode("true").int() }
        #expect(throws: VectorError.self) { try decode("1").bool() }
        #expect(throws: VectorError.self) { try decode("1.5").int() }
        #expect(throws: VectorError.self) { try decode("1").double() }
        #expect(throws: VectorError.self) { try decode("1").string() }
        #expect(throws: VectorError.self) { try decode("1").array() }
        #expect(throws: VectorError.self) { try decode("1").object() }
        #expect(throws: VectorError.self) { try decode("null").string() }
    }

    @Test("an instant is read by integer arithmetic only")
    func epoch() throws {
        #expect(try Fixtures.epoch(from: "1970-01-01T00:00:00Z") == 0)
        #expect(try Fixtures.epoch(from: "2026-04-18T00:00:00Z") == 20561 * 86400)
        #expect(try Fixtures.epoch(from: "2026-04-18T09:31:07Z") == 20561 * 86400 + 9 * 3600 + 31 * 60 + 7)
        #expect(throws: VectorError.self) { try Fixtures.epoch(from: "2026-04-18 09:31:00Z") }
        #expect(throws: VectorError.self) { try Fixtures.epoch(from: "2026-02-29T00:00:00Z") }
    }
}
