import Foundation

/// The state of one recipe line against the stock (B-08).
public enum LineStatus: Sendable, Equatable {
    case have
    case swap(substituteId: String)
    case missing
    case missingOptional

    /// The state as the screen shows it.
    public var shown: ShownState {
        switch self {
        case .have:
            return .have
        case .swap:
            return .swap
        case .missing:
            return .missing
        case .missingOptional:
            return .missingOptional
        }
    }
}

/// One recipe matched against the stock (B-08).
public struct Match: Sendable, Equatable {
    public let recipe: Recipe
    public let servings: Int
    public let statuses: [LineStatus]
    public let tier: MatchTier?
    public let rescued: [String]

    public init(recipe: Recipe, servings: Int, statuses: [LineStatus], tier: MatchTier?, rescued: [String]) {
        self.recipe = recipe
        self.servings = servings
        self.statuses = statuses
        self.tier = tier
        self.rescued = rescued
    }

    /// The required lines with no stock and no swap.
    public var requiredMissing: Int {
        statuses.filter { $0 == .missing }.count
    }

    /// The optional lines with no stock.
    public var optionalMissing: Int {
        statuses.filter { $0 == .missingOptional }.count
    }
}

/// B-08 and B-09: matching a recipe against the kitchen, and the order of the suggestions.
public enum Matching {
    /// B-08: the status of every line, the tier and the use-first ingredients behind the lines that can be cooked.
    public static func match(
        _ recipe: Recipe,
        servings: Int,
        rows: [Row],
        content: ContentBundle,
        today: CalendarDay
    ) -> Match {
        var statuses: [LineStatus] = []
        for line in recipe.lines {
            let amount = Amounts.scaled(line.amount, servings: servings, base: recipe.baseServings)
            if Availability.isAvailable(
                ingredientId: line.ingredientId,
                amount: amount,
                unit: line.unit,
                rows: rows,
                today: today
            ) {
                statuses.append(.have)
                continue
            }
            if line.isOptional {
                statuses.append(.missingOptional)
                continue
            }
            var found: String?
            if let members = content.clusterMembers(of: line.ingredientId) {
                for member in members where member != line.ingredientId {
                    guard let substitute = Substitution.amount(
                        of: line,
                        servings: servings,
                        base: recipe.baseServings,
                        substituteId: member,
                        content: content
                    ) else {
                        continue
                    }
                    if Availability.isAvailable(
                        ingredientId: member,
                        amount: substitute.amount,
                        unit: substitute.unit,
                        rows: rows,
                        today: today
                    ) {
                        found = member
                        break
                    }
                }
            }
            statuses.append(found.map(LineStatus.swap) ?? .missing)
        }

        let missing = statuses.filter { $0 == .missing }.count
        let tier: MatchTier?
        if missing == 0 {
            tier = statuses.contains(where: { if case .swap = $0 { return true }; return false }) ? .smartSwap : .readyNow
        } else if missing <= Policy.kMissing {
            tier = .almostReady
        } else {
            tier = nil
        }

        let useFirst = Expiry.useFirstIngredients(rows: rows, today: today)
        var effective: [String] = []
        for (status, line) in zip(statuses, recipe.lines) {
            switch status {
            case .have:
                effective.append(line.ingredientId)
            case .swap(let substituteId):
                effective.append(substituteId)
            case .missing, .missingOptional:
                continue
            }
        }
        var rescued: [String] = []
        for id in effective where useFirst.contains(id) && !rescued.contains(id) {
            rescued.append(id)
        }
        return Match(recipe: recipe, servings: servings, statuses: statuses, tier: tier, rescued: rescued)
    }

