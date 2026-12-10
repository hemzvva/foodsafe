import Foundation

/// The invariants of the bundled content (`CORE-API.md` §3.1), checked in order; the first that fails is thrown.
enum ContentValidation {
    static func check(_ bundle: ContentBundle) throws(ContentError) {
        var seenIngredient = Set<String>()
        for ingredient in bundle.ingredients {
            guard isValidId(ingredient.id) else { throw .badId(ingredient.id) }
            guard seenIngredient.insert(ingredient.id).inserted else { throw .badId(ingredient.id) }
        }
        var seenRecipe = Set<String>()
        for recipe in bundle.recipes {
            guard isValidId(recipe.id) else { throw .badId(recipe.id) }
            guard seenRecipe.insert(recipe.id).inserted else { throw .badId(recipe.id) }
        }
        var seenCluster = Set<String>()
        for cluster in bundle.clusters {
            guard isValidId(cluster.id) else { throw .badId(cluster.id) }
            guard seenCluster.insert(cluster.id).inserted else { throw .badId(cluster.id) }
        }

        // I-02
        for ingredient in bundle.ingredients {
            let name = TextSupport.trimmed(ingredient.name, scalars: Policy.queryTrim)
            guard !name.isEmpty, !name.allSatisfy({ $0.isWhitespace }) else { throw .badIngredient(ingredient.id) }
            guard ingredient.typicalShelfDays >= 1 else { throw .badIngredient(ingredient.id) }
            guard ingredient.defaultQuantity > 0 else { throw .badIngredient(ingredient.id) }
            guard fractionDigits(ingredient.defaultQuantity) <= 2 else { throw .badIngredient(ingredient.id) }
            for alias in ingredient.aliases where TextSupport.trimmed(alias, scalars: Policy.queryTrim).isEmpty {
                throw .badIngredient(ingredient.id)
            }
            if let clusterId = ingredient.clusterId, !seenCluster.contains(clusterId) {
                throw .badIngredient(ingredient.id)
            }
        }

        let ingredientIds = Set(bundle.ingredients.map(\.id))

        // I-03, I-04, I-05, I-06 on recipes
        for recipe in bundle.recipes {
            var seenLine = Set<String>()
            var requiredLines = 0
            for line in recipe.lines {
                guard ingredientIds.contains(line.ingredientId) else { throw .badLine("\(recipe.id)/\(line.ingredientId)") }
                guard line.amount > 0, fractionDigits(line.amount) <= 2 else {
                    throw .badLine("\(recipe.id)/\(line.ingredientId)")
                }
                guard seenLine.insert(line.ingredientId).inserted else { throw .badLine("\(recipe.id)/\(line.ingredientId)") }
                if !line.isOptional { requiredLines += 1 }
            }
            guard !TextSupport.trimmed(recipe.title, scalars: Policy.queryTrim).isEmpty else { throw .badRecipe(recipe.id) }
            guard recipe.baseServings >= 1, recipe.totalMinutes >= 1 else { throw .badRecipe(recipe.id) }
            guard requiredLines >= 1, !recipe.steps.isEmpty else { throw .badRecipe(recipe.id) }
            guard try isValidArtId(recipe.heroArtId) else { throw .badArtId(recipe.heroArtId) }
            for step in recipe.steps {
                guard !TextSupport.trimmed(step.title, scalars: Policy.queryTrim).isEmpty,
                      !TextSupport.trimmed(step.instruction, scalars: Policy.queryTrim).isEmpty
                else { throw .badStep("\(recipe.id)/\(step.title)") }
                var seen = Set<String>()
                for ingredientId in step.ingredientIds {
                    guard seenLine.contains(ingredientId) else { throw .badStep("\(recipe.id)/\(step.title)") }
                    guard seen.insert(ingredientId).inserted else { throw .badStep("\(recipe.id)/\(step.title)") }
                }
                if let timer = step.timerSeconds {
                    guard timer >= 1 else { throw .badStep("\(recipe.id)/\(step.title)") }
                    if timer >= 3600, timer % 60 != 0 { throw .badTimer("\(recipe.id)/\(step.title)") }
                }
                guard try isValidArtId(step.pictureId) else { throw .badArtId(step.pictureId) }
            }
        }
        for ingredient in bundle.ingredients {
            guard try isValidArtId(ingredient.artId) else { throw .badArtId(ingredient.artId) }
        }

        // I-07, I-08
        var memberOf = [String: String]()
        for cluster in bundle.clusters {
            guard cluster.memberIds.count >= 2 else { throw .badCluster(cluster.id) }
            var seen = Set<String>()
            for member in cluster.memberIds {
                guard ingredientIds.contains(member) else { throw .badCluster(cluster.id) }
                guard seen.insert(member).inserted else { throw .badCluster(cluster.id) }
                guard memberOf[member] == nil else { throw .badCluster(cluster.id) }
                memberOf[member] = cluster.id
            }
            let reasons = cluster.reasons.filter { !TextSupport.trimmed($0, scalars: Policy.queryTrim).isEmpty }
            guard reasons.count == 2, cluster.reasons.count == 2 else { throw .badCluster(cluster.id) }
        }
        for ingredient in bundle.ingredients {
            if let clusterId = ingredient.clusterId {
                guard memberOf[ingredient.id] == clusterId else { throw .badCluster(clusterId) }
            } else {
                guard memberOf[ingredient.id] == nil else { throw .badCluster(memberOf[ingredient.id] ?? ingredient.id) }
            }
        }

        // I-09
        var seenFactor = Set<String>()
        for factor in bundle.factors {
            guard let fromCluster = memberOf[factor.fromId], let toCluster = memberOf[factor.toId],
                  fromCluster == toCluster, factor.fromId != factor.toId
            else { throw .badFactor("\(factor.fromId)/\(factor.toId)") }
            guard factor.amountPerFromUnit > 0, fractionDigits(factor.amountPerFromUnit) <= 6 else {
                throw .badFactor("\(factor.fromId)/\(factor.toId)")
            }
            guard let toIngredient = bundle.ingredient(factor.toId), toIngredient.defaultUnit.kind == factor.toUnit.kind else {
                throw .badFactor("\(factor.fromId)/\(factor.toId)")
            }
            let key = "\(factor.fromId)|\(factor.fromUnit.rawValue)|\(factor.toId)"
            guard seenFactor.insert(key).inserted else { throw .badFactor("\(factor.fromId)/\(factor.toId)") }
        }

        // I-10
        for cluster in bundle.clusters {
            for member in cluster.memberIds {
                guard let memberIngredient = bundle.ingredient(member) else { continue }
                var units = Set<MeasureUnit>()
                for recipe in bundle.recipes {
                    for line in recipe.lines where line.ingredientId == member {
                        units.insert(line.unit)
                    }
                }
                for unit in MeasureUnit.allCases where units.contains(unit) || unit == memberIngredient.defaultUnit {
                    for other in cluster.memberIds where other != member {
                        guard let otherIngredient = bundle.ingredient(other) else { continue }
                        if unit.kind != otherIngredient.defaultUnit.kind,
                           bundle.factor(from: member, unit: unit, to: other) == nil {
                            throw .missingFactor("\(member)/\(unit.rawValue)/\(other)")
                        }
                    }
                }
            }
        }
    }

