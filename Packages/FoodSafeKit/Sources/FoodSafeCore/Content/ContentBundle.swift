import Foundation

/// The bundled content: catalog, recipes, swap clusters and factors (CORE-API §3).
public struct ContentBundle: Sendable, Equatable {
    public let ingredients: [Ingredient]
    public let recipes: [Recipe]
    public let clusters: [SwapCluster]
    public let factors: [SwapFactor]

    private let ingredientById: [String: Ingredient]
    private let recipeById: [String: Recipe]
    private let clusterById: [String: SwapCluster]
    private let factorByTriple: [FactorKey: SwapFactor]

    public init(
        ingredients: [Ingredient],
        recipes: [Recipe],
        clusters: [SwapCluster],
        factors: [SwapFactor]
    ) {
        self.ingredients = ingredients
        self.recipes = recipes
        self.clusters = clusters
        self.factors = factors

        var ingredientById: [String: Ingredient] = [:]
        for ingredient in ingredients {
            ingredientById[ingredient.id] = ingredient
        }
        var recipeById: [String: Recipe] = [:]
        for recipe in recipes {
            recipeById[recipe.id] = recipe
        }
        var clusterById: [String: SwapCluster] = [:]
        for cluster in clusters {
            clusterById[cluster.id] = cluster
        }
        var factorByTriple: [FactorKey: SwapFactor] = [:]
        for factor in factors {
            let key = FactorKey(fromId: factor.fromId, unit: factor.fromUnit, toId: factor.toId)
            factorByTriple[key] = factor
        }
        self.ingredientById = ingredientById
        self.recipeById = recipeById
        self.clusterById = clusterById
        self.factorByTriple = factorByTriple
    }

    public func ingredient(_ id: String) -> Ingredient? {
        ingredientById[id]
    }

    public func recipe(_ id: String) -> Recipe? {
        recipeById[id]
    }

    /// The members of the ingredient's cluster in authored order, itself included.
    public func clusterMembers(of ingredientId: String) -> [String]? {
        guard
            let ingredient = ingredientById[ingredientId],
            let clusterId = ingredient.clusterId,
            let cluster = clusterById[clusterId]
        else {
            return nil
        }
        return cluster.memberIds
    }

    /// The factor that converts a line of `from` in `unit` into `to` (B-10).
    public func factor(from: String, unit: MeasureUnit, to: String) -> SwapFactor? {
        factorByTriple[FactorKey(fromId: from, unit: unit, toId: to)]
    }

    /// Parse, then check I-01 to I-10 and I-19 in order (CORE-API §3.1).
    public static func decode(_ data: Data) throws(ContentError) -> ContentBundle {
        let bundle = try parse(data)
        try bundle.validate()
        return bundle
    }

    /// Parse only; `unreadable` is the one error (CORE-API §3).
    static func parse(_ data: Data) throws(ContentError) -> ContentBundle {
        let file: ContentFile
        do {
            file = try JSONDecoder().decode(ContentFile.self, from: data)
        } catch {
            throw .unreadable("content")
        }
        return try ContentFile.bundle(from: file)
    }
}

private struct FactorKey: Hashable, Sendable {
    let fromId: String
    let unit: MeasureUnit
    let toId: String
}
