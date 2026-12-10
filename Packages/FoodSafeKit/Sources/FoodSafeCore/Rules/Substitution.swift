import Foundation

/// B-10: the amount of a member of a swap cluster that stands in for a line.
public struct Quantity: Sendable, Equatable {
    public let amount: Decimal
    public let unit: MeasureUnit

    public init(amount: Decimal, unit: MeasureUnit) {
        self.amount = amount
        self.unit = unit
    }
}

/// B-10.
public enum Substitution {
    /// B-10: one expression, `line amount × servings × factor ÷ base`, multiplied first and divided last.
    /// nil when the kinds differ and the content holds no factor.
    public static func amount(
        of line: RecipeLine,
        servings: Int,
        base: Int,
        substituteId: String,
        content: ContentBundle
    ) -> Quantity? {
        guard let substitute = content.ingredient(substituteId) else { return nil }
        let scaledAmount = line.amount * Decimal(max(servings, 1))
        if line.unit.kind == substitute.defaultUnit.kind {
            return Quantity(amount: scaledAmount / Decimal(max(base, 1)), unit: line.unit)
        }
        guard let factor = content.factor(from: line.ingredientId, unit: line.unit, to: substituteId) else {
            return nil
        }
        return Quantity(
            amount: scaledAmount * factor.amountPerFromUnit / Decimal(max(base, 1)),
            unit: factor.toUnit
        )
    }
}