    /// B-08: the one line under a recipe card.
    public static func statusLine(_ match: Match, content: ContentBundle) -> String {
        func name(_ ingredientId: String) -> String {
            (content.ingredient(ingredientId)?.name ?? ingredientId).lowercased()
        }
        switch match.tier {
        case .readyNow:
            let leftOut = zip(match.statuses, match.recipe.lines)
                .filter { $0.0 == .missingOptional }
                .map { "\(name($0.1.ingredientId)) (optional)" }
            return leftOut.isEmpty ? "All ingredients available" : "Missing: " + leftOut.joined(separator: ", ")
        case .smartSwap:
            let pairs = zip(match.statuses, match.recipe.lines)
                .compactMap { status, line -> String? in
                    guard case .swap(let substituteId) = status else {
                        return nil
                    }
                    return "\(name(line.ingredientId)) → \(name(substituteId))"
                }
            return "Swap: " + pairs.joined(separator: ", ")
        case .almostReady:
            let required = zip(match.statuses, match.recipe.lines)
                .filter { $0.0 == .missing }
                .map { name($0.1.ingredientId) }
            let optional = zip(match.statuses, match.recipe.lines)
                .filter { $0.0 == .missingOptional }
                .map { "\(name($0.1.ingredientId)) (optional)" }
            return "Missing: " + (required + optional).joined(separator: ", ")
        case nil:
            let required = zip(match.statuses, match.recipe.lines)
                .filter { $0.0 == .missing }
                .map { name($0.1.ingredientId) }
            if required.count > 3 {
                return "Missing: \(required.prefix(3).joined(separator: ", ")) and \(required.count - 3) more"
            }
            return "Missing: " + required.joined(separator: ", ")
        }
    }

    /// B-09: the order of the suggestions: tier, use-first rescues, missing lines, minutes, title, id.
    public static func order(_ matches: [Match]) -> [Match] {
        matches.sorted { first, second in
            let firstTier = tierRank(first.tier)
            let secondTier = tierRank(second.tier)
            if firstTier != secondTier {
                return firstTier < secondTier
            }
            if first.rescued.count != second.rescued.count {
                return first.rescued.count > second.rescued.count
            }
            let firstMissing = first.tier == nil ? first.requiredMissing : first.requiredMissing + first.optionalMissing
            let secondMissing = second.tier == nil ? second.requiredMissing : second.requiredMissing + second.optionalMissing
            if firstMissing != secondMissing {
                return firstMissing < secondMissing
            }
            if first.recipe.totalMinutes != second.recipe.totalMinutes {
                return first.recipe.totalMinutes < second.recipe.totalMinutes
            }
            let firstTitle = SortKey(lowercasing: first.recipe.title)
            let secondTitle = SortKey(lowercasing: second.recipe.title)
            if firstTitle != secondTitle {
                return firstTitle < secondTitle
            }
            return SortKey(verbatim: first.recipe.id) < SortKey(verbatim: second.recipe.id)
        }
    }

    /// B-09: every recipe matched and ordered; `servings` holds the chosen servings per recipe id.
    public static func suggestions(
        content: ContentBundle,
        rows: [Row],
        today: CalendarDay,
        servings: [String: Int]
    ) -> [Match] {
        let matches = content.recipes.map { recipe in
            match(
                recipe,
                servings: servings[recipe.id] ?? recipe.baseServings,
                rows: rows,
                content: content,
                today: today
            )
        }
        return order(matches)
    }

    /// B-09: the heading of one of the three tabs.
    public static func tierTitle(_ tier: MatchTier) -> String {
        switch tier {
        case .readyNow:
            return "Ready Now"
        case .almostReady:
            return "Almost Ready"
        case .smartSwap:
            return "Smart Swap"
        }
    }

    /// B-09: the label of a tier tab, the heading and the number of recipes in brackets.
    public static func tierTabText(_ tier: MatchTier, count: Int) -> String {
        "\(tierTitle(tier)) (\(count))"
    }

    private static func tierRank(_ tier: MatchTier?) -> Int {
        switch tier {
        case .readyNow:
            return 0
        case .almostReady:
            return 1
        case .smartSwap:
            return 2
        case nil:
            return 3
        }
    }
}
