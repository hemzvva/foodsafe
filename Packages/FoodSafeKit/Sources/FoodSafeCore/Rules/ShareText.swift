import Foundation

/// B-23: the text shared for the missing lines of a recipe.
public enum ShareText {
    /// B-23: the missing and missing-optional lines as shown, or `nil` when every shown line is available.
    public static func text(
        recipe: Recipe,
        servings: Int,
        shown: [ShownState],
        content: ContentBundle
    ) -> String? {
        var body: [String] = []
        for (line, state) in zip(recipe.lines, shown) where state == .missing || state == .missingOptional {
            let amount = Amounts.amountText(
                Amounts.scaled(line.amount, servings: servings, base: recipe.baseServings),
                unit: line.unit
            )
            let name = content.ingredient(line.ingredientId)?.name ?? line.ingredientId
            body.append("• \(name) — \(amount)\(state == .missingOptional ? " (optional)" : "")")
        }
        guard !body.isEmpty else {
            return nil
        }
        let head = "For \(recipe.title) (\(servings) \(servings == 1 ? "serving" : "servings")):"
        return ([head] + body).joined(separator: "\n")
    }
}
