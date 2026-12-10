import Foundation

/// B-08, B-09: matching a recipe against the kitchen, the status line and the order of the suggestions.
public struct Match: Sendable, Equatable {
    public let recipe: Recipe
    public let servings: Int
    /// One for each line of the recipe, in the recipe's order.
    public let statuses: [LineStatus]
    public let tier: MatchTier?
    /// The use-first ingredients behind a `have` or `swap` line, in line order, each once.
    public let rescued: [String]

    public init(recipe: Recipe, servings: Int, statuses: [LineStatus], tier: MatchTier?, rescued: [String]) {
        self.recipe = recipe
        self.servings = servings
        self.statuses = statuses
        self.tier = tier
        self.rescued = rescued
    }

    public var requiredMissing: Int {
        statuses.filter { $0 == .missing }.count
    }

    public var optionalMissing: Int {
        statuses.filter { $0 == .missingOptional }.count
    }
}

/// What a line of a recipe shows on a screen.
public enum LineStatus: Sendable, Equatable {
    case have
    case swap(substituteId: String)
    case missing
    case missingOptional

    public var shown: ShownState {
        switch self {
        case .have: .have
        case .swap: .swap
        case .missing: .missing
        case .missingOptional: .missingOptional
        }
    }
}

/// B-08, B-09.
public enum Matching {
    /// B-08: the status of every line, the tier from the required lines, and the rescued use-first ingredients.
    public static func match(
        _ recipe: Recipe,
        servings: Int,
        rows: [Row],
        content: ContentBundle,
        today: CalendarDay
    ) -> Match {
        var statuses = [LineStatus]()
        for line in recipe.lines {
            let amount = Amounts.scaled(line.amount, servings: servings, base: recipe.baseServings)
            if Availability.isAvailable(ingredientId: line.ingredientId, amount: amount, unit: line.unit, rows: rows, today: today) {
                statuses.append(.have)
                continue
            }
            if line.isOptional {
                statuses.append(.missingOptional)
                continue
            }
            statuses.append(substitute(for: line, amount: amount, rows: rows, content: content, today: today))
        }
        let missing = statuses.filter { $0 == .missing }.count
        let tier: MatchTier?
        if missing == 0 {
            tier = statuses.contains { status in
                if case .swap = status { return true }
                return false
            } ? .smartSwap : .readyNow
        } else if missing <= Policy.kMissing {
            tier = .almostReady
        } else {
            tier = nil
        }
        let useFirst = Expiry.useFirstIngredients(rows: rows, today: today)
        var effective = [String]()
        for (index, status) in statuses.enumerated() {
            guard index < recipe.lines.count else { continue }
            switch status {
            case .have:
                effective.append(recipe.lines[index].ingredientId)
            case .swap(let substituteId):
                effective.append(substituteId)
            default:
                break
            }
        }
        var rescued = [String]()
        var seen = Set<String>()
        for ingredientId in effective where useFirst.contains(ingredientId) {
            if seen.insert(ingredientId).inserted { rescued.append(ingredientId) }
        }
        return Match(recipe: recipe, servings: servings, statuses: statuses, tier: tier, rescued: rescued)
    }

    /// B-08: the first member of the cluster whose substitute amount is available, in the authored order;
    /// `missing` when none is. `amount` is already scaled to the servings (B-04).
    static func substitute(
        for line: RecipeLine,
        amount: Decimal,
        rows: [Row],
        content: ContentBundle,
        today: CalendarDay
    ) -> LineStatus {
        guard let members = content.clusterMembers(of: line.ingredientId) else { return .missing }
        let scaledLine = RecipeLine(ingredientId: line.ingredientId, amount: amount, unit: line.unit, isOptional: line.isOptional)
        for member in members where member != line.ingredientId {
            guard let quantity = Substitution.amount(
                of: scaledLine, servings: 1, base: 1, substituteId: member, content: content
            ) else { continue }
            if Availability.isAvailable(
                ingredientId: member, amount: quantity.amount, unit: quantity.unit, rows: rows, today: today
            ) {
                return .swap(substituteId: member)
            }
        }
        return .missing
    }

