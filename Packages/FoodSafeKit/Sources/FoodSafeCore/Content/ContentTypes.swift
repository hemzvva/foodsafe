import Foundation

/// One ingredient of the catalog (`CORE-API.md` §3).
public struct Ingredient: Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let category: IngredientCategory
    public let defaultUnit: MeasureUnit
    public let defaultZone: StorageZone
    public let typicalShelfDays: Int
    public let artId: String
    public let clusterId: String?
    public let defaultQuantity: Decimal
    public let isStarter: Bool
    public let aliases: [String]

    public init(
        id: String,
        name: String,
        category: IngredientCategory,
        defaultUnit: MeasureUnit,
        defaultZone: StorageZone,
        typicalShelfDays: Int,
        artId: String,
        clusterId: String?,
        defaultQuantity: Decimal,
        isStarter: Bool,
        aliases: [String]
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.defaultUnit = defaultUnit
        self.defaultZone = defaultZone
        self.typicalShelfDays = typicalShelfDays
        self.artId = artId
        self.clusterId = clusterId
        self.defaultQuantity = defaultQuantity
        self.isStarter = isStarter
        self.aliases = aliases
    }
}

/// One ingredient line of a recipe: the amount for the recipe's base servings.
public struct RecipeLine: Sendable, Equatable {
    public let ingredientId: String
    public let amount: Decimal
    public let unit: MeasureUnit
    public let isOptional: Bool

    public init(ingredientId: String, amount: Decimal, unit: MeasureUnit, isOptional: Bool) {
        self.ingredientId = ingredientId
        self.amount = amount
        self.unit = unit
        self.isOptional = isOptional
    }
}

/// One step of a recipe.
public struct RecipeStep: Sendable, Equatable {
    public let title: String
    public let instruction: String
    public let pictureId: String
    public let ingredientIds: [String]
    public let timerSeconds: Int?

    public init(title: String, instruction: String, pictureId: String, ingredientIds: [String], timerSeconds: Int?) {
        self.title = title
        self.instruction = instruction
        self.pictureId = pictureId
        self.ingredientIds = ingredientIds
        self.timerSeconds = timerSeconds
    }
}

/// One recipe of the content.
public struct Recipe: Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let heroArtId: String
    public let totalMinutes: Int
    public let baseServings: Int
    public let lines: [RecipeLine]
    public let steps: [RecipeStep]

    public init(
        id: String,
        title: String,
        heroArtId: String,
        totalMinutes: Int,
        baseServings: Int,
        lines: [RecipeLine],
        steps: [RecipeStep]
    ) {
        self.id = id
        self.title = title
        self.heroArtId = heroArtId
        self.totalMinutes = totalMinutes
        self.baseServings = baseServings
        self.lines = lines
        self.steps = steps
    }
}

/// A group of catalog ingredients that may stand in for each other, in authored order.
public struct SwapCluster: Sendable, Equatable, Identifiable {
    public let id: String
    public let memberIds: [String]
    public let reasons: [String]

    public init(id: String, memberIds: [String], reasons: [String]) {
        self.id = id
        self.memberIds = memberIds
        self.reasons = reasons
    }
}

/// B-10: the content's conversion of an amount between unlike unit kinds.
public struct SwapFactor: Sendable, Equatable {
    public let fromId: String
    public let fromUnit: MeasureUnit
    public let toId: String
    public let toUnit: MeasureUnit
    public let amountPerFromUnit: Decimal

    public init(fromId: String, fromUnit: MeasureUnit, toId: String, toUnit: MeasureUnit, amountPerFromUnit: Decimal) {
        self.fromId = fromId
        self.fromUnit = fromUnit
        self.toId = toId
        self.toUnit = toUnit
        self.amountPerFromUnit = amountPerFromUnit
    }
}
