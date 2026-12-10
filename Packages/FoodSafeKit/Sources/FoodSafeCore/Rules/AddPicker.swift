/// B-27: the add picker (S-15) and the owned line of an ingredient (S-03, S-15).
public enum AddPicker {
    /// B-27: the ingredients whose name starts with the query, then whose name contains it, then whose alias contains it;
    /// inside a group by the name in lower case and then the id. An empty query finds nothing.
    public static func search(_ query: String, in content: ContentBundle) -> [String] {
        let text = TextSupport.trimmed(query, scalars: Policy.queryTrim).lowercased()
        guard !text.isEmpty else { return [] }
        var groups: [[(index: Int, ingredient: Ingredient)]] = [[], [], []]
        for (index, ingredient) in content.ingredients.enumerated() {
            let name = ingredient.name.lowercased()
            if name.hasPrefix(text) {
                groups[0].append((index, ingredient))
            } else if name.contains(text) {
                groups[1].append((index, ingredient))
            } else if ingredient.aliases.contains(where: { $0.lowercased().contains(text) }) {
                groups[2].append((index, ingredient))
            }
        }
        var result = [String]()
        for group in groups {
            let ordered = group.sorted { left, right in
                let leftName = SortKey(lowercasing: left.ingredient.name)
                let rightName = SortKey(lowercasing: right.ingredient.name)
                if leftName != rightName { return leftName < rightName }
                let leftId = SortKey(lowercasing: left.ingredient.id)
                let rightId = SortKey(lowercasing: right.ingredient.id)
                if leftId != rightId { return leftId < rightId }
                return left.index < right.index
            }
            result += ordered.map(\.ingredient.id)
        }
        return result
    }

    /// B-27: the ingredients of one category, by the name in lower case and then the id.
    public static func category(_ category: IngredientCategory, in content: ContentBundle) -> [String] {
        content.ingredients
            .filter { $0.category == category }
            .sorted { left, right in
                let leftName = SortKey(lowercasing: left.name)
                let rightName = SortKey(lowercasing: right.name)
                if leftName != rightName { return leftName < rightName }
                let leftId = SortKey(lowercasing: left.id)
                let rightId = SortKey(lowercasing: right.id)
                if leftId != rightId { return leftId < rightId }
                return left.name < right.name
            }
            .map(\.id)
    }

    /// B-27: the text of `Add "{text}" as your own item`, trimmed but with its capital letters; nil when the query is
    /// empty or names a catalog ingredient or one of its aliases, ignoring capital letters.
    public static func customName(for query: String, in content: ContentBundle) -> String? {
        let trimmed = TextSupport.trimmed(query, scalars: Policy.queryTrim)
        let lower = trimmed.lowercased()
        guard !lower.isEmpty else { return nil }
        for ingredient in content.ingredients {
            if ingredient.name.lowercased() == lower { return nil }
            if ingredient.aliases.contains(where: { $0.lowercased() == lower }) { return nil }
        }
        return trimmed
    }

    /// B-27: what the person owns of an ingredient, `You have 450 g`; expired rows count; nil when there is no row.
    public static func youHave(rows: [Row], ingredientId: String) -> String? {
        let groups = Availability.ownedGroups(rows, ingredientId: ingredientId)
        guard !groups.isEmpty else { return nil }
        let parts = groups.map { Amounts.amountText($0.total, unit: $0.unit) }
        if parts.count == 1 { return "You have " + parts[0] }
        return "You have " + parts.dropLast().joined(separator: ", ") + " and " + parts[parts.count - 1]
    }

    /// B-27: the shelf hint of a catalog row, with the thresholds of B-03; a value below 1 is read as 1.
    public static func aboutText(shelfDays: Int) -> String {
        let days = max(1, shelfDays)
        if days < 60 { return "about \(days) \(days == 1 ? "day" : "days")" }
        if days < 365 { return "about \(days / 30) months" }
        let years = days / 365
        return "about \(years) \(years == 1 ? "year" : "years")"
    }
}
