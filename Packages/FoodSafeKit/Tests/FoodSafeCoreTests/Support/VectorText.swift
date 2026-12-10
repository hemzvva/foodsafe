@testable import FoodSafeCore

/// The texts of typed values as the vectors write them (`CORE-API.md` §5).
enum VectorText {
    static func badge(_ badge: Badge?) -> JSONValue {
        guard let badge else { return .null }
        return .string(badge.rawValue)
    }

    static func stockState(_ state: StockState?) -> JSONValue {
        guard let state else { return .null }
        return .string(state.rawValue)
    }

    static func tier(_ tier: MatchTier?) -> JSONValue {
        guard let tier else { return .null }
        return .string(tier.rawValue)
    }

    static func status(_ status: LineStatus) -> String {
        switch status {
        case .have: "have"
        case .swap(let substituteId): "swap:\(substituteId)"
        case .missing: "missing"
        case .missingOptional: "missingOptional"
        }
    }

    static func matchText(_ match: Match) -> JSONValue {
        var object = [String: JSONValue]()
        object["tier"] = tier(match.tier)
        object["lines"] = .array(match.statuses.map { .string(status($0)) })
        object["rescueCount"] = .int(match.rescued.count)
        return .object(object)
    }
}
