import Foundation

/// An amount in a unit (B-10).
public struct Quantity: Sendable, Equatable {
    public let amount: Decimal
    public let unit: MeasureUnit

    public init(amount: Decimal, unit: MeasureUnit) {
        self.amount = amount
        self.unit = unit
    }
}

/// B-10: the amount of a substitute for a line.
public enum Substitution {
    /// B-10: `line.amount × servings × factor ÷ base`, multiplied first and
    /// divided last, as one expression. A substitute of the same kind keeps
    /// the line's unit; `nil` when the kinds differ and no factor exists.
    public static func amount(
        of line: RecipeLine,
        servings: Int,
        base: Int,
        substituteId: String,
        content: ContentBundle
    ) -> Quantity? {
        guard let substitute = content.ingredient(substituteId) else {
            return nil
        }
        let factorBase = Decimal(max(base, 1))
        if line.unit.kind == substitute.defaultUnit.kind {
            return Quantity(amount: line.amount * Decimal(servings) / factorBase, unit: line.unit)
        }
        guard let factor = content.factor(from: line.ingredientId, unit: line.unit, to: substituteId) else {
            return nil
        }
        return Quantity(
            amount: line.amount * Decimal(servings) * factor.amountPerFromUnit / factorBase,
            unit: factor.toUnit
        )
    }
}
