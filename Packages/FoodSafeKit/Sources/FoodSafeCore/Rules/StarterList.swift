/// B-19 and B-20: a starter row for a catalog ingredient.
public enum StarterList {
    /// B-19, B-20: the row that a starter ingredient becomes, with the expiry of its shelf life.
    public static func row(
        for ingredient: Ingredient,
        today: CalendarDay,
        id: String,
        addedAt: Int
    ) -> Row {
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
