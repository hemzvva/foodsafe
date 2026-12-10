import Foundation

/// The bundled content and its lookups (`CORE-API.md` §3).
public struct ContentBundle: Sendable, Equatable {
    /// Authored order.
    public let ingredients: [Ingredient]
    /// Authored order.
    public let recipes: [Recipe]
    /// Authored order.
    public let clusters: [SwapCluster]
    public let factors: [SwapFactor]

    private let ingredientById: [String: Ingredient]
    private let recipeById: [String: Recipe]
    private let clusterById: [String: SwapCluster]
    private let factorByKey: [FactorKey: SwapFactor]

    struct FactorKey: Hashable, Sendable {
        let fromId: String
        let fromUnit: MeasureUnit
        let toId: String
    }

    public init(ingredients: [Ingredient], recipes: [Recipe], clusters: [SwapCluster], factors: [SwapFactor]) {
        self.ingredients = ingredients
        self.recipes = recipes
        self.clusters = clusters
        self.factors = factors
        var byIngredient = [String: Ingredient]()
        for ingredient in ingredients where byIngredient[ingredient.id] == nil {
            byIngredient[ingredient.id] = ingredient
        }
        ingredientById = byIngredient
        var byRecipe = [String: Recipe]()
        for recipe in recipes where byRecipe[recipe.id] == nil {
            byRecipe[recipe.id] = recipe
        }
        recipeById = byRecipe
        var byCluster = [String: SwapCluster]()
        for cluster in clusters where byCluster[cluster.id] == nil {
            byCluster[cluster.id] = cluster
        }
        clusterById = byCluster
        var byFactor = [FactorKey: SwapFactor]()
        for factor in factors {
            let key = FactorKey(fromId: factor.fromId, fromUnit: factor.fromUnit, toId: factor.toId)
            if byFactor[key] == nil { byFactor[key] = factor }
        }
        factorByKey = byFactor
    }

    public func ingredient(_ id: String) -> Ingredient? {
        ingredientById[id]
    }

    public func recipe(_ id: String) -> Recipe? {
        recipeById[id]
    }

    /// B-08: the members of the ingredient's cluster, authored order, itself included.
    public func clusterMembers(of ingredientId: String) -> [String]? {
        guard let ingredient = ingredientById[ingredientId], let clusterId = ingredient.clusterId else { return nil }
        return clusterById[clusterId]?.memberIds
    }

    /// B-10: the factor for a member that stands in for a line.
    public func factor(from: String, unit: MeasureUnit, to: String) -> SwapFactor? {
        factorByKey[FactorKey(fromId: from, fromUnit: unit, toId: to)]
    }

    /// The catalog name of an ingredient, or nil for an id the catalog does not hold.
    func ingredientName(_ id: String) -> String? {
        ingredientById[id]?.name
    }

    // MARK: - Decoding

    /// `CORE-API.md` §3: parse, then check I-01 to I-10 and I-19.
    public static func decode(_ data: Data) throws(ContentError) -> ContentBundle {
        let bundle = try parse(data)
        try ContentValidation.check(bundle)
        return bundle
    }

    /// Parse only; `unreadable` is the one error.
    static func parse(_ data: Data) throws(ContentError) -> ContentBundle {
        let file: ContentFile
        do {
            file = try JSONDecoder().decode(ContentFile.self, from: data)
        } catch {
            throw .unreadable("json")
        }
        var ingredients = [Ingredient]()
        for entry in file.catalog {
            guard
                let category = IngredientCategory(rawValue: entry.category),
                let unit = MeasureUnit(rawValue: entry.defaultUnit),
                let zone = StorageZone(rawValue: entry.defaultZone),
                let quantity = DecimalSupport.parseDecimal(entry.defaultQuantity)
            else {
                throw .unreadable(entry.id)
            }
            ingredients.append(
                Ingredient(
                    id: entry.id,
                    name: entry.name,
                    category: category,
                    defaultUnit: unit,
                    defaultZone: zone,
                    typicalShelfDays: entry.typicalShelfDays,
                    artId: entry.artId,
                    clusterId: entry.clusterId,
                    defaultQuantity: quantity,
                    isStarter: entry.starter,
                    aliases: entry.aliases
                )
            )
        }
        var recipes = [Recipe]()
        for entry in file.recipes {
            var lines = [RecipeLine]()
            for line in entry.ingredients {
                guard let amount = DecimalSupport.parseDecimal(line.amount),
                      let unit = MeasureUnit(rawValue: line.unit)
                else {
                    throw .unreadable(entry.id)
                }
                lines.append(
                    RecipeLine(ingredientId: line.ingredientId, amount: amount, unit: unit, isOptional: line.isOptional)
                )
            }
            var steps = [RecipeStep]()
            for step in entry.steps {
                steps.append(
                    RecipeStep(
                        title: step.title,
                        instruction: step.instruction,
                        pictureId: step.pictureId,
                        ingredientIds: step.ingredientIds,
                        timerSeconds: step.timerSeconds
                    )
                )
            }
            recipes.append(
                Recipe(
                    id: entry.id,
                    title: entry.title,
                    heroArtId: entry.heroArtId,
                    totalMinutes: entry.totalMinutes,
                    baseServings: entry.baseServings,
                    lines: lines,
                    steps: steps
                )
            )
        }
        var clusters = [SwapCluster]()
        for entry in file.swapClusters {
            clusters.append(SwapCluster(id: entry.id, memberIds: entry.memberIds, reasons: entry.reasons))
        }
        var factors = [SwapFactor]()
        for entry in file.swapFactors {
            guard
                let fromUnit = MeasureUnit(rawValue: entry.fromUnit),
                let toUnit = MeasureUnit(rawValue: entry.toUnit),
                let amount = DecimalSupport.parseDecimal(entry.toAmountPerFromUnit)
            else {
                throw .unreadable(entry.fromId)
            }
            factors.append(
                SwapFactor(
                    fromId: entry.fromId,
                    fromUnit: fromUnit,
                    toId: entry.toId,
                    toUnit: toUnit,
                    amountPerFromUnit: amount
                )
            )
        }
        return ContentBundle(ingredients: ingredients, recipes: recipes, clusters: clusters, factors: factors)
    }
}

// MARK: - The JSON shape

struct ContentFile: Decodable {
    let catalog: [CatalogEntry]
    let recipes: [RecipeEntry]
    let swapClusters: [ClusterEntry]
    let swapFactors: [FactorEntry]

    struct CatalogEntry: Decodable {
        let id: String
        let name: String
        let category: String
        let defaultUnit: String
        let defaultZone: String
        let typicalShelfDays: Int
        let artId: String
        let clusterId: String?
        let defaultQuantity: String
        let starter: Bool
        let aliases: [String]
    }

    struct RecipeEntry: Decodable {
        let id: String
        let title: String
        let heroArtId: String
        let totalMinutes: Int
        let baseServings: Int
        let ingredients: [LineEntry]
        let steps: [StepEntry]
    }

    struct LineEntry: Decodable {
        let ingredientId: String
        let amount: String
        let unit: String
        let isOptional: Bool
    }

    struct StepEntry: Decodable {
        let title: String
        let instruction: String
        let pictureId: String
        let ingredientIds: [String]
        let timerSeconds: Int?
    }

    struct ClusterEntry: Decodable {
        let id: String
        let memberIds: [String]
        let reasons: [String]
    }

    struct FactorEntry: Decodable {
        let fromId: String
        let fromUnit: String
        let toId: String
        let toUnit: String
        let toAmountPerFromUnit: String
    }
}
