import Foundation

/// B-07: which rows of an ingredient may count, and whether a line is available.
public enum Availability {
    /// B-07: the rows of the ingredient that expire today or later, in the order they were given.
    public static func rows(of ingredientId: String, in rows: [Row], today: CalendarDay) -> [Row] {
        rows.filter { row in
            row.ingredientId == ingredientId && Expiry.daysLeft(expiry: row.expiry, today: today) >= 0
        }
    }

    /// B-07: is the line available? A row of another kind makes it present; otherwise the total, converted to the
    /// line's unit, is compared with the amount as B-05 writes it.
    public static func isAvailable(
        ingredientId: String,
        amount: Decimal,
        unit: MeasureUnit,
        rows: [Row],
        today: CalendarDay
    ) -> Bool {
        let matching = Availability.rows(of: ingredientId, in: rows, today: today)
        guard !matching.isEmpty else { return false }
        if matching.contains(where: { $0.unit.kind != unit.kind }) { return true }
        var total = Decimal(0)
        for row in matching {
            guard let converted = Amounts.convert(row.quantity, from: row.unit, to: unit) else { return true }
            total += converted
        }
        return total >= Amounts.displayed(amount, unit: unit)
    }

    /// B-27 and B-16: what the person owns of an ingredient, in groups of one unit kind, in the order the rows come in.
    static func ownedGroups(_ rows: [Row], ingredientId: String) -> [(unit: MeasureUnit, total: Decimal)] {
        let matching = rows.filter { $0.ingredientId == ingredientId }
        let ordered = matching.sorted { left, right in
            if left.expiry != right.expiry { return left.expiry < right.expiry }
            if left.addedAt != right.addedAt { return left.addedAt < right.addedAt }
            return SortKey(lowercasing: left.id) < SortKey(lowercasing: right.id)
        }
        var groups = [(unit: MeasureUnit, total: Decimal)]()
        for row in ordered {
            if let index = groups.firstIndex(where: { Amounts.isComparable($0.unit, row.unit) }) {
                let converted = Amounts.convert(row.quantity, from: row.unit, to: groups[index].unit) ?? Decimal(0)
                groups[index].total += converted
            } else {
                groups.append((unit: row.unit, total: row.quantity))
            }
        }
        return groups
    }
}
