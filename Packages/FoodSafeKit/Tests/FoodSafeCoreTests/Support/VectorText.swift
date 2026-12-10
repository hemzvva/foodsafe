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

    /// The call of an alarm plan as the vectors write it.
    static func call(_ call: AlarmCall) -> JSONValue {
        switch call {
        case .requestAuthorization:
            return .object(["op": .string("requestAuthorization")])
        case .cancel(let id):
            return .object(["op": .string("cancel"), "id": .string(id)])
        case .forget(let stepPosition):
            return .object(["op": .string("forget"), "stepPosition": .int(stepPosition)])
        case .schedule(let stepPosition, let fireDate, let title):
            return .object([
                "op": .string("schedule"),
                "stepPosition": .int(stepPosition),
                "fireDate": .double(fireDate),
                "title": .string(title),
            ])
        }
    }
}
