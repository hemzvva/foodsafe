import Foundation

/// B-19, B-20: the row of a starter ingredient.
public enum StarterList {
    /// B-20: one row for an ingredient of the starter list, written as an estimate of the catalog's shelf life.
    public static func row(for ingredient: Ingredient, today: CalendarDay, id: String, addedAt: Int) -> Row {
        Row(
            id: id,
            ingredientId: ingredient.id,
            name: ingredient.name,
            quantity: ingredient.defaultQuantity,
            startingQuantity: ingredient.defaultQuantity,
            unit: ingredient.defaultUnit,
            zone: ingredient.defaultZone,
            expiry: today.adding(days: ingredient.typicalShelfDays),
            addedAt: addedAt,
            isEstimate: true
        )
    }
}
