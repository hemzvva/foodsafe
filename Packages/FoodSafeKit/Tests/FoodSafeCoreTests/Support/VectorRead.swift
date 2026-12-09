import Foundation
@testable import FoodSafeCore

/// Strict reads shared by the vector tests (TESTING §3.2).
enum VectorRead {
    static func decimal(_ value: JSONValue?) throws -> Decimal {
        guard let value else {
            throw VectorError("missing decimal")
        }
        let text = try value.string()
        guard let decimal = DecimalSupport.parseDecimal(text) else {
            throw VectorError("not a decimal: \(text)")
        }
        return decimal
    }

    static func unit(_ value: JSONValue?) throws -> MeasureUnit {
        guard let value else {
            throw VectorError("missing unit")
        }
        let text = try value.string()
        guard let unit = MeasureUnit(rawValue: text) else {
            throw VectorError("not a unit: \(text)")
        }
        return unit
    }

    static func zone(_ value: JSONValue?) throws -> StorageZone? {
        guard let value, !value.isNull else {
            return nil
        }
        let text = try value.string()
        guard let zone = StorageZone(rawValue: text) else {
            throw VectorError("not a zone: \(text)")
        }
        return zone
    }

    static func category(_ value: JSONValue?) throws -> IngredientCategory {
        guard let value else {
            throw VectorError("missing category")
        }
        let text = try value.string()
        guard let category = IngredientCategory(rawValue: text) else {
            throw VectorError("not a category: \(text)")
        }
        return category
    }

    static func outcome(_ value: JSONValue?) throws -> Outcome {
        guard let value else {
            throw VectorError("missing outcome")
        }
        let text = try value.string()
        guard let outcome = Outcome(rawValue: text) else {
            throw VectorError("not an outcome: \(text)")
        }
        return outcome
    }

    /// A JSON number as a `Double` (B-22); a boolean or a text fails, never coerces.
    static func number(_ value: JSONValue?) throws -> Double {
        guard let value else {
            throw VectorError("missing number")
        }
        switch value {
        case .int(let number):
            return Double(number)
        case .double(let number):
            return number
        default:
            throw VectorError("not a number: \(value)")
        }
    }

    static func ids(_ value: JSONValue) throws -> [String] {
        try value.array().map { try $0.string() }
    }

    /// The day of an instant with no zone: its first ten characters (TESTING §3.2).
    static func day(prefixOf text: String) throws -> CalendarDay {
        let prefix = String(text.prefix(10))
        guard let day = CalendarDay(iso: prefix) else {
            throw VectorError("not a day prefix: \(text)")
        }
        return day
    }
}
