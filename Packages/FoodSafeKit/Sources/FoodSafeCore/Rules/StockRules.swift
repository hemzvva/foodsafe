import Foundation

/// B-11, B-12: the stock state of a row, the inventory order and the inventory search.
public enum StockRules {
    /// B-11: `Almost Empty` at a fifth or less of the starting quantity, `Low Stock` at a half or less.
    public static func state(quantity: Decimal, startingQuantity: Decimal) -> StockState? {
        if quantity * 5 <= startingQuantity { return .almostEmpty }
        if quantity * 2 <= startingQuantity { return .lowStock }
        return nil
    }

    /// B-12: days left (fewest first), then the name in lower case, then added-at, then the id.
    public static func sorted(_ rows: [Row], today: CalendarDay) -> [Row] {
        rows.sorted { left, right in
            let leftDays = Expiry.daysLeft(expiry: left.expiry, today: today)
            let rightDays = Expiry.daysLeft(expiry: right.expiry, today: today)
            if leftDays != rightDays { return leftDays < rightDays }
            let leftName = SortKey(lowercasing: left.name)
            let rightName = SortKey(lowercasing: right.name)
            if leftName != rightName { return leftName < rightName }
            if left.addedAt != right.addedAt { return left.addedAt < right.addedAt }
            return SortKey(verbatim: left.id) < SortKey(verbatim: right.id)
        }
    }

    /// B-12: the rows whose name contains the typed text, trimmed of the four query scalars and lower-cased;
    /// an empty text matches every row. The optional zone keeps one zone. The order it was given is kept.
    public static func search(_ rows: [Row], text: String, zone: StorageZone?) -> [Row] {
        let query = TextSupport.trimmed(text, scalars: Policy.queryTrim).lowercased()
        return rows.filter { row in
            if let zone, row.zone != zone { return false }
            if query.isEmpty { return true }
            return row.name.lowercased().contains(query)
        }
    }
}
