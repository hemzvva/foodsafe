/// The numbers of the Home surface (B-21).
public struct HomeCounts: Sendable, Equatable {
    public let alertCount: Int
    public let alertRows: [String]
    public let expiringSoon: Int
    public let lowStock: Int
    public let almostEmpty: Int

    public init(alertCount: Int, alertRows: [String], expiringSoon: Int, lowStock: Int, almostEmpty: Int) {
        self.alertCount = alertCount
        self.alertRows = alertRows
        self.expiringSoon = expiringSoon
        self.lowStock = lowStock
        self.almostEmpty = almostEmpty
    }
}

/// B-21: the Home counts, the next recipe to cook and its line.
public enum HomeRules {
    /// B-21: the counts of Home; the alert names are the first three of the inventory order.
    public static func counts(rows: [Row], today: CalendarDay) -> HomeCounts {
        let sorted = StockRules.sorted(rows, today: today)
        let alert = sorted.filter { Expiry.isInAlert(daysLeft: Expiry.daysLeft(expiry: $0.expiry, today: today)) }
        return HomeCounts(
            alertCount: alert.count,
            alertRows: alert.prefix(3).map(\.name),
            expiringSoon: rows.filter { Expiry.isInExpiringCard(daysLeft: Expiry.daysLeft(expiry: $0.expiry, today: today)) }.count,
            lowStock: rows.filter { StockRules.state(quantity: $0.quantity, startingQuantity: $0.startingQuantity) == .lowStock }.count,
            almostEmpty: rows.filter { StockRules.state(quantity: $0.quantity, startingQuantity: $0.startingQuantity) == .almostEmpty }.count
        )
    }

    /// B-21: the first match of the order that can be cooked now (`Ready Now` or `Smart Swap`).
    public static func cookNext(_ matches: [Match]) -> Match? {
        matches.first(where: { $0.tier == .readyNow || $0.tier == .smartSwap })
    }

    /// B-21: the `Uses your …` line of the next recipe, or its status line when it rescues nothing.
    public static func cookNextLine(_ match: Match, content: ContentBundle) -> String {
        guard !match.rescued.isEmpty else {
            return Matching.statusLine(match, content: content)
        }
        let names = match.rescued.map { (content.ingredient($0)?.name ?? $0).lowercased() }
        switch names.count {
        case 1:
            return "Uses your \(names[0])"
        case 2:
            return "Uses your \(names[0]) and \(names[1])"
        default:
            return "Uses your \(names[0]), \(names[1]) and \(names.count - 2) more"
        }
    }
}
