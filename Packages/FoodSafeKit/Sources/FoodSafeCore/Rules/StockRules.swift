import Foundation

/// B-11 and B-12: the stock state of a row, its order and the inventory search.
public enum StockRules {
    /// B-11: the state of a row whose quantity has fallen, or `nil` when it has not.
    public static func state(quantity: Decimal, startingQuantity: Decimal) -> StockState? {
        if quantity * 5 <= startingQuantity {
            return .almostEmpty
        }
        if quantity * 2 <= startingQuantity {
            return .lowStock
        }
        return nil
    }

    /// B-12: the inventory order: days left, name ignoring capitals, instant added, id.
    public static func sorted(_ rows: [Row], today: CalendarDay) -> [Row] {
        rows.sorted { first, second in
            let firstDays = Expiry.daysLeft(expiry: first.expiry, today: today)
            let secondDays = Expiry.daysLeft(expiry: second.expiry, today: today)
            if firstDays != secondDays {
                return firstDays < secondDays
            }
            let firstName = SortKey(lowercasing: first.name)
            let secondName = SortKey(lowercasing: second.name)
            if firstName != secondName {
                return firstName < secondName
            }
            if first.addedAt != second.addedAt {
                return first.addedAt < second.addedAt
            }
            return SortKey(verbatim: first.id) < SortKey(verbatim: second.id)
        }
    }

    /// B-12: the rows whose name contains the typed text, optionally within one zone.
    public static func search(_ rows: [Row], text: String, zone: StorageZone?) -> [Row] {
        let query = TextSupport.trimmed(text, scalars: Policy.queryTrim).lowercased()
        return rows.filter { row in
            let matchesName = query.isEmpty || row.name.lowercased().contains(query)
            let matchesZone = zone == nil || row.zone == zone
            return matchesName && matchesZone
        }
    }
}
