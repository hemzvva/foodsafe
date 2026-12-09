import Foundation

/// The JSON shape of the bundled content (CORE-API §3): decimals are strings,
/// every other number is an integer, `timerSeconds` may be absent and
/// `clusterId` may be null. Unknown keys are ignored here; the content
/// validator rejects them before the bundle ships. Units, zones and categories
/// are read as text and mapped, so the public enums stay exactly the types of
/// CORE-API §2.3 and a word outside its list is `unreadable`.
struct ContentFile: Decodable {
    let catalog: [IngredientFile]
    let recipes: [RecipeFile]
    let swapClusters: [ClusterFile]
    let swapFactors: [FactorFile]

    static func bundle(from file: ContentFile) throws(ContentError) -> ContentBundle {
        var ingredients: [Ingredient] = []
        for item in file.catalog {
            let category = try parseCategory(item.category)
            let unit = try parseUnit(item.defaultUnit)
            let zone = try parseZone(item.defaultZone)
            ingredients.append(
                Ingredient(
                    id: item.id,
                    name: item.name,
                    category: category,
                    defaultUnit: unit,
                    defaultZone: zone,
                    typicalShelfDays: item.typicalShelfDays,
                    artId: item.artId,
                    clusterId: item.clusterId,
                    defaultQuantity: item.defaultQuantity.value,
                    isStarter: item.isStarter,
                    aliases: item.aliases
                )
            )
        }

        var recipes: [Recipe] = []
        for item in file.recipes {
            var lines: [RecipeLine] = []
            for line in item.ingredients {
                lines.append(
                    RecipeLine(
                        ingredientId: line.ingredientId,
                        amount: line.amount.value,
                        unit: try parseUnit(line.unit),
                        isOptional: line.isOptional
                    )
                )
            }
            var steps: [RecipeStep] = []
            for step in item.steps {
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
                    id: item.id,
                    title: item.title,
                    heroArtId: item.heroArtId,
                    totalMinutes: item.totalMinutes,
                    baseServings: item.baseServings,
                    lines: lines,
                    steps: steps
                )
            )
        }

        let clusters = file.swapClusters.map { item in
            SwapCluster(id: item.id, memberIds: item.memberIds, reasons: item.reasons)
        }

        var factors: [SwapFactor] = []
        for factor in file.swapFactors {
            factors.append(
                SwapFactor(
                    fromId: factor.fromId,
                    fromUnit: try parseUnit(factor.fromUnit),
                    toId: factor.toId,
                    toUnit: try parseUnit(factor.toUnit),
                    amountPerFromUnit: factor.toAmountPerFromUnit.value
                )
            )
        }

        return ContentBundle(
            ingredients: ingredients,
            recipes: recipes,
            clusters: clusters,
            factors: factors
        )
    }
}

struct IngredientFile: Decodable {
    let id: String
    let name: String
    let category: String
    let defaultUnit: String
    let defaultZone: String
    let typicalShelfDays: Int
    let artId: String
    let clusterId: String?
    let defaultQuantity: DecimalText
    let isStarter: Bool
    let aliases: [String]

    private enum CodingKeys: String, CodingKey {
        case id, name, category, defaultUnit, defaultZone, typicalShelfDays, artId, clusterId
        case defaultQuantity, aliases
        case isStarter = "starter"
    }
}

struct RecipeFile: Decodable {
    let id: String
    let title: String
    let heroArtId: String
    let totalMinutes: Int
    let baseServings: Int
    let ingredients: [LineFile]
    let steps: [StepFile]
}

struct LineFile: Decodable {
    let ingredientId: String
    let amount: DecimalText
    let unit: String
    let isOptional: Bool
}

struct StepFile: Decodable {
    let title: String
    let instruction: String
    let pictureId: String
    let ingredientIds: [String]
    let timerSeconds: Int?
}

struct ClusterFile: Decodable {
    let id: String
    let memberIds: [String]
    let reasons: [String]
}

struct FactorFile: Decodable {
    let fromId: String
    let fromUnit: String
    let toId: String
    let toUnit: String
    let toAmountPerFromUnit: DecimalText
}

/// A decimal written as a JSON string and read by the one parser of C-4. A
/// text that the parser refuses is a wrong shape, which `parse` reports as
/// `unreadable` (CORE-API §3.1).
struct DecimalText: Decodable {
    let value: Decimal

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let parsed = DecimalSupport.parseDecimal(text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "decimal")
        }
        value = parsed
    }
}

private func parseUnit(_ text: String) throws(ContentError) -> MeasureUnit {
    guard let unit = MeasureUnit(rawValue: text) else {
        throw .unreadable("content")
    }
    return unit
}

private func parseZone(_ text: String) throws(ContentError) -> StorageZone {
    guard let zone = StorageZone(rawValue: text) else {
        throw .unreadable("content")
    }
    return zone
}

private func parseCategory(_ text: String) throws(ContentError) -> IngredientCategory {
    guard let category = IngredientCategory(rawValue: text) else {
        throw .unreadable("content")
    }
    return category
}
