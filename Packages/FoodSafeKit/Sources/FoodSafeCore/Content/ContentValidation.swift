import Foundation

extension ContentBundle {
    /// I-01 to I-10 and I-19, in this order, and the first failure wins
    /// (CORE-API §3.1).
    func validate() throws(ContentError) {
        try checkIdentifiers()
        try checkIngredients()
        try checkLines()
        try checkRecipes()
        try checkSteps()
        try checkArtIds()
        try checkClusters()
        try checkMembership()
        try checkFactors()
        try checkRequiredFactors()
        try checkTimers()
    }

    private func checkIdentifiers() throws(ContentError) {
        var ingredientIds = Set<String>()
        for ingredient in ingredients {
            guard isValidId(ingredient.id), ingredientIds.insert(ingredient.id).inserted else {
                throw .badId(ingredient.id)
            }
        }
        var recipeIds = Set<String>()
        for recipe in recipes {
            guard isValidId(recipe.id), recipeIds.insert(recipe.id).inserted else {
                throw .badId(recipe.id)
            }
        }
        var clusterIds = Set<String>()
        for cluster in clusters {
            guard isValidId(cluster.id), clusterIds.insert(cluster.id).inserted else {
                throw .badId(cluster.id)
            }
        }
    }

    private func checkIngredients() throws(ContentError) {
        let clusterIds = Set(clusters.map(\.id))
        for ingredient in ingredients {
            guard
                isFilled(ingredient.name),
                ingredient.typicalShelfDays >= 1,
                ingredient.defaultQuantity > 0,
                hasAtMostDecimals(ingredient.defaultQuantity, 2),
                ingredient.aliases.allSatisfy(isFilled)
            else {
                throw .badIngredient(ingredient.id)
            }
            if let clusterId = ingredient.clusterId, !clusterIds.contains(clusterId) {
                throw .badIngredient(ingredient.id)
            }
        }
    }

    private func checkLines() throws(ContentError) {
        for recipe in recipes {
            var seen = Set<String>()
            for line in recipe.lines {
                let place = "\(recipe.id)/\(line.ingredientId)"
                guard
                    ingredient(line.ingredientId) != nil,
                    line.amount > 0,
                    hasAtMostDecimals(line.amount, 2),
                    seen.insert(line.ingredientId).inserted
                else {
                    throw .badLine(place)
                }
            }
        }
    }

    private func checkRecipes() throws(ContentError) {
        for recipe in recipes {
            guard
                isFilled(recipe.title),
                recipe.baseServings >= 1,
                recipe.totalMinutes >= 1,
                recipe.lines.contains(where: { !$0.isOptional }),
                !recipe.steps.isEmpty
            else {
                throw .badRecipe(recipe.id)
            }
        }
    }

    private func checkSteps() throws(ContentError) {
        for recipe in recipes {
            let lineIngredients = Set(recipe.lines.map(\.ingredientId))
            for (index, step) in recipe.steps.enumerated() {
                let place = "\(recipe.id)/\(index)"
                guard isFilled(step.title), isFilled(step.instruction) else {
                    throw .badStep(place)
                }
                var seen = Set<String>()
                for ingredientId in step.ingredientIds {
                    guard lineIngredients.contains(ingredientId), seen.insert(ingredientId).inserted else {
                        throw .badStep(place)
                    }
                }
                if let timerSeconds = step.timerSeconds, timerSeconds < 1 {
                    throw .badStep(place)
                }
            }
        }
    }

    private func checkArtIds() throws(ContentError) {
        for ingredient in ingredients {
            guard isValidArtId(ingredient.artId) else {
                throw .badArtId("\(ingredient.id)/artId")
            }
        }
        for recipe in recipes {
            guard isValidArtId(recipe.heroArtId) else {
                throw .badArtId("\(recipe.id)/heroArtId")
            }
            for (index, step) in recipe.steps.enumerated() {
                guard isValidArtId(step.pictureId) else {
                    throw .badArtId("\(recipe.id)/\(index)/pictureId")
                }
            }
        }
    }

    private func checkClusters() throws(ContentError) {
        for cluster in clusters {
            guard
                cluster.memberIds.count >= 2,
                cluster.reasons.count == 2,
                cluster.reasons.allSatisfy(isFilled)
            else {
                throw .badCluster(cluster.id)
            }
            var seen = Set<String>()
            for memberId in cluster.memberIds {
                guard ingredient(memberId) != nil, seen.insert(memberId).inserted else {
                    throw .badCluster(cluster.id)
                }
            }
        }
    }

