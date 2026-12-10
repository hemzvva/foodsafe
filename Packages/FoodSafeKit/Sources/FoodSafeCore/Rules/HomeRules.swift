/// B-21: the numbers of the Home screen and the cook-next card.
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

/// B-21.
public enum HomeRules {
    /// B-21: the banner, its first three names, and the three cards, all from the rows and `today`.
    public static func counts(rows: [Row], today: CalendarDay) -> HomeCounts {
        let sorted = StockRules.sorted(rows, today: today)
        let alert = sorted.filter { Expiry.isInAlert(daysLeft: Expiry.daysLeft(expiry: $0.expiry, today: today)) }
        var expiring = 0
        var lowStock = 0
        var almostEmpty = 0
        for row in rows {
            if Expiry.isInExpiringCard(daysLeft: Expiry.daysLeft(expiry: row.expiry, today: today)) { expiring += 1 }
            switch StockRules.state(quantity: row.quantity, startingQuantity: row.startingQuantity) {
            case .lowStock: lowStock += 1
            case .almostEmpty: almostEmpty += 1
            case nil: break
            }
        }
        return HomeCounts(
            alertCount: alert.count,
            alertRows: alert.prefix(3).map(\.name),
            expiringSoon: expiring,
            lowStock: lowStock,
            almostEmpty: almostEmpty
        )
    }

    /// B-21: the first recipe of the order that can be cooked now, which is `readyNow` or `smartSwap`.
    public static func cookNext(_ ordered: [Match]) -> Match? {
        ordered.first { $0.tier == .readyNow || $0.tier == .smartSwap }
    }

    /// B-21: the second line of the cook-next card.
    public static func cookNextLine(_ match: Match, content: ContentBundle) -> String {
        guard !match.rescued.isEmpty else { return Matching.statusLine(match, content: content) }
        let names = match.rescued.map { content.ingredientName($0)?.lowercased() ?? "" }
        if names.count == 1 { return "Uses your \(names[0])" }
        if names.count == 2 { return "Uses your \(names[0]) and \(names[1])" }
        return "Uses your \(names[0]), \(names[1]) and \(names.count - 2) more"
    }
}
