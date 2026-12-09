import Foundation

/// A JSON value with strict accessors (TESTING §3.1). It decodes in the order
/// bool, int, double, string, array, object, so that `true` or `1.5` is never
/// read as an `Int`. An accessor of another case throws; a vector with the
/// wrong type is a failure, never a coercion.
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
            throw DecodingError.typeMismatch(
                JSONValue.self,
                DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "not JSON")
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null:
            try container.encodeNil()
        case .bool(let value):
            try container.encode(value)
        case .int(let value):
            try container.encode(value)
        case .double(let value):
            try container.encode(value)
        case .string(let value):
            try container.encode(value)
        case .array(let value):
            try container.encode(value)
        case .object(let value):
            try container.encode(value)
        }
    }

    var isNull: Bool {
        if case .null = self {
            return true
        }
        return false
    }

    func bool() throws -> Bool {
        guard case .bool(let value) = self else {
            throw VectorError("not a boolean: \(self)")
        }
        return value
    }

    func int() throws -> Int {
        guard case .int(let value) = self else {
            throw VectorError("not an integer: \(self)")
        }
        return value
    }

    func double() throws -> Double {
        guard case .double(let value) = self else {
            throw VectorError("not a double: \(self)")
        }
        return value
    }

    func string() throws -> String {
        guard case .string(let value) = self else {
            throw VectorError("not a text: \(self)")
        }
        return value
    }

    func array() throws -> [JSONValue] {
        guard case .array(let value) = self else {
            throw VectorError("not a list: \(self)")
        }
        return value
    }

    func object() throws -> [String: JSONValue] {
        guard case .object(let value) = self else {
            throw VectorError("not an object: \(self)")
        }
        return value
    }

    subscript(_ key: String) -> JSONValue? {
        guard case .object(let value) = self else {
            return nil
        }
        return value[key]
    }
}

/// A problem in a vector or a fixture; it fails the test that hit it.
struct VectorError: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}
