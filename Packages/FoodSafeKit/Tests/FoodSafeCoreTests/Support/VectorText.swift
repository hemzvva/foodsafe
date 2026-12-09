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

    /// The whole B-08 comparison as one value (TESTING §3.3).
    static func matchText(_ match: Match, content: ContentBundle) -> JSONValue {
        .object([
            "lines": .array(match.statuses.map { .string($0.vectorText) }),
            "tier": json(match.tier),
            "rescueCount": .int(match.rescued.count),
            "statusLine": .string(Matching.statusLine(match, content: content))
        ])
    }
}

extension LineStatus {
    /// The text the vectors write for one status (CORE-API §5).
    var vectorText: String {
        switch self {
        case .have:
            return "have"
        case .swap(let substituteId):
            return "swap:\(substituteId)"
        case .missing:
            return "missing"
        case .missingOptional:
            return "missingOptional"
        }
    }
}
