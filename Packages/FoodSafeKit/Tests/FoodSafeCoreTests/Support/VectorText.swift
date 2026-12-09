@testable import FoodSafeCore

/// Typed values as the vectors write them (CORE-API §5).
enum VectorText {
    static func optional(_ text: String?) -> JSONValue {
        guard let text else {
            return .null
        }
        return .string(text)
    }

    static func json(_ badge: Badge?) -> JSONValue {
        guard let badge else {
            return .null
        }
        return .string(badge.rawValue)
    }

    static func json(_ state: StockState?) -> JSONValue {
        guard let state else {
            return .null
        }
        return .string(state.rawValue)
    }

    static func json(_ tier: MatchTier?) -> JSONValue {
        guard let tier else {
            return .null
        }
        return .string(tier.rawValue)
    }
}
