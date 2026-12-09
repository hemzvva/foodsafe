import Foundation

/// B-27: the add picker's search and categories, the name of an own item and the texts of S-03 and S-15.
public enum AddPicker {
    /// B-27: catalog ingredient ids in three groups (name starts with, name contains, alias contains), each by name then id.
    public static func search(_ query: String, in content: ContentBundle) -> [String] {
        let text = TextSupport.trimmed(query, scalars: Policy.queryTrim).lowercased()
        guard !text.isEmpty else {
            return []
        }
        var starts: [Ingredient] = []
        var contains: [Ingredient] = []
        var aliases: [Ingredient] = []
        for ingredient in content.ingredients {
            let name = ingredient.name.lowercased()
            if name.hasPrefix(text) {
                starts.append(ingredient)
            } else if name.contains(text) {
                contains.append(ingredient)
            } else if ingredient.aliases.contains(where: { $0.lowercased().contains(text) }) {
                aliases.append(ingredient)
            }
        }
        return [starts, contains, aliases].flatMap { group in
            group.sorted(by: nameOrder).map(\.id)
        }
    }

    /// B-27: the catalog ingredient ids of one category, by name then id.
    public static func category(_ category: IngredientCategory, in content: ContentBundle) -> [String] {
        content.ingredients
            .filter { $0.category == category }
            .sorted(by: nameOrder)
            .map(\.id)
    }

    /// B-27: the text of `Add "{text}" as your own item`, or `nil` when the row is not offered.
    public static func customName(for query: String, in content: ContentBundle) -> String? {
        let text = TextSupport.trimmed(query, scalars: Policy.queryTrim)
        let lower = text.lowercased()
        guard !lower.isEmpty else {
            return nil
        }
        for ingredient in content.ingredients {
            if ingredient.name.lowercased() == lower
                || ingredient.aliases.contains(where: { $0.lowercased() == lower })
            {
                return nil
            }
        }
        return text
    }

    /// B-27: the `You have …` line of an ingredient, expired rows included, or `nil` when no row holds it.
    public static func youHave(rows: [Row], ingredientId: String) -> String? {
        let matching = rows.filter { $0.ingredientId == ingredientId }
        let ordered = matching.sorted { first, second in
            if first.expiry != second.expiry {
                return first.expiry < second.expiry
            }
            if first.addedAt != second.addedAt {
                return first.addedAt < second.addedAt
            }
            return SortKey(verbatim: first.id.lowercased()) < SortKey(verbatim: second.id.lowercased())
        }
        var groups: [(unit: MeasureUnit, total: Decimal)] = []
        for row in ordered {
            if let index = groups.firstIndex(where: { Amounts.isComparable($0.unit, row.unit) }) {
                groups[index].total += Amounts.convert(row.quantity, from: row.unit, to: groups[index].unit) ?? 0
            } else {
                groups.append((row.unit, row.quantity))
            }
        }
        if groups.isEmpty {
            return nil
        }
        let parts = groups.map { Amounts.amountText($0.total, unit: $0.unit) }
        let body: String
        if parts.count == 1 {
            body = parts[0]
        } else {
            body = parts.dropLast().joined(separator: ", ") + " and " + (parts.last ?? "")
        }
        return "You have " + body
    }

    /// B-27: `about 5 days`, `about 2 months`, `about 1 year`; below 1 reads as 1.
    public static func aboutText(shelfDays: Int) -> String {
        let days = max(1, shelfDays)
        if days < 60 {
            return "about \(days) \(days == 1 ? "day" : "days")"
        }
        if days < 365 {
            return "about \(days / 30) months"
        }
        let years = days / 365
        return "about \(years) \(years == 1 ? "year" : "years")"
    }

    private static func nameOrder(_ first: Ingredient, _ second: Ingredient) -> Bool {
        let firstName = SortKey(lowercasing: first.name)
        let secondName = SortKey(lowercasing: second.name)
        if firstName != secondName {
            return firstName < secondName
        }
        return SortKey(verbatim: first.id.lowercased()) < SortKey(verbatim: second.id.lowercased())
    }
}
