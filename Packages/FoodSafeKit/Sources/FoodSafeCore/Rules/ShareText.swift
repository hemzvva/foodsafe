import Foundation

/// B-23: the plain-text list that the Share action hands to the system.
public enum ShareText {
    /// B-23: the recipe and the lines the screen shows as missing; nil when there is nothing to share.
    public static func text(recipe: Recipe, servings: Int, shown: [ShownState], content: ContentBundle) -> String? {
        var body = [String]()
        for (index, line) in recipe.lines.enumerated() {
            guard index < shown.count else { continue }
            let state = shown[index]
            guard state == .missing || state == .missingOptional else { continue }
            let name = content.ingredientName(line.ingredientId) ?? ""
            let amount = Amounts.amountText(
                Amounts.scaled(line.amount, servings: servings, base: recipe.baseServings), unit: line.unit
            )
            let optional = state == .missingOptional ? " (optional)" : ""
            body.append("• \(name) — \(amount)\(optional)")
        }
        guard !body.isEmpty else { return nil }
        let servingsText = servings == 1 ? "serving" : "servings"
        let head = "For \(recipe.title) (\(servings) \(servingsText)):"
        return ([head] + body).joined(separator: "\n")
    }
}