    /// I-01: `^[a-z][a-z0-9-]{0,39}$`.
    static func isValidId(_ id: String) -> Bool {
        let scalars = Array(id.unicodeScalars)
        guard let first = scalars.first, first.value >= 97, first.value <= 122, scalars.count <= 40 else { return false }
        for scalar in scalars.dropFirst() {
            let value = scalar.value
            let isLower = value >= 97 && value <= 122
            let isDigit = value >= 48 && value <= 57
            if !isLower && !isDigit && scalar != "-" { return false }
        }
        return true
    }

    /// I-06: `group.name`, lower-case letters, digits and hyphens on both sides of one dot.
    static func isValidArtId(_ id: String) throws(ContentError) -> Bool {
        let parts = id.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2 else { throw .badArtId(id) }
        for part in parts {
            guard !part.isEmpty else { throw .badArtId(id) }
            for scalar in part.unicodeScalars {
                let value = scalar.value
                let isLower = value >= 97 && value <= 122
                let isDigit = value >= 48 && value <= 57
                if !isLower && !isDigit && scalar != "-" { throw .badArtId(id) }
            }
        }
        return true
    }

    /// The number of decimals a value holds, up to six.
    static func fractionDigits(_ value: Decimal) -> Int {
        var probe = value
        var digits = 0
        while digits <= 6 {
            let scaled = probe
            var raw = scaled
            var whole = Decimal()
            NSDecimalRound(&whole, &raw, 0, .plain)
            if whole == scaled { return digits }
            probe *= 10
            digits += 1
        }
        return digits
    }
}
