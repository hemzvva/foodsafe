import Foundation

/// A JSON value with strict accessors, so that a vector with a value of the wrong type fails instead of being coerced
/// (`CORE-API.md` §5, `TESTING.md` §3.1).
enum JSONValue: Decodable, Encodable, Equatable, Sendable {
    case null
    case bool(Bool)
    case int(Int)
    case double(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Int.self) {
            self = .int(value)
        } else if let value = try? container.decode(Double.self) {
            self = .double(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else if let value = try? container.decode([String: JSONValue].self) {
            self = .object(value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "not a JSON value")
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .int(let value): try container.encode(value)
        case .double(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let values): try container.encode(values)
        case .object(let values): try container.encode(values)
        }
    }

    var isNull: Bool {
        if case .null = self { return true }
        return false
    }

    func int() throws -> Int {
        switch self {
        case .int(let value): return value
        case .double(let value) where value == value.rounded() && abs(value) < 9e15: return Int(value)
        default: throw VectorError.wrongType("int", self)
        }
    }

    func double() throws -> Double {
        switch self {
        case .int(let value): return Double(value)
        case .double(let value): return value
        default: throw VectorError.wrongType("double", self)
        }
    }

    func string() throws -> String {
        guard case .string(let value) = self else { throw VectorError.wrongType("string", self) }
        return value
    }

    func bool() throws -> Bool {
        guard case .bool(let value) = self else { throw VectorError.wrongType("bool", self) }
        return value
    }

    func array() throws -> [JSONValue] {
        guard case .array(let value) = self else { throw VectorError.wrongType("array", self) }
        return value
    }

    func object() throws -> [String: JSONValue] {
        guard case .object(let value) = self else { throw VectorError.wrongType("object", self) }
        return value
    }

    func stringList() throws -> [String] {
        try array().map { try $0.string() }
    }

    subscript(_ key: String) -> JSONValue? {
        guard case .object(let value) = self else { return nil }
        return value[key]
    }

    /// An optional text, matching a JSON `null` and a missing key the same way.
    func optionalString(_ key: String) throws -> String? {
        guard let value = self[key] else { return nil }
        if value.isNull { return nil }
        return try value.string()
    }

    /// The text of a value as the vectors write it, for a message.
    var debugText: String {
        switch self {
        case .null: "null"
        case .bool(let value): String(value)
        case .int(let value): String(value)
        case .double(let value): String(value)
        case .string(let value): "\"\(value)\""
        case .array(let values): "[" + values.map(\.debugText).joined(separator: ", ") + "]"
        case .object(let values): "{" + values.keys.sorted().map { "\($0): \(values[$0]?.debugText ?? "")" }.joined(separator: ", ") + "}"
        }
    }

    /// The value of a key that is required, for a vector that must fail when it is missing.
    func required(_ key: String) throws -> JSONValue {
        guard let value = self[key] else { throw VectorError.missingKey(key) }
        return value
    }

    /// A number, whether the file writes it as an integer or as a fraction.
    func number() -> Double? {
        switch self {
        case .int(let value): return Double(value)
        case .double(let value): return value
        default: return nil
        }
    }

    /// A strict integer: a boolean or a fraction is not one.
    func strictInt() -> Int? {
        if case .int(let value) = self { return value }
        return nil
    }
}

/// A failure of a vector: reported as a test issue, never as a trap.
enum VectorError: Error, CustomStringConvertible {
    case wrongType(String, JSONValue)
    case missingKey(String)

    var description: String {
        switch self {
        case .wrongType(let want, let value): "expected a \(want), found \(value.debugText)"
        case .missingKey(let key): "the vector has no key \(key)"
        }
    }
}