    /// B-08: the second line of a suggestion card.
    public static func statusLine(_ match: Match, content: ContentBundle) -> String {
        let lines = match.recipe.lines
        func name(_ index: Int) -> String {
            guard index < lines.count else { return "" }
            return content.ingredientName(lines[index].ingredientId)?.lowercased() ?? ""
        }
        let statuses = match.statuses
        switch match.tier {
        case .readyNow:
            var leftOut = [String]()
            for (index, status) in statuses.enumerated() where status == .missingOptional {
                leftOut.append(name(index) + " (optional)")
            }
            return leftOut.isEmpty ? "All ingredients available" : "Missing: " + leftOut.joined(separator: ", ")
        case .smartSwap:
            var pairs = [String]()
            for (index, status) in statuses.enumerated() {
                if case .swap(let substituteId) = status {
                    let substituteName = content.ingredientName(substituteId)?.lowercased() ?? ""
                    pairs.append("\(name(index)) → \(substituteName)")
                }
            }
            return "Swap: " + pairs.joined(separator: ", ")
        case .almostReady:
            var required = [String]()
            var optional = [String]()
            for (index, status) in statuses.enumerated() {
                switch status {
                case .missing: required.append(name(index))
                case .missingOptional: optional.append(name(index) + " (optional)")
                default: break
                }
            }
            return "Missing: " + (required + optional).joined(separator: ", ")
        case nil:
            var required = [String]()
            for (index, status) in statuses.enumerated() where status == .missing {
                required.append(name(index))
            }
            if required.count > 3 {
                return "Missing: " + required.prefix(3).joined(separator: ", ") + " and \(required.count - 3) more"
            }
            return "Missing: " + required.joined(separator: ", ")
        }
    }

    /// B-09: tier, rescued ingredients (more first), missing lines, minutes, the title in lower case, the id.
    public static func order(_ matches: [Match]) -> [Match] {
        matches.sorted { left, right in
            let leftTier = tierRank(left.tier)
            let rightTier = tierRank(right.tier)
            if leftTier != rightTier { return leftTier < rightTier }
            if left.rescued.count != right.rescued.count { return left.rescued.count > right.rescued.count }
            let leftMissing = left.tier == nil ? left.requiredMissing : left.requiredMissing + left.optionalMissing
            let rightMissing = right.tier == nil ? right.requiredMissing : right.requiredMissing + right.optionalMissing
            if leftMissing != rightMissing { return leftMissing < rightMissing }
            if left.recipe.totalMinutes != right.recipe.totalMinutes {
                return left.recipe.totalMinutes < right.recipe.totalMinutes
            }
            let leftTitle = SortKey(lowercasing: left.recipe.title)
            let rightTitle = SortKey(lowercasing: right.recipe.title)
            if leftTitle != rightTitle { return leftTitle < rightTitle }
            return SortKey(verbatim: left.recipe.id) < SortKey(verbatim: right.recipe.id)
        }
    }

    /// B-09: every recipe of the content, matched and ordered.
    public static func suggestions(
        content: ContentBundle,
        rows: [Row],
        today: CalendarDay,
        servings: [String: Int]
    ) -> [Match] {
        let matches = content.recipes.map { recipe in
            match(recipe, servings: servings[recipe.id] ?? recipe.baseServings, rows: rows, content: content, today: today)
        }
        return order(matches)
    }

    /// B-09: the heading of a tier tab.
    public static func tierTitle(_ tier: MatchTier) -> String {
        switch tier {
        case .readyNow: "Ready Now"
        case .almostReady: "Almost Ready"
        case .smartSwap: "Smart Swap"
        }
    }

    /// B-09: the heading and the number of recipes in brackets.
    public static func tierTabText(_ tier: MatchTier, count: Int) -> String {
        "\(tierTitle(tier)) (\(count))"
    }

    static func tierRank(_ tier: MatchTier?) -> Int {
        switch tier {
        case .readyNow: 0
        case .almostReady: 1
        case .smartSwap: 2
        case nil: 3
        }
    }
}
