import Foundation

/// B-07: which rows count as stock of an ingredient, and whether they cover an amount.
public enum Availability {
    /// B-07: the rows of the ingredient that are not past their date, in the order given.
    public static func rows(of ingredientId: String, in rows: [Row], today: CalendarDay) -> [Row] {
        rows.filter { row in
            row.ingredientId == ingredientId
                && Expiry.daysLeft(expiry: row.expiry, today: today) >= 0
        }
    }

    /// B-07: whether the stock of the ingredient covers the amount for the servings.
    public static func isAvailable(
        ingredientId: String,
        amount: Decimal,
        unit: MeasureUnit,
        rows: [Row],
        today: CalendarDay
    ) -> Bool {
        let stockRows = Availability.rows(of: ingredientId, in: rows, today: today)
        if stockRows.isEmpty {
            return false
        }
        if stockRows.contains(where: { !Amounts.isComparable($0.unit, unit) }) {
            return true
        }
        var stock = Decimal(0)
        for row in stockRows {
            stock += Amounts.convert(row.quantity, from: row.unit, to: unit) ?? 0
        }
        return stock >= Amounts.displayed(amount, unit: unit)
    }
}
