import Foundation

/// One ingredient line of a recipe, for its base servings (CORE-API §3).
public struct RecipeLine: Sendable, Equatable {
    public let ingredientId: String
    public let amount: Decimal
    public let unit: MeasureUnit
    public let isOptional: Bool

    public init(ingredientId: String, amount: Decimal, unit: MeasureUnit, isOptional: Bool) {
        self.ingredientId = ingredientId
        self.amount = amount
        self.unit = unit
        self.isOptional = isOptional
    }
}