    private func checkMembership() throws(ContentError) {
        for ingredient in ingredients {
            guard let clusterId = ingredient.clusterId else {
                continue
            }
            guard
                let cluster = clusters.first(where: { $0.id == clusterId }),
                cluster.memberIds.contains(ingredient.id)
            else {
                throw .badCluster(ingredient.id)
            }
        }
        for cluster in clusters {
            for memberId in cluster.memberIds {
                guard
                    let member = ingredient(memberId),
                    member.clusterId == cluster.id
                else {
                    throw .badCluster(cluster.id)
                }
            }
        }
    }

    private func checkFactors() throws(ContentError) {
        var seen = Set<FactorKey>()
        for factor in factors {
            let place = factorPlace(factor)
            guard
                factor.fromId != factor.toId,
                let members = clusterMembers(of: factor.fromId),
                members.contains(factor.toId),
                factor.amountPerFromUnit > 0,
                hasAtMostDecimals(factor.amountPerFromUnit, 6),
                let target = ingredient(factor.toId),
                factor.toUnit.kind == target.defaultUnit.kind
            else {
                throw .badFactor(place)
            }
            let key = FactorKey(fromId: factor.fromId, unit: factor.fromUnit, toId: factor.toId)
            guard seen.insert(key).inserted else {
                throw .badFactor(place)
            }
        }
    }

    private func checkRequiredFactors() throws(ContentError) {
        for cluster in clusters {
            for memberId in cluster.memberIds {
                guard let member = ingredient(memberId) else {
                    continue
                }
                for otherId in cluster.memberIds where otherId != memberId {
                    guard let other = ingredient(otherId) else {
                        continue
                    }
                    for unit in MeasureUnit.allCases where unit.kind != other.defaultUnit.kind {
                        let used = recipes.contains { recipe in
                            recipe.lines.contains { line in
                                line.ingredientId == member.id && line.unit == unit
                            }
                        }
                        guard used else {
                            continue
                        }
                        guard factor(from: member.id, unit: unit, to: otherId) != nil else {
                            throw .missingFactor("\(member.id)/\(unit.rawValue)/\(otherId)")
                        }
                    }
                }
            }
        }
    }

    private func checkTimers() throws(ContentError) {
        for recipe in recipes {
            for (index, step) in recipe.steps.enumerated() {
                if let timerSeconds = step.timerSeconds, timerSeconds >= 3600, timerSeconds % 60 != 0 {
                    throw .badTimer("\(recipe.id)/\(index)")
                }
            }
        }
    }
}

private func isValidId(_ text: String) -> Bool {
    let scalars = Array(text.unicodeScalars)
    guard (1...40).contains(scalars.count), isLowercaseLetter(scalars[0]) else {
        return false
    }
    for scalar in scalars.dropFirst() {
        guard isLowercaseLetter(scalar) || isDigit(scalar) || scalar.value == 45 else {
            return false
        }
    }
    return true
}

private func isValidArtId(_ text: String) -> Bool {
    let parts = text.split(separator: ".", omittingEmptySubsequences: false)
    guard parts.count == 2 else {
        return false
    }
    return parts.allSatisfy { part in
        !part.isEmpty
            && part.unicodeScalars.allSatisfy { scalar in
                isLowercaseLetter(scalar) || isDigit(scalar) || scalar.value == 45
            }
    }
}

private func isFilled(_ text: String) -> Bool {
    !TextSupport.trimmed(text, scalars: Policy.queryTrim).isEmpty
}

private func hasAtMostDecimals(_ value: Decimal, _ scale: Int) -> Bool {
    DecimalSupport.roundHalfUp(value, scale: scale) == value
}

private func isLowercaseLetter(_ scalar: Unicode.Scalar) -> Bool {
    scalar.value >= 97 && scalar.value <= 122
}

private func isDigit(_ scalar: Unicode.Scalar) -> Bool {
    scalar.value >= 48 && scalar.value <= 57
}

private func factorPlace(_ factor: SwapFactor) -> String {
    "\(factor.fromId)/\(factor.fromUnit.rawValue)/\(factor.toId)"
}
